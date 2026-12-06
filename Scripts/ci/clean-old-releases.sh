#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
#
# ===== 清理历史 Releases =====
# 由 WRT-CORE.yml「Clean Old Releases」步骤调用（原为内联 shell，现抽为脚本）。
#
# 时序：发布成功后才清理（保留本次 Tag）。旧流程由 Auto-Clean 每天 05:00 先
# 清空全部 Releases 再触发编译，一旦当天编译失败，历史固件也已经被删光、无处
# 回滚。现在改为：本次固件成功发布后才删除同一归组（NetWiz / MT5700 / MT5700M /
# FM350 / 自用 / BASE）的历史版本；编译/发布失败时本步骤不会执行，旧固件原样
# 保留。同组同日多机型 job 共享 Tag，因此本次 Tag 始终保留，其它 job 后续追加
# 产物不会受影响。
set -euo pipefail

: "${WRT_TAG_GROUP:?缺少 WRT_TAG_GROUP}"
: "${WRT_DATE_SHORT:?缺少 WRT_DATE_SHORT}"

REPO="${GITHUB_REPOSITORY:?缺少 GITHUB_REPOSITORY}"
CUR_TAG="${WRT_TAG_GROUP}-${WRT_DATE_SHORT}"
PREFIX="${WRT_TAG_GROUP}-"

echo ">>> 清理历史 Releases（归组 ${WRT_TAG_GROUP}，保留本次 ${CUR_TAG}）"

# 1. 分页拉取全部非草稿 Release（先取全量再删，避免边翻页边删除漏项）
ALL="$(mktemp)"
PAGE=1
while :; do
	DATA="$(gh api "repos/${REPO}/releases?per_page=100&page=${PAGE}" \
		--jq '.[] | select(.draft==false) | "\(.id)\t\(.tag_name)"')"
	[ -z "${DATA}" ] && break
	printf '%s\n' "${DATA}" >> "${ALL}"
	PAGE=$((PAGE + 1))
done

# 2. 仅删除同归组、且为新格式 <组名>-<YY.MM.DD> 的历史 Tag。
#    组名前缀带 "-"，避免 MT5700 误匹配 MT5700M；
#    历史旧格式 Tag 不在此处处理（由 Auto-Clean 手动维护清理）。
DELETED=0
while IFS=$'\t' read -r RID RTAG; do
	[ -z "${RID}" ] && continue
	case "$RTAG" in
		"$PREFIX"*) ;;
		*) continue ;;
	esac
	SUFFIX="${RTAG#"$PREFIX"}"
	case "$SUFFIX" in
		[0-9][0-9].[0-9][0-9].[0-9][0-9]) ;;
		*) continue ;;
	esac
	[ "$RTAG" = "$CUR_TAG" ] && continue

	echo "  [delete] ${RTAG} (id=${RID})"
	gh api "repos/${REPO}/releases/${RID}" -X DELETE --silent || true
	# 二次确认：部分情况下 Tag 不会随 Release 自动删除
	gh api "repos/${REPO}/git/refs/tags/${RTAG}" -X DELETE --silent 2>/dev/null || true
	DELETED=$((DELETED + 1))
done < "${ALL}"

rm -f "${ALL}"
echo "=== 已清理 ${DELETED} 个历史 Release，保留 ${CUR_TAG} ==="
