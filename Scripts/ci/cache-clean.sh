#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
#
# ===== 清理 Actions 缓存 =====
# 由 Cache-Clean.yml 手动触发调用。
#
# 不再每周定时全量清空：会让本周第一次编译必然冷启动（实测 211.8 分钟，是正常
# 耗时的 4~5 倍）。GitHub 会按 LRU 自动回收超配额缓存，需要彻底清理时手动触发
# 本工作流即可。
#
# 用法：
#   cache-clean.sh [--all]   （目前仅支持全量清理，保留参数形式便于扩展）
set -euo pipefail

MODE="${1:---all}"
case "$MODE" in
	--all) ;;
	-h | --help)
		echo "用法：cache-clean.sh [--all]"
		exit 0
		;;
	*)
		echo "::error::未知参数：$MODE（仅支持 --all）" >&2
		exit 2
		;;
esac

: "${GITHUB_REPOSITORY:?缺少 GITHUB_REPOSITORY}"
echo ">>> 清理仓库 ${GITHUB_REPOSITORY} 的全部 Actions 缓存"
gh cache delete --all
echo "=== Actions 缓存已清空 ==="