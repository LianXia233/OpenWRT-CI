#!/bin/bash
# SPDX-License-Identifier: MIT
# =============================================================================
# build-dae-prebuilt.sh — dae-core 预编译（Go + eBPF，buildroot 外）
#
# 用法（在 OpenWrt 源码树根目录、defconfig 之后执行）：
#   bash Scripts/build-dae-prebuilt.sh
#
# 与仓库内既有的 honk / fm350 / mt5700 / taygedo 预编译同一套思路：runner 侧
# 用宿主工具链把后端编出来，产物放回包目录，OpenWrt 的 Build/Compile 只做打包。
# dae 的特殊之处在于它是 **Go + eBPF**：
#   - Go：dae 源码 go.mod 要求 go 1.27.x，仓库 CI 已由「预检 Go 工具链」步骤
#     保证宿主 go 可用（必要时从官方 tarball 兜底安装）；
#   - eBPF：go generate 阶段需要 clang 生成 BPF 对象、llvm-strip 剥离，
#     这两个都在宿主侧由本脚本 apt 安装，不进 buildroot。
#
# 产物：package/dae/files/dae.bin + .stamp
#   Build/Compile 里的 build_dae_core.sh --if-needed 看到同 target 的 stamp
#   后直接跳过 —— 不会在 buildroot 里 clone dae 源码、也不会联网。
#
# 环境变量（均可选）：
#   DAE_PKG_DIR    默认 ./package/dae
#   DAE_OUT_BIN    默认 $DAE_PKG_DIR/files/dae.bin
#   DAE_SRC_DIR    默认 ./.rust-build/dae/src（随 .rust-build 一起缓存）
#   DAE_FORCE=1    忽略 stamp，强制重新编译
#   DAE_SKIP_APT=1 调试用：不执行 apt-get install
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PKG_DIR="${DAE_PKG_DIR:-./package/dae}"
PKG_DIR="$(cd "$PKG_DIR" 2>/dev/null && pwd)" || {
	echo "::error::[dae] 包目录不存在：${DAE_PKG_DIR:-./package/dae}" >&2
	exit 1
}
OUT_BIN="${DAE_OUT_BIN:-${PKG_DIR}/files/dae.bin}"
BASE_DIR="$(pwd)/.rust-build/dae"
SRC_DIR="${DAE_SRC_DIR:-${BASE_DIR}/src}"
INFO="${BASE_DIR}/BUILD-INFO"

say() { echo "==> [dae] $*"; }
warn() { echo "::warning::[dae] $*"; }
die() { echo "::error::[dae] $*" >&2; exit 1; }

[ -f "${PKG_DIR}/build_dae_core.sh" ] || die "未找到 ${PKG_DIR}/build_dae_core.sh：请先执行 Scripts/fetch-packages-daeuniverse.sh"
[ -f "${PKG_DIR}/Makefile" ] || die "未找到 ${PKG_DIR}/Makefile：包骨架不完整"

# ===========================================================================
# 0) 目标架构（与 build-honk-prebuilt.sh 同一口径：从 .config 读）
# ===========================================================================
ARCH_PKGS="$(sed -n 's/^CONFIG_TARGET_ARCH_PACKAGES="\(.*\)"$/\1/p' ./.config 2>/dev/null | head -n1)"
case "$ARCH_PKGS" in
	aarch64*) ARCH="aarch64" ;;
	x86_64*)  ARCH="x86_64" ;;
	"")       die "无法从 ./.config 读取 CONFIG_TARGET_ARCH_PACKAGES（是否在 defconfig 之后调用？）" ;;
	*)        die "目标架构 '${ARCH_PKGS}' 暂不支持（仅 x86_64 / aarch64）" ;;
esac
say "目标架构 ${ARCH_PKGS} → ${ARCH}"

