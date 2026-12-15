#!/usr/bin/env python3
"""
Phase 11E Asset Generator — Sector 04 Western Outskirts ("The Last Harvest Fringe").
Deterministically generates crisp, filter_nearest pixel-art spritesheets & foliage cards:
  assets/sprites/outskirts/
    - homesteader_mara_idle.png      (4x 71x67, wide-brimmed woven sun-hat, dusty amber work-poncho, glowing lantern)
    - homesteader_mara_walk.png      (6x 71x67)
    - homesteader_mara_portrait.png  (32x32 crisp dialogue portrait)
    - outskirts_scout_idle.png       (4x 71x67, weathered rain-hood & amber signal-flare vest)
    - outskirts_scout_walk.png       (6x 71x67)
    - outskirts_scout_portrait.png   (32x32 crisp dialogue portrait)
    - wheat_stalk_0..3.png           (64x96 painterly golden wheat clusters for foreground & shoulder parallax)
    - wheat_field_row_0..2.png       (128x80 dense golden wheat waves for midground MultiMesh fields)
    - cypress_tree_0..1.png          (96x176 silhouetted sunlit cypress/oak trees)
    - sakura_sapling_0..1.png        (112x128 wild blooming sakura saplings bridging into Cloudhaven)

Uses Python stdlib only (zlib + struct + math + random).
"""

from __future__ import annotations

import math
import random
import struct
import zlib
from pathlib import Path
from typing import List, Tuple

ROOT_DIR = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT_DIR / "assets" / "sprites" / "outskirts"

RGBA = Tuple[int, int, int, int]
TRANSPARENT: RGBA = (0, 0, 0, 0)
OUTLINE: RGBA = (0x05, 0x09, 0x12, 255)


def hex_col(h: str, a: int = 255) -> RGBA:
    s = h.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def blend_rgba(dst: RGBA, src: RGBA) -> RGBA:
    if src[3] <= 0:
        return dst
    if src[3] >= 255 or dst[3] <= 0:
        return src
    sa = src[3] / 255.0
    da = dst[3] / 255.0
    oa = sa + da * (1.0 - sa)
    if oa <= 1e-5:
        return TRANSPARENT
    r = int(round((src[0] * sa + dst[0] * da * (1.0 - sa)) / oa))
    g = int(round((src[1] * sa + dst[1] * da * (1.0 - sa)) / oa))
    b = int(round((src[2] * sa + dst[2] * da * (1.0 - sa)) / oa))
    return (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)), int(round(oa * 255.0)))


