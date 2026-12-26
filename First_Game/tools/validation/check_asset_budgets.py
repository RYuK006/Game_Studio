#!/usr/bin/env python3
"""Check First_Game asset disk budgets and export_presets.cfg safety rules."""

from __future__ import annotations

import sys
from pathlib import Path

MAX_ASSETS_MB = 4096.0
MAX_SINGLE_IMAGE_BYTES = 16 * 1024 * 1024 # Warn/fail huge uncompressed PNGs > 16 MB
IMAGE_EXTS = {".png", ".jpg", ".jpeg", ".tga", ".bmp"}


def main() -> int:
    root = Path(__file__).resolve().parents[2]
    errors: list[str] = []

    assets_dir = root / "assets"
    total_bytes = 0
    if assets_dir.exists():
        for f in assets_dir.rglob("*"):
            if not f.is_file():
                continue
            sz = f.stat().st_size
            total_bytes += sz
            if f.suffix.lower() in IMAGE_EXTS and sz > MAX_SINGLE_IMAGE_BYTES:
                errors.append(f"IMAGE_TOO_LARGE ({sz // (1024*1024)} MB): {f.relative_to(root)}")

    total_mb = total_bytes / (1024.0 * 1024.0)
    if total_mb > MAX_ASSETS_MB:
        errors.append(f"ASSETS_OVER_VS_BUDGET: {total_mb:.1f} MB > {MAX_ASSETS_MB:.1f} MB")

    presets = root / "export_presets.cfg"
    if presets.exists():
        text = presets.read_text(encoding="utf-8")
        for required_excl in ("tests/*", "addons/gdUnit4/*", "tools/*"):
            if required_excl not in text:
                errors.append(f"EXPORT_MISSING_EXCLUDE: {required_excl}")
    else:
        errors.append("MISSING_EXPORT_PRESETS_CFG")

    if errors:
        for e in errors:
            print(e, file=sys.stderr)
        return 1
    print(f"BUDGET_OK assets_mb={total_mb:.2f}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
