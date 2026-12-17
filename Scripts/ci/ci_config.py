#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY
"""CI 配置查询与校验工具：读取 .github/ci-config.json。

设计目的：把「构建矩阵 / 源码-分支映射 / 编译配置元数据 / 默认系统参数」从
工作流 YAML 中解耦，工作流只负责编排，配置数据只有 .github/ci-config.json
一个来源。命名规则仍唯一定义在 Scripts/ci/lib/naming.sh（本脚本只读取
config 的 variant 标签，不复制任何文件名 / Tag 推导逻辑）。

子命令：
  matrix --workflow <名称>          输出 GitHub Actions matrix JSON
  resolve --config <名> [--source <仓库>] [--branch <分支>] [--mt-mode <模式>]
                                   校验并解析单个手动构建目标（--format json|gha|env）
  list-configs [--manual]           逐行列出可用配置
  list-sources                      逐行列出源码仓库
  check                             校验 ci-config.json 与 Config/*.txt、
                                    WRT-BUILD.yml 选项、Config/DEFAULTS.txt 一致
  setting <键>                      输出 settings 中的值
"""

import argparse
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
CONFIG_PATH = ROOT / ".github" / "ci-config.json"
DEFAULTS_PATH = ROOT / "Config" / "DEFAULTS.txt"
WRT_BUILD_PATH = ROOT / ".github" / "workflows" / "WRT-BUILD.yml"

# Config/ 目录下不是编译配置的文件
CONFIG_META_FILES = {"DEFAULTS.txt", "GENERAL.txt", "MT5700.txt", "MT5700M.txt"}
# GitHub Actions workflow_dispatch 的 choice 选项仍须静态写在 WRT-BUILD.yml
# （平台限制），check 子命令负责保证它与 ci-config.json 不漂移。
REQUIRED_SETTINGS = (
    "runs_on",
    "theme",
    "timezone",
    "default_timezone",
    "default_zonename",
    "default_ntp_servers",
)
VALID_MT_MODES = ("", "MT5700", "MT5700M")


def fail(msg: str) -> "None":
    print(f"::error::{msg}", file=sys.stderr)
    sys.exit(1)


def load_config() -> dict:
    if not CONFIG_PATH.is_file():
        fail(f"未找到 CI 配置文件：{CONFIG_PATH}")
    try:
        data = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        fail(f"{CONFIG_PATH} 不是合法 JSON：{exc}")
    for key in ("settings", "sources", "configs"):
        if key not in data:
            fail(f"{CONFIG_PATH} 缺少顶层字段 {key}")
    return data


def branch_of(data: dict, source: str) -> str:
    entry = data["sources"].get(source)
    if entry is None:
        fail(f"未知源码仓库 {source!r}；可选：{', '.join(data['sources'])}")
    if isinstance(entry, dict):
        branch = entry.get("branch", "")
        if not branch:
            fail(f"{CONFIG_PATH} 中源码 {source!r} 缺少 branch")
        return branch
    return str(entry)


def find_config(data: dict, name: str) -> dict:
    for cfg in data["configs"]:
        if cfg["name"] == name:
            return cfg
    fail(
        f"未知编译配置 {name!r}；可选："
        + ", ".join(c["name"] for c in data["configs"] if c.get("manual", True))
    )
    return {}


def expected_variant(name: str) -> str:
    """与 Scripts/ci/lib/naming.sh 的归组约定保持一致（仅用于 check 校验）。"""
    if "NETMONITOR" in name:
        return "自用"
    if "NETWIZ" in name:
        return "NetWiz"
    if "FM350" in name:
        return "FM350"
    return ""


def cmd_matrix(data: dict, args: argparse.Namespace) -> None:
    settings = data["settings"]
    branch_map = {src: branch_of(data, src) for src in data["sources"]}
    include = []
    for cfg in data["configs"]:
        if args.workflow not in cfg.get("workflows", []):
            continue
        source = cfg["source"]
        include.append(
            {
                "CONFIG": cfg["name"],
                "SOURCE": source,
                "BRANCH": branch_map[source],
                "MT_MODE": cfg.get("mt_mode", ""),
                "VARIANT": cfg.get("variant", ""),
                "THEME": settings["theme"],
            }
        )
    if not include:
        fail(f"ci-config.json 中没有 workflow={args.workflow!r} 的构建目标")
    print(json.dumps({"include": include}, ensure_ascii=False, separators=(",", ":")))


