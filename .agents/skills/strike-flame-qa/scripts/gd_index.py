#!/usr/bin/env python3
"""Zero-token GDScript symbol indexer and line-range lookup for Strike Flame."""

from __future__ import annotations

import argparse
import pathlib
import re
import subprocess
import sys

DECL_RE = re.compile(r"^(class_name|signal|enum|const|(?:static\s+)?func)\s+([A-Za-z_]\w*)")
FUNC_RE = re.compile(r"^(?:static\s+)?func\s+([A-Za-z_]\w*)")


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


def collect_gd_files(root: pathlib.Path) -> list[pathlib.Path]:
    files: list[pathlib.Path] = []
    for folder in ("scripts", "tests"):
        base = root / folder
        if base.is_dir():
            files.extend(sorted(base.rglob("*.gd")))
    return files


def parse_symbols(path: pathlib.Path, include_consts: bool = False) -> list[tuple[int, int, str, str]]:
    """Return list of (start_line, end_line, name, signature) for top-level declarations."""
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    raw: list[tuple[int, str, str, bool]] = []
    for idx, line in enumerate(lines, 1):
        if line[:1] in (" ", "\t", "#", ""):
            continue
        m = DECL_RE.match(line)
        if not m:
            continue
        kind = m.group(1)
        name = m.group(2)
        if kind == "const" and not include_consts:
            continue
        is_func = bool(FUNC_RE.match(line))
        raw.append((idx, name, line.strip(), is_func))

    symbols: list[tuple[int, int, str, str]] = []
    total_lines = len(lines)
    for i, (start, name, sig, is_func) in enumerate(raw):
        if not is_func:
            symbols.append((start, start, name, sig))
            continue
        end = total_lines
        for j in range(i + 1, len(raw)):
            if raw[j][3]:
                end = raw[j][0] - 1
                break
        while end > start and not lines[end - 1].strip():
            end -= 1
        symbols.append((start, end, name, sig))
    return symbols


def cmd_file(root: pathlib.Path, target: str, include_consts: bool) -> int:
    path = pathlib.Path(target)
    if not path.is_absolute():
        path = root / target
    if not path.is_file():
        print(f"ERROR: file not found: {target}", file=sys.stderr)
        return 1
    rel = path.relative_to(root) if path.is_relative_to(root) else path
    line_count = len(path.read_text(encoding="utf-8", errors="replace").splitlines())
    print(f"{rel} ({line_count}L)")
    for start, end, _name, sig in parse_symbols(path, include_consts=include_consts):
        rng = f"L{start}-{end}" if end > start else f"L{start}"
        print(f"  {rng:<11} {sig}")
    return 0


def cmd_find(root: pathlib.Path, query: str, limit: int, include_consts: bool) -> int:
    q_low = query.lower()
    hits: list[str] = []
    for gd in collect_gd_files(root):
        rel = gd.relative_to(root)
        for start, end, name, sig in parse_symbols(gd, include_consts=include_consts):
            if q_low in name.lower() or q_low in sig.lower():
                rng = f"L{start}-{end}" if end > start else f"L{start}"
                hits.append(f"{rel}:{rng}  {sig}")
    if not hits:
        print(f"NO_MATCH: {query}")
        return 0
    for line in hits[:limit]:
        print(line)
    if len(hits) > limit:
        print(f"... ({len(hits) - limit} more truncated, use --limit)")
    return 0


def cmd_summary(root: pathlib.Path) -> int:
    rows: list[tuple[int, pathlib.Path]] = []
    for gd in collect_gd_files(root):
        count = len(gd.read_text(encoding="utf-8", errors="replace").splitlines())
        rows.append((count, gd.relative_to(root)))
    rows.sort(key=lambda item: (-item[0], str(item[1])))
    for count, rel in rows:
        tag = " [SLICE]" if count > 250 else ""
        print(f"{count:5d}L  {rel}{tag}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Zero-token GDScript symbol/line-range indexer.")
    parser.add_argument("file", nargs="?", help="Path to a .gd file to outline.")
    parser.add_argument("--find", dest="query", help="Find symbol declarations across scripts/ and tests/.")
    parser.add_argument("--summary", action="store_true", help="List .gd line counts sorted descending.")
    parser.add_argument("--consts", action="store_true", help="Include top-level const declarations.")
    parser.add_argument("--limit", type=int, default=40, help="Max results for --find (default: 40).")
    args = parser.parse_args()

    root = find_repo_root()
    if args.summary:
        return cmd_summary(root)
    if args.query:
        return cmd_find(root, args.query, args.limit, args.consts)
    if args.file:
        return cmd_file(root, args.file, args.consts)
    parser.print_help(sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
