#!/usr/bin/env python3
"""
Port Sector 07 (District 07) Harbor-Themed Gritty HD-2D Pixel-Art Generator.
Generates crisp 71x67 humanoid sprites (baseline y=65, 1px #050912 outline, matching
Vex & Kairo proportions) and animated harbor seabird frames for Port Sector 07:

  assets/sprites/factions/d07/
    - d07_npc_dockworker_{idle,walk}.png      (71x67, high-vis orange vest, hard hat, clipboard)
    - d07_npc_sailor_{idle,walk}.png          (71x67, navy peacoat, knit beanie, coiled rope)
    - d07_npc_customs_broker_{idle,walk}.png  (71x67, charcoal trench, peaked port cap, datapad)
    - d07_npc_crane_tech_{idle,walk}.png      (71x67, slate coveralls, harness, headlamp, radio)
    - d07_harbor_seagull.png                  (128x16, 4x 32x16 wing-flap strip)

Pure Python stdlib (zlib + struct + math).
"""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path
from typing import List, Tuple

ROOT_DIR = Path(__file__).resolve().parent.parent
D07_DIR = ROOT_DIR / "assets" / "sprites" / "factions" / "d07"

RGBA = Tuple[int, int, int, int]
TRANSPARENT: RGBA = (0, 0, 0, 0)
OUTLINE: RGBA = (0x05, 0x09, 0x12, 255)


def hex_col(h: str, a: int = 255) -> RGBA:
    s = h.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


class Canvas:
    def __init__(self, w: int, h: int) -> None:
        self.w = w
        self.h = h
        self.px: List[RGBA] = [TRANSPARENT] * (w * h)

    def get(self, x: int, y: int) -> RGBA:
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y * self.w + x]
        return TRANSPARENT

    def set(self, x: float, y: float, col: RGBA) -> None:
        ix = int(round(x))
        iy = int(round(y))
        if 0 <= ix < self.w and 0 <= iy < self.h and col[3] > 0:
            self.px[iy * self.w + ix] = col

    def rect(self, x0: float, y0: float, x1: float, y1: float, col: RGBA) -> None:
        ix0 = max(0, int(round(min(x0, x1))))
        ix1 = min(self.w - 1, int(round(max(x0, x1))))
        iy0 = max(0, int(round(min(y0, y1))))
        iy1 = min(self.h - 1, int(round(max(y0, y1))))
        for y in range(iy0, iy1 + 1):
            for x in range(ix0, ix1 + 1):
                self.set(x, y, col)

    def ellipse(self, cx: float, cy: float, rx: float, ry: float, col: RGBA) -> None:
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
                    self.set(x, y, col)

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
                    t = (fy - y1) / (y2 - y1)
                    xs.append(x1 + t * (x2 - x1))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                x_start = max(0, int(math.ceil(xs[i] - 0.5)))
                x_end = min(self.w - 1, int(math.floor(xs[i + 1] - 0.5)))
                for x in range(x_start, x_end + 1):
                    self.set(x, y, col)

    def add_outline(self, outline_col: RGBA = OUTLINE) -> None:
        to_mark: List[Tuple[int, int]] = []
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y * self.w + x][3] > 0:
                    continue
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if 0 <= nx < self.w and 0 <= ny < self.h:
                        if self.px[ny * self.w + nx][3] >= 200:
                            to_mark.append((x, y))
                            break
        for x, y in to_mark:
            self.px[y * self.w + x] = outline_col


def save_png(path: Path, w: int, h: int, px: List[RGBA]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    rows = bytearray()
    for y in range(h):
        rows.append(0)
        base = y * w
        for x in range(w):
            r, g, b, a = px[base + x]
            rows.extend((r, g, b, a))

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(rows), 9)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    path.write_bytes(png)


def save_strip(path: Path, frames: List[Canvas]) -> None:
    fw, fh = frames[0].w, frames[0].h
    total_w = fw * len(frames)
    out: List[RGBA] = [TRANSPARENT] * (total_w * fh)
    for fi, fr in enumerate(frames):
        ox = fi * fw
        for y in range(fh):
            for x in range(fw):
                out[y * total_w + ox + x] = fr.px[y * fw + x]
    save_png(path, total_w, fh, out)


