#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
#
# ===== 产物命名不变性校验 =====
# 用途：证明「重构前后编译产物文件名 / Release Tag / 在线升级预设完全一致」。
#
# 做法：枚举 CONFIG × MT_MODE × WRT_VARIANT 全组合（不是只测现网在用的那几组，
# 而是覆盖每一个分支，含已禁用的 MT5700M 与 NetWiz-MT5700M），对每组：
#   1. 调 Scripts/ci/lib/naming.sh 推导全部命名变量（VARS 行）；
#   2. 对一组固定的编译输出文件名跑完整的重命名 + 架构段自检 + 冲突兜底
#      （RENAME 行）；
#   3. 输出上传白名单 glob / 校验文件命名（KEEP / SUMS 行）；
#   4. 推导在线升级预设的 firmware_pattern 与 tag_rule（PRESET 行）。
# 输出为稳定排序的 TSV，可直接 diff。
#
# 用法：
#   bash Scripts/ci/verify-artifact-naming.sh                 # 打印到 stdout
#   bash Scripts/ci/verify-artifact-naming.sh > new.tsv
#   diff baseline.tsv new.tsv                                # 期望：无差异
#
# 退出码：0 = 全部断言通过；1 = 存在断言失败（架构段不自洽等）。
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/naming.sh
. "$SCRIPT_DIR/lib/naming.sh"

# 固定日期：校验的是命名规则，不是当前时间。取一个真实存在的 YY.MM.DD 形状。
DATE_SHORT="${VERIFY_DATE_SHORT:-26.12.07}"

# 全部机型配置（与 Config/*.txt 一一对应，含已禁用组合）
CONFIGS=(
	H5000M-WIFI-YES
	AP3000M
	X86
	H5000M-WIFI-YES-FM350
	AP3000M-FM350
	X86-FM350
	H5000M-WIFI-YES-NETWIZ-MT5700
	AP3000M-NETWIZ-MT5700
	X86-NETWIZ-MT5700
	H5000M-WIFI-YES-NETWIZ-MT5700M
	AP3000M-NETWIZ-MT5700M
	X86-NETWIZ-MT5700M
	H5000M-WIFI-YES-NETWIZ-FM350
	AP3000M-NETWIZ-FM350
	X86-NETWIZ-FM350
	H5000M-WIFI-YES-NETMONITOR
)
MT_MODES=("" MT5700 MT5700M)
VARIANTS=("" FM350 NetWiz 自用)

# 覆盖 wrt_firmware_type 全部分支的代表性编译输出文件名
SOURCES=(
	"openwrt-mediatek-filogic-h5000m-squashfs-sysupgrade.bin"
	"openwrt-mediatek-filogic-h5000m-squashfs-factory.bin"
	"openwrt-mediatek-filogic-h5000m-initramfs-kernel.bin"
	"openwrt-mediatek-filogic-h5000m-recovery.bin"
	"immortalwrt-x86-64-generic-squashfs-combined-efi.img.gz"
	"immortalwrt-x86-64-generic-squashfs-combined.img.gz"
	"immortalwrt-x86-64-generic-squashfs-rootfs.img.gz"
	"immortalwrt-x86-64-generic-squashfs-kernel.bin"
	"immortalwrt-x86-64-generic-efi.iso"
	"immortalwrt-x86-64-generic-iso.iso"
	"immortalwrt-x86-64-generic-efi.vmdk"
	"immortalwrt-x86-64-generic-vmdk.vmdk"
	"immortalwrt-x86-64-generic-ext4-sysupgrade.img.gz"
	"immortalwrt-x86-64-generic-plain.img"
	"mt798x-ram-ddr4-bl2.bin"
)

FAILURES=0
fail() {
	echo "ASSERT-FAILED|$*" >&2
	FAILURES=$((FAILURES + 1))
}

for WRT_CONFIG in "${CONFIGS[@]}"; do
	for MT_MODE in "${MT_MODES[@]}"; do
		for WRT_VARIANT in "${VARIANTS[@]}"; do

			WRT_MT="$(wrt_mt_label "$MT_MODE")"
			WRT_DEVICE="$(wrt_device_of_config "$WRT_CONFIG")"
			WRT_FLAVOR="$(wrt_flavor_of "$WRT_CONFIG" "$MT_MODE")"
			WRT_ARCH="$(wrt_arch_of_device "$WRT_DEVICE")"
			WRT_TAG_GROUP="$(wrt_tag_group_of "$WRT_VARIANT" "$MT_MODE")"
			WRT_RELEASE_TAG="$(wrt_release_tag_of "$WRT_TAG_GROUP" "$DATE_SHORT")"

			echo "VARS|$WRT_CONFIG|$MT_MODE|$WRT_VARIANT|$WRT_MT|$WRT_DEVICE|$WRT_FLAVOR|$WRT_ARCH|$WRT_TAG_GROUP|$WRT_RELEASE_TAG"
			echo "TESTCFG|Config-$WRT_CONFIG-$WRT_MT.txt"

			# ---- 重命名：与「整理并打包固件」同一套判定 ----
			for BASE in "${SOURCES[@]}"; do
				case "$BASE" in
					*.bin|*.img|*.gz|*.iso|*.vmdk) ;;
					*) continue ;;
				esac

				TYPE="$(wrt_firmware_type "$BASE")"
				wrt_is_flashable_type "$TYPE" || continue

				EXT="$(wrt_ext_of "$BASE")"
				STEM="${BASE%.*}"
				NEW_BASE="$(wrt_artifact_prefix "$WRT_DEVICE" "$WRT_FLAVOR" "$WRT_ARCH" "$DATE_SHORT")-$TYPE"
				NEW_FILE="$NEW_BASE.$EXT"

				if wrt_arch_segment_matches "$NEW_FILE" "$WRT_DEVICE" "$WRT_FLAVOR" "$DATE_SHORT" "$WRT_ARCH"; then
					ARCH_OK=ok
				else
					ARCH_OK="MISMATCH"
					fail "架构段不自洽：$NEW_FILE（期望 $WRT_ARCH）"
				fi

				FS="$(wrt_fs_segment_of "$STEM")"
				NEW_FILE_FS=""
				[ -n "$FS" ] && NEW_FILE_FS="$NEW_BASE-$FS.$EXT"

				echo "RENAME|$WRT_CONFIG|$MT_MODE|$WRT_VARIANT|$BASE|$NEW_FILE|$NEW_FILE_FS|$ARCH_OK"
			done

			PREFIX="$(wrt_artifact_prefix "$WRT_DEVICE" "$WRT_FLAVOR" "$WRT_ARCH" "$DATE_SHORT")"
			echo "KEEP|$WRT_CONFIG|$MT_MODE|$WRT_VARIANT|$PREFIX-*"
			echo "SUMS|sha256sums|$PREFIX-*.sha256"

			PATTERN="$(wrt_asset_pattern "$WRT_DEVICE" "$WRT_FLAVOR" "$WRT_ARCH")"
			TAG_RULE="$(wrt_tag_rule "$WRT_TAG_GROUP")"
			echo "PRESET|$WRT_CONFIG|$MT_MODE|$WRT_VARIANT|$PATTERN|$TAG_RULE"
		done
	done
done

if [ "$FAILURES" -gt 0 ]; then
	echo "命名校验失败：${FAILURES} 处断言未通过" >&2
	exit 1
fi
exit 0
