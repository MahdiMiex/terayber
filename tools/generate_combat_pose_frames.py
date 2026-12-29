#!/usr/bin/env python3
"""
Surgical Pixel-Exact Combat Pose Frame Generator for SECTOR ZERO.

Reads the exact original Vex (71x67, Warped City) and Arthur (72x48, CraftPix 1 Biker)
sprite PNGs, copies their exact untouched head, face, hair, and torso pixels + exact
original palette color bands (nearest-neighbor only, zero anti-aliasing, zero mixels),
and cleanly re-poses the arms, legs, coat hem, and weapon into crisp multi-frame
combat animations:
  - Vex (assets/sprites/player_combat/vex/, 71x67, feet anchored at y=66):
      attack_2, attack_3, uppercut, kick, high_kick, sweep
  - Arthur (assets/sprites/player_combat/arthur/, 72x48, feet anchored at y=47):
      attack_3, uppercut, high_kick, sweep
      (Arthur's attack, attack_2, and kick use genuine native CraftPix 1 Biker strips:
       Biker_attack1.png, Biker_attack2.png, and Biker_punch.png directly!)

Also exports a 4x nearest-neighbor zoomed contact sheet with ground-baseline guides
to /tmp/sector_zero_combat_frames.png for visual inspection.
"""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path
from typing import Dict, List, Sequence, Tuple
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
VEX_SRC_DIR = ROOT / "assets/packs/warped_city/warped city files/SPRITES/player"
BIKER_SRC_DIR = ROOT / "assets/packs/cyberpunk_sprites/1 Biker"
OUT_VEX_DIR = ROOT / "assets/sprites/player_combat/vex"
OUT_ARTHUR_DIR = ROOT / "assets/sprites/player_combat/arthur"
CONTACT_SHEET_PATH = Path("/tmp/sector_zero_combat_frames.png")

RGBA = Tuple[int, int, int, int]


# ==============================================================================
# PURE-PYTHON + NUMPY EXACT PNG READER / WRITER (ZERO ANTI-ALIASING)
# ==============================================================================

def read_png(path: Path) -> np.ndarray:
    data = path.read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", f"Not a PNG: {path}"
    pos = 8
    idat = bytearray()
    plte = None
    trns = None
    w = h = bd = ctype = 0
    while pos < len(data):
        length = struct.unpack(">I", data[pos : pos + 4])[0]
        ct = data[pos + 4 : pos + 8]
        chunk = data[pos + 8 : pos + 8 + length]
        pos += 12 + length
        if ct == b"IHDR":
            w, h, bd, ctype, _, _, interlace = struct.unpack(">IIBBBBB", chunk)
            assert bd == 8 and interlace == 0, f"Unsupported PNG format in {path}"
        elif ct == b"PLTE":
            plte = np.frombuffer(chunk, dtype=np.uint8).reshape(-1, 3)
        elif ct == b"tRNS":
            trns = np.frombuffer(chunk, dtype=np.uint8)
        elif ct == b"IDAT":
            idat.extend(chunk)
        elif ct == b"IEND":
            break
    raw = zlib.decompress(bytes(idat))
    bpp = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ctype]
    stride = w * bpp
    out = np.zeros((h, stride), dtype=np.uint8)
    i = 0
    for y in range(h):
        ft = raw[i]
        i += 1
        row = np.frombuffer(raw, dtype=np.uint8, count=stride, offset=i).astype(np.int32)
        i += stride
        prev = out[y - 1].astype(np.int32) if y > 0 else np.zeros(stride, dtype=np.int32)
        rec = np.zeros(stride, dtype=np.int32)
        if ft == 0:
            rec = row
        elif ft == 1:
            for x in range(stride):
                rec[x] = (row[x] + (rec[x - bpp] if x >= bpp else 0)) & 0xFF
        elif ft == 2:
            rec = (row + prev) & 0xFF
        elif ft == 3:
            for x in range(stride):
                a = rec[x - bpp] if x >= bpp else 0
                rec[x] = (row[x] + ((a + prev[x]) >> 1)) & 0xFF
        elif ft == 4:
            for x in range(stride):
                a = rec[x - bpp] if x >= bpp else 0
                b = prev[x]
                c = prev[x - bpp] if x >= bpp else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                rec[x] = (row[x] + pr) & 0xFF
        out[y] = rec.astype(np.uint8)
    if ctype == 6:
        return out.reshape(h, w, 4)
    if ctype == 2:
        return np.concatenate([out.reshape(h, w, 3), np.full((h, w, 1), 255, dtype=np.uint8)], axis=2)
    if ctype == 3:
        idx = out.reshape(h, w)
        rgba = np.zeros((h, w, 4), dtype=np.uint8)
        rgba[..., :3] = plte[idx]
        al = np.full(len(plte), 255, dtype=np.uint8)
        if trns is not None:
            al[: len(trns)] = trns
        rgba[..., 3] = al[idx]
        return rgba
    raise ValueError(f"Unsupported PNG color_type {ctype}")


