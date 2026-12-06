#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
#
# ===== 整理并打包固件 =====
# 由 WRT-CORE.yml「整理并打包固件」步骤调用（原为内联 shell，现抽为脚本）。
# 在 OpenWrt 源码树根目录（./wrt/）执行。
#
# 职责：把编译输出整理成可发布的 upload/ 目录。命名规则全部委托
# Scripts/ci/lib/naming.sh，本脚本只负责流程：采集 manifest → 净化 →
# 重命名 → 架构段自检 → 生成校验文件。
#
# 产物命名（严禁在本轮重构中改动）：
#   <机型>-<模组插件>-<架构>-<编译日期>-<固件类型>.<扩展名>
#   例：H5000M-NetWiz-MT5700-aarch64-26.11.09-sysupgrade.bin
#       AP3000M-NetWiz-FM350-aarch64-26.11.09-factory.bin
#       X86-NetWiz-MT5700-x86-64-26.11.09-efi.img.gz
#       H5000M-SelfUse-aarch64-26.11.09-sysupgrade.bin
#
# Releases 只收「可直接刷写的完整镜像」+ 配套 SHA256 校验文件：Config /
# manifest / kernel.bin / rootfs 分片等非固件辅助文件一律不进 upload；
# 校验文件在重命名完成后按新固件名重新生成。
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/naming.sh
. "$SCRIPT_DIR/lib/naming.sh"

: "${WRT_CONFIG:?缺少 WRT_CONFIG}"
: "${WRT_MT:?缺少 WRT_MT}"
: "${WRT_DEVICE:?缺少 WRT_DEVICE}"
: "${WRT_FLAVOR:?缺少 WRT_FLAVOR}"
: "${WRT_ARCH:?缺少 WRT_ARCH}"
: "${WRT_DATE_SHORT:?缺少 WRT_DATE_SHORT}"
: "${WRT_TARGET:?缺少 WRT_TARGET}"

mkdir -p ./upload/

# 编译配置只在 TEST（仅出配置）模式导出供人工核对；正式构建的 Release 只收
# 固件，不再附带 Config-*.txt / manifest 等文本辅助文件。
if [ "${WRT_TEST:-}" = "true" ]; then
	cp -f ./.config "./upload/Config-$WRT_CONFIG-$WRT_MT.txt"
	exit 0
fi

# ---- 采集 manifest 信息 -----------------------------------------------------
echo "WRT_KVER=$(find ./bin/targets/ -type f -name "*.manifest" -exec grep -oP '^kernel - \K[\d\.]+' {} \;)" >> "$GITHUB_ENV"

# 插件清单：从 manifest 提取 LuCI 插件 / 主题名。
# 关键：必须先落到普通 shell 变量再判断 —— GITHUB_ENV 的写入要到下一个 step
# 才对本进程可见，同一 step 内读 $WRT_LIST 拿到的永远是「初始化构建变量」写入的
# 旧值（none），导致 Release 的「插件清单」永远显示「未采集到插件清单」。
WRT_LIST="$(find ./bin/targets/ -type f -name "*.manifest" -exec grep -hoP '^luci-(app|theme)[^ ]*' {} \; | tr '\n' ' ')"
echo "WRT_LIST=$WRT_LIST" >> "$GITHUB_ENV"

# 插件清单转 Markdown 列表（去重排序，几十个包挤一行没法读）。
# GITHUB_ENV 多行值用官方 heredoc 语法写入。
if [ -n "$WRT_LIST" ]; then
	{
		echo "WRT_LIST_MD<<GITHUB_ENV_LIST_EOF"
		printf '%s\n' $WRT_LIST | sort -u | awk '{printf "- `%s`\n", $0}'
		echo "GITHUB_ENV_LIST_EOF"
	} >> "$GITHUB_ENV"
else
	echo "WRT_LIST_MD=（未采集到插件清单）" >> "$GITHUB_ENV"
fi

# 清掉编译辅助文件。注意原生 sha256sums 记录的是「编译输出的原始文件名」，
# 固件重命名后它会全部指向不存在的文件 —— 因此这里一并删掉，稍后在 upload
# 里按重命名后的固件名重新生成。
find ./bin/targets/ -iregex ".*\(buildinfo\|json\|sha256sums\|packages\)$" -exec rm -rf {} +

# ---- 重命名 -----------------------------------------------------------------
PREFIX="$(wrt_artifact_prefix "$WRT_DEVICE" "$WRT_FLAVOR" "$WRT_ARCH" "$WRT_DATE_SHORT")"

