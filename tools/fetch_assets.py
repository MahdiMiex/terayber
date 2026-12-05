#!/usr/bin/env python3
"""
Auto-fetch CC0 pixel-art asset packs for SECTOR ZERO from OpenGameArt,
extract any local archives dropped in assets/packs/, inspect all PNGs,
and generate assets/packs/manifest.json.
"""

from __future__ import annotations

import json
import os
import re
import struct
import sys
import urllib.error
import urllib.parse
import urllib.request
import zipfile
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
PACKS_DIR = ROOT_DIR / "assets" / "packs"
PBR_DIR = ROOT_DIR / "assets" / "textures_pbr"
PBR_EXTRACTED_DIR = PBR_DIR / "extracted"
MANIFEST_PATH = PACKS_DIR / "manifest.json"

SOURCES = [
    {
        "id": "warped_city",
        "url": "https://opengameart.org/content/warped-city",
        "dest": PACKS_DIR / "warped_city",
    },
    {
        "id": "cyberpunk_street",
        "url": "https://opengameart.org/content/cyberpunk-street-environment",
        "dest": PACKS_DIR / "cyberpunk_street",
    },
]

USER_AGENT = (
    "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36"
)


def read_png_dimensions(path: Path) -> tuple[int, int] | None:
    try:
        with path.open("rb") as f:
            header = f.read(24)
        if len(header) < 24 or header[:8] != b"\x89PNG\r\n\x1a\n":
            return None
        if header[12:16] != b"IHDR":
            return None
        width, height = struct.unpack(">II", header[16:24])
        return int(width), int(height)
    except OSError:
        return None


def detect_frame_count(path: Path, width: int, height: int) -> tuple[int, int, int]:
    """
    Estimate (frame_count, frame_width, frame_height) for horizontal sprite strips
    or single images.
    """
    lower = path.as_posix().lower()
    is_bg_or_env = any(
        token in lower
        for token in (
            "background",
            "skyline",
            "buildings",
            "far-buildings",
            "back-buildings",
            "foreground",
            "tileset",
            "props",
            "banner",
            "environment",
            "mockup",
            "preview",
            "vehicles",
        )
    )
    if is_bg_or_env or width <= height or height <= 0:
        return 1, width, height

    if width % height == 0:
        frames = width // height
        if 1 < frames <= 32:
            return frames, height, height

    # Common non-square sprite strip widths (e.g., 48px or 32px or 64px wide frames)
    for candidate_fw in (64, 48, 40, 32, 24, 16):
        if width > candidate_fw and width % candidate_fw == 0:
            frames = width // candidate_fw
            if 1 < frames <= 24 and 0.45 <= (candidate_fw / float(height)) <= 2.0:
                return frames, candidate_fw, height

    return 1, width, height


def has_pngs(directory: Path) -> bool:
    if not directory.is_dir():
        return False
    return any(p.suffix.lower() == ".png" for p in directory.rglob("*"))


def safe_extract_zip(zip_path: Path, dest_dir: Path, skip_exts: tuple[str, ...] = ()) -> int:
    dest_dir.mkdir(parents=True, exist_ok=True)
    extracted = 0
    with zipfile.ZipFile(zip_path, "r") as zf:
        for member in zf.infolist():
            if member.is_dir():
                continue
            rel_parts = [p for p in Path(member.filename).parts if p not in ("", ".", "..")]
            if not rel_parts:
                continue
            if rel_parts[0] == "__MACOSX" or rel_parts[-1].startswith("._"):
                continue
            lname = rel_parts[-1].lower()
            if skip_exts and (lname.endswith(skip_exts) or "normaldx" in lname):
                continue
            target = (dest_dir / Path(*rel_parts)).resolve()
            if not str(target).startswith(str(dest_dir.resolve())):
                continue
            target.parent.mkdir(parents=True, exist_ok=True)
            with zf.open(member, "r") as src, target.open("wb") as dst:
                dst.write(src.read())
            extracted += 1
    return extracted


