#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
#
# ===== 产物命名真源库（single source of truth）=====
# 本文件是「编译产物文件名 / Release Tag / 在线升级预设」全部推导逻辑的唯一定义处。
# 重构前这段逻辑分散在三处，各自维护、容易漂移：
#   1. WRT-CORE.yml「初始化构建变量」—— 推导 WRT_MT / WRT_DEVICE / WRT_FLAVOR /
#      WRT_ARCH / WRT_TAG_GROUP / WRT_RELEASE_TAG；
#   2. WRT-CORE.yml「整理并打包固件」—— 按 TYPE 重命名 + 架构段自检 + 冲突兜底；
#   3. Scripts/apply-online-upgrade-preset.sh —— 独立再推导一遍 TAG_GROUP / ARCH /
#      FLAVOR 正则，与上面两处只是「约定一致」，并非同一份代码。
# 现在三者全部调用本库，改名规则只需改这里一处。
#
# 约定：
#   - 全部为纯函数：只读入参与环境变量，不写文件、不写 GITHUB_ENV、不退出进程
#     （需要报错时由调用方决定，函数只通过返回值与 stdout 表达结果）；
#   - 通过 stdout 返回结果，便于 `VAR=$(wrt_xxx ...)` 捕获；
#   - 命名规则本身（各段取值、优先级、大小写）严禁在本轮重构中改动 ——
#     产物名必须与重构前逐字节一致，验证方式见 Scripts/ci/verify-artifact-naming.sh。

# ---- 内部工具 ---------------------------------------------------------------

# 架构段必须是 luci-app-online-upgrade `compat::asset_arch()` 认识的架构词，
# 否则插件把资产判成「未声明架构」（arch_check=undeclared），即便机型命中也
# 不允许自动升级。
#   aarch64 —— mediatek/filogic（H5000M、AP3000M），命中 Arch::Aarch64
#   x86-64  —— x86/64，命中 Arch::X86（与 Arch::label() 的 x86_64 等价；用
#              连字符是为了让旧版固件里的 `[A-Za-z0-9-]+` 预设正则继续命中）
wrt_arch_of_device() {
	case "${1:-}" in
		X86) printf '%s' 'x86-64' ;;
		*)   printf '%s' 'aarch64' ;;
	esac
}

# 设备名：配置名首个 '-' 前的段（H5000M / AP3000M / X86），用作固件文件名首段，
# 同一 Release 汇聚多设备时靠它消歧。
wrt_device_of_config() {
	local cfg="${1:-}"
	printf '%s' "${cfg%%-*}"
}

# MT 模式标签（用于 Release body / 配置导出，区分双配置并行编译）。
# 空模式落到字面量 NONE，而不是空串。
wrt_mt_label() {
	local mode="${1:-}"
	if [ -z "$mode" ]; then
		printf '%s' 'NONE'
	else
		printf '%s' "$mode"
	fi
}

# 模组/插件段（固件文件名第二段）：严格按「产品/配置本身」推导，全部 ASCII。
# GitHub 资产名会把中文等非 ASCII 字节化（实测「自用」变成 `.`，产出
# H5000M-.-sysupgrade.bin），既不可读也无法被在线升级插件稳定匹配。
# 优先级：
#   NETMONITOR（自用）→ SelfUse（独立分类，不进入公开 MT5700）
#   NETWIZ 家族       → NetWiz-<组合>（NetWiz 是独立产品，即使内部含
#                       MT / FM350 插件也只属于 NetWiz）
#   FM350 变体        → FM350
#   其余普通配置      → 按 MT_MODE（MT5700 / MT5700M），无 MT 则 BASE
# BASE 是占位段，保证所有变体的文件名都是统一的四段结构。
wrt_flavor_of() {
	local cfg="${1:-}" mode="${2:-}"
	case "$cfg" in
		*-NETMONITOR*)
			printf '%s' 'SelfUse'
			;;
		*-NETWIZ*)
			case "$cfg" in
				*-MT5700M) printf '%s' 'NetWiz-MT5700M' ;;
				*-MT5700)  printf '%s' 'NetWiz-MT5700' ;;
				*-FM350)   printf '%s' 'NetWiz-FM350' ;;
				*)         printf '%s' 'NetWiz' ;;
			esac
			;;
		*-FM350*)
			printf '%s' 'FM350'
			;;
		*)
			case "$mode" in
				MT5700)  printf '%s' 'MT5700' ;;
				MT5700M) printf '%s' 'MT5700M' ;;
				*)       printf '%s' 'BASE' ;;
			esac
			;;
	esac
}

