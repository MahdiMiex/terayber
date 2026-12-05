#!/usr/bin/env python3
"""
Acquire authentic open-source retro pixel-art / cyberpunk fonts into assets/fonts/
for SECTOR ZERO, with deterministic fallback if offline.
"""

from __future__ import annotations

import shutil
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
FONTS_DIR = ROOT_DIR / "assets" / "fonts"

USER_AGENT = (
    "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36"
)

FONT_SOURCES = [
    {
        "filename": "Silkscreen-Regular.ttf",
        "urls": [
            "https://github.com/google/fonts/raw/main/ofl/silkscreen/Silkscreen-Regular.ttf",
            "https://cdn.jsdelivr.net/gh/google/fonts@main/ofl/silkscreen/Silkscreen-Regular.ttf",
        ],
    },
    {
        "filename": "Silkscreen-Bold.ttf",
        "urls": [
            "https://github.com/google/fonts/raw/main/ofl/silkscreen/Silkscreen-Bold.ttf",
            "https://cdn.jsdelivr.net/gh/google/fonts@main/ofl/silkscreen/Silkscreen-Bold.ttf",
        ],
    },
    {
        "filename": "VT323-Regular.ttf",
        "urls": [
            "https://github.com/google/fonts/raw/main/ofl/vt323/VT323-Regular.ttf",
            "https://cdn.jsdelivr.net/gh/google/fonts@main/ofl/vt323/VT323-Regular.ttf",
        ],
    },
    {
        "filename": "ChakraPetch-SemiBold.ttf",
        "urls": [
            "https://github.com/google/fonts/raw/main/ofl/chakrapetch/ChakraPetch-SemiBold.ttf",
            "https://cdn.jsdelivr.net/gh/google/fonts@main/ofl/chakrapetch/ChakraPetch-SemiBold.ttf",
        ],
    },
]

FALLBACK_MONO_PATHS = [
    Path("/usr/share/fonts/TTF/DejaVuSansMono-Bold.ttf"),
    Path("/usr/share/fonts/TTF/DejaVuSansMono.ttf"),
    Path("/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"),
    Path("/usr/share/fonts/liberation/LiberationMono-Regular.ttf"),
]


def is_valid_ttf(data: bytes) -> bool:
    if len(data) < 256:
        return False
    sig = data[:4]
    return sig in (b"\x00\x01\x00\x00", b"OTTO", b"true", b"ttcf")


def fetch_font(entry: dict) -> bool:
    dest = FONTS_DIR / entry["filename"]
    if dest.exists() and is_valid_ttf(dest.read_bytes()):
        print(f"[fetch_fonts] Cached: {dest.relative_to(ROOT_DIR)} ({dest.stat().st_size} bytes)")
        return True

    for url in entry["urls"]:
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=20) as resp:
                data = resp.read()
            if is_valid_ttf(data):
                dest.write_bytes(data)
                print(f"[fetch_fonts] Downloaded {entry['filename']} from {url} ({len(data)} bytes)")
                return True
            print(f"[fetch_fonts] Invalid TTF header from {url}")
        except (urllib.error.URLError, urllib.error.HTTPError, TimeoutError, OSError) as exc:
            print(f"[fetch_fonts] Failed {url}: {exc}")

    # Offline fallback
    for fb in FALLBACK_MONO_PATHS:
        if fb.exists():
            shutil.copy2(fb, dest)
            print(f"[fetch_fonts] Offline fallback copied {fb} -> {dest.relative_to(ROOT_DIR)}")
            return True

    return False


def main() -> int:
    FONTS_DIR.mkdir(parents=True, exist_ok=True)
    ok_count = 0
    for entry in FONT_SOURCES:
        if fetch_font(entry):
            ok_count += 1
    if ok_count == 0:
        print("[fetch_fonts] ERROR: Could not obtain any font files.")
        return 1
    print(f"[fetch_fonts] Ready: {ok_count}/{len(FONT_SOURCES)} fonts in {FONTS_DIR.relative_to(ROOT_DIR)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
