#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
#
# ===== 校验插件已就位且已被 .config 选中 =====
# 由 WRT-CORE.yml 的各个「校验 … 已选中」步骤调用（原为 7 段内联 shell，现抽为
# 一个带子命令的脚本）。在 OpenWrt 源码树根目录（./wrt/）执行。
#
# 为什么需要：包未在 make defconfig 之前就位时，配置里的
# CONFIG_PACKAGE_<pkg>=y 只是一条孤立符号，会被 defconfig 连同其依赖解析一起
# 丢弃；之后再 clone 也已错过选包时机，表现为「编译全绿、固件里却没有这个插件」
# —— 这是最难查的一类失败。放在下载与编译之前，失配立刻红，不用等一两个小时
# 才从产物里发现。
#
# 用法：
#   Scripts/ci/verify-package-selected.sh <check-name>
#   check-name ∈ { fm350 | netwiz | netmonitor | taygedo | honk | daeuniverse |
#                  online-upgrade }
set -uo pipefail

CHECK="${1:-}"
[ -n "$CHECK" ] || { echo "::error::用法：$0 <check-name>" >&2; exit 2; }

die() {
	echo "::error::$*"
	exit 1
}

# 包目录必须存在（取包脚本没跑 / clone 失败 / 上游布局变更）
need_pkg_dir() {
	[ -d "./package/$1" ] || die "package/$1 不存在：取包脚本未执行或 clone 失败"
}

# 符号必须已被 .config 选中；失配时把相关行打出来便于定位
need_symbol() {
	local sym="$1" hint="$2"
	grep -qx "${sym}=y" ./.config || {
		echo "::error::.config 缺少 ${sym}=y（${hint}）"
		grep -i "$3" ./.config || echo "（.config 中无任何 $3 相关行）"
		exit 1
	}
}

# 符号必须不得被选中（配置污染）
forbid_symbol() {
	local sym="$1" why="$2"
	grep -qx "${sym}=y" ./.config && die "${sym}=y：${why}"
	return 0
}

case "$CHECK" in

fm350)
	need_pkg_dir luci-app-fm350
	need_symbol CONFIG_PACKAGE_luci-app-fm350 "包是否在 make defconfig 之前就位？" fm350
	echo "luci-app-fm350 已就位且已被 .config 选中"
	;;

netwiz)
	# NetWiz 多一项翻译包必须一起校验 —— 主包默认只带英文，
	# luci-i18n-netwiz-zh-cn 未被选中时界面回退英文，但编译照样全绿，
	# 属「能用但不对」的静默缺陷。
	need_pkg_dir luci-app-netwiz
	need_symbol CONFIG_PACKAGE_luci-app-netwiz "包是否在 make defconfig 之前就位？" netwiz
	need_symbol CONFIG_PACKAGE_luci-i18n-netwiz-zh-cn "中文界面将回退英文" netwiz

	# 组合变体一致性：配置名以 -MT5700M / -MT5700 结尾时，对应 MT 主包必须已被
	# MT_MODE 驱动选中（MT 层不内嵌在配置文件里 —— apply-mt-mode.sh 空模式会禁用全部
	# MT 包，fetch-packages.sh 的 FOLD_MT5700M 也必须由 MT_MODE=MT5700M 驱动）。若手动
	# 构建错配 MT_MODE（选了 NETWIZ-MT5700 却把 MT Mode 留空），这里立即拦截，
	# 避免产出名不副实的固件。
	case "${WRT_CONFIG:-}" in
		*-MT5700M)
			need_symbol CONFIG_PACKAGE_luci-app-mt5700m \
				"配置 $WRT_CONFIG 要求 MT_MODE=MT5700M（手动构建时 MT Mode 是否错配？）" mt5700
			;;
		*-MT5700)
			need_symbol CONFIG_PACKAGE_luci-app-mt5700 \
				"配置 $WRT_CONFIG 要求 MT_MODE=MT5700（手动构建时 MT Mode 是否错配？）" mt5700
			;;
	esac
	echo "luci-app-netwiz 及中文语言包已就位且已被 .config 选中"
	;;