class Canvas:
    def __init__(self, w: int, h: int) -> None:
        self.w = w
        self.h = h
        self.px: List[RGBA] = [TRANSPARENT] * (w * h)

    def get(self, x: int, y: int) -> RGBA:
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y * self.w + x]
        return TRANSPARENT

    def set(self, x: float, y: float, col: RGBA, alpha_blend: bool = False) -> None:
        ix = int(round(x))
        iy = int(round(y))
        if 0 <= ix < self.w and 0 <= iy < self.h and col[3] > 0:
            idx = iy * self.w + ix
            if alpha_blend and col[3] < 255:
                self.px[idx] = blend_rgba(self.px[idx], col)
            else:
                self.px[idx] = col

    def rect(self, x0: float, y0: float, x1: float, y1: float, col: RGBA, alpha_blend: bool = False) -> None:
        ix0 = max(0, int(round(min(x0, x1))))
        ix1 = min(self.w - 1, int(round(max(x0, x1))))
        iy0 = max(0, int(round(min(y0, y1))))
        iy1 = min(self.h - 1, int(round(max(y0, y1))))
        for y in range(iy0, iy1 + 1):
            for x in range(ix0, ix1 + 1):
                self.set(x, y, col, alpha_blend)

    def ellipse(self, cx: float, cy: float, rx: float, ry: float, col: RGBA, alpha_blend: bool = False) -> None:
        x0 = max(0, int(math.floor(cx - rx - 1)))
        x1 = min(self.w - 1, int(math.ceil(cx + rx + 1)))
        y0 = max(0, int(math.floor(cy - ry - 1)))
        y1 = min(self.h - 1, int(math.ceil(cy + ry + 1)))
        rxs = max(0.5, rx)
        rys = max(0.5, ry)
        for y in range(y0, y1 + 1):
            dy = (y - cy) / rys
            for x in range(x0, x1 + 1):
                dx = (x - cx) / rxs
                if dx * dx + dy * dy <= 1.0:
                    self.set(x, y, col, alpha_blend)

    def line(self, x0: float, y0: float, x1: float, y1: float, col: RGBA, thickness: float = 1.0) -> None:
        dist = math.hypot(x1 - x0, y1 - y0)
        steps = max(1, int(math.ceil(dist * 2.2)))
        r = max(0.0, (thickness - 1.0) * 0.5)
        ir = int(math.ceil(r))
        for i in range(steps + 1):
            t = i / steps
            px = x0 + (x1 - x0) * t
            py = y0 + (y1 - y0) * t
            if r <= 0.25:
                self.set(px, py, col)
            else:
                for dy in range(-ir, ir + 1):
                    for dx in range(-ir, ir + 1):
                        if dx * dx + dy * dy <= (r + 0.35) ** 2:
                            self.set(px + dx, py + dy, col)

    def add_outline(self, outline_col: RGBA = OUTLINE) -> None:
        src = list(self.px)
        for y in range(self.h):
            for x in range(self.w):
                if src[y * self.w + x][3] > 20:
                    continue
                hit = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h:
                        if src[ny * self.w + nx][3] >= 180:
                            hit = True
                            break
                if hit:
                    self.px[y * self.w + x] = outline_col

    def blit_from(self, other: "Canvas", dx: int, dy: int) -> None:
        for y in range(other.h):
            ty = dy + y
            if not (0 <= ty < self.h):
                continue
            for x in range(other.w):
                tx = dx + x
                if 0 <= tx < self.w:
                    col = other.px[y * other.w + x]
                    if col[3] > 0:
                        self.px[ty * self.w + tx] = col

    def save_png(self, path: Path) -> None:
        path.parent.mkdir(parents=True, exist_ok=True)
        raw = bytearray()
        for y in range(self.h):
            raw.append(0)
            off = y * self.w
            for x in range(self.w):
                r, g, b, a = self.px[off + x]
                raw.extend((r, g, b, a))

        def chunk(ctype: bytes, data: bytes) -> bytes:
            return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)

        ihdr = struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0)
        png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
        path.write_bytes(png)


def save_strip(frames: List[Canvas], path: Path) -> None:
    fw, fh = frames[0].w, frames[0].h
    strip = Canvas(fw * len(frames), fh)
    for i, f in enumerate(frames):
        strip.blit_from(f, i * fw, 0)
    strip.save_png(path)
    print(f"Generated {path.relative_to(ROOT_DIR)} ({strip.w}x{strip.h}, {len(frames)} frames)")


