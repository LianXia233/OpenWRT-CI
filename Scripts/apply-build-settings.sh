#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

#===== 显式配置文件：局域网 / 无线默认值（Config/DEFAULTS.txt）=====
# 优先级：工作流显式传入的 WRT_* 环境变量 > 配置文件默认值 > 脚本内置兜底。
# 配置文件缺失时不报错，直接回落内置兜底（本地手动构建同样可用）。

fail() {
	echo "::error::$*"
	exit 1
}

warn() {
	echo "::warning::$*"
}

info() {
	echo "[apply-build-settings] $*"
}

# DEFAULTS.txt 允许出现的键（白名单，避免配置文件注入任意环境变量）
DEFAULTS_KEYS="LAN_IP LAN_PASSWORD HOST_NAME \
WIFI_SSID WIFI_PASSWORD WIFI_ENCRYPTION WIFI_COUNTRY \
WIFI_2G_MODE WIFI_5G_MODE WIFI_2G_WIDTH WIFI_5G_WIDTH \
WIFI_SSID_WIFI7 WIFI_PASSWORD_WIFI7 WIFI_ENCRYPTION_WIFI7 WIFI_COUNTRY_WIFI7 \
WIFI_2G_MODE_WIFI7 WIFI_5G_MODE_WIFI7 WIFI_2G_WIDTH_WIFI7 WIFI_5G_WIDTH_WIFI7 \
TIMEZONE ZONENAME NTP_SERVERS"

# 严格解析 KEY=VALUE：
#   - 允许单 / 双引号包裹（值内可含空格与 #）
#   - 未加引号时，「空白 + #」之后视为行尾注释
#   - 语法错误直接失败，而不是像裸 `source` 那样静默截断或跳过剩余行
#     （裸 source 下 `WIFI_SSID=My WiFi` 会让整行报错、其后所有变量丢失，
#      最终以空 SSID 注入并「编译全绿」，是最难排查的一类失败）
load_defaults() {
	local file="$1" line lineno=0 key value rest
	while IFS= read -r line || [ -n "$line" ]; do
		lineno=$((lineno + 1))
		line="${line%$'\r'}"
		# 去掉前导空白
		line="${line#"${line%%[![:space:]]*}"}"
		case "$line" in
			'' | '#'*) continue ;;
		esac
		case "$line" in
			[A-Za-z_]*=*) ;;
			*) fail "$file:$lineno 语法错误（期望 KEY=VALUE）：$line" ;;
		esac
		key="${line%%=*}"
		case "$key" in
			*[!A-Za-z0-9_]*) fail "$file:$lineno 非法键名：$key" ;;
		esac
		rest="${line#*=}"
		rest="${rest#"${rest%%[![:space:]]*}"}"
		case "$rest" in
			'"'*)
				value="${rest#\"}"
				value="${value%%\"*}"
				;;
			"'"*)
				value="${rest#\'}"
				value="${value%%\'*}"
				;;
			*)
				# 未加引号：空白 + # 起注释
				value="$(printf '%s' "$rest" | sed 's/[[:space:]][[:space:]]*#.*$//')"
				value="${value%"${value##*[![:space:]]}"}"
				;;
		esac
		case " $DEFAULTS_KEYS " in
			*" $key "*) ;;
			*)
				warn "$file:$lineno 忽略不在白名单内的键：$key"
				continue
				;;
		esac
		printf -v "$key" '%s' "$value"
	done < "$file"
}

SYSTEM_CFG="${GITHUB_WORKSPACE:-.}/Config/DEFAULTS.txt"

# 先快照调用方显式传入的环境变量：DEFAULTS.txt 会写同名变量，
# 不快照的话 CI 传进来的 WIFI_COUNTRY / WIFI_5G_WIDTH 会被配置文件盖掉，
# 与「环境变量 > 配置文件」的既定优先级相反。
declare -A ENV_OVERRIDES=()
for _k in $DEFAULTS_KEYS; do
	if [ -n "${!_k:-}" ]; then
		ENV_OVERRIDES["$_k"]="${!_k}"
	fi
done

if [ -f "$SYSTEM_CFG" ]; then
	load_defaults "$SYSTEM_CFG"
	info "已加载默认值配置：$SYSTEM_CFG"
else
	warn "未找到 $SYSTEM_CFG，回落脚本内置兜底值"
fi

for _k in "${!ENV_OVERRIDES[@]}"; do
	printf -v "$_k" '%s' "${ENV_OVERRIDES[$_k]}"
	info "环境变量覆盖 $_k"
done
unset _k

