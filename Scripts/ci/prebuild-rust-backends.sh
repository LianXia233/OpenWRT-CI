#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
#
# ===== 预编译全部 Rust 后端（官方 Rust SDK 交叉编译）=====
# 由 WRT-CORE.yml「预编译全部 Rust 后端」步骤调用（原为内联 shell，现抽为脚本）。
# 在 OpenWrt 源码树根目录（./wrt/）执行。
#
# luci-app-mt5700 / luci-app-h5000m-fancontrol / luci-app-fm350 过去把 cargo 埋在
# 包内 Makefile，随固件编译在 build_dir 里每次冷编（build_dir 每轮清空），且依赖
# buildroot 环境的 CARGO_HOME/PATH 透传 —— 2026-11-06 五个工作流全红正是这条链路
# （链接器回退 cc）。现在统一在 runner 侧用 rustup 官方工具链交叉编译，产物放回
# 包目录，包 Makefile 里的 CI-RUST-PREBUILT 守卫块直接取用；rustc/cargo 始终来自
# 官方 SDK，绝不触发 OpenWrt 的 rust/host 源码构建。
set -uo pipefail

: "${GITHUB_WORKSPACE:?必须在 GitHub Actions 环境中运行}"

# 缓存恢复会带回上一轮的清单（其中可能含别的架构/变体条目），本轮清单只应反映
# 本轮实际产物，先清空再让脚本逐包追加。
: > ./.rust-build/BUILD-INDEX

SCRIPT="$GITHUB_WORKSPACE/Scripts/build-rust-prebuilt.sh"
RC=0

# ① luci-app-mt5700（MT5700 方案：mt5700d，含 rustls/ring）
if [ -f ./package/luci-app-mt5700/src/rust/Cargo.toml ] \
	&& grep -qx 'CONFIG_PACKAGE_luci-app-mt5700=y' ./.config; then
	echo "::group::① luci-app-mt5700（mt5700d）"
	bash "$SCRIPT" ./package/luci-app-mt5700 src/rust mt5700d || RC=1
	echo "::endgroup::"
fi

# ② luci-app-h5000m-fancontrol（零依赖 crate，静态 musl）
if [ -f ./package/luci-app-h5000m-fancontrol/src/Cargo.toml ] \
	&& grep -qx 'CONFIG_PACKAGE_luci-app-h5000m-fancontrol=y' ./.config; then
	echo "::group::② luci-app-h5000m-fancontrol"
	bash "$SCRIPT" ./package/luci-app-h5000m-fancontrol src h5000m-fancontrol --offline || RC=1
	echo "::endgroup::"
fi

# ③ luci-app-fm350（fm350d，FM350 / NetWiz-FM350 变体）
if [ -f ./package/luci-app-fm350/rust/Cargo.toml ] \
	&& grep -qx 'CONFIG_PACKAGE_luci-app-fm350=y' ./.config; then
	echo "::group::③ luci-app-fm350（fm350d）"
	bash "$SCRIPT" ./package/luci-app-fm350 rust fm350d || RC=1
	echo "::endgroup::"
fi

# ④ luci-app-online-upgrade（在线升级后端，全机型）
#
# 与上面三个包不同：上游 Makefile 的 Build/Prepare 与 Build/Compile 都是空实现，
# 安装段直接 INSTALL_BIN ./root/usr/bin/online-upgrade。即二进制必须由外部预置，
# buildroot 不会替我们编译。因此这里用 RUST_NO_INJECT=1（不改上游 Makefile，避免
# 下次换上游版本时注入块漂移），并把产物直接落到安装段读取的路径。
#
# 包内 rust/ 依赖 ring（rustls），必须用 OpenWrt 的 musl 交叉链接器，因此必须放在
# 工具链就绪之后 —— 当前位置满足（①②③ 已拉通同一链路）。
# 失败不在此静默：RC=1 会让本步骤红掉，避免带着缺二进制的包继续编译，到安装阶段
# 才报「online-upgrade: No such file」。
if [ -f ./package/luci-app-online-upgrade/rust/Cargo.toml ] \
	&& grep -qx 'CONFIG_PACKAGE_luci-app-online-upgrade=y' ./.config; then
	echo "::group::④ luci-app-online-upgrade（online-upgrade）"
	RUST_NO_INJECT=1 \
		RUST_OUT_BIN="$(pwd)/package/luci-app-online-upgrade/root/usr/bin/online-upgrade" \
		bash "$SCRIPT" ./package/luci-app-online-upgrade rust online-upgrade || RC=1
	# 落点复核：脚本成功但文件不在预期位置（例如上传/复制被跳过）时，安装阶段才会
	# 报「online-upgrade: No such file」，这里先拦。
	if [ ! -s ./package/luci-app-online-upgrade/root/usr/bin/online-upgrade ]; then
		echo "::error::预编译产物未落到 package/luci-app-online-upgrade/root/usr/bin/online-upgrade"
		RC=1
	fi
	echo "::endgroup::"
fi

# ⑤ honk（eBPF + Rust；H5000M 是 Cortex-A53，必须源码编译而不是上游
#    aarch64_generic 预编译包）
#
# 与上面四个 Rust 后端同一链路：runner 侧 rustup 官方 SDK 交叉编译，产物落到
# package/honk/files/honk-core.bin + .stamp；buildroot 的 Build/Compile 看到同
# target 的 stamp 直接跳过，不会调 OpenWrt rust/host，也不会在 build_dir 里冷编
# cargo。
if [ -f ./package/honk/build_honk_core.sh ] \
	&& grep -qx 'CONFIG_PACKAGE_honk=y' ./.config; then
	echo "::group::⑤ honk（honk-core）"
	bash "$GITHUB_WORKSPACE/Scripts/build-honk-prebuilt.sh" || RC=1
	if [ ! -s ./package/honk/files/honk-core.bin ]; then
		echo "::error::honk-core.bin 未生成：build-honk-prebuilt.sh 未产出"
		RC=1
	fi
	echo "::endgroup::"
fi

echo "==== 本轮 Rust 预编译清单 ===="
cat ./.rust-build/BUILD-INDEX 2>/dev/null || echo "（本变体无 Rust 插件）"
exit $RC