def draw_homesteader_mara_frame(phase: float, is_walk: bool) -> Canvas:
    """
    71x67 pixel-art sprite for Homesteader Mara:
    Wide-brimmed woven sun-hat, dusty amber work-poncho over denim trousers,
    leather satchel & warm brass oil-lantern held in leading hand. Feet grounded at y=65.
    """
    c = Canvas(71, 67)
    cx = 35.0
    foot_y = 65.0
    bob = -1.0 if (is_walk and math.sin(phase * 2.0) > 0.2) else (0.5 * math.sin(phase))
    stride = math.sin(phase) * 4.5 if is_walk else 0.0

    # Palette
    boot_dark = hex_col("#332218")
    boot_lit = hex_col("#543a28")
    pants_dark = hex_col("#323d4c")
    pants_mid = hex_col("#465669")
    poncho_dark = hex_col("#754322")
    poncho_mid = hex_col("#a86431")
    poncho_lit = hex_col("#d48d46")
    poncho_trim = hex_col("#ebd19d")
    scarf_col = hex_col("#7d2e24")
    skin_mid = hex_col("#d6a37c")
    skin_dark = hex_col("#aa7854")
    hair_col = hex_col("#3b261c")
    hat_dark = hex_col("#8a6532")
    hat_mid = hex_col("#ba8d48")
    hat_lit = hex_col("#e0b86b")
    hat_band = hex_col("#6e2920")
    lantern_frame = hex_col("#403125")
    lantern_glow = hex_col("#ffe594")
    lantern_core = hex_col("#fff8d4")
    lantern_halo = hex_col("#ffb84d", 110)

    # Legs & boots
    hip_y = 46.0 + bob
    l_foot_x = cx - 3.0 - stride
    r_foot_x = cx + 3.0 + stride
    c.line(cx - 2.5, hip_y, l_foot_x, foot_y - 3.0, pants_dark, 4.0)
    c.line(cx + 2.5, hip_y, r_foot_x, foot_y - 3.0, pants_mid, 4.0)
    # Boots
    c.rect(l_foot_x - 2.5, foot_y - 4.0, l_foot_x + 3.0, foot_y, boot_dark)
    c.rect(r_foot_x - 2.5, foot_y - 4.0, r_foot_x + 3.5, foot_y, boot_lit)
    c.rect(r_foot_x - 1.5, foot_y - 1.0, r_foot_x + 3.5, foot_y, boot_dark)

    # Back arm & satchel strap
    torso_top = 27.0 + bob
    c.line(cx - 6.0, torso_top + 4.0, cx - 9.0 - stride * 0.4, torso_top + 14.0, poncho_dark, 3.0)
    c.rect(cx - 10.5, torso_top + 13.0, cx - 5.5, torso_top + 20.0, boot_lit)
    c.rect(cx - 9.5, torso_top + 14.0, cx - 6.5, torso_top + 16.0, hat_mid)

    # Dusty amber work-poncho (flared woven silhouette with horizontal stripe trim)
    for dy in range(0, 21):
        t = dy / 20.0
        half_w = 5.5 + t * 5.8
        y = torso_top + dy
        x0 = cx - half_w
        x1 = cx + half_w
        c.line(x0, y, cx - 1.0, y, poncho_dark, 1.2)
        c.line(cx - 1.0, y, cx + half_w * 0.55, y, poncho_mid, 1.2)
        c.line(cx + half_w * 0.55, y, x1, y, poncho_lit, 1.2)
        if dy in (16, 17):
            c.line(x0 + 1.0, y, x1 - 1.0, y, poncho_trim, 1.0)
        elif dy == 18:
            c.line(x0 + 0.5, y, x1 - 0.5, y, scarf_col, 1.0)
    # Collar / kerchief
    c.ellipse(cx + 0.5, torso_top + 1.5, 5.2, 2.4, scarf_col)

    # Head & face
    head_y = 20.0 + bob
    c.ellipse(cx + 0.5, head_y + 1.0, 4.5, 5.0, skin_dark)
    c.ellipse(cx + 1.2, head_y + 0.5, 3.8, 4.4, skin_mid)
    # Braided dark hair tucked under hat
    c.rect(cx - 4.5, head_y - 1.0, cx - 1.8, head_y + 6.5, hair_col)
    c.set(cx + 2.8, head_y + 0.5, OUTLINE)  # Eye
    c.set(cx + 4.0, head_y + 2.2, skin_dark)

    # Wide-brimmed woven sun-hat (distinctive rural silhouette!)
    hat_y = head_y - 4.2
    c.ellipse(cx, hat_y + 1.2, 12.2, 2.5, hat_dark)
    c.ellipse(cx + 0.6, hat_y + 0.5, 11.4, 2.0, hat_mid)
    c.line(cx - 8.5, hat_y + 0.2, cx + 10.5, hat_y + 0.2, hat_lit, 1.2)
    # Hat crown
    c.ellipse(cx, hat_y - 2.4, 5.8, 3.4, hat_mid)
    c.ellipse(cx + 1.2, hat_y - 3.0, 4.2, 2.4, hat_lit)
    c.rect(cx - 5.4, hat_y - 1.0, cx + 5.4, hat_y + 0.2, hat_band)

    # Forward arm holding warm brass oil-lantern
    hand_x = cx + 9.5 + stride * 0.25
    hand_y = torso_top + 11.0 + math.sin(phase) * 0.6
    c.line(cx + 4.5, torso_top + 4.5, hand_x, hand_y, poncho_lit, 3.2)
    c.ellipse(hand_x, hand_y, 1.8, 1.8, skin_mid)

    # Lantern hanging from hand
    lan_x = hand_x + 1.5
    lan_y = hand_y + 5.5
    c.line(hand_x, hand_y + 1.0, lan_x, lan_y - 3.5, lantern_frame, 1.0)
    c.rect(lan_x - 2.4, lan_y - 3.5, lan_x + 2.4, lan_y - 2.2, lantern_frame)
    c.rect(lan_x - 2.0, lan_y - 2.2, lan_x + 2.0, lan_y + 2.4, lantern_glow)
    c.rect(lan_x - 1.0, lan_y - 1.2, lan_x + 1.0, lan_y + 1.4, lantern_core)
    c.rect(lan_x - 2.6, lan_y + 2.4, lan_x + 2.6, lan_y + 3.6, lantern_frame)

    c.add_outline()
    # Soft warm lantern aura outside outline
    c.ellipse(lan_x, lan_y, 4.2, 4.2, lantern_halo, alpha_blend=True)
    return c