def resolve_target(data: dict, args: argparse.Namespace) -> dict:
    cfg = find_config(data, args.config)
    if not cfg.get("manual", True):
        reason = cfg.get("disabled_reason", "该配置未开放手动编译")
        fail(f"配置 {cfg['name']} 当前不可手动编译：{reason}")
    source = args.source or cfg["source"]
    branch = args.branch or branch_of(data, source)
    if source not in data["sources"]:
        fail(f"未知源码仓库 {source!r}；可选：{', '.join(data['sources'])}")
    raw_mode = args.mt_mode
    mt_mode = "" if raw_mode == "NONE" else raw_mode
    if mt_mode == "MT5700M":
        fail("MT5700M 变体已暂时禁用（2026-10-07 起，原因：不稳定）")
    if mt_mode not in VALID_MT_MODES:
        fail(f"非法 MT 模式 {raw_mode!r}（仅允许 MT5700 / NONE）")
    allowed = cfg.get("allowed_mt_modes", VALID_MT_MODES)
    if mt_mode not in allowed:
        shown = " / ".join(m if m else "NONE" for m in allowed)
        fail(
            f"配置 {cfg['name']} 不支持 MT 模式 {mt_mode or 'NONE'}；"
            f"可选：{shown}"
        )
    settings = data["settings"]
    return {
        "config": cfg["name"],
        "source": source,
        "branch": branch,
        "mt_mode": mt_mode,
        "variant": cfg.get("variant", ""),
        "theme": settings["theme"],
        "repo": f"https://github.com/{source}.git",
    }


def cmd_resolve(data: dict, args: argparse.Namespace) -> None:
    r = resolve_target(data, args)
    if args.format == "json":
        print(json.dumps(r, ensure_ascii=False, separators=(",", ":")))
        return
    if args.format == "gha":
        for key in ("config", "source", "branch", "mt_mode", "variant", "theme", "repo"):
            value = r[key]
            if "\n" in value or "\r" in value:
                fail(f"解析结果字段 {key} 含换行符，拒绝写入 GITHUB_OUTPUT")
            print(f"{key}={value}")
        return
    if args.format == "env":
        # 写入 $GITHUB_ENV 的字面 KEY=VALUE。注意：这不是 shell 代码，禁止用 eval 执行；
        # 若值可能包含空格、括号或中文，调用方须逐行按首个 "=" 拆分后写入 GITHUB_ENV。
        values = {
            "WRT_CONFIG": r["config"],
            "WRT_SOURCE": r["source"],
            "WRT_BRANCH": r["branch"],
            "MT_MODE": r["mt_mode"],
            "WRT_VARIANT": r["variant"],
            "WRT_THEME": r["theme"],
            "WRT_REPO": r["repo"],
        }
        for key, value in values.items():
            value = "" if value is None else str(value)
            if "\n" in value or "\r" in value:
                fail(f"{key} 的值包含换行，无法写入 GITHUB_ENV")
            print(f"{key}={value}")
        return
    fail(f"不支持的输出格式：{args.format}")


def parse_defaults(path: pathlib.Path) -> dict:
    """按 Scripts/apply-build-settings.sh 的规则解析 KEY=VALUE（只读校验用）。"""
    values = {}
    for lineno, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if "=" not in line:
            fail(f"{path}:{lineno} 语法错误（期望 KEY=VALUE）：{raw}")
        key, rest = line.split("=", 1)
        key = key.strip()
        rest = rest.lstrip()
        if rest.startswith('"'):
            value = rest[1:].split('"', 1)[0]
        elif rest.startswith("'"):
            value = rest[1:].split("'", 1)[0]
        else:
            value = re.split(r"\s+#", rest, maxsplit=1)[0].rstrip()
        values[key] = value
    return values


