# GitHub Pages 在线工坊维护说明

本文档说明 [在线固件下载工坊](https://lianxia233.github.io/OpenWRT-CI/) 的前端实现、壁纸资源约束、数据解析规则与本地验证方法，供后续维护页面时参考。

## 1. 发布方式与文件结构

GitHub Pages 采用 `main` 分支 `/docs` 目录直接发布的静态站点模式（legacy build），`docs/.nojekyll` 用于关闭 Jekyll 处理，无需额外构建步骤或外部前端依赖。

| 路径 | 用途 |
| :--- | :--- |
| `docs/index.html` | 页面骨架、SEO 元信息、`window.WALLPAPERS` 壁纸列表与首屏随机壁纸初始化脚本 |
| `docs/assets/styles.css` | 设计令牌、壁纸与遮罩层、卡片/导航/弹层样式及 1080px、960px、600px 三档响应式断点 |
| `docs/assets/app.js` | Releases 拉取与解析、筛选/搜索/排序、加速源、剪贴板复制、教程标签页、壁纸外观控制与滚动交互 |
| `docs/bg.jpg` | 壁纸 1 的本地文件副本（用于底层即时渲染、远程加载失败兜底与缩略预览），必须保留 |
| `docs/assets/readme-banner.svg` | README 顶部横幅，与页面共用仓库品牌视觉 |
| `docs/build-system.md` / `docs/customization.md` | 项目 CI 架构与二次定制专题文档，页面内提供对应跳转链接 |

## 2. 壁纸资源保留约束（不可随意变更）

本仓库页面壁纸属于明确保留约束，重构或改版时必须遵守：

1. `docs/index.html` 中 `window.WALLPAPERS` 的两张原远程壁纸 URL 必须原样保留、不得删除或更换：
   - `https://files.seeusercontent.com/2026/10/31/aE1a/145952531_p1.jpg`（壁纸 1）
   - `https://files.seeusercontent.com/2026/06/29/uu4H/bg1.jpg`（壁纸 2）
2. `docs/bg.jpg` 不得删除。它与壁纸 1 远程文件的 SHA256 完全一致（`ec1e0dbf17d683c0ac647b8d3082a14947acddccaa6835103158ba9824b39183`），在页面中承担三项适配职责：
   - `.bg-wallpaper-layer` 使用双层背景 `background-image: var(--wallpaper-url), url('../bg.jpg')`，远程图片下载期间或加载失败时由本地层兜底，不会出现空白背景；
   - 壁纸 1 的缩略图 `<img src="bg.jpg" data-wallpaper-url="...">` 复用本地文件，避免仅为 64px 缩略图重复下载 3MB 远程原图，点击缩略图后背景仍切换到 `WALLPAPERS[0]` 原远程 URL；
   - 壁纸 2 的缩略图与背景均继续使用原远程地址。
3. 首次访问（`localStorage` 中无 `openwrt-ci-appearance-v1` 记录）保持原有的两张远程壁纸随机选择逻辑。用户手动切换壁纸、外观预设、虚化或不透明度后写入 `localStorage`，仅对当前浏览器生效。

## 3. 核心功能与数据契约

### Releases 拉取与容错

- 接口：`https://api.github.com/repos/LianXia233/OpenWRT-CI/releases?per_page=20`，由浏览器端直接发起跨域请求，不在前端存放任何 PAT 或密钥。
- 命名解析：正则 `FW_NAME_RE` 严格对应 [`Scripts/ci/lib/naming.sh`](../Scripts/ci/lib/naming.sh) 的五段命名 `<机型>-<模组段>-<架构>-<YY.MM.DD>-<固件类型>.<扩展名>`。修改命名规则前必须评估该正则与 `luci-app-online-upgrade` 的兼容性（见 [产物命名守卫](../.github/workflows/verify-artifact-naming.yml)）。
- 会话缓存：解析成功的列表写入 `sessionStorage` 的 `openwrt-ci-releases-cache-v1`（有效期 15 分钟），再次打开页面先展示缓存并后台刷新，减少 API 匿名限额压力与界面闪烁。
- 回退策略：API 不可用、限额或解析为空时展示预置参考矩阵；预置卡片明确标注「参考命名」，下载按钮直达 [Releases 索引页](https://github.com/LianXia233/OpenWRT-CI/releases)，不再拼接猜测的日期 Tag URL，避免产生 404 链接。

### 筛选、加速与卡片信息

- 筛选维度：机型（`device`）、模组方案（`variant`，保留全部原值并新增 `NETWIZ-FM350` 细分，`MT5700M` 保留用于检索历史归档并标注暂停）、刷写类型（`format`），叠加关键词搜索（匹配文件名、描述、模组段、日期、Tag、UEFI/Legacy 等关键字）与排序（最新优先 / 按机型归组）。
- 加速源：保留 `gh.acg2.mom`、`ghproxy.net` 与 GitHub 直连三档，实时重算下载与 SHA256 地址；代理选择保存在 `openwrt-ci-proxy-v1`。
- 卡片描述：由设备、变体语义与镜像用途确定性生成简洁摘要，不直接截取 Release 正文中的徽章或命名说明套话；卡片上的版本 Tag 链接到对应 `Release` 详情页，供查看完整更新说明。
- X86 引导提示：明确区分 `UEFI (efi)`、`BIOS (combined)`、`ISO` 与 `VMDK` 徽标，防止混刷分区表不同的镜像。
- 兼容保留的全局接口：`window.WALLPAPERS`、`window.currentWallpaperUrl`、`window.appCopy`、`window.appFilterByDevice`、`window.appFilterByVariant`、`window.appResetFilters`。动态卡片按钮统一使用事件委托与 `data-*` 属性，避免内联 `onclick` 字符串转义风险。

### 外观控制与无障碍

- 三种外观预设：`standard`（标准轻透，3px / 86%）、`clear`（极简纯白，10px / 94%）、`vibrant`（沉浸透视，0px / 78%）。切换预设会同步校准滑块位置与数值标签，滑块手动调节后也会实时回写 CSS 变量。
- 纯享壁纸：隐藏页头、正文与页脚并取消模糊和遮罩，支持 `ESC` 或底部按钮退出；`ESC` 同时优先处理退出纯享、关闭壁纸面板和关闭移动端菜单。
- 导航与阅读：吸顶导航带章节高亮（`IntersectionObserver`）与顶部阅读进度条，滚动超过 600px 显示返回顶部按钮，锚点目标设置 `scroll-margin-top` 避免被吸顶栏遮挡。
- 无障碍与性能：提供跳转主内容链接、`aria-expanded` / `aria-selected` / `aria-pressed` 状态同步、教程标签左右方向键切换、键盘焦点样式，并遵循 `prefers-reduced-motion`。字体使用系统字体栈，不引入外部字体 CDN，保证国内访问速度。

## 4. 本地预览与维护自检

### 启动本地预览

在项目根目录执行（Python 3.7+，兼容 Windows 与 Linux）：

```bash
python -m http.server 8080 --directory docs
```

若系统命令名为 `python3`（常见于 Linux 发行版），则运行：

```bash
python3 -m http.server 8080 --directory docs
```

随后在浏览器访问 `http://127.0.0.1:8080/`。推荐使用本地 HTTP 服务而非 `file://` 直接打开，因为 `127.0.0.1` 属于浏览器安全上下文，剪贴板 API 可用且行为与 GitHub Pages 一致。

### 提交前检查清单

1. 行尾检查：确保 HTML、CSS、JS、Markdown 均为 LF 行尾（仓库 `.gitattributes` 已配置 `* text=auto eol=lf`）。
2. 壁纸不变性检查：确认 `window.WALLPAPERS` 两张远程 URL 未变，`docs/bg.jpg` 未被删除或替换，`index.html` 未引入真实密钥或令牌。
3. 链接检查：确认页面指向 GitHub Releases、Actions、README、CHANGELOG 及 `docs/` 专题文档的链接有效。
4. 若改动涉及产物命名，运行 `python3 Scripts/ci/ci_config.py check` 及 `Scripts/ci/verify-artifact-naming.sh` 自检（详见 [CI 构建系统详解](build-system.md)）。