for FILE in $(find ./bin/targets/ -type f -iname "*$WRT_TARGET*"); do
	BASE="$(basename "$FILE")"
	case "$BASE" in
		*.bin|*.img|*.gz|*.iso|*.vmdk) ;;  # 固件候选，统一重命名
		*) continue ;;                      # 文本/清单等辅助文件：不搬进 upload
	esac

	TYPE="$(wrt_firmware_type "$BASE")"
	# rootfs / kernel 是编译分片而非可直接刷写的完整固件，不发布
	wrt_is_flashable_type "$TYPE" || continue

	EXT="$(wrt_ext_of "$BASE")"
	STEM="${BASE%.*}"
	NEW_BASE="$PREFIX-$TYPE"
	NEW_FILE="$NEW_BASE.$EXT"

	# 架构段自检：产出文件名第三段必须等于 WRT_ARCH。
	# 历史遗留 bug：X86 资产曾全部标成 aarch64（与声明的 x86-64 不符），导致
	# 升级插件判架构冲突而拒绝升级。这里直接红掉，杜绝「声明与产物不一致」
	# 再次流到 Release。
	if ! wrt_arch_segment_matches "$NEW_FILE" "$WRT_DEVICE" "$WRT_FLAVOR" "$WRT_DATE_SHORT" "$WRT_ARCH"; then
		echo "::error::产物架构段与 WRT_ARCH [$WRT_ARCH] 不一致（文件=$NEW_FILE，机型=$WRT_DEVICE）"
		exit 1
	fi

	# 防冲突兜底：同机型同方案同日期同类型出现多文件时，先追加文件系统段
	# （squashfs / ext4），再不行才追加源文件名短哈希。
	if [ -e "./upload/$NEW_FILE" ]; then
		FS="$(wrt_fs_segment_of "$STEM")"
		if [ -n "$FS" ] && [ ! -e "./upload/$NEW_BASE-$FS.$EXT" ]; then
			NEW_FILE="$NEW_BASE-$FS.$EXT"
		else
			SUFFIX="$(echo "$BASE" | md5sum | cut -c 1-6)"
			NEW_FILE="$NEW_BASE-$SUFFIX.$EXT"
		fi
	fi

	mv -f "$FILE" "./upload/$NEW_FILE"
done

# ---- 净化 -------------------------------------------------------------------
# 过滤非固件小文件：mediatek 目标编译时会把 mt798x-ram-*-bl2 等 DDR 引导辅助
# bin（<1MB，仅供开发者二次拼包，不可直接刷写）输出到 bin/targets，可能被上面
# 的循环当成固件搬进 upload。真正的固件 bin 都是几十 MB，按「.bin 且小于 2MB
# 即非固件」过滤。
find ./upload/ -type f -iname "*.bin" -size -2M -print -delete

# 只保留本次机型 / 本次编译日期、符合新命名规范的完整固件，任何旧格式残留或
# 辅助文本都剔除。校验文件随后按净化后的固件重新生成。
find ./upload/ -maxdepth 1 -type f ! -name "$PREFIX-*" -print -delete

# ---- 生成 SHA256 校验文件 ---------------------------------------------------
# 基于「重命名后的固件名」而非编译原始名：
#   - sha256sums        标准聚合表，sha256sum -c sha256sums 人工校验，也是插件
#                       checksum_asset 的来源（find_sha256_in_text 按目标固件
#                       文件名逐行匹配，故行里必须是新固件名）；
#   - <固件名>.sha256   每个固件一份单哈希文件，插件按 {目标固件名}.sha256 精确
#                       命中，单哈希不会被 extract_single_sha256 判为歧义；同组
#                       多机型 job 追加进同一 Release 时文件名天然唯一，不会像
#                       单份 sha256sums 那样被 --clobber 互相覆盖。
cd ./upload/
: > sha256sums
for FW in "$PREFIX"-*; do
	[ -f "$FW" ] || continue
	case "$FW" in *.sha256|sha256sums) continue ;; esac
	SUM="$(sha256sum "$FW")"
	printf '%s\n' "$SUM" >> sha256sums
	printf '%s\n' "$SUM" > "$FW.sha256"
done
cd ../

echo "==> SHA256 校验：" && cat ./upload/sha256sums

if ! ls ./upload/*.* >/dev/null 2>&1; then
	echo "::error::整理后 upload 为空，本次未产出任何固件"
	exit 1
fi
echo "==> 待发布固件：" && ls -lh ./upload/

make clean -j"$(nproc)"
