# 更新日志

## [2026-12-28] 重构 GitHub Pages 在线工坊视觉与交互，完整保留原壁纸资源

### 页面与视觉重构

- 重构 `docs/index.html`、`docs/assets/styles.css` 与 `docs/assets/app.js`：由居中堆叠卡片改为左对齐主视觉 + 构建与选型速览侧卡，统一章节标题层级、留白节奏与轻玻璃拟态表面。
- 导航栏改为吸顶栏并增加当前章节自动高亮（`IntersectionObserver`）、顶部阅读进度条、返回顶部悬浮按钮与跳过导航直达主内容链接；移动端折叠菜单支持外部点击、`ESC` 关闭及 `aria-expanded` 状态同步。
- 响应式覆盖桌面宽屏、平板与 390px / 360px 窄屏手机，固件网格采用防溢出 `minmax()` 约束，导航与壁纸面板在移动端使用视口内固定定位并限制最大高度滚动。

### 壁纸保留与适配

- 原样保留 `window.WALLPAPERS` 中的两张远程壁纸 URL、壁纸缩略切换、三种白底通透预设、虚化/不透明度滑块与纯享壁纸（`ESC` 退出）模式；首次访问保持原随机壁纸逻辑，用户手动外观设置持久化到本地 `localStorage`。
- 保留 `docs/bg.jpg` 并接入 `.bg-wallpaper-layer` 双层背景作为壁纸 1 的本地预渲染与网络失败兜底（两者字节哈希一致）；壁纸 1 缩略预览复用本地 `bg.jpg` 减少重复大图下载，壁纸切换仍指向原远程 URL。
- 修复切换外观预设后滑块数值与 CSS 实际值不同步的问题，预设切换现在会同步更新滑块位置与标签。

### 下载体验与功能增强

- 保留并回归验证 Releases 实时拉取、机型/方案/格式筛选、关键词搜索、三档下载加速源切换、SHA256 链接与复制功能；新增 `NetWiz-FM350` 细分筛选、搜索一键清空、结果计数、按机型/最新排序与空状态重置按钮。
- 新增 `sessionStorage` 发布列表缓存；预置回退矩阵不再拼接可能不存在的日期 Tag 直链，改为明确标注「参考命名」并直达 Releases 索引页，避免 404 下载。
- X86 卡片明确展示 `UEFI (efi)`、`BIOS (combined)`、`ISO` 与 `VMDK` 徽标；卡片描述改为按变体与用途生成的简洁摘要（完整发布说明可点击版本 Tag 查看），按钮改用事件委托消除内联 `onclick` 转义隐患，并保留 `window.appCopy` 等原全局接口兼容。
- 教程标签升级至可访问的 `tablist`（支持方向键切换），保留原 4 组刷机与射频自愈内容并补充细节，新增「云端手动编译」标签页与一键复制命令块。

### 事实校准（对齐 README 与 `ci-config.json`）

- H5000M SoC 更正为 `MT7987A`（原页面误写 `MT7986A` / Filogic 830）；风扇温控组件名更正为 `luci-app-h5000m-fancontrol` 与 `luci-app-airpi-fancontrol`。
- 更正 Tailscale 为「预置包源码、默认未勾选」，补充 `MT5700M` 暂停状态、在线升级默认 `efi` 匹配对 Legacy 用户的限制、无线种子重应用条件以及 `Config/DEFAULTS.txt` 中的主题 `vantage`、时区与三节点 NTP 信息。

### 文档与验证

- 新增 `docs/pages-maintenance.md` 专题说明壁纸不变性约束、数据解析契约、无障碍与响应式设计及跨平台本地预览命令；同步更新 `README.md` 在线工坊说明、目录树与文档索引。
- 通过无头 Chrome（Playwright）执行自动化回归：真实 Releases 33 个固件资产渲染、筛选/搜索/加速源/SHA256/剪贴板、壁纸切换与持久化/预设滑块联动/纯享模式/双层兜底、API 异常与模拟命名资产解析、390/360/820/1440px 无横向溢出，确认 LF 行尾且无未捕获 JS 异常。仅改动 `docs/` 页面与文档，不触碰任何编译脚本或工作流。

## [2026-12-25] 重构仓库文档体系与视觉横幅，校准当前构建与插件状态

### 文档更新

- 全新设计 `docs/assets/readme-banner.svg` 矢量横幅，重构 `README.md` 首屏徽章、快速导航、平台/变体矩阵、镜像后缀速查、刷机指引、定时与维护工作流表、Release 命名规范与 FAQ；使用显式 HTML 锚点避免 GitHub 标题 slug 失效。
- 新增两篇专题文档，将原 README 中大段内嵌实现细节与操作指南解耦到独立页面：
  - `docs/build-system.md`：CI 配置解耦架构、`WRT-CORE` 生命周期、Rust/Go Runner 侧预编译、`taygedo` / `honk` / `daeuniverse` 配置驱动与 BTF/feed 约束、命名真源与守卫、在线升级预设生成原理及本地自检命令。
  - `docs/customization.md`：`DEFAULTS.txt` 修改约束、追加与开启软件包、在线升级调优、新增配置的完整登记步骤与 fork 脱敏清单。
- 在线升级专题补充了 `/etc/online-upgrade/firmware-version` 固件版本标记说明。

### 事实校准（原 README 与仓库现状不一致处）

- 开源许可更正为仓库实际的 **MIT License**（原 README 徽章与页脚误写为 GPL-3.0）。
- `MT5700M` 与 `*-NETWIZ-MT5700M` 标记为 2026-10-07 起暂停（`manual: false`），手动 `MT_MODE` 更正为仅 `MT5700` / `NONE`；补充 `FM350` / `NetWiz-FM350` 的 `allowed_mt_modes` 真实约束与 `mt_mode` 默认值。
- 插件矩阵更正：`daeuniverse` 自 2026-12-06 在自用配置暂停编译，`honk` 自 2026-11-18 禁用；`taygedo` 默认仅自用配置内置；Tailscale 更正为「预置包源码、默认未勾选」而非默认内置；X86 风扇控制不再标注为「包含」。
- 在线升级预设更正为 v2.7 字段结构：`tag='latest'` + 独立的 `tag_rule='^<归组>-'`（替换旧的 `latest@^组-` 写法），并补全 `tag_rule` 配置项说明。
- 手动编译参数说明补充 `TEST` 默认 `true`（仅生成配置不编译固件）与手动 `SOURCE` 下拉默认 `immortalwrt/immortalwrt` 的注意事项。
- 本地命名基线比对命令补上过滤基线顶部 `#` 注释行的步骤（与 `verify-artifact-naming.yml` 实际逻辑一致）；新增 `Auto-Clean` 手动默认参数会删除全部 Release 的风险警示。
- 产物文件名格式更正为五段 `<机型>-<模组段>-<架构>-<编译日期>-<固件类型>`，示例对齐真实 Release 资产命名。

### 验证

- 仅改动文档与新增 SVG 静态资源，不修改任何编译脚本或工作流；`ci_config.py check` 与命名基线比对通过，README/专题文档中的相对文件链接与内部锚点经脚本逐项检查有效。

## [2026-12-17] 解耦规范化 CI 配置，加固北京时间与三节点 NTP 默认值

### 背景

- 构建矩阵散落在 6 个 `*-AUTO.yml` 中，`WRT-BUILD.yml` 内嵌 `CONFIG`/`SOURCE`
  静态下拉项和复杂的 `contains` 优先级表达式；新增机型 / 变体需要改多处 YAML。
- `Auto-Clean.yml` / `Cache-Clean.yml` 仍在工作流里内联大段 shell；CI 脚本分散在
  `Scripts/ci/` 与 `.github/scripts/` 两处；清理脚本仅支持单组模式。
- 时区 / NTP 之前只在 `apply-build-settings.sh` 用 `sed` 改 `config_generate`
  的两行时区（匹配不到也会静默返回 0），未改写 `config_generate` 的默认 NTP 列表，
  也未屏蔽 `board.json` 的时区 / NTP 二次覆盖；`DEFAULTS.txt` 的 NTP 顺序与要求不一致，
  时间计算仍硬编码 `TZ=UTC-8`。

### 变更

- 新增 `.github/ci-config.json` 作为唯一配置来源（构建矩阵、源码→分支映射、
  16 个配置的机型/架构/归组/允许的 MT 模式、默认主题/时区/NTP）。
  新增 `Scripts/ci/ci_config.py`：`matrix` 生成自动矩阵、`resolve` 校验并解析
  手动构建目标、`check` 校验配置与 `Config/*.txt` / `WRT-BUILD.yml` 下拉项 /
  `Config/DEFAULTS.txt` 的一致性。
- 6 个自动工作流改为「轻量 `matrix` job + `WRT-CORE`」，不再硬编码矩阵；
  `WRT-BUILD.yml` 新增 `prepare` job 由 `ci_config.py resolve` 校验目标并推导
  `WRT_VARIANT` / 默认分支 / 主题；`BRANCH` 留空自动取源码默认分支。
- 工作流规范化：`WRT_TEST` 改为 `boolean`；统一 `permissions`（显式最小权限）、
  `concurrency`、顶层 `TZ: Asia/Shanghai`；`WRT-CORE` 声明 `contents: write` 与 `TZ`。
- CI 脚本统一归位 `Scripts/ci/`（`.github/scripts/patch-init-env.py` 迁移）；
  `clean-old-releases.sh` 扩展 `--group/--keep-latest/--all`（保留新旧 Tag 归组兼容）；
  新增 `clean-workflow-runs.sh`、`cache-clean.sh`；`Auto-Clean.yml` / `Cache-Clean.yml`
  改为调用脚本；命名守卫工作流新增 CI 配置一致性校验并覆盖相关路径触发。
- `Config/DEFAULTS.txt` 新增 `TIMEZONE=CST-8` / `ZONENAME=Asia/Shanghai`，
  `NTP_SERVERS` 固定为 `ntp.tencent.com time.cloudflare.com ntp.aliyun.com`；
  `apply-build-settings.sh` 对时区 / NTP 做严格校验并把生效值写入 `GITHUB_ENV`。
- 新增 `Scripts/patch-system-defaults.py`：改写上游 `config_generate` 的静态时区与
  NTP 默认值（仅保留三台）、屏蔽 `board.json` 覆盖、校验无其他 NTP 残留并做 `sh -n`；
  `apply-build-settings.sh` 改用该脚本替代裸 `sed`；首启 `99zz-ntp-defaults` 同步使用
  `TIMEZONE` / `ZONENAME` / `NTP_SERVERS`，清空上游与 DHCP NTP。
- `init-build-vars.sh` 与 `apply-online-upgrade-preset.sh` 统一 `TZ=Asia/Shanghai`，
  不再硬编码 `TZ=UTC-8`。产物文件名、Release Tag 与在线升级预设命名规则未改动。
- 「自用」配置保持独立区分：`H5000M-WIFI-YES-NETMONITOR` 独立每日工作流、
  `variant=自用`（Release 分组 / Tag 前缀「自用」）、固件模组段 `SelfUse`，
  不进入公开 MT5700 / NetWiz / FM350 分类；`ci_config.py check` 强制校验该归组约定。
- `ci_config.py resolve --format env` 增加换行校验并注明输出为字面 `KEY=VALUE`、
  禁止 `eval` 执行；本仓库工作流统一走 `--format gha` 写 `$GITHUB_OUTPUT`，无此隐患。

### 验证

- `python3 Scripts/ci/ci_config.py check` 通过；`matrix` / `resolve` 各组合输出校验通过。
- 产物命名守卫 `verify-artifact-naming.sh` 与基线逐字节一致；全部工作流 YAML 解析、
  `bash -n`、`shellcheck -S error`、`actionlint` 通过。
- `patch-system-defaults.py` 在 `immortalwrt/immortalwrt@master` 与
  `VIKINGYFY/immortalwrt@owrt` 的 `config_generate` 样本上实测通过（含幂等重跑）。

### CI 失败修复（配置漂移）

- `Config/GENERAL.txt` 移除 `CONFIG_PACKAGE_proto-bonding=y`：上游 `immortalwrt` 主树与
  packages feed 已无 `proto-bonding` 包，避免 `defconfig` 阶段出现无效请求。

### CI 失败修复（定时触发布尔输入）

- 现象：`H5000M 自用定时编译` 等定时运行约 1 分钟后失败，仅「生成编译矩阵」成功，
  `WRT-CORE` 编译任务未创建。
- 根因：`WRT-CORE.yml` 的 `WRT_TEST` 输入改为 `boolean` 后，各带 `TEST` 手动输入的
  入口仍直接传 `${{ inputs.TEST }}`；定时（`schedule`）触发时 `inputs.TEST` 为空字符串，
  与 `boolean` 类型不匹配，可复用工作流调用任务在调度阶段即无法创建。
- 修复：`H5000M-NETMONITOR-AUTO`、`FM350-AUTO`、`NetWiz-AUTO`、`X86-MT-AUTO`、
  `WRT-BUILD` 统一改为 `WRT_TEST: ${{ inputs.TEST || false }}`。

## [2026-12-07] 修复 Wi-Fi 名称 / 地区码等无线默认值注入失败

### 背景

- 无线默认值（SSID / 密码 / 加密方式 / 国家码 / 频宽）由
  `Scripts/apply-build-settings.sh` 用 `sed -i` 直接改上游
  `package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc`。
- 上游 `VIKINGYFY/immortalwrt@owrt`（本仓库 H5000M / AP3000M / NetWiz /
  FM350 的实际构建源）已把该文件从 `print(\`set ${si}.ssid='...'\`)` 模板
  改写为 `set_section(name, 'wifi-iface', { ssid: ..., key: ... })` 对象字面量。
  旧的四条替换模式在真实文件上**全部匹配不到**（实测 NO-OP）：
  - `s/ssid='.*'/…/`
  - `s/key='.*'/…/`
  - `s/encryption='.*'/…/`
  - `s/country='.*'/…/`
- `sed -i` 匹配 0 处仍然返回 0，脚本也没有任何断言，于是表现为
  「编译全绿，但固件里 Wi-Fi 名称带 `-2.4G` / `-5.2G` 频段后缀、国家码是上游
  默认的 `US`、加密是 `psk2+ccmp`」。只有频宽三条 sed 命中。
- 同一份脚本对 `immortalwrt/immortalwrt@master`（X86 等）仍然有效，
  所以问题表现为「部分机型正常、部分机型不生效」，极难定位。
- 另有三处长期隐患：
  - `WIFI_SH=$(find ./target/linux/mediatek/filogic/... -name '*set-wireless.sh')`
    上游早已移除该文件，分支恒不命中；`find` 报错被 `2>/dev/null` 吞掉。
  - `Config/DEFAULTS.txt` 用裸 `source` 解析，`WIFI_SSID=My WiFi` 这类值会让
    该行报错、其后所有变量丢失，最终以**空 SSID** 注入。
  - `WIFI_COUNTRY` 等环境变量会被 `DEFAULTS.txt` 覆盖，与文档声明的
    「环境变量 > 配置文件」优先级相反。

### 变更

- `Scripts/apply-build-settings.sh`：
  - **新增三层注入**，不再单靠源码 sed：
    1. `files/etc/config/router-tool` —— 上游新版原生 build-time preset 接口
       （`cfg.get_all('/etc/config/router-tool').defaults`，要求 section 名
       `defaults`、类型 `wireless`，且同时给出 `ssid` 与 `key`）；
    2. `files/etc/uci-defaults/99zz-wireless-defaults` —— **权威注入**，首启执行，
       覆盖 SSID / 密码 / 加密 / 国家码 / 频宽。命名用 `99zz` 前缀以保证排在
       AP3000M 的 `99-ap3000m-eeprom` 之后（后者会把 radio1 htmode 改回 `HE80`）；
       带 `/etc/wireless-factory-defaults` 签名标记，默认值不变时不会覆盖用户在
       LuCI 里的修改，改了 `DEFAULTS.txt` 才重新种子；6GHz 频段不覆盖。
    3. 源码级频宽 sed 保留，并**逐条校验是否命中**，未命中给出 `::warning::`
       而不是静默失败。
  - 自动识别上游 `mac80211.uc` 属于哪一代实现，按需启用源码级 SSID 注入。
  - `Config/DEFAULTS.txt` 改为**严格解析**（白名单键名、支持引号包裹、语法错误
    报行号并终止），不再裸 `source`。
  - 环境变量优先级修正为真正的「环境变量 > 配置文件 > 内置兜底」。
  - 新增**编译期参数校验**：SSID 1–32 字节且无控制字符、密码 8–63 位可打印
    ASCII、国家码 2 位大写、加密方式与频宽白名单、主机名与 IP 格式。违反即
    `::error::` 终止，错误文案给出当前值与合法范围。
  - `WIFI_ENCRYPTION` / `WIFI_COUNTRY` / `WIFI_2G_HTMODE` / `WIFI_5G_HTMODE`
    一并回写 `$GITHUB_ENV`，Release 说明可展示实际生效值。
- 新增 `Scripts/ci/verify-wireless-defaults.sh`：编译前校验注入产物
  （脚本存在 / 可执行 / `sh -n` 语法 / 变量齐全 / 执行顺序 / 幂等标记 /
  `router-tool` 的 section 名与类型 / 复刻上游的 SSID 与 key 校验正则）。
- `WRT-CORE.yml`：在「生成配置并执行 defconfig」之后新增
  「校验无线默认值已注入」步骤（依赖 `./files`，必须晚于配置生成）。
- `Config/DEFAULTS.txt`：补齐解析规则与取值约束说明。

### 验证

- 对 `VIKINGYFY/immortalwrt@owrt` 的真实 `mac80211.uc` 实测：旧四条 sed 全部
  NO-OP、频宽三条 HIT —— 与本次根因一致。
- 在模拟的 wrt 源码树上实跑新脚本：`router-tool` 与 `99zz-wireless-defaults`
  均正确生成，`verify-wireless-defaults.sh` 全项通过。
- 设备端模拟（mock `uci`）验证首启效果：`OWRT-2.4G` / `OWRT-5.2G` → `OWRT`、
  国家码 `US` → `CN`、`HE20`/`HE80` → `EHT40`/`EHT160`、`psk2+ccmp` → `psk-mixed`；
  幂等（签名未变不覆盖用户修改）与重新种子（签名变更即生效）均符合预期。
- 反向测试：SSID 超长 / 含单引号、密码过短、国家码小写、频宽与加密方式非法、
  主机名非法、`DEFAULTS.txt` 语法错误，全部在编译期被拦截并给出明确文案。
- 全部改动文件为 LF；`bash -n` 与 YAML 解析均通过。

### 已知限制