netmonitor)
	need_pkg_dir luci-app-netmonitor
	need_symbol CONFIG_PACKAGE_luci-app-netmonitor "包是否在 make defconfig 之前就位？" netmonitor
	# 自用配置固定使用 MT_MODE=MT5700 方案（MT 层由 apply-mt-mode.sh 叠加，不内嵌在
	# 配置文件里）。若手动构建错配 MT Mode（选了本配置却把 MT Mode 留空 / 选成
	# MT5700M），这里立即拦截，避免产出缺少 MT5700 模组功能的名不副实固件。
	need_symbol CONFIG_PACKAGE_luci-app-mt5700 \
		"配置 $WRT_CONFIG 固定使用 MT_MODE=MT5700（手动构建时 MT Mode 是否错配？）" mt5700
	echo "luci-app-netmonitor 已就位且已被 .config 选中（MT5700 方案一致）"
	;;

taygedo)
	# 三层断言分别覆盖三种真实失败形态：
	#   1. 包目录缺失 —— 取包脚本没跑 / clone 失败 / monorepo 布局变更；
	#   2. .config 未选中 —— 包在 defconfig 之后才就位（或被依赖裁掉）；
	#   3. 预编译二进制没进包 —— curl 404 被 Build/Prepare 吞掉，
	#      「编译全绿但设备上没有 /usr/bin/taygedo-rs」。
	need_pkg_dir luci-app-taygedo
	need_symbol CONFIG_PACKAGE_luci-app-taygedo "包是否在 make defconfig 之前就位？" taygedo

	# 两种模式的前置条件不同：源码模式看「Rust 工程是否就位且 Makefile 支持本地
	# 产物优先」，预编译模式看「Release 资产是否已落到 dl/」。用 glob 而不是重算
	# triple，避免与脚本里的架构推导逻辑分叉。
	if [ -f ./package/luci-app-taygedo/rust/Cargo.toml ]; then
		grep -q 'TAYGEDO_LOCAL_BIN' ./package/luci-app-taygedo/Makefile \
			|| die "包 Makefile 未声明 TAYGEDO_LOCAL_BIN：本地产物会被忽略，源码编译白做"
		echo "luci-app-taygedo 已就位、已被 .config 选中，Rust 工程在 rust/ 就绪（源码编译模式）"
	else
		# 后缀必须是 -openwrt：无后缀那份是自带 WebUI 的通用版，取错等于把已从
		# OpenWrt 产物里移除的 WebUI 又塞回路由器。
		TG_ASSET="$(ls ./dl/taygedo-rs-*-openwrt.tar.gz 2>/dev/null | head -n1 || true)"
		[ -n "$TG_ASSET" ] || {
			echo "::error::dl/ 中没有 taygedo-rs-*-openwrt.tar.gz：预编译二进制未就位，固件会缺少 /usr/bin/taygedo-rs"
			ls -l ./dl/ 2>/dev/null | grep -i taygedo || echo "（dl/ 中无任何 taygedo 相关文件）"
			exit 1
		}
		echo "luci-app-taygedo 已就位、已被 .config 选中，预编译资产 $(basename "$TG_ASSET") 在 dl/ 就绪（预编译模式）"
	fi
	;;

