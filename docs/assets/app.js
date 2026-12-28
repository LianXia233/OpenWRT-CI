(() => {
  'use strict';

  const REPO_OWNER = 'LianXia233';
  const REPO_NAME = 'OpenWRT-CI';
  const REPO_URL = `https://github.com/${REPO_OWNER}/${REPO_NAME}`;
  const RELEASES_URL = `${REPO_URL}/releases`;
  const API_RELEASES_URL = `https://api.github.com/repos/${REPO_OWNER}/${REPO_NAME}/releases?per_page=20`;

  const WALLPAPERS = (Array.isArray(window.WALLPAPERS) && window.WALLPAPERS.length >= 2)
    ? window.WALLPAPERS
    : [
        'https://files.seeusercontent.com/2026/10/31/aE1a/145952531_p1.jpg',
        'https://files.seeusercontent.com/2026/06/29/uu4H/bg1.jpg'
      ];

  const OVERLAY_PRESETS = {
    standard: { blur: 3, alpha: 86 },
    clear: { blur: 10, alpha: 94 },
    vibrant: { blur: 0, alpha: 78 }
  };

  const APPEARANCE_KEY = 'openwrt-ci-appearance-v1';
  const PROXY_KEY = 'openwrt-ci-proxy-v1';
  const RELEASES_CACHE_KEY = 'openwrt-ci-releases-cache-v1';
  const CACHE_TTL_MS = 15 * 60 * 1000;

  // Keep the release filename rule aligned with Scripts/ci/lib/naming.sh.
  const FW_NAME_RE = /^(H5000M|AP3000M|X86)-([A-Za-z0-9-]+?)-(?:aarch64|x86-64)-(\d{2}\.\d{2}\.\d{2})-([A-Za-z0-9-]+)\.(bin|img\.gz|img|iso|vmdk|gz)$/;
  const DEVICE_NAMES = {
    H5000M: 'Hiveton H5000M 5G CPE',
    AP3000M: 'AirPi AP3000M 路由器',
    X86: 'x86_64 软路由 / 工控机'
  };
  const DEVICE_ORDER = { H5000M: 0, AP3000M: 1, X86: 2 };
  const VALID_PROXIES = ['acg2', 'ghproxy', 'none'];

  function getStorage(kind) {
    try {
      return window[kind] || null;
    } catch {
      return null;
    }
  }

  function readStorage(kind, key) {
    const storage = getStorage(kind);
    if (!storage) return null;
    try {
      return storage.getItem(key);
    } catch {
      return null;
    }
  }

  function writeStorage(kind, key, value) {
    const storage = getStorage(kind);
    if (!storage) return;
    try {
      storage.setItem(key, value);
    } catch {
      // Storage may be disabled in private browsing; non-fatal.
    }
  }

  let currentProxy = readStorage('localStorage', PROXY_KEY) || 'acg2';
  if (!VALID_PROXIES.includes(currentProxy)) currentProxy = 'acg2';

  let selectedDevice = 'ALL';
  let selectedVariant = 'ALL';
  let selectedFormat = 'ALL';
  let searchQuery = '';
  let sortMode = 'latest';
  let isFetchingReleases = false;
  let hasLiveData = false;

  function prefersReducedMotion() {
    return window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  }

  function smoothScrollBehavior() {
    return prefersReducedMotion() ? 'auto' : 'smooth';
  }

  function getBeijingDateTag() {
    const now = new Date();
    const utc = now.getTime() + now.getTimezoneOffset() * 60000;
    const bj = new Date(utc + 3600000 * 8);
    const yy = String(bj.getFullYear()).slice(-2);
    const mm = String(bj.getMonth() + 1).padStart(2, '0');
    const dd = String(bj.getDate()).padStart(2, '0');
    return `${yy}.${mm}.${dd}`;
  }

  function escapeHtml(str) {
    return String(str == null ? '' : str).replace(/[&<>"']/g, s => ({
      '&': '&amp;',
      '<': '&lt;',
      '>': '&gt;',
      '"': '&quot;',
      "'": '&#39;'
    }[s]));
  }

  function getAcceleratedUrl(originalUrl) {
    if (!originalUrl) return RELEASES_URL;
    if (currentProxy === 'acg2') return `https://gh.acg2.mom/${originalUrl}`;
    if (currentProxy === 'ghproxy') return `https://ghproxy.net/${originalUrl}`;
    return originalUrl;
  }

  // Reference matrix shown before the first API response or when GitHub API is unavailable.
  // Links point to the Releases index rather than guessed tags to avoid 404 downloads.
  function generatePresetFirmwares(tagDate) {
    const dateText = `20${tagDate.replace(/\./g, '-')}`;
    const presets = [
      { key: 'h5000m-netwiz-mt5700', device: 'H5000M', variant: 'NETWIZ', variantLabel: 'NetWiz · MT5700', variantClass: 'fw-badge-netwiz', format: 'sysupgrade', formatLabel: 'sysupgrade', flavor: 'NetWiz-MT5700', filename: `H5000M-NetWiz-MT5700-aarch64-${tagDate}-sysupgrade.bin`, desc: 'NetWiz 网络向导 + MT5700 Rust 模组后端 + Wi-Fi 7 双频与风扇温控', tags: ['MT5700', 'Wi-Fi 7', 'NetWiz'] },
      { key: 'h5000m-mt5700', device: 'H5000M', variant: 'MT5700', variantLabel: 'MT5700 · Rust 后端', variantClass: 'fw-badge-mt', format: 'sysupgrade', formatLabel: 'sysupgrade', flavor: 'MT5700', filename: `H5000M-MT5700-aarch64-${tagDate}-sysupgrade.bin`, desc: '基础母配置叠加 luci-app-mt5700，含 NetMode 多网切换与在线升级', tags: ['MT5700', 'NetMode', '在线升级'] },
      { key: 'h5000m-fm350', device: 'H5000M', variant: 'FM350', variantLabel: 'FM350-GL · RNDIS', variantClass: 'fw-badge-fm350', format: 'sysupgrade', formatLabel: 'sysupgrade', flavor: 'FM350', filename: `H5000M-FM350-aarch64-${tagDate}-sysupgrade.bin`, desc: '面向广和通 FM350-GL 模组的 RNDIS 纯净数据通道固件', tags: ['FM350-GL', 'RNDIS', 'Wi-Fi 7'] },
      { key: 'h5000m-base', device: 'H5000M', variant: 'BASE', variantLabel: '基础母配置', variantClass: 'fw-badge-base', format: 'sysupgrade', formatLabel: 'sysupgrade', flavor: 'BASE', filename: `H5000M-BASE-aarch64-${tagDate}-sysupgrade.bin`, desc: '不含 5G 模组管理插件的纯净固件，保留风扇温控与网络切换', tags: ['BASE', '纯净母配置', '温控'] },
      { key: 'h5000m-selfuse', device: 'H5000M', variant: 'SELFUSE', variantLabel: '自用方案 · SelfUse', variantClass: 'fw-badge-selfuse', format: 'sysupgrade', formatLabel: 'sysupgrade', flavor: 'SelfUse', filename: `H5000M-SelfUse-aarch64-${tagDate}-sysupgrade.bin`, desc: 'H5000M + NetMonitor + Taygedo + MT5700 独立归组每日构建', tags: ['SelfUse', 'NetMonitor', '每日构建'] },
      { key: 'ap3000m-netwiz-mt5700', device: 'AP3000M', variant: 'NETWIZ', variantLabel: 'NetWiz · MT5700', variantClass: 'fw-badge-netwiz', format: 'sysupgrade', formatLabel: 'sysupgrade', flavor: 'NetWiz-MT5700', filename: `AP3000M-NetWiz-MT5700-aarch64-${tagDate}-sysupgrade.bin`, desc: 'NetWiz 向导搭配 EEPROM 射频自愈与 airpi-fancontrol 温控', tags: ['NetWiz', 'EEPROM 自愈', 'Wi-Fi 6'] },
      { key: 'ap3000m-fm350', device: 'AP3000M', variant: 'FM350', variantLabel: 'FM350-GL · RNDIS', variantClass: 'fw-badge-fm350', format: 'sysupgrade', formatLabel: 'sysupgrade', flavor: 'FM350', filename: `AP3000M-FM350-aarch64-${tagDate}-sysupgrade.bin`, desc: 'AP3000M 适配 FM350-GL 模组版本，内置射频自愈套件', tags: ['FM350', '射频自愈', 'Wi-Fi 6'] },
      { key: 'ap3000m-factory', device: 'AP3000M', variant: 'BASE', variantLabel: '基础母配置', variantClass: 'fw-badge-base', format: 'factory', formatLabel: 'factory', flavor: 'BASE', filename: `AP3000M-BASE-aarch64-${tagDate}-factory.bin`, desc: 'U-Boot 出厂直刷与救砖底包，首次启动执行空分区射频校准', tags: ['factory', 'U-Boot 救砖', '射频修复'] },
      { key: 'x86-netwiz-mt5700', device: 'X86', variant: 'NETWIZ', variantLabel: 'NetWiz · MT5700', variantClass: 'fw-badge-netwiz', format: 'x86-img', formatLabel: 'efi.img.gz', flavor: 'NetWiz-MT5700', filename: `X86-NetWiz-MT5700-x86-64-${tagDate}-efi.img.gz`, desc: 'x86_64 UEFI 引导磁盘镜像，内置 Docker 与 NetWiz 网络向导', tags: ['Docker', 'UEFI (efi)', 'efi.img.gz'] }
    ];

    return presets.map(p => ({
      id: `preset-${p.key}`,
      device: p.device,
      deviceName: DEVICE_NAMES[p.device],
      variant: p.variant,
      variantLabel: p.variantLabel,
      variantClass: p.variantClass,
      module: p.flavor,
      format: p.format,
      formatLabel: p.formatLabel,
      flavor: p.flavor,
      bootBadge: deriveBootBadge(p.filename, p.formatLabel, p.format),
      filename: p.filename,
      size: '以实际发布为准',
      date: dateText,
      tag: `参考 ${tagDate}`,
      desc: p.desc,
      tags: p.tags.slice(0, 3),
      downloadUrl: RELEASES_URL,
      releaseUrl: RELEASES_URL,
      checksumUrl: '',
      isPreset: true
    }));
  }

  function deriveBootBadge(filename, fwType, format) {
    if (format !== 'x86-img') return null;
    const lower = filename.toLowerCase();
    if (lower.endsWith('.vmdk')) {
      return { cls: 'boot-vmdk', text: fwType.startsWith('efi') ? 'VMDK · UEFI' : 'VMDK · Legacy' };
    }
    if (fwType === 'efi-iso') return { cls: 'boot-iso', text: 'ISO · UEFI' };
    if (lower.endsWith('.iso') || fwType.includes('iso')) {
      return { cls: 'boot-iso', text: fwType.startsWith('efi') ? 'ISO · UEFI' : 'ISO 安装' };
    }
    if (fwType.startsWith('efi')) return { cls: 'boot-uefi', text: 'UEFI (efi)' };
    return { cls: 'boot-legacy', text: 'BIOS (combined)' };
  }

  let currentFirmwares = generatePresetFirmwares(getBeijingDateTag());

  // Build a concise per-asset summary from verified variant semantics instead of release boilerplate.
  // Full release notes remain accessible via the linked tag name on each card.
  function buildAssetSummary(device, variant, moduleKey, bootBadge, format) {
    const deviceShort = device === 'H5000M' ? 'H5000M' : device === 'AP3000M' ? 'AP3000M' : 'x86_64';
    let core = '';
    if (variant === 'NETWIZ') {
      const modDesc = moduleKey === 'FM350' ? 'FM350-GL 模组（RNDIS）' : moduleKey === 'MT5700' ? 'MT5700 模组（Rust 后端）' : `${moduleKey} 模组`;
      core = `内置 NetWiz 配网向导与三层自愈守护，搭配 ${modDesc}`;
    } else if (variant === 'MT5700') {
      core = '集成 luci-app-mt5700（Rust 后端）与 NetMode 多网智能切换';
    } else if (variant === 'FM350') {
      core = '适配广和通 FM350-GL 5G 模组，采用纯净 RNDIS 通道与互斥隔离';
    } else if (variant === 'SELFUSE') {
      core = '自用组合配置：NetMonitor 网络监控 + Taygedo + MT5700 模组';
    } else if (variant === 'MT5700M') {
      core = '历史 MT5700M 方案归档固件（当前已暂停构建，仅限老版本追溯）';
    } else {
      core = '纯净母配置固件，保留网络切换、在线升级与温控，不含 5G 模组插件';
    }

    let usage = '';
    if (format === 'sysupgrade') usage = '适用 LuCI 网页或在线升级';
    else if (format === 'factory') usage = '适用首次刷机或 U-Boot 救砖';
    else if (bootBadge) {
      if (bootBadge.cls === 'boot-uefi') usage = '适用 UEFI 引导物理机/虚拟机';
      else if (bootBadge.cls === 'boot-legacy') usage = '适用传统 BIOS/Legacy 引导';
      else usage = `${bootBadge.text} 格式`;
    }
    return `${deviceShort}：${core}，${usage}。`;
  }

  function classifyAsset(device, flavor, fwType, filename) {
    const deviceName = DEVICE_NAMES[device] || device;
    let variant = 'BASE';
    let moduleKey = flavor || 'BASE';
    let variantLabel = '基础母配置';
    let variantClass = 'fw-badge-base';

    if (/^NetWiz/i.test(flavor)) {
      const suffix = flavor.replace(/^NetWiz-?/i, '');
      moduleKey = suffix || 'NetWiz';
      variant = 'NETWIZ';
      variantClass = 'fw-badge-netwiz';
      if (moduleKey === 'FM350') variantLabel = 'NetWiz · FM350-GL';
      else if (moduleKey === 'MT5700') variantLabel = 'NetWiz · MT5700';
      else variantLabel = `NetWiz 向导 · ${moduleKey}`;
    } else if (/^SelfUse$/i.test(flavor)) {
      variant = 'SELFUSE';
      moduleKey = 'SelfUse';
      variantLabel = '自用方案 · SelfUse';
      variantClass = 'fw-badge-selfuse';
    } else if (/^MT5700M$/i.test(flavor)) {
      variant = 'MT5700M';
      moduleKey = 'MT5700M';
      variantLabel = 'MT5700M (已暂停)';
      variantClass = 'fw-badge-base';
    } else if (/^MT5700$/i.test(flavor)) {
      variant = 'MT5700';
      moduleKey = 'MT5700';
      variantLabel = 'MT5700 · Rust 后端';
      variantClass = 'fw-badge-mt';
    } else if (/^FM350/i.test(flavor)) {
      variant = 'FM350';
      moduleKey = 'FM350';
      variantLabel = 'FM350-GL · RNDIS';
      variantClass = 'fw-badge-fm350';
    }

    let format = 'x86-img';
    let formatLabel = fwType;
    if (fwType === 'sysupgrade') {
      format = 'sysupgrade';
      formatLabel = 'sysupgrade';
    } else if (/factory|initramfs|recovery/.test(fwType)) {
      format = 'factory';
      formatLabel = fwType;
    } else {
      format = 'x86-img';
      if (filename.toLowerCase().endsWith('.vmdk')) formatLabel = 'VMDK';
      else if (filename.toLowerCase().endsWith('.iso')) formatLabel = 'ISO';
      else if (filename.toLowerCase().endsWith('.img.gz')) formatLabel = fwType || 'img.gz';
    }

    const bootBadge = deriveBootBadge(filename, fwType, format);
    const fallbackDesc = buildAssetSummary(device, variant, moduleKey, bootBadge, format);
    const tagPresets = {
      NETWIZ: ['NetWiz 向导', moduleKey, '容灾自愈'],
      MT5700: ['MT5700', 'Rust 后端', 'NetMode'],
      FM350: ['FM350-GL', 'RNDIS 通道', '模组隔离'],
      SELFUSE: ['SelfUse', '每日构建', 'NetMonitor'],
      MT5700M: ['MT5700M', '历史归档', '已暂停'],
      BASE: ['基础母配置', '纯净固件', 'NetMode']
    };
    const tags = (tagPresets[variant] || tagPresets.BASE).slice();

    return {
      deviceName,
      variant,
      module: moduleKey,
      variantLabel,
      variantClass,
      format,
      formatLabel,
      fwType,
      bootBadge,
      fallbackDesc,
      tags
    };
  }

  function parseReleases(releases) {
    const parsedItems = [];
    const seenIds = new Set();

    releases.forEach(rel => {
      if (!rel || !Array.isArray(rel.assets) || rel.assets.length === 0) return;
      const checksumUrls = new Map();
      let checksumTableUrl = '';

      rel.assets.forEach(a => {
        if (/\.sha256$/i.test(a.name)) {
          checksumUrls.set(a.name.replace(/\.sha256$/i, ''), a.browser_download_url);
        } else if (/^sha256sums(\.txt|\.sha256)?$/i.test(a.name)) {
          checksumTableUrl = a.browser_download_url;
        }
      });

      rel.assets.forEach(asset => {
        const m = FW_NAME_RE.exec(asset.name);
        if (!m) return;
        const id = String(asset.id);
        if (seenIds.has(id)) return;
        seenIds.add(id);

        const [, device, flavor, buildStamp, fwType] = m;
        const meta = classifyAsset(device, flavor, fwType, asset.name);
        parsedItems.push({
          id,
          device,
          flavor,
          filename: asset.name,
          ...meta,
          desc: meta.fallbackDesc,
          releaseUrl: rel.html_url || `${RELEASES_URL}/tag/${encodeURIComponent(rel.tag_name || '')}`,
          size: `${(asset.size / (1024 * 1024)).toFixed(1)} MB`,
          date: `20${buildStamp.replace(/\./g, '-')}`,
          tag: rel.tag_name || `Build-${buildStamp}`,
          downloadUrl: asset.browser_download_url,
          checksumUrl: checksumUrls.get(asset.name) || checksumTableUrl || '',
          isPreset: false
        });
      });
    });

    return sortItems(parsedItems, 'latest');
  }

  function sortItems(items, mode) {
    const list = items.slice();
    list.sort((a, b) => {
      if (mode === 'device') {
        const d = (DEVICE_ORDER[a.device] ?? 9) - (DEVICE_ORDER[b.device] ?? 9);
        if (d !== 0) return d;
      }
      const dateCmp = String(b.date).localeCompare(String(a.date));
      if (dateCmp !== 0) return dateCmp;
      const devCmp = (DEVICE_ORDER[a.device] ?? 9) - (DEVICE_ORDER[b.device] ?? 9);
      if (devCmp !== 0) return devCmp;
      return a.variantLabel.localeCompare(b.variantLabel, 'zh-CN') || a.filename.localeCompare(b.filename);
    });
    return list;
  }

  function matchesVariant(item) {
    if (selectedVariant === 'ALL') return true;
    if (selectedVariant === 'NETWIZ-FM350') {
      return item.variant === 'NETWIZ' && (item.module === 'FM350' || /^FM350/i.test(item.flavor || ''));
    }
    return item.variant === selectedVariant;
  }

  function getFilteredItems() {
    const q = searchQuery.toLowerCase();
    const filtered = currentFirmwares.filter(item => {
      if (selectedDevice !== 'ALL' && item.device !== selectedDevice) return false;
      if (!matchesVariant(item)) return false;
      if (selectedFormat !== 'ALL' && item.format !== selectedFormat) return false;
      if (q) {
        const bootText = item.bootBadge ? item.bootBadge.text : '';
        const hay = [
          item.filename,
          item.desc,
          item.deviceName,
          item.variantLabel,
          item.flavor || '',
          item.tag || '',
          item.date || '',
          bootText,
          item.formatLabel || '',
          item.fwType || '',
          (item.format === 'x86-img' ? 'uefi bios legacy combined' : ''),
          item.tags.join(' ')
        ].join(' ').toLowerCase();
        if (!hay.includes(q)) return false;
      }
      return true;
    });
    return sortItems(filtered, sortMode);
  }

  function syncFilterUi() {
    document.querySelectorAll('.chip[data-filter-type]').forEach(chip => {
      const type = chip.getAttribute('data-filter-type');
      const val = chip.getAttribute('data-value');
      const active = (type === 'device' && val === selectedDevice)
        || (type === 'variant' && val === selectedVariant)
        || (type === 'format' && val === selectedFormat);
      chip.classList.toggle('active', active);
      chip.setAttribute('aria-pressed', active ? 'true' : 'false');
    });

    const input = document.getElementById('searchInput');
    if (input && input.value.trim() !== searchQuery) input.value = searchQuery;
    const clearBtn = document.getElementById('searchClearBtn');
    if (clearBtn) clearBtn.hidden = searchQuery.length === 0;

    const sortSelect = document.getElementById('sortSelect');
    if (sortSelect && sortSelect.value !== sortMode) sortSelect.value = sortMode;
  }

  function renderFirmwares() {
    const container = document.getElementById('firmwareContainer');
    if (!container) return;

    syncFilterUi();
    const filtered = getFilteredItems();
    const countEl = document.getElementById('resultCountText');
    if (countEl) {
      const modeNote = hasLiveData ? '' : '（参考矩阵，非实时列表）';
      countEl.textContent = `显示 ${filtered.length} 个固件 / 共 ${currentFirmwares.length} 个${modeNote}`;
    }

    if (filtered.length === 0) {
      container.innerHTML = `
        <div class="empty-state glass-card">
          <h3>未找到匹配的固件</h3>
          <p>可尝试放宽模组方案或刷写类型条件，或清空搜索关键词。</p>
          <button class="btn btn-secondary btn-sm" type="button" data-action="reset-filters">重置全部筛选</button>
        </div>
      `;
      return;
    }

    container.innerHTML = filtered.map(item => {
      const isPreset = Boolean(item.isPreset);
      const dl = isPreset ? RELEASES_URL : getAcceleratedUrl(item.downloadUrl);
      const shaLink = (!isPreset && item.checksumUrl) ? getAcceleratedUrl(item.checksumUrl) : '';
      const formatOrBootHtml = item.bootBadge
        ? `<span class="boot-pill ${escapeHtml(item.bootBadge.cls)}" title="${escapeHtml(item.formatLabel)}">${escapeHtml(item.bootBadge.text)}</span>`
        : `<span class="format-pill">${escapeHtml(item.formatLabel)}</span>`;
      const presetBadgeHtml = isPreset ? '<span class="preset-pill" title="参考命名格式，具体文件名与日期以 Releases 页面为准">参考命名</span>' : '';
      const releaseNotesUrl = item.releaseUrl || RELEASES_URL;
      const tagsHtml = item.tags.map(t => `<span class="fw-tag-pill">${escapeHtml(t)}</span>`).join('');

      return `
        <article class="fw-card glass-card glass-card-interactive" data-id="${escapeHtml(item.id)}" data-variant="${escapeHtml(item.variant)}">
          <div class="fw-header">
            <div class="fw-device-title" title="${escapeHtml(item.deviceName)}">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="var(--primary)" stroke-width="2.2" stroke-linecap="round" aria-hidden="true"><rect width="20" height="8" x="2" y="14" rx="2"/><path d="M6 18h.01M10 18h.01M15 10v4"/></svg>
              <span>${escapeHtml(item.deviceName)}</span>
            </div>
          </div>

          <div class="fw-format-row">
            <span class="fw-badge ${escapeHtml(item.variantClass)}">${escapeHtml(item.variantLabel)}</span>
            ${formatOrBootHtml}
            ${presetBadgeHtml}
          </div>

          <div class="fw-filename-box">
            <span class="fw-filename-text" title="${escapeHtml(item.filename)}">${escapeHtml(item.filename)}</span>
            <button class="copy-btn" type="button" data-action="copy-filename" data-id="${escapeHtml(item.id)}" title="复制文件名" aria-label="复制文件名 ${escapeHtml(item.filename)}">
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><rect width="14" height="14" x="8" y="8" rx="2"/><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"/></svg>
            </button>
          </div>

          <p class="fw-desc-text" title="${escapeHtml(item.desc)}">${escapeHtml(item.desc)}</p>

          <div class="fw-tags">${tagsHtml}</div>

          <div class="fw-meta-row">
            <span>大小：<strong>${escapeHtml(item.size)}</strong></span>
            <span>版本：<a href="${escapeHtml(releaseNotesUrl)}" target="_blank" rel="noopener noreferrer" class="release-tag-link" title="查看 Release 完整说明"><strong>${escapeHtml(item.tag)}</strong></a></span>
            <span>日期：<strong>${escapeHtml(item.date)}</strong></span>
          </div>

          <div class="fw-actions">
            <a href="${escapeHtml(dl)}" class="btn btn-primary btn-sm" target="_blank" rel="noopener noreferrer"${isPreset ? '' : ' download'}>
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" x2="12" y1="15" y2="3"/></svg>
              <span>${isPreset ? '前往 Releases 核对下载' : '立即下载'}</span>
            </a>
            <button class="btn btn-secondary btn-icon" type="button" data-action="copy-link" data-id="${escapeHtml(item.id)}" title="复制${isPreset ? ' Releases 地址' : '下载加速直链'}" aria-label="复制下载链接">
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"/><path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"/></svg>
            </button>
            ${shaLink ? `<a href="${escapeHtml(shaLink)}" class="btn btn-secondary btn-sm" target="_blank" rel="noopener noreferrer" title="下载 SHA256 校验文件" aria-label="下载 SHA256 校验文件">SHA256</a>` : ''}
          </div>
        </article>
      `;
    }).join('');
  }

  function scrollToDownloads() {
    const target = document.getElementById('downloads');
    if (target) target.scrollIntoView({ behavior: smoothScrollBehavior(), block: 'start' });
  }

  function resetFilters(renderAfter = true) {
    selectedDevice = 'ALL';
    selectedVariant = 'ALL';
    selectedFormat = 'ALL';
    searchQuery = '';
    sortMode = 'latest';
    if (renderAfter) renderFirmwares();
  }

  function loadCachedReleases() {
    try {
      const raw = sessionStorage.getItem(RELEASES_CACHE_KEY);
      if (!raw) return false;
      const cached = JSON.parse(raw);
      if (!cached || !Array.isArray(cached.items) || cached.items.length === 0) return false;
      if (Date.now() - cached.ts > CACHE_TTL_MS * 2) return false;
      currentFirmwares = cached.items;
      hasLiveData = true;
      return true;
    } catch {
      return false;
    }
  }

  function saveCachedReleases(items) {
    try {
      sessionStorage.setItem(RELEASES_CACHE_KEY, JSON.stringify({ ts: Date.now(), items }));
    } catch {
      // Quota exceeded or storage disabled; ignore.
    }
  }

  async function fetchReleases(forceRefresh = false) {
    if (isFetchingReleases) return;
    isFetchingReleases = true;

    const statusEl = document.getElementById('releaseStatusText');
    const refreshBtn = document.getElementById('refreshBtn');
    const pulseDot = document.getElementById('releasePulseDot');

    if (refreshBtn) refreshBtn.classList.add('is-spinning');
    if (pulseDot) {
      pulseDot.classList.add('is-loading');
      pulseDot.classList.remove('is-fallback');
    }
    if (statusEl) {
      statusEl.textContent = forceRefresh ? '正在强制同步 GitHub Releases...' : '正在连接 GitHub Releases...';
    }

    try {
      const response = await fetch(API_RELEASES_URL, {
        headers: { Accept: 'application/vnd.github+json' },
        cache: forceRefresh ? 'reload' : 'default'
      });
      if (!response.ok) throw new Error(`HTTP ${response.status}`);
      const releases = await response.json();

      if (Array.isArray(releases)) {
        const parsedItems = parseReleases(releases);
        if (parsedItems.length > 0) {
          currentFirmwares = parsedItems;
          hasLiveData = true;
          saveCachedReleases(parsedItems);
          if (statusEl) {
            const latestTag = parsedItems[0] ? parsedItems[0].tag : '';
            statusEl.textContent = `已同步 GitHub Releases · ${parsedItems.length} 个固件文件（最新归组：${latestTag}）`;
          }
        } else {
          hasLiveData = false;
          currentFirmwares = generatePresetFirmwares(getBeijingDateTag());
          if (statusEl) statusEl.textContent = `已连接 GitHub（${releases.length} 个发版），暂未匹配到固件资产，当前展示参考矩阵`;
          if (pulseDot) pulseDot.classList.add('is-fallback');
        }
        renderFirmwares();
      }
    } catch (err) {
      console.warn('GitHub Releases API fetch failed:', err);
      if (currentFirmwares.some(item => !item.isPreset)) {
        hasLiveData = true;
        if (statusEl) statusEl.textContent = '实时刷新失败，暂保留上次加载的固件列表，可稍后重试';
      } else {
        hasLiveData = false;
        currentFirmwares = generatePresetFirmwares(getBeijingDateTag());
        if (statusEl) statusEl.textContent = 'GitHub API 暂不可用或触发限额，当前为参考矩阵（按钮直达 Releases）';
      }
      if (pulseDot) pulseDot.classList.add('is-fallback');
      renderFirmwares();
    } finally {
      isFetchingReleases = false;
      if (refreshBtn) refreshBtn.classList.remove('is-spinning');
      if (pulseDot) pulseDot.classList.remove('is-loading');
    }
  }

  function getTutorialData() {
    const copyCmdBtn = (cmd) => `<button class="cmd-copy-btn" type="button" data-copy="${escapeHtml(cmd)}" data-copy-label="命令">复制命令</button>`;
    const cmdBox = (cmd) => `<div class="cmd-box"><code>${escapeHtml(cmd)}</code>${copyCmdBtn(cmd)}</div>`;

    return {
      'tab-sysupgrade': `
        <div class="tut-note tut-note-warn">跨版本或更换模组变体（例如 MT5700 换 FM350、切换 NetWiz）时，强烈建议取消勾选「保留配置」，避免旧配置与新插件冲突。</div>
        <div class="step-item">
          <div class="step-number">1</div>
          <div class="step-body">
            <h4>进入系统备份与升级页</h4>
            <p>使用网线或 Wi-Fi 连接路由器，浏览器打开 <code>http://192.168.10.1</code>。以 <code>root</code> 登录后依次点击 <strong>系统 (System)</strong> → <strong>备份/升级 (Backup / Flash Firmware)</strong>。</p>
          </div>
        </div>
        <div class="step-item">
          <div class="step-number">2</div>
          <div class="step-body">
            <h4>上传匹配的 Sysupgrade 固件</h4>
            <p>确认文件带有 <code>-sysupgrade.bin</code> 后缀且机型前缀与设备一致（<code>H5000M</code> 或 <code>AP3000M</code>）。在「刷写新的固件镜像」区域选择文件并点击 <strong>上传</strong>。也可使用系统内置的「在线升级」按精确变体自动拉取。</p>
          </div>
        </div>
        <div class="step-item">
          <div class="step-number">3</div>
          <div class="step-body">
            <h4>确认哈希与刷写重启</h4>
            <p>下载页提供 <code>SHA256</code> 校验文件，建议先核对文件完整性。首次跨版本或换变体请取消「保留配置」，确认校验无误后点击 <strong>继续 (Continue)</strong>，等待 2~3 分钟自动重启。保留配置升级若需重刷出厂 Wi-Fi 种子，可删除 <code>/etc/wireless-factory-defaults</code> 后重启。</p>
          </div>
        </div>
      `,
      'tab-uboot': `
        <div class="tut-note tut-note-warn">U-Boot 默认按键时长与 IP 取决于设备当前引导环境；若设备不支持 Web U-Boot，请改用既有系统的 sysupgrade 或串口工具恢复。H5000M 与 AP3000M 固件不可混刷。</div>
        <div class="step-item">
          <div class="step-number">1</div>
          <div class="step-body">
            <h4>进入 U-Boot Web 救砖模式</h4>
            <p>路由器断电，用卡针长按机身 <strong>Reset</strong> 键不放并接通电源，持续按住约 5~8 秒，直到指示灯规律双闪或变色后松开。</p>
          </div>
        </div>
        <div class="step-item">
          <div class="step-number">2</div>
          <div class="step-body">
            <h4>配置电脑静态 IP</h4>
            <p>网线连接电脑与路由器 <strong>LAN 口</strong>，将以太网 IPv4 手动设为：IP <code>192.168.1.2</code>、子网掩码 <code>255.255.255.0</code>、网关 <code>192.168.1.1</code>。</p>
          </div>
        </div>
        <div class="step-item">
          <div class="step-number">3</div>
          <div class="step-body">
            <h4>上传 Factory 底包恢复系统</h4>
            <p>浏览器访问 <code>http://192.168.1.1</code> 打开 U-Boot 页面，选择对应机型的 <code>*-factory.bin</code> 固件并执行 <strong>Update Firmware</strong>。刷写完成后把电脑网卡改回「自动获取 IP」，访问 <code>http://192.168.10.1</code>。</p>
          </div>
        </div>
      `,
      'tab-x86': `
        <div class="tut-note tut-note-warn">UEFI 机器使用 <code>*-efi.img.gz</code>，传统 BIOS / Legacy 使用 <code>*-combined.img.gz</code>。两者分区表不同，混刷会导致无法启动。在线升级默认匹配 efi，Legacy 用户需把固件中的 efi 改为 combined。</div>
        <div class="step-item">
          <div class="step-number">1</div>
          <div class="step-body">
            <h4>解压并写入物理磁盘</h4>
            <p>下载 <code>-efi.img.gz</code>（UEFI）或 <code>-combined.img.gz</code>（Legacy）并解压出 <code>.img</code>，使用 <strong>BalenaEtcher</strong> 或 <strong>Rufus</strong> 写入目标 U 盘或 SSD。默认分区大小为内核 128MB、Rootfs 1024MB（SquashFS）。</p>
          </div>
        </div>
        <div class="step-item">
          <div class="step-number">2</div>
          <div class="step-body">
            <h4>导入 Proxmox VE (PVE) 虚拟机</h4>
            <p>新建无磁盘虚拟机并上传解压后的镜像，在 PVE Shell 执行以下命令导入（将 <code>&lt;VMID&gt;</code> 替换为虚拟机 ID，存储名按实际调整）：</p>
            ${cmdBox('qm importdisk <VMID> openwrt.img local-lvm')}
            <p>随后在虚拟机「硬件」设置中双击挂载未使用的磁盘，并在「选项 → 引导顺序」中启用它。</p>
          </div>
        </div>
        <div class="step-item">
          <div class="step-number">3</div>
          <div class="step-body">
            <h4>接入网线与首次登录</h4>
            <p>将网线接入软路由 <code>ETH0</code> / LAN 口，电脑自动获取 <code>192.168.10.x</code> 网段地址后访问 <code>http://192.168.10.1</code>。</p>
          </div>
        </div>
      `,
      'tab-ap3000m-fix': `
        <div class="tut-note tut-note-info">本机制仅针对 factory 分区全为 0x00 的空分区设备。若检测到原厂已有校准数据则直接跳过，绝不覆盖非空分区。</div>
        <div class="step-item">
          <div class="step-number">1</div>
          <div class="step-body">
            <h4>出厂痛点说明</h4>
            <p>部分 AirPi AP3000M 的 eMMC <code>factory</code> 分区（<code>/dev/mmcblk0p2</code>）出厂全为 0x00，缺少射频校准数据，导致上游源码编译固件 Wi-Fi 信号极弱（0~10 dBm）甚至 5GHz 频段无法启动。</p>
          </div>
        </div>
        <div class="step-item">
          <div class="step-number">2</div>
          <div class="step-body">
            <h4>内置校准模板与首启自动写入</h4>
            <p>固件内置 <code>AP3000M-EEPROM/</code> 射频调试模板。首次开机检测空分区后写入校准数据，在偏移 4 处写入 <code>eth0</code> 物理 MAC、偏移 10 处写入第二 MAC，并把发射功率恢复至约 <strong>28~29 dBm</strong>。</p>
          </div>
        </div>
        <div class="step-item">
          <div class="step-number">3</div>
          <div class="step-body">
            <h4>频段参数说明与后续调整</h4>
            <p>触发空分区修复时，脚本会先把 5GHz 设为 <code>band=5g</code>、<code>channel=36</code>、<code>htmode=HE80</code> 以保证射频稳定激活，并创建 <code>/etc/ap3000m-eeprom-done</code> 防重复标记。您只需正常刷入固件、无需拆机编程器，登录后台即可按当地无线环境调整信道与频宽。</p>
          </div>
        </div>
      `,
      'tab-cloud-build': `
        <div class="tut-note tut-note-warn">两个最容易踩的坑：手动编译入口 <code>TEST</code> 默认勾选（仅生成配置、不编译固件）；<code>SOURCE</code> 默认是官方主线，Filogic 机型需手动改为 <code>VIKINGYFY/immortalwrt</code>。</div>
        <div class="step-item">
          <div class="step-number">1</div>
          <div class="step-body">
            <h4>打开手动编译工作流</h4>
            <p>前往 <a href="https://github.com/LianXia233/OpenWRT-CI/actions/workflows/WRT-BUILD.yml" target="_blank" rel="noopener noreferrer" class="spec-link">Actions → 手动编译固件 ↗</a>，点击右侧 <strong>Run workflow</strong>。</p>
          </div>
        </div>
        <div class="step-item">
          <div class="step-number">2</div>
          <div class="step-body">
            <h4>正确选择源码与模组模式</h4>
            <p>Filogic 机型（H5000M / AP3000M）的 <code>SOURCE</code> 选 <code>VIKINGYFY/immortalwrt</code>（<code>BRANCH</code> 留空自动取 <code>owrt</code>），X86 可用官方 <code>immortalwrt/immortalwrt</code>。<code>MT_MODE</code> 仅有 <code>MT5700</code> 与 <code>NONE</code> 两项：NetWiz-MT5700 与自用配置必须选 <code>MT5700</code>；母配置选 <code>NONE</code> 会生成 <code>BASE</code> 命名产物。</p>
          </div>
        </div>
        <div class="step-item">
          <div class="step-number">3</div>
          <div class="step-body">
            <h4>取消 TEST 预演并等待发布</h4>
            <p>取消勾选 <code>TEST</code> 后运行。编译完成会自动上传到对应归组的 Release（如 <code>NetWiz-YY.MM.DD</code>、<code>MT5700-YY.MM.DD</code>），模组段为纯 ASCII，同日同归组多机型汇聚到同一 Release。另外切勿直接手动运行默认参数下的 <code>Auto-Clean</code>（默认会清理非草稿 Release）。</p>
          </div>
        </div>
      `
    };
  }

  const TUTORIAL_DATA = getTutorialData();
  const TAB_ORDER = [
    'tab-sysupgrade',
    'tab-uboot',
    'tab-x86',
    'tab-ap3000m-fix',
    'tab-cloud-build'
  ];

  function renderTutorial(tabId) {
    const box = document.getElementById('tutorialContainer');
    if (!box || !TUTORIAL_DATA[tabId]) return;

    document.querySelectorAll('.tut-tab-btn').forEach(btn => {
      const isActive = btn.getAttribute('data-tab') === tabId;
      btn.classList.toggle('active', isActive);
      btn.setAttribute('aria-selected', isActive ? 'true' : 'false');
      btn.setAttribute('tabindex', isActive ? '0' : '-1');
      if (isActive) box.setAttribute('aria-labelledby', btn.id || '');
    });

    box.innerHTML = TUTORIAL_DATA[tabId];
  }

  let toastTimer = null;
  function showToast(msg) {
    const toast = document.getElementById('toast');
    if (!toast) return;
    toast.textContent = msg;
    toast.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => toast.classList.remove('show'), 2600);
  }

  function fallbackCopy(text, label) {
    const ta = document.createElement('textarea');
    ta.value = text;
    ta.setAttribute('readonly', '');
    ta.style.position = 'fixed';
    ta.style.opacity = '0';
    document.body.appendChild(ta);
    ta.select();
    try {
      document.execCommand('copy');
      showToast(`已复制${label}`);
    } catch {
      showToast('复制失败，请手动选中复制');
    }
    document.body.removeChild(ta);
  }

  function copyText(text, label = '内容') {
    if (!text) return;
    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText(text)
        .then(() => showToast(`已复制${label}`))
        .catch(() => fallbackCopy(text, label));
    } else {
      fallbackCopy(text, label);
    }
  }

  // Public helpers kept for backward compatibility with existing links or bookmarks.
  window.appCopy = copyText;
  window.appFilterByDevice = (device) => {
    selectedDevice = device || 'ALL';
    renderFirmwares();
    scrollToDownloads();
  };
  window.appFilterByVariant = (variant) => {
    selectedVariant = variant || 'ALL';
    renderFirmwares();
    scrollToDownloads();
  };
  window.appResetFilters = () => resetFilters(true);

  function saveAppearance() {
    writeStorage('localStorage', APPEARANCE_KEY, JSON.stringify({
      wallpaperUrl: window.currentWallpaperUrl || WALLPAPERS[0],
      mode: document.body.getAttribute('data-overlay') || 'standard',
      blur: Number(document.getElementById('blurSlider')?.value ?? 3),
      alpha: Number(document.getElementById('alphaSlider')?.value ?? 86)
    }));
  }

  function initWallpaperControls() {
    const toggleBtn = document.getElementById('wallpaperToggleBtn');
    const panel = document.getElementById('wallpaperPanel');
    const blurSlider = document.getElementById('blurSlider');
    const blurVal = document.getElementById('blurValLabel');
    const alphaSlider = document.getElementById('alphaSlider');
    const alphaVal = document.getElementById('alphaValLabel');
    const zenBtn = document.getElementById('zenModeBtn');
    const zenExitBtn = document.getElementById('zenExitBtn');
    const rootStyle = document.documentElement.style;

    const applyBlurAndAlpha = (blur, alpha) => {
      const b = Math.max(0, Math.min(16, Number(blur)));
      const a = Math.max(60, Math.min(98, Number(alpha)));
      rootStyle.setProperty('--wallpaper-blur', `${b}px`);
      rootStyle.setProperty('--card-alpha', (a / 100).toFixed(2));
      if (blurSlider) blurSlider.value = String(b);
      if (alphaSlider) alphaSlider.value = String(a);
      if (blurVal) blurVal.textContent = `${b}px`;
      if (alphaVal) alphaVal.textContent = `${a}%`;
    };

    const applyOverlayMode = (mode, customBlur, customAlpha, announce = false) => {
      const preset = OVERLAY_PRESETS[mode] || OVERLAY_PRESETS.standard;
      const resolvedMode = OVERLAY_PRESETS[mode] ? mode : 'standard';
      document.body.setAttribute('data-overlay', resolvedMode);
      applyBlurAndAlpha(
        customBlur != null ? customBlur : preset.blur,
        customAlpha != null ? customAlpha : preset.alpha
      );
      document.querySelectorAll('.wp-mode-btn').forEach(btn => {
        const active = btn.getAttribute('data-overlay-mode') === resolvedMode;
        btn.classList.toggle('active', active);
        btn.setAttribute('aria-pressed', active ? 'true' : 'false');
      });
      if (announce) {
        const names = { standard: '标准轻透白底', clear: '极简纯白高对比', vibrant: '沉浸壁纸透视' };
        showToast(`外观模式：${names[resolvedMode]}`);
      }
    };

    const applyWallpaperUrl = (url, announce = false) => {
      if (!url || !WALLPAPERS.includes(url)) return;
      window.currentWallpaperUrl = url;
      rootStyle.setProperty('--wallpaper-url', `url('${url}')`);
      document.querySelectorAll('.wp-thumb-btn').forEach(btn => {
        const idx = Number(btn.getAttribute('data-wp-index'));
        const active = WALLPAPERS[idx] === url;
        btn.classList.toggle('active', active);
        btn.setAttribute('aria-pressed', active ? 'true' : 'false');
      });
      if (announce) {
        const idx = WALLPAPERS.indexOf(url);
        showToast(`已切换至壁纸 ${idx + 1}`);
      }
    };

    // Restore saved appearance while preserving random wallpaper on first visit.
    try {
      const raw = localStorage.getItem(APPEARANCE_KEY);
      if (raw) {
        const saved = JSON.parse(raw);
        if (saved && typeof saved === 'object') {
          if (saved.wallpaperUrl) applyWallpaperUrl(saved.wallpaperUrl, false);
          applyOverlayMode(saved.mode || 'standard', saved.blur, saved.alpha, false);
        }
      } else {
        applyOverlayMode(document.body.getAttribute('data-overlay') || 'standard');
        applyWallpaperUrl(window.currentWallpaperUrl || WALLPAPERS[0], false);
      }
    } catch {
      applyOverlayMode('standard');
    }

    const setPanelOpen = (open) => {
      if (!panel || !toggleBtn) return;
      panel.classList.toggle('open', open);
      toggleBtn.setAttribute('aria-expanded', open ? 'true' : 'false');
    };

    if (toggleBtn && panel) {
      toggleBtn.addEventListener('click', e => {
        e.stopPropagation();
        setPanelOpen(!panel.classList.contains('open'));
      });
      document.addEventListener('click', e => {
        if (panel.classList.contains('open') && !panel.contains(e.target) && !toggleBtn.contains(e.target)) {
          setPanelOpen(false);
        }
      });
    }

    document.querySelectorAll('.wp-thumb-btn').forEach(btn => {
      btn.addEventListener('click', () => {
        const url = WALLPAPERS[Number(btn.getAttribute('data-wp-index'))];
        applyWallpaperUrl(url, true);
        saveAppearance();
      });
    });

    document.querySelectorAll('.wp-mode-btn').forEach(btn => {
      btn.addEventListener('click', () => {
        applyOverlayMode(btn.getAttribute('data-overlay-mode'), null, null, true);
        saveAppearance();
      });
    });

    if (blurSlider) {
      blurSlider.addEventListener('input', e => {
        applyBlurAndAlpha(e.target.value, alphaSlider ? alphaSlider.value : 86);
        saveAppearance();
      });
    }

    if (alphaSlider) {
      alphaSlider.addEventListener('input', e => {
        applyBlurAndAlpha(blurSlider ? blurSlider.value : 3, e.target.value);
        saveAppearance();
      });
    }

    const toggleZen = (enable) => {
      const next = typeof enable === 'boolean' ? enable : !document.body.classList.contains('zen-mode');
      document.body.classList.toggle('zen-mode', next);
      setPanelOpen(false);
      if (next) {
        showToast('已进入纯享壁纸模式，按 ESC 或点击下方按钮退出');
        if (zenExitBtn) zenExitBtn.focus({ preventScroll: true });
      } else if (toggleBtn) {
        toggleBtn.focus({ preventScroll: true });
      }
    };

    if (zenBtn) zenBtn.addEventListener('click', () => toggleZen(true));
    if (zenExitBtn) zenExitBtn.addEventListener('click', () => toggleZen(false));

    window.addEventListener('keydown', e => {
      if (e.key !== 'Escape') return;
      if (document.body.classList.contains('zen-mode')) {
        toggleZen(false);
      } else if (panel && panel.classList.contains('open')) {
        setPanelOpen(false);
        if (toggleBtn) toggleBtn.focus({ preventScroll: true });
      }
    });
  }

  function initMobileNav() {
    const mobileBtn = document.getElementById('mobileMenuBtn');
    const navLinks = document.getElementById('navLinks');
    if (!mobileBtn || !navLinks) return;

    const setMenuOpen = (open) => {
      navLinks.classList.toggle('open', open);
      mobileBtn.setAttribute('aria-expanded', open ? 'true' : 'false');
      mobileBtn.setAttribute('aria-label', open ? '收起导航菜单' : '展开导航菜单');
    };

    mobileBtn.addEventListener('click', e => {
      e.stopPropagation();
      setMenuOpen(!navLinks.classList.contains('open'));
    });

    navLinks.querySelectorAll('a').forEach(link => {
      link.addEventListener('click', () => setMenuOpen(false));
    });

    document.addEventListener('click', e => {
      if (navLinks.classList.contains('open') && !navLinks.contains(e.target) && !mobileBtn.contains(e.target)) {
        setMenuOpen(false);
      }
    });

    window.addEventListener('keydown', e => {
      if (e.key === 'Escape' && navLinks.classList.contains('open')) {
        setMenuOpen(false);
        mobileBtn.focus({ preventScroll: true });
      }
    });

    window.addEventListener('resize', () => {
      if (window.innerWidth > 960 && navLinks.classList.contains('open')) setMenuOpen(false);
    });
  }

  function initScrollEffects() {
    const progressBar = document.getElementById('readingProgress');
    const backToTopBtn = document.getElementById('backToTopBtn');
    let ticking = false;

    const updateOnScroll = () => {
      const doc = document.documentElement;
      const maxScroll = Math.max(1, doc.scrollHeight - window.innerHeight);
      const pct = Math.min(100, Math.max(0, (window.scrollY / maxScroll) * 100));
      if (progressBar) progressBar.style.width = `${pct.toFixed(2)}%`;
      if (backToTopBtn) backToTopBtn.classList.toggle('visible', window.scrollY > 600);
      ticking = false;
    };

    window.addEventListener('scroll', () => {
      if (!ticking) {
        window.requestAnimationFrame(updateOnScroll);
        ticking = true;
      }
    }, { passive: true });
    updateOnScroll();

    if (backToTopBtn) {
      backToTopBtn.addEventListener('click', () => {
        window.scrollTo({ top: 0, behavior: smoothScrollBehavior() });
      });
    }

    const navAnchors = document.querySelectorAll('[data-nav-section]');
    const setActiveNav = (sectionId) => {
      navAnchors.forEach(a => {
        const active = a.getAttribute('data-nav-section') === sectionId;
        a.classList.toggle('active', active);
        if (active) a.setAttribute('aria-current', 'location');
        else a.removeAttribute('aria-current');
      });
    };

    if ('IntersectionObserver' in window) {
      const observer = new IntersectionObserver(entries => {
        entries.forEach(entry => {
          if (entry.isIntersecting) setActiveNav(entry.target.id);
        });
      }, { rootMargin: '-20% 0px -65% 0px', threshold: 0 });

      ['downloads', 'devices', 'features', 'defaults', 'tutorials'].forEach(id => {
        const el = document.getElementById(id);
        if (el) observer.observe(el);
      });
    }

    navAnchors.forEach(a => {
      a.addEventListener('click', () => setActiveNav(a.getAttribute('data-nav-section')));
    });
  }

  function initDelegatedEvents() {
    document.addEventListener('click', e => {
      const target = e.target;
      if (!(target instanceof Element)) return;

      const copyBtn = target.closest('[data-copy]');
      if (copyBtn) {
        copyText(copyBtn.getAttribute('data-copy') || '', copyBtn.getAttribute('data-copy-label') || '内容');
        return;
      }

      const deviceLink = target.closest('[data-filter-device]');
      if (deviceLink) {
        e.preventDefault();
        window.appFilterByDevice(deviceLink.getAttribute('data-filter-device'));
        return;
      }

      const variantLink = target.closest('[data-filter-variant]');
      if (variantLink) {
        e.preventDefault();
        window.appFilterByVariant(variantLink.getAttribute('data-filter-variant'));
        return;
      }

      const actionEl = target.closest('[data-action]');
      if (actionEl) {
        const action = actionEl.getAttribute('data-action');
        if (action === 'reset-filters') {
          resetFilters(true);
          showToast('已重置全部筛选条件');
        } else if (action === 'copy-filename' || action === 'copy-link') {
          const id = actionEl.getAttribute('data-id');
          const item = currentFirmwares.find(f => f.id === id);
          if (!item) return;
          if (action === 'copy-filename') copyText(item.filename, '文件名');
          else copyText(item.isPreset ? RELEASES_URL : getAcceleratedUrl(item.downloadUrl), '下载链接');
        }
      }
    });
  }

  function initFilterControls() {
    document.querySelectorAll('.chip[data-filter-type]').forEach(chip => {
      chip.addEventListener('click', () => {
        const type = chip.getAttribute('data-filter-type');
        const val = chip.getAttribute('data-value');
        if (type === 'device') selectedDevice = val;
        if (type === 'variant') selectedVariant = val;
        if (type === 'format') selectedFormat = val;
        renderFirmwares();
      });
    });

    const searchInput = document.getElementById('searchInput');
    const clearBtn = document.getElementById('searchClearBtn');
    if (searchInput) {
      searchInput.addEventListener('input', e => {
        searchQuery = e.target.value.trim();
        renderFirmwares();
      });
    }
    if (clearBtn) {
      clearBtn.addEventListener('click', () => {
        searchQuery = '';
        if (searchInput) {
          searchInput.value = '';
          searchInput.focus();
        }
        renderFirmwares();
      });
    }

    const resetBtn = document.getElementById('resetFilterBtn');
    if (resetBtn) {
      resetBtn.addEventListener('click', () => {
        resetFilters(true);
        showToast('已重置全部筛选条件');
      });
    }

    const sortSelect = document.getElementById('sortSelect');
    if (sortSelect) {
      sortSelect.addEventListener('change', e => {
        sortMode = e.target.value === 'device' ? 'device' : 'latest';
        renderFirmwares();
      });
    }

    const proxySwitcher = document.getElementById('proxySwitcher');
    if (proxySwitcher) {
      proxySwitcher.querySelectorAll('.segment-btn').forEach(btn => {
        const active = btn.getAttribute('data-proxy') === currentProxy;
        btn.classList.toggle('active', active);
        btn.setAttribute('aria-pressed', active ? 'true' : 'false');
      });
      proxySwitcher.addEventListener('click', e => {
        const btn = e.target.closest('.segment-btn');
        if (!btn) return;
        const nextProxy = btn.getAttribute('data-proxy');
        if (!VALID_PROXIES.includes(nextProxy)) return;
        currentProxy = nextProxy;
        writeStorage('localStorage', PROXY_KEY, currentProxy);
        proxySwitcher.querySelectorAll('.segment-btn').forEach(el => {
          const active = el === btn;
          el.classList.toggle('active', active);
          el.setAttribute('aria-pressed', active ? 'true' : 'false');
        });
        showToast(`已切换加速源：${btn.textContent.trim()}`);
        renderFirmwares();
      });
    }

    const refreshBtn = document.getElementById('refreshBtn');
    if (refreshBtn) {
      refreshBtn.addEventListener('click', () => {
        if (isFetchingReleases) return;
        showToast('正在实时拉取最新固件...');
        fetchReleases(true);
      });
    }
  }

  function initTutorialTabs() {
    const tabs = Array.from(document.querySelectorAll('.tut-tab-btn'));
    tabs.forEach((btn, idx) => {
      btn.addEventListener('click', () => renderTutorial(btn.getAttribute('data-tab')));
      btn.addEventListener('keydown', e => {
        let nextIdx = null;
        if (e.key === 'ArrowRight') nextIdx = (idx + 1) % tabs.length;
        else if (e.key === 'ArrowLeft') nextIdx = (idx - 1 + tabs.length) % tabs.length;
        else if (e.key === 'Home') nextIdx = 0;
        else if (e.key === 'End') nextIdx = tabs.length - 1;
        if (nextIdx !== null) {
          e.preventDefault();
          const nextBtn = tabs[nextIdx];
          renderTutorial(nextBtn.getAttribute('data-tab'));
          nextBtn.focus();
        }
      });
    });
    if (TAB_ORDER.length) renderTutorial(TAB_ORDER[0]);
  }

  function init() {
    const cachedRestored = loadCachedReleases();
    if (cachedRestored) {
      const statusEl = document.getElementById('releaseStatusText');
      if (statusEl) statusEl.textContent = '已加载近期缓存，正在后台同步最新发布...';
    }

    initMobileNav();
    initWallpaperControls();
    initFilterControls();
    initTutorialTabs();
    initDelegatedEvents();
    initScrollEffects();
    renderFirmwares();
    fetchReleases(false);
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