def draw_harbor_npc_frame(role: str, anim: str, fi: int, total: int) -> Canvas:
    c = Canvas(71, 67)
    t = fi / float(max(1, total))
    phase = t * math.tau
    bob = int(round(math.sin(phase) * (1.15 if anim == "walk" else 0.50)))
    stride = math.sin(phase) * (4.3 if anim == "walk" else 0.0)
    arm_sw = math.sin(phase + math.pi) * (2.8 if anim == "walk" else 0.45)
    cx = 35

    skin = hex_col("#e4b896")
    skin_sh = hex_col("#bd8d6c")
    boot_dk = hex_col("#161a21")
    boot_sole = hex_col("#2d343e")
    metal_hi = hex_col("#a6b4c4")

    # Legs & grounded steel-toe boots (baseline y=65)
    l_fx = cx - 4 + stride
    r_fx = cx + 4 - stride
    l_lift = max(0.0, -math.cos(phase) * 2.0) if anim == "walk" else 0.0
    r_lift = max(0.0, math.cos(phase) * 2.0) if anim == "walk" else 0.0

    leg_pal = {
        "d07_npc_dockworker": (hex_col("#242c36"), hex_col("#33404f")),
        "d07_npc_sailor": (hex_col("#192330"), hex_col("#253447")),
        "d07_npc_customs_broker": (hex_col("#1f242c"), hex_col("#2d3440")),
        "d07_npc_crane_tech": (hex_col("#233340"), hex_col("#334a5c")),
    }
    leg_dk, leg_hi = leg_pal[role]
    for fx, lift, is_front in ((l_fx, l_lift, False), (r_fx, r_lift, True)):
        fy = 64 - lift
        hx = cx + (2 if is_front else -2)
        c.poly([(hx - 3, 41 + bob), (hx + 3, 41 + bob), (fx + 3, fy - 4), (fx - 3, fy - 4)], leg_hi if is_front else leg_dk)
        c.rect(fx - 3, fy - 4, fx + 4, fy, boot_dk)
        c.line(fx - 3, fy, fx + 4, fy, boot_sole, 1.0)

    if role == "d07_npc_dockworker":
        hoodie_dk = hex_col("#1d2630")
        hoodie_hi = hex_col("#2c3947")
        vest_mid = hex_col("#e0681c")
        vest_hi = hex_col("#ff8d2c")
        vest_sh = hex_col("#a64412")
        refl = hex_col("#dce8f0")
        hat_y = hex_col("#f0ba2c")
        hat_hi = hex_col("#ffe070")
        hat_sh = hex_col("#b57e16")

        # Back arm
        c.poly([(cx - 6, 26 + bob), (cx - 10 - arm_sw * 0.45, 37 + bob), (cx - 7 - arm_sw * 0.45, 39 + bob), (cx - 3, 33 + bob)], hoodie_dk)
        # Torso dark work hoodie + high-visibility orange safety vest with silver reflective bands
        c.poly([(cx - 7, 24 + bob), (cx + 7, 24 + bob), (cx + 7, 43 + bob), (cx - 7, 43 + bob)], vest_mid)
        c.rect(cx - 6, 25 + bob, cx - 1, 41 + bob, vest_hi)
        c.rect(cx + 2, 25 + bob, cx + 6, 41 + bob, vest_sh)
        # Center zip & two crisp reflective silver horizontal strips + vertical shoulder stripes
        c.line(cx, 25 + bob, cx, 42 + bob, hoodie_dk, 1.0)
        c.rect(cx - 7, 30 + bob, cx + 7, 31 + bob, refl)
        c.rect(cx - 7, 36 + bob, cx + 7, 37 + bob, refl)
        c.rect(cx - 4, 24 + bob, cx - 3, 30 + bob, refl)
        c.rect(cx + 3, 24 + bob, cx + 4, 30 + bob, refl)
        # Utility belt
        c.rect(cx - 7, 40 + bob, cx + 7, 42 + bob, hex_col("#262220"))
        # Head + bright yellow safety hard hat with front brim
        hy = 16 + bob
        c.rect(cx - 2, 21 + bob, cx + 2, 24 + bob, skin_sh)
        c.ellipse(cx, hy, 5.1, 5.4, skin)
        c.ellipse(cx + 2, hy + 0.8, 2.7, 3.8, skin_sh)
        c.set(cx + 2, hy + 1, hex_col("#14171d"))
        c.set(cx + 4, hy + 1, hex_col("#14171d"))
        # Hard hat dome + rib + visor brim
        c.ellipse(cx, hy - 3.6, 6.2, 4.0, hat_y)
        c.ellipse(cx - 1.4, hy - 5.0, 3.4, 2.0, hat_hi)
        c.rect(cx - 6, hy - 3, cx + 8, hy - 1, hat_sh)
        c.line(cx - 5, hy - 2, cx + 7, hy - 2, hat_y, 1.0)
        # Front arm holding cargo manifest clipboard
        ax, ay = cx + 6 + arm_sw * 0.45, 34 + bob
        c.line(cx + 4, 27 + bob, ax, ay, hoodie_hi, 3.2)
        c.ellipse(ax + 1, ay + 1, 1.8, 1.8, skin)
        # Brown clipboard + crisp white manifest sheet
        c.rect(ax + 1, ay - 5, ax + 8, ay + 4, hex_col("#6e492c"))
        c.rect(ax + 2, ay - 3, ax + 7, ay + 3, hex_col("#e6ecf0"))
        c.line(ax + 3, ay - 1, ax + 6, ay - 1, hex_col("#4b6072"), 1.0)
        c.line(ax + 3, ay + 1, ax + 6, ay + 1, hex_col("#4b6072"), 1.0)
        c.rect(ax + 3, ay - 5, ax + 6, ay - 4, metal_hi)

    elif role == "d07_npc_sailor":
        coat_mid = hex_col("#1c2f45")
        coat_hi = hex_col("#2c4663")
        coat_sh = hex_col("#121f2e")
        scarf = hex_col("#9c422c")
        beanie_mid = hex_col("#a83c2a")
        beanie_hi = hex_col("#d1563b")
        rope_hi = hex_col("#c8a872")
        rope_sh = hex_col("#8f7245")

        # Back arm
        c.poly([(cx - 6, 26 + bob), (cx - 10 - arm_sw * 0.4, 38 + bob), (cx - 7 - arm_sw * 0.4, 40 + bob), (cx - 3, 33 + bob)], coat_sh)
        # Heavy navy double-breasted wool peacoat down to upper thigh
        c.poly([(cx - 8, 24 + bob), (cx + 8, 24 + bob), (cx + 9, 48 + bob), (cx - 8, 48 + bob)], coat_mid)
        c.rect(cx - 7, 25 + bob, cx - 1, 46 + bob, coat_hi)
        c.rect(cx + 2, 25 + bob, cx + 8, 46 + bob, coat_sh)
        # Turned-up collar & weathered rust wool scarf
        c.rect(cx - 6, 22 + bob, cx + 6, 26 + bob, scarf)
        # Double-breasted brass buttons
        for by in (29, 34, 39):
            c.set(cx - 1, by + bob, hex_col("#e0b254"))
            c.set(cx + 3, by + bob, hex_col("#e0b254"))
        # Coiled hemp mooring rope slung across chest/shoulder!
        c.line(cx - 6, 24 + bob, cx + 5, 38 + bob, rope_hi, 2.4)
        c.line(cx - 5, 25 + bob, cx + 6, 39 + bob, rope_sh, 1.3)
        c.ellipse(cx - 7, 36 + bob, 3.2, 4.2, rope_hi)
        c.ellipse(cx - 7, 36 + bob, 1.6, 2.4, coat_sh)
        # Rugged bearded face + crimson knit watchman beanie
        hy = 16 + bob
        c.rect(cx - 2, 21 + bob, cx + 2, 24 + bob, skin_sh)
        c.ellipse(cx, hy, 5.1, 5.4, skin)
        c.ellipse(cx + 2, hy + 0.8, 2.7, 3.8, skin_sh)
        # Salty weathered beard
        c.rect(cx - 1, hy + 2, cx + 5, hy + 6, hex_col("#4d3c32"))
        c.set(cx + 2, hy, hex_col("#14171d"))
        c.set(cx + 4, hy, hex_col("#14171d"))
        # Knit beanie with folded rib cuff
        c.ellipse(cx - 0.5, hy - 4.0, 5.8, 4.0, beanie_mid)
        c.ellipse(cx - 1.5, hy - 5.0, 3.2, 2.0, beanie_hi)
        c.rect(cx - 6, hy - 3, cx + 5, hy - 1, hex_col("#7d2b1d"))
        # Front arm holding lantern/rigging hook
        ax, ay = cx + 6 + arm_sw * 0.5, 35 + bob
        c.line(cx + 4, 27 + bob, ax, ay, coat_hi, 3.3)
        c.ellipse(ax + 1, ay + 1, 1.8, 1.8, skin)
        c.rect(ax + 1, ay + 2, ax + 5, ay + 7, hex_col("#2b3640"))
        c.rect(ax + 2, ay + 3, ax + 4, ay + 6, hex_col("#ffb44c"))

    elif role == "d07_npc_customs_broker":
        coat_mid = hex_col("#27303b")
        coat_hi = hex_col("#394657")
        coat_sh = hex_col("#181e26")
        brass = hex_col("#e0b24a")
        cap_dk = hex_col("#18222e")
        cap_hi = hex_col("#2b3b4d")

        # Back arm
        c.poly([(cx - 6, 26 + bob), (cx - 10 - arm_sw * 0.4, 38 + bob), (cx - 7 - arm_sw * 0.4, 40 + bob), (cx - 3, 33 + bob)], coat_sh)
        # Long maritime customs trenchcoat with brass badge & dark waist belt
        c.poly([(cx - 8, 24 + bob), (cx + 8, 24 + bob), (cx + 10, 52 + bob), (cx - 9, 52 + bob)], coat_mid)
        c.rect(cx - 7, 25 + bob, cx - 1, 50 + bob, coat_hi)
        c.rect(cx + 2, 25 + bob, cx + 8, 50 + bob, coat_sh)
        c.rect(cx - 8, 37 + bob, cx + 8, 39 + bob, hex_col("#12161c"))
        c.rect(cx, 37 + bob, cx + 2, 39 + bob, brass)
        # Port Authority brass badge & crisp cyan collar strip
        c.rect(cx - 5, 23 + bob, cx + 5, 25 + bob, hex_col("#3a6a78"))
        c.rect(cx + 2, 28 + bob, cx + 4, 30 + bob, brass)
        # Head + peaked maritime officer cap
        hy = 16 + bob
        c.rect(cx - 2, 21 + bob, cx + 2, 24 + bob, skin_sh)
        c.ellipse(cx, hy, 5.0, 5.4, skin)
        c.ellipse(cx + 2, hy + 0.8, 2.6, 3.8, skin_sh)
        c.set(cx + 2, hy, hex_col("#14171d"))
        c.set(cx + 4, hy, hex_col("#14171d"))
        # Peaked port cap with gold band
        c.poly([(cx - 6, hy - 3), (cx + 6, hy - 3), (cx + 5, hy - 7), (cx - 5, hy - 7)], cap_hi)
        c.rect(cx - 6, hy - 3, cx + 8, hy - 1, cap_dk)
        c.line(cx - 5, hy - 3, cx + 5, hy - 3, brass, 1.0)
        # Front arm holding glowing cyan-amber maritime manifest scanner pad
        ax, ay = cx + 6 + arm_sw * 0.35, 34 + bob
        c.line(cx + 4, 27 + bob, ax, ay, coat_hi, 3.0)
        c.ellipse(ax + 1, ay + 1, 1.7, 1.7, skin)
        c.rect(ax + 1, ay - 3, ax + 7, ay + 3, hex_col("#1c242e"))
        c.rect(ax + 2, ay - 2, ax + 6, ay + 2, hex_col("#5ce8f2"))
        c.line(ax + 2, ay, ax + 6, ay, hex_col("#ffbe5c"), 1.0)

    else:  # d07_npc_crane_tech
        suit_mid = hex_col("#294152")
        suit_hi = hex_col("#3a5c73")
        suit_sh = hex_col("#192936")
        harness = hex_col("#f0c430")
        hat_w = hex_col("#d9e2ea")
        hat_sh = hex_col("#96a6b5")

        # Back arm
        c.poly([(cx - 6, 26 + bob), (cx - 10 - arm_sw * 0.45, 37 + bob), (cx - 7 - arm_sw * 0.45, 39 + bob), (cx - 3, 33 + bob)], suit_sh)
        # Oil-stained petrol-blue coveralls + high-vis yellow climbing safety harness
        c.poly([(cx - 7, 24 + bob), (cx + 7, 24 + bob), (cx + 7, 43 + bob), (cx - 7, 43 + bob)], suit_mid)
        c.rect(cx - 6, 25 + bob, cx - 1, 41 + bob, suit_hi)
        c.rect(cx + 2, 25 + bob, cx + 6, 41 + bob, suit_sh)
        # Climbing safety harness X-straps + waist rig + steel D-ring
        c.line(cx - 5, 24 + bob, cx + 5, 39 + bob, harness, 1.6)
        c.line(cx + 5, 24 + bob, cx - 5, 39 + bob, harness, 1.6)
        c.rect(cx - 7, 38 + bob, cx + 7, 41 + bob, harness)
        c.rect(cx - 1, 38 + bob, cx + 1, 41 + bob, metal_hi)
        # Head + white technician hard hat with glowing amber/white headlamp
        hy = 16 + bob
        c.rect(cx - 2, 21 + bob, cx + 2, 24 + bob, skin_sh)
        c.ellipse(cx, hy, 5.1, 5.4, skin)
        c.ellipse(cx + 2, hy + 0.8, 2.7, 3.8, skin_sh)
        c.set(cx + 2, hy + 1, hex_col("#14171d"))
        c.set(cx + 4, hy + 1, hex_col("#14171d"))
        c.ellipse(cx, hy - 3.6, 6.0, 3.9, hat_w)
        c.rect(cx - 6, hy - 3, cx + 7, hy - 1, hat_sh)
        # Glowing headlamp mounted on hard hat front!
        c.rect(cx + 4, hy - 4, cx + 6, hy - 2, hex_col("#222a33"))
        c.set(cx + 6, hy - 3, hex_col("#fff0a8"))
        # Front arm holding yellow crane dispatch radio handset with antenna
        ax, ay = cx + 6 + arm_sw * 0.4, 33 + bob
        c.line(cx + 4, 27 + bob, ax, ay, suit_hi, 3.1)
        c.ellipse(ax + 1, ay + 1, 1.8, 1.8, skin)
        c.rect(ax + 1, ay - 4, ax + 5, ay + 2, harness)
        c.line(ax + 3, ay - 4, ax + 4, ay - 12, metal_hi, 1.0)
        c.set(ax + 4, ay - 12, hex_col("#ff5244"))

    c.add_outline()
    return c


