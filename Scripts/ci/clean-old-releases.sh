#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
#
# ===== 清理 Releases =====
# 用法：
#   clean-old-releases.sh [--group]          按 WRT_TAG_GROUP 清理同组历史版本（WRT-CORE 发布成功后调用）
#   clean-old-releases.sh --keep-latest      每个归组仅保留最新一个 Release（Auto-Clean 手动维护）
#   clean-old-releases.sh --all              删除全部非草稿 Release（Auto-Clean 手动维护）
#
# 默认（--group）时序：发布成功后才清理（保留本次 Tag）。旧流程由 Auto-Clean 每天
# 05:00 先清空全部 Releases 再触发编译，一旦当天编译失败，历史固件也已经被删光、
# 无处回滚。现在改为：本次固件成功发布后才删除同一归组（NetWiz / MT5700 / MT5700M /
# FM350 / 自用 / BASE）的历史版本；编译/发布失败时本步骤不会执行，旧固件原样保留。
# 同组同日多机型 job 共享 Tag，因此本次 Tag 始终保留，其它 job 后续追加产物不会受影响。
#
# --keep-latest 同时兼容两种 Tag 格式：
#   旧：<配置>-<MT模式>-<源码>-<分支>-<YY.MM.DD>-<HH.MM.SS>（剥完整时间戳后按配置-MT 归组）
#   新：<组名>-<YY.MM.DD>（按组名归组，组名无连字符）
set -euo pipefail

MODE="group"
case "${1:-}" in
	"" | --group) MODE="group" ;;
	--keep-latest) MODE="keep-latest" ;;
	--all) MODE="all" ;;
	-h | --help)
		cat <<'EOF'
用法：clean-old-releases.sh [--group | --keep-latest | --all]
  --group        按 WRT_TAG_GROUP / WRT_DATE_SHORT 清理同组历史 Release（默认）
  --keep-latest  每个归组仅保留最新一个 Release
  --all          删除全部非草稿 Release
EOF
		exit 0
		;;
	*)
		echo "::error::未知参数：$1（可选 --group / --keep-latest / --all）" >&2
		exit 2
		;;
esac

REPO="${GITHUB_REPOSITORY:?缺少 GITHUB_REPOSITORY}"
if [ "$MODE" = "group" ]; then
	: "${WRT_TAG_GROUP:?缺少 WRT_TAG_GROUP}"
	: "${WRT_DATE_SHORT:?缺少 WRT_DATE_SHORT}"
	CUR_TAG="${WRT_TAG_GROUP}-${WRT_DATE_SHORT}"
	PREFIX="${WRT_TAG_GROUP}-"
fi

# 1. 分页拉取全部非草稿 Release，按 published_at 降序暂存（先取全量再删，避免边翻页边删除漏项）
ALL="$(mktemp)"
PAGE=1
while :; do
	DATA="$(gh api "repos/${REPO}/releases?per_page=100&page=${PAGE}" \
		--jq '[.[] | select(.draft==false)] | sort_by(.published_at) | reverse | .[] | "\(.id)\t\(.tag_name)"')"
	[ -z "${DATA}" ] && break
	printf '%s\n' "${DATA}" >> "${ALL}"
	PAGE=$((PAGE + 1))
done

TOTAL="$(wc -l < "${ALL}" | tr -d '[:space:]')"
DELETED=0

case "$MODE" in
	group)
		echo ">>> 清理历史 Releases（归组 ${WRT_TAG_GROUP}，保留本次 ${CUR_TAG}，共 ${TOTAL} 个）"
		# 仅删除同归组、且为新格式 <组名>-<YY.MM.DD> 的历史 Tag。
		# 组名前缀带 "-"，避免 MT5700 误匹配 MT5700M；
		# 历史旧格式 Tag 不在此处处理（由 Auto-Clean 手动维护清理）。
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
		;;

	keep-latest)
		echo ">>> 清理 Releases（每归组保留最新一个，共 ${TOTAL} 个）"
		# ALL 已按 published_at 降序排列，awk 保留每个归组键首次出现（即最新）的 Release id。
		KEEP_IDS="$(awk -F'\t' '
			{
				t = $2
				drop = 0
				if (sub(/-[0-9][0-9]\.[0-9][0-9]\.[0-9][0-9]-[0-9][0-9]\.[0-9][0-9]\.[0-9][0-9]$/, "", t)) drop = 2
				else if (sub(/-[0-9][0-9]\.[0-9][0-9]\.[0-9][0-9]$/, "", t)) drop = 0
				n = split(t, p, "-")
				if (n - drop < 1) { print t "\t" $1; next }
				k = p[1]
				for (i = 2; i <= n - drop; i++) k = k "-" p[i]
				print k "\t" $1
			}' "${ALL}" | awk -F'\t' '!seen[$1]++ { print $2 }')"
		KEPT="$(printf '%s\n' "${KEEP_IDS}" | grep -c . || true)"
		echo "Keep-latest mode: keeping ${KEPT} release(s)."

		while IFS=$'\t' read -r RID RTAG; do
			[ -z "${RID}" ] && continue
			if printf '%s\n' "${KEEP_IDS}" | grep -qx "${RID}"; then
				echo "  [keep] ${RTAG} (id=${RID})"
				continue
			fi
			echo "  [delete] ${RTAG} (id=${RID})"
			gh api "repos/${REPO}/releases/${RID}" -X DELETE --silent || true
			gh api "repos/${REPO}/git/refs/tags/${RTAG}" -X DELETE --silent 2>/dev/null || true
			DELETED=$((DELETED + 1))
		done < "${ALL}"
		rm -f "${ALL}"
		echo "=== Done: deleted ${DELETED} old release(s), kept ${KEPT} latest ==="
		;;

	all)
		echo ">>> 清空全部 Releases（共 ${TOTAL} 个）"
		while IFS=$'\t' read -r RID RTAG; do
			[ -z "${RID}" ] && continue
			echo "  [delete] ${RTAG} (id=${RID})"
			gh api "repos/${REPO}/releases/${RID}" -X DELETE --silent || true
			gh api "repos/${REPO}/git/refs/tags/${RTAG}" -X DELETE --silent 2>/dev/null || true
			DELETED=$((DELETED + 1))
		done < "${ALL}"
		rm -f "${ALL}"
		echo "=== Done: deleted ${DELETED} release(s), Releases 已清空 ==="
		;;
esac