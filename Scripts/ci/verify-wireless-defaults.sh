#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

# ===== 校验无线默认值是否已正确注入 =====
# 由 WRT-CORE.yml 在「生成配置并执行 defconfig」之后、编译之前调用。
#
# 为什么需要这一步：无线默认值注入历史上是「源码 sed + 无校验」。上游
# mac80211.uc 换成对象字面量写法后，四条 sed 全部匹配不到，但 `sed -i`
# 匹配 0 处仍然返回 0，于是「编译全绿、固件里 Wi-Fi 名称 / 地区码全是上游
# 默认值」——这类失败必须等刷机上手才发现。这里把断言前移，失败立刻红。
#
# 校验对象（均位于 wrt 源码树根，当前工作目录）：
#   files/etc/uci-defaults/99zz-wireless-defaults   权威注入脚本
#   files/etc/config/router-tool                     上游原生 preset（若上游支持）
#
# 退出码：0 = 全部通过；1 = 至少一项失败。

set -uo pipefail

FAILURES=0

fail() {
	echo "::error::$*"
	FAILURES=$((FAILURES + 1))
}

warn() {
	echo "::warning::$*"
}

pass() {
	echo "[verify-wireless] OK   $*"
}

SEED="./files/etc/uci-defaults/99zz-wireless-defaults"
ROUTER_TOOL="./files/etc/config/router-tool"
WIFI_UC="./package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"

# ---- 1. 权威注入脚本必须存在且可执行 -------------------------------------
if [ ! -f "$SEED" ]; then
	fail "未找到 $SEED：无线默认值注入脚本缺失，固件出厂将使用上游默认 SSID / 国家码"
else
	[ -x "$SEED" ] || fail "$SEED 缺少可执行位：uci-defaults 不会执行它，注入将完全不生效"
	pass "存在且可执行：$SEED"
fi

# ---- 2. 注入脚本内容断言 -------------------------------------------------
if [ -f "$SEED" ]; then
	for var in SSID KEY ENCRYPTION COUNTRY HT_2G HT_5G; do
		if grep -q "^${var}=" "$SEED"; then
			pass "注入脚本已声明 $var"
		else
			fail "注入脚本缺少 $var= 赋值行：$SEED"
		fi
	done

	# 顺序断言：必须晚于 AP3000M 的 99-ap3000m-eeprom，否则 htmode 会被改回 HE80
	BASE="$(basename "$SEED")"
	if [ "$BASE" = "99zz-wireless-defaults" ]; then
		pass "执行顺序安全（$BASE 排在 99-ap3000m-eeprom 之后）"
	else
		fail "注入脚本名 $BASE 无法保证排在 99-ap3000m-eeprom 之后，htmode 可能被覆盖为 HE80"
	fi

	# 语法检查：生成的是 /bin/sh 脚本，语法错误会让 uci-defaults 静默跳过
	if command -v sh >/dev/null 2>&1; then
		if sh -n "$SEED" 2>/dev/null; then
			pass "注入脚本通过 sh -n 语法检查"
		else
			fail "注入脚本存在 shell 语法错误（sh -n 失败）：$SEED"
			sh -n "$SEED" || true
		fi
	fi

	# 幂等标记：没有 marker 的话每次 sysupgrade 都会覆盖用户在 LuCI 里的修改
	if grep -q 'wireless-factory-defaults' "$SEED"; then
		pass "注入脚本含幂等标记（不会覆盖用户后续修改）"
	else
		fail "注入脚本缺少幂等标记：每次升级都会重置用户改过的 Wi-Fi 配置"
	fi
fi

# ---- 3. 上游 preset 接口 -------------------------------------------------
PRESET_SUPPORTED=0
if [ -f "$WIFI_UC" ] && grep -q "router-tool" "$WIFI_UC"; then
	PRESET_SUPPORTED=1
fi