# Release 归组（Tag = <组名>-<YY.MM.DD>），让 Releases 页面按分类归类，
# 同组同一天的全部机型产物汇聚到同一个 Release：
#   WRT_VARIANT 非空 → 按产品/变体组（NetWiz 家族统一归 NetWiz，FM350 / 自用
#                      各自独立成组，NetWiz 绝不与其插件分类交叉）
#   无变体但选了 MT  → 按 MT5700 / MT5700M 成组
#   其余             → BASE 组
wrt_tag_group_of() {
	local variant="${1:-}" mode="${2:-}"
	if [ -n "$variant" ]; then
		printf '%s' "$variant"
	elif [ -n "$mode" ]; then
		printf '%s' "$mode"
	else
		printf '%s' 'BASE'
	fi
}

# Release Tag：<组名>-<YY.MM.DD>。日期只到天（TZ=UTC-8），三个机型的定时 job
# 由同一次触发在同一天内执行，天级时间戳必然一致，因此跨 workflow 也能共享
# 同一 Tag —— gh release 对已存在的 Tag 会把产物追加进既有 Release。
wrt_release_tag_of() {
	printf '%s-%s' "${1:-BASE}" "${2:-}"
}

# 固件统一命名前缀：<机型>-<模组插件>-<架构>-<编译日期>
# 完整文件名 = 前缀 + [-<固件类型>] + .<扩展名>
wrt_artifact_prefix() {
	printf '%s-%s-%s-%s' "${1:-}" "${2:-}" "${3:-}" "${4:-}"
}

# 固件类型识别（顺序即优先级）：明确刷机类型 → UEFI/legacy 区分 → 分片 →
# ISO / VMDK 兜底。用完整文件名判断以便区分 *.iso / *.vmdk，不让两个 ISO
# 撞成同一个名字。
# rootfs / kernel 是编译分片而非可直接刷写的完整固件，由调用方跳过。
wrt_firmware_type() {
	local base="${1:-}"
	case "$base" in
		*sysupgrade*)   printf '%s' 'sysupgrade' ;;
		*factory*)      printf '%s' 'factory' ;;
		*initramfs*)    printf '%s' 'initramfs' ;;
		*recovery*)     printf '%s' 'recovery' ;;
		*combined-efi*) printf '%s' 'efi' ;;
		*combined*)     printf '%s' 'combined' ;;
		*rootfs*)       printf '%s' 'rootfs' ;;
		*kernel*)       printf '%s' 'kernel' ;;
		*-efi.iso)      printf '%s' 'efi-iso' ;;
		*.iso)          printf '%s' 'iso' ;;
		*-efi.vmdk)     printf '%s' 'efi-vmdk' ;;
		*.vmdk)         printf '%s' 'vmdk' ;;
		*-efi*)         printf '%s' 'efi' ;;
		*)              printf '%s' 'image' ;;
	esac
}

# 是否为可直接刷写的完整固件（rootfs / kernel 分片不算）。
wrt_is_flashable_type() {
	case "${1:-}" in
		rootfs|kernel) return 1 ;;
		*)             return 0 ;;
	esac
}

