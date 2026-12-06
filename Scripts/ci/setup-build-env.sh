#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
#
# ===== 初始化编译环境 =====
# 由 WRT-CORE.yml「初始化编译环境」步骤调用（原为内联 shell，现抽为脚本）。
#
# 上游依赖约 661 MB，正常 3~5 分钟。2026-11-07 的失败形式是：镜像探测时吞吐
# 正常，随后 bulk 下载断连，job 拖到 60~106 分钟后被 runner 判定通信超时，日志
# 整段丢失（连失败点都看不到）。这里给整体一个硬上限（脚本内 25 分钟/次 × 2 次），
# 宁可早失败保留日志，也不让它无界挂死。
set -uo pipefail

: "${GITHUB_WORKSPACE:?必须在 GitHub Actions 环境中运行}"
export DEBIAN_FRONTEND=noninteractive

# 托管 runner 的 apt 镜像（azure.archive.ubuntu.com）偶发单包卡死：
# 2026-11-06 定时编译的 job 大量停在依赖下载阶段（实测单个包等待 549 s，整步
# 40 分钟以上，而正常仅 3.5 分钟），最终被 runner 通信超时终止、连日志都没留下。
# 卡住的连接 30 s 后放弃并重试，不再无限等待。
#
# 必须写进 apt.conf.d 而不是只加在命令行 -o 参数上：上游
# init_build_environment.sh 自己调 apt，读不到本步骤的参数，那 661 MB 的依赖
# 下载才是真正会卡死的地方。
sudo tee /etc/apt/apt.conf.d/99-ci-transfer-guard >/dev/null <<'EOF'
Acquire::http::Timeout "30";
Acquire::https::Timeout "30";
Acquire::http::Connection-Timeout "15";
Acquire::Retries "5";
Acquire::http::Pipeline-Depth "0";
DPkg::Lock::Timeout "120";
EOF

