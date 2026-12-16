#!/usr/bin/env python3
"""
Phase 9B Asset Generator — Distinct Faction Identities (District 07 & Syndicate Spire).
Deterministically generates crisp, richly shaded pixel-art spritesheets matching
Player3D's pixel density, silhouette readability, 1px #050912 outlines, grounded
feet baseline (y=65 on 71x67 humanoids), and ZERO solid-cream hurt blobs.

Outputs:
  assets/sprites/factions/d07/
    - d07_marauder_{idle,walk,attack,attack_heavy,hurt,stunned,death}.png   (71x67)
    - d07_industrial_drone_{idle,walk,attack,hurt,stunned,death}.png        (56x56)
    - d07_npc_mechanic_{idle,walk}.png                                      (71x67)
    - d07_npc_ramen_chef_{idle,walk}.png                                    (71x67)
    - d07_npc_scavenger_{idle,walk}.png                                     (71x67)
    - d07_npc_commuter_mask_{idle,walk}.png                                 (71x67)

  assets/sprites/factions/spire/
    - spire_specops_{idle,walk,attack,attack_heavy,hurt,stunned,death}.png  (71x67)
    - spire_sentry_drone_{idle,walk,attack,hurt,stunned,death}.png          (56x56)
    - spire_npc_scientist_{idle,walk}.png                                   (71x67)
    - spire_npc_hazmat_{idle,walk}.png                                      (71x67)
    - spire_npc_tech_officer_{idle,walk}.png                                (71x67)

Uses Python stdlib only (zlib + struct + math).
"""

from __future__ import annotations

import math
import struct
import sys
import zlib
from pathlib import Path
from typing import List, Tuple

ROOT_DIR = Path(__file__).resolve().parent.parent
OUT_ROOT = ROOT_DIR / "assets" / "sprites" / "factions"
D07_DIR = OUT_ROOT / "d07"
SPIRE_DIR = OUT_ROOT / "spire"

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

    def poly(self, pts: List[Tuple[float, float]], col: RGBA) -> None:
        if len(pts) < 3:
            return
        min_y = max(0, int(math.floor(min(p[1] for p in pts))))
        max_y = min(self.h - 1, int(math.ceil(max(p[1] for p in pts))))
        for y in range(min_y, max_y + 1):
            fy = y + 0.5
            xs: List[float] = []
            n = len(pts)
            for i in range(n):
                x1, y1 = pts[i]
                x2, y2 = pts[(i + 1) % n]
                if (y1 <= fy < y2) or (y2 <= fy < y1):
                    xs.append(x1 + (fy - y1) * (x2 - x1) / (y2 - y1))
            xs.sort()
            for j in range(0, len(xs) - 1, 2):
                for x in range(max(0, int(math.floor(xs[j]))), min(self.w - 1, int(math.ceil(xs[j + 1]))) + 1):
                    self.set(x, y, col)

    def apply_outline(self, outline_col: RGBA = OUTLINE) -> None:
        src = self.px[:]
        for y in range(self.h):
            for x in range(self.w):
                if src[y * self.w + x][3] == 0:
                    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < self.w and 0 <= ny < self.h:
                            if src[ny * self.w + nx][3] > 0:
                                self.px[y * self.w + x] = outline_col
                                break

    def clamp_feet_to_baseline(self, baseline_y: int = 65) -> None:
        max_y = -1
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y * self.w + x][3] > 0:
                    max_y = y
        if 0 <= max_y < baseline_y:
            shift = baseline_y - max_y
            new_px = [TRANSPARENT] * (self.w * self.h)
            for y in range(self.h):
                ny = y + shift
                if 0 <= ny < self.h:
                    new_px[ny * self.w:(ny + 1) * self.w] = self.px[y * self.w:(y + 1) * self.w]
            self.px = new_px