honk)
	# honk 改为源码编译后，仍有四个静默失败形态：
	#   1. 包目录缺失 —— fetch-packages-honk.sh 没跑 / clone 失败；
	#   2. .config 未选中 —— 包在 defconfig 之后才就位，或被依赖裁掉；
	#   3. 预编译 core 混入 —— files/honk-core.bin 存在会让 build_honk_core.sh
	#      --if-needed 直接跳过 Build/Compile，最终 apk 里的 core 仍是上游
	#      aarch64_generic，Cortex-A53 上 apk 拒装 / 运行架构不符；
	#   4. BTF 被 REDUCED 挤掉 —— 启动时报找不到 /sys/kernel/btf/vmlinux。
	need_pkg_dir honk
	need_pkg_dir luci-app-honk
	[ -x ./package/honk/build_honk_core.sh ] \
		|| die "package/honk/build_honk_core.sh 缺失或不可执行：build-honk-prebuilt.sh 的源码编译入口失效"
	[ -f ./package/honk/honk_toolchain.sh ] \
		|| die "package/honk/honk_toolchain.sh 缺失：无法解析 Zig / bpf-linker pins"
	[ ! -e ./package/honk/files/honk-core.bin ] \
		|| die "package/honk/files/honk-core.bin 不应存在：导入阶段必须清掉上游预编译 core，产物只能由 build-honk-prebuilt.sh 生成"
	[ ! -e ./package/honk/files/honk-core.bin.stamp ] \
		|| die "honk-core.bin.stamp 不应存在：必须由 build-honk-prebuilt.sh 重新生成"
	grep -q -- '--if-needed' ./package/honk/Makefile \
		|| die "honk/Makefile 的 Build/Compile 未调用 build_honk_core.sh：无法消费 CI 产物"
	grep -q 'rust/host' ./package/honk/Makefile \
		&& die "honk 不应依赖 OpenWrt 的 rust/host SDK：Rust 必须用 rustup（Rust SDK）编译"

	for SYM in \
		CONFIG_PACKAGE_honk \
		CONFIG_PACKAGE_luci-app-honk \
		CONFIG_PACKAGE_luci-i18n-honk-zh-cn \
		CONFIG_HONK_USE_KERNEL_BTF \
		CONFIG_KERNEL_DEBUG_INFO \
		CONFIG_KERNEL_DEBUG_INFO_BTF; do
		need_symbol "$SYM" "包未就位 / 配置被依赖裁掉 / BTF 被 KERNEL_DEBUG_INFO_REDUCED 挤掉？" 'honk\|DEBUG_INFO'
	done

	forbid_symbol CONFIG_KERNEL_DEBUG_INFO_REDUCED \
		"与 BTF 互斥：请确认配置层写了 '# CONFIG_KERNEL_DEBUG_INFO_REDUCED is not set'"
	forbid_symbol CONFIG_HONK_USE_VMLINUX_BTF \
		"目标源码树没有 vmlinux-btf 包，必须选内核 BTF"

	echo "honk 已选中；build_honk_core.sh / honk_toolchain.sh 就位；无预编译 core；内核 BTF 已启用"
	;;

