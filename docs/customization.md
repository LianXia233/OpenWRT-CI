<div align="center">

# 🛠️ OpenWRT-CI 自定义与二次构建指南

**不改乱架构、不踩静默丢包的坑：从改默认密码到新增一个固件变体**

[← 返回 README](../README.md) · [🏗️ 构建系统详解](build-system.md) · [🌐 在线固件工坊](https://lianxia233.github.io/OpenWRT-CI/)

</div>

---

## 📑 目录

- [1. 修改出厂默认参数（IP / Wi-Fi / 时区）](#1-修改出厂默认参数ip--wi-fi--时区)
- [2. 追加或调整预装软件包](#2-追加或调整预装软件包)
- [3. 开启配置驱动的可选组件](#3-开启配置驱动的可选组件)
- [4. 在线升级参数调优](#4-在线升级参数调优)
- [5. 新增一个自定义编译配置](#5-新增一个自定义编译配置)
- [6. 修改源码源、主题与定时计划](#6-修改源码源主题与定时计划)
- [7. 提交前自检与 fork 仓库安全清单](#7-提交前自检与-fork-仓库安全清单)

---

## 1. 修改出厂默认参数（IP / Wi-Fi / 时区）

默认参数的唯一来源是 [`Config/DEFAULTS.txt`](../Config/DEFAULTS.txt)。它在编译期被 `Scripts/apply-build-settings.sh` 读取，写入 rootfs overlay 与首启脚本。

### 生效优先级

```text
工作流 / 调用方显式传入的环境变量（WRT_* 或同名环境变量）
    > Config/DEFAULTS.txt
    > 脚本内置兜底值
```

`WRT-CORE.yml` 的 `workflow_call` 支持 `WRT_NAME`（主机名）、`WRT_SSID`、`WRT_WORD`（Wi-Fi 密码）、`WRT_IP`、`WRT_PW` 参数；**但面向用户的 `WRT-BUILD.yml` 手动页面并未暴露这些输入框**——如果你用默认手动页面，改默认参数请直接编辑 `Config/DEFAULTS.txt`；若你在 fork 中写自己的调用工作流，再传给 `WRT-CORE` 覆盖。

### 常用键与取值约束

| 分组 | 键名 | 约束与说明 |
| :--- | :--- | :--- |
| 局域网 | `LAN_IP` | IPv4 地址，如 `192.168.10.1` |
| 局域网 | `LAN_PASSWORD` | 主要用于 Release 说明展示；OpenWrt 默认首启无密码，写 `无` 或留空即不设密码 |
| 局域网 | `HOST_NAME` | 主机名，如 `OWRT` |
| Wi-Fi 6（无后缀键） | `WIFI_SSID` / `WIFI_PASSWORD` / `WIFI_ENCRYPTION` | `WIFI_SSID` 1–32 字节，不能含控制字符、`'`、`\`；密码 8–63 位可打印 ASCII，加密为 `none` 时才允许空密码 |
| Wi-Fi 6（无后缀键） | `WIFI_COUNTRY` / `WIFI_2G_MODE` / `WIFI_5G_MODE` | 国家码为 2 位大写字母（如 `CN`）；Wi-Fi 6 模式为 `AX`，频宽 `20/40/80/160` |
| Wi-Fi 7（`_WIFI7` 后缀键） | `WIFI_*_WIFI7` | H5000M 自动使用这一组；`BE` 对应 802.11be，5G 频宽最高建议 `160`（本机无 6GHz） |
| 加密方式 | `WIFI_ENCRYPTION` / `WIFI_ENCRYPTION_WIFI7` | 支持 `none`、`psk`、`psk2`、`psk-mixed`、`sae`、`sae-mixed` 及 `+ccmp` / `+tkip` 变体 |
| 系统时钟 | `TIMEZONE` / `ZONENAME` | 如 `CST-8` 与 `Asia/Shanghai`，**必须与 `ci-config.json` 的 `default_timezone` / `default_zonename` 一致**，否则 `ci_config.py check` 报错 |
| 时间同步 | `NTP_SERVERS` | 空格分隔的域名列表（仅允许字母、数字、点、连字符），且**必须与 `ci-config.json` 的 `default_ntp_servers` 顺序与内容一致** |

**写入语法注意事项：**

- 格式严格为 `KEY=VALUE`，键名必须在白名单内；不在白名单的键只会打印警告并被忽略。
- 值里包含空格或 `#` 时，请使用单引号或双引号包裹，例如 `WIFI_SSID="My Home WiFi"`。
- 未加引号时，行尾注释需以「空白 + `#`」分隔；语法错误会直接终止构建并打印行号，不会静默截断。
- 文件请保持 **LF 换行**（仓库 `.gitattributes` 已强制，Windows 编辑器注意不要存成 CRLF）。

> **改了 DEFAULTS 但升级后设备 Wi-Fi 没变？**  
> 首启无线种子脚本只在尚未生成 `/etc/wireless-factory-defaults` 标记时播种；如果 `sysupgrade` 时保留了配置，旧无线设置会继续生效。删除该标记文件并重启，或刷机时不保留配置，即可让新默认值生效。

---

## 2. 追加或调整预装软件包

### 方式 A：临时追加（不改仓库文件）

在手动编译页 [`WRT-BUILD.yml`](https://github.com/LianXia233/OpenWRT-CI/actions/workflows/WRT-BUILD.yml) 或各自动工作流的手动运行弹窗中填写 `PACKAGE`：

```text
luci-app-adguardhome
luci-i18n-base-zh-cn
```

- 多个包请**用换行分隔**（部分旧工作流注释提到 `\n` 字面量，推荐直接换行填写）。
- `PACKAGE` 只把 Kconfig 行追加进 `.config`，**不会自动 clone 不在 feed 中的第三方包源码**；如果包不在 ImmortalWrt 官方 feeds 或公共取包脚本中，`defconfig` 会因找不到包而报未定义符号或将其丢弃。

### 方式 B：永久写入配置（推荐）

编辑 [`Config/`](../Config/) 下对应文件：

- 想让**所有机型**都带上：写到 [`Config/GENERAL.txt`](../Config/GENERAL.txt)。
- 只想让**某个具体配置**带上：写到 `Config/<配置名>.txt`（例如 `Config/H5000M-WIFI-YES-FM350.txt`）。
- 只针对 MT 模组层：修改 `Config/MT5700.txt`（注意不要与对侧互斥包冲突）。

格式示例：

```text
CONFIG_PACKAGE_luci-app-example=y
CONFIG_PACKAGE_luci-i18n-example-zh-cn=y
# 若用于禁用被其他配置间接拉入的包：
# CONFIG_PACKAGE_some-bloat is not set
```

> **禁用包写 `=n` 还是 `is not set`？**  
> 本仓库的 MT 互斥脚本用 `CONFIG_PACKAGE_xxx=n` 覆盖中间 `.config` 再经 `defconfig` 规范化；Kconfig 最终保存禁用项为 `# CONFIG_PACKAGE_xxx is not set`。在 `Config/*.txt` 源码片段里写 `# CONFIG_PACKAGE_xxx is not set` 是 OpenWrt Kconfig 原生风格；若是 MT 插件互斥，优先交给 `apply-mt-mode.sh` 统一处理。

### 哪些通用组件已经预置或可开启

`Config/GENERAL.txt` 默认开启：`luci-app-homeproxy`、`luci-app-easytier`（含 `easytier` 核心）、`luci-app-samba4`、`luci-app-ttyd`、`luci-app-upnp`、`luci-app-autoreboot`、`luci-app-mini-diskmanager`、`luci-app-partexp`、`luci-app-gecoosac`、NFT tproxy/offload 相关内核模块及 USB/NVMe 存储驱动。

另外 `Scripts/fetch-packages.sh` 会把 `luci-app-tailscale`（来自 `asvow/luci-app-tailscale`）等第三方源码拉入 `package/` 并做 Makefile 修复，**但默认没有在 Config 中写 `=y`**；需要 Tailscale LuCI 时，在对应配置文件加：

```text
CONFIG_PACKAGE_luci-app-tailscale=y
```

---

## 3. 开启配置驱动的可选组件

仓库为 `taygedo`、`honk`、`daeuniverse` 实现了「配置里写 `=y` → 自动取包 → Runner 侧预编译 → 包选中校验」的完整链路。**当前默认配置刻意只开启自用版的 `taygedo`，honk 和 daeuniverse 都处于关闭状态**（出于构建耗时与实机使用方式调整，并非脚本坏了）。

### `taygedo`（相对简单）

在目标配置 `Config/<配置名>.txt` 添加：

```text
CONFIG_PACKAGE_luci-app-taygedo=y
```

- 构建时会自动调用 `fetch-packages-taygedo.sh` 与 `build-taygedo.sh` 交叉编译 `taygedo-rs` 并校验产物存在。
- 仅 `x86_64` 与 `aarch64` 架构支持该源码交叉编译脚本；不需要手动改 workflow。

### `honk` / `daeuniverse`（eBPF 组件，谨慎开启）

两者都需要内核 BTF，且 `daeuniverse` 还涉及 feed 同名包清理与 `DAEU_WITH_HONK` 关闭。**开启前请完整阅读 [`docs/build-system.md` 第 4 节](build-system.md#config-driven)**，尤其注意：

1. 必须同时开启 `CONFIG_KERNEL_DEBUG_INFO=y`、`CONFIG_KERNEL_DEBUG_INFO_BTF=y`，并写 `# CONFIG_KERNEL_DEBUG_INFO_REDUCED is not set`。
2. `daeuniverse` 必须关闭 `DAEU_WITH_HONK` 且不启用 `DAE_USE_VMLINUX_BTF`；不要与已禁用的 `honk` 链混开。
3. 开启后单轮构建时间会明显增加（预编译 eBPF/Go 与依赖链），建议先用 `TEST` 以外的正式流程或单独分支充分验证，再决定是否纳入每日/每周自动构建。

---

## 4. 在线升级参数调优

出厂默认生成在 `/etc/config/online-upgrade`，日常用户在 LuCI 界面修改即可，升级后由包内 `keep.d` 保留。

| 场景 | 建议修改项 |
| :--- | :--- |
| GitHub 直连下载慢 / 超时 | 调整 `proxy` 加速前缀（留空则直连），或换用稳定的自建加速前缀 |
| x86 机器为 Legacy / BIOS 引导 | 把 `firmware_pattern` 中的 `-efi\.img\.gz$` 改为 `-combined\.img\.gz$`（并在文件名匹配段对应调整） |
| 想固定追踪某一产品归组 | 保持 `tag='latest'`，调整 `tag_rule`（例如 `^MT5700-` 或 `^NetWiz-`）；**不要再用旧版 `latest@^组-` 写法** |
| 内网/自建源测试其他仓库 | 修改 `repo` 为 `owner/repo`；同时确认目标 Release 资产命名符合当前 `firmware_pattern` 与 `sha256` 文件规则 |

> 修改 `repo` 或 `tag_rule` 时，请留意对方仓库是否也提供 `<固件名>.sha256` 或 `sha256sums`；若都没有且 `expected_sha256` 留空，自动哈希校验会失败。

---

## 5. 新增一个自定义编译配置

假设你想为 H5000M 派生一个「`BASE` 纯净 + 自己一组常用包」的变体，推荐按下面流程操作（所有规则都经过 `ci_config.py check` 强制校验）。

### 第 1 步：新建 Kconfig 片段

新建 `Config/<配置名>.txt`（文件名去掉 `.txt` 就是 `CONFIG` 名）。建议参照最接近的现有配置复制后修改，例如 `Config/H5000M-WIFI-YES.txt` 或 `Config/H5000M-WIFI-YES-FM350.txt`。

**命名约定影响归组与文件名**（`ci_config.py` 的 `expected_variant()` 与 `naming.sh` 共同决定）：

- 名称含 `NETMONITOR` → 强制 `variant` 为 `自用`
- 名称含 `NETWIZ` → 强制 `variant` 为 `NetWiz`
- 名称含 `FM350` → 强制 `variant` 为 `FM350`
- 其余名称 → `variant` 应为 `""`（空字符串，此时归组按 `MT_MODE` 决定为 `MT5700` 或 `BASE`）

> 不要把普通变体名字里塞入中文或随意大小写：产物第二段由 `wrt_flavor_of` 按上述模式匹配，非 NetWiz / FM350 / NETMONITOR 的自定义名称在 `MT_MODE=NONE` 时模组段统一为 `BASE`。

### 第 2 步：在 `.github/ci-config.json` 的 `configs` 数组中登记

示例（一个不带 MT 插件的自定义变体）：

```json
{
  "name": "H5000M-WIFI-YES-MYBUILD",
  "device": "H5000M",
  "arch": "aarch64",
  "variant": "",
  "source": "VIKINGYFY/immortalwrt",
  "mt_mode": "",
  "allowed_mt_modes": ["", "MT5700"],
  "manual": true,
  "workflows": []
}
```

字段要点：

- `source` 必须在顶层 `sources` 中已定义。
- `mt_mode`（自动构建时使用的模式）必须包含在 `allowed_mt_modes` 内；手动下拉的 `NONE` 会被解析器转成空字符串 `""` 后与 `allowed_mt_modes` 比较，所以支持 `NONE` 的配置记得在 `allowed_mt_modes` 里写 `""`。
- `workflows`：数组元素是工作流文件去掉 `.yml` 的名字（例如 `FM350-AUTO`）。若只想开放手动编译，保持 `"workflows": []`；若加入某个自动工作流，矩阵会立即纳入该配置参与定时构建。
- **额外硬约束**：每一个已存在的 `*-AUTO.yml` 文件都必须至少在某个配置条目的 `workflows` 中出现一次（现有 6 个自动工作流已满足，新增自动工作流时别忘分配配置）。

### 第 3 步：同步 `WRT-BUILD.yml` 的静态下拉选项

编辑 [`WRT-BUILD.yml`](../.github/workflows/WRT-BUILD.yml) 中 `inputs.CONFIG.options`，加入新配置名。

> **`check` 使用顺序敏感的 `!=` 列表比较**：  
> `CONFIG` 下拉项列表必须与 `ci-config.json` 中所有 `manual: true`（含缺省 true）条目的 `name` **顺序完全一致**；`SOURCE` 下拉项顺序也必须与 `sources` 键顺序完全一致。建议把新条目放在 `configs` 数组末尾，并同步把下拉项加到 `options` 列表末尾。

### 第 4 步：本地运行一致性检查与 TEST 预演

先跑第 7 节的 `ci_config.py check`，全部通过后再提交到 GitHub 并用 `TEST=true` 跑一次手动编译预演，确认 `.config` 中预期插件都被选中，再把 `TEST` 关掉正式出包。

---

## 6. 修改源码源、主题与定时计划

- **默认源码与分支**：在 `ci-config.json` 修改 `sources` 各仓库的 `branch`（注意分支必须真实存在）。自动工作流的矩阵 `BRANCH` 直接取这里的映射；`WRT-BUILD` 中 `BRANCH` 留空也会取这里。
- **新增源码仓库选项**：在 `sources` 中加入 `"owner/repo": { "branch": "..." }`，同时把 `owner/repo` 加入 `WRT-BUILD.yml` 的 `SOURCE.options`（保持顺序一致）。注意非官方源码的内核配置符号与板级 DTS 名称可能不同，需自行适配 `Config/*.txt`。
- **默认 LuCI 主题**：`ci-config.json` 的 `settings.theme`（当前 `vantage`）会被解析器作为 `WRT_THEME` 传给核心流程。`fetch-packages.sh` 同时拉取了 `vantage`、`argon`、`aurora` 等主题源码，但切换默认主题前请确认主题包已被对应配置选中。
- **定时计划**：直接修改对应 `.yml` 里的 `schedule.cron`（UTC 时间）。**每周一北京时间 05:00 对应 UTC 周日 21:00（`0 21 * * 0`），不是 `0 21 * * 1`**（后者是北京时间周二 05:00）。

---

## 7. 提交前自检与 fork 仓库安全清单

### 本地一键自检

在仓库根目录执行：

```bash
python3 Scripts/ci/ci_config.py check

# 解析自定义手动目标，检查 allowed_mt_modes 是否配置正确
python3 Scripts/ci/ci_config.py resolve \
  --config H5000M-WIFI-YES-MYBUILD \
  --source VIKINGYFY/immortalwrt \
  --branch '' \
  --mt-mode NONE \
  --format json

# 命名守卫基线比对
set -o pipefail
bash Scripts/ci/verify-artifact-naming.sh \
  | sed -E 's/^KEEP\|/GLOB|/' \
  > /tmp/naming-now.tsv
diff -u <(grep -v '^#' Scripts/ci/artifact-naming.baseline.tsv) /tmp/naming-now.tsv
```

### Fork 或公开二次发布时的安全提醒

- **绝不把个人 Access Token、订阅链接、私有 DNS/机场域名写进公开配置或提交历史**；跨仓库读取凭据请用 GitHub Actions `secrets`（注意当前仓库的 `GITHUB_TOKEN` 不能读取其他仓库的私有 API/Release）。
- Fork 仓库若要启用 GitHub Pages 在线工坊，需要同步修改 [`docs/assets/app.js`](../docs/assets/app.js) 顶部的 `REPO_OWNER` 与 `REPO_NAME`，否则页面仍会去 `LianXia233/OpenWRT-CI` 查询固件；同理检查在线升级预设的 `ONLINE_UPGRADE_SOURCE_REPO`。
- 修改工作流时遵循最小权限 `permissions` 原则，并保持仓库现有的 GitHub Actions 版本约定（Node 24 原生版本，如 `actions/checkout@v7`）。
- 若不改名产物而只新增配置，命名守卫无需更新基线；若你刻意修改了 `naming.sh` 导致基线不匹配，请先确认不会破坏存量设备的在线升级正则，再谨慎更新基线文件。
