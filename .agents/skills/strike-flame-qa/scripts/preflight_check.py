#!/usr/bin/env python3
"""Sub-second static preflight linter and optional Godot smoke runner for Strike Flame."""

from __future__ import annotations

import argparse
import pathlib
import re
import shutil
import subprocess
import sys

VARIANT_PATTERNS = (
    re.compile(r"^\s*var\s+\w+\s*:=\s*[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*\.(?:get|get_meta)\("),
    re.compile(r"^\s*var\s+\w+\s*:=\s*JSON\.parse_string\("),
    re.compile(r"^\s*var\s+\w+\s*:=\s*[A-Za-z_]\w*\[\s*[\"']"),
)
ASSET_EXTS = {".glb", ".png", ".jpg", ".jpeg", ".wav", ".ogg", ".ttf", ".otf", ".svg"}
ASSETS_LIMIT_MB = 75.0
GODOT_DEFAULT = "/home/antigravity/.local/godot/godot"


def find_repo_root() -> pathlib.Path:
    candidate = pathlib.Path(__file__).resolve()
    for parent in candidate.parents:
        if (parent / "project.godot").exists():
            return parent
    try:
        out = subprocess.check_output(
            ["git", "rev-parse", "--show-toplevel"],
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
        if out:
            return pathlib.Path(out)
    except Exception:
        pass
    return pathlib.Path.cwd()


def check_gd_files(root: pathlib.Path, errors: list[str]) -> int:
    gd_files: list[pathlib.Path] = []
    for folder in ("scripts", "tests"):
        base = root / folder
        if base.is_dir():
            gd_files.extend(sorted(base.rglob("*.gd")))

    for gd in gd_files:
        rel = gd.relative_to(root)
        lines = gd.read_text(encoding="utf-8", errors="replace").splitlines()
        for idx, line in enumerate(lines, 1):
            code = line.split("#", 1)[0]
            if not code.strip():
                continue
            if " as " not in code:
                for pat in VARIANT_PATTERNS:
                    if pat.search(code):
                        errors.append(f"VARIANT_INFER {rel}:{idx}: {line.strip()}")
                        break
            if ".icon" in code and "=" in code and ("assets/ui/cards" in code or "load_card" in code):
                if re.search(r"\.icon\s*=", code):
                    errors.append(f"CARD_ON_ICON {rel}:{idx}: {line.strip()}")
    return len(gd_files)


def check_assets(root: pathlib.Path, errors: list[str], warnings: list[str]) -> float:
    assets_dir = root / "assets"
    if not assets_dir.is_dir():
        errors.append("MISSING_ASSETS_DIR: assets/")
        return 0.0

    total_bytes = 0
    for f in sorted(assets_dir.rglob("*")):
        if not f.is_file():
            continue
        total_bytes += f.stat().st_size
        rel = f.relative_to(root)
        if f.suffix.lower() in ASSET_EXTS:
            if not pathlib.Path(str(f) + ".import").exists():
                errors.append(f"MISSING_IMPORT {rel}")
        elif f.name.endswith(".import"):
            src = pathlib.Path(str(f)[:-len(".import")])
            if not src.exists():
                warnings.append(f"ORPHAN_IMPORT {rel}")

    size_mb = total_bytes / (1024.0 * 1024.0)
    if size_mb > ASSETS_LIMIT_MB:
        errors.append(f"ASSETS_OVER_BUDGET: {size_mb:.1f}MB > {ASSETS_LIMIT_MB:.1f}MB")
    return size_mb


def read_export_version(root: pathlib.Path) -> str:
    cfg = root / "export_presets.cfg"
    if not cfg.is_file():
        return "unknown"
    text = cfg.read_text(encoding="utf-8", errors="replace")
    m_code = re.search(r"^version/code=(\d+)\s*$", text, re.MULTILINE)
    m_name = re.search(r'^version/name="([^"]+)"\s*$', text, re.MULTILINE)
    name = m_name.group(1) if m_name else "?"
    code = m_code.group(1) if m_code else "?"
    return f"{name}({code})"


def run_smoke(root: pathlib.Path, errors: list[str]) -> str | None:
    godot_bin = GODOT_DEFAULT if pathlib.Path(GODOT_DEFAULT).is_file() else shutil.which("godot")
    if not godot_bin:
        errors.append("SMOKE_MISSING_GODOT: godot binary not found")
        return None
    proc = subprocess.run(
        [godot_bin, "--headless", "--path", str(root), "--script", "res://tests/smoke_test.gd"],
        capture_output=True,
        text=True,
        timeout=60,
    )
    combined = (proc.stdout or "") + "\n" + (proc.stderr or "")
    smoke_line: str | None = None
    for line in combined.splitlines():
        if "SMOKE_OK:" in line:
            smoke_line = line.strip()
            break
    if proc.returncode != 0 or not smoke_line:
        tail = "\n".join(combined.strip().splitlines()[-15:])
        errors.append(f"SMOKE_FAILED (exit={proc.returncode}):\n{tail}")
        return None
    return smoke_line


def main() -> int:
    parser = argparse.ArgumentParser(description="Strike Flame static preflight & optional smoke check.")
    parser.add_argument("--smoke", action="store_true", help="Also run headless tests/smoke_test.gd.")
    args = parser.parse_args()

    root = find_repo_root()
    errors: list[str] = []
    warnings: list[str] = []

    gd_count = check_gd_files(root, errors)
    if (root / "docs" / "ASSET_POLICY.md").exists():
        errors.append("FORBIDDEN_FILE: docs/ASSET_POLICY.md must not be recreated")
    assets_mb = check_assets(root, errors, warnings)
    version = read_export_version(root)
    smoke_line: str | None = run_smoke(root, errors) if args.smoke else None

    if warnings:
        for w in warnings[:15]:
            print(f"WARN: {w}")
        if len(warnings) > 15:
            print(f"WARN: ... ({len(warnings) - 15} more)")

    if errors:
        for e in errors[:30]:
            print(f"FAIL: {e}", file=sys.stderr)
        if len(errors) > 30:
            print(f"FAIL: ... ({len(errors) - 30} more)", file=sys.stderr)
        return 1

    print(
        f"PREFLIGHT_OK: gd={gd_count} assets={assets_mb:.1f}MB/{ASSETS_LIMIT_MB:.0f}MB "
        f"version={version} warnings={len(warnings)}"
    )
    if smoke_line:
        print(smoke_line)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
