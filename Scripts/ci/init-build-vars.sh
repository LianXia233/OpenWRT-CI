#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
#
# ===== 初始化构建变量 =====
# 由 WRT-CORE.yml「初始化构建变量」步骤调用（原为内联 shell，现抽为脚本）。
#
# 职责：把「本次构建是谁」的全部派生变量一次性算出来并写入 $GITHUB_ENV，
# 供后续所有步骤、打包、Release、在线升级预设共用。
# 命名规则本身全部委托给 Scripts/ci/lib/naming.sh —— 本脚本只负责
# 「采集输入 + 调用命名库 + 落盘 + 交叉校验」，不再自带任何命名分支。
#
# 输入（环境变量，来自 workflow inputs）：
#   WRT_CONFIG   配置名（Config/<name>.txt）
#   WRT_SOURCE   源码仓库 owner/repo
#   MT_MODE      MT 插件模式（""/MT5700/MT5700M）
#   WRT_VARIANT  归组标签（""/FM350/NetWiz/自用）
#
# 输出（写入 $GITHUB_ENV，对后续步骤生效）：
#   WRT_DATE / WRT_MARK / WRT_INFO / WRT_TARGET / WRT_WIFI / WRT_KVER /
#   WRT_LIST / WRT_TAYGEDO / WRT_HONK / WRT_DAEUNIVERSE / WRT_MT / WRT_DEVICE /
#   WRT_DATE_SHORT / WRT_FLAVOR / WRT_ARCH / WRT_TAG_GROUP / WRT_RELEASE_TAG
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/naming.sh
. "$SCRIPT_DIR/lib/naming.sh"

: "${GITHUB_ENV:?必须在 GitHub Actions 环境中运行（缺少 GITHUB_ENV）}"
: "${WRT_CONFIG:?缺少 WRT_CONFIG}"
: "${WRT_SOURCE:?缺少 WRT_SOURCE}"

CONFIG_FILE="./Config/$WRT_CONFIG.txt"

# 统一使用北京时间（Asia/Shanghai），不依赖 runner 系统时区。
export TZ="Asia/Shanghai"

# ---- 基础标识 ---------------------------------------------------------------
echo "WRT_DATE=$(date +"%y.%m.%d-%H.%M.%S")" >> "$GITHUB_ENV"
echo "WRT_MARK=${GITHUB_REPOSITORY%%/*}" >> "$GITHUB_ENV"
echo "WRT_INFO=${WRT_SOURCE%%/*}" >> "$GITHUB_ENV"

# 目标平台先落到 shell 变量再用：$GITHUB_ENV 只在「后续步骤」生效，
# 同一个脚本里读 $WRT_TARGET 拿到的是空值（下方架构交叉校验要用）。
WRT_TARGET="$(grep -m 1 -oP '^CONFIG_TARGET_\K[\w]+(?=\=y)' "$CONFIG_FILE" || true)"
echo "WRT_TARGET=$WRT_TARGET" >> "$GITHUB_ENV"
echo "WRT_WIFI=wifi-yes" >> "$GITHUB_ENV"
echo "WRT_KVER=none" >> "$GITHUB_ENV"
echo "WRT_LIST=none" >> "$GITHUB_ENV"

# ---- 配置驱动的插件导入开关 -------------------------------------------------
# 这三个开关完全由配置文件自己声明驱动：任何 Config/*.txt 只要写了对应
# CONFIG_PACKAGE_<pkg>=y 就自动导入，其余机型想用只需动配置文件一行，
# 不必再改 YAML。既有配置都不含这些行时对现网产物零影响。
config_enables() {
	grep -qE "^[[:space:]]*CONFIG_PACKAGE_$1=y[[:space:]]*$" "$CONFIG_FILE" 2>/dev/null
}
for pair in \
	"luci-app-taygedo:WRT_TAYGEDO" \
	"luci-app-honk:WRT_HONK" \
	"luci-app-daeuniverse:WRT_DAEUNIVERSE"; do
	pkg="${pair%%:*}"
	var="${pair##*:}"
	if config_enables "$pkg"; then
		echo "$var=true" >> "$GITHUB_ENV"
	else
		echo "$var=false" >> "$GITHUB_ENV"
	fi