def draw_outskirts_scout_frame(phase: float, is_walk: bool) -> Canvas:
    """
    71x67 pixel-art sprite for Gate Scout Hollis:
    Weathered slate-olive rain-hooded cloak, high-visibility amber signal-flare vest,
    utility belt & glowing amber signal baton at the hip. Feet grounded at y=65.
    """
    c = Canvas(71, 67)
    cx = 35.0
    foot_y = 65.0
    bob = -1.0 if (is_walk and math.sin(phase * 2.0) > 0.2) else (0.5 * math.sin(phase))
    stride = math.sin(phase) * 4.5 if is_walk else 0.0

    boot_dark = hex_col("#1b2028")
    boot_lit = hex_col("#2f3945")
    pants_dark = hex_col("#232c36")
    pants_mid = hex_col("#33404f")
    cloak_dark = hex_col("#223038")
    cloak_mid = hex_col("#334852")
    cloak_lit = hex_col("#4b6470")
    vest_dark = hex_col("#a65819")
    vest_mid = hex_col("#e08224")
    vest_lit = hex_col("#ffb547")
    vest_stripe = hex_col("#ffe599")
    skin_mid = hex_col("#cfa07e")
    skin_dark = hex_col("#9e7254")
    flare_glow = hex_col("#ff9438")
    flare_tip = hex_col("#fff2bd")

    # Legs & boots
    hip_y = 46.0 + bob
    l_foot_x = cx - 3.2 - stride
    r_foot_x = cx + 3.2 + stride
    c.line(cx - 2.5, hip_y, l_foot_x, foot_y - 3.0, pants_dark, 4.2)
    c.line(cx + 2.5, hip_y, r_foot_x, foot_y - 3.0, pants_mid, 4.2)
    c.rect(l_foot_x - 2.6, foot_y - 4.2, l_foot_x + 3.0, foot_y, boot_dark)
    c.rect(r_foot_x - 2.5, foot_y - 4.2, r_foot_x + 3.6, foot_y, boot_lit)

    # Long rain-cloak tail behind legs
    torso_top = 26.0 + bob
    for dy in range(0, 26):
        t = dy / 25.0
        y = torso_top + dy
        c.line(cx - 7.5 - t * 3.0, y, cx - 1.0, y, cloak_dark, 1.3)
        c.line(cx - 1.0, y, cx + 6.0 + t * 1.5, y, cloak_mid, 1.3)

    # High-vis amber signal-flare vest over chest
    c.rect(cx - 5.2, torso_top + 2.0, cx + 5.8, torso_top + 16.5, vest_dark)
    c.rect(cx - 3.5, torso_top + 2.0, cx + 5.5, torso_top + 16.0, vest_mid)
    c.rect(cx + 1.0, torso_top + 2.5, cx + 5.0, torso_top + 15.5, vest_lit)
    # Reflective chest bands
    c.rect(cx - 4.8, torso_top + 7.0, cx + 5.4, torso_top + 8.3, vest_stripe)
    c.rect(cx - 4.8, torso_top + 12.2, cx + 5.4, torso_top + 13.4, vest_stripe)
    # Utility belt
    c.rect(cx - 5.8, torso_top + 16.5, cx + 6.0, torso_top + 19.0, boot_dark)
    c.rect(cx + 1.0, torso_top + 16.8, cx + 3.2, torso_top + 18.6, vest_stripe)

    # Weathered rain-hood & shadowed watchman face
    head_y = 20.0 + bob
    c.ellipse(cx - 0.5, head_y - 0.8, 7.6, 7.4, cloak_dark)
    c.ellipse(cx, head_y - 1.5, 6.8, 6.6, cloak_mid)
    c.line(cx - 5.5, head_y - 6.2, cx + 5.0, head_y - 5.8, cloak_lit, 1.6)
    # Face opening inside hood
    c.ellipse(cx + 1.8, head_y + 0.2, 3.6, 4.0, skin_dark)
    c.ellipse(cx + 2.4, head_y, 2.8, 3.4, skin_mid)
    c.set(cx + 3.5, head_y - 0.4, OUTLINE)  # Eye
    # Mask/scarf across lower face
    c.rect(cx - 0.5, head_y + 1.8, cx + 5.0, head_y + 4.4, cloak_dark)

    # Forward arm holding glowing amber signal flare baton
    hand_x = cx + 8.5 + stride * 0.3
    hand_y = torso_top + 11.5
    c.line(cx + 4.0, torso_top + 4.5, hand_x, hand_y, cloak_lit, 3.2)
    c.ellipse(hand_x, hand_y, 1.8, 1.8, boot_lit)
    c.line(hand_x, hand_y, hand_x + 3.8, hand_y - 6.5, boot_dark, 2.0)
    c.line(hand_x + 2.2, hand_y - 3.8, hand_x + 4.2, hand_y - 7.2, flare_glow, 2.2)
    c.ellipse(hand_x + 4.4, hand_y - 7.8, 1.6, 1.6, flare_tip)

    c.add_outline()
    c.ellipse(hand_x + 4.4, hand_y - 7.8, 4.0, 4.0, hex_col("#ffa43b", 95), alpha_blend=True)
    return c