daeuniverse)
	# 覆盖五类真实失败形态：
	#   1. 包目录缺失 —— fetch-packages-daeuniverse.sh 没跑 / clone 失败；
	#   2. .config 未选中 —— 包在 defconfig 之后才就位，或被依赖裁掉；
	#   3. BTF choice 落到 vmlinux-btf 分支 —— immortalwrt 主树与 packages feed
	#      都没有 vmlinux-btf 包，一旦 KERNEL_DEBUG_INFO_BTF 被
	#      KERNEL_DEBUG_INFO_REDUCED 挤掉，dae 会因依赖不存在的包被静默丢弃；
	#   4. 内核 eBPF 前提缺失 —— CGROUP_BPF / BPF_EVENTS / KPROBES 任一没开，
	#      编译照样全绿，但设备上 dae 一启动就失败；
	#   5. 预编译产物缺失 —— dae.bin 由「预编译 dae 后端」产出，不在这里断言。
	need_pkg_dir dae
	need_pkg_dir luci-app-daeuniverse
	[ -x ./package/dae/build_dae_core.sh ] \
		|| die "package/dae/build_dae_core.sh 缺失或不可执行：build-dae-prebuilt.sh 的预编译入口失效"

	# feed 侧的同名 dae 必须已被剔除，否则 scan 阶段两个 dae 随机取其一
	[ ! -e ./feeds/packages/net/dae ] \
		|| die "feeds/packages/net/dae 仍存在：与 package/dae 同名冲突，OpenWrt 会随机取其一"

	for SYM in \
		CONFIG_PACKAGE_luci-app-daeuniverse \
		CONFIG_PACKAGE_luci-i18n-daeuniverse-zh-cn \
		CONFIG_DAEU_WITH_DAE \
		CONFIG_PACKAGE_dae \
		CONFIG_PACKAGE_kmod-sched-core \
		CONFIG_PACKAGE_kmod-sched-bpf \
		CONFIG_PACKAGE_kmod-veth \
		CONFIG_PACKAGE_v2ray-geoip \
		CONFIG_PACKAGE_v2ray-geosite \
		CONFIG_PACKAGE_unzip \
		CONFIG_KERNEL_DEBUG_INFO \
		CONFIG_KERNEL_DEBUG_INFO_BTF \
		CONFIG_KERNEL_BPF_EVENTS \
		CONFIG_KERNEL_KPROBES \
		CONFIG_KERNEL_CGROUP_BPF; do
		need_symbol "$SYM" "包未就位 / 配置被依赖裁掉 / BTF 被 REDUCED 挤掉？" 'dae\|DEBUG_INFO\|BPF\|KPROBE'
	done
	#
	# 刻意不断言 KERNEL_KPROBE_EVENTS / KERNEL_DEBUG_INFO_BTF_MODULES：这两个在
	# Kconfig 里没有 prompt（分别是 `default y if KERNEL_KPROBES` 与 `def_bool y`
	# + depends on BTF），由上面已断言的 KPROBES / BTF 自动推导为 y，不需要也不
	# 应该手写进 .config。

	# BTF 与 REDUCED 互斥：KERNEL_DEBUG_INFO_BTF 的 Kconfig 是
	#   depends on KERNEL_DEBUG_INFO && !KERNEL_DEBUG_INFO_REDUCED
	forbid_symbol CONFIG_KERNEL_DEBUG_INFO_REDUCED \
		"与 BTF 互斥：dae 的 CO-RE 将无法工作，请确认配置层写了 '# CONFIG_KERNEL_DEBUG_INFO_REDUCED is not set'"

	# BTF choice 必须落在内核 BTF：落到 vmlinux-btf 会依赖一个不存在的包
	forbid_symbol CONFIG_DAE_USE_VMLINUX_BTF \
		"immortalwrt 主树与 packages feed 都没有 vmlinux-btf 包，dae 会被静默丢弃；必须选内核 BTF"

	# honk 侧必须确实关掉：DAEU_WITH_HONK 留着 y 会给未导入的 honk 包加依赖
	forbid_symbol CONFIG_DAEU_WITH_HONK \
		"luci-app-daeuniverse 会依赖未导入的 honk 包，apk 解析失败"
	if [ -d ./package/honk ]; then
		echo "::warning::package/honk 存在：daeuniverse 的 honk 与本仓库既有 honk 链可能撞名，请确认只有一路被导入"
	fi

	echo "luci-app-daeuniverse + dae 已就位且已被 .config 选中；内核 BTF / eBPF 前提齐备；BTF choice 落在内核 BTF"
	;;

