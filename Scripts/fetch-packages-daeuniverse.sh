#!/bin/bash
# SPDX-License-Identifier: MIT
# =============================================================================
# fetch-packages-daeuniverse.sh — 把 QiuSimons/luci-app-daeuniverse 的包骨架放进 package/
#
# 与仓库既有取包脚本（fetch-packages-honk.sh / fetch-packages-online-upgrade.sh）同一套边界：
#   - 本脚本只负责「取包 + 清理冲突 + 补齐可执行位」，不安装任何工具链；
#   - dae-core（Go + eBPF）由 Scripts/build-dae-prebuilt.sh 在 runner 侧
#     预编译，产物落到 package/dae/files/dae.bin + .stamp；
#   - OpenWrt 的 Build/Compile 只做打包：包内 dae.bin 与 .stamp 存在且
#     target 匹配时，build_dae_core.sh --if-needed 直接跳过，不会在
#     buildroot 里调 go / clang，也不会联网拉 dae 源码。
#
# 为什么必须 runner 侧预编译：dae 的 Build/Compile 在 files/dae.bin 缺失时
# 会现场 clone olicesx/dae + 子模块并用 Go 1.27 编译，而 buildroot 的包构建
# 环境 PATH 被收敛、且 build_dir 每轮清空，等于每次冷编一遍并放大网络失败面。
#
# 用法（工作目录必须是 OpenWrt 源码树的 package/）：
#   $GITHUB_WORKSPACE/Scripts/fetch-packages-daeuniverse.sh
#
# 环境变量（均可选）：
#   DAEUNIVERSE_REPO   默认 https://github.com/QiuSimons/luci-app-daeuniverse
#   DAEUNIVERSE_REF    默认 master
#   DAEUNIVERSE_WORK   临时 clone 目录，默认 mktemp
# =============================================================================
set -euo pipefail

REPO="${DAEUNIVERSE_REPO:-https://github.com/QiuSimons/luci-app-daeuniverse}"
REF="${DAEUNIVERSE_REF:-master}"
WORK="${DAEUNIVERSE_WORK:-}"

say() { echo "==> [daeuniverse] $*"; }
warn() { echo "::warning::[daeuniverse] $*"; }
die() { echo "::error::[daeuniverse] $*" >&2; exit 1; }
[ "$(basename "$PWD")" = "package" ] || die "请在 OpenWrt 源码树的 package/ 目录下执行"

if [ -z "$WORK" ]; then
	WORK="$(mktemp -d)"
fi
trap 'rm -rf "$WORK"' EXIT INT TERM
mkdir -p "$WORK"

say "拉取 ${REPO}@${REF}"
git -C "$WORK" init -q
git -C "$WORK" remote add origin "$REPO"
git -C "$WORK" fetch --depth=1 origin "$REF"
git -C "$WORK" checkout -q --detach FETCH_HEAD

REV="$(git -C "$WORK" rev-parse --short HEAD)"
DAE_VER="$(sed -n 's/^PKG_VERSION:=//p' "$WORK/dae/Makefile" | head -n1)"
LUCI_VER="$(sed -n 's/^PKG_VERSION:=//p' "$WORK/luci-app-daeuniverse/Makefile" | head -n1)"
say "上游提交 ${REV}，dae ${DAE_VER:-unknown}，luci-app-daeuniverse ${LUCI_VER:-unknown}"