- SSID 与密码不允许包含 `'` 与 `\`（uci 配置与生成的 shell 片段均以单引号
  包裹，无法安全转义），命中会直接报错而非静默截断。
- 改完 `DEFAULTS.txt` 后若设备走 **sysupgrade** 升级，需删除
  `/etc/wireless-factory-defaults` 才会重新应用新默认值；全新刷机自动生效。
- 6GHz 频段的地区码与频宽不参与注入（需单独规划 regdom，强行覆盖可能让 6G
  射频起不来）。

## [2026-12-06] CI 健壮性优化：修复 reusable secrets 传递、API 重试、cache v5

### 背景

- `WRT-CORE.yml` 的 `on.workflow_call` 从未声明 `secrets`，导致步骤里
  引用的 `secrets.TAYGEDO_TOKEN` 在 reusable workflow 中始终为空，
  Taygedo 取包只能退化为匿名访问。
- `Scripts/Packages.sh` 的版本查询失败时会静默拿到空 tag，随后版本比较
  直接跳过，表现为「编译全绿但版本没更新」。
- `fluxdown-download` 复合 action 仍使用 `actions/cache@v4`（Node 20），
  会触发 Node.js 20 弃用告警。

### 变更

- `WRT-CORE.yml`：`on.workflow_call.secrets` 显式声明 `TAYGEDO_TOKEN`
  （`required: false`）。
- 7 个调用方（`WRT-BUILD` 与 6 个 `*-AUTO`）统一加 `secrets: inherit`，
  把仓库级 secret 传入 reusable workflow。
- `Scripts/Packages.sh`：`UPDATE_VERSION` 的 API 请求启用 `-f`、`--retry 3`、
  `--max-time`，失败时输出 `::error::` 并终止；资产下载失败不再静默写入
  空 `PKG_HASH`。
- `.github/actions/fluxdown-download/action.yml`：`actions/cache@v4` → @v5
  （Node 24），消除 Node 20 弃用告警。

### 验证

- 全部工作流与复合 action 通过 YAML 解析；`Scripts/Packages.sh` 通过 `bash -n`。
- 代码、提交历史与远端归档重新扫描，确认不含任何明文凭据。
- GitHub 端工作流全部 `active`，reusable secrets 声明被正确解析。

## [2026-12-06] 编译频率调整：除自用配置外改为每周一自动编译

### 背景

- 需要把「除自用配置以外」的编译从每日改为**每周一 05:00 CST**，
  自用配置 `H5000M-WIFI-YES-NETMONITOR` 保持**每日**不变。
- GitHub Actions 的 `schedule.cron` 按 **UTC** 解释，而仓库注释与文档统一用
  CST 表述，换算错误会得到「周二早上」而不是「周一早上」。

### 变更

- `H5000M-MT-AUTO.yml` / `AP3000M-MT-AUTO.yml` / `X86-MT-AUTO.yml` /
  `FM350-AUTO.yml` / `NetWiz-AUTO.yml`：cron 由 `0 21 * * *` 改为
  **`0 21 * * 0`**（UTC 周日 21:00 = 北京时间周一 05:00）。
  - 注意 `0 21 * * 1` 是 UTC 周一 21:00 = 北京时间**周二** 05:00，
    属常见误写，已在各文件注释中明确标注。
  - 三个 `*-MT-AUTO.yml` 的头部描述同步改为「每周一」。
- `H5000M-NETMONITOR-AUTO.yml`（自用）：**未改动**，仍为每日 `0 21 * * *`。
- `Auto-Clean.yml`（清理）与 `Cache-Clean.yml`（缓存）：不属于编译工作流，
  定时策略不动；`Auto-Clean` 仍每日只轮换 30 天以前的 Actions 日志，
  不参与编译发布链路。
- `WRT-CORE.yml`：checkout 步骤的历史注释由「改为每日定时」改为
  「按各工作流自身 schedule 定时（自用每日，其余每周一）」。
- `README.md`：工作流矩阵中三个编译入口的触发机制改为每周一；
  「编译与清理顺序」段拆出独立的「编译频率」说明，写清 UTC 换算与
  自用例外；顺带修正 `Cache-Clean.yml` 的表格描述——该文件早已移除
  每周定时全量清空（冷启动实测 211.8 分钟），原表格仍写「每周定时」。
- `docs/index.html`：首页标标语由「每日云编译」改为
  「定时云编译（自用每日 · 其余每周一）」。

### 验证

- 5 个编译工作流的 cron 均为 `0 21 * * 0`，自用配置仍为 `0 21 * * *`，
  `Auto-Clean.yml` 仍为 `0 21 * * *`，`Cache-Clean.yml` 无 schedule。
- 全部工作流 YAML 可解析，且 `run` 块通过 `bash -n`。
- 所有改动文件复核为 LF 换行。

## [2026-12-06] H5000M 自用配置接入 luci-app-daeuniverse（dae 核心）

### 背景

- 需要在自用配置 `Config/H5000M-WIFI-YES-NETMONITOR.txt` 中加入
  [QiuSimons/luci-app-daeuniverse](https://github.com/QiuSimons/luci-app-daeuniverse)，
  并确保能成功编译。
- 该仓库含三个包：`dae`（olicesx/dae 的 kdae 分支，Go + eBPF）、
  `honk`、`luci-app-daeuniverse`（LuCI 壳）。
- 接入前逐项核实了依赖与冲突，发现四个必须处理的硬问题（详见下方「变更」）。

### 变更

- **新增 `Scripts/Packages-Daeuniverse.sh`**（取包，与 `Packages-Honk.sh` 同一套边界）：
  - 只取 `dae` 与 `luci-app-daeuniverse`，**不取上游的 `honk/`** —— 本仓库已有
    独立的 honk 链（`Packages-Honk.sh` 从 QiuSimons/luci-app-honk 取包），两个源
    都叫 `honk`，同时导入必然撞名。
  - **剔除 `feeds/packages/net/dae`**：immortalwrt/packages 的 `net/dae` 定义的是
    官方 daeuniverse/dae 2.0.0（走 `golang/host` + `bpf-headers` 在 buildroot 内
    源码编译），与本仓库要用的 QiuSimons kdae 分支**包名完全相同**。两者并存时
    OpenWrt 在 scan 阶段随机取其一，表现为「编译全绿但固件里的 dae 不是预期版本」。
    清理同时覆盖实体目录与 `package/feeds/*` 下由 `scripts/feeds` 建的符号链接
    （只删实体目录会留下悬空软链，scan 阶段仍会把它当成一个包）。
  - **刻意不删 `net/daed`**：daed 是独立的 Go 二进制（dae-wing），其 `DEPENDS` 只有
    `kmod-sched-*` / `kmod-xdp-sockets-diag` / `kmod-veth` / `ca-bundle`，并不依赖
    dae 包，删掉属于无谓的连带损伤。
  - 清掉可能混入的预编译 `dae.bin` / `.stamp`：`build_dae_core.sh --if-needed` 会把
    「无 stamp 的 bin」当成预编译直接采用，一旦混入 `aarch64_generic` 的旧 core，
    Cortex-A53 上 apk 直接拒装。
  - 补齐可执行位（`build_dae_core.sh` / `init.d` / `hotplug` / `uci-defaults` /
    `download_dashboard.sh`）与 CRLF → LF 行尾归一化（本脚本落盘晚于 WRT-CORE 的
    「脚本格式规整」步骤，必须就地转换；只处理文本文件，跳过含 NUL 的二进制）。

- **新增 `Scripts/Build-Dae-Prebuilt.sh`**（runner 侧预编译 dae-core）：
  - dae 的 `Build/Compile` 在 `files/dae.bin` 缺失时会现场 clone 源码 + 子模块并用
    Go 1.27 编译，而 buildroot 的包构建环境 PATH 被收敛、`build_dir` 每轮清空，
    等于每次冷编一遍并放大网络失败面。因此与 honk / fm350 / mt5700 一致，改为
    runner 侧预编译，产物落到 `package/dae/files/dae.bin` + `.stamp`，
    `Build/Compile` 的 `--if-needed` 见到同 target 的 stamp 直接跳过打包。
  - 传入 `SRC_DIR` 让 `build_dae_core.sh` 跳过它自己的 clone（它默认 clone 到
    `$SCRIPT_DIR/dae-src`，即包目录内 —— 既污染包目录也享受不到缓存）。
  - 源码钉死 commit 并递归初始化两个 `dae_bpf_headers` 子模块（缺了 `go generate`
    会在找 BPF 头文件时失败）；源码放在 `.rust-build/dae/src` 随缓存复用。
  - 宿主依赖装 `clang` / `llvm` / `file`（`go generate` 用 clang 生成 BPF 对象、
    `llvm-strip` 剥离调试信息），与上游 `build-packages.yml` 的 `prebuild-dae` job
    同一套 apt 包。Go 不重复安装 —— CI 的「预检 Go 工具链」步骤已保证
    `/usr/bin/go`，这里只做可用性复核，缺了直接失败并指向那一步。
  - **stamp 契约**：`build_dae_core.sh` 写的 stamp 内容是 `<arch>-linux`（不是
    Rust 那边的 triple），脚本按同一口径生成并回验，不一致直接失败 ——
    否则 `Build/Compile` 会判为「target changed」而在 buildroot 内重编。
  - 产物校验：静态链接 ELF + `readelf` 架构匹配。

- **`Config/H5000M-WIFI-YES-NETMONITOR.txt`**：
  - 新增 `luci-app-daeuniverse` + `luci-i18n-daeuniverse-zh-cn` + `dae` 段。
  - `CONFIG_DAEU_WITH_HONK` 显式关闭：luci 壳的 `LUCI_DEPENDS` 是
    `+DAEU_WITH_HONK:honk`，留着默认的 y 会给一个未导入的包加依赖，apk 解析直接失败。
  - **必须走内核 BTF**：已核实 immortalwrt 主树、packages feed 与 openwrt/packages
    **都不存在 `vmlinux-btf` 包**。dae 的 BTF choice 若落到 `DAE_USE_VMLINUX_BTF`
    分支，会依赖一个不存在的包 → defconfig 阶段 dae 被静默丢弃，表现为
    「编译全绿、固件里没有 dae」。故打开 `KERNEL_DEBUG_INFO_BTF=y`，并按其 Kconfig
    约束（`depends on KERNEL_DEBUG_INFO && !KERNEL_DEBUG_INFO_REDUCED`）同时打开
    `KERNEL_DEBUG_INFO=y`、显式关掉 `KERNEL_DEBUG_INFO_REDUCED`。
  - 内核 eBPF 前提：`KERNEL_BPF_EVENTS` / `KERNEL_KPROBES` / `KERNEL_CGROUP_BPF`。
  - **不手写无 prompt 的自动符号**：`KERNEL_KPROBE_EVENTS`（`default y if
    KERNEL_KPROBES`）与 `KERNEL_DEBUG_INFO_BTF_MODULES`（`def_bool y`）在 Kconfig
    里没有 prompt，由上述符号自动推导，手写进 `.config` 会被 kconfig 忽略甚至告警。
  - 依赖包按 `dae/Makefile` 的 `DEPENDS` 逐项显式选中（`kmod-sched-core` /
    `kmod-sched-bpf` / `kmod-veth` / `v2ray-geoip` / `v2ray-geosite` / `unzip`）——
    做法与 NetWiz / netmonitor 一致，避免依赖链变动时静默缺包。
  - **与既有 honk 段的 `=n` 协同**：`v2ray-geoip` / `v2ray-geosite` 原先随 honk
    一起置 n，但它们是 dae 的硬依赖，故从 honk 段移除、改由 dae 段显式选中
    （配置层已复核无重复符号，后写不会覆盖前写）。内核 BTF 三件套同理不再关闭。
    `honk` / `luci-app-honk` / `luci-i18n-honk-zh-cn` 仍保持 `=n`，整条 honk 链继续休眠。

- **`.github/workflows/WRT-CORE.yml`**（三步 + 两个缓存步骤，全部配置驱动，
  `env.WRT_DAEU` 由配置文件是否写了 `CONFIG_PACKAGE_luci-app-daeuniverse=y` 推导，
  当前仅自用配置命中，其余机型零影响）：
  - 「导入 luci-app-daeuniverse」—— 位于「更新 feeds 软件源」之后、`defconfig` 之前
    （包未就位时该符号是孤立符号，会被连依赖一起静默丢弃；luci 壳走
    `feeds/luci/luci.mk`，故也必须晚于 feeds）。
  - 「校验 luci-app-daeuniverse 已选中且 BTF / eBPF 前提就绪」—— 覆盖五类真实失败
    形态：包目录缺失、`.config` 未选中、BTF choice 落到 `vmlinux-btf`、内核 eBPF
    前提缺失、feed 同名 `dae` 未被剔除。放在下载与编译之前，失配立刻红。
  - 「预编译 dae 后端（Go + eBPF）」—— **必须排在「预检 Go 工具链」之后**
    （dae 的 go.mod 要求较新的 Go），产物与 stamp 双重落点复核。
  - dae 专属缓存（`wrt-dae-<target>-<hash>`）：dae 不复用 `.rust-build` 缓存 ——
    那份的 key 由 Cargo.lock / honk 指纹算出、与 dae 无关，且它的 save 步骤排在
    dae 预编译**之前**，产物根本进不去。key 绑定 `dae/Makefile` 全文（含
    `DAE_SRC_URL` / `DAE_SRC_VERSION`），上游升版自动失效。

### 验证

- `python3 -c 'yaml.safe_load(...)'` 解析通过，步骤数 50；全部 `run` 块过 `bash -n`；
  新增脚本 `bash -n` 通过。
- 步骤顺序断言通过：`更新 feeds(12) < 导入(19) < defconfig(21) < 校验(28) <
  预检 Go(39) < 计算 dae 缓存键(40) < 恢复缓存(41) < 预编译 dae(42) <
  保存缓存(43) < 编译固件(44)`；`cache-dae-restore` 的 `id` 与 save 步骤的
  `cache-hit` 引用配对无误。
- 取包脚本端到端演练（真实 clone 上游 master `3c4cf95`）：feed 侧 `net/dae` 与
  `package/feeds/packages/dae{,-geoip,-geosite}` 软链被清除、`net/daed` 与
  `daed{,-geoip}` 完整保留、注入的伪造 `dae.bin` / `.stamp` 被清掉、五个脚本可执行位
  补齐、168 个文本文件行尾复核为 LF、包版本 `dae 2026.12.05~6eb099a` /
  `luci-app-daeuniverse 2.0.0` 正确。
- 配置层复核：无重复 `CONFIG_*` 符号（后写不会覆盖前写），关键符号最终值符合预期。
- 端到端编译验证依赖下一次定时/手动运行：确认「导入 luci-app-daeuniverse」与
  「预编译 dae 后端」两步通过，且产物 manifest 中含 `dae` / `luci-app-daeuniverse`。

## [2026-11-26] 修复 NetWiz 两套 X86 构建：宿主 Go 缺失（Launchpad PPA 503）

### 背景

- 2026-11-25 的 NetWiz 定时编译（run 45654150721）中，两套 X86 构建
  （`X86-NETWIZ-MT5700`、`X86-NETWIZ-FM350`）都停在「编译固件」，其余三个
  VIKINGYFY 源机型正常。注解只给出
  `ERROR: package/feeds/packages/dockerd failed to build` 与
  `make[3]: *** [.../dockerd-29.6.1/.built] Error 127`，看不出原因。
- 真实原因是**宿主没有可用的 `go`**：`dockerd` 的 `hack/make/.binary` 走
  `go: command not found`（127 即「命令不存在」）。同一日志里早有前兆——
  `apt install -y golang-1.27-go` 报
  `Error: Unable to locate package golang-1.27-go`，另一套 job 则是
  `golang-1.27-src ... 503 Service Unavailable`，来源都是上游
  `init_build_environment.sh` 依赖的 `ppa.launchpadcontent.net/longsleep/
  golang-backports`。
- 该脚本没有 `set -e`，apt 失败后仍照原样把 `/usr/bin/go` 软链到并不存在的
  `/usr/lib/go-1.27/bin/go`，然后返回 0；CI 于是「环境初始化成功」，缺口
  直到 30 分钟后才在 dockerd 处炸出来。同一时段的 `X86 定时编译`
  （run 45652018618）只是恰好赶上 PPA 可用，`/usr/bin/go` 真实可执行，
  所以看不出问题；两轮用的是同一份 `wrt-tc-x86-immortalwrt-master-73bc086`
  工具链缓存（同为 1048723297 B），缓存本身没问题。

### 变更

- `.github/workflows/WRT-CORE.yml`：新增「预检 Go 工具链（PPA 失效时兜底安装）」
  步骤，位置在「编译固件」之前。
  - 先检查 `/usr/lib/go-<major.minor>/bin/go` 能否执行；不可用时清掉上游遗留的
    悬空软链，改从官方 tarball 安装（`go.dev/dl` 为主，`golang.google.cn`、
    nju / ustc / aliyun 镜像依次回退），落点仍是 `/usr/lib/go-<major.minor>`，
    与上游 init 脚本、以及 OpenWrt `golang1.27` 的 external bootstrap 路径一致。
  - 版本号从 `feeds/packages/lang/golang/golang1.27/Makefile` 的
    `GO_VERSION_MAJOR_MINOR` / `GO_VERSION_PATCH` 读取（当前 `1.27.4`），
    不写死；上游没写 patch 时退回 `go.dev/VERSION?m=text`。
  - 安装后用 `go version` 实测，并要求文件头版本号匹配，避免半截文件当成功。
  - 缓存里若残留「目录在、`go` 跑不起来」的 `staging_dir/hostpkg/lib/go-<ver>`
    会盖住 PATH 前面的系统 Go，这里直接删掉坏目录（保留 stamp，不触发
    源码重编），让 PATH 回退到 `/usr/bin/go`。
  - 最后按 `.config` 判断是否需要 Go（`golang` / `dockerd` / `docker` /
    `containerd` / `runc` / `docker-compose` / `luci-app-dockerman` 任一被选中），
    需要就硬校验 `go version`，不通过立即 `::error::` 失败——纯 C 机型不受影响，
    需要 Go 的机型也不会再白跑半小时才暴露。

### 验证

- `python -c 'yaml.safe_load(...)'` 解析通过，步骤数 44；新增步骤的 `run`
  抽出来过 `bash -n`。
- 版本解析与 `.config` 判定在本地演练通过：`1.27` / `4` → `go1.27.4`；
  选中 `dockerd` 时 `NEED_GO=1`，只有 `curl` 时 `NEED_GO=0`；
  `golang1.27/Makefile` 缺失时回退 `1.27` 且不触发 `errexit`。
- 端到端验证依赖下一次定时/手动运行：确认「预检 Go 工具链」步骤输出
  `系统 Go 可用` 或 `已从官方 tarball 安装 Go`，且 dockerd 不再报
  `go: command not found`。

## [2026-11-26] 修复 MT5700 变体 Rust 预编译全红：包内工具链切换与后端改名

### 背景

- 2026-11-25 定时编译中，五个 MT5700 变体（X86、AP3000M、H5000M、NetWiz 家族）
  同时停在「预编译全部 Rust 后端」，而 FM350 变体正常，说明问题只出在
  `luci-app-mt5700` 这一个包上。
- 上游 `LianXia233/luci-app-mt5700` 自 1.32.12 起在 `src/rust/` 引入
  `rust-toolchain.toml` 锁定 `channel = "1.98.0"`。`Build-Rust-Prebuilt.sh`
  只给 rustup 默认工具链（stable，1.100.0）装 musl target，cargo 进入包目录后
  被 rustup 切到 1.98.0，那套工具链没有 std，编译期直接报
  `error[E0463]: can't find crate for 'core'`。日志里 1.100.0 的版本行取自
  包目录之外，进一步掩盖了真相。
- 上游 2.0.0 起把 Rust 后端由 `at-webserver` 统一更名为 `mt5700d`
  （`Cargo.toml` 的 `package.name` 与 `src/Makefile` 的 `BIN` 同步修改），
  workflow 仍按旧名取产物，工具链修复后又撞上「cargo 成功但未产出」。

### 变更

- `Scripts/Build-Rust-Prebuilt.sh`：
  - 编译前在包目录用 `rustup show active-toolchain` 解析实际生效的工具链
    （包根/上级目录的 rust-toolchain 文件同样覆盖），target 安装、版本日志与
    `BUILD-INFO` 的 `toolchain=` 字段全部跟随它；解析失败先回退官方分发源重试，
    仍失败则明确报错，不再拖到编译期才暴露。
  - cargo 产物缺失时，回退到包内 `src/Makefile` 声明的 `BIN` 名（安装段真正
    读取的变量）重新取产物并给出 warning，上游再改名不会再直接红掉整条链路。
- `.github/workflows/WRT-CORE.yml`：调用参数 `at-webserver` 改为 `mt5700d`；
  Rust 依赖缓存键纳入 `rust-toolchain` 文件指纹，避免两套 rustc 共用同一增量
  目录；预编译步骤开头清空 `BUILD-INDEX`，清单只反映本轮产物。
- `Config/MT5700.txt`：注释同步为 `mt5700d`。

### 验证

- `bash -n`、workflow YAML 解析通过。
- `workflow_dispatch` 触发 X86（run 45650129225，提交 8380791）：日志确认
  `生效工具链 1.98.0-x86_64-unknown-linux-gnu：rustc 1.98.0`，musl target
  安装成功，cargo 47 s 编译完成；同轮暴露的二进制改名问题即上述 BIN 回退修复
  的由来。整轮最终结果见后续补记。

## [2026-11-21] luci-app-homeproxy 切换自用源 LianXia233/packages

### 背景

- `luci-app-homeproxy` 此前随 viking 包组整体从 `VIKINGYFY/packages` 获取。
- 自用 fork `LianXia233/packages` 在 viking 上游基础上维护了 homeproxy 定制：
  订阅节点域名优先使用机场 DoH、失败回落国内 DoH、DNS 地址解析加固等，
  当前版本 `20261121-r2`。

### 变更

- `Scripts/Packages.sh`：`UPDATE_PACKAGE` 新增 `sub` 模式（第 6 个参数指定仓库内
  子目录，使用独立克隆目录 `<包名>-src`，避免与已在 `package/` 下的 `./packages`
  冲突）。
- `Scripts/Packages.sh`：viking 组清理名单移除 `luci-app-homeproxy`，改为单独从
  `LianXia233/packages` 取包：先删除 `./packages/luci-app-homeproxy`，再以 sub
  模式放到 `package/` 根目录（`Handles.sh` 的资源预置与 ucode 修复按根目录查找）。
- `sing-box` 等其余 viking 包来源不变；homeproxy 的
  `sing-box (>=1.15.0_alpha13-r2)` 约束与 viking 组实际版本
  `1.15.0_alpha13-r2` 一致，`FIX_HOMEPROXY_SINGBOX` 无需改写。
- `Scripts/Handles.sh`：homeproxy ucode 兼容覆盖改为按需触发——仅当目标脚本仍含
  `init_action`（`update_subscriptions.uc`）或 `isnan`（`generate_client.uc`）时才
  覆盖，避免把 fork 的机场 DoH 等定制回退。

### 验证

- 沙箱模拟 `wrt/package` 执行导入：得到根目录 `luci-app-homeproxy`
  （`20261121-r2`，含 `fetch_provider_dns`），`./packages/sing-box` 保留，
  旧 `./packages/luci-app-homeproxy` 与临时克隆目录均已清理。
- 兼容覆盖分支实测：新脚本无遗留符号时跳过且文件哈希不变；注入 `init_action`
  后覆盖逻辑正常触发。
- `bash -n` 通过，改动文件保持 LF。

## [2026-11-21] CI 下载接入 FluxDown：init 脚本与 release 资产改为分段/单连接可回退下载

### 背景

- `init_build_environment.sh`、honk 的 Zig / bpf-linker、taygedo 预编译资产此前都用
  curl 单连接下载；上游在境内网络下偶发挂起、断连或返回截断内容，事后校验只能兜底。

### 改动

- 新增 `.github/actions/fluxdown-download/action.yml`（FluxDown CLI 0.6.8 composite
  action，原样落地）：checksum 驱动解析、Range 探测分段、16 段/单连接回退、
  size + digest 缓存校验、可选解压。
- `.github/workflows/WRT-CORE.yml`：`init_build_environment.sh` 改由上述 action 下载到
  `/tmp`；初始化步骤删除 curl 下载分支，只保留文件非空复核与执行重试。
- `Scripts/Build-Honk-Prebuilt.sh`：新增 `fd_download()`，Zig 与 bpf-linker 下载改走
  FluxDown；保留原 sha256 校验，失败自动降为单连接重试。
- `Scripts/Packages-Taygedo.sh`：预编译 Release 资产下载改走 `fd_download()`，仍先写
  `.part` 再原子替换，归档内容校验不变。
- 新增 `Scripts/Install-Rustup.sh`：`Build-Honk-Prebuilt.sh` / `Build-Rust-Prebuilt.sh` /
  `Build-Taygedo.sh` / `Packages.sh` / WRT-CORE 的 rustup 安装点统一调用；rustup-init
  由 FluxDown 分段下载，摘要取自官方 `.sha256` 清单，替代 `curl | sh`。
- `README.md`：补充 CI 下载策略与 action 目录说明。

### 验证

- FluxDown 0.6.8 在沙箱内完成安装、sha256 校验与实际下载；
- 工作流 YAML 解析与全部 shell `bash -n` 通过；
- 敏感信息扫描无命中。

## [2026-11-21] 编译与清理顺序反转：先发布新固件，成功后再清理旧 Releases

### 背景

- 旧流程是 `自动清理`（Auto-Clean）每天 05:00（CST）先清空全部 Releases，再由各
  `*-AUTO` 工作流通过 `workflow_run` 串联触发编译。
- 全量编译按机型 / 变体分散在 6 个工作流中，整体耗时可达数小时；此期间 Releases 为空，
  当天任一环节失败都可能让历史固件提前消失。

### 改动

- 6 个定时编译入口（`AP3000M-MT-AUTO` / `H5000M-MT-AUTO` / `H5000M-NETMONITOR-AUTO` /
  `FM350-AUTO` / `NetWiz-AUTO` / `X86-MT-AUTO`）：触发方式由 `workflow_run`（自动清理完成）
  改为每日 `schedule: 0 21 * * *`（05:00 CST）直接触发，保留手动 `workflow_dispatch`。
- `.github/workflows/WRT-CORE.yml`：
  - 在 `发布固件到 Release` 之后新增 `Clean Old Releases` 步骤——仅当本次发布成功后，
    删除同一归组（`NetWiz` / `MT5700` / `MT5700M` / `FM350` / `自用` / `BASE`）的历史
    `<组名>-<YY.MM.DD>` Tag 与 Release，本次 Tag 始终保留；组名前缀带 `-`，`MT5700`
    不会误匹配 `MT5700M`，历史旧格式 Tag 不在自动清理范围内；
  - `continue-on-error: true`，清理 API 抖动不会把已成功的编译标红；
  - 定时触发不再经过 `workflow_run`，移除 `actions/checkout` 的
    `allow-unsafe-pr-checkout: true`，恢复默认安全策略。
- `.github/workflows/Auto-Clean.yml`：定时任务只清理 30 天以前的 Actions 运行记录，
  不再删除 Releases；手动触发新增 `clean_releases` 开关，原有
  `keep_latest_per_device` 保留每机型最新一个的能力不变。
- `README.md`：同步更新工作流调度表与「先编译发布、后清理旧版」的顺序说明。

### 效果

- 编译或发布失败时旧固件不会被删除，始终保留可回滚的上一版；
- 同组多机型 job 共享 Tag 的机制不变，新 Tag 刚发布时不会被其它 job 的清理误删。

## [2026-11-18] 自用配置接入 honk（eBPF 透明代理）：源码编译 honk-core + 内核 BTF 依赖闭环

### 背景

honk 在 2026-08-12 曾被临时禁用，当时留下的是「`breeze303/openwrt-honk` 的
openwrt-25.12 APK + uci-defaults 首启 `apk add`」方案。该方案有三个结构性问题：

1. **依赖不参与构建期解析**：`kmod-sched-bpf`、`v2ray-geoip`、`rpcd-mod-ucode`
   等缺一个，构建仍然全绿，要到设备首次开机才在 `apk add` 里失败；
2. **上游已经分叉**：`breeze303` 的资产停在旧版本，当前维护的是
   [`QiuSimons/luci-app-honk`](https://github.com/QiuSimons/luci-app-honk)；
3. **内核 BTF 从未打开**：旧的 `GENERAL.txt` 只注释了一行
   `CONFIG_KERNEL_DEBUG_INFO_BTF=y`，但 `Config-kernel.in` 里
   `KERNEL_DEBUG_INFO_REDUCED` 默认 `y` 且与 BTF 互斥，单写一行会被
   `defconfig` 静默丢弃 —— honk-core 是 BPF CO-RE 程序，没有
   `/sys/kernel/btf/vmlinux` 时能装不能跑。
4. **上游预编译包的架构与实机不匹配**：上游 Release 只发 `aarch64_generic`
   的 ipk/apk；H5000M 实机是 Cortex-A53，OpenWrt 给它打的包架构是
   `aarch64_cortex-a53`，apk 会直接拒绝 `aarch64_generic` 的包。因此不能
   复用上游预编译 core，必须从源码编译，让 `honk` apk 的架构跟随 target。

### 改动

- **新增 `Scripts/Packages-Honk.sh`**（只负责取包，不安装 Rust 工具链）：
  - `git fetch --depth=1` 取 `honk_2026.11.15_a9925bd-r1` 的包骨架，复制
    `honk` / `luci-app-honk` 到 `package/`；
  - 删除包内任何 `files/honk-core.bin` / `.stamp` —— 上游 Release 的是
    `aarch64_generic` 预编译 core，H5000M 的 `aarch64_cortex-a53` apk 会拒装，
    而且无 stamp 的 core 会让 `--if-needed` 直接跳过源码编译；
  - 支持 `HONK_REPO` / `HONK_REF` 覆盖，默认 tag 与 `honk/Makefile` 的
    `PKG_VERSION` 同源；不添加 `PKG_BUILD_DEPENDS:=rust/host`。
- **新增 `Scripts/Build-Honk-Prebuilt.sh`**（runner 侧官方 Rust SDK 源码编译，
  与仓库其他 Rust 后端 `Build-Rust-Prebuilt.sh` / `Build-Taygedo.sh` / AirPi
  同一条链路）：
  - 从 `./.config` 的 `CONFIG_TARGET_ARCH_PACKAGES` 推导
    `aarch64-unknown-linux-musl` / `x86_64-unknown-linux-musl`，不依赖
    buildroot 的 `ARCH` 变量；
  - Rust 侧只使用 rustup 官方 SDK（stable 宿主 + `honk-ebpf` 的 nightly
    `-Zbuild-std`），安装 target 后调包内 `build_honk_core.sh`；
  - Zig 版本取上游 `release.yml` 的 setup-zig；bpf-linker 版本 + sha256 取
    `.github/ci/pins.env`；clang / llvm / libbpf-dev / libclang-dev / cmake /
    zstd / xz 只按上游 release.yml 的依赖安装；
  - honk 源码 clone 到 `./.rust-build/honk/src`（钉死 commit），cargo 与
    eBPF 中间产物都留在 `.rust-build`，随现有 Rust 缓存整体复用；
  - 产物写回 `package/honk/files/honk-core.bin` + `.stamp`，并检查 ELF、
    静态链接与 AArch64/X86-64 架构；`Build/Compile` 看到同 target 的 stamp
    后直接跳过，不会在 buildroot 里调 cargo，也不会触发 OpenWrt rust/host。
- **`Config/H5000M-WIFI-YES-NETMONITOR.txt`**：加入 honk 段，显式选中
  `honk` / `luci-app-honk` / `luci-i18n-honk-zh-cn`，以及
  `kmod-sched-core`、`kmod-sched-bpf`、`kmod-veth`、`kmod-nft-queue`、
  `v2ray-geoip`、`v2ray-geosite`、`rpcd-mod-ucode`、`unzip`、
  `jsonfilter`；并写全 BTF 三件套
  （`KERNEL_DEBUG_INFO=y` / `KERNEL_DEBUG_INFO_BTF=y` /
  `# CONFIG_KERNEL_DEBUG_INFO_REDUCED is not set`）。源码编译后 `honk`
  apk 的架构为 `aarch64_cortex-a53`，不会再出现 `aarch64_generic` 被拒装。
- **`.github/workflows/WRT-CORE.yml`**：
  - `初始化构建变量` 增加 `WRT_HONK` 探测（与 `WRT_TAYGEDO` 同机制，只看
    `Config/$WRT_CONFIG.txt` 是否写了 `CONFIG_PACKAGE_luci-app-honk=y`）；
  - 新增「导入 honk / luci-app-honk（配置驱动，可选）」步骤，位置在
    `Packages-Taygedo.sh` 之后、`make defconfig` 之前，并断言
    `feeds/luci/luci.mk` 已就位；
  - 新增「校验 honk 已选中且源码编译前置 / 内核 BTF 就绪」步骤：检查包目录、
    `build_honk_core.sh` / `honk_toolchain.sh`、`Makefile` 仍调用
    `build_honk_core.sh --if-needed`、没有 `rust/host` 依赖、**不允许预编译
    `honk-core.bin` / `.stamp`**、`.config` 六个符号（含
    `CONFIG_HONK_USE_KERNEL_BTF`）、`DEBUG_INFO_REDUCED` 未选中、
    `HONK_USE_VMLINUX_BTF` 未选中；
  - 「预编译全部 Rust 后端」新增第 ⑤ 段 honk：`CONFIG_PACKAGE_honk=y` 时调用
    `Build-Honk-Prebuilt.sh`，成功后复查 `honk-core.bin` 是否落盘；失败
    直接 `RC=1`；
  - Rust 依赖缓存键加入 honk 的 `Makefile` / `build_honk_core.sh` /
    `honk_toolchain.sh` 与 `Build-Honk-Prebuilt.sh`，避免上游 pin 变化时
    误用旧缓存。
- **`Scripts/Packages.sh`**：删除已废弃的 `INSTALL_HONK_PREBUILT`（首启
  `apk add`）函数与注释，改为指向新脚本；**`Config/GENERAL.txt`** 的
  honk 段同步改写为配置驱动说明，不再在通用层启用。
- **README / 本日志**：补充 honk 的源码编译方式、依赖清单、Cortex-A53 /
  apk 架构说明与 BTF 警告。

### 验证

- `bash -n Scripts/Packages-Honk.sh`、`bash -n Scripts/Build-Honk-Prebuilt.sh`、
  `bash -n Scripts/Packages.sh` 通过；`WRT-CORE.yml` 用 PyYAML 解析通过
  （41 steps）。
- 在目标源码树（`VIKINGYFY/immortalwrt@owrt`，`3a4719c`）上做真实
  `make defconfig` 验证（只装 packages/luci feeds，避免无关 feed 干扰）：
  把 `Config/H5000M-WIFI-YES-NETMONITOR.txt` + `Config/GENERAL.txt` 拼成
  `.config`，并补 `CONFIG_PACKAGE_luci=y` / `CONFIG_LUCI_LANG_zh_Hans=y`
  （与 `Scripts/Settings.sh` 的真实追加一致）后执行 `make defconfig`：
  - `CONFIG_PACKAGE_honk`、`luci-app-honk`、`luci-i18n-honk-zh-cn` 全部保留；
  - `kmod-sched-core`、`kmod-sched-bpf`、`kmod-veth`、`kmod-nft-queue`、
    `v2ray-geoip`、`v2ray-geosite`、`rpcd-mod-ucode`、`unzip`、`jsonfilter`
    共 14 个包符号全部被选中；
  - `CONFIG_HONK_USE_KERNEL_BTF=y`，`KERNEL_DEBUG_INFO=y`、
    `KERNEL_DEBUG_INFO_BTF=y`，`DEBUG_INFO_REDUCED` 未选中；
  - 上游 `honk/Makefile` 的 `+HONK_USE_VMLINUX_BTF:vmlinux-btf` 因目标
    源码树没有 `vmlinux-btf` 包而打印一条 warning；内核 BTF 分支不引用它，
    不影响构建。
- **尚未跑完整固件编译**（单次约 1~2 小时；runner 侧源码编译 honk-core 另加
  15~30 分钟）。首次触发 `H5000M-NETMONITOR-AUTO.yml` 时重点观察：
  1. 第 ⑤ 段 honk 预编译是否完成 rustup / Zig / bpf-linker / clang 准备，
     并成功产出 `honk-core.bin` + `.stamp`；
  2. 校验步骤是否确认导入阶段无预编译 core、六个符号与 BTF 三件套；
  3. 编译日志里 `tools/dwarves`（pahole，内核 BTF 用）是否正常，honk-core
     是否走静态 musl 链接；
  4. 产物 rootfs 中 `/usr/bin/honk-core`、`/etc/init.d/honk` 是否存在；
  5. `honk` apk 的架构是否为 `aarch64_cortex-a53`（不是 `aarch64_generic`）。
- 体积影响：源码编译的 `honk-core` 约 27~30 MB（静态 ELF）+ Doona 面板 +
  v2ray geo 数据，rootfs 预计增加约 40~50 MB；H5000M 的 eMMC 容量足够，
  但首次升级前建议确认目标分区余量。

> 上游发新版本时，改 `Scripts/Packages-Honk.sh` 的 `HONK_REF` 默认值即可；
> 包骨架与 `HONK_SRC_VERSION` 同源，Zig / bpf-linker 版本由上游 pins 自动解析。

## [2026-11-17] 修复机型变量为空导致架构段全标 aarch64，并修正架构段自检

### 背景

今天（11-17）定时批次 `NetWiz 变体定时编译`（44010778528）六个作业全部倒在
「整理并打包固件」，注解形如：

```text
##[error]产物架构段 [MT5700] 与 WRT_ARCH [aarch64] 不一致（文件=X86-NetWiz-MT5700-aarch64-26.11.17-combined.vmdk，机型=X86）
##[error]产物架构段 [FM350] 与 WRT_ARCH [aarch64] 不一致（文件=H5000M-NetWiz-FM350-aarch64-26.11.17-sysupgrade.bin，机型=H5000M）
```

同一批次的日志里还有一条更关键的告警：

```text
##[warning]未知机型 ，架构段按 aarch64 生成，请核对产物名
```

机型段是空的。两个缺陷叠加：

1. **机型变量在本步骤内为空**：`初始化构建变量` 步骤只把 `WRT_DEVICE` 写进
   `$GITHUB_ENV`，而 `$GITHUB_ENV` 只对「后续步骤」生效；紧随其后的架构判定
   在同一个 run 块里读 shell 变量 `$WRT_DEVICE`，取到空值 → `case` 落到兜底
   分支 → **所有机型（含 X86）都被判成 aarch64**。
   这也解释了此前的「历史遗留 bug」：X86 资产一直被标成 aarch64。
   今天 X86 定时批次（44010778515）显示 success，实际发布的正是
   `X86-MT5700-aarch64-26.11.17-*` / `X86-FM350-aarch64-26.11.17-*`，在线升级端会
   判架构不符而拒绝升级。
2. **架构段自检按位置切段**：`cut -d '-' -f 3` 在机型（`X86-NetWiz-MT5700`）与
   `WRT_FLAVOR`（`NetWiz-MT5700`）都自带连字符时，第三段被切成 `MT5700` /
   `FM350` / `NetWiz`，于是 NetWiz 家族六个作业全红。非 NetWiz 家族的
   `WRT_FLAVOR` 是单词，切出来恰好等于 `aarch64`，才让这些批次「带病通过」。

### 改动

- `.github/workflows/WRT-CORE.yml`（`初始化构建变量`）：`WRT_DEVICE`、`WRT_TARGET`
  先落 shell 变量再写 `$GITHUB_ENV`，同一步骤内的架构判定不再取空值。
- `.github/workflows/WRT-CORE.yml`（`初始化构建变量`）：新增架构交叉校验——
  `WRT_TARGET=x86` 时架构段必须是 `x86-64`，其余必须是 `aarch64`；不一致在
  初始化阶段立即红掉，不必等编译 1~2 小时后在打包步骤才发现。
- `.github/workflows/WRT-CORE.yml`（`整理并打包固件`）：架构段自检改为按已知
  前后缀精确剥离（先去掉「`<机型>-<模组插件>-`」前缀，再截到「`-<日期>-`」之前），
  连字符数量不再影响判定；架构段真被篡改时依然报错退出并带上机型。

### 验证

- 本地用例：`X86-NetWiz-MT5700`、`X86-NetWiz-FM350`、`H5000M-NetWiz-FM350`、
  `H5000M-SelfUse`、`H5000M-FM350`、`AP3000M-NetWiz-MT5700`、`AP3000M-BASE` 的
  机型/架构/模组段全部解析正确；错配用例（x86 目标却标 aarch64）仍被拦截。
- 用仓库内真实 `Config/*.txt` 跑完整「初始化构建变量」脚本：X86 系列得
  `WRT_ARCH=x86-64`，H5000M / AP3000M 系列得 `aarch64`，不再出现「未知机型」告警。
- 全工作流 `bash -n` 语法检查通过。
- 真机：手动触发 `NetWiz 变体定时编译`（44063435364）**六个作业全部 success**
  （含此前全红的 `H5000M-NetWiz-FM350`、`X86-NetWiz-FM350` 等变体）；
  `NetWiz-26.11.17` Release 里 X86 资产已恢复为
  `X86-NetWiz-MT5700-x86-64-26.11.17-*`，不再是 `aarch64`。

## [2026-11-17] 固件版本标记扩展为结构化多字段

### 改动

- `Scripts/OnlineUpgradePreset.sh`：`firmware-version` 从单行版本号升级为 shell key=value 五字段——`DEVICE`（机型）/`ARCH`（架构）/`BUILD_TIME`（ISO8601 秒+时区）/`BUILD_SEQ`（`seq-<run_id>`，全局唯一、重跑不变、并发不冲突）/`VERSION`（版本）。字段缺失时按约定回退、不阻断；VERSION 缺失则现算 YY.MM.DD。写入后自检字段闭合。
- `.github/workflows/WRT-CORE.yml`：编译前校验五个字段齐全且 VERSION 等于本次编译日期。
- 插件 2.6.13 只从 VERSION 取版本，其余字段进判定依据展示，完全兼容旧单行格式。

## [2026-11-17] CI 自动注入固件版本标记，消除在线升级「判定依据较弱」

### 改动

- `Scripts/OnlineUpgradePreset.sh`：构建期自动写 `./files/etc/online-upgrade/firmware-version`，内容为本次编译日期 `WRT_DATE_DOT`/`WRT_DATE_SHORT`（`YY.MM.DD`，与 tag/资产同源），随固件刷新、每天自动升版；写入后自检内容一致。
- `Scripts/Settings.sh`：调用 preset 增加 `|| exit 1`，注入失败即阻断构建。
- `.github/workflows/WRT-CORE.yml`：编译前校验标记文件存在且内容等于本次编译日期，否则红掉。
- 根因：此前只生成 UCI 预设、从未写固件版本标记，插件只能靠构建时间/过期锚点推断，恒显「判定依据较弱」。

## [2026-11-17] 三仓库统一在线升级规则：独立 tag_rule + 架构段自检

### 改动

- `Scripts/OnlineUpgradePreset.sh`：TAG 追踪模式与过滤正则解耦——`tag=latest`、`tag_rule=^<归组>-`，与另外两个 CI 仓库字段结构一致；自检键数 10 → 11。
- `.github/workflows/WRT-CORE.yml`：校验步骤改为核对 `tag=latest` + `tag_rule` 归组，新增架构段一致性校验（`WRT_ARCH` 必须与固件文件名第三段一致）；打包阶段新增架构段运行时自检，杜绝「声明 x86-64 却产出 aarch64」再次流入 Release。

## [2026-11-15] 修复官方源 firewall4 源码升级导致 X86 构建全红

### 背景

`immortalwrt/immortalwrt:master` 于 2026-11-14 03:42 UTC 合并 `a4ba8240d`（Merge Official Source），把 firewall4 源码包从 `2026-10-29~e6f600c4` 升级到 `2026-11-08~3722eadc`，但随源码带的 `001-firewall4-add-support-for-fullcone-nat.patch` 仍是旧版。新版 `root/etc/config/firewall` 删掉了两行注释，而补丁第一个 hunk 是纯新增（没有删除行），`PatchRebase.py` 的「删除行唯一锚点」无法定位，预检在步骤「校正客制补丁上下文」报 `Hunk #1 FAILED at 5` 并退出，X86 / X86-FM350 / X86-NETWIZ 共 4 个 job 全挂。同批基于 `VIKINGYFY/immortalwrt:owrt` 的 6 个 job 正常（其补丁已在 11-11 刷新过）。

### 改动

- 新增 `Scripts/patches/firewall4/001-firewall4-add-support-for-fullcone-nat.patch`：仅把第一个 hunk 的上下文同步到新版源码（去掉两行注释，改为 `-5,4 +5,8`），增删内容一字不改；实测在 `firewall4-2026.11.08~3722eadc` 上可原样应用，fullcone 选项仍落在 `config defaults` 段内。
- `.github/workflows/WRT-CORE.yml`：步骤「校正客制补丁上下文」执行前，仅在 `WRT_SOURCE=immortalwrt/immortalwrt` 且 `PKG_SOURCE_VERSION` 为 `3722eadc…` 时用上述补丁覆盖上游同名补丁；上游再次升级后自动让位，后续漂移继续由 PatchRebase 兜底。

### 兼容性

- 只影响 `immortalwrt/immortalwrt:master` 且源码版本命中时才生效；其余机型与 fork 源行为不变。
- 未改动 `Scripts/PatchRebase.py`，预检的失败快速中断策略保持不变。

## [2026-11-14] CI：全面适配 Ubuntu 26.04 runner

### 背景

GitHub 自 2026-10-19 起把 `ubuntu-latest` 滚动迁移到 Ubuntu 26.04（预计 11-19 完成）。
上游 `init_build_environment.sh` 的 `check_system()` 代号白名单只到 `noble`，
26.04（`resolute`）会直接报 `[ERROR] Unsupported OS, use Ubuntu 20.04 instead.`
并退出，导致全部编译作业停在初始化阶段。

### 改动

- 全部 `runs-on` 统一显式指定 `ubuntu-26.04`：迁移期内 `ubuntu-latest` 仍可能落到
  24.04，显式标签才能保证三个仓库行为一致。
- 新增 `.github/scripts/patch-init-env.py`：下载上游脚本后注入兼容补丁，把脚本内
  `VERSION_CODENAME` 由 `resolute` 映射为 `noble`，复用上游已验证的 GCC 13 /
  LLVM 23 / noble PPA 参数集；主 apt 源仍使用 runner 的 26.04 原生配置。
  补丁幂等，上游原生支持 26.04 后自动跳过。
- apt 镜像探测的代号兜底由 `noble` 改为 `resolute`。

## [2026-11-12] 修复预检把补丁序列依赖误判为上游漂移（五条 VIKINGYFY 构建全红）

### 背景

2026-11-12 02:10（UTC）的定时批次中，基于 `VIKINGYFY/immortalwrt` 的 5 条构建（FM350、NetWiz、AP3000M、H5000M、H5000M 自用）全部停在「校正客制补丁上下文（上游源码漂移兜底）」，而 X86（`immortalwrt/immortalwrt`）正常：

```
[warn] 004-scope-bridge-flowtable-offload.patch 无法原样应用，尝试重建上下文
    [fail] 重建后仍无法应用：
Hunk #1 FAILED at 493. ... 2 out of 2 hunks FAILED
1 out of 2 hunks FAILED
```

上游在 2026-11-11 07:58 新增了 `004-scope-bridge-flowtable-offload.patch`，它改的正是 `001-add-bridge-flowtable-support.patch` 新引入的 `resolve_bridge_devices()` 与 bridge 表块。`patches/` 在 OpenWrt 里是**按文件名顺序累积**应用的序列，而预检对每条补丁都在「未打任何补丁的原始源码」上单独 `patch --dry-run`：004 要删的行在原始源码里根本不存在，重建上下文必然失败，于是 `return 1` 终止整条构建。

用 CI 实际下载的 `firewall4-2026.11.08~3722eadc.tar.zst` 复现：7 条补丁按序累积应用全部成功（004 之后 `ruleset.uc` 出现 `chain flow_offload`、`fw4.uc` 出现 `resolve_bridge_offload`），而单条试打时 004、005 失配——与日志一致。上游 `package/network/config/firewall4` 自 2026-11-11 11:37 起未再改动（`2bb59802` 与当前 HEAD 的 Makefile / 补丁 blob SHA 完全相同），不存在需要等待的上游修复。

### 变更

- `Scripts/PatchRebase.py`：
  - 预检改为在源码副本上**累积**执行：能原样应用的补丁先 `patch` 真实打上，后续补丁在「前序已生效」的树上判定；
  - 只有真正失配的补丁才重建上下文，重建结果必须 dry-run 与真实应用同时通过才写回；
  - 副本使用独立临时目录，避免 `unpack_source` 返回解包根目录时自我递归。

### 兼容性

- 仅影响预检步骤，`WRT-CORE.yml` 无需改动，固件内容、补丁语义与产物命名均不变；正常批次输出 `[info] 无需改动`；
- 真正打不上的补丁仍然 `exit 1`（已用合成用例验证：目标行被上游删除时保持原补丁不变并非 0 退出）。

## [2026-11-11] CI 增加磁盘空间预检与清理，避免 runner 写满导致编译中断

### 背景

2026-11-11 的 H5000M 定时编译（MT 双配置）只运行 14 分钟即失败，日志顺序为：

1. `##[warning]You are running out of disk space. ... Free space left: 46 MB`；
2. `arm-trusted-firmware-mediatek`（`mt7988-ram-ddr3`）与 `golang-bootstrap [host]` 报编译失败；
3. runner 自身因 `System.IO.IOException: No space left on device` 无法写入诊断日志而崩溃。

同批其余 5 个任务全部成功，前一晚的提交也只改产物命名与文档，故根因是**托管 runner 磁盘容量偏小**，而非源码或配置问题。一次全量编译实测约需 25~30G（`build_dir` 约 16G，`staging_dl`/`tmp`/`toolchain` 约 7G，Rust 产物约 0.6G，另加 ccache），部分区域/批次的根分区明显小于正常的 145G，编译中途即被写满。

### 变更

- `.github/workflows/WRT-CORE.yml`：在「检出仓库代码」之后新增「预检并释放磁盘空间」步骤：
  - 删除镜像预装且与编译无关的大件（`/usr/share/dotnet`、`/usr/local/lib/android`、`/usr/local/share/boost`、`/opt/ghc`、`/opt/hostedtoolcache/CodeQL`），并执行 `apt-get clean`、`docker image prune -af`；
  - 调整后打印 `df -h`，取 `/` 与 `/mnt` 中较小的可用空间作为实际可写空间；
  - 可用空间低于 25G 直接 `::error::` 失败并提示重跑（换取重新调度到新机器）；25~35G 输出 `::warning::` 预警。

### 兼容性

- 仅影响 GitHub Actions 编译流程，不改变固件内容、产物命名与配置；
- 清理项均为托管镜像中与 OpenWrt 编译无关的预装组件，后续步骤所需的依赖仍由「初始化编译环境」正常安装；
- 预检在任何耗时步骤之前执行，空间不足时能在 1 分钟内给出明确结论，不再白跑十几分钟后崩溃。

## [2026-11-10] 产物名加入架构段，修复在线升级插件无法自动匹配

### 背景

`luci-app-online-upgrade` 的 `rust/src/compat.rs` 用结构化比对判定资产：架构取自资产名里的架构词（`arch_check`），机型取自 `board_id` / `board_name` / `model` 归一化后的标识。原命名 `<机型>-<模组插件>-<编译日期>-<固件类型>.<扩展名>` 只有机型和日期，没有任何架构词，因此：

- H5000M / AP3000M 的 sysupgrade 产物一律被判为 `arch_check=undeclared`（「资产未声明架构」）→ `can_upgrade=false`，即使 `model_check=exact` 也不允许自动升级，只能在「固件列表」里人工确认；
- 未配置 `firmware_pattern` 的自动模式因此永远选不到产物，报「未找到可确认匹配的固件」；
- 配了预设规则虽然能升级，但预设的模组段是通配 `[A-Za-z0-9-]+`，同一归组里 `H5000M-NetWiz-FM350` 与 `H5000M-NetWiz-MT5700` 同时命中，插件按资产顺序取第一个 —— 可能刷入错误变体。

### 变更

- `.github/workflows/WRT-CORE.yml`：
  - 「初始化构建变量」新增 `WRT_ARCH`（H5000M / AP3000M → `aarch64`，X86 → `x86-64`）并写入 `GITHUB_ENV`；
  - 重命名规则改为 `<机型>-<模组插件>-<架构>-<编译日期>-<固件类型>.<扩展名>`；
  - 净化 glob、`sha256sums` 重新生成循环、上传白名单同步加架构段；
  - 「下载一览」的命名说明同步更新。
- `Scripts/OnlineUpgradePreset.sh`：`firmware_pattern` 由「模组段通配 + 无架构」改为「模组段精确（`WRT_FLAVOR`）+ 架构段精确」，例如 `^H5000M-NetWiz-MT5700-aarch64-[0-9]{2}\.[0-9]{2}\.[0-9]{2}-sysupgrade\.bin$`。
- `docs/index.html`：`FW_NAME_RE` 接受架构段（模组段改为惰性匹配，避免把架构吞进 flavor 导致 `SelfUse` 等判定失效），兜底固件目录同步改名。
- `README.md`：预设正则表、命名示例与识别要点同步。

### 兼容性

- 架构段插在**日期之前**，旧的宽松正则 `^<机型>-[A-Za-z0-9-]+-[0-9]{2}\.[0-9]{2}\.[0-9]{2}-<类型>$` 仍能命中新名字：已刷旧固件的设备可直接在线升级，不必先手动重刷。
- X86 的 `x86-64` 特意用连字符而非 `x86_64`：旧正则的字符类 `[A-Za-z0-9-]` 不含下划线，用下划线会让老设备失配。
- 日期段 `YY.MM.DD` 位置不变，`version::pick()` 仍取到同一个版本号。
- X86 仍依赖预设规则：x86/64 镜像的 `board_name` / `model` 为 `generic`，属于插件的非身份词表，结构化机型比对必然 `unmatched`；架构段只能确认架构，选对 `efi.img.gz` 还需要预设里的规则（本仓库产出的固件自带预设）。
- 已发布的旧 Release 资产名不变；插件按 `latest` 取新 Tag 时自动用上新命名。

## [2026-11-10] 保留 SHA256 校验资产并按重命名后的固件名重新生成

### 背景

上一版为「Releases 只收固件」把 `sha256sums` 一并排除，但校验文件是 Release 的必要组成：README 里 `expected_sha256` 留空时的自动校验、以及人工 `sha256sum -c` 核对都依赖它。

更重要的是**不能直接沿用 OpenWrt 原生 `sha256sums`**：它记录的是编译输出的原始文件名（如 `immortalwrt-mediatek-filogic-xxx-squashfs-sysupgrade.bin`），固件重命名为 `<机型>-<模组插件>-<编译日期>-<固件类型>.<扩展名>` 后，表里的名字全部指向不存在的文件。上游 `rust/src/hash.rs` 的 `find_sha256_in_text()` 是按**目标固件文件名**逐行匹配哈希的，名字对不上就找不到；多固件 Release 里 `extract_single_sha256()` 又会因「多条不同哈希」拒绝兜底，校验直接失效。

### 变更

- `.github/workflows/WRT-CORE.yml`：
  - 打包阶段仍删除失效的原生 `sha256sums`，但**在 upload 净化完成后按重命名后的固件名重新生成** `sha256sums` 总表，并为每个固件生成 `<固件名>.sha256` 单哈希文件；
  - 上传白名单 glob 天然覆盖以机型前缀开头的 `<固件名>.sha256`；标准总表单独上传，采用「下载已有 → 按文件名去重合并 → 再上传」缓解同组多机型 job 共享 Tag 时的 `--clobber` 覆盖；
  - 「下载一览」用途映射新增 `sha256sums` / `*.sha256` 分支（放在刷机类型判断之前，避免 `-sysupgrade.bin.sha256` 被误标成升级包），说明文案补充校验文件。
- `docs/index.html`：产物识别补充收集校验资产映射，固件卡片新增「SHA256」校验文件下载入口；校验资产结尾不是固件扩展名，天然不匹配 `FW_NAME_RE`，不会误入固件卡片与计数。
- `Scripts/OnlineUpgradePreset.sh`：`expected_sha256` 注释补充自动校验来源；`firmware_pattern` 不变（不匹配校验资产）。
- `README.md` / 变更报告：Release 资产约束精确化为「固件 + 配套 SHA256 校验文件」，补充校验资产表与并发覆盖说明。

### 兼容性

校验资产均为新增，不影响既有固件命名与 `firmware_pattern`；存量旧 Release 无校验资产时，插件 `expected_sha256` 留空会退回 `sha256_source=none`（不校验，也不报错），重新编译对应归组后自动生效。

## [2026-11-10] 固件产物统一命名为「机型-模组插件-编译日期」并收紧 Release 资产

### 背景

原命名 `<设备>-<产品/方案>-<固件类型>.<扩展名>` 不带日期，导致：

- 不同日期 / 不同变体的产物同名，跨天 `--clobber` 互相覆盖，用户无法从文件名判断构建批次；
- 自用变体 `WRT_FLAVOR` 用中文「自用」，GitHub 上传时把非 ASCII 字节化成 `.`，实际资产是 `H5000M-.-sysupgrade.bin`，既不可读也无法被在线升级插件稳定匹配；
- 上游 `version::pick()` 从资产名取「最后一个点分数字」当版本号，原文件名取不到，只能退化成按 Release 发布时间判断新/旧，自用 SNAPSHOT 固件甚至可能误判降级；
- Release 里混入了 `Config-*.txt`、`.manifest`、`kernel.bin`、`rootfs-*.tar.gz` / `rootfs.img.gz` 等非固件辅助文件。

### 变更

- `.github/workflows/WRT-CORE.yml`：
  - 新增 `WRT_DATE_SHORT`（`YY.MM.DD`，`TZ=UTC-8`），同时供固件文件名日期段与 `WRT_RELEASE_TAG` 使用，避免跨零点错位；
  - `WRT_FLAVOR` 全 ASCII 化：自用 `自用` → `SelfUse`，无变体 `""` → `BASE`。**Release 标题与 Tag 仍保持中文**（如 `自用构建 · 26.11.09` / `自用-26.11.09`），只改固件文件名；
  - 重命名规则改为 `<机型>-<模组插件>-<编译日期>-<固件类型>.<扩展名>`；固件类型识别补齐 `efi-iso` / `iso` / `efi-vmdk` / `vmdk`，解决两个 X86 ISO 撞名；
  - 打包阶段排除 `rootfs` / `kernel` 分片与非固件文本，不再兜底搬运 `bin/targets` 残留、不再导出 `Config-*.txt`；新增 upload 净化（只保留本次机型 / 日期的新命名固件）与空目录断言；
  - 上传循环改用命名白名单 glob，Release 资产 100% 是可直接刷写的完整镜像；「下载一览」同步更新命名说明。
- `Scripts/OnlineUpgradePreset.sh`：`firmware_pattern` 改为按新命名锚定机型前缀 + `[0-9]{2}\.[0-9]{2}\.[0-9]{2}` 日期段 + 刷机类型，既能被 `version::pick()` 解析出日期型版本号，也不会匹配轮换前的旧格式资产；`tag` 归组逻辑不变。
- `docs/index.html`：产物识别改为按新命名**结构化解析**（机型 / 模组插件 / 编译日期 / 固件类型四段正则），不再用 `name.includes` 猜测；编译日期取自文件名而非资产上传时间；新增 `SelfUse` / `MT5700M` 筛选；fallback 目录的文件名与下载直链同步补齐日期段并按编译日期倒序展示。
- `README.md` / `Config/*.txt` / 工作流注释：命名规范、预设表与过时说明同步。
- `.gitattributes`：补齐 `*.yml` / `*.yaml` / `*.html` / `*.md` / `*.json` 的 `text eol=lf` 规则。

### 兼容性

新 `firmware_pattern` 不匹配旧格式资产，**需要重新编译一次对应归组**，在线升级插件与下载页才会看到新产物；历史 Release 由 `Auto-Clean` 按既有轮换策略自然淘汰。`WRT_TAG_GROUP` / `Tag` 归组规则未变，`Auto-Clean.yml` 无需改动。

## [2026-11-08] 全机型内置 `luci-app-online-upgrade` 并按机型预设升级配置

### 背景

仓库里的「机型」由 `Config/*.txt` 配置片段 + `WRT-CORE.yml` 运行期变量
（`WRT_DEVICE` / `WRT_FLAVOR` / `WRT_TAG_GROUP`）共同决定：3 个硬件机型
（H5000M / AP3000M / X86）各带 5~6 种变体，合计 16 份设备配置。
在线升级插件此前不在任何机型的构建里，用户升级只能手动下载固件。

插件的检查/下载/刷写全部由 Rust 二进制 `online-upgrade` 完成，Makefile 的
`Build/Prepare` 与 `Build/Compile` 为空，因此**必须在构建阶段把二进制预编译好**
放到 `root/usr/bin/online-upgrade`，否则包会装出一个没有可执行文件的空壳。

### 变更

新增脚本：

- `Scripts/Packages-OnlineUpgrade.sh`：全机型无条件把插件源码 clone 到
  `package/luci-app-online-upgrade/`。仓库不是 feeds 布局，走 tree 内 clone；
  直连失败回退 `https://gh.acg2.mom/` 镜像；清掉 `.git` / `.github`；
  文本文件统一转 LF 并按字节复核；四段结构断言（`feeds/luci/luci.mk` 引用、
  `./root/usr/bin/online-upgrade` 安装项、`rust/Cargo.toml`、默认 UCI 配置）
  任一不满足即失败，避免上游改布局后静默产出坏包。另做 v2 二进制路径
  三方对齐断言：上游 `90-online-upgrade-auto` 曾判定 v1 的
  `/usr/bin/online-upgrade.sh`，该缺陷已在上游 `98a966a` 修复为
  `[ -x /usr/bin/online-upgrade ]`，因此脚本改为按内容判定、幂等 ——
  仅检测到 v1 路径时才改写，上游已修复则一行不动；最终断言文件内无
  `online-upgrade.sh`、守卫判定的就是 `/usr/bin/online-upgrade`，
  与 `Makefile` 安装项、WRT-CORE 预编译落点三者一致。
- `Scripts/OnlineUpgradePreset.sh`：按机型生成 `./files/etc/config/online-upgrade`
  （overlay 约定路径，打进 rootfs）。设备→固件名正则：
  `X86` → `^X86-.*-efi\.img\.gz$`，`H5000M`/`AP3000M` →
  `^<设备>-.*sysupgrade\.bin$`；发布通道归组取 `latest@^<WRT_TAG_GROUP>-`；
  其余 8 项（`repo` / `min_size_mb` / `proxy` / `expected_sha256` /
  `dl_workers` / `dl_chunk_mb` / `dl_stall_sec` / `dl_retries`）写固定默认值。
  生成后自检键数与 tag 一致性。

改动：

- `Scripts/Settings.sh`：无条件追加 `CONFIG_PACKAGE_luci-app-online-upgrade=y`，
  并调用 `OnlineUpgradePreset.sh` 生成预设。
- `.github/workflows/WRT-CORE.yml`：
  - defconfig 之前新增「导入 luci-app-online-upgrade（全机型）」；
  - 「预编译全部 Rust 后端」新增第 ④ 段，用 `RUST_NO_INJECT=1` +
    `RUST_OUT_BIN` 把二进制直接落到包内安装路径，并校验产物非空；
  - 「预下载源码包」之前新增校验步骤，断言包已导入、`.config` 已选中、
    Makefile 安装项仍在、预设 `firmware_pattern` / `tag` 与本机型一致。
- `README.md`：插件矩阵补一行；新增「在线升级」小节，含各机型预设、
  X86 UEFI/BIOS 需人工确认的提醒、10 个配置项含义表。

### 验证

- 两个新脚本 `bash -n` 通过；按 H5000M / AP3000M / X86 × MT5700 / FM350 /
  NetWiz / 自用 / BASE 组合模拟生成预设，10 个键齐全且正则可匹配实测
  Release 资产名（`H5000M-MT5700-sysupgrade.bin`、`AP3000M-MT5700-sysupgrade.bin`、
  `X86-NETWIZ-MT5700-efi.img.gz`）。
- `WRT-CORE.yml` YAML 解析通过；`.config` 键名与上游 `Makefile` 的
  `BuildPackage` 包名一致。
- `Scripts/Packages-OnlineUpgrade.sh` 在本地实跑通过：clone 成功、20 个文本
  文件行尾复核为 LF、四段结构断言通过；上游守卫已是 v2 路径，脚本未改写并
  通过一致性断言。另用构造用例验证了「检测到 v1 → 改写」与「守卫路径不符
  → 构建失败」两个分支。
- 未验证：完整固件构建需 ubuntu runner + OpenWrt 交叉工具链，本地无法执行；
  X86 取 UEFI（`efi.img.gz`）而非 BIOS（`combined.img.gz`）需按实际刷机方式确认。

## [2026-11-07] 修复定时编译全部卡在「初始化编译环境」：镜像切换重试 + 步骤硬超时

### 背景

2026-11-07 05:04 UTC 一轮定时编译中，NetWiz / FM350 / X86 三组共 7 个 job 全部
失败在「初始化编译环境」，同批 2 个 job 成功。对比两边：

- 成功 job 该步骤耗时 3 分 28 秒（05:04:16 → 05:07:43），全程走
  `azure.archive.ubuntu.com`，46.5 MB 的包 0.8 秒下完；
- 失败 job 该步骤从 05:04 一直跑到 06:06~06:50（62~106 分钟），最终被 runner
  判定通信超时；这批 job 的日志在 API 侧整段缺失
  （`/actions/jobs/<id>/logs` 返回 `BlobNotFound`），只剩步骤状态可见。

也就是说 11-06 加入的「探测择优 + 有界重试」没有覆盖今天的形态：探测发生在
步骤开始那一瞬，判定 azure 正常；随后 bulk 下载断连，而 `timeout` 只给直接
子进程（bash）发信号，脚本里的 apt/dpkg 变成孤儿继续持锁并占用日志管道，
step 迟迟不结束，直到 runner 失联、日志一并丢失。另外上游脚本第一步就是
`apt full-upgrade -y`，每天拉一遍全量升级，进一步放大了下载量。

### 变更

`.github/workflows/WRT-CORE.yml`：

- **「初始化编译环境」增加 `timeout-minutes: 60`**：宁可早失败并保留日志，
  也不让镜像黑洞把 job 拖到 runner 失联。
- **「选择 apt 镜像」输出 `APT_MIRROR`**：记录本次判定的主镜像，供重试时切换。
- **重试改为换链路**：单次上限 1800 s → 1500 s；第二次尝试前调用
  `switch_apt_mirror`，在 `azure.archive.ubuntu.com` 与 `archive.ubuntu.com`
  之间互换（同时重写 `apt-mirrors.txt` 与 `sources.list.d/*.sources`）。
  探测正常但随后断连的场景由此获得一次真正换源的机会。
- **重试前清理孤儿进程**：`kill_stalled_init` 按名字清掉残留的
  `init_build_environment.sh` / `apt` / `apt-get` / `dpkg`，避免第二次
  卡在 dpkg 锁上，也避免管道被孤儿进程占住导致 step 不结束。
- **收紧传输参数**：新增 `Acquire::http::Connection-Timeout "15"`（原只有
  数据空闲超时，建连黑洞不受控），`Acquire::Retries` 3 → 5。
- **禁用上游脚本的 `apt full-upgrade -y`**：托管 runner 镜像本身已是近期更新，
  `apt install` 也会按需升级依赖，全量升级对编译零收益却显著放大下载量。
  用 sed 注释该行并校验命中；上游改写法未命中时输出 warning 并保留原行为，
  不静默跳过、也不硬失败。

### 验证

- `yaml.safe_load` 解析通过，`core` 共 36 个步骤；两个改动步骤的 `run` 块
  经 `bash -n` 语法检查通过。
- full-upgrade 补丁在真实上游脚本（2026-10-29 版）上实测：命中第 228 行并
  注释为 `# [CI] 跳过 full-upgrade …: apt full-upgrade -y $BPO_FLAG`，
  补丁后脚本 `bash -n` 通过。
- 实际提速与重试切换行为待本轮 `TEST=true` 手动编译确认。

## [2026-11-07] 全部 Rust 插件改走官方 Rust SDK 交叉编译 + cargo 缓存提速

### 背景

11-06 的 mt5700 链接修复（`.cargo/config.toml`）解决了「能不能编过」，但三个 Rust
插件 —— `luci-app-mt5700`（at-webserver，含 tokio/rustls/ring）、
`luci-app-h5000m-fancontrol`（零依赖）、`luci-app-fm350`（fm350d）—— 仍然把 cargo
埋在包内 Makefile 里，随「编译固件」在 build_dir 里编译：

- build_dir 每轮 CI 清空，Rust 依赖树每次从零构建。mt5700 单包 ~90 秒，fm350d
  依赖更重，全在固件编译中段排队，串行吃掉总时长；
- 这条链路依赖 buildroot 对 `CARGO_HOME`/`PATH` 的透传。`toplevel.mk` 会剥离环境里的
  `CARGO*`/`RUST*`，11-06 五个工作流全红证明这条透传链有多脆弱 —— 修复只是把
  配置换成了 make 剥不掉的通道，cargo 依然跑在 buildroot 里；
- 产物到了固件编译中后期才暴露问题（坏链接器、坏架构都要等到 make 编到该包）。

而 taygedo / airpi 早已是「runner 侧 rustup 官方工具链预编译 → 注入产物」的形态，
稳定运行已久。三个滞留包是历史欠账。

### 变更

- **新增 `Scripts/Build-Rust-Prebuilt.sh`**：统一 Rust 后端预编译器，在 runner 侧
  （buildroot 外）用 rustup 官方工具链交叉编译，rustc/cargo 始终来自官方 SDK，
  全程不触发 OpenWrt 的 `rust/host` 源码构建。要点：
  - 架构取 defconfig 后的 `.config`（`CONFIG_TARGET_ARCH_PACKAGES`），映射到
    `<arch>-unknown-linux-musl` triple；
  - 链接器用 `staging_dir` 里与固件同源的 `<arch>-openwrt-linux-musl-gcc`（缺失时
    先 `make toolchain/install`，命中工具链缓存秒过；零依赖 crate 无链接器时回退
    rustc 自带 self-contained musl）；
  - `CC_<triple>` / `AR_<triple>` / `CARGO_TARGET_<TRIPLE>_LINKER` 三套并设，覆盖
    ring 的 `cc` crate 与 cargo 各自的读取习惯；包内 rsproxy 镜像配置临时清空
    （runner 在境外，直连 crates.io 更快）；
  - `cargo build --locked --release --target <triple>`，产物先过尺寸/静态性
    （无 INTERP）/架构（`file`）三重自检再落盘；
  - **cargo 目标目录固定在 `./wrt/.rust-build/<包名>/target`** —— 这是提速的关键：
    配合 CI 缓存，依赖不变时只增量重编业务 crate（秒级），依赖树不再每次从零构建；
  - 幂等：BUILD-INFO 记录 src_rev + triple，同源同靶直接复用产物。
- **注入 `CI-RUST-PREBUILT` 守卫块**：编译成功后向包 Makefile 追加守卫（fm350 为
  `$(eval` 之前插入，重指 `RUST_OUT` 并把 `Build/Compile` 换成存在性校验；luci.mk
  型包覆盖 `compile` 目标取用 `<包>/prebuilt/<bin>`）。产物缺失时 wildcard 守卫
  自动失效，回退原始 cargo 路径 —— `Packages.sh` 写入的 `.cargo/config.toml`
  链接器兜底（11-06 修复）原样保留，形成双保险。注入不识别包结构时显式告警跳过，
  绝不瞎改。
- **`WRT-CORE.yml` 新增三个步骤**：
  - 「计算 Rust 依赖缓存键」：所有包 `Cargo.lock` 内容做 sha1 指纹，绑定缓存 key
    （与 OpenWrt 上游 commit 解耦：上游漂移不使 Rust 缓存失效）；
  - 「恢复/保存缓存（Rust 交叉编译产物 & cargo 注册表）」：`./wrt/.rust-build`、
    airpi / taygedo 的既有目标目录、`~/.cargo/registry`、`~/.cargo/git` 一次收齐，
    airpi 与 taygedo 的既有预编译步骤一并向缓存迁移（不改动其脚本本身）；
  - 「预编译全部 Rust 后端（官方 Rust SDK 交叉编译）」：按 `.config` 实选状态逐包
    驱动统一脚本，任一失败步骤红掉（不做静默回退）。
- **删除 fm350 / h5000m-fancontrol 两个 rustup target 准备步骤**：rustup 安装与
  target 添加由统一脚本自含，不再散落。

### 迁移后的 Rust 包全景

| 包 | 之前 | 现在 |
|---|---|---|
| luci-app-mt5700 | buildroot 内 cargo（固件编译期，每次冷编） | runner 预编译 + 守卫注入 + 缓存 |
| luci-app-h5000m-fancontrol | buildroot 内 cargo | 同上 |
| luci-app-fm350 | buildroot 内 cargo | 同上 |
| luci-app-airpi-fancontrol | runner 预编译（无缓存） | 既有脚本 + 注册表/目标目录缓存 |
| luci-app-taygedo | runner 预编译（无缓存） | 同上 |
| luci-app-mt5700m（FOLD） | runner 侧 rust-lld，零依赖秒级 | 不变 |

任何包的 buildroot 内 cargo 路径此后只在守卫回退（预编译产物缺失）时才会触发。

### 验证

- `bash -n` 与工作流 YAML 解析通过；新脚本纯 LF。
- 注入逻辑用三个上游包的真实 Makefile 做 fixture 实测：
  - fm350 型守卫块准确插在 `$(eval $(call BuildPackage…))` 之前，`RUST_OUT` 重指
    与 `Build/Compile` 覆盖就位；
  - mt5700 / h5000m 型守卫分别命中 `$(BIN)` / `$(BINARY)` 变量；
  - GNU make 实测：产物在位时 `make -n compile` 展开为守卫的 `cp` 路径，产物缺席
    时回退原始 cargo 配方；`install: compile` 依赖链不受影响；
  - 重复注入幂等（第二次识别 marker 跳过）。
- 缓存键计算、恢复/保存步骤的路径与 key 组装经 YAML 解析复核。
- 沙箱端到端实测（x86_64 宿主 + 真实 cargo）：统一脚本从 `.config` 推导 triple、
  rustup 装靶（镜像缺件自动回退官方分发源）、cargo 构建至 `.rust-build/<包>/target`、
  产物自检（静态 pie / 已 strip / 架构匹配）、落盘 `src/prebuilt/`、写入 BUILD-INFO
  并注入守卫块，全链路通过；注入后的 Makefile 在 `make clean && make install` 下
  由守卫直接取用产物装配到 DESTDIR，全程零 cargo 调用。
- 端到端效果（缓存命中后的实际提速、守卫在真实 build_dir 中的取用）待本轮
  CI 运行确认；当天 6 个定时编译（跑在 11-06 两个修复之后的 main 上）进行中。

## [2026-11-06] 修复编译固件失败：luci-app-mt5700 的 ring 交叉链接改走 .cargo/config.toml

### 背景

`X86-FM350` 之外的 4 个 job 停在「编译固件」，`luci-app-mt5700` 报：

```
error: linking with `cc` failed: exit status: 1
  = note: /usr/bin/ld: unrecognized option '--fix-cortex-a53-843419'
make[4]: *** [Makefile:86: compile] Error 101
ERROR: package/luci-app-mt5700 failed to build.
```

`--fix-cortex-a53-843419` 是 aarch64 专属选项，宿主 x86 的 BFD ld 不认；它由 `ring` 的
build.rs 经 `cargo:rustc-link-arg` 注入。`ring` 是今天才进入依赖树的：上游
`luci-app-mt5700` 在 18:01 CST 的 PR #46 给 `src/rust` 引入 `tokio-tungstenite` + rustls，
12:30 UTC 的构建刚好赶上，日志里随即出现 `Compiling ring v0.17.14`。11-05 成功那次
日志里一条 `Compiling` 都没有 —— 也就是说这条路径此前从未真正链接过 ring。

之所以落到宿主 `cc` 链接，是因为缓解它的 `RUSTFLAGS` 压根到不了 cargo。
ImmortalWrt `include/toplevel.mk` 有一条：

```make
unexport $(foreach v,$(filter CARGO CARGO_% RUST% SCCACHE_%,$(.VARIABLES)), \
	$(if $(filter environment,$(origin $(v))),$(v)))
```

凡来自环境的 `RUST*` / `CARGO_*` 都会在包构建前被摘掉。所以 `SETUP_RUST_FOR_MT5700`
写进 `GITHUB_ENV` 的 `RUSTFLAGS=-C link-self-contained=yes -C linker=rust-lld` 是
**结构性无效**的：失败日志里该变量确实出现在「编译固件」步骤环境中，cargo 却仍用 `cc`
链接，与此完全吻合。这个机制从建立起就没生效过，只是过去没有 ring 而不暴露。

### 变更

- **`Scripts/Packages.sh`：`SETUP_RUST_FOR_MT5700` 不再写 `RUSTFLAGS` 环境变量**，
  改为向 crate 目录写 `src/rust/.cargo/config.toml`：

  ```toml
  [target.aarch64-unknown-linux-musl]
  linker = "aarch64-openwrt-linux-musl-gcc"
  ```

  config.toml 由 cargo 自己读取，make 无从剥离，是唯一可靠的通道。链接器取交叉 gcc
  而非 `rust-lld`：rust-lld 不是编译器驱动，接不住 ring 传来的 `-Wl,` 前缀参数；
  `<arch>-openwrt-linux-musl-gcc` 与固件同一份 musl，其 ld 认得这个 erratum 选项
  （`Build-Taygedo.sh` 处理 ring 用的就是它）。失败日志里该名字被裸名调用 1378 次，
  证明包构建期间它确实在 PATH 上。
- 写成 `[target.<triple>]` 段而不是全局 `build.rustflags`：proc-macro 与 build.rs
  必须继续用宿主链接器，全局段会让它们一起变成交叉链接而失败。上游若已自带
  config.toml 则保留不覆盖。
- 目标三元组按 `WRT_TARGET` 映射（x86 → `x86_64-...`），crate 目录缺失时显式报错退出，
  不再静默走回坏路径。

### 验证

- `SETUP_RUST_FOR_MT5700` 产物实测：aarch64 与 x86 两种 `WRT_TARGET` 生成的 config.toml
  均可被 TOML 解析器读回；重复执行不会覆盖已有配置。
- ring 的实际交叉链接只能在 CI 上验证，需在 fix 分支跑一轮非 TEST 构建确认。

## [2026-11-06] 修复初始化编译环境：apt 镜像按真实批量吞吐择优，传输超时落盘到 apt.conf.d

### 背景

上一笔「初始化编译环境改为有界重试」（PR #14）合入后，当天 12:30 UTC 的一轮里
`X86-FM350` 仍停在 `Process completed with exit code 124`（被 `timeout` 判超时）。
日志显示 661 MB 依赖里 `texlive-binaries` 单个 8.5 MB 走了 3 分钟，即约 50 kB/s；
同一时段 `deb.nodesource.com` 的 39.5 MB 一秒内下完，同批 job 里也确实有几个全绿
—— 不是全网抖动，是 `azure.archive.ubuntu.com` 按 runner 随机命中的吞吐退化。
超时与重试只会把「慢」变成「失败」，不会让它变快。

上游脚本自己调 apt，读不到步骤里那串 `-o Acquire::*` 参数，所以真正会卡死的
661 MB 下载始终没有任何传输超时。

同类问题在兄弟仓库还多一层：`timeout --kill-after=N sudo <cmd>` 这种顺序下，超时信号
发给 `sudo` 所在的进程组，`sudo` 被 SIGKILL 后已无力再转发信号，它拉起的 `apt` 成孤儿
继续持有 `/var/lib/dpkg/lock-frontend`。`OpenWRT-CI-H5000M` 的 MT5700M job 就是这样
连续 3 轮 `It is held by process 10001 (apt)`，空烧 30 分钟后 exit 1。本仓库的
`sudo timeout ...` 顺序本来是对的，但缺重试后的可续传保障。

### 变更

- **新增「选择 apt 镜像」步骤**：按实测吞吐在 `azure.archive.ubuntu.com` 与
  `archive.ubuntu.com` 之间择优。测速目标用 `universe/.../Packages.xz`（15.0 MB，
  apt 自己就要下载）配 `Range` 只取前 8 MB。小文件测的是连接建立而不是持续吞吐：
  `OpenWRT-CI-H5000M` run 124 用 1.76 MB 的 `Packages.gz` 探测，实测输出
  `azure=45627172 archive=1045578`，把退化镜像判成快 44 倍，而几分钟后同一个 azure
  下 bulk `.deb` 只有约 50 kB/s。新探测下这种退化必然现形：8 MB 在 50 kB/s 时要 160 秒，
  直接顶穿 `--max-time 25`；azure 正常时 8 MB 不到 1 秒，保持默认。
  代号取自 `/etc/os-release`，runner 换版后目标 404 会让两边都测到 0，判定退回
  「保持默认」，属安全降级而非误切换。备用镜像走 `https://`。
- **写入 `/etc/apt/apt.conf.d/99-ci-transfer-guard`**：传输超时与 `DPkg::Lock::Timeout`
  移到 apt 自己的配置里，对上游脚本内部的 apt 调用同样生效 —— 这正是上一笔只加在
  `APT_OPTS` 命令行 `-o` 参数上覆盖不到的部分。既然 conf.d 已覆盖本步骤全部 apt 调用，
  `APT_OPTS` 就删掉了，超时机制只留一处，不再有两套互相重叠、改一处漏一处的配置。
- **`init_build_environment.sh` 最多跑两次**：apt 已下载的 .deb 留在
  `/var/cache/apt/archives`，第二次只补缺的部分，等于断点续传。保持 `sudo` 在前、
  `timeout` 在后（顺序颠倒就会留下持锁孤儿 apt，见上），并加注释说明原因；
  失败时 `pgrep -a apt` 把持锁者留在日志里。

### 验证

- 工作流 YAML 通过解析，全部 `run:` 块通过 `bash -n`。
- 镜像判定逻辑用桩 `curl` 跑五个场景：azure 退化（切换）、两者都正常（不切换）、
  两边都慢（保持默认）、azure 更快（不降级）、探测失败返回 0（切换）—— 结论均符合预期。
- 两个探测目标 URL 实测存在、支持 Range，本机批量测速返回量级合理。
- 实际初始化耗时需在 fix 分支的 CI 上确认。

## [2026-11-06] 修复定时编译全部卡在「初始化编译环境」：apt 下载卡死改为有界重试

### 背景

2026-11-06 的 6 个定时编译工作流（H5000M 双配置 / H5000M 自用 / AP3000M / X86 /
NetWiz / FM350，共 13 个 job）全部失败，同一时段的 `H5000M-CI-Qmodem`
（OWRT-ALL 失败 2 个 job、MTK-AUTO 被取消）与 `OpenWRT-CI-H5000M`（MTK-AUTO
失败 2 个 job）也一样，三仓库共 17 个 job。三仓库 HEAD
（`ddba852` / `fb3c1de` / `d0060cd`）与 11-05 成功那次完全一致，runner 镜像也
没变（ubuntu-24.04 / `20261101.360.1`），上游
`init_build_environment.sh` 的 `Last-Modified` 仍是 2026-10-29，因此不是仓库
代码、也不是上游脚本漂移。

用 API 取 job 日志时，失败 job 的日志 blob 一律 `BlobNotFound`（整运行的
日志 zip 只有 22 字节空包，对比 11-05 成功运行同端点 150 KB / 810 KB 正常），
即 runner 在挂死时被终止、日志根本没上传。check-run 注解只留下
`The hosted runner lost communication with the server`。

复跑同一个 job（`42142545093` attempt 2）拿到了日志，定位到真实卡点：整段
`初始化编译环境` 从 11:16:51 一直跑到被取消的 11:58（41 分钟仍未走完），日志
里是一条条 `Get: http://azure.archive.ubuntu.com/...` 的依赖下载，单包间隔
20 s / 40 s / 174 s / 186 s / **549 s**，其中 `texlive-bibtex-extra` 单个包
79.1 MB、`texlive-base` 21.7 MB。同一批命令在诊断探针里（11:42 的另一台
runner）整段只用 2 分 53 秒，`upstream rc=0`。结论：托管 runner 的 Ubuntu 镜像
偶发单包卡死，把 3.5 分钟的步骤拖成 40 分钟以上，最终触发 runner 通信超时。

### 变更

- `.github/workflows/WRT-CORE.yml`「初始化编译环境」：
  - 所有 apt 调用加 `APT_OPTS`（`Acquire::http::Timeout=30`、
    `Acquire::https::Timeout=30`、`Acquire::Retries=3`），单包卡住 30 s 后
    放弃并重试，不再无限等待；
  - 上游 `init_build_environment.sh` 由 `bash <(curl -sL ...)` 改为
    `curl -fsSL --connect-timeout 15 --max-time 180` 先落盘再执行，下载失败
    直接失败（原写法在下载失败时会执行空脚本并"成功"退出）；
  - 上游脚本外包 `timeout 1800`：正常 3~5 分钟，超过 30 分钟按镜像异常处理，
    立即失败并保留完整日志，而不是挂到数小时被 runner 终止、日志全丢。

不删任何校验步骤、不提高超时阈值，只把"无限等待"改成"有界失败 + 可查日志"。

### 验证

- 临时诊断工作流在同一份命令序列上实跑：`upstream rc=0`、`[SUCCESS] All
  dependencies have been installed.`，整段 2 分 53 秒（run 42212196533）。
- 改动后的命令序列在本分支上用探针工作流逐段复跑：12:06:44 → 12:10:15
  （3 分 31 秒），同样输出 `[SUCCESS] All dependencies have been installed.`
  （run 42215163749，验证后已删除该探针）。
- 定时编译工作流只由 `workflow_run`（自动清理完成）与 `workflow_dispatch`
  触发，普通 PR 不会触发整条构建；守护逻辑的等效验证是下一次定时运行。

## [2026-10-31] 默认主题 vantage 补齐：Aurora 保留可选 + 修复默认样式不生效

### 背景

本仓库此前已把默认主题切到 `anothaDev/luci-theme-vantage`（7 个工作流的
`WRT_THEME: vantage`、`Packages.sh` 的 vantage 克隆、`Settings.sh` 的
`${WRT_THEME:-vantage}` 兜底），但保留 Aurora 与"真的生效"这两件事没做全：

1. `Settings.sh` 仍按上游写法无条件写三行
   `luci-theme-$WRT_THEME` / `luci-app-$WRT_THEME` / `luci-app-$WRT_THEME-config`。
   对 vantage，第三行是并不存在的 `luci-app-vantage-config`，defconfig 阶段被
   静默丢弃——`.config` 与真实产物不一致，排障时无法区分"没编进去"与"本来没有"。
2. Aurora 只是被 `Packages.sh` 克隆下来，`.config` 里没有任何 `luci-theme-aurora`，
   集合依赖又已换成 vantage，因此 Aurora **根本没编进固件**，与"保留但不默认"
   的预期相反。
3. 默认样式不由集合依赖决定。/etc/config/luci 的 `luci.main.mediaurlbase` 是
   conffile，sysupgrade 保留旧配置时仍指向 `/luci-static/aurora`；而 Aurora 已不在
   固件里，该路径直接是死链，LuCI 只能靠自身的主题回退逻辑兜底，落到哪个主题
   取决于 `/www/luci-static` 的枚举顺序。

### 变更

- `Scripts/Settings.sh`：主题配套包改为白名单映射（aurora →
  `luci-app-aurora-config`、vantage → `luci-app-vantage`、argon →
  `luci-app-argon-config`），不再盲拼 `-config` 后缀；`WRT_THEME != aurora` 时
  追加 `luci-theme-aurora` + `luci-app-aurora-config`，让 Aurora 随固件编入、
  在「系统 → 语言和界面」可切换；新增「默认主题种子」段，构建期生成
  `files/etc/uci-defaults/40-luci-default-theme`（字典序排在 `30_luci-theme-*`
  之后），首启动把 `mediaurlbase` 指向 `/luci-static/$WRT_THEME`，并用
  `luci.main.theme_seeded` 记录已种子的默认主题：同一代主题只种一次，用户
  自选主题不会被每次升级重置，日后更换默认主题时该值不等、种子重新生效。
  主题目录不存在（未编入）时脚本直接退出，不留坏路径。
- `Scripts/Handles.sh`：新增 vantage 进度条标签字体修复
  （`anothaDev/luci-theme-vantage#52`，与上游 CI 同一 sed）：把
  `.cbi-progressbar::before` 的 `font: 500 var(--fs-micro)/1.2 var(--mono)` 改为
  `font: inherit; line-height: normal`，避免取值标签用等宽字体在窄屏/中文下被截断。
  补丁前统计目标串出现次数，命中与否都写日志，上游自行修正后自动跳过。

工作流的 `WRT_THEME: vantage`、`Packages.sh` 的四个主题源均无需改动。

### 验证

- `Settings.sh` 主题段在 `vantage` / `aurora` / `argon` 三组取值下隔离实跑：
  vantage → `luci-theme-vantage` + `luci-app-vantage` + `luci-theme-aurora` +
  `luci-app-aurora-config`；aurora → 仅主题 + 配置 App（不重复叠加）；
  argon → `luci-theme-argon` + `luci-app-argon-config` + aurora 两项。
- 种子脚本用桩 `uci` + 临时 `www/luci-static` 复现三种情形：未种子 → 依次写
  `luci.themes.<Name>` / `mediaurlbase` / `theme_seeded` 并 commit；已种子 →
  零写操作；主题未编入 → 零写操作。
- vantage CSS 补丁对上游 v1.0.11 的 `vantage.css` dry-run：仅目标 `font:` 一行
  被替换，其余零改动。
- `bash -n` 两个脚本通过；改动文件全 LF。

## [2026-10-30] 修复 homeproxy ucode 模块导出缺失（hasForceProxyRules）

### 背景

`Scripts/homeproxy/generate_client.uc` 覆盖上游 `luci-app-homeproxy` 的同名
脚本，该版本在 `import { ... } from 'homeproxy'` 中引入了
`hasForceProxyRules`，并用它决定 `bypass_mainland_china` 模式是否启用
geoip-cn 快速旁路。但覆盖只替换了 `generate_client.uc` 与
`update_subscriptions.uc`，`homeproxy.uc` 仍来自 `VIKINGYFY/packages`，
其中并未导出该符号，构建出的固件在服务启动与订阅更新阶段直接抛：

    Syntax error: Module /etc/homeproxy/scripts/homeproxy.uc does not export 'hasForceProxyRules'

客户端配置因此无法生成，`/var/run/homeproxy/sing-box-c.json` 缺失，
代理全面失效，订阅更新以 exit code 2 退出。

### 变更

- `Scripts/Handles.sh`：在 homeproxy ucode 修复段之后新增幂等补丁逻辑，
  仅当 `generate_client.uc` 引用该符号且 `homeproxy.uc` 未导出时才追加
  实现；上游补齐后该段自动跳过，不会与上游更新冲突。
- `Scripts/homeproxy/generate_client.uc`：不做改动，保持现有覆盖版本。

### 验证

修复后 `ucode -L /etc/homeproxy/scripts -e 'import { hasForceProxyRules } from "homeproxy"'`
导入通过；`sing-box check` 无 error；无 Proxy List 时
`route_exclude_address_set` 正确输出 `["geoip-cn"]`（快速旁路生效）；
代理与直连均正常。

## [2026-10-28] 默认主题切换为 Vantage（aurora 保留）；viking 包组新增 UPnP 插件

### 背景

上游 VIKINGYFY/OpenWRT-CI 于 2026-10-27 将默认主题由 aurora 切换为
vantage（`anothaDev/luci-theme-vantage`），并在 `VIKINGYFY/packages` 的
viking 包组中新增 `miniupnpd` 与 `luci-app-upnp`（UPnP IGD / PCP /
NAT-PMP 端口自动映射）。本仓库作为其 fork，同步该配置，使固件默认界面
与上游保持一致，并具备 UPnP 端口自动映射能力。

### 改动

- `Scripts/Settings.sh`：
  - `WRT_THEME` 内置兜底默认值由 `aurora` 改为 `vantage`；
  - 「配置文件修改」段补上上游同款的 `CONFIG_PACKAGE_luci-app-$WRT_THEME=y`
    （与上游一致的三行写法），`WRT_THEME=vantage` 时即启用
    `luci-app-vantage`（Vantage 仪表盘首页）；
- `Scripts/Packages.sh`：
  - 新增主题源
    `UPDATE_PACKAGE "vantage" "anothaDev/luci-theme-vantage" "main"`；
  - `aurora` / `aurora-config` 主题源**保留未动**（`Scripts/Handles.sh`
    的 aurora 菜单样式修复同步保留），仅不再作为默认主题；
  - viking 包组清理名单追加 `miniupnpd`、`luci-app-upnp`；
- `.github/workflows/`：7 个调用方的 `WRT_THEME` 由 `aurora` 改为
  `vantage`（AP3000M-MT-AUTO / FM350-AUTO / H5000M-MT-AUTO /
  H5000M-NETMONITOR-AUTO / NetWiz-AUTO / WRT-BUILD / X86-MT-AUTO）。

### 说明

- `luci-app-upnp` 的编译配置无需改动：`Config/GENERAL.txt` 已含
  `CONFIG_PACKAGE_luci-app-upnp=y`（与上游同款写法，全部机型叠加）；
  `miniupnpd` 由该插件的 `LUCI_DEPENDS:=+miniupnpd` 自动选中，上游同样
  不单独设置该符号；
- 依赖版本约束 `LUCI_EXTRA_DEPENDS:=miniupnpd (>=20261027-r7)` 与
  `VIKINGYFY/packages` 的 `PKG_VERSION:=20261027` / `PKG_RELEASE:=7`
  正好吻合，不会复现 homeproxy 那类版本约束不满足导致的 world 安装失败；
- 该源的 `miniupnpd/patches/` 仅含 `010-upnp-igdv2-compat.patch` 与
  `900-miniupnpd-format-xml-to-make-some-app-happy.patch`，正是
  `FIX_MINIUPNPD_STALE_PATCHES` 注释中注明「对 2.3.11 可全链干净应用」的
  两个，不会触发补丁失配导致的编译中断；
- `anothaDev/luci-theme-vantage` 一个仓库同时提供 `luci-theme-vantage` 与
  `luci-app-vantage` 两个包，`Packages.sh` 整仓克隆后由 feed 扫描自动
  发现，主题与配套 App 一次克隆即可编入；
- `luci-app-$WRT_THEME-config` 一行保持不变：仅 aurora 等带独立配置 App
  的主题存在该包，vantage 下该符号不存在，由 `make defconfig` 静默丢弃
  （上游同样保留此行）；
- aurora 切回方法：将各工作流的 `WRT_THEME` 与 `Settings.sh` 的兜底默认值
  改回 `aurora` 即可，主题源与菜单样式修复均已在位。

## [2026-10-27] 修复 firewall4 客制补丁失配导致的编译中断（新增补丁上下文自动重定基）

### 背景

上游 firewall4 升级到 `2026-10-26~bac1d656` 后，immortalwrt 自带的
`001-firewall4-add-support-for-fullcone-nat.patch` 第 8 个 hunk 打不上：

```
patching file root/usr/share/ucode/fw4.uc
Hunk #8 FAILED at 2261.
1 out of 8 hunks FAILED
make[3]: *** [Makefile:60: ...prepared...] Error 1
ERROR: package/network/config/firewall4 failed to build.
```

原因是上游把 `zone.dflags.helper` 的初值由 `true` 改为 `false`（改为在 helper
循环里按 `helper.available` 逐个置位），而补丁把该行当作上下文行，内容对不上
即整包 prepare 失败，X86 / H5000M / AP3000M 全部变体会在开局 40 分钟处挂掉。

### 改动

- 新增 `Scripts/PatchRebase.py`：客制补丁上下文自动重定基工具。先用
  `patch --dry-run` 判定补丁能否原样应用，能打的一字不改；打不上时按
  「删除行块在目标文件中的唯一匹配」作为锚点重建 hunk 上下文（只重建上下文，
  绝不改写 `+` / `-` 增删内容），重建结果必须整体 dry-run 通过才写回，
  否则保持原补丁不变并非 0 退出；
- `.github/workflows/WRT-CORE.yml`：在「保存缓存（下载源码包）」之后新增
  「校正客制补丁上下文（上游源码漂移兜底）」步骤，对
  `package/network/config/firewall4` 执行上述预检。耗时约 2 秒，
  上游把补丁补齐后自动 no-op；
- `README.md`：`Scripts/` 目录树同步补充新脚本。

### 说明

- 预检在 `build_dir` 解包之前完成，失败会立即中止并给出具体 hunk，
  不再白跑完整编译；
- 重建后的补丁经实测与人工修正版逐字节一致（`fw4.uc` 全部 8 个 hunk 通过，
  fullcone 的 IPv4/IPv6 分支与 `auto_helper` 判定均保持原语义）；
- 该脚本不绑定单个包，`--package` 可指向任意带 `patches/` 的包，
  后续其它上游漂移可复用。

## [2026-10-26] H5000M 风扇插件切换到 LianXia233 分支（3.2.0 原生 Rust 控制器）

### 改动

- `Scripts/Packages.sh`：`luci-app-h5000m-fancontrol` 的上游源由
  `FAN789/luci-app-h5000m-fancontrol` 切换为
  `LianXia233/luci-app-h5000m-fancontrol`（3.2.0：原生 Rust 静态控制器、
  六标签 LuCI 页面、5G 模组温度桥接，schema v3 配置自动迁移）；
- `.github/workflows/WRT-CORE.yml`：新增「准备 H5000M 风扇插件 Rust 交叉编译
  目标」步骤（`contains(env.WRT_CONFIG, 'H5000M')` 时执行）——3.x 插件的
  `src/Makefile` 在包构建内直接调 `cargo build --target
  aarch64-unknown-linux-musl`，静态 musl 目标自带链接器，无需构建 rust/host；
  runner 的 rustup 安装持久化，后续「编译固件」步骤直接可用；
- `README.md`：致谢区插件链接同步更新。

### 说明

- 六个 H5000M 配置（WIFI-YES / NETMONITOR / FM350 / NETWIZ-MT5700 /
  NETWIZ-MT5700M / NETWIZ-FM350）均选中该插件，统一生效；
- 非 H5000M 机型（AP3000M / X86 / FM350 变体）构建路径不受影响。

## [2026-10-07] 暂时禁用 MT5700M 变体编译：模组方案不稳定，暂停全部 MT5700M 入口

### 背景

MT5700M（方案 A：luci-app-mt5700m + sms-tool_q + ubus-at-daemon）近期
编译 / 运行不稳定，为避免持续产出不可用固件，自 2026-10-07 起暂时禁用
全部 MT5700M 变体的编译入口；MT5700（方案 B）不受影响，继续照常编译。

### 改动

- `.github/workflows/H5000M-MT-AUTO.yml` / `AP3000M-MT-AUTO.yml` / `X86-MT-AUTO.yml`：
  定时编译矩阵移除 `MT5700M`，仅保留 `MT5700` 单配置；
- `.github/workflows/NetWiz-AUTO.yml`：NetWiz 家族矩阵删除 3 个
  `-NETWIZ-MT5700M` 组合 job（H5000M / AP3000M / X86），保留 MT5700 / FM350 组合；
- `.github/workflows/WRT-BUILD.yml`：手动编译下拉移除 3 个
  `-NETWIZ-MT5700M` 配置项与 `MT5700M` 模式，MT Mode 默认改为 `MT5700`，
  表达式强制只认 `MT5700`（API 手动传 `MT5700M` 也按空处理）；
- `.github/workflows/WRT-CORE.yml`：新增「检查 MT5700M 是否已暂时禁用」守卫
  步骤，任何入口传入 `MT_MODE=MT5700M` 均直接报错终止，防止漏网调用；
- `Config/MT5700M.txt` 配置层保留未动，恢复时无需重写配置。

### 恢复方法

将上述入口中的 MT5700M 配置项加回、移除 WRT-CORE.yml 守卫步骤即可恢复。

## [2026-10-03] 修复 H5000M NETMONITOR 定时编译失败：CR 复核误报二进制文件

### 背景

`H5000M 自用定时编译（NetMonitor + Taygedo）`（run 37081208739）在
「导入 luci-app-netmonitor / luci-app-taygedo」步骤失败，
`Scripts/Packages-NetMonitor.sh` 报 `luci-app-netmonitor / luci-app-taygedo
仍存在含 CR 的文件，行尾归一化未完成` 并 exit 1，整次编译在取包阶段即中断。

### 根因

`Scripts/Packages-NetMonitor.sh` 的行尾归一化复核把 clone 下来的**全部文件**
当作文本检查：`find` 收集所有 `-type f` 后先 `sed -i 's/\r$//'` 再逐字节比对
`wc -c` 与 `tr -d '\r' | wc -c` 的长度。但 PNG / ZIP 等二进制文件的字节流
天然含 `0x0D`（图片数据块、压缩头等），`tr -d '\r'` 必然改变长度，于是被
误判为「含 CR 未归一化」。本次报错的文件正是上游
`tests/preview/screenshots/*.png` 与 `.trae-html-share-packages/.../index.html.zip`，
与文本行尾无关，属误报。

另外日志中持续出现 `line 119: error: command not found` 噪声：该行
`echo "...解析期无 $(error)..."` 的 `$(error)` 未转义，被 bash 当作命令替换
执行（幸而是 echo 参数内的命令替换，`set -e` 不因此退出，仅吞掉该词并刷一行
报错，不影响结果）。

### 修复

- `Scripts/Packages-NetMonitor.sh`：
  - 归一化与复核前先用「是否含 NUL 字节」（`wc -c` vs `tr -d '\0' | wc -c`）
    过滤出文本文件：二进制文件既不跑 `sed`（避免行替换损坏二进制），也不参与
    CR 复核（消除误报）；判定只依赖 `tr` / `wc`，与既有复核逻辑同构，
    Git Bash / MSYS 下行为一致，不引入 `file` / `grep -I` 等二进制语义
    各平台不一致的工具；
  - 第 119 行 `$(error)` 转义为 `\$(error)`，消除 `command not found` 噪声。

## [2026-10-03] 无线默认配置补齐 WiFi 版本：H5000M 2.4G 由 AX 修正为 BE，双频同步世代

### 背景

上一轮已按设备 WiFi 世代拆分 `Config/Defaults.txt`（WiFi6 无后缀 / WiFi7 `_WIFI7` 后缀），
但 WiFi **版本**并未显式配置，仍由 `Scripts/Settings.sh` 按设备硬编码 htmode 前缀。
其中 H5000M（WiFi7）的 2.4G 沿用了 WiFi6 世代前缀 `HE`（802.11ax / AX），
与 5G 的 `EHT`（802.11be / BE）不同代，2.4G 实际以 WiFi6 模式工作。

### 根因

`Scripts/Settings.sh` 的 htmode 生成分支：
`WRT_DEVICE=H5000M` 时 2.4G 固定 `HE${WIFI_2G_WIDTH}`（WiFi6），
仅 5G 使用 `EHT`（WiFi7）；而 `Config/Defaults.txt` 只管理频宽数值，
WiFi 版本（AX / BE）无法按世代配置，也未与 2.4G / 5G 双频同步。

### 修复

- `Config/Defaults.txt`：无线两节各新增显式 WiFi 版本变量，2.4G / 5G 同步同一世代：
  - WiFi6（AP3000M）：`WIFI_2G_MODE=AX` / `WIFI_5G_MODE=AX`（802.11ax）；
  - WiFi7（H5000M）：`WIFI_2G_MODE_WIFI7=BE` / `WIFI_5G_MODE_WIFI7=BE`（802.11be），
    即 2.4G 与 5G 均按 BE 工作，修正此前 2.4G 为 AX 的默认配置；
  - 频宽保持 AP3000M 与 H5000M 均为 2.4G `40MHz`、5G `160MHz`。
- `Scripts/Settings.sh`：
  - H5000M 世代选择块同步覆盖 `WIFI_2G_MODE` / `WIFI_5G_MODE`，并增加
    `AX` 兜底（配置文件缺失 / 旧版本地手动构建不报错）；
  - htmode 生成改为按模式 + 频宽推导：`AX → HE`、`BE → EHT`，2.4G / 5G 双频
    严格同步 WiFi 版本（AP3000M 双频 `HE40/HE160`，H5000M 双频 `EHT40/EHT160`）。
- `README.md`：默认参数表按 WiFi6 / WiFi7 分列「无线（AX / BE + 频宽）」默认值。

## [2026-10-02] 修复 Release 发布偶发失败：上传断连导致「编译成功但发布标红」假失败

### 背景

`H5000M 定时编译（MT 双配置）`（run 36946756886）编译与打包全部成功，但
「发布固件到 Release」步骤报 `##[error]other side closed`，整体结论为 failure。
排查后确认产物实际完整：同批次 AP3000M job 稍后把同一文件成功追加到同一个
Release（`MT5700M-26.10.02`），固件并未丢失，只是该 job 被标红。

### 根因

发布步骤使用 `softprops/action-gh-release@v3`。该 action 并发上传多个文件时，
GitHub uploads 服务端偶发直接关闭连接（`other side closed`），单个文件断连即
导致整个步骤失败，属于已知偶发网络问题。

### 修复

- `.github/workflows/WRT-CORE.yml`「发布固件到 Release」改用原生 `gh release` CLI：
  - `gh release view` 检测 Tag 已存在则复用并追加产物（多 job 同组同日共享
    Release 的幂等语义不变），否则 `gh release create` 新建；
  - 产物改为**单文件串行上传**（`gh release upload --clobber`），失败自动重试
    最多 5 次、间隔 5s，杜绝单文件断连拖垮整个步骤；
  - 上传完成后 `gh release edit` 覆盖 body（以最后完成机型为准），与旧 action
    行为保持一致。

## [2026-10-01] 修复 Config/Defaults.txt 无线默认配置未区分 WiFi6 / WiFi7

### 背景

`Config/Defaults.txt` 是全系固件「后台地址 / 后台密码 / 主机名 / Wi-Fi 及频宽国家码」
等默认配置的唯一来源。此前无线部分只有一套 `WIFI_*` 默认值，未区分设备 WiFi 世代：
AP3000M 为 WiFi6（802.11ax，MT7981B），H5000M 为 WiFi7（802.11be），两者虽同为双频
设备（5G 频段上限均为 160MHz），但世代能力不同，默认配置应分开管理，便于按世代
调整加密 / 频宽等策略。

### 根因

`Config/Defaults.txt` 无线节为全局单组变量（`WIFI_SSID` / `WIFI_PASSWORD` /
`WIFI_ENCRYPTION` / `WIFI_COUNTRY` / `WIFI_2G_WIDTH` / `WIFI_5G_WIDTH`），
`Scripts/Settings.sh` 直接 source 后统一写入固件，无法按机型世代差异化。

另发现 `Scripts/Settings.sh` 的 mac80211.uc 分支中，加密方式与国家码的 sed 替换模式
（`encryption = 'none'` / `country = '00'` / `} else {`）与上游 owrt 分支
`package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc` 实际内容
（`encryption='${defaults?...}'` / `country='${country || 'CN'}'`）不匹配，
导致 `WIFI_ENCRYPTION` / `WIFI_COUNTRY` 实际从未写入固件（恒为上游默认 psk2+ccmp / CN）。

### 修复

- `Config/Defaults.txt`：无线部分拆分为两节——
  - WiFi6 默认（无后缀，AP3000M 等 802.11ax）：5G `160MHz`；
  - WiFi7 默认（`_WIFI7` 后缀，H5000M 等 802.11be）：5G 同为 `160MHz`
    （320MHz 仅限 6GHz 频段，H5000M 为 2.4G/5G 双频设备不启用）；
  - 加密默认统一为 `psk-mixed`（mixed WPA/WPA2 PSK (CCMP)）。
- `Scripts/Settings.sh`：在 source 配置后、`WRT_*` 赋值前，按设备世代选择默认值
  （`WRT_DEVICE=H5000M` → WiFi7 组，其余 → WiFi6 组），优先级保持
  `WRT_*` 环境变量 > 世代默认值 > 内置兜底；htmode 前缀同步按世代生成
  （WiFi6 5G → HE，WiFi7 → EHT）。
- 顺带修正 mac80211.uc 分支的加密 / 国家码替换模式，使其与上游实际内容匹配，
  `WIFI_ENCRYPTION` / `WIFI_COUNTRY` 从「不生效」恢复为「可经配置文件覆盖」。
- `README.md`：默认参数表按 WiFi6 / WiFi7 分列频宽默认值。

## [2026-10-01] 修复 taygedo 编译失败：Release 版本漂移导致预编译资产 404

### 背景

上一节修复「包未选中」后重新触发编译（run 36814142790，04:57 执行），固件编译仍失败，
日志核心报错：

```
curl: (22) The requested URL returned error: 404
make[3]: *** [Makefile:150: .../build_dir/target-aarch64_cortex-a53_musl/
  luci-app-taygedo-0.5.1/.prepared_...] Error 22
make[2]: *** [package/Makefile:255: package/luci-app-taygedo/compile] Error 1
make: *** [/mnt/build_wrt/include/toplevel.mk:268: world] Error 2
```

### 根因

上游 `LianXia233/taygedo-CI` 的 `openwrt/luci-app-taygedo/Makefile` 把 `PKG_VERSION`
bump 到 `0.5.1`，但 `.github/workflows/build.yml` 实际只把预编译资产发布到 **v0.5.0**
（实测：`/releases/latest` 重定向到 `v0.5.0`，且仅 v0.5.0 含 `taygedo-rs-aarch64/
x86_64-unknown-linux-musl.tar.gz`；`v0.5.1/...` 资产 404）。H5000M 为 aarch64，于是
`Build/Prepare` 里 `curl -fsSL --retry 3` 下载 `v0.5.1/taygedo-rs-aarch64-unknown-
linux-musl.tar.gz` 时 404 → curl 退出码 22 → 包编译失败并最终中断 `world`。

这是典型的「代码版本领先于实际 Release」时间窗，且失败点发生在深层编译期、报错晦涩。

### 修复

在 `Scripts/Packages-NetMonitor.sh` 的 taygedo Makefile 自检之后新增「Release 版本对齐」
块，把「深层编译期 404」提前成「取包期显式定位到可用版本」：

- 解析 Makefile 的 `TAYGEDO_REPO` 与 `PKG_VERSION`，用 HEAD 探测
  `releases/download/v<PKG_VERSION>/taygedo-rs-aarch64-unknown-linux-musl.tar.gz`：
  - 可达：保持不动，继续；
  - 不可达：沿 `/releases/latest` 的 302 重定向解析最新 tag，校验其 aarch64 资产可达后
    就地改写 Makefile 的 `PKG_VERSION`，并输出可见日志；若最新版与声明一致仍不可达、
    或无法解析 latest tag，则显式 `::error::` 退出而非静默失败。
- 该自检只动 `PKG_VERSION` 一行，不影响上一节已校验的架构映射 / curl 下载 / chmod 编译逻辑。

### 验证

- `bash -n Scripts/Packages-NetMonitor.sh` 通过。
- 实测 `v0.5.0` aarch64 资产可达、`v0.5.1` 不可达，`/releases/latest` 重定向到 `v0.5.0`。
- 端到端隔离测试：构造声明 `PKG_VERSION:=0.5.1` 的坏 Makefile，跑对齐块，成功改写为
  `PKG_VERSION:=0.5.0`（与实测可用版本一致）。

## [2026-10-01] 加固 taygedo 上游 Makefile 自检：捕获解析期 $(error) 导致的「包未选中」

### 背景

自用配置（H5000M-WIFI-YES-NETMONITOR）编译失败，`make defconfig` 后校验步骤报：

```
.config 未选中 luci-app-taygedo：包是否在 make defconfig 之前就位？
```

`make defconfig` 本身成功（`configuration written to .config`），日志中的
`tmp/.config-package.in:error: recursive dependency detected! (PACKAGE_mihomo-alpha
/ PACKAGE_mihomo-meta)` 只是已存在的 Kconfig 告警，并非根因——其它机型配置同样
触发该告警却能正常编译。

### 根因

上游 `LianXia233/taygedo-CI@main` 在 commit 7c4bf7e（2026-10-01 03:22:41 推送）
之前的 Makefile 里，架构分支写成了解析期 `else $(error ...)`。而 OpenWrt 在
`make defconfig` 生成 `tmp/.config-package.in` 的元数据扫描阶段会 include 该
Makefile，此刻 `$(ARCH)` 尚未解析出来（为空）→ 触发解析期 make 语法错误 →
`luci-app-taygedo` 被 packageinfo 扫描丢弃 → `CONFIG_PACKAGE_luci-app-taygedo`
变成未知符号并被 defconfig 清除 → `.config` 里根本不出现本包，表现为「未选中」。

本次失败的 run（36808807422，03:11:53 执行）晚于本地调试但早于上游修复推送，因此
clone 到的是仍含解析期 `$(error)` 的旧版；上游 7c4bf7e 已将 fail-fast 移到
`Build/Prepare` 构建期、解析期只做正向架构映射，故当前重新拉取即可选中。

### 修复

- `Scripts/Packages-NetMonitor.sh` 的 taygedo Makefile 自检新增第 4 项检查：
  若存在「行首（去空白后）第一个非空白字符不是 `#`」的解析期 `$(error)` 分支即报错
  终止。用该写法排除注释里的 `$(error)` 字样后精准命中代码分支，避免上游一旦回归
  （重新出现解析期 `$(error)`）时被「未选中」告警误导排查方向。
- 自检通过提示同步补充「解析期无 $(error)」说明。

### 验证

- `bash -n Scripts/Packages-NetMonitor.sh` 通过。
- 正向：对当前已修复的上游 `/tmp/tg2/openwrt/luci-app-taygedo/Makefile` 运行新正则，
  无匹配（正确放行）。
- 反向：对构造的旧版坏 Makefile（含 `else $(error unsupported)`）运行新正则，命中
  `$(error`（正确拦截）。

## [2026-09-30] 修复 Packages.sh 在 set -u 下因 $4 未绑定导致的「导入自定义插件」编译失败

### 背景

2026-10-01 定时编译（X86 / H5000M / AP3000M / FM350 / NetWiz HT 全矩阵）在流水线的
「导入自定义插件」步骤全部失败，日志报错：

```
Scripts/Packages.sh: line 15: $4: unbound variable
```

`UPDATE_PACKAGE()` 开头的 `set -euo pipefail` 严格模式下，第 4 个位置参数 `$4` 被
裸引用而未设默认值。而大量调用只传前 3 个参数（包名 / 项目地址 / 分支），例如
`UPDATE_PACKAGE "argon" "sbwml/luci-theme-argon" "openwrt-25.12"`，脚本第一个无第 4
参数的调用即触发 `$4: unbound variable` 并整体终止，后续全部步骤被 skipped。

### 修复

- `Scripts/Packages.sh`：`local PKG_SPECIAL=$4` → `local PKG_SPECIAL=${4:-}`，
  与相邻的 `${5:-}`（第 5 参数）保持一致的默认值保护。`$4`（pkg/name/all 折叠方式）
  与第 5 参数一样本就可选，缺省时为空字符串，落到函数内 `[[ "$PKG_SPECIAL" == ... ]]`
  分支时不匹配即跳过，行为不变。

### 验证

- `bash -n Scripts/Packages.sh` 通过
- 本地用 `set -euo pipefail` 脚本模拟「无第 4 参数」调用，不再报 unbound，正常输出
- 已确认 `$2` / `$3`（PKG_REPO / PKG_BRANCH）为全部调用必传参数，无需改动；唯独
  可选的 `$4` 缺失保护

## [2026-09-30] 局域网 / 无线默认配置收敛为显式配置文件 Config/Defaults.txt

### 背景

后台地址、后台密码、主机名、Wi-Fi（SSID / 密码 / 加密方式 / 国家码 / 频宽）
等默认值此前分散硬编码在 7 个调用方工作流的 `WRT_SSID` / `WRT_WORD` /
`WRT_IP` / `WRT_NAME` / `WRT_PW` 输入与 `Scripts/Settings.sh` 中（加密方式
`psk-mixed`、国家码 `CN`、2.4G `40MHz`、5G `160MHz` 直接写死），改一处需同步
多处，容易遗漏。

### 修复

- 新增显式配置文件 `Config/Defaults.txt`：作为局域网 / 无线默认配置的唯一来源，
  含 `LAN_IP=192.168.10.1`、`LAN_PASSWORD=无`（首次开机无密码）、`HOST_NAME=OWRT`、
  `WIFI_SSID=OWRT`、`WIFI_PASSWORD=12345678`、`WIFI_ENCRYPTION=psk-mixed`（WPA 混合）、
  `WIFI_COUNTRY=CN`、`WIFI_2G_WIDTH=40`、`WIFI_5G_WIDTH=160`。
- `Scripts/Settings.sh`：
  - 脚本开头加载 `Config/Defaults.txt`，按「环境变量（CI 输入）> 配置文件 > 内置兜底」
    解析 `WRT_IP` / `WRT_PW` / `WRT_NAME` / `WRT_SSID` / `WRT_WORD` / `WRT_THEME`；
  - 无线加密方式 / 国家码 / 2.4G·5G 频宽由硬编码改为读取配置变量（`.sh` 分支用
    数值映射为 `HT40` / `VHT160`，`.uc` 分支直接用数值）；
  - 解析后的最终值回写 `GITHUB_ENV`，确保 Release 说明展示实际生效值。
- `.github/workflows/WRT-CORE.yml`：`WRT_NAME` / `WRT_SSID` / `WRT_WORD` /
  `WRT_IP` / `WRT_PW` 由 `required: true` 改为可选（`default: ""`），留空即取
  配置文件默认；`WRT_THEME` 保持必传。
- 7 个调用方工作流（`WRT-BUILD` / `H5000M-MT-AUTO` / `AP3000M-MT-AUTO` /
  `X86-MT-AUTO` / `FM350-AUTO` / `NetWiz-AUTO` / `H5000M-NETMONITOR-AUTO`）
  删除重复的 5 个局域网 / 无线传参，仅保留 `WRT_THEME`。
- `README.md` 固件默认参数表补充「后台密码 无」行与来源说明。

### 验证

- `bash -n Scripts/Settings.sh` 通过；8 个工作流 YAML 解析通过
- 配置解析逻辑实测：无环境变量时取配置文件值；传入 `WRT_*` 时优先环境变量；
  配置文件缺失时回落内置兜底
- 行尾 LF（新增 `Config/Defaults.txt` 及全部改动文件）

## [2026-09-30] 详细检查修复：EEPROM 空分区判定/末字节溢位、工具链缓存失效、脚本严格模式与引号安全

### 背景

对全仓库做一轮详细检查，发现四处问题，其中两处为会实际触发、影响产物的缺陷：

1. **EEPROM 空分区判定恒为「已填充」**（`AP3000M-EEPROM/99-ap3000m-eeprom`）：
   `hexdump -v -e '/1 "%02x"'` 不带分隔符时把所有字节拼成一个连续字符串，
   `for byte_hex in $FACTORY_ZERO` 只会迭代一次，判据 `[ "$byte_hex" != "00" ]`
   对整串 4096×2 个字符恒为真 → `FACTORY_ALLZERO=0` → 空分区被误判为已初始化，
   **EEPROM 永远不会被写入校准参数与 MAC**。
2. **MAC a2 末字节溢位**（同文件）：`MAC_B6=ff` 时 `+1` 得 0x100，`printf %02x`
   输出 3 位 `"100"`，`\x100` 被解析为 `\x10` + 字面 `"0"`，写出错误的字节。
3. **工具链缓存每次构建前被清空**（`.github/workflows/WRT-CORE.yml`）：
   「生成配置并执行 defconfig」执行 `make defconfig && make clean`，而 OpenWrt
   `_clean` 规则为 `rm -rf $(BUILD_DIR) $(STAGING_DIR) $(BIN_DIR)`——`STAGING_DIR`
   是整个 `staging_dir/`，包含刚恢复并 touch 过时间戳的 `host*` / `tool*`。
   恢复→删除→重新编译→再保存，工具链缓存形同虚设，每次构建都从零编译工具链；
   同一原因下「修正缓存时间戳」写入的 `tmp/.build` 标记也被随 `$(TMP_DIR)` 删掉。
4. **脚本缺少严格模式与引号/空结果防护**（`Scripts/Packages.sh`、`Scripts/Settings.sh`）：
   clone 失败只打日志不终止（缺的包被 defconfig 悄悄丢弃，产物「全绿却缺包」）；
   `Settings.sh` 用 `sed ... $(find ...)`，find 无结果时 sed 缺文件参数退化为读
   stdin，含空格路径还会被拆词。

### 修复

- `AP3000M-EEPROM/99-ap3000m-eeprom`：
  - hexdump 格式改为 `'/1 "%02x "'`（字节间带空格），`for` 循环逐字节判断，
    空分区能正确触发写入；
  - MAC a2 末字节 `(0x$MAC_B6 + 1) & 0xff`，0xFF+1 按 256 回绕为 0x00，
    恒输出 2 位十六进制；
  - 补模板文件缺失 guard：`$TEMPLATE` 不存在时置 done 标记并退出，避免
    写出只含 MAC、缺校准参数的残缺 EEPROM。
- `.github/workflows/WRT-CORE.yml`：
  - `make defconfig && make clean` 拆分为 `make defconfig` + 定向清理
    `rm -rf ./build_dir ./bin`，保留 `staging_dir`（工具链 + 已 touch 的时间戳），
    缓存命中时跳过工具链重建；
  - 同步更新缓存步骤注释，说明 `_clean` 会整删 `STAGING_DIR` 的前因后果。
- `Scripts/Packages.sh`：新增 `set -euo pipefail`（clone/下载失败即终止，杜绝
  静默缺包）；第 5 个位置参数 `$5` → `${5:-}`（set -u 下 4 参调用不再报
  unbound）；sing-box `PKG_VERSION` 提取管道补 `|| true`（grep 无匹配时不再被
  errexit 中断，落入既有白名单兜底）；末尾 `GITHUB_WORKSPACE` 判空。
- `Scripts/Settings.sh`：四处 `sed ... $(find ...)` 改为
  `find ... -print0 | xargs -0 -r sed -i ...`（空结果不执行、路径不拆词）；
  `$WIFI_SH` / `$WIFI_UC` / `$CFG_FILE` / `cat $GITHUB_WORKSPACE/...` 全部加引号。

### 验证

- 三个脚本 `bash -n` 语法检查通过（下方确认），行尾 LF
- `dash`/`bash` 算术 `$((0x0a + 1))`、`$((0xff + 1)) & 0xff` 用例核对通过
- EEPROM 全零判定逻辑用手工构造的 hexdump 输出演练，空串/全 00/含非 00 三类输入
  判定结果正确
- 工具链缓存链路复核：恢复（host*/tool*）→ touch 时间戳 → 定向清理
  （build_dir/bin）→ 编译 → 保存，不再出现恢复后被整删的路径