# 失败重试时换一条链路：探测只反映步骤开始那一瞬的吞吐，2026-11-07 的故障正是
# 「探测正常、随后 bulk 下载断连」，只在开始时择优一次覆盖不了这种退化。
switch_apt_mirror() {
	local target
	if [ "${APT_MIRROR:-azure}" = "archive" ]; then
		target="azure"
	else
		target="archive"
	fi
	echo "切换 apt 主镜像：${APT_MIRROR:-azure} → ${target}" >&2
	if [ "$target" = "archive" ]; then
		printf '%s\t%s\n' \
			'https://archive.ubuntu.com/ubuntu/' 'priority:1' \
			'https://security.ubuntu.com/ubuntu/' 'priority:2' \
			'http://azure.archive.ubuntu.com/ubuntu/' 'priority:3' \
			| sudo tee /etc/apt/apt-mirrors.txt >/dev/null
		sudo sed -i \
			's|http://azure\.archive\.ubuntu\.com/ubuntu/|https://archive.ubuntu.com/ubuntu/|g' \
			/etc/apt/sources.list /etc/apt/sources.list.d/*.sources 2>/dev/null || true
	else
		printf '%s\t%s\n' \
			'http://azure.archive.ubuntu.com/ubuntu/' 'priority:1' \
			'https://security.ubuntu.com/ubuntu/' 'priority:2' \
			'https://archive.ubuntu.com/ubuntu/' 'priority:3' \
			| sudo tee /etc/apt/apt-mirrors.txt >/dev/null
		sudo sed -i \
			's|https://archive\.ubuntu\.com/ubuntu/|http://azure.archive.ubuntu.com/ubuntu/|g' \
			/etc/apt/sources.list /etc/apt/sources.list.d/*.sources 2>/dev/null || true
	fi
	echo "APT_MIRROR=${target}" >> "$GITHUB_ENV"
}

# `timeout` 只给直接子进程（bash）发信号，脚本里的 apt/dpkg 会成为孤儿继续持锁
# 并占用日志管道 —— 2026-11-07 的 60~106 分钟挂死正是这种形态。重试前必须按
# 名字清掉，否则第二次会卡在 dpkg 锁上。
kill_stalled_init() {
	sudo pkill -9 -f '/tmp/init_build_environment.sh' 2>/dev/null || true
	sudo pkill -9 -x apt 2>/dev/null || true
	sudo pkill -9 -x apt-get 2>/dev/null || true
	sudo pkill -9 -x dpkg 2>/dev/null || true
}

sudo -E apt -yqq purge firefox
# 移除 runner 预置的 google-chrome apt 源：其镜像偶发哈希不一致
# （File has unexpected size / Mirror sync in progress?），会导致 `apt update`
# 返回非零并中断整个初始化步骤。
sudo rm -f /etc/apt/sources.list.d/google-chrome*.list
sudo -E apt -yqq update || sudo -E apt -yqq update
# 不做 full-upgrade / autoremove：托管 runner 每次全量升级要数分钟，
# 对 OpenWrt 编译零收益，属于纯耗时项
sudo -E apt -yqq autoclean
sudo -E apt -yqq clean
sudo -E apt -yqq install dos2unix libfuse-dev ccache

# 上游脚本已由「下载 init_build_environment.sh（FluxDown）」步骤落盘（Range 探测
# + 单连接回退 + 尺寸复核），这里只复核文件非空。
[ -s /tmp/init_build_environment.sh ] || {
	echo "::error::init_build_environment.sh 缺失或为空" >&2
	exit 1
}

# 上游 check_system() 的代号白名单只到 noble，26.04 会直接 exit 1；
# 注入兼容补丁，把脚本内代号映射为已验证的 noble 参数集（补丁幂等）。
python3 "$GITHUB_WORKSPACE/.github/scripts/patch-init-env.py"

# 上游脚本第一步是 `apt full-upgrade -y`：每天全量升级宿主，下载量大、版本还随
# 镜像漂移，而托管 runner 镜像本身已是近期更新，apt install 也会按需升级依赖，
# 这一步对编译零收益却放大失败面。命中则注释掉，未命中（上游改写法）则保留
# 原行为并告警，不硬失败。
if grep -qE '^[[:space:]]*apt full-upgrade -y' /tmp/init_build_environment.sh; then
	sed -i -E \
		's|^([[:space:]]*)apt full-upgrade -y|\1# [CI] 跳过 full-upgrade（见 Scripts/ci/setup-build-env.sh）: apt full-upgrade -y|' \
		/tmp/init_build_environment.sh
	echo "已在初始化脚本中禁用 apt full-upgrade"
else
	echo "::warning::未在 init_build_environment.sh 中定位到 apt full-upgrade，保留上游行为"
fi

# 依赖安装正常 3~5 分钟。单次上限 25 分钟即视为镜像/网络异常：661 MB 在
# 450 kB/s 以上都能下完，更慢的链路即使跑完也会拖垮总时长，第二次换镜像更划算。
# apt 已下好的 .deb 留在 /var/cache/apt/archives，第二次从缺的包继续下，
# 是断点续传而不是从头再来。
INIT_OK=0
for i in 1 2; do
	if sudo timeout --kill-after=30 1500 bash /tmp/init_build_environment.sh; then
		INIT_OK=1
		break
	fi
	echo "init_build_environment 第 ${i} 次失败或超时" >&2
	kill_stalled_init
	pgrep -a apt || true
	if [ "$i" = "1" ]; then
		switch_apt_mirror
	fi
	sleep 10
done
if [ "$INIT_OK" != "1" ]; then
	echo "::error::init_build_environment 连续失败，终止以避免后续编译无谓耗时"
	exit 1
fi

sudo -E systemctl daemon-reload
sudo -E timedatectl set-timezone "Asia/Shanghai"

sudo mkdir -p /mnt/build_wrt
sudo chown "$USER:$USER" /mnt/build_wrt
sudo ln -s /mnt/build_wrt "$GITHUB_WORKSPACE/wrt"