# ===========================================================================
# 1) 剔除 feed 里的同名包，避免两个源同时定义 dae / luci-app-daeuniverse
# ===========================================================================
# immortalwrt/packages 的 net/dae 定义的是官方 daeuniverse/dae 2.0.0（走
# golang/host + bpf-headers 在 buildroot 内源码编译），与本仓库要用的
# QiuSimons kdae 分支（预编译 dae.bin）**包名完全相同**。两者同时存在于
# package/ 与 feeds/packages 时，OpenWrt 会在 scan 阶段对同名包报警并
# 随机取其一 —— 表现为「编译全绿，固件里的 /usr/bin/dae 却是官方 2.0.0」
# 或直接因重复定义而失败。
#
# luci-app-daeuniverse 在 luci feed 中不存在（已核实），仍一并清理以防上游
# 后续加入。清理同时覆盖实体目录与 package/feeds/* 下由 scripts/feeds 建的
# 符号链接 —— 只删实体目录会留下悬空软链，scan 阶段仍会把它当成一个包。
#
# 注意**不能**连带删 net/daed：daed 是独立的 Go 二进制（dae-wing），其 DEPENDS
# 只有 kmod-sched-* / kmod-xdp-sockets-diag / kmod-veth / ca-bundle，并不依赖
# dae 包，删掉它属于无谓的连带损伤。
FEED_PKG_DIRS=("../feeds/packages/net/dae" "../feeds/luci/applications/luci-app-daeuniverse")
for D in "${FEED_PKG_DIRS[@]}"; do
	if [ -e "$D" ] || [ -L "$D" ]; then
		rm -rf "$D"
		say "移除 feed 同名包：$D"
	fi
done
# dae-geoip / dae-geosite 与 dae 定义在同一个 Makefile 里，删目录即一并消失，
# 这里只需清掉 package/feeds 下指向它们的符号链接。
for LINK in \
	"./feeds/packages/dae" \
	"./feeds/packages/dae-geoip" \
	"./feeds/packages/dae-geosite" \
	"./feeds/luci/luci-app-daeuniverse"; do
	if [ -L "$LINK" ] || [ -e "$LINK" ]; then
		rm -rf "$LINK"
		say "移除 package/feeds 下的同名链接：$LINK"
	fi
done

# ===========================================================================
# 2) 落地包骨架
# ===========================================================================
# 只取 dae 与 luci-app-daeuniverse 两个包，**不取上游的 honk/**：
# 本仓库已有独立的 honk 链（Scripts/fetch-packages-honk.sh 从 QiuSimons/luci-app-honk
# 取包 + build-honk-prebuilt.sh 源码编译），两个源都叫 honk，同时导入必然
# 撞名。且自用配置已显式关闭 honk（CONFIG_PACKAGE_honk=n），daeuniverse 的
# luci 壳通过 DAEU_WITH_HONK 条件依赖 honk，不导入即不会拉入。
rm -rf "$PWD/dae" "$PWD/luci-app-daeuniverse"
cp -a "$WORK/dae" "$PWD/dae"
cp -a "$WORK/luci-app-daeuniverse" "$PWD/luci-app-daeuniverse"

# 上游 .gitignore 忽略 *.bin / *.bin.stamp，正常 clone 不会带预编译产物；
# 这里仍显式清一次，防止从 Release tarball 或其他渠道取包时混入旧产物 ——
# build_dae_core.sh --if-needed 会把「无 stamp 的 bin」当成预编译直接采用，
# 一旦混入 aarch64_generic 的旧 core，Cortex-A53 上 apk 直接拒装。
rm -f "$PWD/dae/files/dae.bin" "$PWD/dae/files/dae.bin.stamp"

# ===========================================================================
# 3) 可执行位 + 行尾
# ===========================================================================
# Build/Compile 以 "$(CURDIR)/build_dae_core.sh" 形式直接调用，缺 x 位会报
# Permission denied；init.d / hotplug / uci-defaults 缺 x 位则首启不生效。
for FILE in \
	"$PWD/dae/build_dae_core.sh" \
	"$PWD/luci-app-daeuniverse/root/etc/init.d/daeuniverse" \
	"$PWD/luci-app-daeuniverse/root/etc/hotplug.d/iface/98-daeuniverse" \
	"$PWD/luci-app-daeuniverse/root/etc/uci-defaults/luci-daeuniverse" \
	"$PWD/luci-app-daeuniverse/root/usr/share/daeuniverse/download_dashboard.sh"; do
	if [ -f "$FILE" ]; then
		chmod +x "$FILE"
	else
		warn "$FILE 缺失：上游目录结构可能已调整"
	fi
done