## [2026-09-30] taygedo 上游 v0.5.1 原生修复，移除自用配置的 Makefile 补丁

### 背景

`luci-app-taygedo` 上游 v0.5.1 的 `Makefile` 已原生包含此前由本仓库在
`Scripts/Packages-NetMonitor.sh` 中通过 sed 追加的三处修复
（`CONFIG_ARCH`→`$(ARCH)`、`download.pl`→`curl`、`Build/Compile` 的
`$(TARGET_STRIP)`→`chmod 755`）。继续打补丁已无意义且存在双写风险
（补丁表达式与上游新写法失配时会静默产出未经修复的包）。

### 变更

- `Scripts/Packages-NetMonitor.sh`：删除对克隆下来的 taygedo `Makefile`
  的三处 sed 补丁，改为**上游自检**——`CONFIG_ARCH` / `download.pl` /
  `$(TARGET_STRIP)` 任一旧写法重新出现（上游回归）时输出 `::error::` 并
  终止，避免静默产出坏包；补丁配套的防踩坑 warning 复核随之移除（被自检覆盖）。
- 注释同步：`CONFIG_ARCH=aarch64` → `ARCH=aarch64`，上游版本引用 v0.5.0 → v0.5.1。

### 验证

- `Scripts/Packages-NetMonitor.sh` 语法检查通过（`bash -n`），行尾 LF
- 上游 taygedo-CI v0.5.1 的 Makefile 三处修复已推送（b0dbdd0），grep 复核
  活动代码已无 `CONFIG_ARCH` / `download.pl` / `TARGET_STRIP`

