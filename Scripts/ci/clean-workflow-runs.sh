#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
#
# ===== 清理历史工作流运行记录 =====
# 由 Auto-Clean.yml 调用。删除所有工作流中创建时间早于 N 天前的已完成运行记录。
#
# 用法：
#   clean-workflow-runs.sh [--days N]   （默认 30 天）
set -euo pipefail

DAYS=30
while [ "$#" -gt 0 ]; do
	case "$1" in
		--days)
			[ "$#" -ge 2 ] || { echo "::error::--days 缺少参数" >&2; exit 2; }
			DAYS="$2"
			shift 2
			;;
		-h | --help)
			echo "用法：clean-workflow-runs.sh [--days N]（默认 30）"
			exit 0
			;;
		*)
			echo "::error::未知参数：$1" >&2
			exit 2
			;;
	esac
done

case "$DAYS" in
	'' | *[!0-9]*)
		echo "::error::--days 必须是非负整数：${DAYS}" >&2
		exit 2
		;;
esac

REPO="${GITHUB_REPOSITORY:?缺少 GITHUB_REPOSITORY}"
CUTOFF_DATE="$(date -d "${DAYS} days ago" +%Y-%m-%d)"
echo "Deleting workflow runs older than ${CUTOFF_DATE}..."

WORKFLOWS="$(gh api "repos/${REPO}/actions/workflows" --jq '.workflows[].id')"
DELETED=0

for WF_ID in ${WORKFLOWS}; do
	OLD_RUNS="$(gh api "repos/${REPO}/actions/workflows/${WF_ID}/runs?per_page=100&status=completed" \
		--jq ".workflow_runs | map(select(.created_at < \"${CUTOFF_DATE}\")) | .[].id")"
	for RUN_ID in ${OLD_RUNS}; do
		echo "  Deleting run ${RUN_ID}..."
		gh api "repos/${REPO}/actions/runs/${RUN_ID}" -X DELETE --silent || true
		DELETED=$((DELETED + 1))
	done
done

echo "=== Workflow cleanup done: deleted ${DELETED} run(s) ==="