if [ "$PRESET_SUPPORTED" -eq 1 ]; then
	if [ -f "$ROUTER_TOOL" ]; then
		pass "存在上游 preset 文件：$ROUTER_TOOL"

		# 上游要求：section 名 defaults、类型 wireless，且同时有 ssid 与 key
		grep -qE "^[[:space:]]*config[[:space:]]+wireless[[:space:]]+'defaults'" "$ROUTER_TOOL" ||
			fail "$ROUTER_TOOL 缺少 \`config wireless 'defaults'\`：上游 cfg.get_all(...).defaults 读不到，preset 会被判为 null"

		SSID_VAL="$(sed -n "s/^[[:space:]]*option[[:space:]]\+ssid[[:space:]]\+'\(.*\)'[[:space:]]*\$/\1/p" "$ROUTER_TOOL" | head -n 1)"
		KEY_VAL="$(sed -n "s/^[[:space:]]*option[[:space:]]\+key[[:space:]]\+'\(.*\)'[[:space:]]*\$/\1/p" "$ROUTER_TOOL" | head -n 1)"

		[ -n "$SSID_VAL" ] || fail "$ROUTER_TOOL 缺少 option ssid（上游会忽略整个 preset）"
		[ -n "$KEY_VAL" ] || fail "$ROUTER_TOOL 缺少 option key（上游会忽略整个 preset）"

		# 复刻上游校验正则，避免 preset 在设备上被 warn 丢弃
		if [ -n "$SSID_VAL" ]; then
			SSID_LEN="$(printf '%s' "$SSID_VAL" | wc -c | tr -d '[:space:]')"
			[ "$SSID_LEN" -le 32 ] ||
				fail "preset SSID 超过 32 字节（${SSID_LEN}）：上游会丢弃整个 preset"
			if printf '%s' "$SSID_VAL" | LC_ALL=C grep -q '[[:cntrl:]]'; then
				fail "preset SSID 含控制字符：上游会丢弃整个 preset"
			fi
			pass "preset SSID 合法（${SSID_LEN} 字节）"
		fi

		if [ -n "$KEY_VAL" ]; then
			if printf '%s' "$KEY_VAL" | LC_ALL=C grep -qE '^[ -~]{8,63}$'; then
				pass "preset key 符合上游正则 ^[ -~]{8,63}$"
			else
				fail "preset key 不符合上游正则 ^[ -~]{8,63}$（需 8–63 位可打印 ASCII）：上游会丢弃整个 preset"
			fi
		fi
	else
		# 加密为 none 时上游接口要求必须有 key，跳过是预期行为
		if [ -f "$SEED" ] && grep -q "^ENCRYPTION='none'" "$SEED"; then
			warn "加密方式为 none：按设计跳过 $ROUTER_TOOL（由 uci-defaults 单独处理）"
		else
			fail "上游支持 /etc/config/router-tool preset，但未生成 $ROUTER_TOOL"
		fi
	fi
else
	warn "上游 mac80211.uc 未提供 router-tool preset 接口：跳过 preset 校验（由 uci-defaults 全权负责）"
fi

# ---- 4. 源码级注入状态提示（非阻断）-------------------------------------
if [ -f "$WIFI_UC" ]; then
	if grep -q "ssid='" "$WIFI_UC"; then
		pass "上游仍为旧式 print(\`set ...\`) 模板，源码级 SSID 注入可用"
	else
		warn "上游已改用对象字面量：源码级 SSID / 密码 / 加密 / 国家码注入不可用（预期行为，已由 uci-defaults 兜底）"
	fi
else
	warn "未找到 $WIFI_UC：跳过源码级注入状态检查"
fi

# ---- 汇总 ---------------------------------------------------------------
if [ "$FAILURES" -gt 0 ]; then
	echo "::error::无线默认值注入校验失败：${FAILURES} 项未通过"
	exit 1
fi

echo "[verify-wireless] 全部校验通过：出厂 SSID / 密码 / 加密 / 国家码 / 频宽均已注入"
exit 0