def write_png(path: Path, rgba: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    h, w, _ = rgba.shape
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw.extend(rgba[y].tobytes())

    def chunk(ct: bytes, payload: bytes) -> bytes:
        return struct.pack(">I", len(payload)) + ct + payload + struct.pack(">I", zlib.crc32(ct + payload) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


# ==============================================================================
# PIXEL DRAWING PRIMITIVES (STRICT NEAREST-NEIGHBOR, ZERO ANTI-ALIASING)
# ==============================================================================

class PixelCanvas:
    def __init__(self, w: int, h: int) -> None:
        self.w = w
        self.h = h
        self.img = np.zeros((h, w, 4), dtype=np.uint8)

    def px(self, x: float, y: float, col: RGBA) -> None:
        ix = int(round(x))
        iy = int(round(y))
        if 0 <= ix < self.w and 0 <= iy < self.h and col[3] > 0:
            self.img[iy, ix] = col

    def rect(self, x0: float, y0: float, x1: float, y1: float, col: RGBA) -> None:
        ix0, ix1 = int(round(min(x0, x1))), int(round(max(x0, x1)))
        iy0, iy1 = int(round(min(y0, y1))), int(round(max(y0, y1)))
        for y in range(max(0, iy0), min(self.h, iy1 + 1)):
            for x in range(max(0, ix0), min(self.w, ix1 + 1)):
                self.img[y, x] = col

    def seg(self, x0: float, y0: float, x1: float, y1: float, col: RGBA, width: float = 1.0) -> None:
        dist = math.hypot(x1 - x0, y1 - y0)
        steps = max(1, int(math.ceil(dist * 2.5)))
        r = max(0.0, (width - 1.0) * 0.5)
        for i in range(steps + 1):
            t = i / steps
            cx = x0 + (x1 - x0) * t
            cy = y0 + (y1 - y0) * t
            if r <= 0.25:
                self.px(cx, cy, col)
            else:
                ir = int(math.ceil(r))
                for dy in range(-ir, ir + 1):
                    for dx in range(-ir, ir + 1):
                        if dx * dx + dy * dy <= (r + 0.30) ** 2:
                            self.px(cx + dx, cy + dy, col)

    def poly(self, pts: Sequence[Tuple[float, float]], col: RGBA) -> None:
        if len(pts) < 3:
            return
        min_y = max(0, int(math.floor(min(p[1] for p in pts))))
        max_y = min(self.h - 1, int(math.ceil(max(p[1] for p in pts))))
        n = len(pts)
        for y in range(min_y, max_y + 1):
            fy = y + 0.5
            xs: List[float] = []
            for i in range(n):
                x1, y1 = pts[i]
                x2, y2 = pts[(i + 1) % n]
                if (y1 <= fy < y2) or (y2 <= fy < y1):
                    xs.append(x1 + (fy - y1) * (x2 - x1) / (y2 - y1))
            xs.sort()
            for j in range(0, len(xs) - 1, 2):
                x_start = max(0, int(math.floor(xs[j])))
                x_end = min(self.w - 1, int(math.ceil(xs[j + 1])))
                for x in range(x_start, x_end + 1):
                    self.img[y, x] = col

    def blit(self, src: np.ndarray, dx: int, dy: int, flip_x: bool = False) -> None:
        sh, sw, _ = src.shape
        patch = src[:, ::-1, :] if flip_x else src
        for sy in range(sh):
            ty = dy + sy
            if ty < 0 or ty >= self.h:
                continue
            for sx in range(sw):
                tx = dx + sx
                if tx < 0 or tx >= self.w:
                    continue
                if patch[sy, sx, 3] > 0:
                    self.img[ty, tx] = patch[sy, sx]

    def apply_outline(self, outline_col: RGBA, skip_mask: np.ndarray | None = None) -> None:
        src = self.img.copy()
        alpha = src[..., 3] > 0
        for y in range(self.h):
            for x in range(self.w):
                if alpha[y, x]:
                    continue
                if skip_mask is not None and skip_mask[y, x]:
                    continue
                for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + ox, y + oy
                    if 0 <= nx < self.w and 0 <= ny < self.h and alpha[ny, nx]:
                        self.img[y, x] = outline_col
                        break

    def anchor_bottom(self, baseline_y: int) -> None:
        ys, _ = np.where(self.img[..., 3] > 0)
        if len(ys) == 0:
            return
        max_y = int(ys.max())
        shift = baseline_y - max_y
        if shift == 0:
            return
        out = np.zeros_like(self.img)
        if shift > 0:
            out[shift:, :] = self.img[: self.h - shift, :]
        else:
            s = -shift
            out[: self.h - s, :] = self.img[s:, :]
        self.img = out


# ==============================================================================
# VEX (71x67, EXACT WARPED CITY PALETTE & UNTOUCHED HEAD/TORSO)
# ==============================================================================

VEX_W, VEX_H = 71, 67
VEX_BASELINE = 66

# Exact 13 Warped City Vex palette colors (100% compatible with pixel_palette_swap.gdshader)
VX_JACKET_1: RGBA = (0xFF, 0xD8, 0x00, 255)  # src_jacket_primary
VX_JACKET_2: RGBA = (0xEC, 0x78, 0x09, 255)  # src_jacket_secondary
VX_HAIR_1: RGBA   = (0xC5, 0x1A, 0xEA, 255)  # src_hair_primary
VX_HAIR_2: RGBA   = (0x93, 0x27, 0x8F, 255)  # src_hair_secondary
VX_TRIM_1: RGBA   = (0xFC, 0xFC, 0xFC, 255)  # src_trim_primary (white sneaker/cuff)
VX_TRIM_2: RGBA   = (0xA0, 0x96, 0xD1, 255)  # src_trim_secondary (lavender stripe)
VX_GLOW: RGBA     = (0xFF, 0x22, 0x45, 255)  # src_glow_color (visor optic / blade emitter)
VX_SKIN_1: RGBA   = (0xFF, 0xB1, 0x64, 255)  # lit skin
VX_SKIN_2: RGBA   = (0xB1, 0x5C, 0x51, 255)  # shadow skin
VX_BOOT_1: RGBA   = (0x44, 0x2B, 0x61, 255)  # front shorts / thigh-high stocking
VX_BOOT_2: RGBA   = (0x05, 0x09, 0x12, 255)  # deep shadow / back leg / sole
VX_STEEL_1: RGBA  = (0x81, 0x70, 0x9A, 255)  # visor metallic / cyber blade light
VX_STEEL_2: RGBA  = (0x32, 0x37, 0x51, 255)  # visor dark / cyber blade body

VEX_ALLOWED_PALETTE = {
    VX_JACKET_1, VX_JACKET_2, VX_HAIR_1, VX_HAIR_2, VX_TRIM_1, VX_TRIM_2,
    VX_GLOW, VX_SKIN_1, VX_SKIN_2, VX_BOOT_1, VX_BOOT_2, VX_STEEL_1, VX_STEEL_2,
}


def extract_vex_parts() -> Dict[str, np.ndarray]:
    """Extract untouched head/face/hair and clean torso patches from original Vex PNGs."""
    shoot = read_png(VEX_SRC_DIR / "shoot/shoot.png")
    idle1 = read_png(VEX_SRC_DIR / "idle/idle-1.png")

    # Head/hair/face/visor from shoot.png: x=[24..37], y=[16..24] (zero arm overlap!)
    head = shoot[16:25, 24:38].copy()

    # Clean torso+jacket+shorts from shoot.png: x=[27..40], y=[25..46]
    # Remove any pixels belonging to the outstretched arms (x>=40 already outside; trim y=25..28 right stub)
    torso = shoot[25:46, 27:40].copy()
    # Trim the right shooting shoulder/sleeve stub at local x >= 11 on y=0..3
    torso[0:4, 11:] = 0
    # Clean left back-arm overlap on local x=0..1, y=0..6
    torso[0:7, 0:1] = 0

    return {"head": head, "torso": torso, "idle1": idle1, "shoot": shoot}


def vx_draw_leg(
    c: PixelCanvas,
    hip: Tuple[float, float],
    knee: Tuple[float, float],
    ankle: Tuple[float, float],
    toe: Tuple[float, float],
    is_back: bool = False,
) -> None:
    """Draw a Warped City Vex leg: shorts hip, bare thigh band, thigh-high stocking, striped sock cuff & sneaker."""
    hx, hy = hip
    kx, ky = knee
    ax, ay = ankle
    tx, ty = toe

    skin = VX_SKIN_2 if is_back else VX_SKIN_1
    stocking = VX_BOOT_2 if is_back else VX_BOOT_1
    stocking_hi = VX_BOOT_1 if is_back else VX_BOOT_1
    stripe_a = VX_TRIM_2 if is_back else VX_TRIM_1
    stripe_b = VX_BOOT_2 if is_back else VX_TRIM_2
    sole = VX_BOOT_2

    # Shorts/hip connection
    p_shorts = (hx + (kx - hx) * 0.22, hy + (ky - hy) * 0.22)
    c.seg(hx, hy, p_shorts[0], p_shorts[1], stocking, 4.4)

    # Bare thigh gap (signature Vex silhouette detail!)
    p_thigh_end = (hx + (kx - hx) * 0.50, hy + (ky - hy) * 0.50)
    c.seg(p_shorts[0], p_shorts[1], p_thigh_end[0], p_thigh_end[1], skin, 3.8)
    if not is_back:
        # Subtle shadow on back edge of front thigh
        c.seg(p_shorts[0] - 1, p_shorts[1], p_thigh_end[0] - 1, p_thigh_end[1], VX_SKIN_2, 1.2)

    # Thigh-high stocking from mid-thigh through knee down to ankle cuff
    p_cuff_start = (kx + (ax - kx) * 0.72, ky + (ay - ky) * 0.72)
    c.seg(p_thigh_end[0], p_thigh_end[1], kx, ky, stocking, 4.0)
    c.seg(kx, ky, p_cuff_start[0], p_cuff_start[1], stocking, 3.4)
    if is_back:
        # Subtle purple highlight along front edge of back leg (matches original shoot.png!)
        c.seg(kx + 0.6, ky, p_cuff_start[0] + 0.6, p_cuff_start[1], stocking_hi, 1.1)

    # Ankle cuff stripes (lavender/white + dark ring)
    p_cuff_mid = (kx + (ax - kx) * 0.86, ky + (ay - ky) * 0.86)
    c.seg(p_cuff_start[0], p_cuff_start[1], p_cuff_mid[0], p_cuff_mid[1], stripe_a, 3.0)
    c.seg(p_cuff_mid[0], p_cuff_mid[1], ax, ay, sole if is_back else stocking, 2.8)

    # Sneaker foot (ax, ay -> tx, ty)
    c.seg(ax, ay, tx, ty, stripe_a, 3.0)
    # Sneaker sole / heel base
    dx = tx - ax
    dy = ty - ay
    L = max(1.0, math.hypot(dx, dy))
    # Perpendicular pointing "downward" from foot sole
    nx, ny = -dy / L, dx / L
    if ny < 0:
        nx, ny = -nx, -ny
    c.seg(ax + nx * 1.1, ay + ny * 1.1, tx + nx * 1.0, ty + ny * 1.0, stripe_b, 1.4)


def vx_draw_arm(
    c: PixelCanvas,
    sh: Tuple[float, float],
    el: Tuple[float, float],
    hd: Tuple[float, float],
    is_back: bool = False,
) -> None:
    """Draw a Warped City Vex arm (short yellow jacket sleeve -> bare forearm -> hand)."""
    sx, sy = sh
    ex, ey = el
    hx, hy = hd

    sleeve = VX_JACKET_2 if is_back else VX_JACKET_1
    sleeve_sh = VX_JACKET_2
    skin = VX_SKIN_2 if is_back else VX_SKIN_1

    # Short yellow jacket sleeve covers upper 55% of upper arm
    sl_end = (sx + (ex - sx) * 0.62, sy + (ey - sy) * 0.62)
    c.seg(sx, sy, sl_end[0], sl_end[1], sleeve, 3.6)
    if not is_back:
        c.seg(sx, sy + 1, sl_end[0], sl_end[1] + 1, sleeve_sh, 1.2)
    # Forearm + hand in skin tone
    c.seg(sl_end[0], sl_end[1], ex, ey, skin, 2.6)
    c.seg(ex, ey, hx, hy, skin, 2.4)
    # Dark wrist/glove accent
    c.px(hx, hy, VX_BOOT_2)
    c.px(hx + (1 if hx >= ex else -1), hy, skin)


def vx_draw_blade(
    c: PixelCanvas,
    hx: float,
    hy: float,
    tip_x: float,
    tip_y: float,
    trail_pts: Sequence[Tuple[float, float]] | None = None,
) -> None:
    """Crisp compact cyber-blade / baton in Vex's hand using exact Warped City metallic+glow palette."""
    # Hilt + dark steel spine
    c.seg(hx, hy, tip_x, tip_y, VX_STEEL_2, 2.2)
    # Bright cutting edge slightly offset
    dx, dy = tip_x - hx, tip_y - hy
    L = max(1.0, math.hypot(dx, dy))
    nx, ny = -dy / L, dx / L
    c.seg(hx + dx * 0.15 + nx * 0.8, hy + dy * 0.15 + ny * 0.8, tip_x, tip_y, VX_STEEL_1, 1.3)
    c.seg(hx + dx * 0.45 + nx * 0.9, hy + dy * 0.45 + ny * 0.9, tip_x, tip_y, VX_TRIM_1, 1.0)
    # Tiny glowing emitter core near guard/tip (remaps to PDA glow_color!)
    c.px(hx + dx * 0.25, hy + dy * 0.25, VX_GLOW)
    c.px(hx + dx * 0.72, hy + dy * 0.72, VX_GLOW)
    if trail_pts and len(trail_pts) >= 2:
        for i in range(len(trail_pts) - 1):
            c.seg(trail_pts[i][0], trail_pts[i][1], trail_pts[i + 1][0], trail_pts[i + 1][1], VX_TRIM_2, 1.2)


def vx_draw_coat_flare(
    c: PixelCanvas,
    tx: int,
    ty: int,
    flare_back_dx: float = -4.0,
    flare_back_dy: float = 0.0,
) -> None:
    """Dynamic yellow jacket hem flaring behind waist during fast kicks/swings."""
    base_x = tx + 2
    base_y = ty + 14
    c.poly([
        (base_x, base_y - 4),
        (base_x + 5, base_y - 3),
        (base_x + 3, base_y + 4),
        (base_x + flare_back_dx, base_y + 3 + flare_back_dy),
    ], VX_JACKET_1)
    c.seg(base_x, base_y + 3, base_x + flare_back_dx, base_y + 3 + flare_back_dy, VX_JACKET_2, 1.4)


def vx_compose_frame(
    parts: Dict[str, np.ndarray],
    head_pos: Tuple[int, int],
    torso_pos: Tuple[int, int],
    back_leg: Tuple[Tuple[float, float], Tuple[float, float], Tuple[float, float], Tuple[float, float]],
    front_leg: Tuple[Tuple[float, float], Tuple[float, float], Tuple[float, float], Tuple[float, float]],
    back_arm: Tuple[Tuple[float, float], Tuple[float, float], Tuple[float, float]],
    front_arm: Tuple[Tuple[float, float], Tuple[float, float], Tuple[float, float]],
    coat_flare: Tuple[float, float] = (-3.0, 0.0),
    blade: Tuple[float, float, float, float] | None = None,
    blade_trail: Sequence[Tuple[float, float]] | None = None,
    back_arm_on_top: bool = False,
    front_leg_on_top: bool = False,
    anchor: bool = True,
) -> np.ndarray:
    c = PixelCanvas(VEX_W, VEX_H)
    hx, hy = head_pos
    tx, ty = torso_pos

    # 1. Back arm & back leg behind torso
    if not back_arm_on_top:
        vx_draw_arm(c, back_arm[0], back_arm[1], back_arm[2], is_back=True)
    vx_draw_leg(c, *back_leg, is_back=True)

    # 2. Front leg (unless kicking high in front of jacket)
    if not front_leg_on_top:
        vx_draw_leg(c, *front_leg, is_back=False)

    # 3. Coat hem flare + EXACT untouched torso + EXACT untouched head/face/hair
    if abs(coat_flare[0]) > 0.5 or abs(coat_flare[1]) > 0.5:
        vx_draw_coat_flare(c, tx, ty, coat_flare[0], coat_flare[1])
    c.blit(parts["torso"], tx, ty)
    c.blit(parts["head"], hx, hy)

    # 4. High/sweeping front leg on top of skirt hem when extended forward
    if front_leg_on_top:
        vx_draw_leg(c, *front_leg, is_back=False)

    # 5. Front arm (or back arm on top for cross-body reverse slashes) + blade
    if back_arm_on_top:
        vx_draw_arm(c, back_arm[0], back_arm[1], back_arm[2], is_back=True)
    vx_draw_arm(c, front_arm[0], front_arm[1], front_arm[2], is_back=False)
    if blade is not None:
        vx_draw_blade(c, blade[0], blade[1], blade[2], blade[3], blade_trail)

    if anchor:
        c.anchor_bottom(VEX_BASELINE)
    return c.img


def generate_vex_animations(parts: Dict[str, np.ndarray]) -> Dict[str, List[np.ndarray]]:
    anims: Dict[str, List[np.ndarray]] = {}

    # True Warped City Vex proportions:
    # - Leg length (hip -> ankle): ~19-21px (+ 3-4px sneaker)
    # - Arm length (shoulder -> hand): ~13-15px

    # ------------------------------------------------------------------
    # 1. attack_2: Reverse Backhand / Cross Swing (4 frames)
    # Opposite follow-through from jab: coils across chest -> wide backhand cross-cut -> low follow-through
    # ------------------------------------------------------------------
    anims["attack_2"] = [
        # Frame 1: Coiled cross-body windup (arm tucked across left shoulder, knees loaded)
        vx_compose_frame(
            parts, head_pos=(25, 17), torso_pos=(27, 26),
            back_leg=((31, 45), (27, 54), (25, 62), (28, 65)),
            front_leg=((36, 45), (40, 54), (41, 62), (45, 65)),
            back_arm=((36, 28), (39, 34), (37, 39)),
            front_arm=((30, 29), (25, 32), (23, 27)),
            coat_flare=(-4.0, -1.0),
            blade=(23, 27, 17, 22),
        ),
        # Frame 2: Explosive reverse backhand horizontal cut sweeping forward-right!
        vx_compose_frame(
            parts, head_pos=(28, 17), torso_pos=(29, 26),
            back_leg=((32, 45), (27, 54), (23, 62), (26, 65)),
            front_leg=((38, 45), (44, 54), (45, 62), (49, 65)),
            back_arm=((31, 29), (26, 34), (22, 37)),
            front_arm=((38, 28), (45, 30), (52, 31)),
            coat_flare=(-8.0, -2.0),
            blade=(52, 31, 62, 27),
        ),
        # Frame 3: Wide reverse follow-through low-right (visibly opposite arc from neutral jab!)
        vx_compose_frame(
            parts, head_pos=(29, 18), torso_pos=(30, 27),
            back_leg=((32, 46), (28, 55), (24, 62), (27, 65)),
            front_leg=((39, 46), (44, 55), (46, 62), (50, 65)),
            back_arm=((31, 30), (25, 32), (21, 30)),
            front_arm=((38, 29), (45, 35), (50, 41)),
            coat_flare=(-7.0, -1.0),
            blade=(50, 41, 59, 47),
        ),
        # Frame 4: Crisp recovery step back toward ready stance
        vx_compose_frame(
            parts, head_pos=(27, 17), torso_pos=(28, 26),
            back_leg=((31, 45), (28, 54), (26, 62), (29, 65)),
            front_leg=((37, 45), (41, 54), (42, 62), (46, 65)),
            back_arm=((32, 29), (28, 35), (27, 40)),
            front_arm=((37, 29), (42, 35), (44, 39)),
            coat_flare=(-4.0, 0.0),
            blade=(44, 39, 51, 42),
        ),
    ]

    # ------------------------------------------------------------------
    # 2. attack_3: Heavy Wide Lunging Finisher (4 frames)
    # Deep coiled windup -> long forward lunge cleave -> deep low follow-through
    # ------------------------------------------------------------------
    anims["attack_3"] = [
        # Frame 1: Deep coiled pull-back (torso shifted back, blade cocked high behind head)
        vx_compose_frame(
            parts, head_pos=(22, 19), torso_pos=(24, 28),
            back_leg=((28, 47), (23, 55), (21, 62), (24, 65)),
            front_leg=((34, 47), (39, 55), (40, 62), (44, 65)),
            back_arm=((33, 30), (38, 33), (41, 31)),
            front_arm=((27, 30), (22, 27), (19, 22)),
            coat_flare=(-5.0, 1.0),
            blade=(19, 22, 12, 16),
        ),
        # Frame 2: Massive forward lunge strike (body drives far right, coat flying, full heavy cleave!)
        vx_compose_frame(
            parts, head_pos=(32, 19), torso_pos=(33, 28),
            back_leg=((35, 47), (27, 55), (21, 63), (24, 65)),
            front_leg=((41, 47), (48, 54), (50, 62), (55, 65)),
            back_arm=((35, 31), (29, 34), (24, 36)),
            front_arm=((41, 30), (49, 30), (55, 29)),
            coat_flare=(-11.0, -3.0),
            blade=(55, 29, 67, 25),
        ),
        # Frame 3: Heavy low-forward finisher cleave follow-through
        vx_compose_frame(
            parts, head_pos=(33, 20), torso_pos=(34, 29),
            back_leg=((36, 48), (28, 55), (22, 63), (25, 65)),
            front_leg=((42, 48), (49, 55), (51, 62), (56, 65)),
            back_arm=((35, 32), (28, 33), (23, 31)),
            front_arm=((42, 32), (49, 38), (54, 44)),
            coat_flare=(-10.0, -2.0),
            blade=(54, 44, 65, 50),
        ),
        # Frame 4: Grounded heavy recovery
        vx_compose_frame(
            parts, head_pos=(28, 18), torso_pos=(29, 27),
            back_leg=((32, 46), (27, 55), (24, 62), (28, 65)),
            front_leg=((38, 46), (43, 55), (44, 62), (48, 65)),
            back_arm=((32, 30), (28, 36), (26, 40)),
            front_arm=((38, 30), (44, 36), (47, 40)),
            coat_flare=(-5.0, 0.0),
            blade=(47, 40, 54, 43),
        ),
    ]

    # ------------------------------------------------------------------
    # 3. uppercut: Low Crouch-to-Rising Upward Strike (4 frames)
    # Deep loaded crouch -> explosive upward vertical slash -> high apex -> settle
    # ------------------------------------------------------------------
    anims["uppercut"] = [
        # Frame 1: Deep loaded crouch (head dropped 8px, arm coiled low near knees!)
        vx_compose_frame(
            parts, head_pos=(25, 25), torso_pos=(27, 34),
            back_leg=((30, 52), (25, 58), (24, 63), (27, 65)),
            front_leg=((37, 52), (42, 57), (41, 63), (45, 65)),
            back_arm=((36, 36), (40, 41), (41, 45)),
            front_arm=((30, 37), (28, 44), (34, 48)),
            coat_flare=(-5.0, 2.0),
            blade=(34, 48, 42, 51),
        ),
        # Frame 2: Explosive rising uppercut slash (body springs tall, blade whips upward!)
        vx_compose_frame(
            parts, head_pos=(27, 15), torso_pos=(29, 24),
            back_leg=((32, 43), (29, 53), (28, 62), (31, 65)),
            front_leg=((38, 43), (42, 53), (43, 62), (47, 65)),
            back_arm=((32, 27), (28, 34), (25, 39)),
            front_arm=((38, 26), (44, 21), (47, 14)),
            coat_flare=(-6.0, 3.0),
            blade=(47, 14, 51, 5),
        ),
        # Frame 3: High skyward apex follow-through (blade sweeping past overhead!)
        vx_compose_frame(
            parts, head_pos=(27, 14), torso_pos=(29, 23),
            back_leg=((32, 42), (30, 52), (28, 62), (32, 65)),
            front_leg=((38, 42), (42, 52), (43, 62), (47, 65)),
            back_arm=((32, 26), (27, 33), (24, 38)),
            front_arm=((37, 24), (41, 17), (42, 10)),
            coat_flare=(-5.0, 4.0),
            blade=(42, 10, 40, 2),
        ),
        # Frame 4: Smooth settle back down to stance
        vx_compose_frame(
            parts, head_pos=(26, 17), torso_pos=(28, 26),
            back_leg=((31, 45), (28, 54), (26, 62), (30, 65)),
            front_leg=((37, 45), (41, 54), (42, 62), (46, 65)),
            back_arm=((32, 29), (28, 35), (27, 40)),
            front_arm=((37, 28), (43, 30), (46, 25)),
            coat_flare=(-3.0, 1.0),
            blade=(46, 25, 52, 20),
        ),
    ]

    # ------------------------------------------------------------------
    # 4. kick: Clear Extended Mid Snap / Push Kick (4 frames)
    # Chamber knee -> front leg visibly extended horizontally (true ~20px leg length!)
    # ------------------------------------------------------------------
    anims["kick"] = [
        # Frame 1: Knee chambered up high, arms tucked in martial guard
        vx_compose_frame(
            parts, head_pos=(25, 17), torso_pos=(27, 26),
            back_leg=((31, 45), (29, 54), (28, 62), (32, 65)),
            front_leg=((36, 45), (43, 41), (41, 49), (44, 51)),
            back_arm=((36, 29), (40, 33), (43, 30)),
            front_arm=((30, 29), (26, 34), (29, 38)),
            coat_flare=(-5.0, -1.0),
            front_leg_on_top=True,
        ),
        # Frame 2: FULL EXTENDED HORIZONTAL MID KICK! (true ~20px leg reaching x=57)
        vx_compose_frame(
            parts, head_pos=(22, 18), torso_pos=(25, 27),
            back_leg=((30, 46), (27, 54), (26, 62), (30, 65)),
            front_leg=((34, 44), (44, 42), (53, 41), (56, 38)),
            back_arm=((34, 30), (39, 34), (42, 31)),
            front_arm=((28, 30), (22, 35), (18, 38)),
            coat_flare=(-8.0, -2.0),
            front_leg_on_top=True,
        ),
        # Frame 3: Peak driving push-kick hold (foot thrusting cleanly forward)
        vx_compose_frame(
            parts, head_pos=(21, 18), torso_pos=(24, 27),
            back_leg=((29, 46), (27, 54), (26, 62), (30, 65)),
            front_leg=((33, 44), (44, 41), (53, 39), (56, 36)),
            back_arm=((33, 30), (38, 34), (41, 31)),
            front_arm=((27, 30), (21, 35), (17, 38)),
            coat_flare=(-9.0, -2.0),
            front_leg_on_top=True,
        ),
        # Frame 4: Crisp snap retract back toward floor
        vx_compose_frame(
            parts, head_pos=(25, 17), torso_pos=(27, 26),
            back_leg=((31, 45), (29, 54), (28, 62), (32, 65)),
            front_leg=((36, 45), (42, 47), (42, 55), (46, 57)),
            back_arm=((36, 29), (40, 34), (43, 32)),
            front_arm=((30, 29), (26, 35), (28, 39)),
            coat_flare=(-5.0, 0.0),
            front_leg_on_top=True,
        ),
    ]

    # ------------------------------------------------------------------
    # 5. high_kick: High Diagonal Roundhouse Kick (4 frames)
    # Leaning back cleanly with high diagonal leg (~21px true leg length!)
    # ------------------------------------------------------------------
    anims["high_kick"] = [
        # Frame 1: Pivot windup (torso shifts back, high chambered knee)
        vx_compose_frame(
            parts, head_pos=(23, 18), torso_pos=(25, 27),
            back_leg=((30, 46), (28, 54), (27, 62), (31, 65)),
            front_leg=((35, 45), (43, 38), (41, 46), (45, 47)),
            back_arm=((34, 30), (39, 31), (42, 28)),
            front_arm=((28, 30), (22, 34), (19, 36)),
            coat_flare=(-6.0, -2.0),
            front_leg_on_top=True,
        ),
        # Frame 2: HIGH DIAGONAL ROUNDHOUSE! (true ~21px leg whipped cleanly up to head height!)
        vx_compose_frame(
            parts, head_pos=(19, 20), torso_pos=(23, 29),
            back_leg=((29, 47), (27, 55), (26, 62), (30, 65)),
            front_leg=((34, 44), (43, 36), (50, 29), (53, 26)),
            back_arm=((32, 32), (37, 36), (39, 40)),
            front_arm=((25, 32), (18, 37), (14, 40)),
            coat_flare=(-9.0, -1.0),
            front_leg_on_top=True,
        ),
        # Frame 3: Peak high-roundhouse whip extension (foot soaring to y=23, x=53!)
        vx_compose_frame(
            parts, head_pos=(18, 20), torso_pos=(22, 29),
            back_leg=((28, 47), (27, 55), (26, 62), (30, 65)),
            front_leg=((33, 44), (42, 34), (49, 26), (53, 23)),
            back_arm=((31, 32), (36, 36), (38, 40)),
            front_arm=((24, 32), (17, 37), (13, 40)),
            coat_flare=(-10.0, -1.0),
            front_leg_on_top=True,
        ),
        # Frame 4: Controlled high retract
        vx_compose_frame(
            parts, head_pos=(23, 18), torso_pos=(25, 27),
            back_leg=((30, 46), (28, 54), (27, 62), (31, 65)),
            front_leg=((35, 45), (43, 42), (45, 50), (49, 52)),
            back_arm=((34, 30), (39, 34), (42, 32)),
            front_arm=((28, 30), (23, 35), (22, 39)),
            coat_flare=(-5.0, 0.0),
            front_leg_on_top=True,
        ),
    ]

    # ------------------------------------------------------------------
    # 6. sweep: Low Crouched Leg Sweep along the ground (4 frames)
    # Low crouch -> weight on crouched back leg & balancing hand, front leg extended ~21px along floor!
    # ------------------------------------------------------------------
    anims["sweep"] = [
        # Frame 1: Drop low into sweep coil
        vx_compose_frame(
            parts, head_pos=(23, 29), torso_pos=(25, 38),
            back_leg=((29, 55), (24, 60), (23, 63), (27, 65)),
            front_leg=((35, 55), (41, 59), (40, 63), (44, 65)),
            back_arm=((34, 41), (39, 45), (42, 47)),
            front_arm=((27, 42), (21, 50), (19, 59)),
            coat_flare=(-4.0, 1.0),
            front_leg_on_top=True,
        ),
        # Frame 2: FULL LOW GROUND SWEEP! (crouched low, rear hand planted, front leg extended ~21px to x=55!)
        vx_compose_frame(
            parts, head_pos=(21, 32), torso_pos=(23, 40),
            back_leg=((28, 57), (23, 61), (22, 63), (26, 65)),
            front_leg=((33, 58), (43, 61), (52, 63), (56, 62)),
            back_arm=((32, 43), (38, 46), (42, 46)),
            front_arm=((24, 44), (18, 53), (16, 63)),
            coat_flare=(-6.0, 0.0),
            front_leg_on_top=True,
        ),
        # Frame 3: Extended sweep follow-through skimming the ground
        vx_compose_frame(
            parts, head_pos=(22, 32), torso_pos=(24, 40),
            back_leg=((29, 57), (24, 61), (23, 63), (27, 65)),
            front_leg=((34, 58), (44, 62), (53, 64), (57, 62)),
            back_arm=((33, 43), (39, 46), (44, 45)),
            front_arm=((25, 44), (19, 53), (17, 63)),
            coat_flare=(-5.0, 0.0),
            front_leg_on_top=True,
        ),
        # Frame 4: Quick crouch-up recovery
        vx_compose_frame(
            parts, head_pos=(24, 25), torso_pos=(26, 34),
            back_leg=((30, 52), (26, 58), (25, 63), (29, 65)),
            front_leg=((36, 52), (42, 57), (43, 62), (47, 65)),
            back_arm=((35, 37), (40, 42), (42, 45)),
            front_arm=((29, 37), (24, 44), (24, 50)),
            coat_flare=(-4.0, 1.0),
            front_leg_on_top=True,
        ),
    ]

    return anims


# ==============================================================================
# ARTHUR (72x48, EXACT CRAFTPIX 1 BIKER PALETTE & UNTOUCHED HEAD/TORSO)
# ==============================================================================

AR_W, AR_H = 72, 48
AR_BASELINE = 47
AR_DEST_X = 23  # Exact match to PixelArtFactory._measure_strip_center_x(Biker_idle) = 13 -> (72/2)-13 = 23

# Exact 10 CraftPix 1 Biker palette colors (100% compatible with pixel_palette_swap.gdshader)
BK_OUTLINE: RGBA  = (0x00, 0x00, 0x00, 255)  # crisp 1px silhouette outline
BK_HAIR_DK: RGBA  = (0x38, 0x00, 0x2C, 255)  # pompadour dark / back boot
BK_SKIN: RGBA     = (0xA3, 0x6D, 0x3E, 255)  # rugged skin tone
BK_VEST_1: RGBA   = (0xE6, 0x33, 0x6A, 255)  # src_jacket_primary
BK_VEST_2: RGBA   = (0xAB, 0x1F, 0x65, 255)  # vest shadow
BK_HAIR_1: RGBA   = (0x68, 0x3C, 0x34, 255)  # src_hair_primary / vest strap
BK_TRIM_1: RGBA   = (0x66, 0x3B, 0x93, 255)  # src_trim_primary (boots/gloves/tee)
BK_PANTS_1: RGBA  = (0x15, 0x89, 0x68, 255)  # src_glow_color (front pants highlight)
BK_PANTS_2: RGBA  = (0x2C, 0x5B, 0x6D, 255)  # src_trim_secondary (pants mid)
BK_PANTS_DK: RGBA = (0x22, 0x2A, 0x5C, 255)  # src_jacket_secondary (back leg / pants shadow)

AR_ALLOWED_PALETTE = {
    BK_OUTLINE, BK_HAIR_DK, BK_SKIN, BK_VEST_1, BK_VEST_2,
    BK_HAIR_1, BK_TRIM_1, BK_PANTS_1, BK_PANTS_2, BK_PANTS_DK,
}


def extract_arthur_parts() -> Dict[str, np.ndarray]:
    """Extract untouched head/pompadour/face and clean vest torso from original Biker_idle.png."""
    biker_idle = read_png(BIKER_SRC_DIR / "Biker_idle.png")
    f0 = biker_idle[:, :48].copy()

    # Exact untouched head + pompadour + face + neck: y=[14..22], x=[9..22] in 48x48 coords
    head = f0[14:22, 9:22].copy()

    # Exact untouched biker vest torso: y=[22..34], x=[9..21] in 48x48 coords
    # Mask out the right-hand hanging forearm pixels if any at bottom-right
    torso = f0[22:35, 9:21].copy()
    # Keep inner vest cleanly; strip stray outer outline on far left where old arm attached so new arm joins cleanly
    for ly in range(2, 11):
        if torso[ly, 0, 3] > 0 and tuple(torso[ly, 0]) == BK_OUTLINE:
            torso[ly, 0] = 0
    return {"head": head, "torso": torso, "f0": f0}


def ar_draw_leg(
    c: PixelCanvas,
    hip: Tuple[float, float],
    knee: Tuple[float, float],
    ankle: Tuple[float, float],
    toe: Tuple[float, float],
    is_back: bool = False,
) -> None:
    """Draw a CraftPix 1 Biker leg (navy/teal/emerald trousers + purple/dark heavy biker boot)."""
    hx, hy = hip
    kx, ky = knee
    ax, ay = ankle
    tx, ty = toe

    if is_back:
        c.seg(hx, hy, kx, ky, BK_PANTS_DK, 3.6)
        c.seg(kx, ky, ax, ay, BK_PANTS_DK, 3.2)
        c.seg(ax, ay, tx, ty, BK_HAIR_DK, 2.8)
    else:
        c.seg(hx, hy, kx, ky, BK_PANTS_2, 4.0)
        c.seg(kx, ky, ax, ay, BK_PANTS_2, 3.5)
        # Signature emerald-teal highlight stripe along front thigh/shin
        c.seg(hx + 0.5, hy, kx + 0.5, ky - 0.5, BK_PANTS_1, 2.0)
        c.seg(kx + 0.3, ky, ax + 0.3, ay - 0.5, BK_PANTS_1, 1.5)
        # Heavy purple biker boot
        c.seg(ax, ay, tx, ty, BK_TRIM_1, 3.0)
        c.px(tx, ty + 1, BK_HAIR_DK)


def ar_draw_arm(
    c: PixelCanvas,
    sh: Tuple[float, float],
    el: Tuple[float, float],
    hd: Tuple[float, float],
    is_back: bool = False,
    heavy_fist: bool = False,
) -> None:
    """Draw a CraftPix 1 Biker muscular arm (vest shoulder cap -> tanned forearm -> taped/armored fist)."""
    sx, sy = sh
    ex, ey = el
    hx, hy = hd

    # Shoulder vest cap
    sh_end = (sx + (ex - sx) * 0.28, sy + (ey - sy) * 0.28)
    c.seg(sx, sy, sh_end[0], sh_end[1], BK_VEST_2 if is_back else BK_VEST_1, 3.6)
    # Muscular arm in native #a36d3e skin tone (matches Biker_attack1/2!)
    c.seg(sh_end[0], sh_end[1], ex, ey, BK_SKIN, 3.2 if not is_back else 2.8)
    c.seg(ex, ey, hx, hy, BK_SKIN, 3.0 if not is_back else 2.6)
    if is_back:
        # Subtle underarm shadow matching CraftPix shading
        c.seg(sh_end[0], sh_end[1] + 1, ex, ey + 1, BK_HAIR_1, 1.0)
    # Fist + wristband trim
    fist_w = 3.8 if heavy_fist else 3.0
    c.seg(hx, hy, hx + (1 if hx >= ex else -1) * 0.6, hy, BK_SKIN, fist_w)
    wx = ex + (hx - ex) * 0.72
    wy = ey + (hy - ey) * 0.72
    c.seg(wx, wy, wx, wy, BK_TRIM_1, 2.0)


def ar_compose_frame(
    parts: Dict[str, np.ndarray],
    head_pos: Tuple[int, int],
    torso_pos: Tuple[int, int],
    back_leg: Tuple[Tuple[float, float], Tuple[float, float], Tuple[float, float], Tuple[float, float]],
    front_leg: Tuple[Tuple[float, float], Tuple[float, float], Tuple[float, float], Tuple[float, float]],
    back_arm: Tuple[Tuple[float, float], Tuple[float, float], Tuple[float, float]],
    front_arm: Tuple[Tuple[float, float], Tuple[float, float], Tuple[float, float]],
    heavy_fist: bool = False,
    front_leg_on_top: bool = False,
    impact_glint: Sequence[Tuple[float, float]] | None = None,
) -> np.ndarray:
    c = PixelCanvas(AR_W, AR_H)
    hx, hy = head_pos
    tx, ty = torso_pos

    # 1. Back arm & back leg behind torso
    ar_draw_arm(c, back_arm[0], back_arm[1], back_arm[2], is_back=True)
    ar_draw_leg(c, *back_leg, is_back=True)

    # 2. Front leg (unless kicking high/sweeping on top)
    if not front_leg_on_top:
        ar_draw_leg(c, *front_leg, is_back=False)

    # 3. Belt/pelvis bridge between torso and hips
    c.rect(tx + 2, ty + 10, tx + 9, ty + 13, BK_PANTS_DK)
    # Exact untouched vest torso
    c.blit(parts["torso"], tx, ty)
    # Exact untouched head + pompadour + face
    c.blit(parts["head"], hx, hy)

    # 4. Front leg on top if kicking/sweeping
    if front_leg_on_top:
        ar_draw_leg(c, *front_leg, is_back=False)

    # 5. Front muscular arm
    ar_draw_arm(c, front_arm[0], front_arm[1], front_arm[2], is_back=False, heavy_fist=heavy_fist)

    # 6. Apply crisp 1px #000000 CraftPix outline around full re-posed silhouette!
    c.apply_outline(BK_OUTLINE)

    # 7. Optional subtle kinetic energy glint on heavy finisher fist (uses BK_PANTS_1 glow band!)
    if impact_glint:
        for gx, gy in impact_glint:
            c.px(gx, gy, BK_PANTS_1)

    c.anchor_bottom(AR_BASELINE)
    return c.img


def generate_arthur_animations(parts: Dict[str, np.ndarray]) -> Dict[str, List[np.ndarray]]:
    """Generate the 4 missing Arthur combat animations (attack, attack_2, kick use native Biker strips!)."""
    anims: Dict[str, List[np.ndarray]] = {}
    # True CraftPix 1 Biker proportions:
    # - Standing leg (hip y=34 -> foot y=45): ~12-13px (+ 2-3px boot)
    # - Arm (shoulder -> fist): ~10-12px

    # ------------------------------------------------------------------
    # 1. attack_3: Heavy Wide Lunging Haymaker Finisher (4 frames)
    # ------------------------------------------------------------------
    anims["attack_3"] = [
        # Frame 1: Deep coiled pull-back (fist cocked behind shoulder)
        ar_compose_frame(
            parts, head_pos=(29, 15), torso_pos=(29, 23),
            back_leg=((33, 35), (30, 40), (28, 45), (31, 45)),
            front_leg=((38, 35), (41, 40), (42, 45), (45, 45)),
            back_arm=((39, 25), (43, 28), (45, 26)),
            front_arm=((31, 26), (26, 29), (23, 27)),
            heavy_fist=True,
        ),
        # Frame 2: Explosive heavy forward lunge haymaker! (full torso drive + extended power fist)
        ar_compose_frame(
            parts, head_pos=(36, 15), torso_pos=(35, 23),
            back_leg=((37, 35), (32, 40), (27, 45), (30, 45)),
            front_leg=((43, 35), (47, 40), (48, 45), (52, 45)),
            back_arm=((36, 26), (31, 29), (28, 30)),
            front_arm=((43, 25), (49, 25), (55, 25)),
            heavy_fist=True,
        ),
        # Frame 3: Wide follow-through sweep
        ar_compose_frame(
            parts, head_pos=(37, 16), torso_pos=(36, 24),
            back_leg=((38, 36), (33, 41), (28, 45), (31, 45)),
            front_leg=((44, 36), (48, 40), (49, 45), (53, 45)),
            back_arm=((37, 27), (32, 29), (29, 28)),
            front_arm=((44, 26), (50, 30), (54, 33)),
            heavy_fist=True,
        ),
        # Frame 4: Heavy settle back
        ar_compose_frame(
            parts, head_pos=(33, 15), torso_pos=(33, 23),
            back_leg=((36, 35), (33, 40), (30, 45), (33, 45)),
            front_leg=((40, 35), (43, 40), (44, 45), (47, 45)),
            back_arm=((35, 26), (31, 31), (31, 34)),
            front_arm=((41, 26), (45, 31), (46, 34)),
        ),
    ]

    # ------------------------------------------------------------------
    # 2. uppercut: Low Crouch-to-Rising Skyward Uppercut (4 frames)
    # ------------------------------------------------------------------
    anims["uppercut"] = [
        # Frame 1: Deep loaded crouch (head dropped 6px, fist coiled low at waist)
        ar_compose_frame(
            parts, head_pos=(31, 20), torso_pos=(31, 28),
            back_leg=((34, 39), (30, 42), (29, 45), (32, 45)),
            front_leg=((39, 39), (43, 42), (42, 45), (45, 45)),
            back_arm=((40, 30), (44, 33), (45, 36)),
            front_arm=((33, 31), (31, 36), (37, 38)),
            heavy_fist=True,
        ),
        # Frame 2: Explosive rising uppercut (fist drives skyward above pompadour!)
        ar_compose_frame(
            parts, head_pos=(33, 12), torso_pos=(33, 20),
            back_leg=((36, 32), (34, 39), (33, 45), (36, 45)),
            front_leg=((41, 32), (43, 39), (44, 45), (47, 45)),
            back_arm=((35, 23), (31, 28), (29, 32)),
            front_arm=((41, 22), (46, 17), (47, 10)),
            heavy_fist=True,
        ),
        # Frame 3: Skyward apex follow-through
        ar_compose_frame(
            parts, head_pos=(33, 12), torso_pos=(33, 20),
            back_leg=((36, 32), (34, 39), (33, 45), (36, 45)),
            front_leg=((41, 32), (43, 39), (44, 45), (47, 45)),
            back_arm=((35, 23), (31, 28), (29, 32)),
            front_arm=((41, 21), (44, 15), (44, 9)),
            heavy_fist=True,
        ),
        # Frame 4: Grounded settle
        ar_compose_frame(
            parts, head_pos=(32, 14), torso_pos=(32, 22),
            back_leg=((35, 34), (33, 40), (31, 45), (34, 45)),
            front_leg=((40, 34), (43, 40), (44, 45), (47, 45)),
            back_arm=((35, 25), (31, 30), (31, 34)),
            front_arm=((40, 25), (44, 25), (46, 21)),
        ),
    ]

    # ------------------------------------------------------------------
    # 3. high_kick: High Diagonal Roundhouse Kick (4 frames)
    # Chunky authentic ~14px CraftPix leg matching Biker_punch-4 proportions!
    # ------------------------------------------------------------------
    anims["high_kick"] = [
        # Frame 1: High chambered knee pivot
        ar_compose_frame(
            parts, head_pos=(29, 14), torso_pos=(30, 22),
            back_leg=((34, 34), (33, 40), (32, 45), (35, 45)),
            front_leg=((38, 34), (44, 29), (43, 35), (46, 36)),
            back_arm=((39, 25), (43, 27), (45, 24)),
            front_arm=((32, 25), (27, 29), (25, 31)),
            front_leg_on_top=True,
        ),
        # Frame 2: HIGH DIAGONAL ROUNDHOUSE! (leaning back, ~14px leg whipped cleanly up to y=21!)
        ar_compose_frame(
            parts, head_pos=(26, 16), torso_pos=(28, 24),
            back_leg=((33, 36), (32, 41), (31, 45), (34, 45)),
            front_leg=((37, 34), (43, 28), (48, 23), (51, 21)),
            back_arm=((36, 27), (40, 31), (42, 33)),
            front_arm=((29, 27), (24, 31), (21, 33)),
            front_leg_on_top=True,
        ),
        # Frame 3: Peak high roundhouse extension
        ar_compose_frame(
            parts, head_pos=(25, 16), torso_pos=(27, 24),
            back_leg=((32, 36), (32, 41), (31, 45), (34, 45)),
            front_leg=((36, 34), (43, 27), (48, 22), (51, 19)),
            back_arm=((35, 27), (39, 31), (41, 33)),
            front_arm=((28, 27), (23, 31), (20, 33)),
            front_leg_on_top=True,
        ),
        # Frame 4: Clean retract
        ar_compose_frame(
            parts, head_pos=(29, 14), torso_pos=(30, 22),
            back_leg=((34, 34), (33, 40), (32, 45), (35, 45)),
            front_leg=((38, 34), (44, 33), (44, 39), (47, 40)),
            back_arm=((39, 25), (43, 28), (45, 26)),
            front_arm=((32, 25), (28, 30), (27, 33)),
            front_leg_on_top=True,
        ),
    ]

    # ------------------------------------------------------------------
    # 4. sweep: Low Crouched Leg Sweep along the ground (4 frames)
    # Chunky authentic ~14px CraftPix leg sweeping right along y=43..45!
    # ------------------------------------------------------------------
    anims["sweep"] = [
        # Frame 1: Drop low into crouched coil
        ar_compose_frame(
            parts, head_pos=(29, 21), torso_pos=(29, 29),
            back_leg=((33, 40), (29, 43), (28, 45), (31, 45)),
            front_leg=((38, 40), (42, 43), (41, 45), (45, 45)),
            back_arm=((38, 31), (42, 35), (44, 37)),
            front_arm=((31, 32), (27, 38), (25, 43)),
            front_leg_on_top=True,
        ),
        # Frame 2: FULL LOW GROUND SWEEP! (crouched low, front leg straight ~14px to x=51!)
        ar_compose_frame(
            parts, head_pos=(27, 23), torso_pos=(28, 31),
            back_leg=((32, 41), (28, 43), (27, 45), (30, 45)),
            front_leg=((37, 42), (43, 44), (48, 45), (51, 44)),
            back_arm=((36, 33), (41, 36), (44, 36)),
            front_arm=((29, 34), (25, 40), (22, 45)),
            front_leg_on_top=True,
        ),
        # Frame 3: Sweep follow-through
        ar_compose_frame(
            parts, head_pos=(28, 23), torso_pos=(29, 31),
            back_leg=((33, 41), (29, 43), (28, 45), (31, 45)),
            front_leg=((38, 42), (44, 44), (49, 45), (52, 44)),
            back_arm=((37, 33), (42, 35), (45, 35)),
            front_arm=((30, 34), (26, 40), (23, 45)),
            front_leg_on_top=True,
        ),
        # Frame 4: Crouch-up recovery
        ar_compose_frame(
            parts, head_pos=(30, 18), torso_pos=(30, 26),
            back_leg=((34, 37), (31, 42), (30, 45), (33, 45)),
            front_leg=((39, 37), (43, 42), (43, 45), (47, 45)),
            back_arm=((38, 29), (42, 33), (44, 34)),
            front_arm=((32, 29), (28, 34), (28, 38)),
            front_leg_on_top=True,
        ),
    ]

    return anims


# ==============================================================================
# BITMAP FONT & 4x NEAREST-NEIGHBOR CONTACT SHEET EXPORTER
# ==============================================================================

FONT_3X5: Dict[str, List[str]] = {
    "A": ["010", "101", "111", "101", "101"],
    "B": ["110", "101", "110", "101", "110"],
    "C": ["011", "100", "100", "100", "011"],
    "D": ["110", "101", "101", "101", "110"],
    "E": ["111", "100", "110", "100", "111"],
    "F": ["111", "100", "110", "100", "100"],
    "G": ["011", "100", "101", "101", "011"],
    "H": ["101", "101", "111", "101", "101"],
    "I": ["111", "010", "010", "010", "111"],
    "J": ["001", "001", "001", "101", "010"],
    "K": ["101", "101", "110", "101", "101"],
    "L": ["100", "100", "100", "100", "111"],
    "M": ["101", "111", "111", "101", "101"],
    "N": ["110", "101", "101", "101", "101"],
    "O": ["010", "101", "101", "101", "010"],
    "P": ["110", "101", "110", "100", "100"],
    "Q": ["010", "101", "101", "111", "001"],
    "R": ["110", "101", "110", "101", "101"],
    "S": ["011", "100", "010", "001", "110"],
    "T": ["111", "010", "010", "010", "010"],
    "U": ["101", "101", "101", "101", "111"],
    "V": ["101", "101", "101", "101", "010"],
    "W": ["101", "101", "111", "111", "101"],
    "X": ["101", "101", "010", "101", "101"],
    "Y": ["101", "101", "010", "010", "010"],
    "Z": ["111", "001", "010", "100", "111"],
    "0": ["111", "101", "101", "101", "111"],
    "1": ["010", "110", "010", "010", "111"],
    "2": ["110", "001", "010", "100", "111"],
    "3": ["110", "001", "010", "001", "110"],
    "4": ["101", "101", "111", "001", "001"],
    "5": ["111", "100", "110", "001", "110"],
    "6": ["011", "100", "111", "101", "111"],
    "7": ["111", "001", "010", "010", "010"],
    "8": ["111", "101", "111", "101", "111"],
    "9": ["111", "101", "111", "001", "110"],
    "_": ["000", "000", "000", "000", "111"],
    "-": ["000", "000", "111", "000", "000"],
    "(": ["010", "100", "100", "100", "010"],
    ")": ["010", "001", "001", "001", "010"],
    ":": ["000", "010", "000", "010", "000"],
    "/": ["001", "001", "010", "100", "100"],
    " ": ["000", "000", "000", "000", "000"],
}


def draw_text(img: np.ndarray, x: int, y: int, text: str, col: RGBA, scale: int = 3) -> None:
    cx = x
    for ch in text.upper():
        glyph = FONT_3X5.get(ch, FONT_3X5[" "])
        for gy, row in enumerate(glyph):
            for gx, bit in enumerate(row):
                if bit == "1":
                    x0 = cx + gx * scale
                    y0 = y + gy * scale
                    img[y0 : y0 + scale, x0 : x0 + scale] = col
        cx += 4 * scale


def slice_biker_frames(strip_name: str, indices: Sequence[int]) -> List[np.ndarray]:
    strip = read_png(BIKER_SRC_DIR / strip_name)
    out: List[np.ndarray] = []
    for idx in indices:
        canvas = np.zeros((AR_H, AR_W, 4), dtype=np.uint8)
        canvas[:, AR_DEST_X : AR_DEST_X + 48] = strip[:, idx * 48 : (idx + 1) * 48]
        out.append(canvas)
    return out


def export_contact_sheet(
    vex_anims: Dict[str, List[np.ndarray]],
    arthur_anims: Dict[str, List[np.ndarray]],
) -> None:
    scale = 4
    pad = 16
    label_w = 300

    # Prepare rows: (label, list_of_frames, frame_w, frame_h)
    vex_idle = [read_png(VEX_SRC_DIR / f"idle/idle-{i}.png") for i in (1, 2, 3, 4)]
    vex_attack = [
        read_png(VEX_SRC_DIR / "run-shoot/run-shoot-2.png"),
        read_png(VEX_SRC_DIR / "shoot/shoot.png"),
        read_png(VEX_SRC_DIR / "run-shoot/run-shoot-6.png"),
    ]
    rows: List[Tuple[str, List[np.ndarray], int, int, RGBA]] = [
        ("VEX IDLE (ORIG)", vex_idle, VEX_W, VEX_H, (180, 220, 255, 255)),
        ("VEX ATTACK (ORIG)", vex_attack, VEX_W, VEX_H, (180, 220, 255, 255)),
        ("VEX ATTACK_2 (NEW)", vex_anims["attack_2"], VEX_W, VEX_H, (255, 225, 110, 255)),
        ("VEX ATTACK_3 (NEW)", vex_anims["attack_3"], VEX_W, VEX_H, (255, 225, 110, 255)),
        ("VEX UPPERCUT (NEW)", vex_anims["uppercut"], VEX_W, VEX_H, (255, 225, 110, 255)),
        ("VEX KICK (NEW)", vex_anims["kick"], VEX_W, VEX_H, (130, 245, 210, 255)),
        ("VEX HIGH_KICK (NEW)", vex_anims["high_kick"], VEX_W, VEX_H, (130, 245, 210, 255)),
        ("VEX SWEEP (NEW)", vex_anims["sweep"], VEX_W, VEX_H, (130, 245, 210, 255)),
        ("ARTHUR IDLE (ORIG)", slice_biker_frames("Biker_idle.png", [0, 1, 2, 3]), AR_W, AR_H, (180, 220, 255, 255)),
        ("ARTHUR ATTACK (PACK)", slice_biker_frames("Biker_attack1.png", [2, 3, 4, 5]), AR_W, AR_H, (180, 220, 255, 255)),
        ("ARTHUR ATTACK_2 (PACK)", slice_biker_frames("Biker_attack2.png", [5, 6, 7, 5]), AR_W, AR_H, (150, 240, 160, 255)),
        ("ARTHUR ATTACK_3 (NEW)", arthur_anims["attack_3"], AR_W, AR_H, (255, 225, 110, 255)),
        ("ARTHUR UPPERCUT (NEW)", arthur_anims["uppercut"], AR_W, AR_H, (255, 225, 110, 255)),
        ("ARTHUR KICK (PACK)", slice_biker_frames("Biker_punch.png", [2, 3, 4, 5]), AR_W, AR_H, (150, 240, 160, 255)),
        ("ARTHUR HIGH_KICK (NEW)", arthur_anims["high_kick"], AR_W, AR_H, (130, 245, 210, 255)),
        ("ARTHUR SWEEP (NEW)", arthur_anims["sweep"], AR_W, AR_H, (130, 245, 210, 255)),
    ]

    max_cols = max(len(r[1]) for r in rows)
    cell_w = max(VEX_W, AR_W) * scale
    total_w = label_w + max_cols * (cell_w + pad) + pad
    total_h = 56 + sum(r[3] * scale + pad for r in rows) + pad

    sheet = np.full((total_h, total_w, 4), [20, 24, 32, 255], dtype=np.uint8)
    draw_text(sheet, 20, 16, "SECTOR ZERO - 4X NEAREST COMBAT FRAMES CONTACT SHEET", (235, 245, 255, 255), scale=4)

    y_cur = 56
    for label, frames, fw, fh, lbl_col in rows:
        rh = fh * scale
        draw_text(sheet, 16, y_cur + rh // 2 - 8, label, lbl_col, scale=3)
        for ci, fr in enumerate(frames):
            x0 = label_w + ci * (cell_w + pad)
            # Cell frame background + subtle checkerboard & crisp ground baseline indicator
            sheet[y_cur - 1 : y_cur + rh + 1, x0 - 1 : x0 + fw * scale + 1] = [55, 65, 84, 255]
            sheet[y_cur : y_cur + rh, x0 : x0 + fw * scale] = [30, 35, 46, 255]
            # Ground baseline highlight (bottom 1px row of sprite at 4x scale)
            sheet[y_cur + rh - 2 : y_cur + rh, x0 : x0 + fw * scale] = [75, 115, 110, 255]
            # 4x exact nearest-neighbor upscale
            up = np.repeat(np.repeat(fr, scale, axis=0), scale, axis=1)
            mask = up[..., 3:4] > 0
            sheet[y_cur : y_cur + rh, x0 : x0 + fw * scale] = np.where(
                mask, up, sheet[y_cur : y_cur + rh, x0 : x0 + fw * scale]
            )
        y_cur += rh + pad

    write_png(CONTACT_SHEET_PATH, sheet)
    print(f"Exported 4x contact sheet: {CONTACT_SHEET_PATH} ({total_w}x{total_h})")


def verify_and_save(
    out_dir: Path,
    anims: Dict[str, List[np.ndarray]],
    exp_w: int,
    exp_h: int,
    baseline_y: int,
    allowed_palette: set[RGBA],
    tag: str,
) -> None:
    for anim_name, frames in anims.items():
        for idx, fr in enumerate(frames, start=1):
            assert fr.shape == (exp_h, exp_w, 4), f"{tag}/{anim_name}-{idx} wrong shape {fr.shape}"
            ys, _ = np.where(fr[..., 3] > 0)
            assert len(ys) > 0 and int(ys.max()) == baseline_y, (
                f"{tag}/{anim_name}-{idx} baseline mismatch: max_y={int(ys.max())} != {baseline_y}"
            )
            # Verify 100% strict palette purity (zero anti-aliasing / stray colors)
            nz = fr[fr[..., 3] > 0]
            uniq = {tuple(int(v) for v in row) for row in np.unique(nz.reshape(-1, 4), axis=0)}
            extra = uniq - allowed_palette
            assert not extra, f"{tag}/{anim_name}-{idx} stray colors: {extra}"

            out_path = out_dir / anim_name / f"{anim_name}-{idx}.png"
            write_png(out_path, fr)
        print(f"  [{tag:<6}] {anim_name:<12} -> {len(frames)} frames ({exp_w}x{exp_h}, baseline y={baseline_y}, palette=100% pure)")


def main() -> None:
    print("=== Generating Surgical Pixel-Art Combat Frames (Vex & Arthur) ===")
    vex_parts = extract_vex_parts()
    arthur_parts = extract_arthur_parts()

    vex_anims = generate_vex_animations(vex_parts)
    arthur_anims = generate_arthur_animations(arthur_parts)

    verify_and_save(OUT_VEX_DIR, vex_anims, VEX_W, VEX_H, VEX_BASELINE, VEX_ALLOWED_PALETTE, "VEX")
    verify_and_save(OUT_ARTHUR_DIR, arthur_anims, AR_W, AR_H, AR_BASELINE, AR_ALLOWED_PALETTE, "ARTHUR")

    export_contact_sheet(vex_anims, arthur_anims)
    print("=== Done! ===")


if __name__ == "__main__":
    main()