def parse_choice_options(text: str, input_name: str) -> list:
    """从 workflow_dispatch inputs.<input_name>.options 中读取静态选项。"""
    lines = text.splitlines()
    start = None
    for i, line in enumerate(lines):
        if re.match(rf"^(\s*){re.escape(input_name)}:\s*$", line):
            start = i
            indent = len(line) - len(line.lstrip())
            break
    if start is None:
        fail(f"{WRT_BUILD_PATH} 中未找到 inputs.{input_name}")
    options_indent = None
    options = []
    for line in lines[start + 1 :]:
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        cur = len(line) - len(line.lstrip())
        if cur <= indent:
            break
        if stripped == "options:":
            options_indent = cur
            continue
        if options_indent is not None:
            if cur < options_indent:
                break
            if stripped.startswith("- "):
                item = stripped[2:].strip()
                if len(item) >= 2 and item[0] == item[-1] and item[0] in "'\"":
                    item = item[1:-1]
                options.append(item)
    if options_indent is None:
        fail(f"{WRT_BUILD_PATH} 中 inputs.{input_name} 缺少 options")
    return options


def cmd_check(data: dict, args: argparse.Namespace) -> None:
    errors = []
    settings = data["settings"]
    for key in REQUIRED_SETTINGS:
        if key not in settings:
            errors.append(f"settings 缺少键 {key}")
    if errors:
        fail("；".join(errors))

    # 源码映射（缺少 branch 时 branch_of 会直接 ::error:: 退出）
    for source in data["sources"]:
        branch_of(data, source)

    # 配置元数据
    names = []
    for cfg in data["configs"]:
        name = cfg.get("name", "")
        if not name:
            errors.append("存在缺少 name 的配置")
            continue
        if name in names:
            errors.append(f"配置名重复：{name}")
        names.append(name)
        if not (ROOT / "Config" / f"{name}.txt").is_file():
            errors.append(f"Config/{name}.txt 不存在（ci-config.json 中有 {name}）")
        if cfg.get("source") not in data["sources"]:
            errors.append(f"{name} 的 source 未知：{cfg.get('source')!r}")
        if cfg.get("mt_mode", "") not in VALID_MT_MODES:
            errors.append(f"{name} 的 mt_mode 非法：{cfg.get('mt_mode')!r}")
        allowed = cfg.get("allowed_mt_modes", VALID_MT_MODES)
        if cfg.get("mt_mode", "") not in allowed:
            errors.append(f"{name} 的自动 mt_mode 不在 allowed_mt_modes 内")
        for mode in allowed:
            if mode not in VALID_MT_MODES:
                errors.append(f"{name} 的 allowed_mt_modes 含非法值：{mode!r}")
        want_variant = expected_variant(name)
        if cfg.get("variant", "") != want_variant:
            errors.append(
                f"{name} 的 variant={cfg.get('variant', '')!r}，按命名归组约定应为 {want_variant!r}"
            )
        for wf in cfg.get("workflows", []):
            if not (ROOT / ".github" / "workflows" / f"{wf}.yml").is_file():
                errors.append(f"{name} 引用了不存在的工作流：{wf}")

    # 自动工作流：每个 *-AUTO.yml 都必须在 ci-config.json 里至少有一个配置
    assigned = set()
    for cfg in data["configs"]:
        assigned.update(cfg.get("workflows", []))
    for wf_file in sorted((ROOT / ".github" / "workflows").glob("*-AUTO.yml")):
        wf_name = wf_file.stem
        if wf_name not in assigned:
            errors.append(f"工作流 {wf_file.name} 在 ci-config.json 中没有分配任何配置")

    # Config/ 目录里每个编译配置都必须登记
    for cfg_file in sorted((ROOT / "Config").glob("*.txt")):
        if cfg_file.name in CONFIG_META_FILES:
            continue
        if cfg_file.stem not in names:
            errors.append(f"Config/{cfg_file.name} 未登记到 ci-config.json")

    # WRT-BUILD 的静态下拉项必须与配置来源一致（GHA choice 无法动态生成）
    if WRT_BUILD_PATH.is_file():
        build_text = WRT_BUILD_PATH.read_text(encoding="utf-8")
        manual_names = [c["name"] for c in data["configs"] if c.get("manual", True)]
        try:
            config_options = parse_choice_options(build_text, "CONFIG")
            source_options = parse_choice_options(build_text, "SOURCE")
        except SystemExit:
            errors.append("WRT-BUILD.yml 选项解析失败")
        else:
            if config_options != manual_names:
                errors.append(
                    "WRT-BUILD.yml 的 CONFIG 选项与 ci-config.json（manual=true）不一致：\n"
                    f"  YAML: {config_options}\n  JSON: {manual_names}"
                )
            if source_options != list(data["sources"].keys()):
                errors.append(
                    "WRT-BUILD.yml 的 SOURCE 选项与 ci-config.json 的 sources 不一致：\n"
                    f"  YAML: {source_options}\n  JSON: {list(data['sources'].keys())}"
                )
    else:
        errors.append("缺少 .github/workflows/WRT-BUILD.yml")

    # DEFAULTS.txt 与 settings 的默认系统参数保持一致
    if DEFAULTS_PATH.is_file():
        defaults = parse_defaults(DEFAULTS_PATH)
        want_ntp = " ".join(settings["default_ntp_servers"])
        if defaults.get("NTP_SERVERS") != want_ntp:
            errors.append(
                f"Config/DEFAULTS.txt 的 NTP_SERVERS={defaults.get('NTP_SERVERS')!r}，"
                f"应与 ci-config.json 一致为 {want_ntp!r}"
            )
        if defaults.get("TIMEZONE") != settings["default_timezone"]:
            errors.append(
                f"Config/DEFAULTS.txt 的 TIMEZONE={defaults.get('TIMEZONE')!r}，"
                f"应为 {settings['default_timezone']!r}"
            )
        if defaults.get("ZONENAME") != settings["default_zonename"]:
            errors.append(
                f"Config/DEFAULTS.txt 的 ZONENAME={defaults.get('ZONENAME')!r}，"
                f"应为 {settings['default_zonename']!r}"
            )
    else:
        errors.append("缺少 Config/DEFAULTS.txt")

    if errors:
        for err in errors:
            print(f"::error::{err}", file=sys.stderr)
        sys.exit(1)

    print(
        f"ci-config.json 校验通过：{len(data['configs'])} 个配置 / "
        f"{len(data['sources'])} 个源码 / "
        f"{len(assigned)} 个自动工作流，DEFAULTS 与 WRT-BUILD 选项一致"
    )


