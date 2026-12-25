<div align="center">

# 🏗️ OpenWRT-CI 构建系统与工程原理

**从配置真源、可复用工作流到预编译与命名守卫的技术全景**

[← 返回 README](../README.md) · [🛠️ 自定义指南](customization.md) · [📦 Releases](https://github.com/LianXia233/OpenWRT-CI/releases) · [📜 更新日志](../CHANGELOG.md)

</div>

---

## 📑 目录

- [1. 总体架构：配置与编排解耦](#1-总体架构配置与编排解耦)
- [2. WRT-CORE 编译生命周期](#2-wrt-core-编译生命周期)
- [3. Rust 与 Go 后端的 Runner 侧预编译](#3-rust-与-go-后端的-runner-侧预编译)
- [4. 配置驱动的可选包（taygedo / honk / daeuniverse）](#config-driven)
- [5. 产物命名真源与不变性守卫](#5-产物命名真源与不变性守卫)
- [6. 在线升级预设与资产匹配原理](#online-upgrade)
- [7. 本地自检与验证命令](#7-本地自检与验证命令)

---

## 1. 总体架构：配置与编排解耦

本仓库在 2026-12-17 完成 CI 配置解耦重构，核心原则是 **「数据只有一处定义，YAML 只做任务编排，Shell/Python 负责具体逻辑」**。

```text
.github/ci-config.json (唯一配置源)
        │
        ├── Scripts/ci/ci_config.py matrix ──→ 各 *-AUTO.yml 的 matrix job
        ├── Scripts/ci/ci_config.py resolve ─→ WRT-BUILD.yml 的 prepare job
        └── Scripts/ci/ci_config.py check ───→ verify-artifact-naming.yml 守卫
                           │
                           ▼
              .github/workflows/WRT-CORE.yml
                  （可复用编译引擎 workflow_call）
                           │
                           ▼
          Scripts/ci/*.sh + Scripts/*.sh + Config/*.txt
                           │
                           ▼
         GitHub Release（统一 Tag 归组 + 规范文件名 + SHA256）
```

### `.github/ci-config.json` 包含什么

- `settings`：Runner 镜像（`ubuntu-26.04`）、默认主题（`vantage`）、时区（`Asia/Shanghai` / `CST-8`）与三节点默认 NTP。
- `sources`：源码仓库 → 默认分支映射，目前维护 3 个：
  - `VIKINGYFY/immortalwrt` → `owrt`（H5000M / AP3000M 默认使用）
  - `immortalwrt/immortalwrt` → `master`（X86 默认使用）
  - `LiBwrt/openwrt-6.x` → `master`（手动覆盖可选）
- `configs`：16 个配置条目的元数据——`device`、`arch`、`variant`（归组标签）、`mt_mode`（自动构建默认模式）、`allowed_mt_modes`（手动允许模式）、`manual`（是否开放手动构建）、`workflows`（所属自动工作流）以及 `disabled_reason`。

> **为什么 `WRT-BUILD.yml` 里还有静态下拉列表？**  
> GitHub Actions 的 `workflow_dispatch` `choice` 类型输入不支持动态引用文件内容，因此 `CONFIG`、`SOURCE` 等下拉项必须静态写在 YAML 中。`ci_config.py check` 会把 YAML 静态选项、`Config/*.txt` 文件与 `ci-config.json` 做双向一致性校验，任何一处漏改都会让守卫工作流失败。

---

## 2. WRT-CORE 编译生命周期

[`WRT-CORE.yml`](../.github/workflows/WRT-CORE.yml) 通过 `workflow_call` 被所有自动/手动入口调用，声明最小权限（含发布所需的 `contents: write`）与 `TZ: Asia/Shanghai`，顶层设置 `concurrency` 避免同目标并发互踩。核心阶段如下：

1. **基础校验与参数初始化**
   - 检查 `MT5700M` 是否被误传：若为 `MT5700M` 立即报错终止（暂停守卫）。
   - 调用 `Scripts/ci/init-build-vars.sh`：基于 `Scripts/ci/lib/naming.sh` 导出 `WRT_DEVICE`、`WRT_FLAVOR`、`WRT_ARCH`、`WRT_TAG_GROUP`、`WRT_RELEASE_TAG`、`WRT_DATE_SHORT` 等派生变量到 `$GITHUB_ENV`；同时读取配置文件中是否声明了 `luci-app-taygedo` / `honk` / `luci-app-daeuniverse` 的 `=y`，导出 `WRT_TAYGEDO` / `WRT_HONK` / `WRT_DAEUNIVERSE` 布尔开关。
2. **磁盘与系统环境准备**
   - `preflight-disk.sh`：清理无用软件包释放磁盘空间。
   - `setup-apt-mirror.sh`：测速择优 APT 镜像。
   - `setup-build-env.sh`：安装 OpenWrt 编译依赖、换源重试兜底与工具链基础检查。
3. **拉取 ImmortalWrt 源码与 feeds**
   - 检出 `WRT_REPO` / `WRT_BRANCH`；执行 `feeds update -a` 与 `feeds install -a`（feeds 缓存已移除，实测 `feeds update -a` 开销约一分钟，避免缓存陈旧引发包路径异常）。
4. **第三方包导入（在 `defconfig` 之前）**
   - 公共取包：`Scripts/fetch-packages.sh`（主题 vantage/argon/aurora、HomeProxy、EasyTier、Tailscale LuCI 等）。
   - 条件/变体取包：`fetch-packages-fm350.sh`（`contains WRT_CONFIG, 'FM350'`）、`fetch-packages-netwiz.sh`、`fetch-packages-netmonitor.sh`（自用）。
   - 配置驱动取包：`taygedo` / `honk` / `daeuniverse`（按 `WRT_TAYGEDO` 等开关执行，与机型名解耦）。
   - 全机型无条件导入：`luci-app-online-upgrade`（clone 进 `package/`，不是 feeds 布局）。
   - `verify-mt-mode.sh`：在编译前做驱动与互斥语义检查。
5. **配置叠加与首启注入**
   - 写入机型母配置 + `GENERAL.txt` → 调用 `apply-mt-mode.sh` 叠加 `MT_MODE` 层并显式禁用对侧包 → 追加手动 `PACKAGE` 与额外配置。
   - `prepare-package-extras.sh` / `rebase-patches.py` 应用静态补丁与包冲突修复；AP3000M 注入 `AP3000M-EEPROM` 首启脚本。
   - `apply-build-settings.sh` + `patch-system-defaults.py` + `apply-online-upgrade-preset.sh`：在 `defconfig` 之前生成 `files/` overlay（时区/NTP、Wi-Fi 种子、在线升级预设与固件版本标记）。所有 `defconfig` 之前未导入的包若孤立写 `=y` 会被静默丢弃，因此取包步骤严格位于 `defconfig` 之前。
6. **工具链就绪后预编译后端**
   - 先准备 OpenWrt target toolchain / staging_dir，再执行 Rust 后端统一预编译、AirPi/taygedo Rust 编译与（若开启的）dae 预编译；详见下一节。
7. **编译、打包与发布**
   - `build-firmware.sh`：并行编译、失败重试与诊断信息收集。
   - `package-firmware.sh`：筛选可直接刷写的完整镜像、按命名真源重命名、校验架构段并生成 SHA256。
   - `publish-release.sh`：使用原生 `gh release` CLI 幂等上传（多 job 并行追加到同一 Tag，`--clobber` 只覆盖同名文件），从当前 Release 资产反向生成按机型分节的下载表格。
   - `clean-old-releases.sh`：`continue-on-error: true`，仅在本次发布成功后清理同组历史版本。

---

## 3. Rust 与 Go 后端的 Runner 侧预编译

### 为什么不在 build_dir 里直接跑 cargo / go generate

OpenWrt Buildroot 每次构建都可能清空或重置 `build_dir`，且其沙箱环境会收敛 `PATH`、`CARGO_HOME`、链接器与 `HOME`：

- 若把 `cargo build` 放进包 Makefile，轻则每轮全量冷编 Rust 依赖，重则因链接器回退为宿主机 `cc` 导致链接失败（本仓库曾因这类问题出现多个工作流同时失败）。
- 若依赖 `lang/rust` 的 `rust/host` 源码构建，编译 `rustc` 本体可能耗时 1.5~3 小时。
- `honk-core` / `dae` 上游 Release 常提供 `aarch64_generic` 预编译核心，而 H5000M 是 Cortex-A53，OpenWrt 包架构为 `aarch64_cortex-a53`，`apk` 会因包架构不匹配拒绝安装，或运行时缺少对应指令/BTF 兼容。

### 本仓库方案

统一在 GitHub Runner 侧使用 **rustup 官方 Rust SDK** + OpenWrt `staging_dir` 的 `<arch>-openwrt-linux-musl-gcc` 交叉链接器预编译，再把二进制放回包目录，由包 Makefile 的 `CI-RUST-PREBUILT` 守卫块（或空 `Build/Compile` 直接读取固定路径）消费；失败即红，绝不让缺二进制的包进入安装阶段。

[`Scripts/ci/prebuild-rust-backends.sh`](../Scripts/ci/prebuild-rust-backends.sh) 按顺序调度 5 段（各段均先检查二进制存在与 `.config` 选中）：

| 段 | 包 / 二进制 | 产物落点与说明 |
| :---: | :--- | :--- |
| ① | `luci-app-mt5700` → `mt5700d` | 经 `Scripts/build-rust-prebuilt.sh` 编译；仅当 `CONFIG_PACKAGE_luci-app-mt5700=y` |
| ② | `luci-app-h5000m-fancontrol` → `h5000m-fancontrol` | 零外部依赖 crate，`--offline` 静态 musl 编译 |
| ③ | `luci-app-fm350` → `fm350d` | FM350 / NetWiz-FM350 变体使用 |
| ④ | `luci-app-online-upgrade` → `online-upgrade` | 以 `RUST_NO_INJECT=1` 不改上游 Makefile，直接输出到 `package/luci-app-online-upgrade/root/usr/bin/online-upgrade`（上游 `Build/Prepare` 与 `Build/Compile` 为空，安装段直接取该路径），并做非空复核 |
| ⑤ | `honk` → `honk-core.bin` | 调用 `Scripts/build-honk-prebuilt.sh`（rustup + Zig + bpf-linker + clang），生成 `package/honk/files/honk-core.bin` 与对应 `.stamp`，buildroot 只消费带 stamp 的产物；当前默认配置未开启 |

**额外并行链路：**

- **AirPi Rust 后端与 `taygedo`**：拥有独立预编译/缓存步骤。`taygedo` 由 [`Scripts/build-taygedo.sh`](../Scripts/build-taygedo.sh) 在 `defconfig` 后读取 `CONFIG_TARGET_ARCH_PACKAGES`（支持 `aarch64*` / `x86_64*`）推导 triple，以 `--no-default-features --features openwrt` 编译静态 musl 二进制到 `package/luci-app-taygedo/local/taygedo-rs`；宿主机 musl gcc 链接失败时自动回退 `cross`（Docker）构建（可用 `TAYGEDO_NO_CROSS=1` 禁用回退，或 `TAYGEDO_PREBUILT=1` 走预编译资产逻辑），产物缺失即报错。
- **dae（Go + eBPF）**：由 [`Scripts/build-dae-prebuilt.sh`](../Scripts/build-dae-prebuilt.sh) 在 Runner 侧准备 clang / llvm / file，按 `.config` 架构 clone 钉死 `DAE_SRC_VERSION` 的源码与子模块，执行上游 `build_dae_core.sh --if-needed` 生成 `package/dae/files/dae.bin` 与 `dae.bin.stamp`；配合包含脚本/Makefile SHA 的 Actions 缓存减少重复冷编。当前默认配置同样未开启。

---

<a id="config-driven"></a>
## 4. 配置驱动的可选包（taygedo / honk / daeuniverse）

这三个组件不再依赖 `if contains(WRT_CONFIG, ...)` 的机型硬编码，而是由 `init-build-vars.sh` 读取具体 `Config/<名称>.txt` 中的配置行触发：

| 包名 | 触发条件（写入 `Config/<名称>.txt`） | 取包脚本 | 当前仓库默认配置状态 |
| :--- | :--- | :--- | :--- |
| `luci-app-taygedo` | `CONFIG_PACKAGE_luci-app-taygedo=y` | `Scripts/fetch-packages-taygedo.sh`（从 `LianXia233/taygedo-CI` 提取 `openwrt/luci-app-taygedo`） | **仅自用配置开启** |
| `luci-app-honk` | `CONFIG_PACKAGE_luci-app-honk=y` | `Scripts/fetch-packages-honk.sh`（默认源 `QiuSimons/luci-app-honk`） | **全部关闭**；自用配置自 2026-11-18 显式 `=n` |
| `luci-app-daeuniverse` | `CONFIG_PACKAGE_luci-app-daeuniverse=y` | `Scripts/fetch-packages-daeuniverse.sh`（源 `QiuSimons/luci-app-daeuniverse` `master`） | **全部关闭**；自用配置自 2026-12-06 暂停编译 |

> **包源与 secrets 说明**：`taygedo` 仓库若涉及跨仓私有访问，CI 支持通过 `TAYGEDO_TOKEN` secret 读取；默认公开访问走匿名 GitHub API。workflow 里声明的 `PAT` 等 secret 值不会写入文档或日志，公开仓库请勿硬编码令牌。

### 4.1 `honk` 开启前提：BTF 与架构

`honk-core` 是 Rust + eBPF 的 BPF CO-RE 程序，运行期需要读取 `/sys/kernel/btf/vmlinux`。若决定开启 `CONFIG_PACKAGE_luci-app-honk=y`，配置中**必须同时**写：

```text
CONFIG_PACKAGE_luci-app-honk=y
CONFIG_KERNEL_DEBUG_INFO=y
CONFIG_KERNEL_DEBUG_INFO_BTF=y
# CONFIG_KERNEL_DEBUG_INFO_REDUCED is not set
```

原因：OpenWrt 的 `Config-kernel.in` 中 `KERNEL_DEBUG_INFO_REDUCED` 默认 `y`，且与 `KERNEL_DEBUG_INFO_BTF` 互斥；只写 BTF 而不关 `REDUCED`，`defconfig` 会静默丢掉 BTF——最终「编译全绿、honk 起不来」。`verify-package-selected.sh honk` 会在编译前校验包已选中、BTF 符号与前置文件，预编译阶段也会拒绝使用混入的预编译 `honk-core.bin`。

### 4.2 `daeuniverse` 开启前提：三个极易踩的静默坑

若未来恢复 `luci-app-daeuniverse`（例如取消自用配置里对应行的注释），除 BTF 三行外，还必须满足：

1. **feed 同名包冲突必须清除**：ImmortalWrt `packages` feed 自带 `net/dae`（官方 daeuniverse/dae 2.0.0，Buildroot 内源码编译），与上游包名完全相同，并存时 OpenWrt scan 阶段会随机取其一。`fetch-packages-daeuniverse.sh` 会删除 feed 中的实体目录及 `package/feeds/*` 下 `dae` / `dae-geoip` / `dae-geosite` 软链，但**不动 `net/daed`**（独立二进制，DEPENDS 不依赖 `dae` 包）。取包脚本还会清理上游可能附带的预编译 `dae.bin` / `.stamp`，防止 `aarch64_generic` 旧核心混进 Cortex-A53 固件。
2. **不能选 `vmlinux-btf` 包**：已核实 ImmortalWrt 主树、`immortalwrt/packages` 与 `openwrt/packages` 均无 `vmlinux-btf` 这个包；dae 的 BTF choice 若落到 `DAE_USE_VMLINUX_BTF` 分支会依赖不存在的包而被 `defconfig` 静默丢弃。因此必须强制使用内核 BTF（上方三行 + `# CONFIG_DAE_USE_VMLINUX_BTF is not set`）。
3. **必须关闭 `DAEU_WITH_HONK`**：上游 `luci-app-daeuniverse` 的 `LUCI_DEPENDS` 为 `+DAEU_WITH_HONK:honk` 且默认 `y`；而本仓库取 `daeuniverse` 时**刻意不导入其仓库内的 `honk` 子目录**（避免与独立的 `QiuSimons/luci-app-honk` 取包链撞名），因此配置里必须显式写 `# CONFIG_DAEU_WITH_HONK is not set`（且保持 `honk` 系列 `=n`）。
4. **不要手写无 prompt 的内核推导符号**：`KERNEL_KPROBE_EVENTS`（`bool` + `default y if KERNEL_KPROBES`）和 `KERNEL_DEBUG_INFO_BTF_MODULES`（`def_bool y`）在 Kconfig 中没有 prompt，由选中项自动推导，手写进 `.config` 反而会被忽略或告警。

`verify-package-selected.sh daeuniverse` 与「预编译 dae 后端（Go + eBPF）」（`timeout-minutes: 45`）会在构建前/预编译阶段强校验上述条件，缺失即红。

---

## 5. 产物命名真源与不变性守卫

### 为什么命名是“红线”

产物文件名同时被三方消费：

1. GitHub Release 资产列表与在线工坊下载链接；
2. 设备端 `luci-app-online-upgrade` 的 `firmware_pattern` 正则匹配；
3. 固件本地版本比较（`version::pick()` 从资产名提取最后一个点分数字，只有 `YY.MM.DD` / `YYYY.MM.DD` 形式才被识别为日期型版本，而不是退化为按 Release 发布时间判断）。

如果改动文件名段顺序、把中文写进文件名（GitHub 会把非 ASCII 资产名转义破坏匹配），或去掉 `aarch64` / `x86-64` 架构段，就会出现「编译与发布全绿，但已刷机设备永远无法自动升级或刷错变体」的静默回归。

### 唯一真源 `Scripts/ci/lib/naming.sh`

纯函数库，不写文件、不退出进程，核心推导规则：

- `wrt_device_of_config`：配置名首段（`H5000M` / `AP3000M` / `X86`）。
- `wrt_arch_of_device`：`X86` → `x86-64`，其余 → `aarch64`。架构词由上游 `compat::asset_arch()` 识别，放在日期段之前；旧的宽松正则 `[A-Za-z0-9-]+-[0-9]{2}\.[0-9]{2}\.[0-9]{2}-` 依然能命中新命名，保证老固件可以直接在线升级到新命名产物。
- `wrt_flavor_of`：优先级为 `SelfUse`（`NETMONITOR` 自用）→ `NetWiz-<组合>`（NetWiz 家族即使含 MT/FM350 也只归 `NetWiz` 产品组）→ `FM350` → `MT5700` / `MT5700M` / `BASE`（无 MT 占位）。
- `wrt_tag_group_of`：`WRT_VARIANT` 非空则取变体组（`NetWiz` / `FM350` / `自用`），否则按 `MT_MODE`（`MT5700`）或 `BASE`；Tag = `<组>-<YY.MM.DD>`。
- `wrt_firmware_type` 与 `wrt_is_flashable_type`：识别 `sysupgrade` / `factory` / `efi` / `combined` / `iso` 等，过滤 `kernel` 与 `rootfs` 分片；`wrt_ext_of` 取首个 `.` 之后的完整后缀，保留 `.img.gz`。
- `wrt_asset_pattern` 与 `wrt_tag_rule`：为在线升级生成正则与 Tag 规则（详见下节）。

### 守卫工作流校验内容

[`verify-artifact-naming.yml`](../.github/workflows/verify-artifact-naming.yml) 在 CI 相关文件变更时执行：

1. `python3 Scripts/ci/ci_config.py check`：校验 `ci-config.json` 与 `Config/*.txt`、`WRT-BUILD.yml` 下拉、`DEFAULTS.txt` 一致。
2. 枚举 **16 个配置 × 3 种 `MT_MODE` × 4 种 `WRT_VARIANT` = 192 组组合**（含已暂停的 MT5700M 组合，用于防止底层命名库意外漂移），对每组推导全部变量、15 个代表性文件重命名、上传白名单 glob、SHA 文件与在线升级预设，共 **3456 行断言**，与 [`artifact-naming.baseline.tsv`](../Scripts/ci/artifact-naming.baseline.tsv) 的非注释行逐字节比对。
3. 对全部 `Scripts/**/*.sh` 做 `bash -n` 与 `shellcheck -S error`，并检查文本/脚本文件无 CRLF 行尾。

> 若确有产品原因需要调整命名规则，必须同步评估已刷老固件的 `firmware_pattern` 兼容性，并有意识更新基线快照；不建议为了美观而改动命名结构。

---

<a id="online-upgrade"></a>
## 6. 在线升级预设与资产匹配原理

### 构建期生成的文件

[`Scripts/apply-online-upgrade-preset.sh`](../Scripts/apply-online-upgrade-preset.sh) 在 `defconfig` 之前执行（由 Settings 流程调用），若 `.config` 未选中 `luci-app-online-upgrade` 则跳过。输出到 `$(TOPDIR)/files/` 下（自动并入 rootfs）：

1. **`files/etc/config/online-upgrade`**（共 **11 个 option**，生成后脚本逐项计数与关键项断言）：

   | 键 | 生成值示例（H5000M `NetWiz-MT5700`） |
   | :--- | :--- |
   | `repo` | `'LianXia233/OpenWRT-CI'`（可用 `ONLINE_UPGRADE_SOURCE_REPO` 覆盖） |
   | `tag` | `'latest'` |
   | `tag_rule` | `'^NetWiz-'`（由 `wrt_tag_rule` 生成 `^<WRT_TAG_GROUP>-`） |
   | `firmware_pattern` | `'^H5000M-NetWiz-MT5700-aarch64-[0-9]{2}\.[0-9]{2}\.[0-9]{2}-sysupgrade\.bin$'` |
   | `min_size_mb` | `'15'`（小于 15MB 判为截断） |
   | `proxy` | `'https://gh.acg2.mom/'` |
   | `expected_sha256` | `''`（留空自动读 `<固件名>.sha256` 或 `sha256sums`） |
   | `dl_workers` / `dl_chunk_mb` / `dl_stall_sec` / `dl_retries` | `'6'` / `'4'` / `'30'` / `'3'` |

   > **v2.7 关键变化**：`tag` 固定为 `latest`，归组过滤拆到独立的 `tag_rule` 字段（旧 README 写的 `latest@^组-` 已过时，请勿沿用旧格式手写配置）。上游默认配置中的 `enabled`、`keep_config` 在当前版本 Rust 与 rpcd 代码中均未被读取，因此预设刻意不写入这两项。配置覆盖在 `/lib/upgrade/keep.d/online-upgrade` 中受保留。

2. **`files/etc/online-upgrade/firmware-version`**：写入 `DEVICE`、`ARCH`、`BUILD_TIME`（带 `+08:00` 时区）、`BUILD_SEQ`（默认 `seq-<GITHUB_RUN_ID>`，可重复且跨 run 不冲突）与 `VERSION`（`YY.MM.DD`，来自 `WRT_DATE_DOT` / `WRT_DATE_SHORT` 或北京时间当天日期）。插件从 `VERSION` 读取本机强依据版本，其余字段用于展示判定依据。

### 模组段精确化与三方路径一致性

- `wrt_asset_pattern` 优先使用本次构建导出的 `WRT_FLAVOR`（如 `NetWiz-MT5700`），因为同一 `NetWiz-` 归组里同时存在 `H5000M-NetWiz-FM350` 与 `H5000M-NetWiz-MT5700`；若模组段写成通配 `[A-Za-z0-9-]+`，插件按资产列表顺序取第一个就可能刷错模组方案。只有取不到合法 `WRT_FLAVOR` 的本地手动环境才退回通配。
- 上游 `luci-app-online-upgrade` 的 `Makefile` 安装 `/usr/bin/online-upgrade`，Rust 预编译也输出到同一路径；上游早期 `uci-defaults` 曾残留 v1 脚本路径 `/usr/bin/online-upgrade.sh`，[`fetch-packages-online-upgrade.sh`](../Scripts/fetch-packages-online-upgrade.sh) 采用按内容判定的幂等修复（仅检测到 v1 路径时才改写）并断言不含旧路径、指向 `/usr/bin/online-upgrade`。
- 在线升级取包直连 `github.com` 失败时会回退 `https://gh.acg2.mom/` 镜像拉取，同时把文本文件 CRLF 归一化为 LF（防止 `#!/bin/sh\r` 或 `luci.mk` 解析失败）。

---

## 7. 本地自检与验证命令

在仓库根目录（Linux / macOS / WSL）可执行以下检查：

```bash
# 1. 校验 ci-config.json 与 Config/*.txt、WRT-BUILD.yml、DEFAULTS.txt 一致
python3 Scripts/ci/ci_config.py check

# 2. 查看自动工作流的构建矩阵（JSON）
python3 Scripts/ci/ci_config.py matrix --workflow NetWiz-AUTO

# 3. 模拟手动编译参数解析（合法组合会输出 JSON 派生变量；非法组合退出非零）
python3 Scripts/ci/ci_config.py resolve \
  --config H5000M-WIFI-YES-NETWIZ-MT5700 \
  --source VIKINGYFY/immortalwrt \
  --branch '' \
  --mt-mode MT5700 \
  --format json

# 4. 复现 CI 的命名基线比对（需过滤基线文件顶部 # 注释头，与 workflow 完全一致）
set -o pipefail
bash Scripts/ci/verify-artifact-naming.sh \
  | sed -E 's/^KEEP\|/GLOB|/' \
  > /tmp/naming-now.tsv
diff -u <(grep -v '^#' Scripts/ci/artifact-naming.baseline.tsv) /tmp/naming-now.tsv

# 5. 脚本语法检查（若安装了 shellcheck 也可一并运行）
for f in Scripts/ci/*.sh Scripts/ci/lib/*.sh Scripts/*.sh; do
  bash -n "$f"
done
```

> 注意：`verify-artifact-naming.sh` 内部使用固定测试日期 `26.12.07` 生成可重复断言，与当天日期无关；本地过滤基线文件顶部的 `#` 注释行后应完全一致。若 diff 失败，请先确认没有手工改动 `naming.sh`、命名相关调用或基线文件。
