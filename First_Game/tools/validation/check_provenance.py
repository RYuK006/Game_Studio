#!/usr/bin/env python3
"""Validate First_Game/assets/ provenance against docs/asset-provenance.tsv.

Stdlib-only (runs on Python 3.11–3.14). Blocks known banned repo origins and
trademark terms from entering Vespera Port release builds.
"""

from __future__ import annotations

import csv
import sys
from pathlib import Path

BANNED_MARKERS = (
    "motionbricks/assets/motions",
    "safe-hair",
    "nano banana",
    "stocking tears",
    "unreal-engine.txt",
    "skyline_badge",
    "gtr_emblem",
)

IGNORED_NAMES = {".gitkeep", ".DS_Store", "Thumbs.db"}


def load_ledger_paths(ledger_path: Path) -> set[str]:
    entries: set[str] = set()
    with ledger_path.open("r", encoding="utf-8", newline="") as handle:
        reader = csv.DictReader(handle, delimiter="\t")
        for row in reader:
            path_val = (row.get("path") or "").strip().replace("\\", "/")
            if path_val:
                entries.add(path_val)
    return entries


def check_paths(project_root: Path, asset_rel_paths: list[str]) -> list[str]:
    ledger_path = project_root / "docs" / "asset-provenance.tsv"
    if not ledger_path.exists():
        return [f"MISSING ledger file: {ledger_path}"]
    known = load_ledger_paths(ledger_path)
    errors: list[str] = []
    for rel in asset_rel_paths:
        norm = rel.replace("\\", "/")
        lower = norm.lower()
        for marker in BANNED_MARKERS:
            if marker in lower:
                errors.append(f"BANNED_ORIGIN ({marker}): {norm}")
        if norm not in known:
            errors.append(f"UNTRACKED_ASSET (missing in asset-provenance.tsv): {norm}")
    return errors


def main(argv: list[str]) -> int:
    project_root = Path(__file__).resolve().parents[2]
    if "--selftest" in argv:
        errs = check_paths(
            project_root,
            ["assets/art/characters/SAFE-Hair_test.glb", "assets/art/untracked.png"],
        )
        ok = any("BANNED_ORIGIN" in e for e in errs) and any("UNTRACKED_ASSET" in e for e in errs)
        print(f"SELFTEST={'PASS' if ok else 'FAIL'} findings={len(errs)}")
        return 0 if ok else 1

    assets_dir = project_root / "assets"
    discovered: list[str] = []
    if assets_dir.exists():
        for file_path in assets_dir.rglob("*"):
            if file_path.is_file() and file_path.name not in IGNORED_NAMES and file_path.suffix not in {".import", ".uid"}:
                discovered.append(str(file_path.relative_to(project_root)).replace("\\", "/"))

    errors = check_paths(project_root, sorted(discovered))
    if errors:
        for err in errors:
            print(err, file=sys.stderr)
        return 1
    print(f"PROVENANCE_OK assets_checked={len(discovered)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