def _dest_for_zip_name(zip_name: str) -> Path:
    lname = zip_name.lower()
    if "cyberpunk" in lname and "street" in lname:
        return PACKS_DIR / "cyberpunk_street"
    if "warped" in lname and "city" in lname:
        return PACKS_DIR / "warped_city"
    if "townspeople" in lname:
        return PACKS_DIR / "townspeople_cyberpunk"
    if "cyberpunk" in lname and "sprite" in lname:
        return PACKS_DIR / "cyberpunk_sprites"
    if "boss" in lname:
        return PACKS_DIR / "bosses"
    if "city" in lname and "enem" in lname:
        return PACKS_DIR / "city_enemies"
    if "antagonist" in lname or "sci-fi" in lname or "scifi" in lname:
        return PACKS_DIR / "scifi_antagonists"
    if "industrial" in lname:
        return PACKS_DIR / "industrial_zone"
    stem = re.sub(r"[^a-z0-9]+", "_", Path(zip_name).stem.lower()).strip("_")
    return PACKS_DIR / (stem or "custom_pack")


def _pbr_dest_for_zip_name(zip_name: str) -> Path:
    stem = Path(zip_name).stem
    base = stem.split("_")[0] if "_" in stem else stem
    return PBR_EXTRACTED_DIR / base


def extract_pbr_zips() -> int:
    count_zips = 0
    if not PBR_DIR.is_dir():
        return 0
    PBR_EXTRACTED_DIR.mkdir(parents=True, exist_ok=True)
    for zp in sorted(PBR_DIR.glob("*.zip")):
        count_zips += 1
        dest = _pbr_dest_for_zip_name(zp.name)
        print(f"[fetch_assets] Extracting PBR archive {zp.name} -> {dest.relative_to(ROOT_DIR)}")
        count = safe_extract_zip(zp, dest, skip_exts=(".blend", ".usdc", ".mtlx"))
        print(f"[fetch_assets] Extracted {count} files from {zp.name}")
    return count_zips


def extract_local_zips() -> bool:
    found_any = False
    for zp in sorted(PACKS_DIR.glob("*.zip")):
        found_any = True
        dest = _dest_for_zip_name(zp.name)
        print(f"[fetch_assets] Extracting local archive {zp.name} -> {dest.relative_to(ROOT_DIR)}")
        count = safe_extract_zip(zp, dest)
        print(f"[fetch_assets] Extracted {count} files from {zp.name}")
    return found_any