def draw_seagull_frame(fi: int) -> Canvas:
    c = Canvas(32, 16)
    white = hex_col("#eef4f8")
    slate = hex_col("#9db0bf")
    tip = hex_col("#273542")
    beak = hex_col("#e8a838")

    # Body
    c.ellipse(16, 9, 4.5, 1.8, white)
    c.rect(19, 8, 22, 9, white)
    c.line(22, 9, 24, 9, beak, 1.0)
    c.line(10, 9, 12, 9, slate, 1.0)

    # 4-phase wing flap silhouette (high -> level -> low -> level)
    wing_y = (-4.5, -1.0, 4.0, -0.5)[fi % 4]
    # Near wing + far wing
    c.poly([(14, 8), (18, 8), (12, 8 + wing_y), (8, 9 + wing_y * 1.15)], slate)
    c.line(8, 9 + wing_y * 1.15, 5, 9 + wing_y * 1.25, tip, 1.4)
    c.poly([(15, 8), (19, 8), (16, 7 + wing_y * 0.85), (13, 7 + wing_y * 0.95)], white)
    c.add_outline()
    return c


def main() -> int:
    D07_DIR.mkdir(parents=True, exist_ok=True)
    roles = (
        "d07_npc_dockworker",
        "d07_npc_sailor",
        "d07_npc_customs_broker",
        "d07_npc_crane_tech",
    )
    for role in roles:
        idle = [draw_harbor_npc_frame(role, "idle", i, 4) for i in range(4)]
        walk = [draw_harbor_npc_frame(role, "walk", i, 6) for i in range(6)]
        save_strip(D07_DIR / f"{role}_idle.png", idle)
        save_strip(D07_DIR / f"{role}_walk.png", walk)
        print(f"[generate_district_07_assets] Wrote {role}_{{idle,walk}}.png")

    gull_frames = [draw_seagull_frame(i) for i in range(4)]
    save_strip(D07_DIR / "d07_harbor_seagull.png", gull_frames)
    print("[generate_district_07_assets] Wrote d07_harbor_seagull.png")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