def make_portrait(frame: Canvas, crop_x: int, crop_y: int) -> Canvas:
    p = Canvas(32, 32)
    bg = hex_col("#1b1714")
    p.rect(0, 0, 31, 31, bg)
    for y in range(32):
        for x in range(32):
            col = frame.get(crop_x + x, crop_y + y)
            if col[3] > 20:
                p.set(x, y, col)
    return p


def make_wheat_stalk_card(variant_idx: int) -> Canvas:
    """
    64x96 crisp pixel-art golden wheat cluster with curved stalks, slender leaves,
    and heavy drooping golden grain ears. Bright neutral-warm albedo so
    outskirts_wheat_sway.gdshader tints base->mid->tip cleanly.
    """
    w, h = 64, 96
    c = Canvas(w, h)
    rng = random.Random(11500 + variant_idx * 137)

    col_stem_dark = (158, 138, 102, 255)
    col_stem_mid = (204, 182, 136, 255)
    col_ear_mid = (232, 206, 146, 255)
    col_ear_lit = (252, 238, 192, 255)
    col_leaf = (182, 165, 118, 255)

    stalk_count = rng.randint(9, 13)
    base_y = float(h - 1)

    for si in range(stalk_count):
        bx = 10.0 + (si / max(1, stalk_count - 1)) * 44.0 + rng.uniform(-3.0, 3.0)
        sh = rng.uniform(52.0, 86.0)
        lean = rng.uniform(-11.0, 12.0) + (2.5 if bx > 32.0 else -2.5)
        droop = rng.uniform(3.5, 8.5) * (1.0 if lean >= 0 else -1.0)

        # Draw curved wheat stalk
        steps = int(sh * 1.4)
        tip_x, tip_y = bx, base_y - sh
        for k in range(steps + 1):
            t = k / max(1, steps)
            px = bx + lean * (t ** 1.35) + droop * (t ** 2.6)
            py = base_y - sh * t + abs(droop) * 0.25 * (t ** 3.2)
            col = col_stem_dark if t < 0.38 else col_stem_mid
            c.set(px, py, col)
            if t < 0.42:
                c.set(px + 1.0, py, col_stem_dark)
            if k == steps:
                tip_x, tip_y = px, py

        # 1-2 narrow arching grass leaves partway up stalk
        for _ in range(rng.randint(1, 2)):
            lt = rng.uniform(0.22, 0.58)
            lx0 = bx + lean * (lt ** 1.35)
            ly0 = base_y - sh * lt
            ldir = -1.0 if rng.random() < 0.5 else 1.0
            llen = rng.uniform(8.0, 15.0)
            for lk in range(10):
                ft = lk / 9.0
                c.set(lx0 + ldir * llen * ft, ly0 - 4.0 * ft + 6.5 * (ft ** 2), col_leaf)

        # Heavy golden wheat ear (segmented seed head + crisp awns/whiskers)
        ear_dir = 1.0 if (lean + droop) >= 0 else -1.0
        ear_len = rng.uniform(11.0, 17.0)
        for ek in range(0, int(ear_len), 2):
            et = ek / max(1.0, ear_len)
            ex = tip_x - ear_dir * (ek * 0.34)
            ey = tip_y + ek * 0.92
            rad_x = 1.6 if 0.15 < et < 0.85 else 1.1
            c.ellipse(ex, ey, rad_x, 1.4, col_ear_mid)
            c.set(ex + 0.6, ey - 0.6, col_ear_lit)
            # Fine golden whisker awns
            if ek % 4 == 0:
                c.line(ex, ey, ex + ear_dir * rng.uniform(1.5, 4.0), ey - rng.uniform(3.0, 6.0), col_ear_lit, 1.0)

    return c