def fetch_url_bytes(url: str, timeout: int = 25) -> bytes:
    req = urllib.request.Request(
        url,
        headers={
            "User-Agent": USER_AGENT,
            "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
        },
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.read()


def find_oga_zip_urls(html_text: str) -> list[str]:
    patterns = [
        r'https?://[^\s"\'<>]*opengameart\.org/sites/default/files/[^\s"\'<>]+\.zip',
        r'/sites/default/files/[^\s"\'<>]+\.zip',
    ]
    urls: list[str] = []
    for pat in patterns:
        for match in re.findall(pat, html_text, flags=re.IGNORECASE):
            full = urllib.parse.urljoin("https://opengameart.org", match)
            if full not in urls:
                urls.append(full)
    return urls


def fetch_source(source: dict) -> bool:
    dest: Path = source["dest"]
    if has_pngs(dest):
        print(f"[fetch_assets] {source['id']} already has PNGs in {dest.relative_to(ROOT_DIR)}")
        return True

    print(f"[fetch_assets] Querying {source['url']} ...")
    try:
        html_bytes = fetch_url_bytes(source["url"])
    except (urllib.error.URLError, urllib.error.HTTPError, TimeoutError) as exc:
        print(f"[fetch_assets] Failed to fetch {source['url']}: {exc}")
        return False

    html_text = html_bytes.decode("utf-8", errors="replace")
    zip_urls = find_oga_zip_urls(html_text)
    if not zip_urls:
        print(f"[fetch_assets] No .zip attachments found under opengameart.org/sites/default/files/ on {source['url']}")
        return False

    any_ok = False
    for zip_url in zip_urls:
        filename = Path(urllib.parse.urlparse(zip_url).path).name or f"{source['id']}.zip"
        tmp_zip = PACKS_DIR / f".tmp_{source['id']}_{filename}"
        print(f"[fetch_assets] Downloading {zip_url} ...")
        try:
            data = fetch_url_bytes(zip_url, timeout=45)
            tmp_zip.write_bytes(data)
            count = safe_extract_zip(tmp_zip, dest)
            print(f"[fetch_assets] Extracted {count} files -> {dest.relative_to(ROOT_DIR)}")
            any_ok = any_ok or count > 0
        except (urllib.error.URLError, urllib.error.HTTPError, zipfile.BadZipFile, TimeoutError) as exc:
            print(f"[fetch_assets] Error downloading/extracting {zip_url}: {exc}")
        finally:
            if tmp_zip.exists():
                tmp_zip.unlink()

    return any_ok and has_pngs(dest)


def build_manifest() -> dict:
    packs_data: dict[str, list[dict]] = {}
    all_entries: list[dict] = []

    for pack_dir in sorted(p for p in PACKS_DIR.iterdir() if p.is_dir()):
        pack_id = pack_dir.name
        entries: list[dict] = []
        for png_path in sorted(pack_dir.rglob("*.png")):
            dims = read_png_dimensions(png_path)
            if dims is None:
                continue
            w, h = dims
            frames, fw, fh = detect_frame_count(png_path, w, h)
            rel_from_pack = png_path.relative_to(pack_dir).as_posix()
            res_path = "res://" + png_path.relative_to(ROOT_DIR).as_posix()
            entry = {
                "pack": pack_id,
                "file": rel_from_pack,
                "res_path": res_path,
                "width": w,
                "height": h,
                "frames": frames,
                "frame_width": fw,
                "frame_height": fh,
            }
            entries.append(entry)
            all_entries.append(entry)
            print(
                f"  [{pack_id}] {rel_from_pack:55s} {w:4d}x{h:<4d}  frames={frames} ({fw}x{fh})"
            )
        packs_data[pack_id] = entries

    manifest = {
        "total_pngs": len(all_entries),
        "packs": packs_data,
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"[fetch_assets] Wrote manifest ({len(all_entries)} PNGs) -> {MANIFEST_PATH.relative_to(ROOT_DIR)}")
    return manifest


def print_fallback_instructions() -> None:
    print(
        "\n[fetch_assets] Automated OpenGameArt download did not produce warped_city PNGs.\n"
        "Please download ONE archive manually:\n"
        "  'Warped City Assets Files.zip' from https://ansimuz.itch.io/warped-city\n"
        f"Drop it into: {PACKS_DIR}\n"
        "Then re-run: python3 tools/fetch_assets.py\n"
    )


def main() -> int:
    PACKS_DIR.mkdir(parents=True, exist_ok=True)

    # Extract any local .zip files already dropped in assets/packs/ and assets/textures_pbr/
    extract_local_zips()
    extract_pbr_zips()

    warped_dir = PACKS_DIR / "warped_city"
    if not has_pngs(warped_dir):
        ok_warped = fetch_source(SOURCES[0])
        ok_cyber = fetch_source(SOURCES[1])
        if not ok_warped and not has_pngs(warped_dir):
            print_fallback_instructions()
            return 1
        if not ok_cyber:
            print("[fetch_assets] Note: optional cyberpunk_street pack did not download; continuing with warped_city.")
    else:
        # Also ensure cyberpunk_street is checked if missing
        cyber_dir = PACKS_DIR / "cyberpunk_street"
        if not has_pngs(cyber_dir):
            fetch_source(SOURCES[1])

    print("[fetch_assets] Inspecting extracted PNG assets:")
    manifest = build_manifest()
    if manifest["total_pngs"] == 0:
        print_fallback_instructions()
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