# ===========================================================================
# 1) 上游 pin（dae 源码 URL / commit 从包 Makefile 读取，不写死）
# ===========================================================================
DAE_SRC_URL="$(sed -n 's/^[[:space:]]*DAE_SRC_URL:=//p' "${PKG_DIR}/Makefile" | head -n 1)"
DAE_SRC_VERSION="$(sed -n 's/^[[:space:]]*DAE_SRC_VERSION:=//p' "${PKG_DIR}/Makefile" | head -n 1)"
[ -n "$DAE_SRC_URL" ] || die "包 Makefile 缺少 DAE_SRC_URL"
[ -n "$DAE_SRC_VERSION" ] || die "包 Makefile 缺少 DAE_SRC_VERSION"
say "pin：dae ${DAE_SRC_VERSION:0:7} @ ${DAE_SRC_URL}"

mkdir -p "$BASE_DIR" "$(dirname "$OUT_BIN")" "$(dirname "$SRC_DIR")"

# build_dae_core.sh 的 stamp 内容是 <arch>-linux（不是 triple），必须与它一致
# 才能让 Build/Compile 的 --if-needed 判定为「up to date」。
STAMP_TARGET="${ARCH}-linux"

# 幂等：同 commit + 同 target 的产物直接复用（缓存命中时秒级）
SRC_REV="$(git -C "$SRC_DIR" rev-parse HEAD 2>/dev/null || true)"
if [ "${DAE_FORCE:-0}" != "1" ] && [ -s "$OUT_BIN" ] && [ -f "$OUT_BIN.stamp" ] && [ -f "$INFO" ]; then
	if [ "$(cat "$OUT_BIN.stamp")" = "$STAMP_TARGET" ] \
		&& grep -qx "src_rev=${DAE_SRC_VERSION}" "$INFO" \
		&& grep -qx "target=${STAMP_TARGET}" "$INFO"; then
		say "复用已有产物 ${OUT_BIN}（$(du -h "$OUT_BIN" | cut -f1)，src ${DAE_SRC_VERSION:0:7}）"
		exit 0
	fi
	say "已有产物与当前源码/target 不匹配，重新编译"
fi

if [ "${DAE_FORCE:-0}" = "1" ]; then
	rm -f "$OUT_BIN" "$OUT_BIN.stamp"
fi

# ===========================================================================
# 2) 宿主依赖（clang / llvm-strip / file）
# ===========================================================================
# dae 的 go generate 用 clang 生成 eBPF 对象、llvm-strip 剥离调试信息。
# 与上游 build-packages.yml 的 prebuild-dae job 同一套 apt 包。
ensure_apt_deps() {
	if [ "${DAE_SKIP_APT:-0}" = "1" ]; then
		return 0
	fi
	command -v apt-get >/dev/null 2>&1 || die "缺少 clang/llvm-strip/file，且没有 apt-get"
	sudo -n true 2>/dev/null || die "需要 sudo 安装 clang llvm file；或预装后设置 DAE_SKIP_APT=1"
	say "安装 dae 源码编译系统依赖（clang / llvm / file）"
	sudo apt-get update -qq || true
	sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
		clang llvm file || die "apt-get install 失败"
}
ensure_apt_deps

for C in clang llvm-strip file git; do
	command -v "$C" >/dev/null 2>&1 || die "源码编译依赖缺失：$C"
done

# ===========================================================================
# 3) Go 工具链（宿主 go；版本不满足时交给 GOTOOLCHAIN=auto 自动取）
# ===========================================================================
# dae 的 go.mod 要求较新的 Go（当前 1.27.x）。CI 的「预检 Go 工具链」步骤已保证
# /usr/bin/go 可执行；这里只做可用性复核，不重复安装 —— 真缺了直接失败并指向
# 那一步，避免两处各装一套 Go 互相盖住 PATH。
if ! command -v go >/dev/null 2>&1; then
	die "宿主没有可用的 go：应已由 WRT-CORE「预检 Go 工具链」步骤安装（/usr/bin/go）"
fi
export GOTOOLCHAIN="${GOTOOLCHAIN:-auto}"
say "go $(go version 2>/dev/null | awk '{print $3}')（GOTOOLCHAIN=${GOTOOLCHAIN}）"