# 设备 WiFi 世代选择：AP3000M 为 WiFi6（802.11ax），H5000M 为 WiFi7（802.11be）。
# 无线默认值按世代区分（Config/DEFAULTS.txt 中 *_WIFI7 后缀为 WiFi7 专属默认，
# 无后缀为 WiFi6 默认，保持历史兼容）；WRT_DEVICE 由工作流按配置名推导，
# 本地手动构建时回退到 WRT_CONFIG 首段，未知设备一律按 WiFi6 处理。
WRT_DEVICE="${WRT_DEVICE:-${WRT_CONFIG%%-*}}"
if [ "$WRT_DEVICE" = "H5000M" ]; then
	WIFI_SSID="${WIFI_SSID_WIFI7:-$WIFI_SSID}"
	WIFI_PASSWORD="${WIFI_PASSWORD_WIFI7:-$WIFI_PASSWORD}"
	WIFI_ENCRYPTION="${WIFI_ENCRYPTION_WIFI7:-$WIFI_ENCRYPTION}"
	WIFI_COUNTRY="${WIFI_COUNTRY_WIFI7:-$WIFI_COUNTRY}"
	WIFI_2G_MODE="${WIFI_2G_MODE_WIFI7:-$WIFI_2G_MODE}"
	WIFI_5G_MODE="${WIFI_5G_MODE_WIFI7:-$WIFI_5G_MODE}"
	WIFI_2G_WIDTH="${WIFI_2G_WIDTH_WIFI7:-$WIFI_2G_WIDTH}"
	WIFI_5G_WIDTH="${WIFI_5G_WIDTH_WIFI7:-$WIFI_5G_WIDTH}"
fi

# 环境变量（CI 输入）优先；未显式提供时取配置文件默认值
WRT_IP="${WRT_IP:-$LAN_IP}"
WRT_PW="${WRT_PW:-$LAN_PASSWORD}"
WRT_NAME="${WRT_NAME:-$HOST_NAME}"
WRT_SSID="${WRT_SSID:-$WIFI_SSID}"
WRT_WORD="${WRT_WORD:-$WIFI_PASSWORD}"
WRT_THEME="${WRT_THEME:-vantage}"
# 系统时钟：默认北京时间（CST-8 / Asia/Shanghai），可经 Config/DEFAULTS.txt 覆盖
TIMEZONE="${TIMEZONE:-CST-8}"
ZONENAME="${ZONENAME:-Asia/Shanghai}"
# NTP 服务器列表（空格分隔）：工作流输入 / Config/DEFAULTS.txt 可覆盖，默认即指定三节点
NTP_SERVERS="${NTP_SERVERS:-ntp.tencent.com time.cloudflare.com ntp.aliyun.com}"
# 无线策略（沿用原硬编码默认，现可经配置文件覆盖）
WIFI_ENCRYPTION="${WIFI_ENCRYPTION:-psk-mixed}"
WIFI_COUNTRY="${WIFI_COUNTRY:-CN}"
WIFI_2G_MODE="${WIFI_2G_MODE:-AX}"
WIFI_5G_MODE="${WIFI_5G_MODE:-AX}"
WIFI_2G_WIDTH="${WIFI_2G_WIDTH:-40}"
WIFI_5G_WIDTH="${WIFI_5G_WIDTH:-160}"

# 频宽数值 -> htmode 字符串
# 世代前缀：AX（WiFi6/802.11ax）→ HE，BE（WiFi7/802.11be）→ EHT；
# 2.4G / 5G 同步同一 WiFi 版本：AP3000M 双频 AX，H5000M 双频 BE。
case "$WIFI_2G_MODE" in
	BE) WIFI_2G_HTMODE="EHT${WIFI_2G_WIDTH}" ;;
	*)  WIFI_2G_HTMODE="HE${WIFI_2G_WIDTH}" ;;
esac
case "$WIFI_5G_MODE" in
	BE) WIFI_5G_HTMODE="EHT${WIFI_5G_WIDTH}" ;;
	*)  WIFI_5G_HTMODE="HE${WIFI_5G_WIDTH}" ;;
esac