# 扩展名：取「第一个点之后」的全部内容，使 *.img.gz 保留 img.gz 而不是 gz。
wrt_ext_of() {
	local base="${1:-}"
	printf '%s' "$(printf '%s' "$base" | cut -d '.' -f 2-)"
}

# 架构段自检：从新文件名里精确剥离出架构段，与期望值比较。
# 不能用 `cut -d '-' -f 3` 取段：机型与模组段都可能自带连字符
# （X86-NetWiz-MT5700、NetWiz-MT5700），按位置切分会把第 3 段切成
# MT5700 / NetWiz 而误报。改为按已知前后缀剥离。
# 返回 0 表示一致，非 0 表示不一致（调用方负责报错）。
wrt_arch_segment_matches() {
	local new_file="${1:-}" device="${2:-}" flavor="${3:-}" date_short="${4:-}" arch="${5:-}"
	local prefix suffix seg
	prefix="$device-$flavor-"
	suffix="-$date_short-"
	seg="${new_file#"$prefix"}"
	seg="${seg%%"$suffix"*}"
	[ "$seg" = "$arch" ]
}

# 冲突兜底用：提取文件系统段（squashfs / ext4），无则返回非 0。
wrt_fs_segment_of() {
	local stem="${1:-}"
	printf '%s' "$(printf '%s' "$stem" | grep -ioE 'squashfs|ext4' | tail -n 1 || true)"
}

# ---- 在线升级预设（luci-app-online-upgrade）推导 ----------------------------

# 模组段正则：FLAVOR 为空或含非 [A-Za-z0-9-] 字符时退回通配。
# 用 FLAVOR 精确锚定变体，否则同一归组里 NetWiz-FM350 与 NetWiz-MT5700 会被
# 同一条正则同时命中，插件按资产顺序取第一个 —— 可能刷错变体。
wrt_flavor_regex() {
	local flavor="${1:-}"
	case "$flavor" in
		'' | *[!A-Za-z0-9-]*) printf '%s' '[A-Za-z0-9-]+' ;;
		*)                   printf '%s' "$flavor" ;;
	esac
}

# 刷机类型段正则：x86 默认取 UEFI 镜像（现代小主机 / 软路由主流引导方式）。
# BIOS/Legacy 引导的机器需把 firmware_pattern 里的 efi 改成 combined ——
# 两种镜像的分区表不同，不能混用。
wrt_type_regex_of_device() {
	case "${1:-}" in
		X86)             printf '%s' 'efi\.img\.gz' ;;
		H5000M|AP3000M)  printf '%s' 'sysupgrade\.bin' ;;
		*)               printf '%s' 'sysupgrade\.bin' ;;
	esac
}

# 资产名正则（写入 /etc/config/online-upgrade 的 firmware_pattern）。
# 日期段用 [0-9]{2}\.[0-9]{2}\.[0-9]{2} 明确锚定：既能被上游 version::pick()
# 解析成日期型版本号，也不会误匹配轮换前遗留的旧格式资产。
# 架构段必须出现：上游 compat::asset_arch() 靠它判定架构，缺了就是
# arch_check=undeclared。架构段放在日期之前，旧的宽松正则
# （[A-Za-z0-9-]+-[0-9]{2}\.[0-9]{2}\.[0-9]{2}-）依然能命中，
# 已刷老固件的设备可直接在线升级到新命名产物。
wrt_asset_pattern() {
	local device="${1:-}" flavor="${2:-}" arch="${3:-}"
	local flavor_re type_re
	flavor_re="$(wrt_flavor_regex "$flavor")"
	type_re="$(wrt_type_regex_of_device "$device")"
	printf '%s' "^${device}-${flavor_re}-${arch}-[0-9]{2}\\.[0-9]{2}\\.[0-9]{2}-${type_re}\$"
}

# Tag 过滤规则（v2.7 起 tag 固定 latest，归组过滤放到独立的 tag_rule）。
wrt_tag_rule() {
	printf '^%s-' "${1:-BASE}"
}
