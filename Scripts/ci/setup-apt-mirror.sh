#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
#
# ===== apt 镜像测速与择优 =====
# 由 WRT-CORE.yml「选择 apt 镜像」步骤调用（原为内联 shell，现抽为脚本）。
# 产出 APT_MIRROR（azure|archive）写入 $GITHUB_ENV，供初始化编译环境失败重试时
# 切到另一个源。
#
# 背景：托管 runner 的 azure.archive.ubuntu.com 会间歇性退化到几十 kB/s，而且
# 不报错：内置 /etc/apt/apt-mirrors.txt 只在「镜像出错」时降级，慢而不失败永远
# 不触发它。2026-11-06 的初始化失败全是这一形态 —— 上游脚本要下 661 MB 依赖，
# 实测 50 kB/s 时单个 8.5 MB 的 texlive-binaries 就走掉 3 分钟。
#
# 测速必须带真实体积：早期版本探的是 1.76 MB 的 main/Packages.gz，小文件测的是
# 连接建立而不是持续吞吐。run 124 的实测输出是 azure=45627172 / archive=1045578
# —— 探测把慢镜像判成快 44 倍，而几分钟后同一个 azure 下 bulk .deb 只有约
# 50 kB/s。小文件探测不只是测不出退化，它会主动把慢镜像选进来。
# 这里改用 universe 的 Packages.xz（15.0 MB，apt 自己就要下载）并用 Range 只取
# 前 8 MB：50 kB/s 时 8 MB 要 160 秒，必然超过 --max-time 而现形。
set -uo pipefail

: "${GITHUB_ENV:?必须在 GitHub Actions 环境中运行}"

probe() {
	local sp
	sp=$(curl -sSL -r 0-8388607 -o /dev/null --connect-timeout 10 --max-time 25 \
		-w '%{speed_download}' "$1" 2>/dev/null || true)
	echo "${sp:-0}" | cut -d. -f1
}

# 代号取自 runner 镜像，避免 runner 升级后探测目标 404（404 会让两边都测到 0，
# 判定退回「保持默认」，属安全降级而不是误切换）
. /etc/os-release 2>/dev/null || true
IDX="dists/${VERSION_CODENAME:-resolute}/universe/binary-amd64/Packages.xz"
AZ=$(probe "http://azure.archive.ubuntu.com/ubuntu/${IDX}")
ALT=$(probe "https://archive.ubuntu.com/ubuntu/${IDX}")
AZ=${AZ:-0}
ALT=${ALT:-0}
echo "apt 批量吞吐实测（字节/秒）：azure=${AZ} archive=${ALT}"

# 只在 azure 确实慢、且官方 archive 明显更快时切换；两边都快或都快不动时保持
# 原配置，避免把正常环境改坏。
if [ "$AZ" -lt 300000 ] && [ "$ALT" -ge $((AZ * 2)) ] && [ "$ALT" -ge 300000 ]; then
	echo "azure 吞吐低于 300 kB/s 且 archive 明显更快，改为 archive.ubuntu.com 优先"
	printf '%s\t%s\n' \
		'https://archive.ubuntu.com/ubuntu/' 'priority:1' \
		'https://security.ubuntu.com/ubuntu/' 'priority:2' \
		'http://azure.archive.ubuntu.com/ubuntu/' 'priority:3' \
		| sudo tee /etc/apt/apt-mirrors.txt >/dev/null
	# mirrorlist 只覆盖走 apt-mirrors.txt 的条目；硬编码 azure 的 sources 一并替换，
	# 否则未接 mirrorlist 的源仍会打到慢镜像。
	sudo sed -i \
		's|http://azure\.archive\.ubuntu\.com/ubuntu/|https://archive.ubuntu.com/ubuntu/|g' \
		/etc/apt/sources.list /etc/apt/sources.list.d/*.sources 2>/dev/null || true
	echo "APT_MIRROR=archive" >> "$GITHUB_ENV"
else
	echo "保持 runner 默认镜像配置"
	# 记录当前主镜像，供「初始化编译环境」失败重试时切到另一个源。
	echo "APT_MIRROR=azure" >> "$GITHUB_ENV"
fi