# ===== 无线参数校验（非法值在编译期就红掉，而不是产出一台连不上的路由器）=====
# 校验口径与上游 mac80211.uc 的 build-time preset 校验保持一致：
#   SSID ≤ 32 字节且不含控制字符；key 为 8–63 位可打印 ASCII。
validate_wireless() {
	local ssid_bytes key_len

	[ -n "$WRT_SSID" ] || fail "Wi-Fi 名称为空：请检查 Config/DEFAULTS.txt 的 WIFI_SSID 或工作流输入 WRT_SSID"

	ssid_bytes="$(printf '%s' "$WRT_SSID" | wc -c | tr -d '[:space:]')"
	[ "$ssid_bytes" -le 32 ] ||
		fail "Wi-Fi 名称超过 32 字节（当前 ${ssid_bytes} 字节）：$WRT_SSID"

	if printf '%s' "$WRT_SSID" | LC_ALL=C grep -q '[[:cntrl:]]'; then
		fail "Wi-Fi 名称含控制字符（换行 / 制表符等）：$WRT_SSID"
	fi

	# uci 配置与本脚本生成的 shell 片段都用单引号包裹取值，
	# 这两个字符无法安全转义，直接拒绝并给出明确提示。
	case "$WRT_SSID" in
		*\'* | *\\*) fail "Wi-Fi 名称含不支持的字符（' 或 \\）：$WRT_SSID" ;;
	esac
	case "$WRT_WORD" in
		*\'* | *\\*) fail "Wi-Fi 密码含不支持的字符（' 或 \\）" ;;
	esac

	if [ "$WIFI_ENCRYPTION" != "none" ]; then
		key_len="${#WRT_WORD}"
		[ "$key_len" -ge 8 ] && [ "$key_len" -le 63 ] ||
			fail "Wi-Fi 密码长度必须在 8–63 位之间（当前 ${key_len} 位）；加密方式为 none 时才允许留空"
		printf '%s' "$WRT_WORD" | LC_ALL=C grep -qE '^[ -~]+$' ||
			fail "Wi-Fi 密码含非可打印 ASCII 字符（仅支持 0x20–0x7E）"
	fi

	printf '%s' "$WIFI_COUNTRY" | grep -qE '^[A-Z]{2}$' ||
		fail "国家 / 地区码必须是 2 位大写字母（当前：$WIFI_COUNTRY），例如 CN / US / JP"

	case "$WIFI_ENCRYPTION" in
		none | psk | psk2 | psk-mixed | sae | sae-mixed | \
		psk+ccmp | psk2+ccmp | psk-mixed+ccmp | sae+ccmp | sae-mixed+ccmp | \
		psk+tkip | psk2+tkip | psk-mixed+tkip) ;;
		*) fail "不支持的加密方式：$WIFI_ENCRYPTION（可选 none / psk / psk2 / psk-mixed / sae / sae-mixed 及其 +ccmp / +tkip 变体）" ;;
	esac

	local w
	for w in "$WIFI_2G_WIDTH" "$WIFI_5G_WIDTH"; do
		case "$w" in
			20 | 40 | 80 | 160 | 320) ;;
			*) fail "不支持的频宽：$w（可选 20 / 40 / 80 / 160 / 320，单位 MHz）" ;;
		esac
	done

	for m in "$WIFI_2G_MODE" "$WIFI_5G_MODE"; do
		case "$m" in
			AX | BE) ;;
			*) fail "不支持的 Wi-Fi 版本：$m（可选 AX = 802.11ax / BE = 802.11be）" ;;
		esac
	done

	printf '%s' "$WRT_NAME" | grep -qE '^[A-Za-z0-9][A-Za-z0-9-]*$' ||
		fail "主机名只能由字母、数字与连字符组成且不能以连字符开头（当前：$WRT_NAME）"

	printf '%s' "$WRT_IP" | grep -qE '^([0-9]{1,3}\.){3}[0-9]{1,3}$' ||
		fail "后台地址必须是 IPv4 点分十进制（当前：$WRT_IP）"
}

validate_wireless
info "无线参数校验通过：SSID=$WRT_SSID 国家码=$WIFI_COUNTRY 加密=$WIFI_ENCRYPTION 2.4G=$WIFI_2G_HTMODE 5G=$WIFI_5G_HTMODE"
# NTP / 时区校验：仅允许安全字符，避免注入 uci-defaults / config_generate
[ -n "$NTP_SERVERS" ] || fail "NTP_SERVERS 不能为空"
_seen_ntp=" "
for _srv in $NTP_SERVERS; do
	printf '%s' "$_srv" | grep -qE '^[A-Za-z0-9][A-Za-z0-9.-]*$' ||
		fail "NTP 服务器地址非法：$_srv（仅允许字母、数字、点与连字符）"
	case "$_seen_ntp" in
		*" $_srv "*)
			fail "NTP 服务器重复：$_srv"
			;;
	esac
	_seen_ntp="${_seen_ntp}${_srv} "
done
unset _srv _seen_ntp

printf '%s' "$TIMEZONE" | grep -qE '^[A-Za-z0-9_+/-]+$' ||
	fail "TIMEZONE 非法：$TIMEZONE（示例：CST-8）"