online-upgrade)
	# 全机型内置，因此本校验无 if 条件。四层断言对应四类真实失败形态：
	#   1. 包目录缺失 —— 导入步骤没跑 / clone 失败；
	#   2. .config 未选中 —— 包在 defconfig 之后才就位，符号被静默丢弃；
	#   3. Makefile 安装段路径变了 —— 预编译产物落点会失效（源码在 Build/Compile
	#      为空，二进制完全依赖外部预置）；
	#   4. 预设与机型不匹配 —— 例如 H5000M 的资产正则跑到 X86 固件里，表现为设备上
	#      「检查更新一直找不到资产」，编译却全绿。
	need_pkg_dir luci-app-online-upgrade
	need_symbol CONFIG_PACKAGE_luci-app-online-upgrade "包是否在 make defconfig 之前就位？" online-upgrade

	grep -q './root/usr/bin/online-upgrade' ./package/luci-app-online-upgrade/Makefile \
		|| die "包 Makefile 的安装段不再读取 ./root/usr/bin/online-upgrade，预编译产物落点需同步调整"

	PRESET=./files/etc/config/online-upgrade
	[ -f "$PRESET" ] || die "$PRESET 不存在：Scripts/apply-online-upgrade-preset.sh 未执行"

	# 设备前缀必须与本次构建产物一致（WRT_DEVICE 由 WRT_CONFIG 推导）
	grep -qF "option firmware_pattern '^${WRT_DEVICE}-" "$PRESET" || {
		echo "::error::$PRESET 的 firmware_pattern 与本机型 ${WRT_DEVICE} 不匹配"
		grep 'firmware_pattern' "$PRESET" || true
		exit 1
	}

	# v2.7 统一规则：tag 固定 latest，归组过滤放到独立的 tag_rule 选项。
	grep -qF "option tag 'latest'" "$PRESET" || {
		echo "::error::$PRESET 的 tag 不是 latest（应为独立 tag_rule 承载归组过滤）"
		grep 'option tag' "$PRESET" || true
		exit 1
	}
	grep -qF "option tag_rule '^${WRT_TAG_GROUP}-'" "$PRESET" || {
		echo "::error::$PRESET 的 tag_rule 与本次构建归组 ${WRT_TAG_GROUP} 不匹配"
		grep 'option tag_rule' "$PRESET" || true
		exit 1
	}

	# 架构段一致性：firmware_pattern 中必须包含本次 WRT_ARCH，杜绝「声明 x86-64
	# 却产出 aarch64」导致设备端架构冲突拒绝升级。
	if ! grep -q -- "-${WRT_ARCH}-" "$PRESET"; then
		echo "::error::$PRESET 的 firmware_pattern 缺少架构段 ${WRT_ARCH}（WRT_DEVICE=${WRT_DEVICE}）"
		grep 'firmware_pattern' "$PRESET" || true
		exit 1
	fi

	# 固件版本标记必须在编译前落盘：插件靠它拿到强依据，内容与本次 WRT_DATE_SHORT
	# （YY.MM.DD）一致，随固件刷新。
	FW_MARKER=./files/etc/online-upgrade/firmware-version
	[ -f "$FW_MARKER" ] || die "$FW_MARKER 不存在：在线升级预设脚本未注入固件版本标记"
	# 结构化标记：五个字段齐全且 VERSION 等于本次编译日期。
	for KEY in DEVICE ARCH BUILD_TIME BUILD_SEQ VERSION; do
		grep -qE "^${KEY}='[^']+'$" "$FW_MARKER" || {
			echo "::error::$FW_MARKER 缺少字段 $KEY：$(cat "$FW_MARKER")"
			exit 1
		}
	done
	grep -qFx "VERSION='${WRT_DATE_SHORT}'" "$FW_MARKER" || {
		echo "::error::$FW_MARKER 的 VERSION 与本次编译日期 $WRT_DATE_SHORT 不一致"
		cat "$FW_MARKER"
		exit 1
	}

	echo "luci-app-online-upgrade 已就位、已被 .config 选中，升级预设匹配机型 ${WRT_DEVICE} / 归组 ${WRT_TAG_GROUP} / 架构 ${WRT_ARCH}；固件版本标记 $WRT_DATE_SHORT 已注入"
	;;

*)
	echo "::error::未知校验项 '$CHECK'" >&2
	exit 2
	;;
esac