## [2026-09-30] 修复 H5000M 自用配置编译失败（Run 36667204571）+ AP3000M 全变体 EEPROM 注入

### 根因

本次两条问题同批处理：

1. **H5000M 自用（NETMONITOR）配置编译失败**（Run 36667204571，失败步骤「编译固件」）。`luci-app-taygedo` 上游 v0.5.0 的 Makefile `Build/Compile` 为 `$(TARGET_STRIP) $(PKG_BUILD_DIR)/taygedo-rs`：当 `TARGET_STRIP` 在该包上下文展开为空时，make 把整条 recipe 退化成「直接执行该二进制」。而该二进制是 **aarch64** 的 prebuilt musl 产物，编译 step 跑在 **x86_64 runner** 上 → `Exec format error` / `taygedo-rs: cannot execute binary file` / `make: Error 126`。此前已修复的两处问题（`CONFIG_ARCH`→`$(ARCH)`、`download.pl`→`curl`）解决的是下载/取错架构，这一处是编译期执行目标架构二进制。
2. **AP3000M 变体漏注 EEPROM**：`Scripts/Handles.sh` 的 EEPROM 注入门禁为 `[ "$WRT_CONFIG" = "AP3000M" ]`，只匹配基础配置，`AP3000M-FM350`、`AP3000M-NETWIZ-*` 等实体配置不会触发注入，机身 Wi-Fi 校准参数缺失。