def make_wheat_field_row(variant_idx: int) -> Canvas:
    """
    128x80 dense rolling wheat-field ribbon card for midground MultiMesh terraced rows.
    """
    w, h = 128, 80
    c = Canvas(w, h)
    rng = random.Random(12900 + variant_idx * 173)

    col_base = (144, 124, 92, 255)
    col_mid = (198, 174, 126, 255)
    col_ear = (234, 208, 148, 255)
    col_tip = (252, 238, 190, 255)

    # Dense lower straw body with broken natural bottom/edges
    for x in range(4, w - 4):
        edge_env = math.sin(((x - 4) / (w - 8)) * math.pi)
        max_h = (22.0 + 34.0 * (edge_env ** 0.45)) + rng.uniform(-5.0, 7.0)
        lean = rng.uniform(-4.0, 6.0)
        steps = int(max_h)
        for k in range(steps):
            t = k / max(1, steps)
            px = x + lean * (t ** 1.6)
            py = (h - 1) - k
            if t < 0.35:
                c.set(px, py, col_base)
            elif t < 0.78:
                c.set(px, py, col_mid)
            else:
                c.set(px, py, col_ear)

    # Prominent golden wheat heads across the crest of the row
    for _ in range(46):
        bx = rng.uniform(10.0, w - 10.0)
        edge_env = math.sin(((bx - 6.0) / (w - 12.0)) * math.pi)
        sh = rng.uniform(44.0, 72.0) * (0.55 + 0.45 * edge_env)
        lean = rng.uniform(-6.0, 9.0)
        tx = bx + lean
        ty = (h - 1) - sh
        c.line(bx, h - 1, tx, ty, col_mid, 1.2)
        for ek in range(0, 10, 2):
            c.ellipse(tx - ek * 0.22, ty + ek * 0.85, 1.5, 1.3, col_ear)
            c.set(tx - ek * 0.22 + 0.5, ty + ek * 0.85 - 0.5, col_tip)
        c.line(tx, ty, tx + rng.uniform(-2.0, 3.5), ty - rng.uniform(3.5, 6.5), col_tip, 1.0)

    return c


