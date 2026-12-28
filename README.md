<div align="center">

<a href="https://lianxia233.github.io/OpenWRT-CI/">
  <img src="docs/assets/readme-banner.svg" alt="OpenWRT-CI · ImmortalWrt 定制固件云编译" width="100%" />
</a>

<br/>
<br/>

[![固件工坊](https://img.shields.io/badge/%E5%9B%BA%E4%BB%B6%E5%B7%A5%E5%9D%8A-GitHub_Pages-0EA5E9?style=flat-square&logo=googlechrome&logoColor=white)](https://lianxia233.github.io/OpenWRT-CI/) [![Releases](https://img.shields.io/badge/Releases-%E4%B8%8B%E8%BD%BD%E5%9B%BA%E4%BB%B6-2563EB?style=flat-square&logo=github&logoColor=white)](https://github.com/LianXia233/OpenWRT-CI/releases) [![Weekly Build](https://img.shields.io/github/actions/workflow/status/LianXia233/OpenWRT-CI/NetWiz-AUTO.yml?branch=main&label=Weekly%20Build&style=flat-square&logo=githubactions&logoColor=white)](https://github.com/LianXia233/OpenWRT-CI/actions/workflows/NetWiz-AUTO.yml) <br/> [![License](https://img.shields.io/badge/License-MIT-22C55E?style=flat-square&logo=opensourceinitiative&logoColor=white)](LICENSE) [![Source](https://img.shields.io/badge/Source-ImmortalWrt-00A0D0?style=flat-square&logo=openwrt&logoColor=white)](https://github.com/immortalwrt/immortalwrt) [![Platform](https://img.shields.io/badge/Platform-Filogic_and_x86__64-6366F1?style=flat-square)](#devices)

**基于 ImmortalWrt 深度定制，面向 Hiveton H5000M、AirPi AP3000M 与通用 x86_64 的全自动云编译固件生态**

<p>
  🌐 <a href="https://lianxia233.github.io/OpenWRT-CI/"><b>在线固件下载工坊</b></a>
  &nbsp;·&nbsp;
  📦 <a href="https://github.com/LianXia233/OpenWRT-CI/releases"><b>Releases 直链下载</b></a>
  &nbsp;·&nbsp;
  🚀 <a href="https://github.com/LianXia233/OpenWRT-CI/actions/workflows/WRT-BUILD.yml"><b>手动云端编译</b></a>
  &nbsp;·&nbsp;
  📖 <a href="CHANGELOG.md"><b>更新日志</b></a>
</p>

<p>
  <a href="#quick-start">🚀 快速上手</a> ·
  <a href="#devices">🧩 机型与变体</a> ·
  <a href="#defaults">⚙️ 出厂参数</a> ·
  <a href="#flash">💾 刷机指南</a> ·
  <a href="#build">🛠️ 云端编译</a> ·
  <a href="#upgrade">🔄 在线升级</a> ·
  <a href="#faq">❓ 常见问题</a>
</p>

</div>

---

> [!IMPORTANT]
> **当前构建状态速览**（与 [`.github/ci-config.json`](.github/ci-config.json) 及 `ci_config.py` 保持一致）：
> - **正常开放**：`MT5700`（`luci-app-mt5700`，Rust/Tokio 单包方案）与 `FM350-GL`（`luci-app-fm350`，RNDIS 方案），手动编译支持 `MT5700` / `NONE`（不装 MT 插件）。
> - **暂停开放**：`MT5700M`（方案 A `luci-app-mt5700m`）及 `*-NETWIZ-MT5700M` 自 **2026-10-07** 起因稳定性原因暂停构建；手动下拉与解析器均会拦截，相关配置与互斥脚本仅作保留。
> - **默认休眠**：`honk`（2026-11-18 起）与 `daeuniverse`（2026-12-06 起）在现有默认配置中均**未启用**；CI 保留了配置驱动的导入与预编译链路，供自行开启时复用（见 [构建系统详解](docs/build-system.md)）。

## ✨ 核心亮点

| 能力 | 说明 |
| :--- | :--- |
| 🧬 **配置源单一化** | 构建矩阵、源码分支映射与系统默认参数集中在 `.github/ci-config.json`，由 `ci_config.py` 统一解析、校验并生成 Actions 矩阵，工作流只做编排。 |
| 📶 **模组隔离与互斥门禁** | MT5700（Rust 后端单包）与 FM350-GL（RNDIS + `fm350d`）两条路线独立分层；编译前主动写入对侧包 `=n`，防止间接依赖把冲突插件拉回固件。 |
| 🧭 **NetWiz 向导 + 多网切换** | 向导式网络配置搭配 `netwiz-monitor` / `netwiz-recovery` / `netwiz-watchdog` 容灾自愈，以及全机型通用的 `luci-app-h5000m-netmode` 网络模式切换。 |
| ❄️ **硬件温控与内核加速** | H5000M 与 AP3000M 分别内置专用风扇控制（`h5000m-fancontrol` / `airpi-fancontrol`）；Filogic 机型启用 `kmod-cryptodev` 与 `kmod-tls` 加速。 |
| 🛜 **AP3000M 射频自愈** | 针对出厂 `factory` 分区为空导致 Wi-Fi 无法激活的设备，首启自动检测并写入 28~29 dBm 校准模板与真实 MAC，无需拆机编程器。 |
| 📦 **轻 NAS 与组网生态** | 内置 EasyTier、HomeProxy、Samba4、TTYD、UPnP 等常用组件；支持 NVMe / USB 存储、BTRFS / ext4 / VFAT；预置 Tailscale 软件包源码（默认未勾选，可在配置开启）。 |
| 🔄 **全机型在线升级** | 默认内置 [`luci-app-online-upgrade`](https://github.com/LianXia233/luci-app-online-upgrade)，Rust 分片并发下载、断点续传、SHA256 自动校验，按机型与精确变体匹配产物。 |

---

<a id="quick-start"></a>
## 🚀 快速上手

### 1. 下载固件

- **在线工坊（推荐）**：打开 [**lianxia233.github.io/OpenWRT-CI**](https://lianxia233.github.io/OpenWRT-CI/)，按机型、模组方案或镜像格式筛选并搜索；页面实时读取 GitHub Releases API（带会话缓存与参考矩阵回退），支持三档下载加速、SHA256 校验文件直达、X86 UEFI/Legacy 标识以及保留原壁纸资源的自定义背景面板。页面实现细节见 [Pages 维护说明](docs/pages-maintenance.md)。
- **GitHub Releases**：直接前往 [Releases 列表](https://github.com/LianXia233/OpenWRT-CI/releases)，在对应归组下按机型前缀查找文件。

**认清文件后缀，选对刷机方式：**

| 文件名特征 | 适用场景 | 典型机型示例（日期段为编译日） |
| :--- | :--- | :--- |
| `*-sysupgrade.bin` | LuCI 网页系统升级（或原厂 OpenWrt 升级入口） | `H5000M-MT5700-aarch64-26.12.21-sysupgrade.bin` |
| `*-factory.bin` | 首次刷机 / U-Boot 救砖底包 | `AP3000M-BASE-aarch64-26.12.21-factory.bin` |
| `*-efi.img.gz` | x86_64 **UEFI** 引导磁盘镜像（在线升级默认匹配） | `X86-MT5700-x86-64-26.12.21-efi.img.gz` |
| `*-combined.img.gz` | x86_64 **BIOS / Legacy** 引导磁盘镜像 | `X86-MT5700-x86-64-26.12.21-combined.img.gz` |
| `*-iso.iso` / `*-efi-iso.iso` / `*.vmdk` | 安装镜像 / VMware 虚拟磁盘 | `X86-MT5700-x86-64-26.12.21-efi-iso.iso` |

> **完整性校验**：每个固件均附带独立的 `<固件名>.sha256`，Release 根目录另有聚合表 `sha256sums`。下载后可在本地执行 `sha256sum -c <固件名>.sha256` 核对文件完整性。

### 2. 选择变体前先确认三件事

1. **硬件平台是否匹配**：H5000M（MT7987A / Wi-Fi 7）与 AP3000M（MT7981B / Wi-Fi 6）不通用，切勿交叉刷写。
2. **5G 模组类型**：MT5700 模组选 `MT5700` 方案；广和通 FM350-GL 模组选 `FM350` 变体；不需要模组管理插件则选基础母配置 + `MT_MODE=NONE`（文件名模组段为 `BASE`）。
3. **是否需要配网向导**：希望图形化引导配网、三层自愈守护，选 `NetWiz` 家族；喜欢传统 LuCI 手动配置，选基础母配置或 FM350 变体。

---

<a id="devices"></a>
## 🧩 机型平台与变体矩阵

### 支持的硬件平台

| 机型 | SoC / 平台 | 无线规格与默认频宽 | 自动构建默认源码 | 专属硬件组件 | 镜像形态 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Hiveton H5000M** | MediaTek Filogic · `MT7987A` | Wi-Fi 7 (`BE`)<br/>2.4G `40MHz` · 5G `160MHz` | [`VIKINGYFY/immortalwrt`](https://github.com/VIKINGYFY/immortalwrt) `owrt` | `luci-app-h5000m-fancontrol`<br/>`kmod-cryptodev` · `kmod-tls` | `sysupgrade` / `factory` / `initramfs` |
| **AirPi AP3000M** | MediaTek Filogic 820 · `MT7981B` | Wi-Fi 6 (`AX`)<br/>2.4G `40MHz` · 5G `160MHz`* | [`VIKINGYFY/immortalwrt`](https://github.com/VIKINGYFY/immortalwrt) `owrt` | `luci-app-airpi-fancontrol` + GPIO 风扇驱动<br/>EEPROM 射频自愈套件 | `sysupgrade` / `factory` / `initramfs` |
| **通用 x86_64** | x86_64（软路由 / 工控机 / VM） | 预置 mt76 / ath10k / ath11k / ath12k / rtw88 / rtw89 驱动 | [`immortalwrt/immortalwrt`](https://github.com/immortalwrt/immortalwrt) `master` | `luci-app-dockerman` · NVMe / AHCI · 多无线网卡驱动 | `efi` / `combined` / `iso` / `efi-iso` / `vmdk` |

> \* AP3000M 若触发首启空 `factory` 分区修复，`99-ap3000m-eeprom` 会将 `radio1` 先设为 `5g` / `Ch36` / `HE80` 以保证射频稳定激活，可在后台按环境调整信道与频宽。另外 `ci-config.json` 的源码映射还包含 `LiBwrt/openwrt-6.x`（`master`），属于手动覆盖的可选源码源，使用前请自行确认目标平台支持。

### 变体家族与手动编译 MT 模式约束

手动入口 [WRT-BUILD.yml](.github/workflows/WRT-BUILD.yml) 的 `MT_MODE` 下拉仅有 **`MT5700`** 与 **`NONE`** 两项；`ci_config.py resolve` 会按 `ci-config.json` 的 `allowed_mt_modes` 强制校验组合是否合法。

| 配置名（`Config/<名称>.txt`） | 组成 | 手动可选 `MT_MODE` | 默认模组段 / Release 组 | 构建状态 |
| :--- | :--- | :--- | :--- | :--- |
| `H5000M-WIFI-YES`<br/>`AP3000M` · `X86` | 机型基础母配置 | `MT5700` / `NONE` | `MT5700` → `MT5700`<br/>`NONE` → `BASE` | ✅ 开放（每周一定时编 `MT5700`） |
| `*-FM350`（3 个机型） | 母配置 + `luci-app-fm350` | `NONE` / `MT5700` | `NONE` → `FM350` 组<br/>（默认 `mt_mode` 为空） | ✅ 开放（定时默认 `NONE`） |
| `*-NETWIZ-MT5700`（3 个机型） | 母配置 + NetWiz + MT5700 层 | **仅 `MT5700`** | `NetWiz-MT5700` / `NetWiz` | ✅ 开放（每周一定时） |
| `*-NETWIZ-FM350`（3 个机型） | 母配置 + NetWiz + FM350 | `NONE` / `MT5700` | `NetWiz-FM350` / `NetWiz` | ✅ 开放（定时默认 `NONE`） |
| `*-NETWIZ-MT5700M`（3 个机型） | 母配置 + NetWiz + MT5700M | — | — | ⏸️ **已暂停**（`manual: false`，不稳定） |
| `H5000M-WIFI-YES-NETMONITOR` | H5000M + NetMonitor + Taygedo | **仅 `MT5700`** | `SelfUse` / `自用` | ✅ 开放（每日定时，个人自用独立归组） |

### 预置插件对照表（默认出厂状态）

| 组件 | 母配置 + MT5700 | FM350 变体 | NetWiz-MT5700 | NetWiz-FM350 | 自用 (`SelfUse`) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| MT5700 管理 `luci-app-mt5700` | ✅ | — | ✅ | — | ✅ |
| FM350 管理 `luci-app-fm350` | — | ✅ | — | ✅ | — |
| NetWiz 配网向导 `luci-app-netwiz` | — | — | ✅ | ✅ | — |
| 网络模式切换 `luci-app-h5000m-netmode` | ✅ | ✅ | ✅ | ✅ | ✅ |
| 在线升级 `luci-app-online-upgrade` | ✅ | ✅ | ✅ | ✅ | ✅ |
| EasyTier · HomeProxy · Samba4 | ✅ | ✅ | ✅ | ✅ | ✅ |
| 风扇温控（按硬件机型） | H5000M / AP3000M | H5000M / AP3000M | H5000M / AP3000M | H5000M / AP3000M | H5000M |
| 网络监控 `luci-app-netmonitor` | — | — | — | — | ✅ |
| 每日签到 `luci-app-taygedo` | —（可配置开启） | —（可配置开启） | —（可配置开启） | —（可配置开启） | ✅ |
| eBPF 透明代理 `honk` | ⏸️ 休眠 | ⏸️ 休眠 | ⏸️ 休眠 | ⏸️ 休眠 | ⏸️ 显式禁用 |
| `daeuniverse`（dae 核心） | ⏸️ 休眠 | ⏸️ 休眠 | ⏸️ 休眠 | ⏸️ 休眠 | ⏸️ 暂停编译 |

`✅` 默认内置　`—` 默认不包含　`⏸️` 流水线与脚本保留，但默认配置关闭

> 💡 **`taygedo` / `honk` / `daeuniverse` 采用「配置驱动」**：CI 不再把这三个包绑死在机型判断上，而是检查 `Config/<名称>.txt` 中是否写了 `CONFIG_PACKAGE_<包名>=y`。在任意配置里加一行即可触发取包与预编译链路，但 eBPF 类插件还必须同时满足内核 BTF 与包冲突约束——**请先阅读 [构建系统详解](docs/build-system.md#config-driven)** 再开启。

---

<a id="defaults"></a>
## ⚙️ 出厂默认参数

所有默认值由 [`Config/DEFAULTS.txt`](Config/DEFAULTS.txt) 统一声明，构建脚本编译期注入并写入首启 `uci-defaults`；工作流显式传入的 `WRT_*` 参数优先级更高。

| 参数项 | 出厂默认值 | 备注 |
| :--- | :--- | :--- |
| Web 管理地址 | `192.168.10.1` | LAN IPv4 地址 |
| 登录账号 / 密码 | `root` / **无密码** | 首次登录后请立即设置强密码 |
| 系统主机名 | `OWRT` | 局域网设备标识 |
| 默认 LuCI 主题 | `vantage` | 由 `ci-config.json` 的 `settings.theme` 指定 |
| Wi-Fi 名称（SSID） | `OWRT`（2.4G / 5G 同名） | 长度 1~32 字节 |
| Wi-Fi 密码 / 加密 | `12345678` / `psk-mixed`（WPA/WPA2 混合） | 密码长度须为 8~63 位可打印 ASCII |
| 无线国家码 | `CN` | 2 位大写字母 |
| Wi-Fi 协议代际 | H5000M：`BE`（Wi-Fi 7）<br/>AP3000M：`AX`（Wi-Fi 6） | 2.4G 与 5G 同步为对应代际 |
| 默认频宽 | 2.4G `40MHz` · 5G `160MHz` | H5000M 为双频机型，5G 不开启 320MHz |
| 系统时区 | `Asia/Shanghai`（`CST-8`） | 构建期改写 `config_generate` 并屏蔽 `board.json` 覆盖 |
| NTP 服务器 | `ntp.tencent.com` · `time.cloudflare.com` · `ntp.aliyun.com` | 仅保留这三节点，首启清空上游默认与 DHCP NTP |

> **保留配置升级提示**：`sysupgrade` 若勾选保留配置，或设备已存在无线配置，首启种子脚本不会强行覆盖现有 Wi-Fi 配置；如需重新应用 `DEFAULTS.txt` 出厂无线种子，可删除标记文件 `/etc/wireless-factory-defaults` 后重启。跨变体/换模组升级仍建议**不保留配置**刷写。

---

<a id="flash"></a>
## 💾 刷机与救砖指南

> 更直观的图文步骤可访问在线工坊的 [刷写与升级指引](https://lianxia233.github.io/OpenWRT-CI/#tutorials)。刷机前请备份重要配置与 `factory` 校准分区信息。

### 方式一：LuCI 网页升级（`sysupgrade.bin`）

1. 连接路由器网络，浏览器访问 `http://192.168.10.1`，进入 **系统 (System) → 备份/升级 (Backup / Flash Firmware)**。
2. 在「刷写新的固件镜像」中上传对应的 `*-sysupgrade.bin`。
3. 首次跨版本或**更换变体/模组方案**时，建议**取消勾选「保留配置」**；确认校验无误后点击继续，等待 2~3 分钟自动重启。

### 方式二：U-Boot Web 救砖（`factory.bin`）

1. 路由器断电，用卡针按住机身 **Reset** 键不放并接通电源，持续 **5~8 秒**至指示灯出现规律双闪/变色后松开。
2. 网线连接电脑与路由器 **LAN 口**，将电脑网卡设为静态 IP：地址 `192.168.1.2`、掩码 `255.255.255.0`、网关 `192.168.1.1`。
3. 浏览器打开 `http://192.168.1.1` 进入 U-Boot 页面，选择 `*-factory.bin` 并执行 **Update Firmware**。
4. 刷写完成后重启，把电脑网卡改回「自动获取 IP (DHCP)」，再访问 `http://192.168.10.1`。

> U-Boot 的按键时长与默认 IP 取决于设备当前引导环境；若设备不支持 Web U-Boot，请优先使用既有系统的 `sysupgrade` 或串口工具恢复。

### 方式三：x86_64 写盘与虚拟机导入

- **物理机**：下载 `*-efi.img.gz`（UEFI）或 `*-combined.img.gz`（Legacy），解压得到 `.img` 后用 **BalenaEtcher** / **Rufus** 写入 SSD 或 U 盘。X86 默认分区大小为内核分区 `128MB`、Rootfs `1024MB`（SquashFS）。
- **Proxmox VE (PVE)**：新建无磁盘虚拟机并上传解压后的镜像，在 PVE Shell 执行：
  ```bash
  qm importdisk <VMID> openwrt.img local-lvm
  ```
  随后在虚拟机硬件设置中挂载该磁盘，并在引导顺序中启用它。
- **首次联网**：网线接入 `ETH0` / LAN 口，电脑自动获取 `192.168.10.x` 网段地址后访问 `192.168.10.1`。
- **引导方式不要混刷**：UEFI 机器用 `efi`，Legacy 机器用 `combined`，两者分区表不同，混用会导致无法启动。

<details>
<summary><b>🛜 AP3000M 射频校准自愈是如何工作的？（点击展开）</b></summary>

出厂部分 AP3000M 的 eMMC `factory` 分区（`/dev/mmcblk0p2`）全为 `0x00`，导致 mt76 驱动缺少校准数据而 Wi-Fi 弱信号或 5GHz 不启动。本固件内置 [`AP3000M-EEPROM/`](AP3000M-EEPROM/)：

- 首次开机读取 `eth0` 物理 MAC，并检查 `factory` 首扇区是否全零；**非空则直接跳过，不覆盖原厂已有校准数据**。
- 确为空分区且模板文件 `/lib/firmware/mediatek/mt7981_eeprom_mt7976_dbdc.bin` 存在时，写入校准模板，并在偏移 `4` 处写入 `eth0` MAC、偏移 `10` 处写入末字节 `+1`（模 256 回绕）的第二 MAC。
- 随后将 `radio1` 设为 `band=5g`、`channel=36`、`htmode=HE80` 并提交，最后创建 `/etc/ap3000m-eeprom-done` 防重复标记。

</details>

---

<a id="build"></a>
## 🛠️ 自动化云端编译

无需本地交叉编译工具链，全部由 GitHub Actions 完成：拉取源码与包 → 配置叠加与互斥校验 → 预编译 Rust / Go 后端 → Buildroot 编译 → 规范重命名与 SHA256 → 发布 Release。

### 手动编译（`WRT-BUILD.yml`）

点击直达：[**Actions → 手动编译固件 → Run workflow**](https://github.com/LianXia233/OpenWRT-CI/actions/workflows/WRT-BUILD.yml)

1. 选择 `CONFIG`（编译配置）与 `SOURCE`（源码仓库）。
2. 按上方变体表选择 `MT_MODE`（`MT5700` 或 `NONE`）。
3. **确认是否勾选 `TEST`**：手动入口 `TEST` **默认勾选（`true`）**，此时只生成 `.config` 做配置预演、**不编译固件**！要真正出包，请**取消勾选 `TEST`**。
4. 运行完成后，固件会自动上传至对应归组 Tag 的 Release（例如 `MT5700-26.12.25`）。

| 输入参数 | 说明 | 注意事项 |
| :--- | :--- | :--- |
| `CONFIG` | 13 个开放配置（3 母配置 + 3 FM350 + 3 NetWiz-MT5700 + 3 NetWiz-FM350 + 1 自用） | 与 `ci-config.json` 中 `manual: true` 的配置一一对应 |
| `SOURCE` | 可选 `VIKINGYFY/immortalwrt`、`immortalwrt/immortalwrt`、`LiBwrt/openwrt-6.x` | 下拉默认值是 `immortalwrt/immortalwrt`；**H5000M / AP3000M 手动编译请改选 `VIKINGYFY/immortalwrt`**（板级适配分支 `owrt`），X86 默认官方 `immortalwrt/immortalwrt` 即可 |
| `BRANCH` | 源码分支，留空自动取 `ci-config.json` 中该源码的默认分支 | `owrt` 对应 VIKINGYFY，`master` 对应官方与 LiBwrt |
| `MT_MODE` | `MT5700` 或 `NONE` | `*-NETWIZ-MT5700` 与自用配置必须选 `MT5700`；`NONE` 映射为空模式 |
| `PACKAGE` | 手动追加插件包名 | 多行请用换行分隔；追加的包若不存在依赖或包名错误会在编译期失败 |
| `TEST` | 布尔值，**默认 `true`** | `true` = 仅输出配置不编译；`false` = 正式编译并发布固件 |

> 编译期下载文件统一走仓库内的 [`fluxdown-download`](.github/actions/fluxdown-download/action.yml) composite action（Range 分段探测、失败自动重试与尺寸/摘要校验），`curl` 仅用于探测与安装 FluxDown CLI。

### 定时与维护工作流

GitHub Actions 的 `cron` 使用 **UTC**，本仓库时区常量统一为 `Asia/Shanghai`：

| 工作流 | 触发规则（UTC → 北京时间） | 职责 |
| :--- | :--- | :--- |
| [`H5000M-MT-AUTO.yml`](.github/workflows/H5000M-MT-AUTO.yml)<br/>[`AP3000M-MT-AUTO.yml`](.github/workflows/AP3000M-MT-AUTO.yml)<br/>[`X86-MT-AUTO.yml`](.github/workflows/X86-MT-AUTO.yml) | 每周日 `21:00` UTC → **每周一 05:00 CST** | 三机型母配置 + `MT_MODE=MT5700` 定时构建，矩阵来自 `ci-config.json` |
| [`FM350-AUTO.yml`](.github/workflows/FM350-AUTO.yml) | 每周一 `05:00 CST` | 全机型 FM350 变体定时构建（默认不叠加 MT 插件） |
| [`NetWiz-AUTO.yml`](.github/workflows/NetWiz-AUTO.yml) | 每周一 `05:00 CST` | 开放中的 NetWiz-MT5700 与 NetWiz-FM350 组合定时构建 |
| [`H5000M-NETMONITOR-AUTO.yml`](.github/workflows/H5000M-NETMONITOR-AUTO.yml) | 每天 `21:00` UTC → **每天 05:00 CST** | 自用配置（NetMonitor + Taygedo + MT5700）每日构建 |
| [`WRT-CORE.yml`](.github/workflows/WRT-CORE.yml) | `workflow_call` 可复用调用 | 公共编译引擎：环境准备、取包、预编译、打包、发布、按组清理旧 Release |
| [`Auto-Clean.yml`](.github/workflows/Auto-Clean.yml) | 每天 `05:00 CST` / 手动 | 定时仅轮换 **30 天以前**的 Actions 运行记录 |
| [`Cache-Clean.yml`](.github/workflows/Cache-Clean.yml) | 仅手动 | 手动回收 Actions 缓存（避免每周定时清空导致编译冷启动） |
| [`verify-artifact-naming.yml`](.github/workflows/verify-artifact-naming.yml) | 相关 CI 文件 push / PR / 手动 | `ci-config` 一致性、命名基线比对、shellcheck 与 LF 行尾守卫 |

> [!CAUTION]
> **手动运行 `Auto-Clean` 的默认参数具有破坏性**：其手动输入默认 `clean_releases=true` 且 `keep_latest_per_device=false`——不改动直接手动运行会执行 `clean-old-releases.sh --all` **删除全部非草稿 Release**！若只想清理 Actions 日志，请手动取消勾选 `clean_releases`；若想清理旧固件但保留每组最新一版，请同时勾选 `keep_latest_per_device`。
>
> 日常定时构建的清理则安全得多：`WRT-CORE` 在**本次发布成功后**才调用 `clean-old-releases.sh`（默认 `--group`）清理同组历史 Release；当次编译或发布失败时，旧版固件原样保留，不会出现「旧版删了、新版没出」的空窗。

### Release 归组与产物命名规范

命名真源唯一放在 [`Scripts/ci/lib/naming.sh`](Scripts/ci/lib/naming.sh)，由 `init-build-vars.sh`、打包脚本和在线升级预设共同引用：

- **Tag 格式**：`<归组>-<YY.MM.DD>`，同一天同归组的多机型任务汇聚到**同一个 Release**（如 `NetWiz-26.12.21`、`MT5700-26.12.21`、`FM350-26.12.21`、`自用-26.12.25`）。`MT5700M` 归组名虽保留在函数中，但当前已暂停产出。
- **文件名格式**：`<机型>-<模组段>-<架构>-<编译日期>-<固件类型>.<扩展名>`
  - **机型**：`H5000M` / `AP3000M` / `X86`
  - **模组段**（全 ASCII，避免 GitHub 将中文资产名转义破坏匹配）：`MT5700` / `NetWiz-MT5700` / `NetWiz-FM350` / `FM350` / `SelfUse` / `BASE`（无模组段占位）
  - **架构**：`aarch64`（Filogic 机型）或 `x86-64`（X86），该段是在线升级识别架构的关键
  - **编译日期**：`YY.MM.DD`（北京时间），与 Tag 日期同源
  - **固件类型**：`sysupgrade` / `factory` / `efi` / `combined` / `efi-iso` / `iso` / `efi-vmdk` / `vmdk` 等
- **只发布可刷写镜像**：`kernel` / `rootfs` 编译分片、`.manifest` 与原始 `Config-*.txt` 不进入 Release；上传前按重命名后的文件名**重新生成** `<固件名>.sha256` 并合并维护 `sha256sums`。

---

<a id="upgrade"></a>
## 🔄 在线升级（luci-app-online-upgrade）

全部默认配置统一开启 `CONFIG_PACKAGE_luci-app-online-upgrade=y`，构建期写入定制 LuCI 主题/默认设置的同时，由 [`Scripts/apply-online-upgrade-preset.sh`](Scripts/apply-online-upgrade-preset.sh) 生成 `/etc/config/online-upgrade` 与固件版本标记 `/etc/online-upgrade/firmware-version`。

**默认预设关键项：**

| 配置项 | 预设值 | 作用 |
| :--- | :--- | :--- |
| `repo` | `LianXia233/OpenWRT-CI` | GitHub Releases 来源仓库 |
| `tag` | `latest` | 追踪最新 Release（v2.7 起与过滤规则解耦） |
| `tag_rule` | `^<归组>-`（如 `^NetWiz-`） | 只在对应归组前缀的 Tag 中寻找最新版本 |
| `firmware_pattern` | 精确锚定本次构建的 `WRT_FLAVOR` 正则 | 只匹配「同机型 + 同变体 + 同架构 + 同刷机类型」的资产 |
| `expected_sha256` | 留空（自动读取 `.sha256` / `sha256sums`） | 下载后自动校验哈希 |
| `proxy` | `https://gh.acg2.mom/` | 直连 GitHub 不稳时的下载加速前缀 |
| `dl_workers` / `dl_chunk_mb` | `6` / `4` | 6 线程分片下载，单分片 4MB |
| `dl_stall_sec` / `dl_retries` | `30` / `3` | 30 秒无进展判定超时，单分片最多重试 3 次 |

例如一台 `H5000M` 的 `NetWiz-MT5700` 固件，其 `firmware_pattern` 会精确锁定 `H5000M-NetWiz-MT5700` 模组段与 `aarch64` 架构，不会误刷同组的 `NetWiz-FM350` 或 `AP3000M` 固件。

> [!WARNING]
> **X86 引导方式**：出厂预设默认匹配 `efi.img.gz`（UEFI 镜像）。若你的 x86 机器是 **BIOS / Legacy** 引导，请务必在 LuCI 在线升级设置中把 `firmware_pattern` 里的 `efi` 改为 `combined`，否则在线升级后可能无法启动。

---

<a id="faq"></a>
## ❓ 常见问题（FAQ）

<details>
<summary><b>手动点了 Run workflow，很快就结束，也没有发布新 Release？</b></summary>

最常见原因是 `TEST` 保持默认勾选（`true`）——该模式仅生成配置文件做预演，不执行固件编译。请重新运行并**取消勾选 `TEST`**。另外如果该归组当天尚未生成对应 Tag，插件的 `tag_rule` 在发布前会显示「无新版本」，属于正常行为。

</details>

<details>
<summary><b>为什么 NetWiz-MT5700 选了 NONE 会直接报错？</b></summary>

`ci-config.json` 中 `*-NETWIZ-MT5700` 与自用配置的 `allowed_mt_modes` 仅为 `["MT5700"]`，`ci_config.py resolve` 会在 `prepare` 阶段拦截名不副实的组合。请把 `MT_MODE` 改为 `MT5700`；想要不带 MT 插件的纯净固件，请选择母配置 + `MT_MODE=NONE`。

</details>

<details>
<summary><b>为什么手动编译 H5000M 时特别要注意 SOURCE？</b></summary>

手动工作流 `SOURCE` 下拉默认是 `immortalwrt/immortalwrt`（`master`），而 H5000M / AP3000M 的板级适配默认源码是 `VIKINGYFY/immortalwrt`（`owrt`）。定时任务会自动使用后者，但手动触发时请手动把 `SOURCE` 改为 `VIKINGYFY/immortalwrt`，`BRANCH` 留空即可自动取 `owrt`。

</details>

<details>
<summary><b>如何恢复或启用 MT5700M / honk / daeuniverse？</b></summary>

- **MT5700M**：不是简单改下拉框就能恢复——`WRT-CORE.yml` 内有专门的禁用守卫步骤，`ci_config.py resolve` 也会拒绝 `MT5700M`。需确认底层 `.ko` 冲突与稳定性问题已解决后再统一放开。
- **honk / daeuniverse**：当前所有默认配置均为关闭状态，但脚本链路仍在。自行开启时需严格处理 BTF、feed 同名包与 `DAEU_WITH_HONK` 依赖，完整踩坑说明见 [构建系统详解](docs/build-system.md#config-driven)。

</details>

<details>
<summary><b>改了命名规则后，为什么在线升级可能失灵？</b></summary>

产物文件名被 Release 资产、`firmware_pattern` 正则与在线工坊解析三方同时消费。随意改段顺序或中文模组段会导致已刷老固件的设备匹配不到新资产。因此仓库设有命名不变性守卫；请使用官方提供的命名推导函数，不要绕过基线校验。

</details>

---

## 📂 仓库结构导航

```text
OpenWRT-CI/
├── .github/
│   ├── ci-config.json              # CI 配置唯一来源：构建矩阵、源码映射、默认参数
│   ├── actions/fluxdown-download/  # FluxDown 分段下载 composite action
│   └── workflows/                  # 手动/定时入口 + WRT-CORE 公共编译引擎
├── Config/                         # 模块化 Kconfig 片段
│   ├── DEFAULTS.txt                # 出厂 IP / Wi-Fi / 时区 / NTP 唯一定义处
│   ├── GENERAL.txt                 # 全机型通用插件与内核参数
│   ├── MT5700.txt / MT5700M.txt    # MT 模组独立配置层
│   └── <机型与变体>.txt            # 16 份具体编译配置
├── AP3000M-EEPROM/                 # AP3000M 首启射频校准模板与注入脚本
├── Scripts/                        # 生命周期脚本（取包 / 预编译 / 注入 / 校验）
│   ├── fetch-packages*.sh          # 各第三方 LuCI / 核心包导入脚本
│   ├── build-*-prebuilt.sh         # runner 侧 Rust / Go 后端交叉预编译
│   ├── apply-*.sh                  # MT 模式、出厂参数、在线升级预设注入
│   └── ci/                         # 从 WRT-CORE 抽离的构建与发布脚本
│       ├── ci_config.py            # 配置矩阵生成 / 手动目标解析 / 一致性校验
│       ├── lib/naming.sh           # 产物命名、Tag 与升级正则唯一真源
│       └── verify-artifact-naming.sh
├── docs/                           # GitHub Pages 在线工坊 + 项目专题文档
│   ├── index.html / assets/        # 在线固件工坊页面（index.html / app.js / styles.css / 横幅 SVG）
│   ├── bg.jpg                      # 壁纸 1 本地兜底背景（与壁纸 1 远程原图同字节，勿删）
│   ├── pages-maintenance.md        # 在线工坊前端实现、壁纸保留约束与本地预览说明
│   ├── build-system.md             # CI 架构、预编译与命名守卫深度解析
│   └── customization.md            # 自定义配置、加包、新增机型实操指南
├── CHANGELOG.md                    # 详细构建变更与修复记录
└── LICENSE                         # MIT License
```

<details>
<summary><b>📚 开发者与二次定制文档索引</b></summary>

| 文档 / 文件 | 适合谁看 | 内容 |
| :--- | :--- | :--- |
| [自定义与二次构建指南](docs/customization.md) | 想改默认 IP/Wi-Fi、加插件、增机型的用户 | `DEFAULTS.txt` 约束、追加包、启用配置驱动组件、新增配置条目与自检流程 |
| [Pages 在线工坊维护说明](docs/pages-maintenance.md) | 维护 GitHub Pages 下载页的开发者 | 壁纸原图与本地 `bg.jpg` 保留约束、Releases 解析与缓存回退、无障碍与响应式交互、本地预览方法 |
| [CI 构建系统详解](docs/build-system.md) | 想理解或维护流水线的开发者 | `ci-config.json` 解耦、Rust/Go 预编译、在线升级正则推导、命名守卫与本地验证 |
| [`CHANGELOG.md`](CHANGELOG.md) | 追踪历史变更的用户 | 每次重要重构、Bug 修复与配置漂移处理的背景与验证记录 |
| [`.github/ci-config.json`](.github/ci-config.json) | 构建矩阵维护者 | 16 个配置定义、3 个源码仓库映射、默认主题/时区/NTP |

</details>

---

## 💖 致敬与鸣谢

感谢以下开源项目与作者为本仓库提供的源码、框架与插件生态：

- **底包源码**：[immortalwrt/immortalwrt](https://github.com/immortalwrt/immortalwrt)（官方主线）· [VIKINGYFY/immortalwrt](https://github.com/VIKINGYFY/immortalwrt)（Filogic 板级适配）
- **编译框架原型**：[VIKINGYFY/OpenWRT-CI](https://github.com/VIKINGYFY/OpenWRT-CI)
- **模组与功能插件**：
  - [LianXia233/luci-app-mt5700](https://github.com/LianXia233/luci-app-mt5700) · [LianXia233/luci-app-fm350](https://github.com/LianXia233/luci-app-fm350)
  - [LianXia233/luci-app-online-upgrade](https://github.com/LianXia233/luci-app-online-upgrade) · [LianXia233/luci-app-h5000m-fancontrol](https://github.com/LianXia233/luci-app-h5000m-fancontrol) · [LianXia233/luci-app-h5000m-netmode](https://github.com/LianXia233/luci-app-h5000m-netmode)
  - [huchd0/luci-app-netwiz](https://github.com/huchd0/luci-app-netwiz) · [QiuSimons/luci-app-honk](https://github.com/QiuSimons/luci-app-honk) · [QiuSimons/luci-app-daeuniverse](https://github.com/QiuSimons/luci-app-daeuniverse)
  - [FAN789](https://github.com/FAN789) 及所有社区贡献者

---

<div align="center">
  <b>OpenWRT-CI</b> · 基于 <a href="LICENSE">MIT License</a> 开源发布 · Powered by GitHub Actions &amp; GitHub Pages<br/>
  固件仅作个人学习与设备适配用途，刷写第三方固件存在风险，请确认机型与备份后谨慎操作。<br/>
  <a href="#quick-start">返回顶部 ↑</a>
</div>