def save_png_raw(path: Path, w: int, h: int, px: List[RGBA]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        off = y * w
        for x in range(w):
            r, g, b, a = px[off + x]
            raw.extend((r, g, b, a))

    def chunk(ctype: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", zlib.crc32(ctype + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def save_strip(path: Path, frames: List[Canvas]) -> None:
    if not frames:
        return
    fw = frames[0].w
    fh = frames[0].h
    tw = fw * len(frames)
    out: List[RGBA] = [TRANSPARENT] * (tw * fh)
    for idx, fr in enumerate(frames):
        ox = idx * fw
        for y in range(fh):
            src_off = y * fw
            dst_off = y * tw + ox
            out[dst_off:dst_off + fw] = fr.px[src_off:src_off + fw]
    save_png_raw(path, tw, fh, out)


# ==============================================================================
# 1. DISTRICT 07 — HIGHWAY SCRAP-MARAUDER ENFORCER (71x67)
# ==============================================================================
def draw_d07_marauder_frame(anim: str, fi: int, total: int) -> Canvas:
    """
    71x67 Highway Scrap-Marauder Enforcer:
    Welded rust-orange & hazard-yellow scrap shoulder armor, charcoal utility jacket,
    industrial gas-mask / welder visor with glowing amber eye-slit, and a heavy
    crackling shock-cleaver / crowbar.
    """
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau

    # Palette (cohesive gritty industrial-amber & rusted-teal shading matching Player3D & Kairo)
    rust_dk = hex_col("#6e2e19")
    rust_mid = hex_col("#c25228")
    rust_hi = hex_col("#eb7a3e")
    hazard_y = hex_col("#f0b832")
    hazard_dk = hex_col("#a67318")
    jacket_dk = hex_col("#1a262e")
    jacket_mid = hex_col("#2a3e4a")
    jacket_hi = hex_col("#446273")
    pants_dk = hex_col("#171e26")
    pants_mid = hex_col("#263240")
    boot_col = hex_col("#141920")
    metal_dk = hex_col("#3a4854")
    metal_hi = hex_col("#9cb0c2")
    visor_amber = hex_col("#ffbe36")
    visor_hot = hex_col("#fff4b8")
    spark_c = hex_col("#ffc247")
    spark_hot = hex_col("#fff6cc")
    arc_blue = hex_col("#6ef5ff")

    if anim == "death":
        fall = min(1.0, t * 1.25)
        cx = 34
        by = int(round(47 + fall * 14))
        # Collapsing marauder torso & scrap pauldron on ground
        c.ellipse(cx - 2, by, 14, 6, jacket_dk)
        c.rect(cx - 10, by - 5, cx + 6, by + 2, jacket_mid)
        c.ellipse(cx - 6, by - 4, 5, 4, rust_mid)
        c.line(cx - 9, by - 4, cx - 3, by - 4, hazard_y, 1.4)
        # Welder helmet rolling forward
        c.ellipse(cx + 9, by - 2, 5.2, 4.4, metal_dk)
        c.rect(cx + 10, by - 3, cx + 13, by - 2, hazard_dk)
        # Dropped shock-cleaver nearby
        c.line(cx - 16, by + 3, cx + 12, by + 4, metal_hi, 2.0)
        if t < 0.65:
            c.set(cx + 9, by + 2, spark_c)
            c.set(cx + 11, by + 5, spark_hot)
        c.apply_outline(OUTLINE)
        c.clamp_feet_to_baseline(65)
        return c

    bob = int(round(math.sin(phase) * (1.4 if anim == "walk" else 0.7)))
    stride = math.sin(phase) * (5.2 if anim == "walk" else 0.0)
    lean = 0
    if anim in ("attack", "attack_heavy"):
        lean = -2 if t < 0.38 else int(round(math.sin(t * math.pi) * 6.0))
    elif anim == "hurt":
        lean = -4 if fi == 0 else -2
        bob += 1
    elif anim == "stunned":
        lean = -2 + (1 if fi % 2 == 0 else -1)
        bob += 3

    cx = 33 + lean

    # Heavy oil-stained utility cargo pants & steel-toe work boots (baseline y=65)
    l_fx = cx - 5 + stride
    r_fx = cx + 5 - stride
    l_lift = max(0.0, -math.cos(phase) * 2.2) if anim == "walk" else 0.0
    r_lift = max(0.0, math.cos(phase) * 2.2) if anim == "walk" else 0.0
    for fx, lift, is_front in ((l_fx, l_lift, False), (r_fx, r_lift, True)):
        pcol = pants_mid if is_front else pants_dk
        hip_x = cx + (2 if is_front else -3)
        fy = 64 - lift
        c.poly([(hip_x - 3, 41 + bob), (hip_x + 3, 41 + bob), (fx + 3, fy - 4), (fx - 3, fy - 4)], pcol)
        # Rust knee-pad on front leg
        if is_front:
            c.rect(fx - 2, 50 + bob // 2, fx + 3, 54 + bob // 2, rust_mid)
            c.set(fx, 51 + bob // 2, rust_hi)
        # Heavy steel-toe boot
        c.rect(fx - 3, fy - 5, fx + 3, fy - 1, boot_col)
        c.rect(fx - 3, fy - 2, fx + 5, fy, boot_col)
        c.rect(fx + 2, fy - 2, fx + 4, fy - 1, metal_dk)

    # Back arm gripping utility strap
    c.poly([
        (cx - 7, 27 + bob),
        (cx - 12 - stride * 0.4, 38 + bob),
        (cx - 8 - stride * 0.4, 40 + bob),
        (cx - 4, 32 + bob),
    ], jacket_dk)

    # Charcoal utility jacket torso + welded scrap chest plate & hazard stripes
    c.poly([
        (cx - 8, 24 + bob),
        (cx + 8, 24 + bob),
        (cx + 8, 42 + bob),
        (cx - 8, 42 + bob),
    ], jacket_mid)
    c.rect(cx - 7, 25 + bob, cx - 2, 40 + bob, jacket_hi)
    c.rect(cx + 3, 25 + bob, cx + 7, 40 + bob, jacket_dk)
    # Bolted rust-orange scrap chest vest + diagonal hazard bandolier
    c.rect(cx - 6, 26 + bob, cx + 6, 36 + bob, rust_dk)
    c.rect(cx - 5, 27 + bob, cx + 3, 34 + bob, rust_mid)
    c.line(cx - 5, 27 + bob, cx + 5, 35 + bob, hazard_y, 2.0)
    c.set(cx - 3, 29 + bob, jacket_dk)
    c.set(cx + 1, 32 + bob, jacket_dk)
    # Heavy utility tool belt with amber buckle
    c.rect(cx - 8, 38 + bob, cx + 8, 41 + bob, boot_col)
    c.rect(cx - 2, 38 + bob, cx + 3, 41 + bob, hazard_y)
    c.rect(cx - 7, 39 + bob, cx - 4, 42 + bob, metal_dk)

    # Massive asymmetric welded rust-orange & hazard-yellow scrap shoulder pauldrons!
    # Left (rear) spiked highway-plate pauldron
    c.poly([
        (cx - 13, 24 + bob),
        (cx - 5, 21 + bob),
        (cx - 4, 32 + bob),
        (cx - 13, 31 + bob),
    ], rust_mid)
    c.rect(cx - 12, 23 + bob, cx - 6, 26 + bob, hazard_y)
    c.line(cx - 11, 24 + bob, cx - 9, 26 + bob, jacket_dk, 1.0)
    c.line(cx - 8, 24 + bob, cx - 6, 26 + bob, jacket_dk, 1.0)
    c.rect(cx - 11, 21 + bob, cx - 9, 22 + bob, metal_hi)  # welded bolt/spike
    # Right (front) reinforced rust-plate pauldron
    c.poly([
        (cx + 4, 22 + bob),
        (cx + 12, 24 + bob),
        (cx + 12, 31 + bob),
        (cx + 4, 32 + bob),
    ], rust_hi)
    c.rect(cx + 5, 27 + bob, cx + 11, 30 + bob, rust_dk)
    c.line(cx + 5, 25 + bob, cx + 11, 25 + bob, hazard_y, 1.4)

    # Industrial Gas-Mask / Welder Visor Helmet (y=11..24)
    hy = 16 + bob
    # Padded collar & breather hose
    c.rect(cx - 4, 21 + bob, cx + 4, 24 + bob, jacket_dk)
    # Welder hood / scrap helmet shell
    c.ellipse(cx, hy, 6.2, 6.0, metal_dk)
    c.ellipse(cx - 1.2, hy - 1.8, 4.2, 3.2, jacket_hi)
    # Welded rust visor brow plate + hazard trim
    c.rect(cx - 3, hy - 5, cx + 6, hy - 2, rust_mid)
    c.line(cx - 2, hy - 4, cx + 5, hy - 4, hazard_y, 1.0)
    # Dark industrial welder mask face & twin canister respirator
    c.rect(cx - 1, hy - 2, cx + 6, hy + 5, hex_col("#14181f"))
    c.ellipse(cx + 4, hy + 4, 2.4, 2.2, metal_dk)
    c.set(cx + 5, hy + 4, hazard_dk)
    # Glowing amber welder eye-slit!
    slit_col = visor_hot if anim in ("attack", "attack_heavy") else visor_amber
    if anim == "stunned" and fi % 2 == 1:
        slit_col = hazard_dk
    c.rect(cx + 1, hy - 1, cx + 6, hy + 1, slit_col)
    if anim != "stunned":
        c.set(cx + 4, hy, visor_hot)

    # Front Arm & Heavy Crackling Shock-Cleaver / Crowbar!
    if anim in ("attack", "attack_heavy"):
        hilt_x, hilt_y = cx + 9, 30 + bob
        c.line(cx + 6, 27 + bob, hilt_x, hilt_y, jacket_hi, 3.0)
        if t < 0.42:
            # High overhead windup with heavy cleaver cocked back
            tip_x, tip_y = hilt_x - 8, hilt_y - 20
            c.line(hilt_x, hilt_y, tip_x, tip_y, metal_dk, 3.0)
            # Cleaver blade head
            c.poly([
                (tip_x - 3, tip_y + 2),
                (tip_x + 5, tip_y - 3),
                (tip_x + 7, tip_y + 7),
                (tip_x - 1, tip_y + 9),
            ], metal_hi)
            c.line(tip_x + 5, tip_y - 2, tip_x + 7, tip_y + 7, spark_c, 1.8)
            c.set(tip_x + 6, tip_y + 1, spark_hot)
        else:
            # Fierce downward/forward shock-cleave swing + crackling arc!
            tip_x, tip_y = hilt_x + 19, hilt_y + 8
            c.line(hilt_x, hilt_y, tip_x, tip_y, metal_dk, 3.0)
            c.poly([
                (tip_x - 7, tip_y - 5),
                (tip_x + 3, tip_y - 2),
                (tip_x + 1, tip_y + 7),
                (tip_x - 8, tip_y + 3),
            ], metal_hi)
            c.line(tip_x + 2, tip_y - 2, tip_x + 1, tip_y + 7, spark_hot, 2.0)
            # Crackling amber/cyan shock-arc crescent ribbon
            arc_c = hex_col("#ff6630") if anim == "attack_heavy" else spark_c
            arc_pts = []
            for ai in range(7):
                ang = math.radians(-68 + ai * 20)
                ax = cx + 9 + math.cos(ang) * 19.5
                ay = 30 + bob + math.sin(ang) * 16.5
                arc_pts.append((ax, ay))
            for ai in range(len(arc_pts) - 1):
                c.line(arc_pts[ai][0], arc_pts[ai][1], arc_pts[ai + 1][0], arc_pts[ai + 1][1], arc_c, 3.0 if anim == "attack_heavy" else 2.2)
                if ai % 2 == 0:
                    c.line(arc_pts[ai][0], arc_pts[ai][1], arc_pts[ai + 1][0], arc_pts[ai + 1][1], spark_hot if anim == "attack_heavy" else arc_blue, 1.0)
    else:
        # Guard / patrol carry: heavy notched shock-cleaver angled forward with crackling edge
        hilt_x, hilt_y = cx + 8, 35 + bob
        c.line(cx + 6, 28 + bob, hilt_x, hilt_y, jacket_hi, 3.0)
        tip_x = hilt_x + 14
        tip_y = hilt_y - 10 + int(round(math.sin(phase) * 1.2))
        # Wrapped crowbar shaft + heavy welded cleaver head
        c.line(hilt_x - 3, hilt_y + 2, tip_x, tip_y, metal_dk, 2.6)
        c.poly([
            (tip_x - 6, tip_y + 1),
            (tip_x + 2, tip_y - 4),
            (tip_x + 5, tip_y + 3),
            (tip_x - 2, tip_y + 7),
        ], metal_hi)
        # Rust rivets & glowing shock filament along cleaver edge
        c.line(tip_x + 2, tip_y - 3, tip_x + 5, tip_y + 3, spark_c, 1.6)
        if fi % 2 == 0:
            c.set(tip_x + 4, tip_y - 1, spark_hot)
            c.set(tip_x + 1, tip_y + 4, arc_blue)
        else:
            c.set(tip_x + 3, tip_y + 2, spark_hot)

    # Crisp hurt / stunned impact sparks (NO solid-cream fill!)
    if anim == "hurt":
        c.line(cx + 6, 26 + bob, cx + 13, 21 + bob, spark_hot, 1.3)
        c.line(cx + 7, 30 + bob, cx + 14, 32 + bob, spark_c, 1.2)
    elif anim == "stunned":
        c.line(cx - 8, 20 + bob, cx + 9, 25 + bob, arc_blue, 1.2)

    c.apply_outline(OUTLINE)
    c.clamp_feet_to_baseline(65)
    return c


# ==============================================================================
# 2. DISTRICT 07 — HEAVY INDUSTRIAL HARVESTER / WELDER DRONE (56x56)
# ==============================================================================
def draw_d07_industrial_drone_frame(anim: str, fi: int, total: int) -> Canvas:
    """
    56x56 Heavy Industrial Harvester / Welder Drone:
    Boxy hazard-yellow & weathered rust-red armored utility chassis, twin underside
    thruster vents, top flashing amber caution beacon, and glowing welding-arc emitter.
    """
    c = Canvas(56, 56)
    t = fi / float(max(1, total))
    phase = t * math.tau
    cx = 27.0
    cy = 27.0 + math.sin(phase) * 2.0

    yel_hi = hex_col("#f7c948")
    yel_mid = hex_col("#d99c26")
    yel_dk = hex_col("#916214")
    rust_mid = hex_col("#9e3e22")
    rust_dk = hex_col("#632414")
    steel_dk = hex_col("#272d36")
    steel_mid = hex_col("#4b5563")
    steel_hi = hex_col("#8391a3")
    flame_out = hex_col("#e85a24")
    flame_core = hex_col("#ffe58a")
    weld_hot = hex_col("#fff8d6")
    weld_arc = hex_col("#6ef2ff")
    beacon_on = hex_col("#ffaa22")
    beacon_hot = hex_col("#fff2b2")
    beacon_red = hex_col("#ff3838")

    if anim == "death":
        spread = t * 16.0
        for i in range(10):
            ang = i * (math.tau / 10.0) + t * 1.1
            px = cx + math.cos(ang) * (3.0 + spread)
            py = cy + math.sin(ang) * (3.0 + spread)
            sz = max(1.2, (1.0 - t) * 4.5)
            col = yel_mid if i % 3 == 0 else (rust_mid if i % 3 == 1 else flame_out)
            c.rect(px - sz, py - sz * 0.7, px + sz, py + sz * 0.7, col)
        if t < 0.55:
            r = 8.5 * (1.0 - t * 1.4)
            c.ellipse(cx, cy, max(1.5, r), max(1.5, r), flame_out)
            c.ellipse(cx, cy, max(1.0, r * 0.55), max(1.0, r * 0.55), flame_core)
        return c

    if anim == "hurt":
        cx -= 2.5
        cy += 2.0
    elif anim == "stunned":
        cy += 3.5
    elif anim == "attack":
        cx += 2.0

    # Twin underside thruster vents + pulsing orange jet flames
    thrust_len = 6.0 + (2.5 if anim == "walk" else math.sin(phase * 2.0) * 1.8)
    for tx in (cx - 8, cx + 6):
        c.rect(tx - 3, cy + 8, tx + 3, cy + 12, steel_dk)
        c.rect(tx - 2, cy + 9, tx + 2, cy + 11, steel_mid)
        if anim != "stunned":
            c.poly([
                (tx - 2.2, cy + 12),
                (tx + 2.2, cy + 12),
                (tx - (2.0 if anim == "walk" else 0.0), cy + 12 + thrust_len),
            ], flame_out)
            c.poly([
                (tx - 1.1, cy + 12),
                (tx + 1.1, cy + 12),
                (tx - (1.0 if anim == "walk" else 0.0), cy + 12 + thrust_len * 0.55),
            ], flame_core)

    # Rear armored counterweight & exhaust manifold (left side)
    c.rect(cx - 16, cy - 5, cx - 10, cy + 6, rust_dk)
    c.rect(cx - 15, cy - 4, cx - 11, cy + 3, rust_mid)
    c.rect(cx - 17, cy - 2, cx - 15, cy + 3, steel_dk)

    # Main boxy heavy industrial hazard-yellow armored chassis
    c.poly([
        (cx - 12, cy - 9),
        (cx + 10, cy - 9),
        (cx + 13, cy - 5),
        (cx + 13, cy + 6),
        (cx + 9, cy + 9),
        (cx - 11, cy + 9),
        (cx - 13, cy + 5),
        (cx - 13, cy - 5),
    ], yel_mid)
    # Top sunlit bevel & bottom weathered shadow
    c.rect(cx - 11, cy - 8, cx + 9, cy - 5, yel_hi)
    c.rect(cx - 11, cy + 4, cx + 9, cy + 8, yel_dk)
    # Rust-red weathered armor side plate & hazard black stripes
    c.rect(cx - 10, cy - 3, cx + 2, cy + 4, rust_mid)
    c.rect(cx - 9, cy - 2, cx + 1, cy + 2, rust_dk)
    for hx in (-8, -4, 0):
        c.line(cx + hx, cy + 5, cx + hx + 2, cy + 8, steel_dk, 1.4)
    # Heavy bolted steel side frame & vent slats
    c.rect(cx - 7, cy - 2, cx - 1, cy + 2, steel_dk)
    c.line(cx - 6, cy - 1, cx - 2, cy - 1, steel_hi, 1.0)
    c.line(cx - 6, cy + 1, cx - 2, cy + 1, steel_hi, 1.0)

    # Top flashing amber caution beacon cage
    c.rect(cx - 5, cy - 12, cx + 3, cy - 9, steel_dk)
    beacon_bright = (fi % 2 == 0)
    if anim == "stunned":
        bcol = steel_mid
    elif anim == "attack":
        bcol = beacon_red if beacon_bright else beacon_on
    else:
        bcol = beacon_on if beacon_bright else yel_dk
    c.rect(cx - 3, cy - 16, cx + 1, cy - 12, bcol)
    if (beacon_bright or anim == "attack") and anim != "stunned":
        c.set(cx - 1, cy - 14, beacon_hot)
    c.rect(cx - 4, cy - 17, cx + 2, cy - 16, steel_dk)

    # Front optical visor + heavy welding-arc emitter claw/nozzle (facing right +X)
    c.rect(cx + 5, cy - 5, cx + 12, cy + 2, steel_dk)
    eye_col = beacon_red if anim == "attack" else (steel_mid if anim == "stunned" else beacon_on)
    c.rect(cx + 7, cy - 3, cx + 11, cy - 1, eye_col)
    if anim != "stunned":
        c.set(cx + 10, cy - 2, beacon_hot)

    # Lower articulated welding-arc emitter arm
    c.rect(cx + 9, cy + 2, cx + 18, cy + 6, steel_mid)
    c.rect(cx + 16, cy + 1, cx + 20, cy + 3, steel_hi)
    c.rect(cx + 16, cy + 5, cx + 20, cy + 7, steel_hi)

    if anim == "attack":
        # Blazing welding-arc plasma burst ahead of emitter prongs!
        c.ellipse(cx + 21, cy + 4, 3.6, 3.2, beacon_on)
        c.ellipse(cx + 21, cy + 4, 2.2, 2.0, weld_hot)
        c.line(cx + 19, cy + 2, cx + 25, cy - 1, weld_arc, 1.3)
        c.line(cx + 19, cy + 6, cx + 25, cy + 9, weld_arc, 1.3)
    elif anim != "stunned" and fi % 2 == 0:
        c.set(cx + 20, cy + 4, weld_arc)
        c.set(cx + 19, cy + 4, weld_hot)

    if anim == "hurt":
        c.line(cx + 4, cy - 8, cx + 11, cy - 13, flame_core, 1.4)
        c.line(cx + 10, cy + 5, cx + 16, cy + 10, beacon_on, 1.2)
    elif anim == "stunned":
        c.line(cx - 11, cy - 4, cx + 13, cy + 4, weld_arc, 1.3)
        c.line(cx - 8, cy + 5, cx + 9, cy - 5, weld_arc, 1.1)

    c.apply_outline(OUTLINE)
    return c


# ==============================================================================
# 3. SYNDICATE SPIRE — AEGIS SPEC-OPS EXO-TROOPER (71x67)
# ==============================================================================
def draw_spire_specops_frame(anim: str, fi: int, total: int) -> Canvas:
    """
    71x67 Aegis Spec-Ops Exo-Trooper:
    Sleek matte-white & dark-titanium segmented exo-armor, full sealed tactical
    helmet with crisp glowing cyan visor strip, dark carbon undersuit, and
    high-tech cyan energy-glaive / stun-baton.
    """
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau

    white_hi = hex_col("#f0f5fa")
    white_mid = hex_col("#cfd9e3")
    white_sh = hex_col("#94a4b5")
    tit_dk = hex_col("#1f2733")
    tit_mid = hex_col("#374457")
    carbon = hex_col("#141922")
    cyan_glow = hex_col("#3cf0ff")
    cyan_hot = hex_col("#d6ffff")
    crimson_ov = hex_col("#ff3858")

    if anim == "death":
        fall = min(1.0, t * 1.25)
        cx = 34
        by = int(round(47 + fall * 14))
        c.ellipse(cx - 2, by, 14, 5.5, carbon)
        c.rect(cx - 10, by - 4, cx + 7, by + 2, white_mid)
        c.rect(cx - 8, by - 3, cx + 4, by - 1, white_hi)
        c.ellipse(cx + 9, by - 2, 5.0, 4.2, white_sh)
        c.rect(cx + 10, by - 3, cx + 13, by - 2, tit_dk)
        # Dropped stun-glaive
        c.line(cx - 15, by + 3, cx + 13, by + 4, tit_mid, 1.8)
        if t < 0.55:
            c.line(cx + 6, by + 4, cx + 14, by + 4, cyan_glow, 1.4)
        c.apply_outline(OUTLINE)
        c.clamp_feet_to_baseline(65)
        return c

    bob = int(round(math.sin(phase) * (1.2 if anim == "walk" else 0.6)))
    stride = math.sin(phase) * (5.4 if anim == "walk" else 0.0)
    lean = 0
    if anim in ("attack", "attack_heavy"):
        lean = -2 if t < 0.35 else int(round(math.sin(t * math.pi) * 6.5))
    elif anim == "hurt":
        lean = -4 if fi == 0 else -2
        bob += 1
    elif anim == "stunned":
        lean = -2 + (1 if fi % 2 == 0 else -1)
        bob += 3

    cx = 34 + lean

    # Segmented exo-legs (dark carbon undersuit + matte-white shin & thigh plates)
    l_fx = cx - 5 + stride
    r_fx = cx + 5 - stride
    l_lift = max(0.0, -math.cos(phase) * 2.2) if anim == "walk" else 0.0
    r_lift = max(0.0, math.cos(phase) * 2.2) if anim == "walk" else 0.0
    for fx, lift, is_front in ((l_fx, l_lift, False), (r_fx, r_lift, True)):
        hip_x = cx + (2 if is_front else -3)
        fy = 64 - lift
        c.poly([(hip_x - 3, 41 + bob), (hip_x + 3, 41 + bob), (fx + 3, fy - 4), (fx - 3, fy - 4)], carbon)
        plate_c = white_mid if is_front else white_sh
        # Thigh & shin exo-greave plates
        c.rect(fx - 2, 43 + bob // 2, fx + 3, 49 + bob // 2, plate_c)
        c.rect(fx - 2, 52 + bob // 2, fx + 3, fy - 4, plate_c)
        if is_front:
            c.line(fx + 2, 53 + bob // 2, fx + 2, fy - 5, white_hi, 1.0)
            c.set(fx + 1, 50 + bob // 2, cyan_glow)
        # Sleek armored exo-boot
        c.rect(fx - 3, fy - 4, fx + 4, fy, tit_dk)
        c.rect(fx + 1, fy - 3, fx + 5, fy - 1, white_sh)

    # Rear arm in dark carbon & titanium cuff
    c.poly([
        (cx - 7, 26 + bob),
        (cx - 11 - stride * 0.4, 37 + bob),
        (cx - 8 - stride * 0.4, 39 + bob),
        (cx - 4, 32 + bob),
    ], tit_dk)
    c.rect(cx - 10 - stride * 0.4, 33 + bob, cx - 7 - stride * 0.4, 36 + bob, white_sh)

    # Segmented Matte-White & Dark-Titanium Torso Exo-Armor
    c.poly([
        (cx - 7, 24 + bob),
        (cx + 7, 24 + bob),
        (cx + 6, 41 + bob),
        (cx - 6, 41 + bob),
    ], carbon)
    # Sculpted white chest cuirass & abs segments
    c.poly([
        (cx - 7, 24 + bob),
        (cx + 7, 24 + bob),
        (cx + 6, 35 + bob),
        (cx - 6, 35 + bob),
    ], white_mid)
    c.rect(cx - 6, 25 + bob, cx + 2, 32 + bob, white_hi)
    c.rect(cx + 3, 25 + bob, cx + 6, 34 + bob, white_sh)
    # Dark titanium sternum channel & glowing cyan core pip
    c.rect(cx - 1, 26 + bob, cx + 2, 34 + bob, tit_dk)
    c.rect(cx, 28 + bob, cx + 2, 30 + bob, cyan_glow if anim != "stunned" else tit_mid)
    # Tactical segmented belt
    c.rect(cx - 7, 37 + bob, cx + 7, 40 + bob, tit_dk)
    c.rect(cx - 3, 37 + bob, cx + 3, 39 + bob, white_sh)
    c.set(cx + 1, 38 + bob, cyan_glow)

    # Sleek angular matte-white shoulder pauldrons
    c.poly([(cx - 11, 24 + bob), (cx - 5, 22 + bob), (cx - 4, 30 + bob), (cx - 10, 30 + bob)], white_sh)
    c.line(cx - 10, 24 + bob, cx - 5, 23 + bob, white_hi, 1.2)
    c.poly([(cx + 4, 22 + bob), (cx + 11, 24 + bob), (cx + 10, 30 + bob), (cx + 4, 30 + bob)], white_hi)
    c.line(cx + 5, 27 + bob, cx + 10, 27 + bob, tit_dk, 1.2)

    # Full Sealed Tactical Helmet with Razor-Crisp Glowing Cyan Visor Strip (y=10..23)
    hy = 15 + bob
    c.rect(cx - 3, 21 + bob, cx + 3, 24 + bob, carbon)
    # Sleek aerodynamic white helmet shell
    c.ellipse(cx, hy, 5.8, 5.8, white_mid)
    c.ellipse(cx - 1.2, hy - 2.0, 3.8, 2.8, white_hi)
    # Dark titanium chin guard & temple comms fin
    c.rect(cx - 5, hy - 3, cx - 3, hy + 2, tit_dk)
    c.rect(cx - 1, hy + 2, cx + 5, hy + 6, tit_mid)
    # Sealed dark visor housing + crisp glowing cyan horizontal visor strip!
    c.rect(cx - 1, hy - 2, cx + 6, hy + 2, carbon)
    vcol = crimson_ov if anim == "attack_heavy" else cyan_glow
    if anim == "stunned" and fi % 2 == 1:
        vcol = tit_mid
    c.line(cx, hy, cx + 6, hy, vcol, 1.8)
    if anim != "stunned":
        c.set(cx + 4, hy, cyan_hot)

    # High-Tech Cyan Energy-Glaive / Stun-Baton!
    blade_col = crimson_ov if anim == "attack_heavy" else cyan_glow
    if anim in ("attack", "attack_heavy"):
        hilt_x, hilt_y = cx + 9, 30 + bob
        c.line(cx + 6, 27 + bob, hilt_x, hilt_y, white_mid, 2.8)
        if t < 0.38:
            # Precision poised back-thrust windup
            shaft_back_x, shaft_back_y = hilt_x - 14, hilt_y + 4
            tip_x, tip_y = hilt_x + 12, hilt_y - 12
            c.line(shaft_back_x, shaft_back_y, tip_x, tip_y, tit_dk, 2.2)
            c.line(hilt_x + 4, hilt_y - 4, tip_x + 5, tip_y - 5, blade_col, 2.8)
            c.line(hilt_x + 5, hilt_y - 5, tip_x + 5, tip_y - 5, cyan_hot, 1.0)
        else:
            # High-speed forward energy-glaive slash & plasma arc!
            shaft_back_x, shaft_back_y = hilt_x - 10, hilt_y - 2
            tip_x, tip_y = hilt_x + 22, hilt_y + 3
            c.line(shaft_back_x, shaft_back_y, hilt_x + 6, hilt_y + 1, tit_dk, 2.2)
            c.line(hilt_x + 6, hilt_y + 1, tip_x, tip_y, blade_col, 3.4 if anim == "attack_heavy" else 2.8)
            c.line(hilt_x + 7, hilt_y + 1, tip_x, tip_y, cyan_hot, 1.2)
            # Sleek connected cyan/crimson plasma crescent smear
            arc_pts = []
            for ai in range(7):
                ang = math.radians(-58 + ai * 18)
                ax = cx + 10 + math.cos(ang) * 20.5
                ay = 30 + bob + math.sin(ang) * 14.5
                arc_pts.append((ax, ay))
            for ai in range(len(arc_pts) - 1):
                c.line(arc_pts[ai][0], arc_pts[ai][1], arc_pts[ai + 1][0], arc_pts[ai + 1][1], blade_col, 3.0 if anim == "attack_heavy" else 2.2)
                c.line(arc_pts[ai][0], arc_pts[ai][1], arc_pts[ai + 1][0], arc_pts[ai + 1][1], cyan_hot, 1.0)
    else:
        # Disciplined tactical guard: cyan energy-glaive held diagonally forward
        hilt_x, hilt_y = cx + 7, 34 + bob
        c.line(cx + 5, 27 + bob, hilt_x, hilt_y, white_mid, 2.6)
        shaft_back_x, shaft_back_y = hilt_x - 11, hilt_y + 9
        tip_x, tip_y = hilt_x + 16, hilt_y - 11 + int(round(math.sin(phase) * 1.0))
        c.line(shaft_back_x, shaft_back_y, hilt_x + 5, hilt_y - 3, tit_dk, 2.0)
        c.rect(hilt_x + 3, hilt_y - 5, hilt_x + 7, hilt_y - 1, white_hi)
        c.line(hilt_x + 6, hilt_y - 4, tip_x, tip_y, cyan_glow, 2.6)
        c.line(hilt_x + 7, hilt_y - 5, tip_x, tip_y, cyan_hot, 1.0)

    if anim == "hurt":
        c.line(cx + 6, 25 + bob, cx + 13, 21 + bob, cyan_hot, 1.3)
        c.line(cx + 6, 31 + bob, cx + 12, 34 + bob, cyan_glow, 1.2)
    elif anim == "stunned":
        c.line(cx - 8, 21 + bob, cx + 9, 26 + bob, cyan_glow, 1.2)

    c.apply_outline(OUTLINE)
    c.clamp_feet_to_baseline(65)
    return c


# ==============================================================================
# 4. SYNDICATE SPIRE — CORPORATE AEGIS SECURITY ORB (56x56)
# ==============================================================================
def draw_spire_sentry_drone_frame(anim: str, fi: int, total: int) -> Canvas:
    """
    56x56 Corporate Aegis Security Orb:
    Sleek white-silver armored hexagonal/spherical hover-shell with split dark-titanium
    sensor rings and a sharp glowing cyan optical eye (pulses crimson on attack telegraph).
    """
    c = Canvas(56, 56)
    t = fi / float(max(1, total))
    phase = t * math.tau
    cx = 28.0
    cy = 27.0 + math.sin(phase) * 2.0

    shell_hi = hex_col("#f2f7fc")
    shell_mid = hex_col("#cfdbe6")
    shell_sh = hex_col("#8c9eb0")
    tit_dk = hex_col("#1c2430")
    tit_mid = hex_col("#39485c")
    cyan_glow = hex_col("#3cf0ff")
    cyan_hot = hex_col("#d9ffff")
    crim_glow = hex_col("#ff2e4c")
    crim_hot = hex_col("#ffc2cc")

    if anim == "death":
        spread = t * 17.0
        for i in range(10):
            ang = i * (math.tau / 10.0) + t * 1.6
            px = cx + math.cos(ang) * (3.5 + spread)
            py = cy + math.sin(ang) * (3.5 + spread)
            r = max(1.2, (1.0 - t) * 4.2)
            col = shell_hi if i % 2 == 0 else cyan_glow
            c.poly([(px, py - r), (px + r, py), (px, py + r), (px - r, py)], col)
        if t < 0.55:
            r = 8.0 * (1.0 - t * 1.4)
            c.ellipse(cx, cy, max(1.2, r), max(1.2, r), cyan_glow)
            c.ellipse(cx, cy, max(0.8, r * 0.5), max(0.8, r * 0.5), cyan_hot)
        return c

    if anim == "hurt":
        cx -= 2.5
        cy += 2.0
    elif anim == "stunned":
        cy += 3.5
    elif anim == "attack":
        cx += 2.0

    # Subtle underside anti-grav cyan repulsor ring
    if anim != "stunned":
        ring_col = crim_glow if anim == "attack" else cyan_glow
        ring_w = 8.5 + math.sin(phase * 2.0) * 1.2
        c.ellipse(cx, cy + 15.5, ring_w, 2.2, ring_col)
        c.ellipse(cx, cy + 15.5, ring_w * 0.55, 1.1, cyan_hot if anim != "attack" else crim_hot)

    # Outer split dark-titanium gyro sensor rings (floating cleanly around orb!)
    ring_split = 2.4 if anim == "attack" else 0.8
    ring_bob = math.sin(phase) * 1.2
    # Upper floating armored stabilizer crescent
    c.poly([
        (cx - 14, cy - 8 - ring_split + ring_bob),
        (cx - 6, cy - 15 - ring_split + ring_bob),
        (cx + 6, cy - 15 - ring_split + ring_bob),
        (cx + 14, cy - 8 - ring_split + ring_bob),
        (cx + 11, cy - 6 - ring_split + ring_bob),
        (cx + 4, cy - 12 - ring_split + ring_bob),
        (cx - 4, cy - 12 - ring_split + ring_bob),
        (cx - 11, cy - 6 - ring_split + ring_bob),
    ], tit_dk)
    c.line(cx - 6, cy - 14 - ring_split + ring_bob, cx + 6, cy - 14 - ring_split + ring_bob, shell_sh, 1.3)

    # Lower floating sensor cradle arc
    c.poly([
        (cx - 13, cy + 8 + ring_split - ring_bob),
        (cx - 5, cy + 13 + ring_split - ring_bob),
        (cx + 5, cy + 13 + ring_split - ring_bob),
        (cx + 13, cy + 8 + ring_split - ring_bob),
        (cx + 10, cy + 6 + ring_split - ring_bob),
        (cx + 4, cy + 10 + ring_split - ring_bob),
        (cx - 4, cy + 10 + ring_split - ring_bob),
        (cx - 10, cy + 6 + ring_split - ring_bob),
    ], tit_dk)

    # Sleek hexagonal/spherical white-silver armored core shell
    r_hex = 11.5
    hex_pts = []
    for i in range(6):
        ang = math.radians(i * 60.0)
        hex_pts.append((cx + math.cos(ang) * r_hex * 1.08, cy + math.sin(ang) * r_hex))
    c.poly(hex_pts, shell_sh)
    c.ellipse(cx - 0.5, cy - 0.5, 10.6, 10.2, shell_mid)
    c.ellipse(cx - 2.5, cy - 3.2, 6.8, 5.2, shell_hi)

    # Equatorial split dark-titanium sensor band wrapping across orb
    c.rect(cx - 12, cy - 3, cx + 12, cy + 3, tit_dk)
    c.line(cx - 11, cy - 3, cx + 11, cy - 3, tit_mid, 1.0)
    c.line(cx - 11, cy + 3, cx + 11, cy + 3, tit_mid, 1.0)

    # Sharp glowing optical eye (cyan normally, blazing crimson on attack telegraph!)
    eye_x = cx + 4.5
    eye_y = cy
    eye_outer = crim_glow if anim == "attack" else (tit_mid if anim == "stunned" else cyan_glow)
    eye_inner = crim_hot if anim == "attack" else (tit_dk if anim == "stunned" else cyan_hot)
    c.ellipse(eye_x, eye_y, 4.4, 3.8, tit_dk)
    c.ellipse(eye_x, eye_y, 3.2, 2.7, eye_outer)
    c.ellipse(eye_x + 0.5, eye_y, 1.6, 1.4, eye_inner)
    # Lateral telemetry status pip on left flank
    c.rect(cx - 8, cy - 1, cx - 5, cy + 1, eye_outer)

    if anim == "attack":
        # Crimson target-lock laser glint radiating forward from optical eye
        c.line(eye_x + 3, eye_y, eye_x + 15, eye_y, crim_glow, 2.0)
        c.line(eye_x + 3, eye_y, eye_x + 13, eye_y, crim_hot, 1.0)
        c.line(eye_x + 4, eye_y - 4, eye_x + 8, eye_y - 7, crim_glow, 1.1)
        c.line(eye_x + 4, eye_y + 4, eye_x + 8, eye_y + 7, crim_glow, 1.1)
    elif anim == "hurt":
        c.line(cx + 5, cy - 8, cx + 12, cy - 13, cyan_hot, 1.4)
        c.line(cx + 6, cy + 7, cx + 12, cy + 12, cyan_glow, 1.2)
    elif anim == "stunned":
        c.line(cx - 11, cy - 5, cx + 12, cy + 5, cyan_glow, 1.3)
        c.line(cx - 9, cy + 6, cx + 10, cy - 6, cyan_hot, 1.0)

    c.apply_outline(OUTLINE)
    return c


# ==============================================================================
# 4B. SYNDICATE SPIRE — AEGIS HARD-LIGHT SHIELDBEARER EXO-KNIGHT (71x67)
# ==============================================================================
def draw_spire_aegis_shieldbearer_frame(anim: str, fi: int, total: int) -> Canvas:
    """
    71x67 Aegis Shieldbearer Exo-Knight (Phase 11D Elite):
    Broad white-titanium heavy exo-armor with tall angular crested visor helmet,
    cyan plasma halberd in rear/right hand, and forward armored shield-gauntlet
    projecting a translucent hexagonal cyan Hard-Light Energy Shield.
    """
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau

    white_hi = hex_col("#f4f9ff")
    white_mid = hex_col("#d2dce8")
    white_sh = hex_col("#8f9fb3")
    tit_dk = hex_col("#19212d")
    tit_mid = hex_col("#334257")
    carbon = hex_col("#101620")
    cyan_glow = hex_col("#38f4ff")
    cyan_hot = hex_col("#dcffff")
    cyan_glass = hex_col("#48f2ff", 145)
    cyan_hex = hex_col("#9cfbff", 215)
    crimson_ov = hex_col("#ff3558")

    if anim == "death":
        fall = min(1.0, t * 1.25)
        cx = 34
        by = int(round(47 + fall * 14))
        c.ellipse(cx - 2, by, 15, 6.0, carbon)
        c.rect(cx - 12, by - 5, cx + 8, by + 2, white_mid)
        c.rect(cx - 9, by - 4, cx + 5, by - 1, white_hi)
        c.ellipse(cx + 10, by - 2, 5.2, 4.4, white_sh)
        c.line(cx - 16, by + 3, cx + 14, by + 4, tit_mid, 2.2)
        if t < 0.50:
            c.line(cx + 8, by + 3, cx + 16, by + 4, cyan_glow, 1.6)
        c.apply_outline(OUTLINE)
        c.clamp_feet_to_baseline(65)
        return c

    bob = int(round(math.sin(phase) * (1.0 if anim == "walk" else 0.5)))
    stride = math.sin(phase) * (4.4 if anim == "walk" else 0.0)
    lean = 0
    if anim in ("attack", "attack_heavy"):
        lean = -2 if t < 0.38 else int(round(math.sin(t * math.pi) * 6.0))
    elif anim == "hurt":
        lean = -4 if fi == 0 else -2
        bob += 1
    elif anim == "stunned":
        lean = -3 + (1 if fi % 2 == 0 else -1)
        bob += 3

    cx = 31 + lean

    # Heavy white-titanium armored exo-legs
    l_fx = cx - 5 + stride
    r_fx = cx + 6 - stride
    l_lift = max(0.0, -math.cos(phase) * 1.8) if anim == "walk" else 0.0
    r_lift = max(0.0, math.cos(phase) * 1.8) if anim == "walk" else 0.0
    for fx, lift, is_front in ((l_fx, l_lift, False), (r_fx, r_lift, True)):
        hip_x = cx + (2 if is_front else -3)
        fy = 64 - lift
        c.poly([(hip_x - 4, 41 + bob), (hip_x + 4, 41 + bob), (fx + 4, fy - 4), (fx - 4, fy - 4)], carbon)
        plate_c = white_mid if is_front else white_sh
        c.rect(fx - 3, 43 + bob // 2, fx + 4, 50 + bob // 2, plate_c)
        c.rect(fx - 3, 52 + bob // 2, fx + 4, fy - 4, plate_c)
        if is_front:
            c.line(fx + 3, 52 + bob // 2, fx + 3, fy - 5, white_hi, 1.2)
            c.set(fx + 1, 50 + bob // 2, cyan_glow)
        c.rect(fx - 4, fy - 4, fx + 5, fy, tit_dk)
        c.rect(fx + 1, fy - 3, fx + 6, fy - 1, white_sh)

    # Broad heavy exo-knight torso cuirass & glowing hexagonal reactor crest
    c.poly([(cx - 9, 22 + bob), (cx + 9, 22 + bob), (cx + 7, 42 + bob), (cx - 7, 42 + bob)], carbon)
    c.poly([(cx - 9, 22 + bob), (cx + 9, 22 + bob), (cx + 8, 36 + bob), (cx - 8, 36 + bob)], white_mid)
    c.rect(cx - 7, 23 + bob, cx + 3, 33 + bob, white_hi)
    c.rect(cx + 4, 24 + bob, cx + 8, 35 + bob, white_sh)
    c.rect(cx - 2, 25 + bob, cx + 3, 34 + bob, tit_dk)
    c.poly([(cx, 27 + bob), (cx + 2, 29 + bob), (cx, 31 + bob), (cx - 2, 29 + bob)], cyan_glow if anim != "stunned" else tit_mid)
    c.rect(cx - 8, 37 + bob, cx + 8, 41 + bob, tit_dk)
    c.rect(cx - 4, 37 + bob, cx + 4, 40 + bob, white_sh)
    c.set(cx, 38 + bob, cyan_glow)

    # Oversized angular winged shoulder pauldrons
    c.poly([(cx - 13, 22 + bob), (cx - 6, 19 + bob), (cx - 5, 30 + bob), (cx - 12, 31 + bob)], white_sh)
    c.line(cx - 12, 22 + bob, cx - 6, 20 + bob, white_hi, 1.4)
    c.poly([(cx + 5, 19 + bob), (cx + 13, 22 + bob), (cx + 12, 31 + bob), (cx + 5, 30 + bob)], white_hi)
    c.line(cx + 6, 26 + bob, cx + 12, 26 + bob, tit_dk, 1.4)
    c.set(cx + 9, 24 + bob, cyan_glow)

    # Tall crested white-titanium exo-knight helmet with glowing visor chevron
    hy = 14 + bob
    c.rect(cx - 4, 20 + bob, cx + 4, 23 + bob, carbon)
    c.ellipse(cx, hy, 6.2, 6.0, white_mid)
    c.ellipse(cx - 1.2, hy - 2.2, 4.0, 2.8, white_hi)
    # Angular helmet crest fin
    c.poly([(cx - 3, hy - 6), (cx + 1, hy - 9), (cx + 4, hy - 5), (cx - 2, hy - 4)], white_hi)
    c.rect(cx - 5, hy - 3, cx - 3, hy + 2, tit_dk)
    c.rect(cx - 1, hy - 2, cx + 7, hy + 2, carbon)
    vcol = crimson_ov if anim == "attack_heavy" else cyan_glow
    if anim == "stunned" and fi % 2 == 1:
        vcol = tit_mid
    c.line(cx, hy, cx + 7, hy, vcol, 2.0)
    if anim != "stunned":
        c.set(cx + 5, hy, cyan_hot)

    # Plasma Halberd weapon (high-tech cyan/crimson energy axe-spear)
    blade_col = crimson_ov if anim == "attack_heavy" else cyan_glow
    if anim in ("attack", "attack_heavy"):
        hilt_x, hilt_y = cx + 10, 29 + bob
        c.line(cx + 6, 26 + bob, hilt_x, hilt_y, white_mid, 3.0)
        if t < 0.38:
            c.line(hilt_x - 14, hilt_y + 10, hilt_x + 10, hilt_y - 14, tit_dk, 2.4)
            c.poly([
                (hilt_x + 6, hilt_y - 10),
                (hilt_x + 15, hilt_y - 18),
                (hilt_x + 18, hilt_y - 10),
                (hilt_x + 11, hilt_y - 6),
            ], blade_col)
            c.line(hilt_x + 8, hilt_y - 11, hilt_x + 15, hilt_y - 17, cyan_hot, 1.1)
        else:
            c.line(hilt_x - 10, hilt_y - 1, hilt_x + 18, hilt_y + 2, tit_dk, 2.4)
            c.poly([
                (hilt_x + 10, hilt_y - 4),
                (hilt_x + 25, hilt_y + 1),
                (hilt_x + 20, hilt_y + 9),
                (hilt_x + 11, hilt_y + 5),
            ], blade_col)
            c.line(hilt_x + 12, hilt_y + 1, hilt_x + 24, hilt_y + 2, cyan_hot, 1.3)
            for ai in range(6):
                ang0 = math.radians(-52 + ai * 20)
                ang1 = math.radians(-52 + (ai + 1) * 20)
                c.line(cx + 12 + math.cos(ang0) * 20, 30 + bob + math.sin(ang0) * 14, cx + 12 + math.cos(ang1) * 20, 30 + bob + math.sin(ang1) * 14, blade_col, 2.8)
    else:
        # Halberd held upright-diagonal behind shield arm
        c.line(cx - 9, 49 + bob, cx + 5, 11 + bob, tit_dk, 2.2)
        c.poly([
            (cx + 2, 16 + bob),
            (cx + 9, 8 + bob),
            (cx + 12, 16 + bob),
            (cx + 6, 20 + bob),
        ], cyan_glow)
        c.line(cx + 4, 15 + bob, cx + 9, 9 + bob, cyan_hot, 1.1)

    # Forward Gauntlet + Translucent Hexagonal Hard-Light Energy Shield (lowered when stunned!)
    if anim != "stunned":
        sh_x = cx + 14 + (3 if anim == "walk" else 0)
        sh_y = 34 + bob
        c.line(cx + 6, 27 + bob, sh_x - 3, sh_y, white_hi, 3.0)
        c.rect(sh_x - 4, sh_y - 4, sh_x - 1, sh_y + 4, tit_dk)
        c.set(sh_x - 2, sh_y, cyan_hot)
        # Translucent hexagonal shield silhouette with glowing edge rim
        hex_pts = [
            (sh_x, sh_y - 13),
            (sh_x + 6, sh_y - 8),
            (sh_x + 6, sh_y + 8),
            (sh_x, sh_y + 13),
            (sh_x - 3, sh_y + 8),
            (sh_x - 3, sh_y - 8),
        ]
        c.poly(hex_pts, cyan_glass)
        for hi in range(len(hex_pts)):
            p0 = hex_pts[hi]
            p1 = hex_pts[(hi + 1) % len(hex_pts)]
            c.line(p0[0], p0[1], p1[0], p1[1], cyan_hex, 1.5)
        # Inner hex-grid energy lines
        c.line(sh_x - 1, sh_y - 5, sh_x + 4, sh_y - 5, cyan_hot, 1.0)
        c.line(sh_x - 1, sh_y + 5, sh_x + 4, sh_y + 5, cyan_hot, 1.0)
        c.line(sh_x + 2, sh_y - 10, sh_x + 2, sh_y + 10, cyan_glow, 1.0)
    else:
        c.line(cx - 8, 22 + bob, cx + 10, 28 + bob, cyan_glow, 1.3)

    if anim == "hurt":
        c.line(cx + 7, 25 + bob, cx + 14, 21 + bob, cyan_hot, 1.4)

    c.apply_outline(OUTLINE)
    c.clamp_feet_to_baseline(65)
    return c


# ==============================================================================
# 4C. SYNDICATE SPIRE — DR. ELENA VANCE (ROGUE LAZARUS WHISTLEBLOWER, 71x67)
# ==============================================================================
def draw_spire_elena_frame(anim: str, fi: int, total: int) -> Canvas:
    """
    71x67 Dr. Elena Vance (Rogue Lazarus Whistleblower NPC):
    Crisp open sterile white lab coat with subtle teal bio-lab trim over a dark
    slate tactical turtleneck, windswept auburn-chestnut hair, glowing cyan
    encrypted holo-tablet, and urgent whistleblower posture.
    """
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau
    bob = int(round(math.sin(phase) * (0.9 if anim == "walk" else 0.45)))
    stride = math.sin(phase) * (3.8 if anim == "walk" else 0.0)
    cx = 35

    skin = hex_col("#ebbfa0")
    skin_sh = hex_col("#c79374")
    hair_dk = hex_col("#4d221c")
    hair_mid = hex_col("#7d382c")
    hair_hi = hex_col("#ad5440")
    coat_hi = hex_col("#f5f9fc")
    coat_mid = hex_col("#d9e4ee")
    coat_sh = hex_col("#9fb0c2")
    shirt_dk = hex_col("#192836")
    shirt_mid = hex_col("#273e52")
    teal_trim = hex_col("#34e8d4")
    cyan_glow = hex_col("#54f6ff")
    cyan_hot = hex_col("#dcffff")
    boot_dk = hex_col("#1e2530")

    # Legs & boots
    for fx, is_front in ((cx - 3 + stride, False), (cx + 3 - stride, True)):
        pcol = shirt_mid if is_front else shirt_dk
        c.rect(fx - 2, 42 + bob // 2, fx + 2, 60, pcol)
        c.rect(fx - 2, 60, fx + 3, 64, boot_dk)

    # Open white Lazarus lab coat over dark tactical turtleneck
    c.poly([(cx - 8, 25 + bob), (cx + 8, 25 + bob), (cx + 9, 53 + bob), (cx - 9, 53 + bob)], coat_mid)
    c.rect(cx - 7, 26 + bob, cx - 2, 52 + bob, coat_hi)
    c.rect(cx + 3, 26 + bob, cx + 7, 52 + bob, coat_sh)
    # Dark inner turtleneck & teal whistleblower security lanyard
    c.rect(cx - 3, 24 + bob, cx + 3, 44 + bob, shirt_dk)
    c.rect(cx - 2, 25 + bob, cx + 2, 39 + bob, shirt_mid)
    c.line(cx - 1, 25 + bob, cx + 1, 34 + bob, teal_trim, 1.3)
    c.rect(cx - 1, 34 + bob, cx + 2, 37 + bob, cyan_glow)
    # Coat lapel collar & teal shoulder cuff stripe
    c.line(cx - 4, 26 + bob, cx - 3, 35 + bob, coat_hi, 1.6)
    c.line(cx + 4, 26 + bob, cx + 3, 35 + bob, coat_hi, 1.6)
    c.line(cx - 8, 49 + bob, cx + 8, 49 + bob, teal_trim, 1.1)

    # Head & windswept auburn-chestnut hair
    hy = 17 + bob
    c.ellipse(cx - 2.5, hy + 1.5, 6.2, 6.8, hair_dk)
    c.ellipse(cx, hy, 5.0, 5.4, skin)
    c.ellipse(cx + 2, hy + 0.8, 2.5, 3.6, skin_sh)
    c.set(cx + 2, hy, hex_col("#141a24"))
    c.set(cx + 4, hy, hex_col("#141a24"))
    c.ellipse(cx - 1.5, hy - 3.6, 5.8, 3.2, hair_mid)
    c.line(cx - 6, hy - 4, cx + 4, hy - 5, hair_hi, 1.5)
    c.poly([(cx - 7, hy - 1), (cx - 4, hy - 3), (cx - 4, hy + 8), (cx - 8, hy + 6)], hair_mid)

    # Front arm holding illuminated cyan holo-tablet with holographic projection flare
    ax, ay = cx + 6, 35 + bob
    c.line(cx + 4, 27 + bob, ax, ay, coat_hi, 3.0)
    c.ellipse(ax + 1, ay + 1, 1.8, 1.8, skin)
    c.rect(ax + 1, ay - 3, ax + 6, ay + 3, boot_dk)
    c.rect(ax + 2, ay - 2, ax + 5, ay + 2, cyan_glow)
    # Subtle glowing holographic projection lines above tablet
    holo_pulse = int(round(math.sin(phase) * 1.0))
    c.line(ax + 3, ay - 4, ax + 8, ay - 9 + holo_pulse, cyan_glow, 1.2)
    c.line(ax + 5, ay - 6, ax + 9, ay - 7 + holo_pulse, cyan_hot, 1.0)

    c.apply_outline(OUTLINE)
    c.clamp_feet_to_baseline(65)
    return c


# ==============================================================================
# 5. AMBIENT FACTION NPCs (71x67, baseline y=65, 1px #050912 outline)
# ==============================================================================
def draw_d07_npc_frame(role: str, anim: str, fi: int, total: int) -> Canvas:
    """
    4 Distinct District 07 Ambient NPCs (71x67):
      - d07_npc_mechanic: Oil-stained jumpsuit, pushed-up goggles & wrench
      - d07_npc_ramen_chef: Aproned noodle/ramen chef with headband & ladle/bowl
      - d07_npc_scavenger: Hooded respirator-mask scrap scavenger with backpack
      - d07_npc_commuter_mask: Rain-poncho masked overpass commuter
    """
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau
    bob = int(round(math.sin(phase) * (1.2 if anim == "walk" else 0.55)))
    stride = math.sin(phase) * (4.4 if anim == "walk" else 0.0)
    arm_sw = math.sin(phase + math.pi) * (3.0 if anim == "walk" else 0.5)
    cx = 35

    skin = hex_col("#e8be9e")
    skin_sh = hex_col("#c29372")
    boot_dk = hex_col("#191d24")
    metal_hi = hex_col("#9ca9b8")
    metal_dk = hex_col("#46505e")

    # Legs & boots
    l_fx = cx - 4 + stride
    r_fx = cx + 4 - stride
    l_lift = max(0.0, -math.cos(phase) * 2.0) if anim == "walk" else 0.0
    r_lift = max(0.0, math.cos(phase) * 2.0) if anim == "walk" else 0.0

    leg_pal = {
        "d07_npc_mechanic": (hex_col("#243242"), hex_col("#33475c")),
        "d07_npc_ramen_chef": (hex_col("#1f2229"), hex_col("#2f343e")),
        "d07_npc_scavenger": (hex_col("#362b22"), hex_col("#4d3d30")),
        "d07_npc_commuter_mask": (hex_col("#1d2630"), hex_col("#2d3947")),
    }
    leg_dk, leg_hi = leg_pal[role]
    for fx, lift, is_front in ((l_fx, l_lift, False), (r_fx, r_lift, True)):
        fy = 64 - lift
        hx = cx + (2 if is_front else -2)
        c.poly([(hx - 3, 41 + bob), (hx + 3, 41 + bob), (fx + 3, fy - 4), (fx - 3, fy - 4)], leg_hi if is_front else leg_dk)
        c.rect(fx - 3, fy - 4, fx + 4, fy, boot_dk)

    if role == "d07_npc_mechanic":
        suit_mid = hex_col("#2e4b5c")
        suit_hi = hex_col("#466e85")
        suit_sh = hex_col("#1d323e")
        collar_or = hex_col("#e8842e")
        collar_hi = hex_col("#ffab4c")
        oil = hex_col("#191e24")
        # Back arm
        c.poly([(cx - 6, 26 + bob), (cx - 10 - arm_sw * 0.5, 37 + bob), (cx - 7 - arm_sw * 0.5, 39 + bob), (cx - 3, 33 + bob)], suit_sh)
        # Oil-stained rusted-teal jumpsuit torso + signature orange work collar + tool belt
        c.poly([(cx - 7, 24 + bob), (cx + 7, 24 + bob), (cx + 7, 42 + bob), (cx - 7, 42 + bob)], suit_mid)
        c.rect(cx - 6, 25 + bob, cx - 1, 40 + bob, suit_hi)
        c.rect(cx + 2, 25 + bob, cx + 6, 40 + bob, suit_sh)
        # Signature industrial orange work collar matching Chief Rourke portrait!
        c.rect(cx - 5, 22 + bob, cx + 5, 25 + bob, collar_or)
        c.line(cx - 4, 23 + bob, cx + 4, 23 + bob, collar_hi, 1.0)
        # Grease smudges & orange utility chest stripe
        c.rect(cx - 5, 32 + bob, cx - 2, 35 + bob, oil)
        c.rect(cx + 1, 35 + bob, cx + 4, 37 + bob, oil)
        c.line(cx - 6, 29 + bob, cx + 6, 29 + bob, collar_or, 1.5)
        c.rect(cx - 7, 38 + bob, cx + 7, 41 + bob, hex_col("#4a3322"))
        c.rect(cx - 1, 38 + bob, cx + 2, 41 + bob, hex_col("#e8b048"))
        # Head + rugged stubble + pushed-up brass/amber welder goggles on forehead!
        hy = 16 + bob
        c.rect(cx - 2, 21 + bob, cx + 2, 24 + bob, skin_sh)
        c.ellipse(cx, hy, 5.2, 5.6, skin)
        c.ellipse(cx + 2, hy + 0.8, 2.8, 4.0, skin_sh)
        # Subtle rugged jaw stubble
        c.rect(cx - 1, hy + 3, cx + 4, hy + 5, hex_col("#6e5242"))
        c.set(cx + 2, hy + 1, hex_col("#17191f"))
        c.set(cx + 4, hy + 1, hex_col("#17191f"))
        # Messy dark brown hair + pushed-up brass welder goggles
        c.ellipse(cx - 1, hy - 3.5, 5.8, 3.6, hex_col("#33221a"))
        c.rect(cx - 6, hy - 3, cx - 2, hy + 2, hex_col("#33221a"))
        c.rect(cx - 5, hy - 4, cx + 5, hy - 2, hex_col("#242930"))
        c.ellipse(cx + 0.5, hy - 3.5, 2.2, 1.8, hex_col("#f5b03e"))
        c.ellipse(cx + 4.2, hy - 3.5, 2.0, 1.8, hex_col("#f5b03e"))
        c.set(cx + 0.5, hy - 4, hex_col("#fff2bd"))
        c.set(cx + 4.2, hy - 4, hex_col("#fff2bd"))
        # Front arm holding heavy steel wrench with crisp open C-jaw!
        ax, ay = cx + 6 + arm_sw * 0.6, 35 + bob
        c.line(cx + 4, 27 + bob, ax, ay, suit_hi, 3.2)
        c.ellipse(ax + 1, ay + 1, 1.9, 1.9, skin)
        c.line(ax + 1, ay + 2, ax + 10, ay - 8, metal_hi, 2.2)
        # Open wrench C-jaw prongs
        c.line(ax + 8, ay - 10, ax + 13, ay - 12, metal_hi, 1.6)
        c.line(ax + 10, ay - 7, ax + 14, ay - 9, metal_hi, 1.6)
        c.line(ax + 8, ay - 10, ax + 10, ay - 7, metal_dk, 1.6)

    elif role == "d07_npc_ramen_chef":
        shirt_dk = hex_col("#23262e")
        shirt_hi = hex_col("#3a3f4d")
        apron_mid = hex_col("#d9cbb8")
        apron_hi = hex_col("#f2e8d8")
        apron_sh = hex_col("#ab9b87")
        terra = hex_col("#b8432e")
        # Back arm
        c.poly([(cx - 6, 26 + bob), (cx - 10 - arm_sw * 0.4, 36 + bob), (cx - 7 - arm_sw * 0.4, 38 + bob), (cx - 3, 32 + bob)], shirt_dk)
        # Charcoal chef tunic + full stained noodle apron down to knees
        c.poly([(cx - 7, 24 + bob), (cx + 7, 24 + bob), (cx + 8, 42 + bob), (cx - 8, 42 + bob)], shirt_hi)
        c.poly([(cx - 6, 27 + bob), (cx + 6, 27 + bob), (cx + 8, 52 + bob), (cx - 7, 52 + bob)], apron_mid)
        c.rect(cx - 5, 28 + bob, cx, 50 + bob, apron_hi)
        c.rect(cx + 2, 28 + bob, cx + 6, 50 + bob, apron_sh)
        # Red-terracotta apron waist tie & pocket
        c.rect(cx - 7, 37 + bob, cx + 7, 39 + bob, terra)
        c.rect(cx - 3, 41 + bob, cx + 4, 46 + bob, apron_sh)
        # Head + crimson-white hachimaki headband with fluttering tails!
        hy = 16 + bob
        c.rect(cx - 2, 21 + bob, cx + 2, 25 + bob, skin_sh)
        c.ellipse(cx, hy, 5.2, 5.6, skin)
        c.ellipse(cx + 2, hy + 0.8, 2.8, 4.0, skin_sh)
        c.set(cx + 2, hy, hex_col("#17191f"))
        c.set(cx + 4, hy, hex_col("#17191f"))
        c.ellipse(cx - 0.5, hy - 3.6, 5.6, 3.2, hex_col("#1b1a21"))
        c.rect(cx - 6, hy - 4, cx + 5, hy - 2, hex_col("#f5eee2"))
        c.line(cx - 5, hy - 3, cx + 4, hy - 3, terra, 1.0)
        # Fluttering headband tails behind head
        tail_sway = math.sin(phase) * 1.5
        c.line(cx - 6, hy - 3, cx - 12, hy + 1 + tail_sway, hex_col("#f5eee2"), 1.6)
        c.line(cx - 6, hy - 2, cx - 11, hy + 4 + tail_sway, terra, 1.3)
        # Front arm holding steaming ramen bowl & ladle!
        ax, ay = cx + 6 + arm_sw * 0.4, 34 + bob
        c.line(cx + 4, 27 + bob, ax, ay, shirt_hi, 3.0)
        c.ellipse(ax + 1, ay + 1, 1.8, 1.8, skin)
        # Steaming ramen bowl
        c.poly([(ax + 1, ay - 1), (ax + 11, ay - 1), (ax + 9, ay + 4), (ax + 3, ay + 4)], terra)
        c.line(ax + 2, ay, ax + 10, ay, hex_col("#ffe39e"), 1.3)
        # Rising tiny steam wisp
        sy = ay - 4 - (fi % 2)
        c.set(ax + 5, sy, hex_col("#e6f2f5"))
        c.set(ax + 7, sy - 2, hex_col("#c8dce0"))

    elif role == "d07_npc_scavenger":
        coat_dk = hex_col("#3d3826")
        coat_mid = hex_col("#595136")
        coat_hi = hex_col("#756c49")
        rust_pack = hex_col("#8f4224")
        rust_hi = hex_col("#bf5e34")
        # Bulky scrap-metal & canvas scavenger backpack with radio antenna behind back!
        c.rect(cx - 14, 24 + bob, cx - 6, 40 + bob, rust_pack)
        c.rect(cx - 13, 25 + bob, cx - 8, 34 + bob, rust_hi)
        c.rect(cx - 14, 30 + bob, cx - 6, 32 + bob, hex_col("#262930"))
        c.line(cx - 12, 24 + bob, cx - 14, 11 + bob, metal_hi, 1.2)
        c.set(cx - 14, 11 + bob, hex_col("#ff9d2e"))
        # Hooded weathered olive/rust poncho jacket
        c.poly([(cx - 8, 23 + bob), (cx + 8, 24 + bob), (cx + 9, 44 + bob), (cx - 9, 44 + bob)], coat_mid)
        c.rect(cx - 7, 25 + bob, cx - 1, 42 + bob, coat_hi)
        c.rect(cx + 2, 25 + bob, cx + 8, 42 + bob, coat_dk)
        c.line(cx - 7, 26 + bob, cx + 6, 39 + bob, hex_col("#292420"), 2.0)  # satchel strap
        c.rect(cx - 8, 39 + bob, cx + 8, 42 + bob, rust_pack)
        # Hooded head + bulky twin-canister respirator gas-mask!
        hy = 16 + bob
        c.ellipse(cx - 0.5, hy - 0.5, 6.8, 6.6, coat_mid)
        c.ellipse(cx - 2.0, hy - 2.5, 4.5, 3.8, coat_hi)
        # Shadowed hood interior & gas-mask face
        c.ellipse(cx + 2.0, hy + 0.5, 4.2, 4.6, hex_col("#181c22"))
        # Amber scavenger goggles + twin respirator filters
        c.rect(cx + 1, hy - 2, cx + 5, hy, hex_col("#e8a43a"))
        c.set(cx + 4, hy - 1, hex_col("#fff0b0"))
        c.ellipse(cx + 4.5, hy + 3, 2.2, 2.0, metal_dk)
        c.set(cx + 5, hy + 3, hex_col("#75b88a"))
        # Front arm holding salvage rod/crowbar
        ax, ay = cx + 6 + arm_sw * 0.5, 35 + bob
        c.line(cx + 4, 27 + bob, ax, ay, coat_hi, 3.0)
        c.line(ax + 1, ay - 6, ax + 5, ay + 12, metal_hi, 1.8)
        c.line(ax + 1, ay - 6, ax + 5, ay - 9, rust_hi, 1.8)

    else:  # d07_npc_commuter_mask
        poncho_dk = hex_col("#1c464f")
        poncho_mid = hex_col("#296470")
        poncho_hi = hex_col("#3e8794")
        stripe_y = hex_col("#e8b638")
        # Draped vinyl rain-poncho silhouette (distinct flared waterproof cape!)
        c.poly([
            (cx - 7, 23 + bob),
            (cx + 7, 23 + bob),
            (cx + 11, 47 + bob),
            (cx - 11, 47 + bob),
        ], poncho_mid)
        c.poly([
            (cx - 7, 23 + bob),
            (cx, 23 + bob),
            (cx - 1, 46 + bob),
            (cx - 10, 46 + bob),
        ], poncho_hi)
        c.poly([
            (cx + 2, 24 + bob),
            (cx + 7, 24 + bob),
            (cx + 11, 47 + bob),
            (cx + 3, 47 + bob),
        ], poncho_dk)
        # High-visibility reflective safety band across rain poncho
        c.line(cx - 10, 42 + bob, cx + 10, 42 + bob, stripe_y, 2.0)
        # Hooded head + dark cyber respirator face mask with amber filter LED
        hy = 16 + bob
        c.ellipse(cx - 0.5, hy - 0.5, 6.4, 6.4, poncho_mid)
        c.ellipse(cx - 2.0, hy - 2.4, 4.2, 3.6, poncho_hi)
        c.ellipse(cx + 1.8, hy, 3.6, 4.4, skin)
        c.set(cx + 3, hy - 1, hex_col("#161a21"))
        # Lower face pollution filter mask + amber indicator dot
        c.rect(cx, hy + 1, cx + 5, hy + 4, hex_col("#202630"))
        c.set(cx + 4, hy + 2, stripe_y)
        # Messenger bag & gloved hand holding glowing pocket datapad
        c.rect(cx - 9, 36 + bob, cx - 4, 43 + bob, hex_col("#332924"))
        ax, ay = cx + 6 + arm_sw * 0.35, 34 + bob
        c.rect(ax, ay - 2, ax + 5, ay + 3, hex_col("#26303d"))
        c.rect(ax + 1, ay - 1, ax + 4, ay + 2, hex_col("#6ef2ff"))

    c.apply_outline(OUTLINE)
    c.clamp_feet_to_baseline(65)
    return c


def draw_spire_npc_frame(role: str, anim: str, fi: int, total: int) -> Canvas:
    """
    3 Distinct Syndicate Spire Background Personnel NPCs (71x67):
      - spire_npc_scientist: Sterile white lab-coat Lazarus researcher holding glowing cyan datapad
      - spire_npc_hazmat: Sealed amber-visor bio-containment hazmat technician
      - spire_npc_tech_officer: Dark-navy/white Spire console officer with tactical headset
    """
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau
    bob = int(round(math.sin(phase) * (1.1 if anim == "walk" else 0.5)))
    stride = math.sin(phase) * (4.2 if anim == "walk" else 0.0)
    arm_sw = math.sin(phase + math.pi) * (2.6 if anim == "walk" else 0.4)
    cx = 35

    skin = hex_col("#ebcbb2")
    skin_sh = hex_col("#c79f82")
    cyan_glow = hex_col("#4cf4ff")
    cyan_hot = hex_col("#d9ffff")
    tit_dk = hex_col("#1f2733")
    tit_mid = hex_col("#3b495c")

    # Legs & footwear
    l_fx = cx - 4 + stride
    r_fx = cx + 4 - stride
    l_lift = max(0.0, -math.cos(phase) * 1.8) if anim == "walk" else 0.0
    r_lift = max(0.0, math.cos(phase) * 1.8) if anim == "walk" else 0.0

    leg_pal = {
        "spire_npc_scientist": (hex_col("#1b303b"), hex_col("#294757")),
        "spire_npc_hazmat": (hex_col("#b5ad8a"), hex_col("#dbd3b0")),
        "spire_npc_tech_officer": (hex_col("#162133"), hex_col("#243552")),
    }
    leg_dk, leg_hi = leg_pal[role]
    for fx, lift, is_front in ((l_fx, l_lift, False), (r_fx, r_lift, True)):
        fy = 64 - lift
        hx = cx + (2 if is_front else -2)
        c.poly([(hx - 3, 41 + bob), (hx + 3, 41 + bob), (fx + 3, fy - 4), (fx - 3, fy - 4)], leg_hi if is_front else leg_dk)
        boot_c = hex_col("#272e38") if role != "spire_npc_hazmat" else hex_col("#363d47")
        c.rect(fx - 3, fy - 4, fx + 4, fy, boot_c)

    if role == "spire_npc_scientist":
        coat_hi = hex_col("#f5f9fc")
        coat_mid = hex_col("#d5e0eb")
        coat_sh = hex_col("#9fb0c2")
        scrub = hex_col("#225763")
        # Back arm
        c.poly([(cx - 6, 26 + bob), (cx - 10 - arm_sw * 0.4, 37 + bob), (cx - 7 - arm_sw * 0.4, 39 + bob), (cx - 3, 33 + bob)], coat_sh)
        # Sterile white knee-length lab coat over dark teal scrubs!
        c.poly([(cx - 7, 24 + bob), (cx + 7, 24 + bob), (cx + 9, 53 + bob), (cx - 9, 53 + bob)], coat_mid)
        c.rect(cx - 7, 25 + bob, cx - 2, 52 + bob, coat_hi)
        c.rect(cx + 3, 25 + bob, cx + 8, 52 + bob, coat_sh)
        # Inner dark teal shirt V-front & Lazarus ID lanyard
        c.poly([(cx - 2, 24 + bob), (cx + 3, 24 + bob), (cx + 2, 42 + bob), (cx - 1, 42 + bob)], scrub)
        c.rect(cx - 1, 31 + bob, cx + 2, 34 + bob, cyan_glow)
        # Head + sleek swept dark hair + clinical glasses
        hy = 16 + bob
        c.rect(cx - 2, 21 + bob, cx + 2, 25 + bob, skin_sh)
        c.ellipse(cx, hy, 5.0, 5.5, skin)
        c.ellipse(cx + 2, hy + 0.8, 2.6, 3.8, skin_sh)
        c.ellipse(cx - 1, hy - 3.6, 5.6, 3.2, hex_col("#232936"))
        c.rect(cx - 6, hy - 3, cx - 2, hy + 2, hex_col("#232936"))
        # Glasses catching cyan screen glint
        c.rect(cx + 1, hy - 1, cx + 5, hy + 1, cyan_hot)
        c.set(cx + 3, hy, hex_col("#1b2633"))
        # Front arm holding glowing cyan holographic datapad!
        ax, ay = cx + 6 + arm_sw * 0.3, 33 + bob
        c.line(cx + 4, 27 + bob, ax, ay, coat_hi, 3.0)
        c.ellipse(ax + 1, ay + 1, 1.7, 1.7, skin)
        c.rect(ax + 1, ay - 5, ax + 7, ay + 3, tit_dk)
        c.rect(ax + 2, ay - 4, ax + 6, ay + 2, cyan_glow)
        c.line(ax + 3, ay - 2, ax + 5, ay - 2, cyan_hot, 1.0)
        if fi % 2 == 0:
            c.line(ax + 3, ay, ax + 5, ay, cyan_hot, 1.0)

    elif role == "spire_npc_hazmat":
        suit_hi = hex_col("#f0ebd0")
        suit_mid = hex_col("#d4cca8")
        suit_sh = hex_col("#9e9675")
        visor_amb = hex_col("#f2a629")
        visor_hi = hex_col("#fff0a8")
        # Dorsal pressurized bio-containment air tank behind back
        c.rect(cx - 13, 24 + bob, cx - 6, 39 + bob, tit_mid)
        c.rect(cx - 12, 26 + bob, cx - 8, 37 + bob, hex_col("#cfd9e3"))
        c.rect(cx - 12, 29 + bob, cx - 7, 31 + bob, visor_amb)
        # Full sealed bio-containment hazmat torso & dark titanium neck ring
        c.poly([(cx - 8, 24 + bob), (cx + 8, 24 + bob), (cx + 8, 43 + bob), (cx - 8, 43 + bob)], suit_mid)
        c.rect(cx - 7, 25 + bob, cx - 1, 41 + bob, suit_hi)
        c.rect(cx + 3, 25 + bob, cx + 7, 41 + bob, suit_sh)
        c.rect(cx - 6, 22 + bob, cx + 6, 25 + bob, tit_dk)
        c.rect(cx - 8, 38 + bob, cx + 8, 41 + bob, tit_dk)
        c.rect(cx - 3, 29 + bob, cx + 3, 33 + bob, tit_mid)
        c.set(cx + 1, 31 + bob, cyan_glow)
        # Sealed bulbous hazmat helmet with large curved amber-gold reflective visor!
        hy = 15 + bob
        c.ellipse(cx, hy, 6.4, 6.2, suit_mid)
        c.ellipse(cx - 1.5, hy - 2.0, 4.2, 3.4, suit_hi)
        c.ellipse(cx + 2.4, hy, 4.2, 3.8, visor_amb)
        c.ellipse(cx + 3.2, hy - 1.0, 2.0, 1.6, visor_hi)
        # Front gloved arm holding glowing bio-scanner wand
        ax, ay = cx + 6 + arm_sw * 0.35, 34 + bob
        c.line(cx + 4, 27 + bob, ax, ay, suit_hi, 3.2)
        c.ellipse(ax + 1, ay + 1, 2.0, 2.0, tit_dk)
        c.rect(ax + 2, ay - 3, ax + 9, ay + 1, tit_mid)
        c.rect(ax + 7, ay - 2, ax + 10, ay, cyan_glow if fi % 2 == 0 else hex_col("#4cf2a8"))

    else:  # spire_npc_tech_officer
        navy_dk = hex_col("#162133")
        navy_mid = hex_col("#243652")
        navy_hi = hex_col("#354f78")
        white_trim = hex_col("#eaf1f8")
        # Back arm
        c.poly([(cx - 6, 26 + bob), (cx - 10 - arm_sw * 0.4, 37 + bob), (cx - 7 - arm_sw * 0.4, 39 + bob), (cx - 3, 33 + bob)], navy_dk)
        # Crisp dark-navy & white Spire console officer tunic with white shoulder epaulettes
        c.poly([(cx - 7, 24 + bob), (cx + 7, 24 + bob), (cx + 7, 42 + bob), (cx - 7, 42 + bob)], navy_mid)
        c.rect(cx - 6, 25 + bob, cx - 1, 40 + bob, navy_hi)
        c.rect(cx + 2, 25 + bob, cx + 6, 40 + bob, navy_dk)
        # White breast trim, officer chest insignia & shoulder epaulettes
        c.rect(cx - 8, 24 + bob, cx - 4, 26 + bob, white_trim)
        c.rect(cx + 4, 24 + bob, cx + 8, 26 + bob, white_trim)
        c.line(cx - 5, 29 + bob, cx + 5, 29 + bob, white_trim, 1.2)
        c.rect(cx - 7, 38 + bob, cx + 7, 40 + bob, tit_dk)
        c.rect(cx - 1, 38 + bob, cx + 2, 40 + bob, white_trim)
        c.set(cx + 3, 31 + bob, cyan_glow)
        # Head + officer cap / headset mic!
        hy = 16 + bob
        c.rect(cx - 2, 21 + bob, cx + 2, 25 + bob, skin_sh)
        c.ellipse(cx, hy, 5.0, 5.5, skin)
        c.ellipse(cx + 2, hy + 0.8, 2.6, 3.8, skin_sh)
        c.set(cx + 2, hy, hex_col("#161a24"))
        c.set(cx + 4, hy, hex_col("#161a24"))
        # Dark-navy & white peaked Spire officer cap
        c.ellipse(cx - 0.5, hy - 4.0, 6.0, 3.0, navy_mid)
        c.rect(cx - 5, hy - 4, cx + 7, hy - 2, navy_dk)
        c.line(cx - 5, hy - 4, cx + 5, hy - 4, white_trim, 1.0)
        # Dark-titanium comms earpiece on left temple & cyan telemetry mic pip
        c.rect(cx - 5, hy - 1, cx - 3, hy + 2, tit_mid)
        c.line(cx - 3, hy + 2, cx + 1, hy + 3, tit_dk, 1.0)
        c.set(cx + 2, hy + 3, cyan_glow)
        # Front arm holding white-cyan telemetry clipboard
        ax, ay = cx + 6 + arm_sw * 0.35, 34 + bob
        c.line(cx + 4, 27 + bob, ax, ay, navy_hi, 3.0)
        c.ellipse(ax + 1, ay + 1, 1.8, 1.8, skin)
        c.rect(ax + 1, ay - 4, ax + 6, ay + 3, white_trim)
        c.rect(ax + 2, ay - 3, ax + 5, ay + 2, cyan_glow)

    c.apply_outline(OUTLINE)
    c.clamp_feet_to_baseline(65)
    return c


def draw_broker_nyx_frame(anim: str, fi: int, total: int) -> Canvas:
    """
    71x67 Broker Nyx (District 07 Signal Broker — Fix Pass C):
    Hooded weathered rusted-teal cyber-cloak, sharp glowing amber cyber-visor,
    warm amber-ochre scarf, charcoal tactical trousers/boots, and glowing signal deck.
    """
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau
    bob = int(round(math.sin(phase) * (1.1 if anim == "walk" else 0.5)))
    stride = math.sin(phase) * (4.2 if anim == "walk" else 0.0)
    cx = 35

    skin = hex_col("#e0b89c")
    skin_sh = hex_col("#b5896e")
    cloak_dk = hex_col("#192e36")
    cloak_mid = hex_col("#274752")
    cloak_hi = hex_col("#3e6c7a")
    scarf_dk = hex_col("#9e5218")
    scarf_mid = hex_col("#e08826")
    scarf_hi = hex_col("#ffb94a")
    visor_amb = hex_col("#ffae2b")
    visor_hot = hex_col("#fff4bd")
    cyan_deck = hex_col("#54f0ff")
    pants_dk = hex_col("#161b22")
    pants_mid = hex_col("#242d38")
    boot_col = hex_col("#12161c")

    # Legs & boots
    for fx, is_front in ((cx - 4 + stride, False), (cx + 4 - stride, True)):
        pcol = pants_mid if is_front else pants_dk
        c.rect(fx - 2, 43 + bob // 2, fx + 2, 60, pcol)
        c.rect(fx - 2, 60, fx + 3, 64, boot_col)

    # Flared hooded rusted-teal broker trench cloak
    c.poly([
        (cx - 8, 24 + bob),
        (cx + 7, 24 + bob),
        (cx + 10, 52 + bob),
        (cx - 11, 52 + bob),
    ], cloak_mid)
    c.poly([
        (cx - 8, 24 + bob),
        (cx - 1, 24 + bob),
        (cx - 2, 51 + bob),
        (cx - 10, 51 + bob),
    ], cloak_hi)
    c.poly([
        (cx + 2, 25 + bob),
        (cx + 7, 25 + bob),
        (cx + 10, 52 + bob),
        (cx + 3, 52 + bob),
    ], cloak_dk)
    # Amber signal-trim hem along cloak bottom
    c.line(cx - 10, 50 + bob, cx + 9, 50 + bob, scarf_mid, 1.2)

    # Warm amber scarf wrapped at neck with trailing end
    flutter = math.sin(phase) * 1.4
    c.poly([(cx - 12, 27 + bob + flutter), (cx - 5, 23 + bob), (cx - 4, 28 + bob), (cx - 10, 31 + bob + flutter)], scarf_dk)
    c.line(cx - 11, 28 + bob + flutter, cx - 5, 25 + bob, scarf_mid, 1.4)
    c.rect(cx - 6, 22 + bob, cx + 6, 26 + bob, scarf_mid)
    c.line(cx - 5, 23 + bob, cx + 5, 23 + bob, scarf_hi, 1.0)

    # Sharp hooded head + glowing amber cyber-visor slit!
    hy = 16 + bob
    c.poly([
        (cx - 8, hy + 5),
        (cx - 7, hy - 4),
        (cx - 1, hy - 8),
        (cx + 6, hy - 5),
        (cx + 6, hy + 4),
        (cx - 5, hy + 6),
    ], cloak_mid)
    c.line(cx - 6, hy - 4, cx + 4, hy - 6, cloak_hi, 1.5)
    # Shadowed hood interior + face chin
    c.ellipse(cx + 1.8, hy + 0.5, 4.2, 4.6, hex_col("#10171f"))
    c.ellipse(cx + 2.4, hy + 2.0, 3.0, 2.8, skin)
    c.rect(cx + 0.2, hy + 2.4, cx + 2.0, hy + 4.4, skin_sh)
    # Sleek glowing amber cyber-visor
    c.rect(cx - 0.5, hy - 2.0, cx + 6.2, hy + 1.0, hex_col("#19202a"))
    c.rect(cx + 1.0, hy - 1.2, cx + 5.8, hy + 0.3, visor_amb)
    c.rect(cx + 2.6, hy - 1.0, cx + 5.4, hy - 0.1, visor_hot)

    # Front arm holding illuminated signal-breaker holo-deck
    ax, ay = cx + 6, 35 + bob
    c.line(cx + 4, 27 + bob, ax, ay, cloak_hi, 2.8)
    c.rect(ax + 1, ay - 3, ax + 7, ay + 3, hex_col("#182028"))
    c.rect(ax + 2, ay - 2, ax + 6, ay + 2, cyan_deck if fi % 2 == 0 else visor_amb)
    c.line(ax + 4, ay - 4, ax + 8, ay - 8 + int(round(flutter)), visor_amb, 1.1)

    c.apply_outline(OUTLINE)
    c.clamp_feet_to_baseline(65)
    return c


def draw_rourke_portrait() -> Canvas:
    """
    48x48 Crisp Head-Centered Dialogue Portrait for Mechanic Chief Rourke (Fix Pass C):
    Grease-stained brass welder goggles pushed up on forehead, messy dark-brown hair,
    expressive eyes, rugged weathered stubble, industrial orange work collar, and
    oil-stained rusted-teal jumpsuit against a warm copper-amber workshop glow.
    """
    w, h = 48, 48
    c = Canvas(w, h)

    # High-contrast Blade Runner copper-workshop & steel-teal shadow backdrop
    for y in range(h):
        ty = y / float(h - 1)
        br = int(round(22 + ty * 20))
        bg = int(round(28 + ty * 16))
        bb = int(round(36 + ty * 12))
        for x in range(w):
            d_glow = math.hypot((x - 34.0) / 19.0, (y - 16.0) / 17.0)
            gl = max(0.0, 1.0 - d_glow)
            rr = min(255, int(round(br + gl * 64)))
            gg = min(255, int(round(bg + gl * 34)))
            bb2 = min(255, int(round(bb + gl * 10)))
            c.set(x, y, (rr, gg, bb2, 255))

    # Subtle industrial rivet/grid detail in upper corners
    grid_c = hex_col("#334452")
    for yy in range(4, 13, 3):
        c.line(2, yy, 7, yy, grid_c, 1.0)
        c.line(40, yy, 45, yy, grid_c, 1.0)

    suit_dk = hex_col("#1a2b36")
    suit_mid = hex_col("#2c4859")
    suit_hi = hex_col("#436a80")
    oil_smudge = hex_col("#14191f")
    collar_dk = hex_col("#a65018")
    collar_mid = hex_col("#e8842e")
    collar_hi = hex_col("#ffb454")
    skin_hi = hex_col("#f5caa8")
    skin_mid = hex_col("#dea882")
    skin_sh = hex_col("#ad7857")
    stubble = hex_col("#6b4c3b")
    stubble_dk = hex_col("#4a3328")
    hair_dk = hex_col("#261914")
    hair_mid = hex_col("#452d22")
    hair_hi = hex_col("#6e4936")
    brass_dk = hex_col("#543a1f")
    brass_mid = hex_col("#9c6e34")
    brass_hi = hex_col("#d9a452")
    lens_amb = hex_col("#f2a830")
    lens_hot = hex_col("#fff2bd")

    # Oil-stained rusted-teal jumpsuit shoulders (y = 39..46)
    c.poly([(4, 46), (11, 38), (37, 38), (44, 46)], suit_dk)
    c.poly([(7, 46), (12, 39), (28, 39), (25, 46)], suit_mid)
    c.poly([(11, 46), (14, 40), (22, 40), (20, 46)], suit_hi)
    # Grease stain & metallic zipper detail
    c.rect(11, 42, 16, 45, oil_smudge)
    c.line(24, 39, 24, 46, hex_col("#8b99a8"), 1.0)

    # Industrial orange work collar neatly framing lower neck (y = 34..40)
    c.poly([(11, 40), (14, 34), (34, 34), (37, 40)], collar_dk)
    c.poly([(13, 39), (15, 34), (33, 34), (35, 39)], collar_mid)
    c.line(15, 35, 33, 35, collar_hi, 1.2)

    # Strong neck
    c.rect(19, 30, 29, 36, skin_sh)
    c.rect(22, 30, 28, 35, skin_mid)

    # Back messy dark-brown hair silhouette (y = 5..24)
    c.ellipse(23.5, 16.0, 12.6, 11.4, OUTLINE)
    c.ellipse(23.5, 15.8, 11.6, 10.4, hair_dk)
    c.poly([(11, 18), (11, 10), (17, 5), (27, 5), (35, 9), (36, 18), (12, 19)], hair_mid)
    c.line(14, 8, 25, 6, hair_hi, 1.5)
    c.line(23, 6, 33, 9, hair_hi, 1.4)
    c.line(12, 13, 18, 8, hair_hi, 1.2)
    # Sideburns
    c.rect(13, 18, 16, 26, hair_dk)
    c.rect(32, 18, 35, 25, hair_dk)

    # Ears
    c.ellipse(14.0, 23.0, 2.2, 3.0, skin_sh)
    c.ellipse(33.5, 23.0, 2.0, 2.8, skin_mid)

    # Sculpted rugged face centered cleanly in portrait (y = 14..32)
    c.ellipse(24.0, 23.0, 9.0, 9.2, OUTLINE)
    c.ellipse(24.0, 22.9, 8.2, 8.4, skin_mid)
    # Clean neck-chin shadow line (no floating stray outline dot on neck)
    c.rect(20, 32, 28, 34, skin_sh)
    c.rect(22, 32, 27, 34, skin_mid)
    # Shaded left cheek & jaw shadow
    c.poly([(16, 20), (19, 20), (20, 30), (17, 29)], skin_sh)
    # Warm sunlit forehead & cheekbone
    c.ellipse(27.2, 22.8, 3.4, 2.4, skin_hi)
    c.line(24.5, 19.5, 25.5, 24.5, skin_hi, 1.3)  # nose bridge
    c.set(25, 25, skin_sh)  # nose shadow

    # Rugged beard stubble around jaw, chin & upper lip!
    c.poly([(17, 26), (20, 27), (28, 27), (31, 26), (30, 31), (24, 32), (18, 31)], stubble)
    for sx, sy in ((18, 28), (20, 30), (23, 31), (26, 30), (29, 29), (21, 27), (27, 27)):
        c.set(sx, sy, stubble_dk)
    # Slight grease smudge on left cheekbone
    c.line(18, 24, 20, 25, hex_col("#3d312a"), 1.0)
    # Determined mouth line
    c.line(21, 28, 27, 28, hex_col("#4a2d22"), 1.2)
    c.set(22, 29, skin_sh)

    # Expressive thick brows & sharp mechanic eyes (y = 19..22)
    c.line(18, 19, 22, 19.5, hair_dk, 1.5)
    c.line(26, 19.5, 30, 19, hair_dk, 1.5)
    # Left & right eyes with crisp iris + specular glint
    c.rect(18, 21, 22, 22, hex_col("#edf2f5"))
    c.rect(20, 21, 21, 22, hex_col("#242a33"))
    c.set(20, 21, hex_col("#ffffff"))
    c.rect(26, 21, 30, 22, hex_col("#edf2f5"))
    c.rect(28, 21, 29, 22, hex_col("#242a33"))
    c.set(28, 21, hex_col("#ffffff"))

    # SIGNATURE GREASE-STAINED BRASS WELDER GOGGLES PUSHED UP ON FOREHEAD (y = 9..17)!
    c.rect(12, 12, 36, 16, OUTLINE)
    c.rect(13, 13, 35, 15, hex_col("#2a2523"))  # heavy rubber goggle strap
    # Left goggle cup
    c.ellipse(19.0, 13.5, 5.2, 4.4, OUTLINE)
    c.ellipse(19.0, 13.5, 4.3, 3.6, brass_mid)
    c.ellipse(19.0, 13.5, 3.1, 2.5, lens_amb)
    c.ellipse(18.0, 12.6, 1.3, 1.0, lens_hot)
    c.set(21, 15, brass_dk)  # grease smudge on rim
    # Right goggle cup
    c.ellipse(29.0, 13.5, 5.2, 4.4, OUTLINE)
    c.ellipse(29.0, 13.5, 4.3, 3.6, brass_hi)
    c.ellipse(29.0, 13.5, 3.1, 2.5, lens_amb)
    c.ellipse(28.0, 12.6, 1.4, 1.0, lens_hot)
    # Center leather nose bridge strap
    c.rect(23, 12, 25, 15, brass_dk)
    c.set(24, 13, brass_hi)

    # Crisp 1px industrial copper border frame
    frame_c = hex_col("#c27b3a")
    for x in range(w):
        c.set(x, 0, frame_c)
        c.set(x, h - 1, frame_c)
    for y in range(h):
        c.set(0, y, frame_c)
        c.set(w - 1, y, frame_c)
    return c


def draw_nyx_portrait() -> Canvas:
    """
    48x48 Crisp Head-Centered Dialogue Portrait for Broker Nyx (Fix Pass C):
    Hooded weathered rusted-teal cloak, glowing amber cyber-visor slit across eyes,
    sharp sculpted silhouette, and warm burnt-amber scarf tucked cleanly below chin.
    """
    w, h = 48, 48
    c = Canvas(w, h)

    # High-contrast steel-teal shadow & warm sodium-amber rim backdrop
    for y in range(h):
        ty = y / float(h - 1)
        br = int(round(14 + ty * 14))
        bg = int(round(28 + ty * 20))
        bb = int(round(38 + ty * 22))
        for x in range(w):
            d_glow = math.hypot((x - 14.0) / 18.0, (y - 16.0) / 18.0)
            gl = max(0.0, 1.0 - d_glow)
            rr = min(255, int(round(br + gl * 56)))
            gg = min(255, int(round(bg + gl * 36)))
            bb2 = min(255, int(round(bb + gl * 14)))
            c.set(x, y, (rr, gg, bb2, 255))

    # Subtle cyber-signal corner ticks
    sig_c = hex_col("#336270")
    for yy in range(4, 13, 3):
        c.line(2, yy, 6, yy, sig_c, 1.0)
        c.line(41, yy, 45, yy, sig_c, 1.0)

    cloak_dk = hex_col("#152930")
    cloak_mid = hex_col("#254550")
    cloak_hi = hex_col("#3d6d7c")
    cloak_rim = hex_col("#689eab")
    hood_inner = hex_col("#0c141c")
    scarf_dk = hex_col("#8f4714")
    scarf_mid = hex_col("#d97f22")
    scarf_hi = hex_col("#ffb642")
    scarf_glow = hex_col("#ffe6a3")
    skin_hi = hex_col("#f0c9ad")
    skin_mid = hex_col("#d9ab8c")
    skin_sh = hex_col("#a3785f")
    visor_frame = hex_col("#1b2430")
    visor_hi = hex_col("#3a4e66")
    visor_amb = hex_col("#ffad29")
    visor_hot = hex_col("#fff5c2")

    # Cloak shoulders at bottom edge (y = 39..46)
    c.poly([(3, 46), (10, 38), (38, 38), (45, 46)], cloak_dk)
    c.poly([(6, 46), (12, 39), (30, 39), (26, 46)], cloak_mid)
    c.line(10, 40, 22, 40, cloak_hi, 1.4)

    # Outer angular cyber-hood silhouette framing head cleanly (y = 5..39)
    c.poly([
        (8, 39), (7, 21), (11, 10), (19, 5), (29, 5),
        (37, 10), (41, 21), (40, 39),
    ], OUTLINE)
    c.poly([
        (9, 38), (8, 21), (12, 11), (19, 6), (29, 6),
        (36, 11), (40, 21), (39, 38),
    ], cloak_mid)
    # Crisp teal hood fold highlights & warm rim catch
    c.line(11, 14, 19, 7, cloak_rim, 1.5)
    c.line(19, 7, 30, 7, cloak_hi, 1.4)
    c.line(9, 24, 12, 13, cloak_hi, 1.4)
    c.poly([(31, 10), (36, 13), (39, 24), (38, 37), (33, 37)], cloak_dk)

    # Deep shadowed hood interior oval framing face
    c.ellipse(24.0, 21.5, 11.2, 12.2, hood_inner)

    # Warm burnt-amber woven scarf tucked neatly under chin (y = 33..40, NEVER covering face!)
    c.poly([(11, 40), (13, 33), (35, 33), (37, 40)], scarf_dk)
    c.rect(13, 34, 35, 38, scarf_mid)
    c.rect(14, 34, 34, 36, scarf_hi)
    c.line(15, 35, 29, 35, scarf_glow, 1.0)
    c.line(14, 38, 34, 38, scarf_dk, 1.0)

    # Sleek neck shadow & sculpted 3/4 face cleanly centered (y = 14..33)
    c.rect(20, 30, 28, 34, skin_sh)
    c.ellipse(24.0, 23.5, 8.2, 8.6, OUTLINE)
    c.ellipse(24.0, 23.4, 7.5, 7.8, skin_mid)
    # Sharp shaded left cheekbone & bright sunlit right jaw/nose
    c.poly([(16, 21), (20, 21), (21, 30), (18, 29)], skin_sh)
    c.ellipse(27.0, 24.4, 2.8, 2.0, skin_hi)
    c.line(25, 21, 26, 25, skin_hi, 1.1)
    # Composed confident smirk
    c.line(21.5, 28.0, 26.8, 27.6, hex_col("#7d4e42"), 1.1)

    # Dark sleek asymmetrical bangs peeking inside hood above visor
    c.poly([(15, 13), (33, 13), (32, 18), (16, 18)], hex_col("#141a24"))
    c.poly([(17, 15), (23, 15), (21, 19), (18, 18)], hex_col("#243040"))

    # ICONIC GLOWING AMBER CYBER-VISOR WRAPPING ACROSS EYES (y = 17..23)
    c.rect(14, 17, 34, 23, OUTLINE)
    c.rect(15, 18, 33, 22, visor_frame)
    c.line(16, 18, 32, 18, visor_hi, 1.0)
    c.rect(17, 19, 32, 21, scarf_dk)
    c.rect(18, 19, 32, 21, visor_amb)
    c.rect(20, 19, 31, 20, visor_hot)
    c.set(16, 20, hex_col("#5cf4ff"))  # tiny cyan signal-broker telemetry LED on visor temple!

    # Crisp 1px industrial teal-amber border frame
    frame_c = hex_col("#4ba3b5")
    for x in range(w):
        c.set(x, 0, frame_c)
        c.set(x, h - 1, frame_c)
    for y in range(h):
        c.set(0, y, frame_c)
        c.set(w - 1, y, frame_c)
    return c


def draw_elena_portrait() -> Canvas:
    """
    48x48 Crisp Head-Centered Dialogue Portrait for Dr. Elena Vance (Fix Pass D):
    Sharp sterile white lab-coat collar with teal Bio-Lab lapel trim over dark
    slate turtleneck, grounded windswept auburn-chestnut hair, determined eyes,
    and sleek glowing cyan cyber-earpiece / micro-visor glint — zero collar cropping!
    """
    w, h = 48, 48
    c = Canvas(w, h)

    # Sterile clinical slate-teal backdrop with soft ice-cyan Bio-Lab key glow
    for y in range(h):
        ty = y / float(h - 1)
        br = int(round(10 + ty * 12))
        bg = int(round(26 + ty * 20))
        bb = int(round(36 + ty * 22))
        for x in range(w):
            d_glow = math.hypot((x - 34.0) / 19.0, (y - 14.0) / 17.0)
            gl = max(0.0, 1.0 - d_glow)
            rr = min(255, int(round(br + gl * 22)))
            gg = min(255, int(round(bg + gl * 62)))
            bb2 = min(255, int(round(bb + gl * 66)))
            c.set(x, y, (rr, gg, bb2, 255))

    # Subtle clinical telemetry ticks in upper corners
    tick_c = hex_col("#2d6678")
    for yy in range(4, 13, 3):
        c.line(2, yy, 6, yy, tick_c, 1.0)
        c.line(41, yy, 45, yy, tick_c, 1.0)

    coat_hi = hex_col("#f5fafe")
    coat_mid = hex_col("#d4e4f0")
    coat_sh = hex_col("#91acc0")
    shirt_dk = hex_col("#162533")
    shirt_mid = hex_col("#243d52")
    teal_dk = hex_col("#1b9c94")
    teal_hi = hex_col("#46f6e0")
    cyan_glow = hex_col("#62f8ff")
    cyan_hot = hex_col("#e8ffff")
    skin_hi = hex_col("#f8d4ba")
    skin_mid = hex_col("#e8ba9b")
    skin_sh = hex_col("#bd8a6b")
    hair_dk = hex_col("#401b16")
    hair_mid = hex_col("#753226")
    hair_hi = hex_col("#ad513c")
    hair_rim = hex_col("#d47758")

    # Sharp sterile white lab-coat shoulders & lapels (y = 35..46, zero collar cropping!)
    c.poly([(3, 46), (10, 36), (38, 36), (45, 46)], OUTLINE)
    c.poly([(4, 46), (11, 37), (37, 37), (44, 46)], coat_mid)
    c.poly([(5, 46), (11, 37), (22, 37), (20, 46)], coat_hi)
    c.poly([(31, 37), (37, 37), (43, 46), (34, 46)], coat_sh)

    # Dark slate tactical turtleneck center V + teal Bio-Lab lapel trim & security lanyard
    c.poly([(17, 35), (31, 35), (27, 46), (21, 46)], shirt_dk)
    c.poly([(19, 36), (29, 36), (26, 46), (22, 46)], shirt_mid)
    # Crisp raised white lab-coat collar framing turtleneck cleanly
    c.poly([(13, 38), (16, 33), (21, 41), (17, 44)], coat_hi)
    c.poly([(35, 38), (32, 33), (27, 41), (31, 44)], coat_mid)
    c.line(16, 34, 21, 42, teal_hi, 1.1)
    c.line(32, 34, 27, 42, teal_dk, 1.1)
    c.line(24, 37, 24, 45, teal_hi, 1.0)
    c.rect(23, 43, 25, 45, cyan_glow)

    # Back windswept auburn-chestnut hair silhouette framing neck & shoulders (y = 5..35)
    c.poly([
        (11, 34), (10, 18), (13, 8), (20, 5), (29, 5),
        (35, 9), (37, 19), (35, 34), (13, 35),
    ], OUTLINE)
    c.poly([
        (12, 33), (11, 18), (14, 9), (20, 6), (29, 6),
        (34, 10), (36, 19), (34, 33), (14, 34),
    ], hair_dk)
    c.poly([(12, 18), (15, 9), (28, 7), (34, 11), (35, 22), (13, 22)], hair_mid)
    # Sweeping hair highlights & lower strands framing collar cleanly
    c.poly([(12, 22), (16, 22), (15, 33), (12, 31)], hair_mid)
    c.poly([(32, 22), (35, 22), (34, 32), (31, 33)], hair_dk)
    c.line(15, 9, 27, 7, hair_hi, 1.5)
    c.line(18, 8, 29, 9, hair_rim, 1.1)

    # Slender neck
    c.rect(20, 30, 28, 36, skin_sh)
    c.rect(22, 30, 27, 35, skin_mid)

    # Sculpted expressive face cleanly centered (y = 12..32)
    c.ellipse(24.0, 22.4, 8.4, 9.2, OUTLINE)
    c.ellipse(24.0, 22.3, 7.6, 8.4, skin_mid)
    # Soft left-cheek shadow & warm right-cheek / nose key highlight
    c.poly([(16, 20), (19, 20), (20, 29), (18, 28)], skin_sh)
    c.ellipse(27.0, 23.6, 3.0, 2.2, skin_hi)
    c.ellipse(22.5, 16.5, 3.6, 1.8, skin_hi)
    c.line(24.2, 20.0, 24.8, 24.2, skin_hi, 1.1)
    c.set(24, 25, skin_sh)

    # Grounded asymmetrical auburn bangs sweeping across upper forehead (y = 10..16)
    c.poly([(15, 13), (24, 10), (33, 12), (32, 16), (25, 14), (16, 17)], hair_mid)
    c.line(17, 12, 27, 11, hair_hi, 1.2)
    c.line(25, 12, 32, 14, hair_dk, 1.1)

    # Determined eyebrows & expressive focused eyes (y = 18..22)
    c.line(18, 18.5, 22, 19.2, hair_dk, 1.2)
    c.line(26, 19.2, 30, 18.5, hair_dk, 1.2)
    # Left eye
    c.rect(18, 20, 22, 22, hex_col("#f2f7fa"))
    c.rect(19, 20, 21, 22, hex_col("#1b4a5e"))
    c.set(20, 21, hex_col("#101824"))
    c.set(19, 20, hex_col("#ffffff"))
    # Right eye
    c.rect(26, 20, 30, 22, hex_col("#f2f7fa"))
    c.rect(27, 20, 29, 22, hex_col("#1b4a5e"))
    c.set(28, 21, hex_col("#101824"))
    c.set(27, 20, hex_col("#ffffff"))

    # Resolute focused mouth
    c.line(21.5, 27.6, 26.5, 27.6, hex_col("#9e5c56"), 1.2)
    c.set(23, 28, skin_sh)

    # Sleek brushed-titanium cyber-earpiece & translucent cyan micro-visor glint on right temple!
    c.rect(31, 18, 35, 25, OUTLINE)
    c.rect(32, 19, 34, 24, hex_col("#6c8296"))
    c.set(33, 20, cyan_glow)
    c.set(33, 22, teal_hi)
    # Translucent cyan micro-visor telemetry lens glinting cleanly across right eye outer corner
    c.line(26, 19, 32, 19, cyan_glow, 1.0)
    c.line(26, 23, 32, 23, teal_hi, 1.0)
    c.set(31, 20, cyan_hot)
    c.set(31, 21, cyan_glow)
    c.set(30, 20, cyan_hot)

    # Crisp 1px clinical teal-cyan border frame
    frame_c = hex_col("#46e8d8")
    for x in range(w):
        c.set(x, 0, frame_c)
        c.set(x, h - 1, frame_c)
    for y in range(h):
        c.set(0, y, frame_c)
        c.set(w - 1, y, frame_c)
    return c


def draw_director_vex_portrait() -> Canvas:
    """
    48x48 Crisp Head-Centered Dialogue / Holo Portrait for Director Vex // Lazarus Prime (Fix Pass D):
    Menacing high-collar corporate obsidian-titanium armor, twin swept executive crest accents,
    glowing crimson cyber-optic eye, and crisp silver-gray architectural face shading.
    """
    w, h = 48, 48
    c = Canvas(w, h)

    # High-contrast obsidian-crimson Reactor Core backdrop
    for y in range(h):
        ty = y / float(h - 1)
        br = int(round(14 + ty * 14))
        bg = int(round(12 + ty * 8))
        bb = int(round(20 + ty * 10))
        for x in range(w):
            d_glow = math.hypot((x - 24.0) / 21.0, (y - 16.0) / 18.0)
            gl = max(0.0, 1.0 - d_glow)
            rr = min(255, int(round(br + gl * 78)))
            gg = min(255, int(round(bg + gl * 18)))
            bb2 = min(255, int(round(bb + gl * 26)))
            c.set(x, y, (rr, gg, bb2, 255))

    # Subtle crimson SpireCorp HUD ticks in upper corners
    tick_c = hex_col("#6b2434")
    for yy in range(4, 13, 3):
        c.line(2, yy, 6, yy, tick_c, 1.0)
        c.line(41, yy, 45, yy, tick_c, 1.0)

    armor_dk = hex_col("#111620")
    armor_mid = hex_col("#242e3d")
    armor_hi = hex_col("#53647a")
    armor_rim = hex_col("#8ea4bd")
    crim_dk = hex_col("#8a1426")
    crim_mid = hex_col("#ff2644")
    crim_hot = hex_col("#ffb8c4")
    skin_hi = hex_col("#cfd9e3")
    skin_mid = hex_col("#9eabb8")
    skin_sh = hex_col("#626f7e")
    hair_dk = hex_col("#1a202c")
    hair_mid = hex_col("#3a4659")
    hair_hi = hex_col("#76879e")

    # Twin swept dark-crimson executive cyber-crests behind high collar (echoing Lazarus Prime boss!)
    c.poly([(7, 25), (4, 8), (11, 14), (13, 27)], OUTLINE)
    c.poly([(8, 24), (6, 10), (10, 15), (12, 26)], crim_dk)
    c.line(7, 11, 10, 22, crim_mid, 1.0)
    c.poly([(41, 25), (44, 8), (37, 14), (35, 27)], OUTLINE)
    c.poly([(40, 24), (42, 10), (38, 15), (36, 26)], crim_dk)
    c.line(41, 11, 38, 22, crim_mid, 1.0)

    # Heavy high-collar corporate obsidian-titanium shoulders & armored gorget (y = 30..46)
    c.poly([(2, 46), (8, 33), (14, 28), (34, 28), (40, 33), (46, 46)], OUTLINE)
    c.poly([(3, 46), (9, 34), (15, 29), (33, 29), (39, 34), (45, 46)], armor_mid)
    # Crisp architectural silver-gray bevel highlights on left pauldron & high collar rims
    c.poly([(4, 46), (9, 35), (18, 35), (16, 46)], armor_hi)
    c.line(9, 34, 15, 29, armor_rim, 1.3)
    c.line(39, 34, 33, 29, armor_hi, 1.2)
    c.poly([(30, 35), (39, 35), (44, 46), (32, 46)], armor_dk)
    # Glowing crimson executive collar power conduits & sternum core
    c.line(14, 31, 19, 43, crim_mid, 1.3)
    c.line(34, 31, 29, 43, crim_mid, 1.3)
    c.rect(22, 41, 26, 45, armor_dk)
    c.rect(23, 42, 25, 44, crim_mid)
    c.set(24, 43, crim_hot)

    # Dark armored neck brace
    c.rect(19, 29, 29, 36, armor_dk)
    c.line(21, 33, 27, 33, armor_hi, 1.0)

    # Sleek swept-back silver-slate executive hair & cranial crown (y = 6..23)
    c.poly([
        (13, 21), (13, 11), (18, 6), (30, 6), (35, 11), (35, 21),
    ], OUTLINE)
    c.poly([
        (14, 20), (14, 12), (19, 7), (29, 7), (34, 12), (34, 20),
    ], hair_dk)
    c.poly([(15, 14), (19, 8), (29, 8), (33, 14), (24, 12)], hair_mid)
    c.line(18, 9, 29, 9, hair_hi, 1.3)
    c.line(16, 12, 22, 10, armor_rim, 1.0)

    # Angular severe face with crisp silver-gray architectural shading (y = 13..32)
    c.poly([
        (16, 15), (32, 15), (32, 27), (27, 32), (21, 32), (16, 27),
    ], OUTLINE)
    c.poly([
        (17, 15), (31, 15), (31, 26), (27, 31), (21, 31), (17, 26),
    ], skin_mid)
    # Sleek widow's-peak executive hairline framing upper forehead
    c.poly([(16, 13), (32, 13), (32, 16), (25, 15), (24, 17), (23, 15), (16, 16)], hair_dk)
    c.line(18, 14, 29, 14, hair_mid, 1.0)
    # Sharp architectural shadow plane on right jaw & bright silver-gray key plane on left cheek
    c.poly([(25, 16), (31, 16), (31, 26), (26, 31), (24, 24)], skin_sh)
    c.poly([(17, 16), (23, 16), (23, 25), (18, 24)], skin_hi)
    c.line(24, 18, 24, 24, skin_hi, 1.1)
    c.set(24, 25, armor_dk)

    # Metallic cybernetic cheek-plate seam on right side of face (integrating crimson optic!)
    c.poly([(26, 18), (32, 18), (31, 26), (27, 26)], armor_mid)
    c.line(26, 18, 27, 26, armor_rim, 1.0)
    c.line(27, 26, 31, 26, armor_dk, 1.0)

    # Severe angled eyebrows
    c.line(17, 18.5, 22.5, 20.0, armor_dk, 1.5)
    c.line(25.5, 20.0, 31, 18.5, armor_dk, 1.5)

    # Left eye: cold piercing steel-cyan iris
    c.rect(18, 20, 22, 22, hex_col("#dde8f2"))
    c.rect(20, 20, 21, 22, hex_col("#1b2a3c"))
    c.set(20, 20, hex_col("#ffffff"))

    # Right eye: MENACING GLOWING CRIMSON CYBER-OPTIC EYE!
    c.rect(26, 19, 31, 23, armor_dk)
    c.rect(27, 20, 30, 22, crim_dk)
    c.rect(27, 20, 30, 21, crim_mid)
    c.set(28, 20, crim_hot)
    c.set(29, 20, hex_col("#ffffff"))

    # Cold ruthless executive mouth & chin bevel
    c.line(20.5, 27.5, 27.5, 27.5, armor_dk, 1.3)
    c.line(22, 29, 26, 29, skin_sh, 1.0)

    # Crisp 1px crimson-steel border frame
    frame_c = hex_col("#e03448")
    for x in range(w):
        c.set(x, 0, frame_c)
        c.set(x, h - 1, frame_c)
    for y in range(h):
        c.set(0, y, frame_c)
        c.set(w - 1, y, frame_c)
    return c


def main() -> None:
    spire_only = "--spire-only" in sys.argv
    d07_only = "--d07-only" in sys.argv
    D07_DIR.mkdir(parents=True, exist_ok=True)
    SPIRE_DIR.mkdir(parents=True, exist_ok=True)
    generated: List[str] = []

    humanoid_enemy_anims = {
        "idle": 4,
        "walk": 6,
        "attack": 5,
        "attack_heavy": 5,
        "hurt": 2,
        "stunned": 2,
        "death": 5,
    }
    drone_anims = {
        "idle": 4,
        "walk": 4,
        "attack": 4,
        "hurt": 2,
        "stunned": 2,
        "death": 5,
    }

    if not spire_only:
        # --- District 07 Enemies ---
        for aname, fcount in humanoid_enemy_anims.items():
            frames = [draw_d07_marauder_frame(aname, i, fcount) for i in range(fcount)]
            out_p = D07_DIR / f"d07_marauder_{aname}.png"
            save_strip(out_p, frames)
            generated.append(str(out_p.relative_to(ROOT_DIR)))

        for aname, fcount in drone_anims.items():
            frames = [draw_d07_industrial_drone_frame(aname, i, fcount) for i in range(fcount)]
            out_p = D07_DIR / f"d07_industrial_drone_{aname}.png"
            save_strip(out_p, frames)
            generated.append(str(out_p.relative_to(ROOT_DIR)))

        # --- District 07 Named Broker Nyx + Ambient NPCs ---
        nyx_idle = [draw_broker_nyx_frame("idle", i, 4) for i in range(4)]
        nyx_walk = [draw_broker_nyx_frame("walk", i, 6) for i in range(6)]
        save_strip(D07_DIR / "broker_nyx_idle.png", nyx_idle)
        save_strip(D07_DIR / "broker_nyx_walk.png", nyx_walk)
        generated.extend([
            str((D07_DIR / "broker_nyx_idle.png").relative_to(ROOT_DIR)),
            str((D07_DIR / "broker_nyx_walk.png").relative_to(ROOT_DIR)),
        ])

        for role in ("d07_npc_mechanic", "d07_npc_ramen_chef", "d07_npc_scavenger", "d07_npc_commuter_mask"):
            idle_frames = [draw_d07_npc_frame(role, "idle", i, 4) for i in range(4)]
            walk_frames = [draw_d07_npc_frame(role, "walk", i, 6) for i in range(6)]
            save_strip(D07_DIR / f"{role}_idle.png", idle_frames)
            save_strip(D07_DIR / f"{role}_walk.png", walk_frames)
            generated.extend([
                str((D07_DIR / f"{role}_idle.png").relative_to(ROOT_DIR)),
                str((D07_DIR / f"{role}_walk.png").relative_to(ROOT_DIR)),
            ])

        # --- District 07 Dedicated 48x48 Dialogue Portraits (Chief Rourke & Broker Nyx) ---
        rourke_p = draw_rourke_portrait()
        save_png_raw(D07_DIR / "rourke_portrait.png", rourke_p.w, rourke_p.h, rourke_p.px)
        nyx_p = draw_nyx_portrait()
        save_png_raw(D07_DIR / "nyx_portrait.png", nyx_p.w, nyx_p.h, nyx_p.px)
        generated.extend([
            str((D07_DIR / "rourke_portrait.png").relative_to(ROOT_DIR)),
            str((D07_DIR / "nyx_portrait.png").relative_to(ROOT_DIR)),
        ])

    if not d07_only:
        # --- Syndicate Spire Enemies ---
        for aname, fcount in humanoid_enemy_anims.items():
            frames = [draw_spire_specops_frame(aname, i, fcount) for i in range(fcount)]
            out_p = SPIRE_DIR / f"spire_specops_{aname}.png"
            save_strip(out_p, frames)
            generated.append(str(out_p.relative_to(ROOT_DIR)))

        for aname, fcount in humanoid_enemy_anims.items():
            frames = [draw_spire_aegis_shieldbearer_frame(aname, i, fcount) for i in range(fcount)]
            out_p = SPIRE_DIR / f"spire_aegis_shieldbearer_{aname}.png"
            save_strip(out_p, frames)
            generated.append(str(out_p.relative_to(ROOT_DIR)))

        for aname, fcount in drone_anims.items():
            frames = [draw_spire_sentry_drone_frame(aname, i, fcount) for i in range(fcount)]
            out_p = SPIRE_DIR / f"spire_sentry_drone_{aname}.png"
            save_strip(out_p, frames)
            generated.append(str(out_p.relative_to(ROOT_DIR)))

        # --- Syndicate Spire Named Whistleblower (Dr. Elena Vance) & Background Personnel NPCs ---
        elena_idle = [draw_spire_elena_frame("idle", i, 4) for i in range(4)]
        elena_walk = [draw_spire_elena_frame("walk", i, 6) for i in range(6)]
        save_strip(SPIRE_DIR / "spire_npc_elena_idle.png", elena_idle)
        save_strip(SPIRE_DIR / "spire_npc_elena_walk.png", elena_walk)
        generated.extend([
            str((SPIRE_DIR / "spire_npc_elena_idle.png").relative_to(ROOT_DIR)),
            str((SPIRE_DIR / "spire_npc_elena_walk.png").relative_to(ROOT_DIR)),
        ])

        for role in ("spire_npc_scientist", "spire_npc_hazmat", "spire_npc_tech_officer"):
            idle_frames = [draw_spire_npc_frame(role, "idle", i, 4) for i in range(4)]
            walk_frames = [draw_spire_npc_frame(role, "walk", i, 6) for i in range(6)]
            save_strip(SPIRE_DIR / f"{role}_idle.png", idle_frames)
            save_strip(SPIRE_DIR / f"{role}_walk.png", walk_frames)
            generated.extend([
                str((SPIRE_DIR / f"{role}_idle.png").relative_to(ROOT_DIR)),
                str((SPIRE_DIR / f"{role}_walk.png").relative_to(ROOT_DIR)),
            ])

        # --- Syndicate Spire Dedicated 48x48 Dialogue & Holo Portraits (Dr. Elena Vance & Director Vex) ---
        elena_p = draw_elena_portrait()
        save_png_raw(SPIRE_DIR / "elena_portrait.png", elena_p.w, elena_p.h, elena_p.px)
        vex_p = draw_director_vex_portrait()
        save_png_raw(SPIRE_DIR / "director_vex_portrait.png", vex_p.w, vex_p.h, vex_p.px)
        generated.extend([
            str((SPIRE_DIR / "elena_portrait.png").relative_to(ROOT_DIR)),
            str((SPIRE_DIR / "director_vex_portrait.png").relative_to(ROOT_DIR)),
        ])

    print(f"Generated {len(generated)} faction sprite assets under {OUT_ROOT}")


if __name__ == "__main__":
    main()