def cmd_setting(data: dict, args: argparse.Namespace) -> None:
    settings = data.get("settings", {})
    if args.key not in settings:
        fail(f"settings 中没有键 {args.key!r}")
    value = settings[args.key]
    if isinstance(value, (list, dict)):
        print(json.dumps(value, ensure_ascii=False, separators=(",", ":")))
    elif isinstance(value, bool):
        print("true" if value else "false")
    else:
        print(value)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)

    p_matrix = sub.add_parser("matrix")
    p_matrix.add_argument("--workflow", required=True)

    p_resolve = sub.add_parser("resolve")
    p_resolve.add_argument("--config", required=True)
    p_resolve.add_argument("--source", default="")
    p_resolve.add_argument("--branch", default="")
    p_resolve.add_argument("--mt-mode", default="")
    p_resolve.add_argument("--format", choices=("json", "gha", "env"), default="gha")

    p_list_configs = sub.add_parser("list-configs")
    p_list_configs.add_argument("--manual", action="store_true")

    sub.add_parser("list-sources")
    sub.add_parser("check")

    p_setting = sub.add_parser("setting")
    p_setting.add_argument("key")

    args = parser.parse_args()
    data = load_config()

    if args.command == "matrix":
        cmd_matrix(data, args)
    elif args.command == "resolve":
        cmd_resolve(data, args)
    elif args.command == "list-configs":
        for cfg in data["configs"]:
            if args.manual and not cfg.get("manual", True):
                continue
            print(cfg["name"])
    elif args.command == "list-sources":
        for source in data["sources"]:
            print(source)
    elif args.command == "check":
        cmd_check(data, args)
    elif args.command == "setting":
        cmd_setting(data, args)


if __name__ == "__main__":
    main()