printf '%s' "$ZONENAME" | grep -qE '^[A-Za-z0-9_+/-]+$' ||
	fail "ZONENAME 非法：$ZONENAME（示例：Asia/Shanghai）"

# 把解析后的最终值回写 GITHUB_ENV：后续步骤（如 Release 说明）展示实际生效值
if [ -n "${GITHUB_ENV:-}" ]; then
	{
		echo "WRT_IP=$WRT_IP"
		echo "WRT_PW=$WRT_PW"
		echo "WRT_NAME=$WRT_NAME"
		echo "WRT_SSID=$WRT_SSID"
		echo "WRT_WORD=$WRT_WORD"
		echo "WRT_THEME=$WRT_THEME"
		echo "WIFI_ENCRYPTION=$WIFI_ENCRYPTION"
		echo "WIFI_COUNTRY=$WIFI_COUNTRY"
		echo "WIFI_2G_HTMODE=$WIFI_2G_HTMODE"
		echo "WIFI_5G_HTMODE=$WIFI_5G_HTMODE"
		echo "WRT_TIMEZONE=$TIMEZONE"
		echo "WRT_ZONENAME=$ZONENAME"
		echo "WRT_NTP_SERVERS=$NTP_SERVERS"
	} >> "$GITHUB_ENV"
fi

#移除luci-app-attendedsysupgrade
# 用 find -print0 | xargs -0 -r：find 无结果时不执行 sed（-r），避免 sed 缺文件
# 参数时退化为读 stdin；-print0/-0 保证含空格路径也不会被拆词
find ./feeds/luci/collections/ -type f -name "Makefile" -print0 | xargs -0 -r sed -i "/attendedsysupgrade/d"
#修改默认主题
find ./feeds/luci/collections/ -type f -name "Makefile" -print0 | xargs -0 -r sed -i "s/luci-theme-bootstrap/luci-theme-$WRT_THEME/g"
#修改immortalwrt.lan关联IP
find ./feeds/luci/modules/luci-mod-system/ -type f -name "flash.js" -print0 | xargs -0 -r sed -i "s/192\.168\.[0-9]*\.[0-9]*/$WRT_IP/g"
#添加编译日期标识
find ./feeds/luci/modules/luci-mod-status/ -type f -name "10_system.js" -print0 | xargs -0 -r sed -i "s/(\(luciversion || ''\))/(\1) + (' \/ ${WRT_MARK:-}-${WRT_DATE:-}')/g"

# ===== 无线默认值注入（三层，缺一不可）=====
# 背景：上游 mac80211.uc 的实现分两代，sed 注入只在旧版上有效。
#   旧版（immortalwrt/immortalwrt@master）：用 print(`set ${si}.ssid='...'`) 模板
#       吐出 uci 命令，`ssid='` / `key='` / `encryption='` / `country='` 可被 sed 命中。
#   新版（VIKINGYFY/immortalwrt@owrt，本仓库 H5000M / AP3000M / NetWiz / FM350
#       的实际构建源）：改为 set_section(name, 'wifi-iface', { ssid: ..., key: ... })
#       对象字面量，上述四条 sed **全部匹配不到**（实测 NO-OP），表现为
#       「编译全绿，但固件里 Wi-Fi 名称 / 密码 / 加密 / 国家码全是上游默认」。
#       新版同时提供了原生 build-time 接口 /etc/config/router-tool。
# 因此本脚本改为：
#   ① files/etc/config/router-tool        —— 走上游原生 preset 接口
#   ② files/etc/uci-defaults/99zz-...     —— 权威注入（首启执行，覆盖全部字段）
#   ③ 源码 sed（仅频宽，且逐条校验是否命中，不再静默失败）
# ②是最终保障：preset 接口不覆盖 country / encryption，且 SSID 会被上游追加
# "-2.4G" / "-5.2G" 之类的频段后缀，只有 uci-defaults 能得到 2.4G / 5G 同名 SSID。

WIFI_UC="./package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"
PRESET_SUPPORTED=0
LEGACY_UC=0

