#!/usr/bin/env python3
"""Convert the Asbahani mushaf pages from PNG to lossless WebP.

The app ships 604 page images. WebP lossless (quality 100, method 4) keeps
every pixel identical to the source PNG while saving roughly 27% of the bytes.
Run this from the repo root whenever the source PNGs are regenerated:

    python3 tool/convert_asbahani_pages.py /path/to/source-pngs
    python3 tool/convert_asbahani_pages.py /path/to/source-pngs --output assets/quran_pages

Requires Pillow with WebP support (``pip install Pillow``). The output
directory is replaced in place: every ``NNN.webp`` is written and then the
matching ``NNN.png`` is removed. Set ``--keep-png`` to compare first.

Verification is exact: each decoded WebP is compared byte-for-byte against the
decoded PNG, and the command fails if any page differs.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:  # pragma: no cover - tooling guard
    sys.exit("Pillow is required: python3 -m pip install Pillow")

DEFAULT_OUTPUT = Path("assets/quran_pages")
SAVE_OPTIONS = {"lossless": True, "quality": 100, "method": 4, "exact": True}


def convert(source: Path, output: Path, keep_png: bool) -> int:
    pages = sorted(source.glob("*.png"), key=lambda p: int(p.stem))
    if not pages:
        sys.exit(f"no PNG pages found in {source}")

    output.mkdir(parents=True, exist_ok=True)
    saved = 0
    original_bytes = 0
    encoded_bytes = 0
    mismatches: list[str] = []

    for png in pages:
        webp = output / f"{png.stem}.webp"
        with Image.open(png) as image:
            rgb = image.convert("RGB")
        rgb.save(webp, format="WEBP", **SAVE_OPTIONS)

        with Image.open(webp) as encoded:
            if encoded.convert("RGB").tobytes() != rgb.tobytes():
                mismatches.append(png.name)

        original_bytes += png.stat().st_size
        encoded_bytes += webp.stat().st_size
        saved += 1
        if not keep_png:
            png.unlink()

    ratio = encoded_bytes / original_bytes if original_bytes else 0
    print(
        f"converted {saved} pages: {original_bytes:,} B -> {encoded_bytes:,} B "
        f"({ratio:.2%})"
    )
    if mismatches:
        print(f"pixel mismatches: {', '.join(mismatches)}", file=sys.stderr)
        return 1
    print("all pages are pixel-identical to their PNG source")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="directory with NNN.png pages")
    parser.add_argument(
        "--output",
        type=Path,
        default=DEFAULT_OUTPUT,
        help=f"output directory (default: {DEFAULT_OUTPUT})",
    )
    parser.add_argument(
        "--keep-png",
        action="store_true",
        help="leave the source PNGs in place",
    )
    args = parser.parse_args()
    return convert(args.source, args.output, args.keep_png)


if __name__ == "__main__":
    raise SystemExit(main())