### 修复

- `Scripts/Packages-NetMonitor.sh`：对克隆下来的 taygedo `Makefile` 追加第三处 sed 补丁，把 `Build/Compile` 从 `$(TARGET_STRIP) $(PKG_BUILD_DIR)/taygedo-rs` 改为 `chmod 755 $(PKG_BUILD_DIR)/taygedo-rs`——编译期只做文件操作、绝不把目标架构二进制当宿主命令执行（与 `WRT-CORE.yml` 中 AP3000M 的 `AIRPI_PREBUILT` 分支一致）。二进制已 stripped，去掉裁剪无体积/正确性损失；`Package/install` 仍以 `$(INSTALL_BIN)` 正常安装到 `/usr/bin`。补丁仍只作用于克隆的包，不触碰上游仓库，仅对自用配置生效。并新增 Build/Compile 复核 guard：若补丁后仍出现以 `$(PKG_BUILD_DIR)/taygedo-rs` 开头的 recipe 行，`::warning::` 立即告警，避免该 Exec format 错误反复横跳。
- `Scripts/Handles.sh`：EEPROM 注入门禁由 `if [ "$WRT_CONFIG" = "AP3000M" ]` 改为 `case` 分支匹配 `AP3000M` 及 `AP3000M-*` 全部变体，保证任意 AP3000M 实体机身（基础 / FM350 / NETWIZ 家族）都注入 `mt7981_eeprom_mt7976_dbdc.bin` 模板与 `99-ap3000m-eeprom` uci-defaults 脚本。

### 验证

- 两条脚本 `bash -n` 语法检查通过，行尾 LF（Shell 一律 LF，避免 BusyBox ash / procd 启动失败）
- Run 36667204571 失败步骤确认为「编译固件」，与 taygedo `Exec format error` 一致
- `AP3000M-EEPROM` 注入在基础 `AP3000M` 构建中已验证成功（此前 Run 36648721637 打印 `AP3000M EEPROM fix injected!`）

## [2026-09-29] 修复 H5000M 自用配置编译失败（Run 36648721608）

### 根因

`luci-app-taygedo`（塔吉多自动签到）编译失败，`make` 报 `package/luci-app-taygedo failed to build`、`Error 255`。上层包 Makefile 有两处 bug：

1. **架构判断用错变量**：用 `ifeq ($(CONFIG_ARCH),...)` 判断，但 OpenWrt 包上下文里该变量未定义（为空）→ 所有 ifeq 分支落空 → 落到 `else` 默认下载 **x86_64-unknown-linux-musl** 二进制；而目标固件是 **aarch64**（`build_dir/target-aarch64_cortex-a53_musl/...`）。即便下载成功，产物装进 aarch64 目标也无法运行。
2. **下载调用参数错误**：`Build/Prepare` 里 `$(SCRIPT_DIR)/download.pl` 只传了 2 个位置参数（`<文件> <URL>`），而 `download.pl` 签名是 `<dir> <filename> <hash> <url>...` → 缺参直接打印 `Syntax: download.pl <target dir> ...` 并以 255 退出。

### 修复

在 `Scripts/Packages-NetMonitor.sh` 克隆 taygedo 包后，对 `Makefile` 就地打补丁（不触碰上游仓库，仅对自用配置生效）：

- `CONFIG_ARCH` → `$(ARCH)`（OpenWrt 标准架构变量，aarch64 / x86_64）
- `download.pl`（参数签名错误）→ `curl -fsSL --retry 3 -o` 直接下载同一 GitHub Release 资产

并加入防踩坑复核：若补丁后仍残留 `CONFIG_ARCH` 字样（上游写法已变更），输出 `::warning::` 提醒人工跟进；若 Makefile 缺失则 `::error::` 终止。

### 验证

- 沙箱内实测返回的补丁 diff：5 处 `ifeq` 判构全部改为 `$(ARCH)`，下载行正确替换为 curl 版本
- `Scripts/Packages-NetMonitor.sh` 语法检查通过（`bash -n`），行尾 LF
- 该补丁仅影响 H5000M 自用（NETMONITOR）配置，现有机型构建路径不受影响

## [2026-09-29] README.md 优化：新增「变体总览」章节、精简工程细节、美化排版

### 需求

优化并精简 README.md，**详细说明每种变体的区别**，同时保证文档美观可读。

### 变更

- **新增「📦 变体总览」核心章节**：分组对照表（母配置 / FM350 变体 / NetWiz 家族 / 自用）逐行说明每种变体的核心插件、MT 模式与适用场景；另附「插件 × 变体对照矩阵」表，用 `✅` / `🟡` / `—` 一眼看出各插件在哪种变体中存在
- **精简工程细节**：删除 FM350 / NetWiz / NETMONITOR 三个冗长 NOTE 块（吸收进变体总览）、NetWiz CRLF 处理说明、源码拉取 TIP、文件名 TIP 长解释等维护者笔记；EEPROM 校准与 MT 驱动冲突防护压缩为要点式提示块
- **美化排版**：头部署区精简、表格统一对齐、功能章节卡片式分组、引用块（IMPORTANT / WARNING / NOTE / TIP）按语义区分使用
- 全文档 295 行 → 233 行，内容准确性不变（机型 / 插件 / 归组 / 命名均与工作流实现一致）
- `CHANGELOG.md`：本条
- 工作流与配置：**未改动**

## [2026-09-29] Releases 组织优化：移除纯 NetWiz 配置、NetWiz 家族统一归组、固件文件名简化

### 需求

按「产品/配置本身」而非「已安装插件」严格分类 Releases：NetWiz 是独立产品分类，NetWiz-FM350 / NetWiz-MT5700 / NetWiz-MT5700M 全部归属 NetWiz（绝不进入 FM350 / MT5700 / MT5700M 分类）；一份固件只属于一个 Release 分类；**删除纯 NetWiz 配置**（无插件），仅保留带插件的 NetWiz 组合变体；BIN 固件文件名统一为 `<设备>-<产品/方案>-<固件类型>.bin`，去掉冗余的源码 / 分支 / 时间戳。

### 设计要点

1. **纯 NetWiz 移除**：删除 `Config/H5000M-WIFI-YES-NETWIZ.txt` / `Config/AP3000M-NETWIZ.txt` / `Config/X86-NETWIZ.txt` 三份纯 NetWiz 配置，同步移除 `NetWiz-AUTO.yml` 矩阵与 `WRT-BUILD.yml` 下拉中的对应项。NetWiz 家族精简为 3 种组合 × 3 机型 = 9 份配置。
2. **NetWiz 统一归组**：`WRT_VARIANT` 一律传 `NetWiz` → Release Tag 统一为 `NetWiz-<YY.MM.DD>`，全部组合变体汇聚同一 Release，不再拆出 `NetWiz-MT5700` / `NetWiz-MT5700M` / `NetWiz-FM350` 独立 Tag（避免一份固件落入多个分类）。组合差异保留在固件文件名后缀（`WRT-CORE.yml` 按配置名推导 `WRT_FLAVOR`）。
3. **文件名简化**：`WRT-CORE.yml` 重命名逻辑由镜像原名重写为 `<设备>-<产品/方案>-<固件类型>.<扩展名>`：设备段（`H5000M` / `AP3000M` / `X86`）消歧同 Release 多机型，产品/方案段（`NetWiz-MT5700` / `MT5700` / `MT5700M` / `FM350` / `自用` / 空）按产品身份推导，固件类型段（`sysupgrade` / `factory` / `initramfs` / `recovery` / `efi` / `combined` / `rootfs` / `kernel`）保留刷机判断所需信息。配置文件导出同步去掉源码 / 分支 / 秒级时间戳（`Config-<配置名>-<MT模式>.txt`）。
4. **自用 / MT 独立性保持**：NETMONITOR（自用）与普通 MT5700 / MT5700M / FM350 / BASE 分类不受影响，私有自用配置依旧独立归组，不进入公开 MT5700。

### 变更

- 删除 `Config/H5000M-WIFI-YES-NETWIZ.txt` / `Config/AP3000M-NETWIZ.txt` / `Config/X86-NETWIZ.txt`（纯 NetWiz，无插件）
- `.github/workflows/NetWiz-AUTO.yml`：矩阵移除 3 个纯 NetWiz job；`WRT_VARIANT: NetWiz` 统一归组
- `.github/workflows/WRT-BUILD.yml`：下拉移除 3 个纯 NetWiz 项（19 → 16 项）；`WRT_VARIANT` 推导改为 NETWIZ → 统一 `NetWiz`
- `.github/workflows/WRT-CORE.yml`：新增 `WRT_DEVICE` / `WRT_FLAVOR` 推导；固件重命名改为 `<设备>-<产品/方案>-<固件类型>.<扩展名>`；Release body 组别速查与文件名解读更新
- `README.md`：机型表 / NetWiz 说明 / 工作流矩阵 / 手动指引 / 归组表 / 文件名规范 / 项目结构同步更新
- `CHANGELOG.md`：本条
- 母配置、FM350 变体、MT5700 / MT5700M 配置、`Packages.sh` / `ApplyMTMode.sh` / `VerifyMTMode.sh` / `Auto-Clean.yml`：**均未改动**