# 旧式 set-wireless.sh（上游 mediatek/filogic 早已移除，保留兼容与告警）
WIFI_SH_LIST="$(find ./target/linux -type f -name '*set-wireless.sh' 2>/dev/null || true)"
if [ -n "$WIFI_SH_LIST" ]; then
	while IFS= read -r WIFI_SH; do
		[ -n "$WIFI_SH" ] || continue
		info "检测到旧式无线脚本：$WIFI_SH"
		sed_verify() {
			local file="$1" expr="$2" desc="$3" before after
			before="$(cksum < "$file")"
			sed -i "$expr" "$file"
			after="$(cksum < "$file")"
			if [ "$before" = "$after" ]; then
				warn "无线源码注入未命中（$desc）：$expr —— 已由 uci-defaults 兜底"
			else
				info "无线源码注入命中：$desc"
			fi
		}
		sed_verify "$WIFI_SH" "s/BASE_SSID='.*'/BASE_SSID='$WRT_SSID'/g" "SSID"
		sed_verify "$WIFI_SH" "s/BASE_WORD='.*'/BASE_WORD='$WRT_WORD'/g" "密码"
		sed_verify "$WIFI_SH" "s/encryption='.*'/encryption='$WIFI_ENCRYPTION'/g" "加密方式"
		sed_verify "$WIFI_SH" "s/country='.*'/country='$WIFI_COUNTRY'/g" "国家码"
		sed_verify "$WIFI_SH" "s/htmode='HT20'/htmode='$WIFI_2G_HTMODE'/g" "2.4G 频宽"
		sed_verify "$WIFI_SH" "s/htmode='VHT80'/htmode='$WIFI_5G_HTMODE'/g" "5G 频宽"
	done <<EOF
$WIFI_SH_LIST
EOF
else
	info "未找到 *set-wireless.sh（上游已移除），改用 mac80211.uc + uci-defaults 注入"
fi

if [ -f "$WIFI_UC" ]; then
	if grep -q "router-tool" "$WIFI_UC"; then
		PRESET_SUPPORTED=1
		info "检测到上游 build-time preset 接口：/etc/config/router-tool"
	fi
	if grep -q "ssid='" "$WIFI_UC"; then
		LEGACY_UC=1
		info "检测到旧式 print(\`set ...\`) 模板，启用源码级 ssid / key / encryption / country 注入"
	else
		warn "上游 mac80211.uc 已改用对象字面量（无 ssid=' 模式），跳过源码级 SSID / 密码 / 加密 / 国家码注入；这些字段由 /etc/config/router-tool 与 uci-defaults 负责"
	fi
else
	warn "未找到 $WIFI_UC：无线源码级注入全部跳过，仅依赖 uci-defaults 兜底"
fi

# ---- ① 上游原生 build-time preset ----
# 上游读取方式：
#   let preset = cfg.get_all('/etc/config/router-tool')?.defaults;
#   if (preset?.['.type'] != 'wireless' || !preset.ssid || !preset.key) preset = null;
#   校验失败会 warn('Ignoring invalid Wi-Fi factory SSID or key override')
# 因此 section 名必须是 defaults、类型必须是 wireless，且必须同时给 ssid 与 key。
ROUTER_TOOL="./files/etc/config/router-tool"
if [ "$PRESET_SUPPORTED" -eq 1 ]; then
	if [ "$WIFI_ENCRYPTION" = "none" ]; then
		warn "加密方式为 none：上游 preset 接口要求必须提供 key，已跳过写入 $ROUTER_TOOL（由 uci-defaults 单独处理）"
	else
		mkdir -p "$(dirname "$ROUTER_TOOL")"
		{
			echo "# 由 Scripts/apply-build-settings.sh 构建期生成，勿手改"
			echo "# 上游 mac80211.uc 通过 cfg.get_all('/etc/config/router-tool').defaults 读取"
			echo "config wireless 'defaults'"
			printf "\toption ssid '%s'\n" "$WRT_SSID"
			printf "\toption key '%s'\n" "$WRT_WORD"
		} > "$ROUTER_TOOL"
		info "已生成 $ROUTER_TOOL（SSID=$WRT_SSID）"
	fi
fi

# ---- ② 权威注入：首启 uci-defaults ----
# 命名用 99zz 前缀：必须排在 AP3000M 的 99-ap3000m-eeprom 之后，
# 后者会把 radio1 的 htmode 改回 HE80，覆盖掉这里设置的频宽。
WIFI_SEED_DIR="./files/etc/uci-defaults"
WIFI_SEED="$WIFI_SEED_DIR/99zz-wireless-defaults"
mkdir -p "$WIFI_SEED_DIR"
cat > "$WIFI_SEED" <<EOF
#!/bin/sh
# 出厂无线默认值：由 Scripts/apply-build-settings.sh 构建期生成，勿手改。
# 必须排在 99-ap3000m-eeprom 之后执行（后者会把 radio1 htmode 改回 HE80）。
SSID='$WRT_SSID'
KEY='$WRT_WORD'
ENCRYPTION='$WIFI_ENCRYPTION'
COUNTRY='$WIFI_COUNTRY'
HT_2G='$WIFI_2G_HTMODE'
HT_5G='$WIFI_5G_HTMODE'
SIGNATURE="\$SSID|\$KEY|\$ENCRYPTION|\$COUNTRY|\$HT_2G|\$HT_5G"