def make_cypress_tree(variant_idx: int) -> Canvas:
    """
    96x176 tall slender sunlit Mediterranean/valley cypress silhouette card
    for Sub-Zone B/C golden horizon accents.
    """
    w, h = 96, 176
    c = Canvas(w, h)
    rng = random.Random(14200 + variant_idx * 91)

    trunk_col = (128, 104, 84, 255)
    deep_col = (122, 134, 114, 255)
    mid_col = (164, 174, 144, 255)
    rim_col = (232, 214, 168, 255)

    cx = w * 0.5 + rng.uniform(-2.0, 2.0)
    # Trunk base
    c.line(cx, h - 2, cx + rng.uniform(-2.0, 2.0), h - 38, trunk_col, 6.0)

    # Flame-shaped slender cypress canopy
    top_y = 12.0 + rng.uniform(0.0, 8.0)
    bot_y = h - 26.0
    for y in range(int(top_y), int(bot_y), 3):
        t = max(0.0, min(1.0, (y - top_y) / max(1.0, bot_y - top_y)))
        # Tapered flame profile: pointed crown, gently bulging middle, pinched base
        profile = math.sin(math.pow(t, 0.72) * math.pi)
        half_w = 3.0 + profile * (21.0 if variant_idx == 0 else 25.0)
        for _ in range(5):
            ox = cx + rng.uniform(-half_w, half_w)
            oy = y + rng.uniform(-2.5, 2.5)
            rx = rng.uniform(3.2, 6.2) * (0.45 + 0.55 * profile)
            ry = rng.uniform(3.8, 7.2)
            c.ellipse(ox, oy + 1.0, rx, ry, deep_col)
            c.ellipse(ox - 1.0, oy - 0.5, rx * 0.76, ry * 0.78, mid_col)
            if ox > cx - half_w * 0.15 and rng.random() < 0.55:
                c.ellipse(ox + rx * 0.35, oy - ry * 0.3, rx * 0.45, ry * 0.42, rim_col)

    # Pointed spire tip
    c.line(cx, top_y - 6.0, cx, top_y + 10.0, mid_col, 2.4)
    c.set(cx + 1.0, top_y - 5.0, rim_col)
    return c


