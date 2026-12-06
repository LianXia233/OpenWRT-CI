#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
#
# ===== 发布固件到 Release =====
# 由 WRT-CORE.yml「发布固件到 Release」步骤调用（原为内联 shell，现抽为脚本）。
#
# 为什么用原生 gh CLI 而不是 softprops/action-gh-release：后者在并发上传多文件
# 时偶发 GitHub 服务端断连（`other side closed`），导致「编译成功但发布标红」的
# 假失败。gh CLI 多个 job 并行调用时对同一 Tag 天然幂等（已存在则 create 报错 +
# 复用；产物 upload --clobber 追加/覆盖既有文件），并单文件串行上传 + 失败重试。
#
# Tag 按产品/变体分类归组：<组名>-<YY.MM.DD>。同组同一天的多个机型 job 共享
# 同一 Tag，产物追加进同一个 Release，Releases 页面即按 NetWiz / MT5700 /
# MT5700M / FM350 / 自用 / BASE 天然归类。
#
# body 为结构化 Markdown，分四段：
#   ① 头部说明（本组定位）；
#   ② 下载一览 —— 产物上传完成后从 Release 现有资产反向生成、按机型分节；
#   ③ 组别速查 / 默认出厂参数 / 本批构建信息；
#   ④ 插件清单折叠块（details）。
#
# 注意：原内联脚本里的 GHA 表达式（${{env.X}}）在抽成独立脚本后不再由 Actions
# 展开，改为直接读同名环境变量 —— 两者取值完全等价（workflow 已把 inputs 落到
# job 级 env）。正文模板中的 ${{...}} 占位统一改写为 $VAR 形式。
set -euo pipefail

: "${WRT_TAG_GROUP:?缺少 WRT_TAG_GROUP}"
: "${WRT_RELEASE_TAG:?缺少 WRT_RELEASE_TAG}"
: "${WRT_DEVICE:?缺少 WRT_DEVICE}"
: "${WRT_FLAVOR:?缺少 WRT_FLAVOR}"
: "${WRT_ARCH:?缺少 WRT_ARCH}"
: "${WRT_DATE_SHORT:?缺少 WRT_DATE_SHORT}"

BODY_HEAD="${WRT_TAG_GROUP}_head.md"
BODY_TAIL="${WRT_TAG_GROUP}_tail.md"
BODY_DL="${WRT_TAG_GROUP}_dl.md"
BODY="${WRT_TAG_GROUP}_body.md"

PREFIX="${WRT_DEVICE}-${WRT_FLAVOR}-${WRT_ARCH}-${WRT_DATE_SHORT}"

# ① 头部说明。heredoc 定界符不加引号：模板里的 $VAR 需要由 bash 展开。
cat > "$BODY_HEAD" <<EOF
> 同一天内全部机型的 **${WRT_TAG_GROUP}** 分类固件汇聚于此，下方「下载一览」按机型分节。本仓库 Releases 按「产品/配置本身」分类，认准组名下载即可。

EOF

# ② 尾部静态说明
cat > "$BODY_TAIL" <<EOF
## 🗂️ 组别速查