MARKER='/etc/wireless-factory-defaults'

command -v uci >/dev/null 2>&1 || exit 0
uci -q show wireless >/dev/null 2>&1 || exit 0

# 幂等：默认值未变则不覆盖，保留用户在 LuCI 里的后续修改；
# 默认值确实变了（改了 DEFAULTS.txt）才重新种子。
if [ -f "\$MARKER" ] && [ "\$(cat "\$MARKER" 2>/dev/null)" = "\$SIGNATURE" ]; then
	exit 0
fi

# radio 级：国家码 + 频宽。6GHz 频段跳过（地区管制与 320MHz 需单独规划，
# 上游会按 regdom 自动禁用，强行覆盖可能让 6G 射频起不来）。
for sec in \$(uci -q show wireless 2>/dev/null | sed -n 's/^wireless\.\([^.=]*\)=wifi-device\$/\1/p'); do
	band="\$(uci -q get "wireless.\$sec.band")"
	case "\$band" in
		2g) uci -q set "wireless.\$sec.htmode=\$HT_2G" ;;
		5g) uci -q set "wireless.\$sec.htmode=\$HT_5G" ;;
		*) continue ;;
	esac
	uci -q set "wireless.\$sec.country=\$COUNTRY"
done

# iface 级：SSID / 加密 / 密码（仅 AP 模式；STA / mesh 等不动）
for sec in \$(uci -q show wireless 2>/dev/null | sed -n 's/^wireless\.\([^.=]*\)=wifi-iface\$/\1/p'); do
	[ "\$(uci -q get "wireless.\$sec.mode")" = "ap" ] || continue
	uci -q set "wireless.\$sec.ssid=\$SSID"
	uci -q set "wireless.\$sec.encryption=\$ENCRYPTION"
	if [ "\$ENCRYPTION" = "none" ]; then
		uci -q delete "wireless.\$sec.key"
	else
		uci -q set "wireless.\$sec.key=\$KEY"
	fi
	uci -q set "wireless.\$sec.disabled=0"
done

uci -q commit wireless
printf '%s' "\$SIGNATURE" > "\$MARKER"
exit 0
EOF
chmod +x "$WIFI_SEED"
info "已生成 $WIFI_SEED（SSID=$WRT_SSID 国家码=$WIFI_COUNTRY 加密=$WIFI_ENCRYPTION）"

# ---- NTP / 时区权威注入：首启 uci-defaults ----
# 上游 /etc/config/system 默认带 0/1/2.openwrt.pool.ntp.org 等条目；这里整体清空，
# 只保留 Config/DEFAULTS.txt 的 NTP_SERVERS，并把时区固定为北京时间
# （CST-8 / Asia/Shanghai，可由 DEFAULTS.txt 的 TIMEZONE / ZONENAME 覆盖）。
NTP_SEED="$WIFI_SEED_DIR/99zz-ntp-defaults"
{
	echo '#!/bin/sh'
	echo '# 出厂 NTP / 时区默认值：由 Scripts/apply-build-settings.sh 构建期生成，勿手改。'
	echo "# NTP_SERVERS='$NTP_SERVERS'"
	echo "TIMEZONE='$TIMEZONE'"
	echo "ZONENAME='$ZONENAME'"
	echo "NTP_SECTION='ntp'"
	echo 'command -v uci >/dev/null 2>&1 || exit 0'
	echo 'uci -q show system >/dev/null 2>&1 || exit 0'
	echo '# 删除匿名 timeserver 段，统一收敛到命名段 ntp'
	echo 'for sec in $(uci -q show system 2>/dev/null | sed -n "s/^system\.\([^.=]*\)=timeserver$/\1/p"); do'
	echo '	[ "$sec" = "ntp" ] || uci -q delete "system.$sec"'
	echo 'done'
	echo 'uci -q get "system.$NTP_SECTION" >/dev/null 2>&1 || uci -q set "system.$NTP_SECTION=timeserver"'
	echo '# 清空上游全部 NTP server（含 pool.ntp.org）与 DHCP 下发 NTP'
	echo 'while uci -q get "system.$NTP_SECTION.server" >/dev/null 2>&1; do'
	echo '	uci -q delete "system.$NTP_SECTION.server"'
	echo 'done'
	echo 'uci -q delete "system.$NTP_SECTION.use_dhcp"'
	echo 'uci -q set "system.$NTP_SECTION.enabled=1"'
	echo 'uci -q set "system.$NTP_SECTION.enable_server=0"'
	echo 'for srv in '"$NTP_SERVERS"'; do'
	echo '	uci -q add_list "system.$NTP_SECTION.server=$srv"'
	echo 'done'
	echo '# 时区：默认北京时间（CST-8 / Asia/Shanghai），与 config_generate 注入一致'
	echo "uci -q set 'system.@system[0].timezone=$TIMEZONE'"
	echo "uci -q set 'system.@system[0].zonename=$ZONENAME'"
	echo 'uci -q commit system'
	echo 'exit 0'
} > "$NTP_SEED"
chmod +x "$NTP_SEED"
info "已生成 $NTP_SEED（NTP=$NTP_SERVERS，时区=$TIMEZONE / $ZONENAME）"