## [2026-09-29] 新增 H5000M 自用配置：NetMonitor 网络监控 + Taygedo 签到（基于 MT5700 方案）

### 需求

单独新增一份 H5000M 配置，在现有 **MT5700 方案**的基础上加入两个 LianXia233 插件：
- `luci-app-netmonitor`（[LianXia233/luci-app-netmonitor](https://github.com/LianXia233/luci-app-netmonitor)，网络延迟 / 连通性实时监控）
- `luci-app-taygedo`（[LianXia233/taygedo-CI](https://github.com/LianXia233/taygedo-CI)，塔吉多 / 幻塔 / 异环每日自动签到）

该配置标明为【个人自用】：仅服务作者自有的 H5000M 设备，产物在 Releases 中**单独归组「自用」**（Tag 形如 `自用-<YY.MM.DD>`、固件名后缀 `-自用`），不进入 MT5700 / MT5700M / FM350 / NetWiz / BASE 等其他任何分类。

### 设计要点

1. **MT 层仍走独立配置层**：配置文件不内嵌任何 MT 包，由定时工作流固定传 `MT_MODE=MT5700` —— `ApplyMTMode.sh` 叠加 `Config/MT5700.txt` 并做互斥保护、`VerifyMTMode.sh` 校验互斥，完整复用既有机制（与 NetWiz-MT5700 组合变体同源）。
2. **自用归组隔离**：`WRT_VARIANT=自用` → Release Tag `自用-<YY.MM.DD>`、固件名后缀 `-自用`。`Auto-Clean` 的归组键解析为通用逻辑（剥日期段取组名），「自用」组自动按最新一个保留，**无需改动 Auto-Clean.yml**。
3. **手动错配防护**：手动构建选 `H5000M-WIFI-YES-NETMONITOR` 但 MT Mode 非 MT5700 时，新增校验步骤立即拦截（`grep .config` 断言 `luci-app-mt5700=y`），避免产出缺少 MT5700 模组功能的名不副实固件。
4. **两个包的就位方式不同**（均独立成脚本，不动全机型共用的 `Packages.sh`）：
   - `luci-app-netmonitor`：仓库根即包（`Makefile` / `htdocs/` / `po/` / `root/` 平铺），直接 clone 到 `package/luci-app-netmonitor`；其 Makefile **刻意不设 PKG_NAME**（包名由 luci.mk 按目录名推导，CI 环境不得导出同名环境变量），走 `feeds/luci/luci.mk` 编译框架（必须晚于 feeds update、早于 make defconfig）；
   - `luci-app-taygedo`：`taygedo-CI` 是 monorepo（根目录为 Rust 工程），包本体在 `openwrt/luci-app-taygedo/` 一级子目录，需整体搬移到 `package/`；走标准 `package.mk`，`Build/Prepare` 从 GitHub Release `v0.5.0` 下载预编译 musl 二进制（H5000M 为 aarch64 → `taygedo-rs-aarch64-unknown-linux-musl.tar.gz`，资产已实测确认存在），不经 OpenWrt `rust/host` 源码构建，编译耗时可控。
5. **CRLF 防御**：两仓库 `.gitattributes` 均强制 LF，取包脚本仍做幂等归一化 + 逐文件复核（模式同 `Packages-NetWiz.sh`），防 runner 环境漂移导致 BusyBox ash / procd 启动失败。
6. **依赖显式选中**：netmonitor 的 `LUCI_DEPENDS`（`luci-mod-status` + `ucode-mod-fs` / `-uci` / `-ubus` / `-uloop`）与 taygedo 的 `+ca-bundle` 全部在配置里显式 `=y`（做法与 NetWiz 配置一致），避免依赖链变动时静默缺包。

### 变更

- 新增 `Config/H5000M-WIFI-YES-NETMONITOR.txt`（H5000M 板级 + netmonitor 段 + taygedo 段，MT 层留空由 `MT_MODE` 驱动）
- 新增 `Scripts/Packages-NetMonitor.sh`（拉取两个自用插件，含 monorepo 布局断言 / CRLF 归一化 / 可执行位补齐）
- 新增 `.github/workflows/H5000M-NETMONITOR-AUTO.yml`（定时随 Auto-Clean 触发，矩阵固定 `MT_MODE=MT5700`、`WRT_VARIANT=自用`）
- `.github/workflows/WRT-CORE.yml`：新增 NETMONITOR 条件取包 / 校验步骤（含 MT5700 一致性断言）；Release body 组别速查表补「自用」行
- `.github/workflows/WRT-BUILD.yml`：下拉 18 → 19 项；`WRT_VARIANT` 推导新增 NETMONITOR → 自用（置于优先级最高处）
- `README.md`：机型表 / 自用配置说明 / 工作流矩阵 / 手动指引 / 归组表 / 项目结构
- `CHANGELOG.md`：本条
- 既有母配置、MT5700 / MT5700M / FM350 / NetWiz 配置、`Packages.sh` / `ApplyMTMode.sh` / `VerifyMTMode.sh` / `Auto-Clean.yml`：**均未改动**

## [2026-09-29] luci-app-h5000m-netmode 打包失败：五个定时工作流 17 个 job 全灭

### 修复

- **`luci-app-h5000m-netmode` 打包失败导致全机型全矩阵构建中断**（`43307fb`）：今日（09-29 00:51）五个定时工作流（`H5000M-MT-AUTO` / `AP3000M-MT-AUTO` / `X86-MT-AUTO` / `FM350-AUTO` / `NetWiz-AUTO`）共 **17 个 job 全部失败**，且不受 `MT_MODE`（空 / MT5700 / MT5700M）影响，x86_64 与 aarch64_cortex-a53 两个架构同样中招。报错高度一致：`make[2]: *** [package/Makefile:255: package/luci-app-h5000m-netmode/compile] Error 1`、`make[3]: *** [feeds/luci/luci.mk:408: .../luci-app-h5000m-netmode-1.8.5-r7.apk] Error 2`、`Process completed with exit code 2`。与 MT 模组方案互斥、EEPROM 注入、内核与工具链均无关，根因在插件仓库：`luci-app-h5000m-netmode` 后端重写为 Rust crate 后保留 `src/`（Rust 源码）且**没有 `src/Makefile`**，而 `feeds/luci/luci.mk` 两个分支判定条件不一致——`Build/Compile` 依据 `$(wildcard ${CURDIR}/src/Makefile)`（要求有 Makefile），`Package/.../install` 依据 `$(wildcard ${CURDIR}/src)`（只要目录存在）。于是 Compile 被跳过、`ipkg-install` 目录永不生成，install 阶段却仍执行 `Build/Install/Default`，对顶层没有 Makefile 的构建目录执行 `make ... install`，报 `*** No rule to make target 'install'.  Stop.` 并以 exit code 2 退出（本地复现一致），进而层层上抛至 `toplevel.mk:268` 中断整个 `world` 编译。`src/` 由插件 `c68ac211`（2026-09-28）引入，9-27 那批定时构建尚且全绿，9-29 是首个带 `src/` 的构建。已在 `Scripts/Packages.sh` 克隆该插件后新增 `FIX_H5000M_NETMODE_SRC` 删除 `src/`：`Packages-FM350.sh` 与 `Packages-NetWiz.sh` 未单独引用该插件，同走 `Packages.sh`，故一处修复覆盖全部变体。真正被打进包的是 `root/`（预编译 ELF 本就在 `root/usr/sbin/` 下）、`htdocs/` 与 `po/`，产物不受影响；且 buildroot 内没有 Rust 工具链，不走 `SETUP_RUST` 路线、直接删源最省时也最稳。

### 变更文件

- `Scripts/Packages.sh` — 新增 `FIX_H5000M_NETMODE_SRC`（克隆 `luci-app-h5000m-netmode` 后移除无 Makefile 的 `src/` 目录）
- 上游根治：插件仓库 `LianXia233/luci-app-h5000m-netmode` 已补 `src/Makefile`（`94eb1a5`），空 `compile` / `clean` + `install` 拷贝已发布 ELF，两处修复互不冲突，下游 workaround 可保留或移除

### 运维记录

- 04:08 那批基于旧 commit `3cf62f94`、注定失败的 5 个运行已主动取消，并基于 `43307fb` 重新触发，避免空耗约 1.5 小时与 Actions 并发额度。

## [2026-09-26] NetWiz 家族扩展组合变体：× MT5700 / MT5700M / FM350 各自单独配置

### 背景

NetWiz 变体此前为独立组合（纯 NetWiz，无 MT、无 FM350）。需求变更：NetWiz
需要能与其他模组方案组合，且每种组合单独一份配置文件 —— 新增 9 份配置
（3 机型 × MT5700 / MT5700M / FM350 三种组合），NetWiz 家族扩至
4 种组合 × 3 机型 = 12 份配置。

### 设计要点

1. **MT 组合必须由 MT_MODE 驱动，不能内嵌进配置文件**（本次最关键判断）：
   - `ApplyMTMode.sh` 在空模式时会显式禁用全部 MT 包（`write_disable`
     覆盖一切此前写入的 MT 行）；
   - `Packages.sh` 的 `FOLD_MT5700M`（MT5700M 的 Rust 后端折叠）由
     `case "$MT_MODE" in MT5700M)` 驱动，MT_MODE 为空时 luci-app-mt5700m
     根本不会被克隆与折叠；
   - 因此 `*-NETWIZ-MT5700.txt` / `*-NETWIZ-MT5700M.txt` 的正文与
     `*-NETWIZ.txt` 逐行一致（仅头部注释不同），MT 层由定时矩阵绑定的
     `MT_MODE` 叠加 —— 完整复用 ApplyMTMode 互斥保护与 VerifyMTMode 校验。
2. **手动错配防护**：手动构建选了 `*-NETWIZ-MT5700` 却把 MT Mode 留空时，
   ApplyMTMode 空模式会禁用 MT 包 → 「校验 luci-app-netwiz 已选中」步骤
   新增组合一致性断言（按配置名后缀检查对应 MT 主包是否选中），立即拦截。
3. **FM350 组合零额外机制**：WRT-CORE 的导入/校验步骤按 `contains` 子串
   命中，`*-NETWIZ-FM350` 同时命中 NETWIZ 与 FM350 两分支（netwiz 与
   fm350 源码都就位、Rust target 都准备、两个校验都执行）。
4. **产物归组独立**：`WRT_VARIANT` 推导由 `endsWith` 升级为 contains 嵌套
   三元链 —— `NetWiz` / `NetWiz-MT5700` / `NetWiz-MT5700M` / `NetWiz-FM350`
   各自成组（Tag `<组名>-<YY.MM.DD>`，Auto-Clean 归组键解析经推演全部
   正确），产物文件名后缀 `-NetWiz-MT5700` 等。
5. **成本提示**：NetWiz-AUTO 定时矩阵 3 → 12 个 job（每天全量约 21 个
   编译任务）；如需控制用量可注释矩阵中的组合项。

### 变更

- 新增 9 份配置：`Config/{H5000M-WIFI-YES,AP3000M,X86}-NETWIZ-{MT5700,MT5700M,FM350}.txt`
  （MT 组合正文与 `*-NETWIZ.txt` 逐行一致，头部注释说明 MT_MODE 绑定关系；
  FM350 组合为 NETWIZ 正文 + FM350 追加段；全部 LF，板级一致性已断言）
- `.github/workflows/NetWiz-AUTO.yml`：矩阵 3 → 12 项（新增 MT 字段驱动
  MT_MODE），`WRT_VARIANT` 改为按 CONFIG 推导
- `.github/workflows/WRT-BUILD.yml`：下拉 9 → 18 项；`WRT_VARIANT` 推导
  contains 化；MT Mode 说明更新
- `.github/workflows/WRT-CORE.yml`：NetWiz 校验步骤新增组合一致性断言；
  Release body 组别速查表补 `NetWiz-MT5700` / `NetWiz-MT5700M` / `NetWiz-FM350` 行
- `README.md`：机型表、NetWiz 说明、手动指引、归组表、项目结构
- `CHANGELOG.md`：本条
- 既有母配置、FM350 变体、纯 NetWiz 配置、Packages.sh / Handles.sh /
  ApplyMTMode.sh / VerifyMTMode.sh：**均未改动**

## [2026-09-26] 优化 Release 简介排版：结构化 Markdown + 插件清单折叠列表

### 问题

归组后 Release body 存在三处可读性缺陷：

1. 插件列表（`WRT_LIST`）是空格分隔的一整行长串，几十个包挤在一行无法阅读；
2. 多机型产物追加进同一 Release 时，`action-gh-release` 会用后完成 job 的
   body 覆盖既有说明，而旧文案未标注这一点，读者会误把单一机型数据当全组值；
3. 缺少结构：组别含义、文件名如何对应机型、默认参数混排在一起。

### 变更

- `.github/workflows/WRT-CORE.yml`：
  - 「整理并打包固件」新增 `WRT_LIST_MD` 生成：把空格分隔的插件清单转为
    Markdown 无序列表（经 `$GITHUB_ENV` 官方 heredoc 语法写入多行值）；
  - 「发布固件到 Release」body 重写为结构化 Markdown：
    - 顶部归组提示（组名加粗）
    - 组别速查表（MT5700 / MT5700M / FM350 / NetWiz / BASE 各自适用场景）
    - 文件名解读（含「设备 profile 段即目标机型」的指引）
    - 默认出厂参数表（后台地址 / 密码 / Wi-Fi）
    - 本批构建信息（显式标注「为最后完成机型的数据，仅作参考」）
    - 插件清单折叠块（`<details>` + `WRT_LIST_MD`）
- `CHANGELOG.md`：本条

## [2026-09-26] Releases 按变体归组：同组多机型产物汇聚同一 Release

### 背景

此前每个配置组合（配置名 × MT 模式 × 源码 × 分支）各生成一个独立 Release
（Tag 含秒级时间戳），Releases 页面按「机型 × 模式」碎片化展开，找固件困难。
改为按变体归类：`MT5700` 放一起、`MT5700M` 放一起、`FM350` 放一起，
`NetWiz` 独立一组（不与 MT 模式交叉）。

### 设计要点

1. **Tag 改为分组式**：`<组名>-<YY.MM.DD>`（天级精度）。组名在
   `WRT-CORE.yml`「初始化构建变量」时推导：`WRT_VARIANT`（FM350 / NetWiz）
   优先，其次 `MT_MODE`（MT5700 / MT5700M），兜底 `BASE`（无变体且未选
   MT 模式的手动构建）。
2. **跨 workflow 共享 Tag 的依据**：三个机型的定时 job 由同一次 Auto-Clean
   触发、同一天内执行，天级时间戳必然一致，因此无需在 workflow 层传递
   统一日期 —— `H5000M-MT-AUTO` / `AP3000M-MT-AUTO` / `X86-MT-AUTO` 各自
   独立计算的 `MT5700-<日期>` Tag 天然相同。`action-gh-release` 对已存在
   的 Tag 会把产物追加进既有 Release，同组三机型即汇聚一页。
3. **固件文件名保持秒级时间戳**：同组内不同批次的构建（如当天手动重跑）
   文件名可区分；同名资产由 action-gh-release 覆盖。
4. **Auto-Clean 双格式兼容**：`keep_latest_per_device` 的归组键解析依次
   尝试旧格式 `<配置>-<MT模式>-<源码>-<分支>-<YY.MM.DD>-<HH.MM.SS>`
   （drop=2，按机型保留）与新格式 `<组名>-<YY.MM.DD>`（drop=0，按变体
   保留），历史 Release 不被误删；非流水线 Tag 退化为整条作键（只多保留）。
5. **五个定时工作流与手动入口零改动**：归组完全由 WRT-CORE 内部从既有
   `WRT_VARIANT` / `MT_MODE` 入参推导，`FM350-AUTO` / `NetWiz-AUTO` /
   三个 MT-AUTO / `WRT-BUILD` 均不需要感知。

### 变更

- `.github/workflows/WRT-CORE.yml`：
  - 「初始化构建变量」新增 `WRT_TAG_GROUP`（归组名）与 `WRT_RELEASE_TAG`
    （`<组名>-<YY.MM.DD>`，TZ=UTC-8）
  - 「发布固件到 Release」的 `tag_name` 改用 `WRT_RELEASE_TAG`，body 增加
    归组说明与文件名格式说明
- `.github/workflows/Auto-Clean.yml`：`keep_latest_per_device` 归组键解析
  兼容新旧两种 Tag 格式
- `README.md`：「产物命名与 Release 规范」章节重写（归组表、机制说明、
  兼容性说明）
- `CHANGELOG.md`：本条

## [2026-09-25] 新增 NetWiz 变体：三机型各一份独立配置 + 统一编译入口

### 背景

网络配置向导 `luci-app-netwiz`（上游 `huchd0/luci-app-netwiz`）需要编入固件。
现有机型配置（`H5000M-WIFI-YES` / `AP3000M` / `X86`）与既有 FM350 变体均
不做任何改动，改为各新增一份 NetWiz 变体配置。

### 设计要点

1. **只新增、不改现有配置**：三份 `<机型>-NETWIZ.txt` 的板级部分与母配置逐行
   一致，仅在末尾追加 `luci-app-netwiz` 及其依赖（`luci-base` / `rpcd` /
   `iwinfo` / `rpcd-mod-iwinfo` / `luci-compat` / `ppp-mod-pppoe` / `jsonfilter`）。
   母配置与 FM350 变体零改动，三条构建路径互不干扰。
2. **配置名必须保留机型前缀**：`WRT-CORE.yml` 中 AP3000M 的 EEPROM 注入与
   AirPi Rust 后端预编译两步靠 `contains(env.WRT_CONFIG, 'AP3000M')` 命中，
   改名会让它们静默失配（factory 分区为空 → mt76 起不来 → Wi-Fi 瘫痪）。
3. **产物区分靠三层标识**，互不覆盖：
   - 固件文件名末尾追加 `-NetWiz`（`WRT_VARIANT` 入参，既有机制直接复用）；
   - Release Tag 含配置名（`AP3000M-NETWIZ-...`），与母配置 / FM350 天然不同；
   - 配置导出名 `Config-<配置名>-<MT>-...txt` 同样含配置名。
   经推演核验：9 个配置组合（3 机型 × 3 变体）的 Tag / 配置导出名 / Auto-Clean
   归组键均为 9/9 唯一，变体产物不会被 `keep_latest_per_device` 误删。
4. **上游仓库是 monorepo 形态**：仓库根目录放 `install.sh` / `probe.py` /
   `worker.js` 等开发辅助文件，包本体在根下的 `luci-app-netwiz/` 一级子目录。
   OpenWrt 只认 `package/<包名>/Makefile`，故取包脚本先 clone 到临时目录
   `.netwiz-upstream`，再把子目录整体搬到 `package/luci-app-netwiz/`。
5. **上游文件全是 CRLF，必须归一化**（本次排查中最关键的非显然问题）：
   上游提交的 20 个文件（`Makefile`、全部 init.d 服务、rpcd 插件、hotplug
   守卫、`menu.d`/`acl.d` JSON、`.po` 翻译）均为 CRLF。三种具体后果：
   - `Makefile`：`include $(TOPDIR)/feeds/luci/luci.mk` 的行尾 `\r` 被并入
     文件名，make 报 `luci.mk\r: No such file or directory`，包直接编不过；
   - `init.d` shebang 变成 `#!/bin/sh /etc/rc.common\r`，procd 经 rc.common
     派发时解释器路径被污染，服务起不来；
   - `menu.d` / `acl.d` JSON 中的 `\r` 是字符串外非法空白，LuCI 解析失败，
     表现为「包装上了但界面里找不到入口」。
   `WRT-CORE.yml` 既有的「脚本格式规整（CRLF → LF）」步骤**管不到**这里：
   它只覆盖 OpenWrt 源码树顶层三级的 `txt/sh`，且执行时机早于取包步骤，
   顺序上已错过。因此归一化在取包脚本内部就地完成并逐文件复核。
6. **走 LuCI feed 编译框架**：与 `luci-app-fm350` 只用 `rules.mk` / `package.mk`
   不同，本包 `include $(TOPDIR)/feeds/luci/luci.mk`，因此必须晚于
   `feeds update -a`、早于 `make defconfig` 就位。步骤位置已按此固定，
   并增加 `feeds/luci/luci.mk` 可用性预检，避免在编译中期才报难懂的 make 错误。
7. **翻译包必须一起选中**：`po/zh_Hans` + `po/zh_Hant` 会被 `luci.mk` 拆成
   `luci-i18n-netwiz-zh-cn` / `luci-i18n-netwiz-zh-tw` 独立包，主包默认只带
   英文。未选中翻译包时界面回退英文，但编译照样全绿 —— 属「能用但不对」的
   静默缺陷，故在校验步骤中一并断言。
8. **`LUCI_PKGARCH:=all`**：纯脚本架构，生成的 ipk/apk 与 CPU 架构无关，
   三机型共用同一份包定义，变体配置之间无需架构差异处理。

### 变更

- 新增 `Config/H5000M-WIFI-YES-NETWIZ.txt` / `Config/AP3000M-NETWIZ.txt` / `Config/X86-NETWIZ.txt`
- 新增 `Scripts/Packages-NetWiz.sh`（NetWiz 变体专用源码拉取：monorepo 子目录
  搬移 + CRLF→LF 归一化 + 逐文件复核 + Makefile 断言 + luci.mk 引用断言 + 可执行位补齐）
- 新增 `.github/workflows/NetWiz-AUTO.yml`（一份 workflow 覆盖三机型；矩阵用
  `include` 逐项绑定各自源码上游，H5000M / AP3000M 取 `owrt`，X86 取 `master`；
  `MT_MODE` 固定留空，`WRT_VARIANT` 传 `NetWiz`）
- `.github/workflows/WRT-CORE.yml`：新增带 `contains(env.WRT_CONFIG, 'NETWIZ')`
  条件的「导入 luci-app-netwiz」（含 luci.mk 预检）与「校验 luci-app-netwiz 已选中」
  （含中文语言包断言）两个步骤；`WRT_VARIANT` 入参机制为既有实现，未改动
- `.github/workflows/WRT-BUILD.yml`：Target Device 下拉新增三个 NetWiz 配置项
  （并按母配置 / FM350 / NetWiz 分组注释）；`WRT_VARIANT` 推导由单一 `endsWith`
  扩展为嵌套三元链，同时识别 `NETWIZ` → `NetWiz` 与 `FM350` → `FM350`
- `Scripts/Packages.sh`、`Scripts/Handles.sh`、`Scripts/ApplyMTMode.sh`、
  `Scripts/VerifyMTMode.sh`、`.github/workflows/Auto-Clean.yml`：**均未改动**
  （Auto-Clean 的 Tag 归组逻辑经推演对新变体天然兼容，无需调整）
- `README.md`：机型表新增三行、功能小节 5（NetWiz）、CRLF 处理说明、
  工作流矩阵、手动指引、产物命名（含大小写差异说明）、项目结构、鸣谢
- `CHANGELOG.md`：本条

## [2026-09-25] 修复定时构建失败：sing-box 过时补丁导致编译中断

### 背景

2026-09-24 北京时间 23:47 触发的四个定时构建（X86 / H5000M / AP3000M / FM350 变体）
同时 `failure`，首个失败步骤均为「编译固件」。日志根因为：

```
Applying .../package/packages/sing-box/patches/100-fix-dns-tcp-close.patch using plaintext:
Patch failed!  Please fix .../sing-box/patches/100-fix-dns-tcp-close.patch!
make[3]: *** [Makefile:182: .../.prepared_...] Error 1
ERROR: package/packages/sing-box failed to build (build variant: full).
```

该补丁是 VIKINGYFY/packages 中针对旧版 sing-box 的反向移植（引入上游从未合入的
`HandleStreamDNSConnection`）。feed 把 sing-box 升到 `1.15.0_alpha8` 后，补丁上下文
已与上游源码（仍是 `HandleStreamDNSRequest`）不匹配，OpenWrt 在 `Build/Prepare` 阶段
应用补丁失败、整个固件编译中断。上游 immortalwrt/packages 的 sing-box 根本不携带该补丁
也能正常构建，故判定为可安全移除的过时补丁。

### 变更

- `Scripts/Packages.sh`：在克隆 viking feed 之后新增 `FIX_SINGBOX_STALE_PATCH`，
  仅当 `100-fix-dns-tcp-close.patch` 内容含旧版标记 `HandleStreamDNSConnection` 时
  移除它；若 VIKINGYFY 后续刷新该补丁为新版，规则因标记不匹配自动跳过，不误删。
- viking feed 中仅 sing-box 含 `patches/` 目录，移除后四机型构建阻塞点解除。
- 取舍说明：移除后 sing-box 回退到上游默认 DNS 处理逻辑（与 immortalwrt/packages 一致）；
  若该 DNS TCP 关闭修复仍被需要，应向上游 VIKINGYFY/packages 提交适配新源码的补丁，
  而非在 CI 侧长期打补丁。

## [2026-09-23] 新增 FM350 变体：三机型各一份独立配置 + 统一编译入口

### 背景

Fibocom FM350-GL 模组需要 `luci-app-fm350`（LuCI 界面 + Rust 后端 `fm350d`）。
现有机型配置（`H5000M-WIFI-YES` / `AP3000M` / `X86`）不做任何改动，改为各新增
一份 FM350 变体配置。

### 设计要点

1. **只新增、不改现有配置**：三份 `<机型>-FM350.txt` 的板级部分与母配置逐行
   一致，仅在末尾追加 `luci-app-fm350` 及其依赖（`luci-base` / `rpcd` /
   `rpcd-mod-ucode` / `kmod-usb-net-rndis` / `kmod-usb-serial-option`）。
   母配置零改动，两条构建路径互不干扰。
2. **配置名必须保留机型前缀**：`WRT-CORE.yml` 中 AP3000M 的 EEPROM 注入与
   AirPi Rust 后端预编译两步靠 `contains(env.WRT_CONFIG, 'AP3000M')` 命中。
   若按「就叫 FM350」命名，这两步会被静默跳过 —— AP3000M 的 factory 分区
   出厂为空，不注入 EEPROM 则 mt76 起不来、Wi-Fi 彻底瘫痪。
3. **产物文件名追加 `-FM350`**：固件名由镜像原名拼出，**不含机型配置名**，
   普通版与 FM350 版的文件名会完全一致，下载到本地无法区分。因此在
   `WRT-CORE.yml` 增加可选入参 `WRT_VARIANT`（默认空），仅 FM350 变体传入
   `FM350` 并追加到文件名末尾；现有三机型不传该参数，产物名逐字节不变。
4. **不污染通用 Feed 入口**：`luci-app-fm350` 的拉取独立为
   `Scripts/Packages-FM350.sh`，由带 `contains(env.WRT_CONFIG, 'FM350')`
   条件的步骤调用，`Scripts/Packages.sh` 一行未改。
5. **Rust 构建不触发 `rust/host`**：`fm350d` 由包内 Makefile 直接调 cargo
   交叉编译为 musl 静态二进制，只需 runner 侧存在对应 target 的标准库，
   不会像 `rust/host` 源码构建那样耗 1.5~3 小时并顶到 345 分钟超时。
6. **依赖逐项显式写出**：`luci-app-fm350` 的 Makefile 只用
   `rules.mk` / `package.mk`，不使用 `feeds/luci/luci.mk`；菜单走
   `/usr/share/luci/menu.d/*.json` 注册，无 Lua 控制器与 `.ut` 模板；
   文案为中文硬编码，不存在 `luci-i18n-fm350-zh-cn` 包。

### 变更

- 新增 `Config/H5000M-WIFI-YES-FM350.txt` / `Config/AP3000M-FM350.txt` / `Config/X86-FM350.txt`
- 新增 `Scripts/Packages-FM350.sh`（FM350 变体专用源码拉取，幂等 + CRLF 断言）
- 新增 `.github/workflows/FM350-AUTO.yml`（一份 workflow 覆盖三机型；矩阵用
  `include` 逐项绑定各自源码上游，H5000M / AP3000M 取 `owrt`，X86 取 `master`）
- `.github/workflows/WRT-CORE.yml`：新增可选入参 `WRT_VARIANT` 与产物文件名后缀；
  新增带条件的 `Custom Packages (FM350)` 步骤（拉包 + 按 `WRT_TARGET` 选 Rust target）
- `.github/workflows/WRT-BUILD.yml`：Target Device 下拉新增三个 FM350 配置项
- `README.md`：机型表、功能小节 4、工作流矩阵、手动指引、产物命名、项目结构、鸣谢
- `CHANGELOG.md`：本条

## [2026-09-20] 修复 MT5700M 变体全灭：QModem 侧 QMI 驱动改为显式选中

### 问题

2026-09-20 定时构建中，H5000M / AP3000M / X86 三个机型的 **MT5700M** 变体全部在
`Verify MT Mode` 阶段中止（H5000M run 35474153836、AP3000M run 35474153897、
X86 run 35474153834），MT5700 变体不受影响：

```
[未选中] kmod-qmi_wwan_f
[未选中] kmod-qmi_wwan_q
::error::MT_MODE=MT5700M 要求必须选中 kmod-qmi_wwan_f，但最终 .config 中未选中
::error::MT_MODE=MT5700M 要求必须选中 kmod-qmi_wwan_q，但最终 .config 中未选中
```

上一次成功构建（run 35454224762，2026-09-19T16:12Z）到本次失败之间，本仓库只改过
`README.md`，因此不是本地配置漂移，而是**上游漂移**：FUjr/QModem 在 2026-09-19
调整了 luci 打包（c49654e / 5213e28）。

### 根因

`kmod-qmi_wwan_f` / `kmod-qmi_wwan_q` 由 QModem 的 `driver/` 目录提供，但上游把它们
挂在 `application/qmodem/Makefile` 的**条件依赖**上：

```
+PACKAGE_qmodem_INCLUDE_vendor-qmi-wwan:kmod-qmi_wwan_q \
+PACKAGE_qmodem_INCLUDE_vendor-qmi-wwan:kmod-qmi_wwan_f \
```

即只有 `qmodem` 主包被选中、且其 `Package/qmodem/config` 里的 choice 取到
`vendor-qmi-wwan` 时才会被拉入。而本仓库里没有任何包选中 `qmodem`：
`luci-app-mt5700m` 的 `LUCI_DEPENDS` 只有 `luci-base` / `ubus-at-daemon` / `sms-tool_q`，
`GENERAL.txt` 又显式关掉了 `luci-app-qmodem` / `luci-app-qmodem-next`。此前能编过，
是因为上游存在把 `qmodem` 顺带拉进来的隐式路径；上游 09-19 的打包调整切断了它。

`VerifyMTMode.sh` 的拦截行为是正确的：若不拦截，MT5700M 固件会缺 `qmi_wwan_f.ko` /
`qmi_wwan_q.ko`（模组驱动），属于脏固件。

### 变更

- `Config/MT5700M.txt`：新增 QModem 侧 `kmod-qmi_wwan_f` / `kmod-qmi_wwan_q` 的显式 `=y`，
  并写明成因、以及「为什么不改成选中 qmodem 主包」。packages 侧同名驱动的 `=n` 保留不变
- `README.md`：QMI WWAN 冲突防踩坑机制补第 3 条「驱动归属显式化」
- `CHANGELOG.md`：本条

### 影响面

- 仅 MT5700M 配置层；MT5700 与空模式不受影响（两者走 packages 侧驱动，`=n` 不生效）
- 不再依赖上游 vendor 驱动的隐式默认值：上游再调整打包也不会让 MT5700M 变体停摆

## [2026-09-18] 加固 Compile Firmware 失败注解：优先上报 apk 安装期根因

### 问题

`WRT-CORE.yml` 的失败诊断正则原先只匹配：

```
^(ERROR: |make(\[N\])?: \*\*\* ).*(failed to build|Error N|too big)
```

apk 安装期错误行（`ERROR: <pkg>-<ver>: trying to overwrite ...`、`ERROR: unable to select packages:`、`package version is invalid` 等）**不含**上述关键字，因此 `##[error]` 注解里只剩 make 级联行，真实根因不可见——X86-MT-AUTO #10/#11 即此情形。

### 变更

`Compile Firmware` 失败诊断改为**根因优先**分层提取，再以 `::error::` 写入 Annotations：

1. **apk/opkg 安装期根因**：`trying to overwrite` / `unable to select packages` / `package version is invalid` / `breaks:` / `conflicts with` / `installed .* is newer`
2. **包编译失败 / 镜像过大**（保留原关键字）
3. **make 级联**（`*** ... Error N / Stop`）
4. 以上皆无时，放宽到任意 `ERROR:` 行

层内 `sort -u` 去重，层间用 `awk '!seen[$0]++'` 保留首次出现顺序；上下文输出同步纳入 apk 关键字。用当日真实失败日志样例回放：旧正则只打出 `failed to build` + make 级联；新逻辑首行即为 `trying to overwrite` 冲突包。

### 变更文件

- `.github/workflows/WRT-CORE.yml` — Compile Firmware 失败注解分层提取
- `CHANGELOG.md` — 文档同步

## [2026-09-18] 修复 MT5700M 构建失败：QMI WWAN 驱动争抢 rootfs 同名 `.ko`

### 现象

`H5000M-MT-AUTO` / `AP3000M-MT-AUTO` / `X86-MT-AUTO` 三个工作流在同一轮（Run #10）中**全部失败**，且失败面严格限定为 `MT5700M` 变体——三个 `MT5700` 变体均编译成功。报错步骤均为第 16 步 `Compile Firmware`，其后的 `Machine Information` / `Package Firmware` / `Release Firmware` 因失败被跳过。

### 根因

`apk` 装包阶段的 rootfs 文件归属冲突。三个 Job 日志中出现完全相同的两行：

```
ERROR: kmod-usb-net-qmi-wwan-fibocom-6.18.44.1.0.5-r5: trying to overwrite
       lib/modules/6.18.44/qmi_wwan_f.ko owned by kmod-qmi_wwan_f-6.18.44.1.0-r5.
ERROR: kmod-usb-net-qmi-wwan-quectel-6.18.44.1.2.9-r3: trying to overwrite
       lib/modules/6.18.44/qmi_wwan_q.ko owned by kmod-qmi_wwan_q-6.18.44.1.5-r1.
```

汇总行为 `2 errors; 177.7 MiB in 437 packages`（H5000M 436 / X86 572）——即全部包已安装完毕，仅因 2 个文件归属冲突返回非零，向上冒泡为 `package/install` → `.package_install` → `world` 失败，整包构建中断。

冲突双方：

| 提供方 | 包（版本） | 产出模块 |
| :--- | :--- | :--- |
| packages feed（`immortalwrt/packages` 的 `kernel/fibocom-qmi-wwan`） | `kmod-usb-net-qmi-wwan-fibocom`（1.0.5） | `qmi_wwan_f.ko` |
| QModem feed（`FUjr/QModem` 的 `driver/fibocom_QMI_WWAN`） | `kmod-qmi_wwan_f`（1.0） | `qmi_wwan_f.ko` |
| packages feed（`kernel/quectel-qmi-wwan`） | `kmod-usb-net-qmi-wwan-quectel`（1.2.9） | `qmi_wwan_q.ko` |
| QModem feed（`driver/quectel_QMI_WWAN`） | `kmod-qmi_wwan_q`（1.5） | `qmi_wwan_q.ko` |

**为什么只有 `MT5700M` 失败**：QModem feed 仅在 `MT_MODE=MT5700M` 时克隆（`Scripts/Packages.sh`），而该 feed 的 `qmodem` 主包经 Kconfig 选择项 `Qualcomm QMI WWAN Driver Selection`（缺省 `Vendor QMI driver`）拉入自带的三个 vendor 驱动；packages 侧两个驱动则由 `Config/GENERAL.txt` 第 128-130 行对**全机型**显式启用。两者在 `MT5700M` 模式下必然共存，遂冲突。该问题属配置层，与机型无关，也与本日源码切换无关。

### 修复

`MT5700M` 模式由 QModem 侧驱动接管，关闭 packages 侧同名驱动：

* `Config/MT5700M.txt` — 追加 `CONFIG_PACKAGE_kmod-usb-net-qmi-wwan-fibocom=n` 与 `CONFIG_PACKAGE_kmod-usb-net-qmi-wwan-quectel=n`。
* `Scripts/ApplyMTMode.sh` — 在 `MT5700M` 分支的互斥保护中追加同两项（双保险，覆盖机型配置 / `PRIVATE.txt` / `WRT_PACKAGE` 可能引入的 `=y`）。
* `Scripts/VerifyMTMode.sh` — 新增 QMI WWAN 驱动归属校验，并修复既有缺陷（两处「反向依赖探测」只打印 `::error::` 却未置 `FAIL=1`，导致该类冲突不会真正中止编译）。

`MT5700` 与空模式不克隆 QModem feed，仍由 packages 侧驱动提供，行为不变。

### 生效依据（三项均已核对）

1. **写入时机**：`ApplyMTMode.sh` 于 `WRT-CORE` 的 `Custom Settings` 阶段、在 `Config/$WRT_CONFIG.txt` 与 `GENERAL.txt` 拼接进 `.config` **之后** 追加 `Config/MT5700M.txt`，后写覆盖先写，故 `=n` 生效。
2. **无反向依赖**：packages 侧两包仅有向下依赖（`+kmod-usb-net +kmod-usb-wdm`），无 `PROVIDES` / `CONFLICTS`；`immortalwrt/packages` 全库唯一的反向引用者是 `net/quectel-cm`，而 `quectel-cm` 已在 `Config/GENERAL.txt` 第 47 行被禁用，故 `make defconfig` 不会将其拉回。
3. **功能不丢失**：关闭 packages 侧后，同名 `qmi_wwan_f.ko` / `qmi_wwan_q.ko` 由 QModem 侧的 `kmod-qmi_wwan_f` / `kmod-qmi_wwan_q` 提供，`MT5700M` 模组驱动能力保留。

### 验证

以构造的 `.config` 在本机回放两个脚本：

* `VerifyMTMode.sh` 6 个场景全部通过——含 `MT5700M` 修复后正确配置（rc=0）、`MT5700M` 下 packages 侧被拉回（rc=1，成功拦截）、`MT5700M` 缺 QModem 侧驱动（rc=1）、`MT5700` 与空模式的 packages 侧正向校验（rc=0）。
* `ApplyMTMode.sh` 10 项断言全部通过——`MT5700M` 下两包最终生效值为 `n`、互斥项行号位于 `Config/MT5700M.txt` 内容之后、`MT5700` 与空模式不被改写。
* 两个脚本均通过 `bash -n` 语法检查。

### 附带发现（未处理）

`WRT-CORE.yml` 的 `Compile Firmware` 诊断分支仅匹配 `^(ERROR: |make(\[N\])?: \*\*\* ).*(failed to build|Error N|too big)`，而本次 apk 冲突行以 `ERROR: ` 开头但中间含 `-<版本>:`，三个 Job 的 `##[error]` 注解中**只有 make 级联行、没有冲突行**，导致真实原因未在注解中体现。此外首轮 `make -j` 失败时未输出任何安装阶段日志（`Installing` 行数为 0），真实原因仅在 `V=s` 重试段暴露。该诊断盲区建议后续单独加固。

### 变更文件

- `Config/MT5700M.txt` — 追加 packages 侧 QMI WWAN 驱动互斥项
- `Scripts/ApplyMTMode.sh` — `MT5700M` 分支追加驱动互斥兜底
- `Scripts/VerifyMTMode.sh` — 新增驱动归属校验；修复 `FAIL=1` 缺失
- `README.md`、`CHANGELOG.md` — 文档同步

## [2026-09-18] H5000M / AP3000M 源码切换至 VIKINGYFY/immortalwrt（owrt 分支）

### 变更

- `H5000M-MT-AUTO` / `AP3000M-MT-AUTO` 编译矩阵的 `SOURCE` 由 `immortalwrt/immortalwrt` 切换为 [VIKINGYFY/immortalwrt](https://github.com/VIKINGYFY/immortalwrt)，`BRANCH` 由 `master` 调整为 `owrt`。
- 分支可用性已核对：该仓库仅有 `main` / `owrt` / `test` 三个分支，**无 `master`**；`owrt` 当前指向 `4e21fd0`。
- 影响面严格限定为上述两个机型的自动编译。`X86-MT-AUTO`（`immortalwrt/immortalwrt` + `master`）、手动入口 `WRT-BUILD` 的默认值、`Config/` 与 `Scripts/` 均保持不动。

### 上游兼容性核对（实测）

- 内核：两仓库 `target/linux/mediatek/Makefile` 均为 `KERNEL_PATCHVER:=6.18`，`kernel-6.18` 均为 `6.18.44`，且 `LINUX_KERNEL_HASH-6.18.44` 完全相同。
- `mt76`：两仓库 `PKG_SOURCE_URL` 均为 `openwrt/mt76`，`PKG_SOURCE_DATE` 均为 `2026-09-01`。
- 结论：本次切换当下不引入内核或无线驱动层面的差异，`Scripts/` 中既有补丁与修复的适用性风险较低；但 `owrt` 为分支形态，后续可能独立演进，需在首次构建后复核。

### 连带修复：Auto-Clean 的机型键提取

- **问题**：`Auto-Clean` 的 `keep_latest_per_device` 模式原按 Tag 中的字面量 `-immortalwrt-` 切分以取得机型名。源码段随本次切换变为 `VIKINGYFY` 后该切分失配，`a[1]` 退化为整条 Tag，使每个 Release 都被视为独立机型——**勾选「保留每机型最新」时不会删除任何 Release**，两个机型的旧 Release 会持续堆积。
- **修复**：改为按 Tag 末尾固定的日期后缀（`YY.MM.DD-HH.MM.SS`，即 `WRT-CORE` 生成的 `WRT_DATE`）定位，再去掉末尾「源码-分支」两段，从而不再依赖源码组织名。日期段不匹配的 Tag 退化为整条作键，语义上只会多保留、不会误删。
- **验证**：以 10 条真实形态 Tag（含切换前的 `immortalwrt/master`、切换后的 `VIKINGYFY/owrt`，以及早期无 MT 段的 `H5000M-WIFI-YES-immortalwrt-master`）实测——旧逻辑保留 9 条（回归确认），新逻辑保留 7 条，每个「机型-MT模式」恰保留 1 条，且新旧源码的 Tag 能被正确归入同一机型键。

### 连带影响（命名与缓存）

- `WRT-CORE` 以 `WRT_SOURCE` 的组织名生成 `WRT_INFO`，故 Release Tag、固件文件名、导出的配置文件名与 Actions 缓存键中的源码段由 `immortalwrt` 变为 `VIKINGYFY`：
  - `H5000M-WIFI-YES-MT5700-immortalwrt-master-…` → `H5000M-WIFI-YES-MT5700-VIKINGYFY-owrt-…`
- 缓存键同时包含分支名，`owrt` 与既有 `master` 缓存不共享，**切换后首次构建为冷启动**，耗时将高于稳态。

### 文档

- `README.md`：副标题、「支持的编译配置」新增源码对照说明、鸣谢源码上游、H5000M「固件底包」条目均改为按机型分别标注源码；AP3000M 说明中「ImmortalWrt 主线 mt76 开源驱动」改为「ImmortalWrt 系 mt76 开源驱动」（该机型已不取主线）。

### 变更文件

- `.github/workflows/H5000M-MT-AUTO.yml` — `SOURCE` / `BRANCH` 矩阵
- `.github/workflows/AP3000M-MT-AUTO.yml` — `SOURCE` / `BRANCH` 矩阵
- `.github/workflows/Auto-Clean.yml` — `keep_latest` 机型键提取逻辑
- `README.md`、`CHANGELOG.md` — 文档同步

## [2026-09-15] 修复 luci-app-homeproxy 的 sing-box 版本约束导致的构建失败

### 故障现象

- 2026-09-15 定时触发的 `H5000M-MT-AUTO`、`X86-MT-AUTO`、`AP3000M-MT-AUTO` 全部失败，`Compile Firmware` 步骤终止，`make world` 整体中断。09-13 同样配置构建成功。
- 第一层错误签名（`package/install` 阶段，Error 3）：
  ```
  ERROR: unable to select packages:
    sing-box-1.15.0_alpha3-r1:
      breaks: luci-app-homeproxy-20260914-r2[sing-box>=1.15.0]
      satisfies: world[sing-box]
  ```

### 根因

1. 上游 `VIKINGYFY/packages` 的 `luci-app-homeproxy` 升级到 `20260914-r2`，新增 `LUCI_EXTRA_DEPENDS:=sing-box (>=1.15.0)`。
2. 同一 feed 的 `sing-box` 为 `1.15.0_alpha3`。apk 版本比较规则中 `_alpha3` 属 pre-release 后缀，排在「无后缀」之前，故 `1.15.0_alpha3 < 1.15.0`，依赖不可满足。
3. 上游 `SagerNet/sing-box` 当前最新稳定版是 v1.14.1，1.15.0 系列仍为 alpha（alpha.4 于 2026-09-15 发布），**不存在**可升级到的 1.15.0 正式版，因此只能调整约束而非升级 sing-box。
4. `Config/GENERAL.txt` 对全机型启用 homeproxy，故三个机型工作流同时受影响。

### 关键约束（决定修复方式）

- 首次尝试「删掉版本约束」不可行：OpenWrt 的 apk 打包器 `include/package-pack.mk` 要求 `EXTRA_DEPENDS` 每一项必须是「包名 + 空格 + 版本约束」，无约束会直接报错并终止：
  ```
  luci.mk:398: *** "Extra dependencies must have version constraints. sing-box seems to be unversioned.".  Stop.
  ```

### 修复

- `Scripts/Packages.sh` — 新增 `FIX_HOMEPROXY_SINGBOX`（模式与既有 `FIX_QMODEM_VERSION` 一致），在克隆 viking feed 之后执行：
  1. 读取同一 feed 内 `sing-box/Makefile` 的实际 `PKG_VERSION`；
  2. 仅当约束下限在 apk 语义下**高于**该实际版本时才改写 `LUCI_EXTRA_DEPENDS` 的 sing-box 版本下限（主版本段相同但 feed 为 pre-release、或 feed 主版本段更高时不动，避免收紧已满足的约束或写反语义）；
  3. 版本串做字符白名单校验（`[0-9A-Za-z._-]`），防止脏数据进入 sed 表达式；
  4. 幂等，上游发布 1.15.0 正式版或调整约束后自动跳过。

### 验证

- 用上游真实 `luci-app-homeproxy/Makefile` 与真实 `sing-box` 版本，模拟 CI 目录结构实测 6 种边界场景：需下调（改写）、约束已满足（不动）、约束等于 feed 版本（不动）、feed 为正式版（不动）、无约束（跳过）、feed 版本更高（不动）——行为均符合预期。
- `bash -n` 语法检查通过；首轮修复后重跑构建，`unable to select packages` 已消失，失败点前移至后续的 `luci.mk` 校验，据此完成第二轮修正。

### 变更文件

- `Scripts/Packages.sh` — 新增 `FIX_HOMEPROXY_SINGBOX` 修复函数并在 `UPDATE_PACKAGE "viking"` 之后调用

## [2026-09-13] 云编译双 MT 配置并行、工作流重命名与产物区分

### 变更（云编译）

- **双配置并行**：各机型 AUTO 工作流改为矩阵同时编译 `MT5700` + `MT5700M`（`fail-fast: false`），Job 名为 `机型-MT模式`。
- **工作流重命名**：
  - `H5000M-AUTO.yml` → `H5000M-MT-AUTO.yml`（name: `H5000M-MT-AUTO`）
  - `AP3000M-AUTO.yml` → `AP3000M-MT-AUTO.yml`（name: `AP3000M-MT-AUTO`）
  - `OWRT-ALL.yml` → `X86-MT-AUTO.yml`（name: `X86-MT-AUTO`）
- **产物区分（WRT-CORE）**：
  - 固件文件名嵌入 MT 模式：`…-<MT5700|MT5700M>-wifi-yes-….bin`
  - 配置导出：`Config-<机型>-<MT模式>-….txt`
  - Release Tag：`<机型>-<MT模式>-<源码>-<分支>-<日期>`
  - Release 正文增加 `MT模式` 字段

### 变更文件

- `.github/workflows/H5000M-MT-AUTO.yml` — 新增（替代 H5000M-AUTO）
- `.github/workflows/AP3000M-MT-AUTO.yml` — 新增（替代 AP3000M-AUTO）
- `.github/workflows/X86-MT-AUTO.yml` — 新增（替代 OWRT-ALL）
- `.github/workflows/H5000M-AUTO.yml` / `AP3000M-AUTO.yml` / `OWRT-ALL.yml` — 删除
- `.github/workflows/WRT-CORE.yml` — WRT_MT 标签写入产物名 / Tag / 说明

## [2026-09-13] 重构 MT5700M 配置，新增独立 MT5700 配置与 MT_MODE 互斥

### 变更（配置架构）

- **原 MT5700M 配置迁移**：`Config/GENERAL.txt` 中的 MT5700M 段（`luci-app-mt5700m` / `luci-i18n-mt5700m-zh-cn` / `ubus-at-daemon` / `sms-tool_q`）整体迁出为 `Config/MT5700M.txt`，`Packages.sh` 的 `FOLD_MT5700M` 逻辑保留并改为仅在 `MT_MODE=MT5700M` 时执行。
- **新增 `Config/MT5700.txt`**：方案 B，仅 `luci-app-mt5700` + 中文语言包，不含 `sms-tool_q` / `ubus-at-daemon` / `luci-app-mt5700m`。
- **新增 `MT_MODE` 独立配置层**（全机型复用，不绑定 H5000M）：
  - `""` / `NONE` — 不安装任何 MT 插件
  - `MT5700` — 仅 luci-app-mt5700
  - `MT5700M` — luci-app-mt5700m + sms-tool_q + ubus-at-daemon
  - 其他值在 `Packages.sh` / `ApplyMTMode.sh` / `VerifyMTMode.sh` 中 `::error::` 并终止
- **双重互斥校验**：
  - 配置生成前：`Scripts/ApplyMTMode.sh` 叠加配置层并写入对侧包 `=n`
  - 配置生成后、编译前：`Scripts/VerifyMTMode.sh` 检查最终 `.config`
- **Workflow**：`WRT-CORE.yml` 增加 `MT_MODE` 输入；`WRT-BUILD.yml` 增加模式选择；`H5000M-AUTO` / `AP3000M-AUTO` / `OWRT-ALL` 默认 `MT_MODE=MT5700M`，保持原固件内容。

### 真实冲突点（来自插件仓库实测，非猜测）

- 同路径 init 服务：`/etc/init.d/at-webserver`
- 同路径 UCI：`/etc/config/at-webserver`
- 同菜单父节点：`admin/modem`
- MT5700M 另依赖 QModem feed 的 `sms-tool_q`、`ubus-at-daemon`；MT5700 的 `LUCI_DEPENDS` 为空，单包自含 Rust 后端

### 变更文件

- `Config/MT5700M.txt` — 新增（由 GENERAL 迁出）
- `Config/MT5700.txt` — 新增
- `Config/GENERAL.txt` — 移除 MT5700M 包
- `Scripts/ApplyMTMode.sh` — 新增
- `Scripts/VerifyMTMode.sh` — 新增
- `Scripts/Packages.sh` — MT 插件克隆/折叠按 MT_MODE 条件执行；QModem feed 仅 MT5700M 需要
- `.github/workflows/WRT-CORE.yml` — 增加 MT_MODE 输入与验证步骤
- `.github/workflows/WRT-BUILD.yml` — 增加 MT_MODE 选择
- `.github/workflows/H5000M-AUTO.yml` / `AP3000M-AUTO.yml` / `OWRT-ALL.yml` — 传入 MT_MODE=MT5700M

## [2026-09-10] 修复 QModem 包版本号非法导致的构建失败（apk Error 99）

### 修复（构建）

- **问题**：今日（09-10）三连发构建（OWRT-ALL #68 / H5000M-AUTO #24 / AP3000M-AUTO #18）全部在 `Compile Firmware` 步骤失败。根因：`Scripts/Packages.sh` 克隆的 QModem feed（`FUjr/QModem`）共享 `version.mk` 声明 `QMODEM_VERSION:=3.4.0-rc.3`，OpenWrt 新版 apk 打包器不接受 `-rc.N` 版本段——版本串被拼成 `3.4.0-rc.3-r1` 后，`apk mkpkg` 报 `package version is invalid`（Error 99），`sms-tool_q` 打包失败进而终止整个固件构建。三目标共享 `Config/GENERAL.txt`（`CONFIG_PACKAGE_sms-tool_q=y`），全部命中，编译脚本首败（rc=2）自动重试后仍被同一版本号拒绝。
- **修复**：`Scripts/Packages.sh` 在克隆 QModem feed 后新增 `FIX_QMODEM_VERSION`，将 `X.Y.Z-rc.N` 改写为 apk 合法的 `X.Y.Z_rcN`（`3.4.0-rc.3` → `3.4.0_rc3`）。QModem 各包源码均内嵌 feed 仓库 `src/`，无版本化下载依赖，改写仅影响版本元数据；上游若已改为合法版本则自动跳过。

### 变更文件

- `Scripts/Packages.sh` — 新增 `FIX_QMODEM_VERSION`（克隆 QModem 后改写共享版本号）

## [2026-09-09] 修复 luci-app-mt5700m 集成：折叠 Rust 后端与 WebUI

### 修复（插件）

- **问题**：此前 `luci-app-mt5700m` 的集成存在两处错误，导致编译出的固件里 MT5700M 管理页缺少 AT 后端、无法正常使用：
  - `Scripts/Packages.sh` 把 `mt5700webui-openwrt-server/at-webserver`（Rust 源码 crate，**没有 OpenWrt Makefile**）当作独立包 `mv` 进 `package/`，并在 `Config/GENERAL.txt` 写了 `CONFIG_PACKAGE_at-webserver=y`。但 OpenWrt buildroot 不会把它识别为软件包，于是 `/usr/bin/at-webserver`（及其软链 `/usr/sbin/mt5700m-at`）与 `/www/5700` WebUI 根本不会被编进固件——管理页的 AT 终端、拨号、状态查询全部失效。
  - `Config/GENERAL.txt` 误加 `CONFIG_PACKAGE_sms-tool=y`（该包来自 packages feed，与本插件无关）；插件真正依赖的是 QModem 的 `sms-tool_q` 与 `ubus-at-daemon`。
- **修复**：复刻上游 `scripts/build-release.sh` 的「折叠」流程，在 `Scripts/Packages.sh` 新增 `FOLD_MT5700M`：
  - 把 LuCI 壳（仓库内同名子目录）提升到 `package/` 一级；
  - 按编译目标用 cargo + rust-lld（自包含 musl，无需 OpenWrt 交叉工具链）交叉编译 Rust 后端 `at-webserver`：mediatek → `aarch64-unknown-linux-musl`，x86 → `x86_64-unknown-linux-musl`；
  - 把 `www/5700` 前端、`/usr/bin/at-webserver` 二进制、`at-webserver` init.d 折叠进 LuCI 壳后一起编译。
- `Config/GENERAL.txt` 移除 `CONFIG_PACKAGE_at-webserver=y` 与 `CONFIG_PACKAGE_sms-tool=y`，保留 `luci-app-mt5700m` / `luci-i18n-mt5700m-zh-cn` / `ubus-at-daemon` / `sms-tool_q`。
- `TEST=true`（仅生成配置）时跳过 Rust 后端编译；正式编译若后端构建失败会直接报错终止，避免静默产出缺少 AT 后端的固件。

## [2026-08-31] 编译提速：缓存重构、并行重试与 Rust 预编译（PR #5）

### 优化（编译提速）

- **基线实测：上一次 `H5000M-AUTO`（Run #33341410294）总耗时 225.9 分钟，其中 `Compile Firmware` 独占 211.8 分钟，四个缓存检查步骤（`Toolchain` / `Ccache` / `Feeds` / `Download`）耗时全部为 0.0 分钟——即一次零缓存冷编译。** 这说明 08-28 / 08-29 两轮引入的缓存体系当时并未生效，本次针对其失效原因逐项修整。
- **① 停止每周定时清空缓存（本次最大收益项）**：`Cache-Clean.yml` 原 `schedule: 0 20 * * 0` 每周一 04:00（CST）执行 `gh cache delete --all`，之后第一次构建必然全量重编。证据：当时仓库 8 条缓存全部创建于 08-31（即清理动作之后），而 211.8 分钟的那次构建正好在清理之后启动。现改为**仅保留 `workflow_dispatch` 手动触发**——GitHub 会按 LRU 自动回收超配额缓存，定时全量清空只会人为制造每周一次的冷启动。
- **② 工具链与 ccache 合并为一份缓存，并加 `save-always: true`**：原 4 个缓存步骤均无 `save-always`，编译失败 / 超时 / 被取消时 post 保存会被整段跳过，陷入「超时 → 无缓存 → 再超时」死循环（08-29 有两次 `WRT-BUILD` 失败、一次 345 分钟被取消）。工具链（含最耗时的 host tools）在头 1~2 小时就已编好，现在即使后续失败也会保存，下次可直接续用。
- **③ 缓存键由 `WRT_CONFIG` 改为 `WRT_TARGET`，path 收窄为 `host*` / `tool*`**：
  - 键改为按目标平台共享后，`H5000M` 与 `AP3000M` 同为 `mediatek/filogic`，可共用同一份工具链，不再每天各白编一次。
  - path 由整个 `staging_dir/` 收窄为 `staging_dir/host*` + `staging_dir/tool*`（含 `.ccache`）。这是**对 08-28 改动的回退**：`make clean` 对应 Makefile 中的 `_clean: FORCE` → `rm -rf $(BUILD_DIR) $(STAGING_DIR) $(BIN_DIR) ...`，而 `rules.mk` 里 `STAGING_DIR:=$(TOPDIR)/staging_dir/$(TARGET_DIR_NAME)`，即 `staging_dir/target-*` 在缓存上传前就注定被删——打包它纯属浪费带宽，且内容随配置漂移，会污染共享给另一机型的缓存。
- **④ `dl` 缓存键去掉机型维度，按「源码 + 分支」共享**：下载的源码包与机型无关，原 key 带 `WRT_CONFIG` 导致 `H5000M` / `X86` 各存一份 2.1GB；`AP3000M` 一旦日常启用就是 3 × 2.1GB ≈ 6.3GB，叠加每机型一份工具链与 ccache 后必然突破 GitHub 约 10GB 上限，触发 LRU **连锁淘汰**——这比定时清空更隐蔽，会让所有缓存一起失效。
- **⑤ 删除 `feeds` 缓存（对 08-29 改动的回退）**：实测 `feeds update -a` 仅需约 1.0 分钟，而缓存体积 51.9MB 且 key 绑定 `WRT_HASH` 几乎必然 miss。为其付出的两次上传 / 下载开销大于收益，属净亏损，故移除。
- **⑥ 编译失败重试保持并行**：原 `make -j$(nproc) || make -j1 V=s` 一旦偶发失败就把几小时的编译从 4 线程降到 1 线程，几乎必然拖过 6 小时上限被取消。现改为重试仍用 `-j$(nproc) V=s`，输出写入 `build.log`，失败时提取首个出错包并以 `::error::` 注解上报（可经 check-runs API 直接读取，无需下载原始日志）。
- **⑦ 新增 AP3000M 的 `airpi-fanctl` Rust 预编译步骤**：`Config/AP3000M.txt` 中的 `luci-app-airpi-fancontrol` 带 `PKG_BUILD_DEPENDS:=rust/host`，OpenWrt 会从源码构建整套 rustc + cargo + LLVM，约 1.5~3 小时。现用 runner 自带的 rustup 配合已构建好的 aarch64 musl 交叉链接器直接 `cargo build`，再通过 `AIRPI_PREBUILT=1` / `AIRPI_PREBUILT_BIN` 交给包 Makefile（新增 `Scripts/inject_airpi_prebuilt.py` 负责注入）。上游 `LianXia233/luci-app-airpi3000m-fancontrol` 的 Makefile 已原生支持该分支；预编译失败会自动回退到源码构建，不影响出包。
- **⑧ 其他**：job 增加 `timeout-minutes: 345`，避免撞上平台 6 小时硬上限被强杀（强杀时 runner 直接终止，缓存 post 保存同样会被跳过）；`apt` 初始化去掉 `full-upgrade` 与 `autoremove --purge`（托管 runner 每次全量升级要数分钟，对编译零收益）；移除 runner 预置的 google-chrome apt 源（其镜像偶发哈希不一致会让 `apt update` 返回非零并中断初始化）；`make download -j$(nproc)` 仅在失败时才做串行兜底，不再每轮跑两遍全量校验；显式 `echo "CONFIG_CCACHE=y" >> .config` 并在编译步骤 export `CCACHE_DIR` / `CCACHE_MAXSIZE=5G` / `CCACHE_COMPRESS=true`（上限由 08-29 设定的 2G 放宽到 5G，在 10GB 总配额内换取更高命中率）。

### 预期效果

参照 `LianXia233/H5000M-CI-Qmodem` 在同源码（`immortalwrt master db5c5de`）、同 4 vCPU 标准 runner 下的实测：`MTK-AUTO` 99.4 / 102.0 分钟，`OWRT-ALL` 44.3 / 45.6 分钟。

- `H5000M` 稳态（缓存命中）：约 212 分钟 → **25~45 分钟**
- `AP3000M` 稳态：约 230 分钟 → **40~70 分钟**（Rust 预编译单独省 90~180 分钟）
- `X86` 稳态：约 150 分钟 → **20~35 分钟**
- 冷启动（首次 / 上游大版本）：仍是约 212 分钟，不可避免
- 每周冷启动次数：≥1 次 → **0 次**

整体降幅约 **70%~85%**。

### 注意

- **缓存键前缀变更**：`toolchain-` / `dl-` / `ccache-` 改为 `wrt-tc-` / `wrt-dl-`，旧缓存不会被复用，将由 GitHub LRU 自动回收。**合并后的第一次构建仍是冷启动**，收益自第二次起显现。
- **两个天花板**：4 vCPU 是免费标准 runner 的硬上限，`-j4` 冷编整套 ImmortalWrt 就是 2~3 小时，要再往下压只能上付费 larger runner（16 核，约降到 1/3，按分钟计费）或改用自托管；此外缓存命中依赖 `WRT_HASH` 稳定，上游频繁提交时仍会有增量重编。
- 本次仅改动工作流与脚本，不涉及 `Config/` 与固件内容，产物应保持一致。

## ## [2026-08-29] 编译提速：新增 dl / feeds 缓存并限制 ccache 体积

### 优化（编译提速）

- **WRT-CORE 新增两份缓存，补齐「下载源码」与「feeds 更新」阶段的复用（继 08-28 toolchain / ccache `restore-keys` 之后的进一步提速）**：原缓存只覆盖 `staging_dir/`（toolchain）与 `.ccache`（编译产物），而 `make download` 拉取的上游源码包、`feeds update -a` 克隆的软件源索引每轮都从零获取；在 toolchain 已可复用后，这两项成为新的主要耗时来源。
  - 新增 `Check Download Cache`：缓存 `./wrt/dl/`，key `dl-<CONFIG>-<INFO>-<HASH>`，配 `restore-keys: dl-<CONFIG>-<INFO>-` 前缀回退。上游 `WRT_HASH` 一更新精确 key 必然 miss，回退 key 命中同机型上一次的 `dl` 缓存后，`make download` 直接跳过已存在的源码包，不再重复拉取数百 MB～数 GB 的 tarball。
  - 新增 `Check Feeds Cache`：缓存 `./wrt/feeds/` 与 `./wrt/package/feeds/`，key `feeds-<CONFIG>-<INFO>-<HASH>`，同样配 `restore-keys` 回退，避免 `feeds update -a` 每轮完整克隆 / 拉取全部软件源索引。
  - 两个新缓存步骤均带 `if: env.WRT_TEST != 'true'`，与既有 toolchain / ccache 缓存逻辑一致：`TEST=true`（默认，仅生成 `.config` 校验）不受影响，只有真正出包时才读写缓存。
- **限制 ccache 体积**：顶层 `env` 新增 `CCACHE_MAXSIZE: 2G` 与 `CCACHE_COMPRESS: 'true'`。此前 ccache 无上限，缓存持续膨胀会拖慢缓存的恢复与上传；限幅并压缩后缓存更小，命中与回传更快。`Config/GENERAL.txt` 中 `CONFIG_CCACHE=y` 已启用，无需改动编译配置。
- 说明：`dl` / `feeds` 缓存首次运行仍为冷启动，需先各写入一次，自第二轮起才开始显著省时间；仓库缓存总额受 GitHub 约 10GB 上限约束，多份缓存按 LRU 自动淘汰，若出现挤占可调小 `CCACHE_MAXSIZE` 或让 `Cache-Clean.yml` 清理更激进。

## [2026-08-29] 源码切换：H5000M / AP3000M 改用 ImmortalWrt 主线
### Changed
- H5000M-AUTO / AP3000M-AUTO 工作流的 `SOURCE` 由 `VIKINGYFY/immortalwrt` 切换为 `immortalwrt/immortalwrt`，`BRANCH` 由 `owrt` 调整为 `master`；X86（OWRT-ALL）保持 `immortalwrt/immortalwrt` + `master` 不变。
- WRT-BUILD 手动编译默认源码/分支同步调整为 `immortalwrt/immortalwrt` + `master`。
- README 鸣谢保留 VIKINGYFY（OpenWRT-CI 编译框架），设备源码说明统一为 ImmortalWrt 主线。



本仓库的所有重要变更都会记录在此文件中。

## [2026-08-28]

### 优化（编译提速）

- **重构 WRT-CORE 缓存策略，消除 toolchain 全量重建（Run #33119462534 分析）**：原 `Check Caches` 的精确 key 含上游 commit（`WRT_HASH`），上游一推送精确 key 必然 miss，而 miss 时「Update Caches」还会**先删光旧缓存再重建**——失败 run 的完整时间线显示 toolchain（gcc initial+final 两轮）+ 宿主 tools 全量重建占去约 1.9 小时（21:56 → 00:11 才开始编内核），是编译耗时的最大单一来源。
  - `Check Caches` 拆为两份独立缓存并各配 `restore-keys` 前缀回退：
    - `toolchain-<CONFIG>-<INFO>-<HASH>`：整份 `staging_dir/`（原 `host*`/`tool*` 通配改为整目录，含 `staging_dir/target` 的内核头/mac80211 存根，避免遗漏）；
    - `ccache-<CONFIG>-<INFO>-<HASH>`：`wrt/.ccache`（`CONFIG_CCACHE=y` 已启用，单份持久化后对上游 mt76/mac80211 这类频繁变动的树外包命中率显著提升）。
    - 上游更新时 `restore-keys` 命中同机型最近一次缓存，OpenWrt 依据自身 stamp 只增量重编变化的组件，不再从零编译 gcc。
  - 移除「Update Caches」中按 miss 删除旧缓存的逻辑（`gh cache list/delete` 段）：restore-keys 命中的旧缓存正是本次构建的复用基础，删除它会导致下次构建退回全量重建；容量由 GitHub 10GB 上限自动按 LRU 淘汰。
  - `Download Packages` 追加 `make download -j1` 串行兜底：补齐并行下载偶发失败的源码，避免 `Compile Firmware` 中途因下载失败中断重来（该阶段重启的代价远大于多跑一次已全部命中的 download）。

## [2026-08-28]

- **永久移除 `999-mtk7987-wed-v31.patch`（Run #33119462534）**：`Compile Firmware` 阶段 `package/kernel/mt76` 编译失败，`mt7996/mmio.c:517` 与 `mt7996/mmio.c:543` 报错 `error: assignment to expression with array type`，随后 `ERROR: package/kernel/mt76 failed to build.`。
  - 根因：内核侧 `999-mtk7987-wed-v31.patch` 将 `include/linux/soc/mediatek/mtk_wed.h` 中 `wlan.wpdma_tx` 由标量 `u32` 改为数组 `u32 wpdma_tx[MTK_WED_TX_QUEUES]`、`wlan.hw_rro` 由 `bool` 改为枚举 `enum mtk_wed_hwrro_mode`，并新增 `rro_3_1_rx_ring_setup` 等接口；但上游 mt76（`2026.08.08~503c643b`）仍按旧标量 API 赋值 `wed->wlan.wpdma_tx`，且此前配套的 mt76 侧补丁（`998-mt76-wed-hwrro-enum.patch`）已因 mt76 上游更新而移除，内核补丁与 mt76 源码的 API 断裂无法在 CI 侧低风险弥合。
  - 处理：删除 `Scripts/patches/wed/999-mtk7987-wed-v31.patch` 与 `Scripts/patches/wed/` 目录；`Scripts/Handles.sh` 中彻底移除内核侧 WED 补丁注入段（`WED_PATCHES_SRC` / `WED_APPLIED` 逻辑及注释）。VIKINGYFY/immortalwrt `owrt` 分支回到上游原生 WED 代码路径，mt76 按上游默认行为编译，编译恢复。
  - 影响：H5000M（MT7987）机型的 WED 硬件加速回落到上游默认支持状态（如上游未启用则 `mtk_wed_device_attach` 不挂载、走普通收发路径，功能不受影响，仅硬件路径加速不可用）；后续如需重新启用，需基于当时的内核与 mt76 commit 同步重做内核侧与 mt76 侧两套补丁并经 `git apply --check` 双向验证。

## [2026-08-28]

### 变更

- **H5000M / AP3000M 源码切换**：`MTK-AUTO.yml` 编译矩阵的 `SOURCE` 由 `immortalwrt/immortalwrt` 切换为 [VIKINGYFY/immortalwrt](https://github.com/VIKINGYFY/immortalwrt)，`BRANCH` 由 `master` 调整为 `main`（VIKINGYFY 仓库仅有 main/owrt/test 三个分支，无 master）。仅影响 5000M 与 3000M 两个机型的自动编译；OWRT-ALL（X86）、手动编译入口 WRT-BUILD 及 Config/Scripts 均保持不变。
- 风险提示：现有 WED V3.1 补丁（`999-mtk7987-wed-v31.patch` / `998-mt76-wed-hwrro-enum.patch`，仅注入 H5000M-WIFI-YES）此前基于 immortalwrt/immortalwrt master（内核 6.18.x）验证；VIKINGYFY/immortalwrt 的内核与 mt76 版本若与其不同，首次构建可能需要重新校准补丁。
- **分支再次调整**：按最新要求，`MTK-AUTO.yml` 编译矩阵的 `BRANCH` 由 `main` 调整为 `owrt`（使用 VIKINGYFY/immortalwrt 的 owrt 分支）。其余配置不变。

### 变更（永久移除）

- **永久移除 mt76 侧 WED hw_rro 枚举补丁（Run #33100607008）**：`Compile Firmware` 阶段 `package/kernel/mt76` 编译失败，根因为 `Scripts/patches/wed/998-mt76-wed-hwrro-enum.patch` 应用失败——上游 mt76 已更新至 `2026.08.08~503c643b`，`mt7996/mmio.c` 第 488 / 518 行附近上下文与补丁基线不一致，2 个 hunk 全部 FAILED（生成 `.rej`），mt76 包构建中断（`ERROR: package/kernel/mt76 failed to build`）。
  - 处理：删除 `Scripts/patches/wed/998-mt76-wed-hwrro-enum.patch`；`Scripts/Handles.sh` 中彻底移除 mt76 侧注入逻辑（`MT76_PATCH_DIRS` 段）并同步清理相关注释，保留内核侧 `999-mtk7987-wed-v31.patch` 注入不变。
  - 影响：H5000M（MT7987）机型不再注入 mt76 侧 hwrro 枚举映射修正，WED 维持上游默认行为；不影响编译。该补丁已确认不再需要，永久移除、不再恢复。

### 变更

- **MTK-AUTO 重命名为 H5000M-AUTO**：`.github/workflows/MTK-AUTO.yml` 更名为 `H5000M-AUTO.yml`，工作流 `name` 同步改为 `H5000M-AUTO`（原 MTK-AUTO 仅编译 H5000M-WIFI-YES，为与机型命名保持一致而重命名）。同步更新：`WRT-CORE.yml` / `AP3000M-AUTO.yml` 顶部注释、`README.md` 工作流表格与项目结构（补充 AP3000M-AUTO 条目）。编译矩阵、触发方式与参数均不变。
- **拆分 AP3000M 与 H5000M 自动编译**：`MTK-AUTO.yml` 编译矩阵由 `[H5000M-WIFI-YES, AP3000M]` 收敛为仅 `[H5000M-WIFI-YES]`；新增独立工作流 `AP3000M-AUTO.yml`（同样监听 `Auto-Clean` 完成后触发 + 支持手动 `workflow_dispatch`，参数与 MTK-AUTO 保持一致），两个机型从此分开编译、互不影响，Release 与构建日志按机型独立呈现。

## [2026-08-25]

### 新增

- **TTYD Web 终端**：全机型默认集成 [ttyd](https://github.com/tsl0922/ttyd) 网页命令行终端，LuCI「系统 → TTYD 终端」页面可在浏览器直接操作设备 Shell。`Config/GENERAL.txt` 新增并默认启用 `ttyd`、`luci-app-ttyd`、`luci-i18n-ttyd-zh-cn` 三个软件包。

### 修复

- **修复 MTK-AUTO H5000M-WIFI-YES 编译失败（Run #32827814718）**：`Compile Firmware` 阶段 `mt7996/mmio.c` 编译报错 `assignment to expression with array type`（491 / 527 行），`ERROR: package/kernel/mt76 failed to build.`。
  - 根因：内核侧 `999-mtk7987-wed-v31.patch` 将 `include/linux/soc/mediatek/mtk_wed.h` 中 `wlan.wpdma_tx` 由标量改为数组 `u32 wpdma_tx[MTK_WED_TX_QUEUES]`、`wlan.hw_rro` 由 `bool` 改为枚举 `enum mtk_wed_hwrro_mode`，但 mt76 侧补丁未同步适配 `mt7996/mmio.c` 中两处按标量赋值的语句（对照联发科官方 `mtk-openwrt-feeds` 的 `0049-mtk-mt76-mt7990-add-mt7987-wed-hw-path-support.patch` 确认了正确写法）。
  - 修复：重写 `Scripts/patches/wed/998-mt76-wed-hwrro-enum.patch`——`wpdma_tx` 两处赋值改为 `wpdma_tx[0]`（hif2 分支与主分支），主分支补齐 V3.1 所需的 `wpdma_tx[1]`（`MT_TXQ_RING_BASE(1) + MT7996_TXQ_BAND1 * MT_RING_SIZE`），`hw_rro` 改为 `(enum mtk_wed_hwrro_mode)dev->mt76.hwrro_mode` 直接映射（mt76 与内核枚举数值一一对应）；同时预防性修正 `mt7915/mmio.c` 两处同类赋值。已基于 CI 实际使用的 mt76 commit（`5967691`）通过 `git apply --check` 验证。

## [2026-08-24]

### 新增

- **MT7987 WED V3.1 硬件路径支持（内核 6.18）**（commit `d1d718d`）：将 MT7987 WED（Wireless Ethernet Dispatch）V3.1 硬件路径支持补丁移植到 6.18 内核 API 并注入 CI 构建流程，解决 MT7987 平台因设备树（DTS）缺少 `wo-ccif` 节点导致内核报 `failed to attach wed device`、无线硬件加速不可用的问题。
  - `999-mtk7987-wed-v31.patch`：内核侧补丁（6329 行），将 WED V3.1 硬件路径支持适配至 6.18 内核 API。
  - `998-mt76-wed-hwrro-enum.patch`：mt76 驱动侧 `WED_HWRRO` 枚举修正，与内核补丁配套。
  - `Scripts/Handles.sh`：新增注入段，将上述补丁在构建时自动拷入对应源码目录并应用。

### 修复

- **修复 MTK-AUTO 编译失败（Run #32730137693）**：首次推送的 `999-mtk7987-wed-v31.patch` 基于无提交记录的本地基线生成，被 git 当作 **new-file 格式**（整个文件为新增行），而 OpenWrt 构建时目标文件已存在，导致补丁应用全部 hunk 失败，`Compile Firmware` 阶段中断。
  - 根因：补丁基线（`wed618` 临时目录）从未建立 git 基线提交，`git diff` 输出为全新增文件；且 Windows 侧 CRLF 污染曾使 diff 整文件漂移。
  - 修复（commit `313909a` 后追加提交）：重新以 **6.18.44 官方内核源文件 + immortalwrt patches-6.18（940/942/943/944）** 建立真实基线（`wedreal`），基于该基线重新生成补丁（1825 行，778 增 / 259 删，与原厂补丁规模一致），在本地 `git apply --check` 验证通过；同时修正 `998-mt76-wed-hwrro-enum.patch` 的 hunk 行数错误并对照 CI 实际使用的 mt76 commit（`5967691`）验证可应用。补丁统一为 LF、标准 `diff --git` 格式。

- **修复 MTK-AUTO 编译失败（Run #32737139044）：** 修复提交 `9069348` 后 `999-mtk7987-wed-v31.patch` 在 `Compile Firmware` 阶段 `mtk_wed.c` 编译失败，报错 `struct <anonymous> has no member named 'wed_rev_id'` 及 `MTK_WED_REV_ID_MAJOR/MINOR undeclared`。
  - 根因：移植 6.18 的补丁只合并了联发科 `999-wed-10-add-mt7987-hwpath-support.patch` 的核心逻辑，但漏掉同系列 `999-wed-08-extended-wed-debugfs.patch` 中配套的定义：`struct mtk_wed_soc_data` regmap 缺 `u32 wed_rev_id;` 成员、`mtk_wed_regs.h` 缺 `MTK_WED_REV_ID_MAJOR (GENMASK(31,28))` / `MTK_WED_REV_ID_MINOR (GENMASK(27,16))` 宏。
  - 修复：在 6.18.44 基线（wedreal）上补齐上述定义，并为 mt7622/mt7986/mt7988 的 `soc_data.regmap` 补上 `.wed_rev_id` 初始化（与联发科 6.12 一致：0 / 0x4 / 0x4）；重新生成补丁（1855 行，784 增 / 259 删），本地 `git apply --check` 验证通过。

- **WED 补丁仅对 H5000M 机型注入（commit `f2096b6`）**：此前 `Scripts/Handles.sh` 的 WED 注入段对所有目标机型无条件注入 `999-mtk7987-wed-v31.patch` 与 `998-mt76-wed-hwrro-enum.patch`，导致其他机型编译失败：X86 目标（AP3000M）的 mt76 应用 `998-mt76-wed-hwrro-enum.patch` 时 hunk 不匹配报错，MTK-AUTO 的 AP3000M（MT7981）机型也因 SoC/WiFi 芯片不同而不适用该补丁。
  - 修复：在 `Scripts/Handles.sh` 的 WED 注入段增加 `WRT_CONFIG` 判断，仅当配置为 `H5000M-WIFI-YES`（MT7987）时注入上述两个补丁，其余机型（AP3000M / X86 等）完全跳过，不影响构建。

## [2026-08-18]

### 修复

- **修复 OWRT-ALL / X86 编译失败（Run #32071207860）**：`Compile Firmware` 阶段报错 `bash: line 1: ./hack/make.sh: No such file or directory`，`make[3]: *** [Makefile:168: .../dockerd-29.6.1/.built] Error 127`，`ERROR: package/feeds/packages/dockerd failed to build.`。
  - 根因：`Scripts/Handles.sh` 中 Python 注入 `fix-binary-daemon.sh` 调用时，替换出的行**未保留 Makefile 的 `\` 续行符**，把原本连续的 recipe 拆成两条独立 shell 命令——`cd $(PKG_BUILD_DIR); ... . fix-binary-daemon.sh ...` 在源码目录执行并成功打补丁，但 `./hack/make.sh binary` 退化为独立 recipe 行，在**包目录**（`feeds/packages/utils/dockerd`）执行，该目录下不存在 `hack/make.sh`，故报 Error 127。
  - 修复（`Scripts/Handles.sh`）：注入行改为 `cd $(PKG_BUILD_DIR) && . "$(CURDIR)/fix-binary-daemon.sh" "$(PKG_BUILD_DIR)" && \` 以 `&& \` 续行符结尾，确保 `cd`、补丁脚本、`./hack/make.sh binary` 在同一条 make recipe（同一 shell、同一工作目录）中顺序执行。已用上游 `openwrt/packages` 的 dockerd Makefile 本地模拟验证注入结果正确。

### 变更

- **默认 Wi-Fi SSID 回退为 `OWRT`**：`OWRT-ALL.yml` / `MTK-AUTO.yml` / `WRT-BUILD.yml` 三个工作流的 `WRT_SSID` 环境变量由 `OWRT_2.4G` 回退为默认值 `OWRT`（2.4G 与 5G 频段默认 SSID 一致，由 `Scripts/Settings.sh` 在编译时写入）。默认密码仍为 `12345678`，加密方式 WPA-PSK/WPA2-PSK Mixed Mode、国家码 `CN` 等保持不变。同步更新 `README.md`「默认配置」小节中的 SSID 记录。

## [2026-08-15]

### 修复

- **修复 OWRT-ALL / X86 编译失败（Run #31842487773）**：`Compile Firmware` 阶段报错 `make[3]: *** [Makefile:166: .../dockerd-29.6.1/.built] Error 1`（失败 job：94902144731，SOURCE=immortalwrt/immortalwrt）。根因为 `dockerd 29.6.1` 的 moby 构建脚本 `hack/make/binary-daemon` 中 `copy_binaries()`：当 CI runner 预装 Docker（存在 `/usr/local/bin/runc`）且目标架构与宿主一致（linux/amd64）时，会尝试从宿主 PATH 拷贝 `containerd`/`runc`/`rootlesskit`/`dockerd-rootless.sh` 等“嵌套可执行文件”；但 GitHub Actions runner 上这些并不在 PATH，`command -v` 返回空串导致 `cp -f ""` 报错，配合脚本 `set -e` 直接中断编译。这些二进制本就由独立的 OpenWrt 包在运行时提供，无需打入 dockerd bundle。
  - 为何原有补丁未生效：仓库既有 `Scripts/patches/dockerd/999-fix-nested-binaries.patch` 内容正确（同样将拷贝改为条件拷贝），但本次构建日志中**没有出现任何 `patching file hack/make/binary-daemon` 输出**，说明 OpenWrt 未触发对该文件应用补丁，故仅依赖补丁机制不可靠。
  - 修复（双保险，绕过补丁机制）：
    - 保留 `999-fix-nested-binaries.patch` 拷入 `feeds/.../dockerd/patches/`（OpenWrt 标准机制，能用时生效）；
    - 新增 `Scripts/patches/dockerd/fix-binary-daemon.sh`：在 dockerd 源码解包后、编译前对 `hack/make/binary-daemon` 做就地 sed 修正，将 `cp -f "$(command -v "$file")" "$dir/"` 改为「仅当该文件存在于 PATH 时才拷贝，缺失则跳过」（`bin="$(command -v "$file" 2>/dev/null || true)"; [ -n "$bin" ] && cp -f "$bin" "$dir/"`）。
    - 修改 `Scripts/Handles.sh` dockerd 段（约 300–368 行）：把补丁与修正脚本一同拷入 dockerd 包目录并 `chmod +x`，再用 Python 在 dockerd `Makefile` 的 `Build/Compile` 中、`./hack/make.sh binary` 之前注入 `bash "$(CURDIR)/fix-binary-daemon.sh" "$(PKG_BUILD_DIR)"; \`（幂等，已注入则跳过）；`find` 同时覆盖拷贝安装与软链安装两种 feeds 路径。

## [2026-08-12]

### 修复

- **修复默认无线密码和时区不生效问题**（`Scripts/Settings.sh`）：默认无线加密设为 WPA-PSK/WPA2-PSK Mixed Mode、地区 CN、2.4G 频宽 40MHz、5G 频宽 160MHz，并在 `config_generate` 中强制写入 `timezone='CST-8'` + `zonename='Asia/Shanghai'` 确保时区生效。同时兼容旧式 `set-wireless.sh` 和新型 `mac80211.uc` 两套无线默认配置路径。
- **HomeProxy ucode 兼容性修复**：ImmortalWrt master 已移除 `luci.sys.init_action` 且 ucode 不含 `math` 模块，导致订阅更新与客户端配置生成失败（sing-box 无法启动，页面报 "URLTest: 无效节点"）。在 `Scripts/Handles.sh` 中加入自动覆盖修复，CI 构建时替换上游的两个脚本：
  - `update_subscriptions.uc`：移除 `import { init_action } from 'luci.sys'`，将 `init_action('homeproxy', 'restart')` 替换为 `system('/etc/init.d/homeproxy restart >/dev/null 2>&1')`，修复订阅拉取后无法更新节点列表的问题。
  - `generate_client.uc`：移除 `import { isnan } from 'math'`，将 `isnan(int(i))` 替换为 `type(int(i)) === 'double'`（ucode 中 `int("abc")` 返回 double 类型 `NaN`），修复 sing-box 客户端配置生成失败导致服务无法启动的问题。
  - 修复脚本存放于 `Scripts/homeproxy/`，不包含节点信息。
- **修复 OWRT-ALL / X86 编译失败（Run #31556891052）**：`Compile Firmware` 步骤报错 `exit code 2`。根因为 `kmod-nft-fullcone`（fullconenat，`llccd/netfilter-full-cone-nat`）为树外内核模块、直接补丁 nftables 核心，其源码停留在 `PKG_SOURCE_DATE=2023-01-01`，未适配 immortalwrt master 内核 **6.18.41**，导致内核模块编译失败（`make download` 已成功，故为编译期而非下载期错误）。在 `Config/GENERAL.txt` 中暂时禁用 `CONFIG_PACKAGE_kmod-nft-fullcone`（全机型通用配置），待上游提供 6.18 兼容版本后取消注释即可恢复 Fullcone NAT 支持。

### 变更（临时禁用）

- **暂时禁用 Honk 插件**：按需求临时关闭，未删除任何逻辑，可一键恢复。
  - `Scripts/Packages.sh`：将 `INSTALL_HONK_PREBUILT` 调用注释（函数体保留）。
  - `Config/GENERAL.txt`：将 Honk 运行时依赖（`ca-bundle`/`jq`/`nsenter`/`tc-full`/`v2ray-geoip`/`v2ray-geosite`/`kmod-sched-core`/`kmod-sched-bpf`）与 `CONFIG_KERNEL_DEBUG_INFO_BTF=y` 全部注释。
  - 恢复方法：取消 `Packages.sh` 中 `INSTALL_HONK_PREBUILT` 的注释，并取消 `GENERAL.txt` 中上述 `CONFIG_*` 行的注释即可。

## [2026-08-11]

### 新增

- **全机型集成 Honk eBPF 透明代理插件**（[breeze303/openwrt-honk](https://github.com/breeze303/openwrt-honk)，`main` 分支），默认启用，覆盖全部编译机型（X86 / AP3000M / H5000M-WIFI-YES，均为 x86_64 / aarch64，满足插件平台要求）：
  - `Scripts/Packages.sh`：新增 `UPDATE_PACKAGE "honk"`，以 `pkg` 模式从上游仓库提取 `honk`、`luci-app-honk`、`luci-app-honk-legacy` 三个软件包（自动跳过 docs/locks/tests 等非包目录）。
  - `Config/GENERAL.txt`：默认启用 `CONFIG_PACKAGE_honk=y` 与 `CONFIG_PACKAGE_luci-app-honk=y`（新版 LuCI 管理界面；旧版 `luci-app-honk-legacy` 作为回滚备用，默认不编译进固件）。

### 依赖处理

- **运行时依赖**（`Config/GENERAL.txt` 显式启用）：`ca-bundle`、`jq`、`nsenter`、`tc-full`、`v2ray-geoip`、`v2ray-geosite`、`kmod-sched-core`、`kmod-sched-bpf`；`ip-full`、`kmod-veth`、`curl`、`luci-base`、`luci-compat` 此前已在通用配置中启用。`libstdcpp` 等由软件包 `DEPENDS` 自动解析。
- **内核依赖**：显式启用 `CONFIG_KERNEL_DEBUG_INFO_BTF=y`，满足 eBPF 程序的 BTF 需求（BPF/BPF_JIT/CGROUP_BPF/NET_CLS_BPF 等由 `kmod-sched-bpf` 等内核模块依赖自动带出）。
- **主机编译依赖**（`Scripts/Packages.sh` 新增 `INSTALL_HONK_DEPS`，在 Custom Packages 阶段自动执行）：
  - 系统组件：`clang`、`llvm`、`libbpf-dev`、`libclang-dev`、`pkg-config`、`cmake`、`zstd`（bindgen 与 eBPF 编译所需）；
  - Rust 工具链：通过 rustup 安装上游锁定的 `nightly-2026-07-20`（含 `rust-src` 组件，用于 `-Zbuild-std=core` 编译 `bpfel-unknown-none` 目标）；
  - eBPF 链接器：安装 `bpf-linker 0.10.4`（下载后执行 SHA-256 校验，校验失败立即中断，避免引入被篡改的工具链），并写入 `GITHUB_PATH` 保证后续编译步骤可用。
### 修复（构建超时）

- **修复 MTK-AUTO 构建被 GitHub 6 小时上限取消的问题（Run #31472548184）**：MTK-AUTO 构建 `08:17` 开始，`14:17`（正好 6 小时）被 GitHub 强制取消，日志中无编译报错（仅 Kconfig `recursive dependency` 警告与已成功的依赖安装步骤），取消时 cargo/rustc 正在编译 honk。根因为 honk 为 Rust/eBPF 架构，从源码编译极重，使总耗时超过 GitHub 标准 runner 的单 job 6 小时硬上限。
- **honk 改为上游预编译 APK 注入**（不再从源码编译）：
  - `Scripts/Packages.sh`：移除 `UPDATE_PACKAGE "honk"` 与 `INSTALL_HONK_DEPS`（主机 Rust/eBPF 工具链），新增 `INSTALL_HONK_PREBUILT()`——按目标架构从上游最新 release 下载 `honk` 与 `luci-app-honk` 的 `openwrt-25.12` APK（与 `immortalwrt/immortalwrt@master` 默认 `USE_APK=y` 匹配），放入固件 `files/etc/honk/`，并写入 `files/etc/uci-defaults/99-honk-install`，在设备**首次开机时离线 `apk add --allow-untrusted`** 安装（依赖由 `GENERAL.txt` 编入镜像，无需联网）：
    - 架构映射（优先用 `WRT_TARGET`，回退 `WRT_CONFIG`）：`x86`→`x86_64`；**`mediatek`→`aarch64_cortex-a53`**（MT798x / MT7622 等 MTK 机型专用，Cortex-A53 架构）；其余→`aarch64_generic`。
  - `Config/GENERAL.txt`：移除 `CONFIG_PACKAGE_honk=y` / `CONFIG_PACKAGE_luci-app-honk=y`（APK 构建中无对应源码符号，会被 defconfig 丢弃），保留全部运行时依赖（`ca-bundle`/`jq`/`nsenter`/`tc-full`/`v2ray-geoip`/`v2ray-geosite`/`kmod-sched-*`）与 `CONFIG_KERNEL_DEBUG_INFO_BTF=y`。

### 修复
- **修复 honk 包编译失败（Run #33）**：AP3000M / H5000M-WIFI-YES 两个机型均在 `Compile Firmware` 阶段报错 `cp: cannot overwrite non-directory '.../root-mediatek/./var' with directory '.../.pkgdir/honk/./var'`。
  - 根因：honk 上游 `Makefile` 的 `Package/honk/install` 中执行 `$(INSTALL_DIR) $(1)/var/share/honk`，在 pkgdir 下创建了 `var/` 目录；而 OpenWrt rootfs 中 `/var` 是指向 `/tmp` 的符号链接，构建系统复制 pkgdir 到 rootfs 时 `cp` 无法用目录覆盖符号链接。
  - 修复（`Scripts/Handles.sh` 新增 honk 修复段）：在 Custom Packages 阶段自动移除 honk `Makefile` 中 `/var/share/honk` 的创建与 `chmod 0700`；运行时数据目录由 `honk.init` 的 `prepare_subscription_store()` 在启动时通过 `mkdir -p` 自动创建，不影响功能。