| 组名 | 适用场景 |
| :--- | :--- |
| \`NetWiz\` | NetWiz 网络配置向导（独立产品：\`NetWiz-MT5700\` / \`NetWiz-MT5700M\` / \`NetWiz-FM350\` 全部归此组，即使含 MT / FM350 插件也不进入对应插件分类） |
| \`MT5700\` | 普通 MT5700 模组方案（方案 B，单包内置 Rust 后端，仅非 NetWiz 产品） |
| \`MT5700M\` | 普通 MT5700M 模组方案（方案 A，含短信与 AT 守护，仅非 NetWiz 产品） |
| \`FM350\` | 普通 Fibocom FM350-GL 模组管理（RNDIS 数据通道，仅非 NetWiz 产品） |
| \`自用\` | 个人自用配置（H5000M + NetMonitor 网络监控 + Taygedo 签到，MT5700 方案，不进入公开 MT5700 分类） |
| \`BASE\` | 无变体基础构建（手动触发） |

## ⚙️ 默认出厂参数

| 项目 | 值 |
| :--- | :--- |
| 后台地址 | \`${WRT_IP:-}\` |
| 后台密码 | \`${WRT_PW:-}\` |
| Wi-Fi | \`${WRT_SSID:-}\` / \`${WRT_WORD:-}\`（WPA 混合加密） |

## 🔧 本批构建信息

> 多机型产物追加进同一 Release 时，本节为最后完成机型的数据，仅作参考。

- 源码：\`${WRT_REPO:-}\`（\`${WRT_BRANCH:-}\` @ \`${WRT_HASH:-}\`）
- 配置：\`${WRT_CONFIG:-}\` · MT 模式：\`${WRT_MT:-}\` · 归组：\`${WRT_TAG_GROUP}\`
- 平台：\`${WRT_TARGET:-}\` · 内核：\`${WRT_KVER:-}\`

<details>
<summary>插件清单（点开展开）</summary>

${WRT_LIST_MD:-（未采集到插件清单）}

</details>
EOF

# ③ 创建 / 复用 Release（同组同日多 job 追加：已存在则复用）。
#    先以「头部 + 尾部」占位并创建，产物上传完成后④再重写完整 body ——
#    即使本 job 上传中途失败，页面也保留完整的组别说明。
cat "$BODY_HEAD" "$BODY_TAIL" > "$BODY"
if gh release view "$WRT_RELEASE_TAG" >/dev/null 2>&1; then
	echo "Release 已存在（$WRT_RELEASE_TAG），追加产物"
else
	gh release create "$WRT_RELEASE_TAG" --notes-file "$BODY"
fi

# 产物上传：单文件串行 + 失败重试（最多 5 次，间隔 5s），规避服务端断连。
# upload 已在打包阶段净化，这里再加一道命名白名单，只上传本次机型 / 日期的
# 固件及其 <固件名>.sha256 校验文件（两者都以机型前缀开头，同一 glob 覆盖），
# 杜绝非固件资产混入 Release。
upload_with_retry() {
	local file="$1" attempt=0
	until gh release upload --clobber "$WRT_RELEASE_TAG" "$file"; do
		attempt=$((attempt + 1))
		if [ "$attempt" -ge 5 ]; then
			echo "::error::上传失败（已重试 5 次）：$file"
			exit 1
		fi
		echo "上传 $file 失败（第 ${attempt} 次，5s 后重试）..."
		sleep 5
	done
}

for f in ./wrt/upload/"$PREFIX"-*.*; do
	[ -f "$f" ] || continue
	upload_with_retry "$f"
done

# SHA256 校验总表：同组同日多机型 job 共享同一 Tag，直接上传会被后完成的 job
# --clobber 覆盖、丢掉其它机型的条目。先下载已有表、按「文件名」去重合并
# （本次结果覆盖同名旧条目），再上传。每个固件的 <固件名>.sha256 已在上面的
# 白名单循环里随固件上传，文件名唯一、不会互相覆盖，是插件校验的主路径；
# 总表主要供人工 sha256sum -c 使用，即使被覆盖也不影响在线升级。
CHK="./wrt/upload/sha256sums"
if [ -f "$CHK" ]; then
	mkdir -p ./chk_prev
	gh release download "$WRT_RELEASE_TAG" --pattern sha256sums --dir ./chk_prev --clobber >/dev/null 2>&1 || true
	if [ -f ./chk_prev/sha256sums ]; then
		awk 'NF >= 2 { line[$2] = $0 } END { for (k in line) print line[k] }' \
			./chk_prev/sha256sums "$CHK" | sort -k2,2 > "${CHK}.merged"
		mv -f "${CHK}.merged" "$CHK"
	fi
	upload_with_retry "$CHK"
fi

# ④ 下载一览：从 Release 现有资产反向生成，按机型分节（含同组其他 job 已追加
#    的产物）。读取 Release 全量资产而非本 job 的 upload 目录：无论同组多机型
#    job 谁最后完成，body 都能列出全部机型产物索引，从根上避免「后完成 job
#    覆盖 body 后只见自己文件」。
: > "$BODY_DL"
{
	echo "## 📦 下载一览（按机型）"
	echo
	echo "> 文件命名：\`<机型>-<模组插件>-<架构>-<编译日期>-<固件类型>.<扩展名>\`（如 \`H5000M-NetWiz-MT5700-aarch64-26.11.09-sysupgrade.bin\`）。日期段 \`YY.MM.DD\` 即编译日期，也是 \`luci-app-online-upgrade\` 从资产名解析出的版本号；与「用途」列对照选择即可。"
	echo
	echo "> 本 Release 只收录可直接刷写的完整固件镜像，以及每个固件对应的 SHA256 校验文件（\`sha256sums\` 总表与 \`<固件名>.sha256\`）；不含编译配置、插件清单、内核 / 根文件系统分片等辅助文件。校验文件按重命名后的固件名生成，可用 \`sha256sum -c sha256sums\` 人工核对，\`luci-app-online-upgrade\` 的 \`expected_sha256\` 留空时也会自动读取。"
	echo
} >> "$BODY_DL"

declare -A ROWS=()
while IFS=$'\t' read -r NAME SIZE URL; do
	[ -n "${NAME:-}" ] || continue
	# 新命名以机型前缀开头；Config-* / immortalwrt-* 分支仅为兼容轮换前遗留的
	# 历史资产，新 Release 已不再产出这类文件。
	case "$NAME" in
		H5000M-*|Config-H5000M-*)               DEV=H5000M ;;
		AP3000M-*|Config-AP3000M-*)             DEV=AP3000M ;;
		X86-*|Config-X86-*|immortalwrt-x86-64-*) DEV=X86 ;;
		*)                                      DEV=通用 ;;
	esac
	# 用途识别顺序即优先级：明确刷机类型 → rootfs / kernel（含 rootfs.img.gz 等，
	# 必须先于 .img.gz / .iso 等扩展名兜底判断）→ 安装镜像 / 虚拟盘 → 辅助文本
	case "$NAME" in
		sha256sums)    USE="SHA256 校验总表（sha256sum -c）" ;;
		*.sha256)      USE="SHA256 校验值（对应同名固件）" ;;
		*sysupgrade*)  USE="sysupgrade 升级包（保留配置）" ;;
		*factory*)     USE="factory 全新刷机包" ;;
		*initramfs*)   USE="initramfs 临时引导" ;;
		*recovery*)    USE="recovery 救砖包" ;;
		*rootfs*)      USE="rootfs 根文件系统" ;;
		*kernel*)      USE="内核镜像" ;;
		*-efi-iso.iso) USE="UEFI 安装镜像（光盘 / U 盘）" ;;
		*-efi.iso)     USE="UEFI 安装镜像（光盘 / U 盘）" ;;
		*.iso)         USE="BIOS/Legacy 安装镜像（光盘 / U 盘）" ;;
		*-efi.vmdk)    USE="UEFI 虚拟盘（VMware）" ;;
		*.vmdk)        USE="BIOS/Legacy 虚拟盘（VMware）" ;;
		*-efi.img.gz)  USE="UEFI 磁盘镜像（balenaEtcher / dd 写入）" ;;
		*.img.gz)      USE="BIOS/Legacy 磁盘镜像（balenaEtcher / dd 写入）" ;;
		*-efi*)        USE="UEFI 镜像" ;;
		*combined*)    USE="BIOS/Legacy 磁盘镜像" ;;
		Config-*)      USE="编译配置（历史资产）" ;;
		*.manifest)    USE="内置插件清单（历史资产）" ;;
		*)             USE="固件文件" ;;
	esac
	# 体积：≥1MB 显示 MB（一位小数），<1MB 显示 KB（manifest 等小文件）
	if [ "$SIZE" -lt 1048576 ]; then
		SZ="$(( SIZE / 1024 )) KB"
	else
		SZ="$(awk -v s="$SIZE" 'BEGIN{printf "%.1f", s/1048576}') MB"
	fi
	ROWS[$DEV]+="| [\`$NAME\`]($URL) | ${SZ} | ${USE} |"$'\n'
done < <(gh release view "$WRT_RELEASE_TAG" --json assets \
           --jq '.assets | sort_by(.name) | .[] | [.name, (.size | tostring), .downloadUrl] | @tsv')

for DEV in H5000M AP3000M X86 通用; do
	[ -n "${ROWS[$DEV]:-}" ] || continue
	case "$DEV" in
		H5000M)  HEADING="H5000M（Hiveton 5G CPE · MT7987A）" ;;
		AP3000M) HEADING="AP3000M（AirPi · MT7981B）" ;;
		X86)     HEADING="X86（x86_64 虚拟机 / 软路由）" ;;
		*)       HEADING="通用" ;;
	esac
	{
		echo "### ${HEADING}"
		echo
		echo "| 文件 | 大小 | 用途 |"
		echo "| :--- | ---: | :--- |"
		printf '%s' "${ROWS[$DEV]}"
		echo
	} >> "$BODY_DL"
done

# ⑤ 组装完整 body 并更新；标题同步美化（Releases 列表页显示中文组名）
case "$WRT_TAG_GROUP" in
	NetWiz)  TITLE="NetWiz 网络配置向导" ;;
	MT5700)  TITLE="MT5700 模组方案" ;;
	MT5700M) TITLE="MT5700M 模组方案" ;;
	FM350)   TITLE="FM350 模组方案" ;;
	自用)    TITLE="自用构建" ;;
	BASE)    TITLE="基础构建" ;;
	*)       TITLE="$WRT_TAG_GROUP" ;;
esac
cat "$BODY_HEAD" "$BODY_DL" "$BODY_TAIL" > "$BODY"
gh release edit "$WRT_RELEASE_TAG" --title "${TITLE} · ${WRT_RELEASE_TAG#*-}" --notes-file "$BODY"
rm -f "$BODY_HEAD" "$BODY_TAIL" "$BODY_DL" "$BODY"