# ---- ③ 源码级频宽注入（逐条校验命中）----
if [ -f "$WIFI_UC" ]; then
	sed_verify() {
		local file="$1" expr="$2" desc="$3" before after
		before="$(cksum < "$file")"
		sed -i "$expr" "$file"
		after="$(cksum < "$file")"
		if [ "$before" = "$after" ]; then
			warn "无线源码注入未命中（$desc）：$expr —— 已由 uci-defaults 兜底"
		else
			info "无线源码注入命中：$desc"
		fi
	}
	sed_verify "$WIFI_UC" "s/width = 20;/width = $WIFI_2G_WIDTH;/g" "2.4G 频宽"
	sed_verify "$WIFI_UC" "s/width > 80)/width > $WIFI_5G_WIDTH)/g" "5G 频宽上限"
	sed_verify "$WIFI_UC" "s/width = 80;/width = $WIFI_5G_WIDTH;/g" "5G 频宽"

	if [ "$LEGACY_UC" -eq 1 ]; then
		sed_verify "$WIFI_UC" "s/ssid='.*'/ssid='$WRT_SSID'/g" "SSID"
		sed_verify "$WIFI_UC" "s/key='.*'/key='$WRT_WORD'/g" "密码"
		sed_verify "$WIFI_UC" "s/encryption='.*'/encryption='$WIFI_ENCRYPTION'/g" "加密方式"
		sed_verify "$WIFI_UC" "s/country='.*'/country='$WIFI_COUNTRY'/g" "国家码"
	fi
fi

CFG_FILE="./package/base-files/files/bin/config_generate"
if [ -f "$CFG_FILE" ]; then
	#修改默认IP地址
	sed -i "s/192\.168\.[0-9]*\.[0-9]*/$WRT_IP/g" "$CFG_FILE"
	#修改默认主机名
	sed -i "s/hostname='.*'/hostname='$WRT_NAME'/g" "$CFG_FILE"
	# 时区 / NTP：逐条改写 generate_static_system() 的静态默认值，屏蔽 board.json
	# 二次覆盖并做残留自检（旧 sed 匹配不到时静默返回 0，无法保证默认值生效）。
	PATCH_DEFAULTS="$(cd "$(dirname "$0")" && pwd)/patch-system-defaults.py"
	[ -f "$PATCH_DEFAULTS" ] || fail "缺少 $PATCH_DEFAULTS，无法注入默认时区 / NTP"
	python3 "$PATCH_DEFAULTS" \
		--file "$CFG_FILE" \
		--timezone "$TIMEZONE" \
		--zonename "$ZONENAME" \
		--ntp-servers "$NTP_SERVERS" ||
		fail "config_generate 时区 / NTP 注入失败（$CFG_FILE）"
else
	fail "未找到 $CFG_FILE：无法注入默认 IP / 主机名 / 时区 / NTP"
fi

#配置文件修改
echo "CONFIG_PACKAGE_luci=y" >> ./.config
echo "CONFIG_LUCI_LANG_zh_Hans=y" >> ./.config
echo "CONFIG_PACKAGE_luci-theme-$WRT_THEME=y" >> ./.config

# ===== 在线升级插件（全机型内置）=====
# 包本体由 Scripts/fetch-packages-online-upgrade.sh 放进 package/luci-app-online-upgrade/，
# Rust 后端由 WRT-CORE「预编译 Rust 后端」交叉编译后落到包内 root/usr/bin/；
# 这里负责在 .config 里选中它，并按当前机型的产物生成升级源预设
# （files/etc/config/online-upgrade，规则见 Scripts/apply-online-upgrade-preset.sh）。
echo "CONFIG_PACKAGE_luci-app-online-upgrade=y" >> ./.config
ONLINE_UPGRADE_PRESET="$(cd "$(dirname "$0")" && pwd)/apply-online-upgrade-preset.sh"
if [ -x "$ONLINE_UPGRADE_PRESET" ]; then
	"$ONLINE_UPGRADE_PRESET" || exit 1