# ===========================================================================
# 4) dae 源码（钉死 commit + 递归子模块，随 .rust-build 缓存复用）
# ===========================================================================
# dae 有两个子模块（control/kern/headers、trace/kern/headers，均指向
# daeuniverse/dae_bpf_headers），缺了 go generate 会在找 BPF 头文件时失败。
ensure_dae_src() {
	local rev
	rev="$(git -C "$SRC_DIR" rev-parse HEAD 2>/dev/null || true)"
	if [ -d "$SRC_DIR/.git" ] && [ "$rev" = "$DAE_SRC_VERSION" ] \
		&& [ -d "$SRC_DIR/control/kern/headers" ] \
		&& [ -n "$(ls -A "$SRC_DIR/control/kern/headers" 2>/dev/null)" ]; then
		say "复用源码 ${SRC_DIR} @ ${DAE_SRC_VERSION:0:7}"
		return 0
	fi
	say "拉取 dae 源码 ${DAE_SRC_URL} @ ${DAE_SRC_VERSION:0:7}"
	rm -rf "$SRC_DIR"
	mkdir -p "$(dirname "$SRC_DIR")"
	git init -q "$SRC_DIR"
	git -C "$SRC_DIR" remote add origin "$DAE_SRC_URL"
	git -C "$SRC_DIR" fetch --depth 1 origin "$DAE_SRC_VERSION"
	git -C "$SRC_DIR" checkout -q --detach FETCH_HEAD
	git -C "$SRC_DIR" submodule sync --recursive >/dev/null
	git -C "$SRC_DIR" submodule update --init --recursive --depth 1
}
ensure_dae_src

# ===========================================================================
# 5) 源码编译
# ===========================================================================
# 传入 SRC_DIR 让 build_dae_core.sh 跳过它自己的 clone（它会 clone 到
# $SCRIPT_DIR/dae-src，即包目录内 —— 那样既污染包目录、也享受不到缓存）。
say "源码编译 dae（${ARCH}）"
DAE_MAKEFILE="${PKG_DIR}/Makefile" \
GOTOOLCHAIN="$GOTOOLCHAIN" \
	bash "${PKG_DIR}/build_dae_core.sh" --if-needed "$ARCH" "$OUT_BIN" "$SRC_DIR"

[ -s "$OUT_BIN" ] || die "编译结束但 ${OUT_BIN} 不存在"
[ -f "$OUT_BIN.stamp" ] || die "编译结束但 ${OUT_BIN}.stamp 不存在"
[ "$(cat "$OUT_BIN.stamp")" = "$STAMP_TARGET" ] \
	|| die "stamp 内容 $(cat "$OUT_BIN.stamp") 与预期 ${STAMP_TARGET} 不一致：Build/Compile 的 --if-needed 会判定需要重编"

case "$(file -b "$OUT_BIN")" in
	ELF*"statically linked"*) ;;
	*) die "dae 不是静态链接 ELF：$(file -b "$OUT_BIN")" ;;
esac
EXPECT_MACHINE="AArch64"
[ "$ARCH" = "x86_64" ] && EXPECT_MACHINE="X86-64"
readelf -h "$OUT_BIN" | grep -q "Machine:.*${EXPECT_MACHINE}" \
	|| die "dae 架构不是 ${EXPECT_MACHINE}：$(readelf -h "$OUT_BIN" | grep Machine || true)"

SRC_REV="$(git -C "$SRC_DIR" rev-parse HEAD 2>/dev/null || echo unknown)"
{
	echo "src_rev=${SRC_REV}"
	echo "target=${STAMP_TARGET}"
	echo "pkg_version=$(sed -n 's/^PKG_VERSION:=//p' "${PKG_DIR}/Makefile" | head -n1)"
	echo "built_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
} > "$INFO"

say "编译完成：${OUT_BIN}（$(du -h "$OUT_BIN" | cut -f1)，src ${SRC_REV:0:7}，${STAMP_TARGET}）"