done

# ---- 产物命名变量（全部委托命名库）-----------------------------------------
WRT_MT="$(wrt_mt_label "${MT_MODE:-}")"
WRT_DEVICE="$(wrt_device_of_config "$WRT_CONFIG")"
WRT_FLAVOR="$(wrt_flavor_of "$WRT_CONFIG" "${MT_MODE:-}")"
WRT_ARCH="$(wrt_arch_of_device "$WRT_DEVICE")"
WRT_TAG_GROUP="$(wrt_tag_group_of "${WRT_VARIANT:-}" "${MT_MODE:-}")"

# 编译日期（YY.MM.DD，TZ=Asia/Shanghai 即北京时间）：同时用于固件文件名的日期段与
# Release Tag 的日期段，二者严格同源。
# luci-app-online-upgrade 的 version::pick() 会从资产名取「最后一个点分数字」
# 当版本号，只有 YY.MM.DD / YYYY.MM.DD 才会被 is_date_tag() 认作日期型版本，
# 进而与本机 SNAPSHOT 固件的构建日期正确比较新/旧；写成 20261109（无点）或
# 完全不带日期都识别不到，只能退化成按 Release 发布时间判断，甚至误判降级。
WRT_DATE_SHORT="$(date +"%y.%m.%d")"
WRT_RELEASE_TAG="$(wrt_release_tag_of "$WRT_TAG_GROUP" "$WRT_DATE_SHORT")"

for kv in \
	"WRT_MT=$WRT_MT" \
	"WRT_DEVICE=$WRT_DEVICE" \
	"WRT_DATE_SHORT=$WRT_DATE_SHORT" \
	"WRT_FLAVOR=$WRT_FLAVOR" \
	"WRT_ARCH=$WRT_ARCH" \
	"WRT_TAG_GROUP=$WRT_TAG_GROUP" \
	"WRT_RELEASE_TAG=$WRT_RELEASE_TAG"; do
	echo "$kv" >> "$GITHUB_ENV"
done

# ---- 未知机型告警 -----------------------------------------------------------
case "$WRT_DEVICE" in
	H5000M|AP3000M|X86) ;;
	*) echo "::warning::未知机型 ${WRT_DEVICE}，架构段按 ${WRT_ARCH} 生成，请核对产物名" ;;
esac

# ---- 架构交叉校验 -----------------------------------------------------------
# x86 目标只允许 x86-64，其余（mediatek）只允许 aarch64。机型名与真实目标平台
# 对不上时在初始化阶段就红掉，而不是等编译 1~2 小时后才在打包步骤发现文件名
# 架构段与平台不符。
if [ -n "${WRT_TARGET:-}" ]; then
	if [ "$WRT_TARGET" = "x86" ] && [ "$WRT_ARCH" != "x86-64" ]; then
		echo "::error::WRT_TARGET=x86 但架构段为 ${WRT_ARCH}（机型=${WRT_DEVICE:-空}）"
		exit 1
	fi
	if [ "$WRT_TARGET" != "x86" ] && [ "$WRT_ARCH" != "aarch64" ]; then
		echo "::error::WRT_TARGET=${WRT_TARGET} 但架构段为 ${WRT_ARCH}（机型=${WRT_DEVICE:-空}）"
		exit 1
	fi
fi

echo "当前机型=${WRT_CONFIG} MT_MODE=${MT_MODE:-NONE} 变体=${WRT_VARIANT:-（无）} 归组=${WRT_TAG_GROUP} 编译日期=${WRT_DATE_SHORT} Tag=${WRT_RELEASE_TAG}"