else
	echo "::warning::未找到 $ONLINE_UPGRADE_PRESET，跳过在线升级预设生成"
fi

# ===== 主题配套包 =====
# 默认主题由 WRT_THEME 决定（当前 vantage）；集合依赖里的 luci-theme-bootstrap
# 已在上面被替换成 luci-theme-$WRT_THEME，故未安装的主题不会抢占默认样式。
# 各主题的配套包名并不统一（aurora → luci-app-aurora-config、vantage →
# luci-app-vantage 仪表盘、argon → luci-app-argon-config），无脑拼
# luci-app-$WRT_THEME-config 对 vantage 得到的是不存在的 luci-app-vantage-config：
# 该符号在 defconfig 阶段被静默丢弃，.config 与真实产物不一致，也无从判断
# 「到底是没编进去还是本来就没有」。
THEME_PKG=""
case "$WRT_THEME" in
	aurora)  THEME_PKG="luci-app-aurora-config" ;;
	vantage) THEME_PKG="luci-app-vantage" ;;
	argon)   THEME_PKG="luci-app-argon-config" ;;
esac
if [ -n "$THEME_PKG" ]; then
	echo "CONFIG_PACKAGE_$THEME_PKG=y" >> ./.config
fi

# Aurora 保留为可选主题（编入固件但不再默认），可在「系统 → 语言和界面」切回
if [ "$WRT_THEME" != "aurora" ]; then
	echo "CONFIG_PACKAGE_luci-theme-aurora=y" >> ./.config
	echo "CONFIG_PACKAGE_luci-app-aurora-config=y" >> ./.config
fi

# ===== 默认主题种子（首启动 uci-defaults）=====
# 集合依赖换成 luci-theme-$WRT_THEME 只能保证「该主题被安装」，无法保证
# /etc/config/luci 的 mediaurlbase 指向它：该文件是 conffile，sysupgrade 保留旧
# 配置时仍写着上一代默认（/luci-static/aurora），而主题包自带的 30_luci-theme-*
# 脚本只在 luci.themes. 首次注册时才写 mediaurlbase，升级路径不会切换。
# 这里生成一个排在 30_* 之后执行的种子脚本：
#   - 主题目录不存在（未编入）则不动配置，避免留下坏路径；
#   - 用 luci.main.theme_seeded 记录已种子过的默认主题，同一代主题只种一次，
#     用户此后在 LuCI 里改的主题不会被每次升级重置；日后更换默认主题时该值
#     不等，种子脚本会重新生效。
THEME_SEED_DIR="./files/etc/uci-defaults"
mkdir -p "$THEME_SEED_DIR"
THEME_NAME="$(printf '%s' "${WRT_THEME:0:1}" | tr '[:lower:]' '[:upper:]')${WRT_THEME:1}"
cat > "$THEME_SEED_DIR/40-luci-default-theme" <<EOF
#!/bin/sh
# 出厂默认主题：构建时由 Scripts/apply-build-settings.sh 依据 WRT_THEME 生成，勿手改
THEME='$WRT_THEME'
THEME_NAME='$THEME_NAME'

[ -n "\$THEME" ] || exit 0
[ -d "/www/luci-static/\$THEME" ] || exit 0
[ "\$(uci -q get luci.main.theme_seeded)" = "\$THEME" ] && exit 0

uci -q set "luci.themes.\$THEME_NAME=/luci-static/\$THEME"
uci -q set luci.main.mediaurlbase="/luci-static/\$THEME"
uci -q set luci.main.theme_seeded="\$THEME"
uci -q commit luci
exit 0
EOF
chmod +x "$THEME_SEED_DIR/40-luci-default-theme"
echo "default theme seeded: $WRT_THEME"

#引入私有扩展配置
if [ -n "${GITHUB_WORKSPACE:-}" ] && [ -f "$GITHUB_WORKSPACE/Config/PRIVATE.txt" ]; then
	echo "Applying private configurations from PRIVATE.txt..."
	cat "$GITHUB_WORKSPACE/Config/PRIVATE.txt" >> ./.config
fi

#手动调整的插件
if [ -n "${WRT_PACKAGE:-}" ]; then
	echo -e "$WRT_PACKAGE" >> ./.config
fi

# ===== LAN DHCP 默认加固与 dnsmasq 后台探测残留清理 =====
REPO_SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
if [ ! -f "$REPO_SCRIPTS_DIR/patch-dhcp-defaults.sh" ]; then
	echo "::error::缺少 DHCP 默认加固脚本 patch-dhcp-defaults.sh"
	exit 1
fi
bash "$REPO_SCRIPTS_DIR/patch-dhcp-defaults.sh" || exit 1