def make_sakura_sapling(variant_idx: int) -> Canvas:
    """
    112x128 wild blooming golden-hour sakura sapling card for Sub-Zone C
    bridging visually into Cloudhaven Sky-Citadel.
    """
    w, h = 112, 128
    c = Canvas(w, h)
    rng = random.Random(15500 + variant_idx * 73)

    bark_dark = hex_col("#4d3228")
    bark_lit = hex_col("#754d3c")
    petal_deep = hex_col("#cc7288")
    petal_mid = hex_col("#f0a8b8")
    petal_lit = hex_col("#ffe0d6")
    gold_rim = hex_col("#ffd88a")

    cx = w * 0.5
    # Crooked trunk + 3 graceful boughs
    c.line(cx, h - 2, cx - 3.0, h - 46, bark_dark, 5.5)
    c.line(cx - 1.0, h - 2, cx - 4.0, h - 46, bark_lit, 2.0)

    branches = [
        (cx - 3.0, h - 44, cx - 30.0, h - 78),
        (cx - 2.0, h - 46, cx + 28.0, h - 82),
        (cx - 3.0, h - 44, cx + (4.0 if variant_idx == 0 else -6.0), h - 96),
    ]
    for x0, y0, x1, y1 in branches:
        c.line(x0, y0, x1, y1, bark_dark, 3.0)
        for k in range(14):
            t = rng.uniform(0.35, 1.15)
            bx = x0 + (x1 - x0) * t + rng.uniform(-14.0, 14.0)
            by = y0 + (y1 - y0) * t + rng.uniform(-11.0, 11.0)
            rx = rng.uniform(5.5, 11.5)
            ry = rng.uniform(4.2, 8.2)
            c.ellipse(bx, by + 1.5, rx, ry, petal_deep)
            c.ellipse(bx + 0.8, by, rx * 0.82, ry * 0.78, petal_mid)
            if rng.random() < 0.72:
                c.ellipse(bx + 2.0, by - 1.5, rx * 0.50, ry * 0.45, petal_lit)
            if rng.random() < 0.35:
                c.ellipse(bx + 2.5, by - 2.2, rx * 0.30, ry * 0.28, gold_rim)

    return c


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Homesteader Mara (idle 4f, walk 6f, portrait 32x32)
    mara_idle = [draw_homesteader_mara_frame(i * math.tau / 4.0, False) for i in range(4)]
    mara_walk = [draw_homesteader_mara_frame(i * math.tau / 6.0, True) for i in range(6)]
    save_strip(mara_idle, OUT_DIR / "homesteader_mara_idle.png")
    save_strip(mara_walk, OUT_DIR / "homesteader_mara_walk.png")
    mara_port = make_portrait(mara_idle[0], 19, 8)
    mara_port.save_png(OUT_DIR / "homesteader_mara_portrait.png")
    print("Generated assets/sprites/outskirts/homesteader_mara_portrait.png (32x32)")

    # 2. Gate Scout Hollis (idle 4f, walk 6f, portrait 32x32)
    scout_idle = [draw_outskirts_scout_frame(i * math.tau / 4.0, False) for i in range(4)]
    scout_walk = [draw_outskirts_scout_frame(i * math.tau / 6.0, True) for i in range(6)]
    save_strip(scout_idle, OUT_DIR / "outskirts_scout_idle.png")
    save_strip(scout_walk, OUT_DIR / "outskirts_scout_walk.png")
    scout_port = make_portrait(scout_idle[0], 19, 9)
    scout_port.save_png(OUT_DIR / "outskirts_scout_portrait.png")
    print("Generated assets/sprites/outskirts/outskirts_scout_portrait.png (32x32)")

    # 3. Golden Wheat Stalks (4 variants), Wheat Field Rows (3 variants), Cypress (2), Sakura Sapling (2)
    for i in range(4):
        w_card = make_wheat_stalk_card(i)
        p = OUT_DIR / f"wheat_stalk_{i}.png"
        w_card.save_png(p)
        print(f"Generated {p.relative_to(ROOT_DIR)} ({w_card.w}x{w_card.h})")

    for i in range(3):
        row = make_wheat_field_row(i)
        p = OUT_DIR / f"wheat_field_row_{i}.png"
        row.save_png(p)
        print(f"Generated {p.relative_to(ROOT_DIR)} ({row.w}x{row.h})")

    for i in range(2):
        cyp = make_cypress_tree(i)
        p = OUT_DIR / f"cypress_tree_{i}.png"
        cyp.save_png(p)
        print(f"Generated {p.relative_to(ROOT_DIR)} ({cyp.w}x{cyp.h})")

        sak = make_sakura_sapling(i)
        ps = OUT_DIR / f"sakura_sapling_{i}.png"
        sak.save_png(ps)
        print(f"Generated {ps.relative_to(ROOT_DIR)} ({sak.w}x{sak.h})")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