# 行尾归一化（CRLF → LF）：本脚本落盘的文件晚于 WRT-CORE 的「脚本格式规整」
# 步骤（那一步只覆盖源码树顶层三级的 txt/sh，且执行在取包之前），必须就地转换。
# 只处理文本文件：含 NUL 字节的（doona 面板的 webp / 字体等）跳过，避免 sed
# 破坏二进制。
mapfile -t ALL_FILES < <(find "$PWD/dae" "$PWD/luci-app-daeuniverse" -type f 2>/dev/null)
TXT_FILES=()
for F in "${ALL_FILES[@]}"; do
	ORIG_LEN=$(wc -c < "$F")
	BIN_FREE_LEN=$(tr -d '\0' < "$F" | wc -c)
	[ "$ORIG_LEN" -eq "$BIN_FREE_LEN" ] && TXT_FILES+=("$F")
done
if [ "${#TXT_FILES[@]}" -gt 0 ]; then
	sed -i 's/\r$//' "${TXT_FILES[@]}"
fi
CR_LEFT=()
for F in "${TXT_FILES[@]}"; do
	ORIG_LEN=$(wc -c < "$F")
	STRIPPED_LEN=$(tr -d '\r' < "$F" | wc -c)
	[ "$ORIG_LEN" != "$STRIPPED_LEN" ] && CR_LEFT+=("$F")
done
if [ "${#CR_LEFT[@]}" -ne 0 ]; then
	die "行尾归一化未完成，仍含 CR：${CR_LEFT[*]}"
fi
say "行尾复核通过：${#TXT_FILES[@]} 个文本文件均为 LF"

# ===========================================================================
# 4) 结构断言
# ===========================================================================
[ -f "$PWD/dae/Makefile" ] || die "dae/Makefile 不存在"
[ -f "$PWD/dae/build_dae_core.sh" ] || die "dae/build_dae_core.sh 不存在"
[ -x "$PWD/dae/build_dae_core.sh" ] || die "dae/build_dae_core.sh 不可执行"
[ -f "$PWD/luci-app-daeuniverse/Makefile" ] || die "luci-app-daeuniverse/Makefile 不存在"
[ -e "$PWD/dae/files/dae.bin" ] && die "dae/files/dae.bin 不应存在：必须由 build-dae-prebuilt.sh 生成"
[ -e "$PWD/dae/files/dae.bin.stamp" ] && die "dae.bin.stamp 不应存在：必须由 build-dae-prebuilt.sh 生成"

# dae 的 Makefile 走 include $(INCLUDE_DIR)/package.mk（不依赖 luci.mk），
# luci-app-daeuniverse 走 feeds/luci/luci.mk —— 后者必须晚于 feeds install，
# 调用位置（WRT-CORE 的「导入自定义插件」之后）已满足。
LUCI_MK="$(pwd)/../feeds/luci/luci.mk"
[ -f "$LUCI_MK" ] || die "未找到 $LUCI_MK：feeds 未更新或 luci feed 未展开"

# dae 的 BTF choice 默认走内核 BTF（DAE_USE_KERNEL_BTF），备选是 vmlinux-btf 包。
# 已核实 immortalwrt/packages 与主树都**没有** vmlinux-btf 这个包，因此配置层
# 必须保证 KERNEL_DEBUG_INFO_BTF 打开（见 Config/H5000M-WIFI-YES-NETMONITOR.txt），
# 否则 choice 会自动落到 DAE_USE_VMLINUX_BTF → 依赖一个不存在的包 →
# defconfig 阶段 dae 被静默丢弃，表现为「编译全绿、固件里没有 dae」。
if grep -q 'DAE_USE_VMLINUX_BTF' "$PWD/dae/Makefile"; then
	say "dae 提供 BTF choice（kernel BTF / vmlinux-btf），配置层需保证 KERNEL_DEBUG_INFO_BTF=y"
fi

say "dae 目录：$(cd "$PWD/dae" && ls | tr '\n' ' ')"
say "luci-app-daeuniverse 目录：$(cd "$PWD/luci-app-daeuniverse" && ls | tr '\n' ' ')"
say "已导入包骨架；dae-core 交由 Scripts/build-dae-prebuilt.sh 在 runner 侧预编译"
