#!/usr/bin/env python3
"""
Blender CLI procedural 3D asset generator for SECTOR ZERO.
Run headless via:
    blender --background --python tools/generate_blender_assets.py

Generates clean, beveled, smooth-by-angle, UV-unwrapped multi-material .glb models
into assets/models/.
"""

from __future__ import annotations

import math
import os
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix, Vector

SCRIPT_DIR = Path(__file__).resolve().parent
ROOT_DIR = SCRIPT_DIR.parent
MODELS_DIR = ROOT_DIR / "assets" / "models"


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def get_or_create_material(
    name: str,
    base_color: tuple[float, float, float, float],
    metallic: float = 0.2,
    roughness: float = 0.5,
    emission_color: tuple[float, float, float, float] | None = None,
    emission_strength: float = 0.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.get(name)
    if mat is not None:
        return mat
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is None:
        mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf is not None:
        bsdf.inputs["Base Color"].default_value = base_color
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if emission_color is not None and emission_strength > 0.0:
            bsdf.inputs["Emission Color"].default_value = emission_color
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def setup_materials() -> dict[str, bpy.types.Material]:
    return {
        "steel_dark": get_or_create_material("Mat_Steel_Dark", (0.14, 0.17, 0.22, 1.0), 0.72, 0.46),
        "steel_worn": get_or_create_material("Mat_Steel_Worn", (0.24, 0.29, 0.36, 1.0), 0.65, 0.50),
        "steel_rust": get_or_create_material("Mat_Steel_Rust", (0.22, 0.18, 0.16, 1.0), 0.48, 0.66),
        "concrete": get_or_create_material("Mat_Concrete_Base", (0.18, 0.21, 0.25, 1.0), 0.04, 0.86),
        "hazard": get_or_create_material("Mat_Hazard_Amber", (0.68, 0.44, 0.14, 1.0), 0.20, 0.55),
        "lamp_bulb": get_or_create_material(
            "Mat_Lamp_Bulb",
            (1.0, 0.78, 0.45, 1.0),
            0.0,
            0.25,
            (1.0, 0.70, 0.34, 1.0),
            3.5,
        ),
        "car_paint": get_or_create_material("Mat_Car_Paint", (0.13, 0.17, 0.22, 1.0), 0.55, 0.34),
        "car_trim": get_or_create_material("Mat_Car_Trim", (0.05, 0.06, 0.08, 1.0), 0.25, 0.62),
        "car_glass": get_or_create_material("Mat_Car_Glass", (0.04, 0.08, 0.12, 1.0), 0.15, 0.08),
        "car_tire": get_or_create_material("Mat_Car_Tire", (0.04, 0.045, 0.055, 1.0), 0.0, 0.88),
        "car_rim": get_or_create_material("Mat_Car_Rim", (0.42, 0.47, 0.54, 1.0), 0.85, 0.30),
        "car_taillight": get_or_create_material(
            "Mat_Car_Taillight",
            (0.95, 0.12, 0.16, 1.0),
            0.0,
            0.2,
            (1.0, 0.12, 0.18, 1.0),
            2.8,
        ),
        "car_headlight": get_or_create_material(
            "Mat_Car_Headlight",
            (0.85, 0.86, 0.72, 1.0),
            0.0,
            0.2,
            (1.0, 0.90, 0.65, 1.0),
            0.9,
        ),
        "drum_rust": get_or_create_material("Mat_Drum_Rust", (0.17, 0.22, 0.25, 1.0), 0.50, 0.62),
        "drum_char": get_or_create_material("Mat_Drum_Char", (0.03, 0.03, 0.04, 1.0), 0.05, 0.95),
        "drum_ember": get_or_create_material(
            "Mat_Drum_Ember",
            (1.0, 0.36, 0.08, 1.0),
            0.0,
            0.85,
            (1.0, 0.36, 0.08, 1.0),
            3.8,
        ),
        "gantry_led": get_or_create_material(
            "Mat_Gantry_LED",
            (1.0, 0.18, 0.26, 1.0),
            0.0,
            0.25,
            (1.0, 0.18, 0.26, 1.0),
            2.4,
        ),
        "dumpster_body": get_or_create_material("Mat_Dumpster_Body", (0.16, 0.24, 0.23, 1.0), 0.38, 0.58),
    }


def ensure_slot(obj: bpy.types.Object, mat: bpy.types.Material) -> int:
    slots = obj.data.materials
    for idx, existing in enumerate(slots):
        if existing == mat:
            return idx
    slots.append(mat)
    return len(slots) - 1


def create_mesh_object(name: str, bm: bmesh.types.BMesh, mat: bpy.types.Material) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    for poly in obj.data.polygons:
        poly.material_index = 0
    return obj


def add_beveled_box(
    name: str,
    size: tuple[float, float, float],
    center: tuple[float, float, float],
    mat: bpy.types.Material,
    bevel: float = 0.02,
    segments: int = 2,
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel > 0.0:
        bmesh.ops.bevel(
            bm,
            geom=list(bm.edges),
            offset=bevel,
            segments=segments,
            affect="EDGES",
            clamp_overlap=True,
        )
    rot_mat = (
        Matrix.Rotation(math.radians(rot_deg[2]), 4, "Z")
        @ Matrix.Rotation(math.radians(rot_deg[1]), 4, "Y")
        @ Matrix.Rotation(math.radians(rot_deg[0]), 4, "X")
    )
    bmesh.ops.transform(bm, matrix=Matrix.Translation(center) @ rot_mat, verts=bm.verts)
    return create_mesh_object(name, bm, mat)


def add_cylinder(
    name: str,
    r_bot: float,
    r_top: float,
    height: float,
    center: tuple[float, float, float],
    mat: bpy.types.Material,
    segs: int = 16,
    bevel: float = 0.01,
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segs,
        radius1=r_bot,
        radius2=r_top,
        depth=height,
    )
    if bevel > 0.0:
        cap_edges = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-4]
        if cap_edges:
            bmesh.ops.bevel(
                bm,
                geom=cap_edges,
                offset=bevel,
                segments=1,
                affect="EDGES",
                clamp_overlap=True,
            )
    rot_mat = (
        Matrix.Rotation(math.radians(rot_deg[2]), 4, "Z")
        @ Matrix.Rotation(math.radians(rot_deg[1]), 4, "Y")
        @ Matrix.Rotation(math.radians(rot_deg[0]), 4, "X")
    )
    bmesh.ops.transform(bm, matrix=Matrix.Translation(center) @ rot_mat, verts=bm.verts)
    return create_mesh_object(name, bm, mat)


def add_beam_between(
    name: str,
    p0: tuple[float, float, float],
    p1: tuple[float, float, float],
    thickness: float,
    mat: bpy.types.Material,
    bevel: float = 0.012,
) -> bpy.types.Object:
    v0 = Vector(p0)
    v1 = Vector(p1)
    delta = v1 - v0
    length = delta.length
    mid = (v0 + v1) * 0.5
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(thickness, thickness, length), verts=bm.verts)
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=1, affect="EDGES", clamp_overlap=True)
    quat = delta.normalized().to_track_quat("Z", "Y")
    bmesh.ops.transform(bm, matrix=Matrix.Translation(mid) @ quat.to_matrix().to_4x4(), verts=bm.verts)
    return create_mesh_object(name, bm, mat)


def finalize_and_export(parts: list[bpy.types.Object], model_name: str, out_path: Path) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1:
        bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = model_name
    obj.data.name = model_name + "_Mesh"

    # Smooth shading by angle and clean UV unwrap
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38.0))
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.015)
    bpy.ops.object.mode_set(mode="OBJECT")

    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    print(f"[blender] Exported {out_path.relative_to(ROOT_DIR)} (polys={len(obj.data.polygons)}, mats={len(obj.data.materials)})")


def build_streetlamp_double(mats: dict[str, bpy.types.Material]) -> Path:
    reset_scene()
    mats = setup_materials()
    parts: list[bpy.types.Object] = []

    # Octagonal stepped plinth + anchor collar
    parts.append(add_cylinder("PlinthBase", 0.24, 0.22, 0.34, (0.0, 0.0, 0.17), mats["concrete"], segs=8, bevel=0.02))
    parts.append(add_cylinder("PlinthCollar", 0.15, 0.12, 0.18, (0.0, 0.0, 0.42), mats["steel_dark"], segs=8, bevel=0.015))
    # Main tapered mast + decorative rings + electrical junction box
    parts.append(add_cylinder("MastLower", 0.105, 0.088, 2.20, (0.0, 0.0, 1.58), mats["steel_dark"], segs=12, bevel=0.01))
    parts.append(add_cylinder("MastRing1", 0.115, 0.115, 0.08, (0.0, 0.0, 2.68), mats["steel_worn"], segs=12, bevel=0.01))
    parts.append(add_cylinder("MastUpper", 0.082, 0.065, 2.45, (0.0, 0.0, 3.92), mats["steel_dark"], segs=12, bevel=0.01))
    parts.append(add_beveled_box("JunctionBox", (0.20, 0.16, 0.36), (0.0, -0.09, 2.10), mats["steel_worn"], bevel=0.02))
    parts.append(add_cylinder("CrownHub", 0.11, 0.10, 0.22, (0.0, 0.0, 5.18), mats["steel_worn"], segs=10, bevel=0.015))

    # Double-headed angled retro-cyberpunk arms (spread along X, tilted forward toward street -Y)
    for side in (-1.0, 1.0):
        elbow = (side * 0.45, -0.14, 5.30)
        tip = (side * 0.92, -0.32, 5.44)
        parts.append(add_beam_between(f"ArmA_{int(side)}", (0.0, 0.0, 5.18), elbow, 0.075, mats["steel_dark"], bevel=0.012))
        parts.append(add_beam_between(f"ArmB_{int(side)}", elbow, tip, 0.065, mats["steel_dark"], bevel=0.012))
        # Truss strut under each arm
        parts.append(add_beam_between(f"Strut_{int(side)}", (0.0, 0.0, 4.78), elbow, 0.036, mats["steel_worn"], bevel=0.006))

        # Angled cobra-head lamp housing + side fins + recessed warm bulb
        head_x = side * 1.06
        head_y = -0.36
        head_z = 5.42
        yaw = side * -12.0
        parts.append(
            add_beveled_box(
                f"HoodTop_{int(side)}",
                (0.56, 0.34, 0.11),
                (head_x, head_y, head_z + 0.04),
                mats["steel_worn"],
                bevel=0.025,
                rot_deg=(-12.0, side * 10.0, yaw),
            )
        )
        parts.append(
            add_beveled_box(
                f"HoodRim_{int(side)}",
                (0.50, 0.30, 0.06),
                (head_x, head_y, head_z - 0.02),
                mats["steel_dark"],
                bevel=0.015,
                rot_deg=(-12.0, side * 10.0, yaw),
            )
        )
        parts.append(
            add_beveled_box(
                f"Bulb_{int(side)}",
                (0.36, 0.18, 0.045),
                (head_x, head_y, head_z - 0.045),
                mats["lamp_bulb"],
                bevel=0.01,
                rot_deg=(-12.0, side * 10.0, yaw),
            )
        )

    out = MODELS_DIR / "streetlamp_double.glb"
    finalize_and_export(parts, "StreetlampDouble", out)
    return out


def build_rooftop_deck_truss() -> Path:
    reset_scene()
    mats = setup_materials()
    parts: list[bpy.types.Object] = []

    # Origin (0,0,0) maps to world (-2.0, 0.0, -0.4)
    # Deck spans X = -21.0 .. 0.0, Y_blender = -1.7 .. +1.7, top surface at Z_blender = 4.0
    deck_cx = -10.5
    deck_w = 21.0

    # Main top steel deck plate + beveled edge perimeter I-beam girders
    parts.append(add_beveled_box("DeckPlate", (deck_w, 3.40, 0.24), (deck_cx, 0.0, 3.88), mats["steel_dark"], bevel=0.025))
    parts.append(add_beveled_box("FrontGirder", (deck_w + 0.1, 0.26, 0.42), (deck_cx, -1.62, 3.74), mats["steel_worn"], bevel=0.03))
    parts.append(add_beveled_box("BackGirder", (deck_w + 0.1, 0.26, 0.42), (deck_cx, 1.62, 3.74), mats["steel_worn"], bevel=0.03))
    parts.append(add_beveled_box("DeckHazardTrim", (deck_w, 0.10, 0.08), (deck_cx, -1.72, 3.97), mats["hazard"], bevel=0.012))

    # Ribbed deck plank ribs along X for crisp silhouette
    for gx in range(-20, 0, 2):
        parts.append(add_beveled_box(f"CrossJoist_{gx}", (0.18, 3.16, 0.26), (float(gx), 0.0, 3.66), mats["steel_dark"], bevel=0.02))

    # 5 heavy beveled I-beam columns + concrete footings (front & back rows)
    col_xs = [-19.8, -15.0, -10.2, -5.4, -0.35]
    for idx, cx in enumerate(col_xs):
        for side_name, cy in [("F", -1.48), ("B", 1.48)]:
            parts.append(add_beveled_box(f"Footing_{side_name}_{idx}", (0.56, 0.56, 0.28), (cx, cy, 0.14), mats["concrete"], bevel=0.03))
            parts.append(add_beveled_box(f"Col_{side_name}_{idx}", (0.30, 0.30, 3.55), (cx, cy, 1.92), mats["steel_worn"], bevel=0.03))
            # Column gusset flange
            parts.append(add_beveled_box(f"Cap_{side_name}_{idx}", (0.44, 0.44, 0.16), (cx, cy, 3.58), mats["steel_dark"], bevel=0.02))

    # Back X-bracing diagonal steel trusses between columns (leaving front open to street)
    for i in range(len(col_xs) - 1):
        x0, x1 = col_xs[i], col_xs[i + 1]
        parts.append(add_beam_between(f"TrussA_{i}", (x0, 1.44, 0.35), (x1, 1.44, 3.45), 0.10, mats["steel_dark"]))
        parts.append(add_beam_between(f"TrussB_{i}", (x0, 1.44, 3.45), (x1, 1.44, 0.35), 0.10, mats["steel_dark"]))

    # Thick horizontal industrial pipes + clamped brackets under the deck
    parts.append(add_cylinder("PipeUpper", 0.17, 0.17, 20.2, (-10.4, 0.95, 2.95), mats["steel_rust"], segs=14, bevel=0.015, rot_deg=(0.0, 90.0, 0.0)))
    parts.append(add_cylinder("PipeLower", 0.23, 0.23, 20.2, (-10.4, 1.10, 1.65), mats["steel_worn"], segs=14, bevel=0.015, rot_deg=(0.0, 90.0, 0.0)))
    for px in [-18.0, -13.0, -8.0, -3.0]:
        parts.append(add_cylinder(f"ClampU_{px}", 0.21, 0.21, 0.12, (float(px), 0.95, 2.95), mats["steel_dark"], segs=12, bevel=0.01, rot_deg=(0.0, 90.0, 0.0)))
        parts.append(add_cylinder(f"ClampL_{px}", 0.27, 0.27, 0.12, (float(px), 1.10, 1.65), mats["steel_dark"], segs=12, bevel=0.01, rot_deg=(0.0, 90.0, 0.0)))

    # Open back steel safety guardrail (Y_blender = +1.62 -> Godot Z = -2.02)
    for rx in range(-20, 1, 2):
        parts.append(add_beveled_box(f"RailPost_{rx}", (0.08, 0.08, 1.16), (float(rx), 1.62, 4.58), mats["steel_worn"], bevel=0.012))
    parts.append(add_cylinder("BackRailTop", 0.04, 0.04, 20.8, (-10.4, 1.62, 5.14), mats["steel_worn"], segs=10, bevel=0.01, rot_deg=(0.0, 90.0, 0.0)))
    parts.append(add_cylinder("BackRailMid", 0.03, 0.03, 20.8, (-10.4, 1.62, 4.62), mats["steel_dark"], segs=10, bevel=0.01, rot_deg=(0.0, 90.0, 0.0)))
    parts.append(add_beveled_box("BackToeKick", (20.8, 0.05, 0.14), (-10.4, 1.62, 4.07), mats["hazard"], bevel=0.008))

    # Industrial staircase descending from (X=0.0, Z=4.0) down to (X=+4.8, Z=0.0)
    stair_len = math.hypot(4.6, 3.85)
    stair_pitch = math.degrees(math.atan2(3.85, 4.6))
    for side_name, sy in [("F", -1.24), ("B", 1.24)]:
        parts.append(
            add_beveled_box(
                f"Stringer_{side_name}",
                (stair_len, 0.14, 0.30),
                (2.40, sy, 2.02),
                mats["steel_worn"],
                bevel=0.02,
                rot_deg=(0.0, stair_pitch, 0.0),
            )
        )
        # Stair base landing plate & handrail posts
        parts.append(add_beveled_box(f"StairBase_{side_name}", (0.55, 0.24, 0.16), (4.68, sy, 0.08), mats["concrete"], bevel=0.02))
        for t in (0.0, 0.33, 0.66, 1.0):
            px = 4.7 * t
            pz = 4.0 * (1.0 - t)
            parts.append(add_beveled_box(f"StairPost_{side_name}_{int(t*10)}", (0.07, 0.07, 0.98), (px, sy, pz + 0.49), mats["steel_dark"], bevel=0.01))
        parts.append(
            add_beam_between(
                f"StairHandrail_{side_name}",
                (0.0, sy, 4.98),
                (4.75, sy, 0.98),
                0.06,
                mats["hazard"],
                bevel=0.01,
            )
        )

    # 13 beveled perforated stair treads
    num_treads = 13
    for i in range(num_treads):
        t = (i + 0.5) / float(num_treads)
        tx = 4.8 * t
        tz = 4.0 * (1.0 - t)
        parts.append(add_beveled_box(f"Tread_{i}", (0.42, 2.38, 0.09), (tx, 0.0, tz), mats["steel_dark"], bevel=0.015))

    out = MODELS_DIR / "rooftop_deck_truss.glb"
    finalize_and_export(parts, "RooftopDeckTruss", out)
    return out


def build_retro_car_80s() -> Path:
    reset_scene()
    mats = setup_materials()
    parts: list[bpy.types.Object] = []

    # Sculpted 1980s cyberpunk wedge coupe profile in (X, Z) extruded across Y (-0.82 .. +0.82)
    # Front nose at X=+1.85, rear tail at X=-1.85, ground at Z=0.0
    bm = bmesh.new()
    profile_xz = [
        (-1.82, 0.30),
        (-1.86, 0.68),
        (-1.58, 0.88),
        (-0.98, 1.18),  # Fastback slope
        (0.18, 1.22),   # Roof peak
        (0.84, 0.80),   # Windshield base
        (1.78, 0.56),   # Wedge nose
        (1.86, 0.34),
        (1.65, 0.24),
        (-1.65, 0.24),
    ]
    half_w = 0.80
    front_verts = [bm.verts.new((x, -half_w, z)) for (x, z) in profile_xz]
    back_verts = [bm.verts.new((x, half_w, z)) for (x, z) in profile_xz]
    bm.faces.new(front_verts)
    bm.faces.new(list(reversed(back_verts)))
    n = len(profile_xz)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([front_verts[i], front_verts[j], back_verts[j], back_verts[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.04, segments=2, affect="EDGES", clamp_overlap=True)
    parts.append(create_mesh_object("CarBodyShell", bm, mats["car_paint"]))

    # Tapered greenhouse cabin glass inset (slightly recessed/tapered inward on Y)
    bm_glass = bmesh.new()
    glass_xz = [
        (-1.44, 0.89),
        (-0.94, 1.16),
        (0.16, 1.19),
        (0.78, 0.81),
        (-0.92, 0.82),
    ]
    gw = 0.72
    gf = [bm_glass.verts.new((x, -gw, z)) for (x, z) in glass_xz]
    gb = [bm_glass.verts.new((x, gw, z)) for (x, z) in glass_xz]
    # Extrude slightly wider than cabin sides? No, slightly proud along glass window band (0.83)
    gw_out = 0.815
    gf = [bm_glass.verts.new((x, -gw_out, z)) for (x, z) in glass_xz]
    gb = [bm_glass.verts.new((x, gw_out, z)) for (x, z) in glass_xz]
    bm_glass.faces.new(gf)
    bm_glass.faces.new(list(reversed(gb)))
    gn = len(glass_xz)
    for i in range(gn):
        j = (i + 1) % gn
        bm_glass.faces.new([gf[i], gf[j], gb[j], gb[i]])
    bmesh.ops.recalc_face_normals(bm_glass, faces=bm_glass.faces)
    bmesh.ops.bevel(bm_glass, geom=list(bm_glass.edges), offset=0.015, segments=1, affect="EDGES", clamp_overlap=True)
    parts.append(create_mesh_object("CabinGlass", bm_glass, mats["car_glass"]))

    # Bumpers, side skirts, front splitter, & rear louvers
    parts.append(add_beveled_box("FrontBumper", (0.18, 1.66, 0.16), (1.84, 0.0, 0.32), mats["car_trim"], bevel=0.025))
    parts.append(add_beveled_box("RearBumper", (0.18, 1.66, 0.18), (-1.83, 0.0, 0.34), mats["car_trim"], bevel=0.025))
    parts.append(add_beveled_box("SideSkirtL", (2.10, 0.08, 0.14), (0.0, -0.82, 0.28), mats["car_trim"], bevel=0.015))
    parts.append(add_beveled_box("SideSkirtR", (2.10, 0.08, 0.14), (0.0, 0.82, 0.28), mats["car_trim"], bevel=0.015))
    # Rear fastback louvers
    for li in range(4):
        t = li / 3.0
        parts.append(
            add_beveled_box(
                f"Louver_{li}",
                (0.14, 1.18, 0.04),
                (-1.02 - t * 0.42, 0.0, 1.14 - t * 0.20),
                mats["car_trim"],
                bevel=0.008,
                rot_deg=(0.0, -24.0, 0.0),
            )
        )

    # Wheel well arches & 4 beveled tires + turbine rims touching ground Z = 0.0
    for wx in (-1.12, 1.14):
        for wy in (-0.74, 0.74):
            # Dark wheel arch housing (kept cleanly above ground plane)
            parts.append(add_cylinder(f"Arch_{wx}_{wy}", 0.36, 0.36, 0.26, (wx, wy * 0.92, 0.37), mats["car_trim"], segs=14, bevel=0.01, rot_deg=(90.0, 0.0, 0.0)))
            # Rubber tire
            parts.append(add_cylinder(f"Tire_{wx}_{wy}", 0.31, 0.31, 0.22, (wx, wy, 0.31), mats["car_tire"], segs=18, bevel=0.025, rot_deg=(90.0, 0.0, 0.0)))
            # Alloy hub rim
            rim_y = wy + (-0.09 if wy < 0 else 0.09)
            parts.append(add_cylinder(f"Rim_{wx}_{wy}", 0.18, 0.18, 0.06, (wx, rim_y, 0.31), mats["car_rim"], segs=12, bevel=0.01, rot_deg=(90.0, 0.0, 0.0)))

    # Separate emissive red taillight light-bar & dim front headlights
    parts.append(add_beveled_box("TaillightBar", (0.06, 1.44, 0.11), (-1.86, 0.0, 0.64), mats["car_taillight"], bevel=0.012))
    for hy in (-0.54, 0.54):
        parts.append(add_beveled_box(f"Headlight_{hy}", (0.06, 0.30, 0.09), (1.84, hy, 0.48), mats["car_headlight"], bevel=0.012))

    out = MODELS_DIR / "retro_car_80s.glb"
    finalize_and_export(parts, "RetroCar80s", out)
    return out


def build_oil_drum_fire() -> Path:
    reset_scene()
    mats = setup_materials()
    parts: list[bpy.types.Object] = []

    # Hollow ribbed cylindrical oil drum built cleanly via revolved profile in bmesh
    bm = bmesh.new()
    segs = 20
    # Radial profile (radius, z) from outer bottom -> up outer wall -> rolled top rim -> down inner wall
    profile = [
        (0.0, 0.0),
        (0.33, 0.0),
        (0.34, 0.04),
        (0.33, 0.28),
        (0.355, 0.30),  # Lower rolling rib
        (0.355, 0.33),
        (0.33, 0.35),
        (0.33, 0.59),
        (0.355, 0.61),  # Upper rolling rib
        (0.355, 0.64),
        (0.33, 0.66),
        (0.33, 0.89),
        (0.345, 0.91),  # Top rolled chime
        (0.315, 0.92),
        (0.30, 0.88),   # Inner wall drop
        (0.295, 0.52),
        (0.0, 0.52),
    ]
    rings = []
    for r, z in profile:
        if r == 0.0:
            v_center = bm.verts.new((0.0, 0.0, z))
            rings.append([v_center])
        else:
            ring = []
            for s in range(segs):
                ang = (2.0 * math.pi * s) / segs
                ring.append(bm.verts.new((r * math.cos(ang), r * math.sin(ang), z)))
            rings.append(ring)

    for idx in range(len(rings) - 1):
        r0 = rings[idx]
        r1 = rings[idx + 1]
        if len(r0) == 1 and len(r1) == segs:
            for s in range(segs):
                sn = (s + 1) % segs
                bm.faces.new([r0[0], r1[sn], r1[s]])
        elif len(r0) == segs and len(r1) == 1:
            for s in range(segs):
                sn = (s + 1) % segs
                bm.faces.new([r0[s], r0[sn], r1[0]])
        elif len(r0) == segs and len(r1) == segs:
            for s in range(segs):
                sn = (s + 1) % segs
                bm.faces.new([r0[s], r0[sn], r1[sn], r1[s]])

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    drum_obj = create_mesh_object("OilDrumShell", bm, mats["drum_rust"])
    char_slot = ensure_slot(drum_obj, mats["drum_char"])
    for poly in drum_obj.data.polygons:
        if poly.center.z >= 0.51 and poly.normal.z > -0.2 and (poly.center.x ** 2 + poly.center.y ** 2) < (0.312 ** 2):
            poly.material_index = char_slot
    parts.append(drum_obj)

    # Glowing burning ember bed inside the barrel
    parts.append(add_cylinder("EmberBed", 0.28, 0.25, 0.08, (0.0, 0.0, 0.62), mats["drum_ember"], segs=14, bevel=0.02))
    # Charred scrap planks poking out slightly
    parts.append(add_beveled_box("ScrapLogA", (0.08, 0.36, 0.07), (-0.06, 0.02, 0.72), mats["drum_char"], bevel=0.012, rot_deg=(28.0, 16.0, 22.0)))
    parts.append(add_beveled_box("ScrapLogB", (0.07, 0.34, 0.06), (0.08, -0.04, 0.71), mats["drum_char"], bevel=0.012, rot_deg=(-22.0, -18.0, -35.0)))

    out = MODELS_DIR / "oil_drum_fire.glb"
    finalize_and_export(parts, "OilDrumFire", out)
    return out


def build_security_gantry() -> Path:
    reset_scene()
    mats = setup_materials()
    parts: list[bpy.types.Object] = []

    # Spans Godot Z = -1.58 .. +0.85 -> Blender Y = +1.58 .. -0.85 (center Y = +0.365)
    y_back = 1.58
    y_front = -0.85
    y_mid = (y_back + y_front) * 0.5
    span_y = y_back - y_front

    # Heavy concrete/steel floor threshold + beveled pillar bases
    parts.append(add_beveled_box("ThresholdPlate", (0.54, span_y + 0.52, 0.08), (0.0, y_mid, 0.04), mats["steel_dark"], bevel=0.015))
    for pname, py in [("Back", y_back), ("Front", y_front)]:
        parts.append(add_beveled_box(f"PillarFoot_{pname}", (0.58, 0.58, 0.24), (0.0, py, 0.12), mats["concrete"], bevel=0.025))
        parts.append(add_beveled_box(f"Pillar_{pname}", (0.38, 0.38, 3.25), (0.0, py, 1.82), mats["steel_worn"], bevel=0.035))
        parts.append(add_beveled_box(f"PillarCollar_{pname}", (0.44, 0.44, 0.22), (0.0, py, 3.30), mats["hazard"], bevel=0.02))

    # Overhead beveled truss gantry crossbeam + beacon housing
    parts.append(add_beveled_box("GantryCrossbeam", (0.48, span_y + 0.68, 0.38), (0.0, y_mid, 3.44), mats["steel_dark"], bevel=0.035))
    parts.append(add_beveled_box("GantryTopCap", (0.34, span_y + 0.32, 0.14), (0.0, y_mid, 3.68), mats["steel_worn"], bevel=0.02))
    parts.append(add_beveled_box("GantryHeaderLED", (0.50, 0.60, 0.10), (-0.02, y_mid, 3.44), mats["gantry_led"], bevel=0.01))

    # Mounted security control terminal box on front pillar facing approaching player (-X)
    parts.append(add_beveled_box("TerminalHousing", (0.34, 0.32, 0.56), (-0.24, y_front + 0.14, 1.28), mats["steel_dark"], bevel=0.025))
    parts.append(add_beveled_box("TerminalScreen", (0.06, 0.20, 0.22), (-0.40, y_front + 0.14, 1.34), mats["gantry_led"], bevel=0.01))

    # 4 recessed laser emitter nodes along inner faces of both pillars
    for idx, ez in enumerate([0.55, 1.15, 1.75, 2.35]):
        parts.append(add_cylinder(f"EmitterB_{idx}", 0.065, 0.055, 0.12, (0.0, y_back - 0.20, ez), mats["steel_dark"], segs=10, bevel=0.01, rot_deg=(90.0, 0.0, 0.0)))
        parts.append(add_cylinder(f"EmitterF_{idx}", 0.065, 0.055, 0.12, (0.0, y_front + 0.20, ez), mats["steel_dark"], segs=10, bevel=0.01, rot_deg=(90.0, 0.0, 0.0)))

    out = MODELS_DIR / "security_gantry.glb"
    finalize_and_export(parts, "SecurityGantry", out)
    return out


def build_alley_dumpster() -> Path:
    reset_scene()
    mats = setup_materials()
    parts: list[bpy.types.Object] = []

    # Climbable & pushable dumpster footprint: ~1.28m (X) x 1.12m (Y) x 1.15m (Z)
    # 4 steel caster forks + rubber wheels touching Z = 0.0
    for wx in (-0.48, 0.48):
        for wy in (-0.42, 0.42):
            parts.append(add_beveled_box(f"CasterBracket_{wx}_{wy}", (0.12, 0.10, 0.10), (wx, wy, 0.12), mats["steel_dark"], bevel=0.01))
            parts.append(add_cylinder(f"CasterWheel_{wx}_{wy}", 0.065, 0.065, 0.06, (wx, wy, 0.065), mats["car_tire"], segs=12, bevel=0.01, rot_deg=(90.0, 0.0, 0.0)))

    # Tapered beveled dumpster bin hull (Z = 0.16 .. 1.04)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        if v.co.z < 0:
            v.co.x *= 1.16
            v.co.y *= 1.00
            v.co.z = 0.16
        else:
            v.co.x *= 1.26
            v.co.y *= 1.10
            v.co.z = 1.04
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.03, segments=2, affect="EDGES", clamp_overlap=True)
    parts.append(create_mesh_object("DumpsterHull", bm, mats["dumpster_body"]))

    # Rolled top collar rim, vertical side ribs, fork pockets, & hazard stripes
    parts.append(add_beveled_box("TopRim", (1.32, 1.16, 0.07), (0.0, 0.0, 1.04), mats["steel_dark"], bevel=0.015))
    for rx in (-0.42, 0.0, 0.42):
        parts.append(add_beveled_box(f"SideRibF_{rx}", (0.08, 0.06, 0.72), (rx, -0.54, 0.60), mats["dumpster_body"], bevel=0.012))
        parts.append(add_beveled_box(f"SideRibB_{rx}", (0.08, 0.06, 0.72), (rx, 0.54, 0.60), mats["dumpster_body"], bevel=0.012))
    for sx in (-0.64, 0.64):
        parts.append(add_beveled_box(f"ForkPocket_{sx}", (0.08, 0.42, 0.14), (sx, 0.0, 0.44), mats["steel_dark"], bevel=0.012))
    parts.append(add_beveled_box("HazardStripF", (0.96, 0.04, 0.07), (0.0, -0.56, 0.88), mats["hazard"], bevel=0.008))

    # Flat climbable split steel/polymer lid at Z = 1.15m top surface
    parts.append(add_beveled_box("LidLeft", (0.62, 1.12, 0.075), (-0.32, 0.0, 1.11), mats["steel_dark"], bevel=0.015))
    parts.append(add_beveled_box("LidRight", (0.62, 1.12, 0.075), (0.32, 0.0, 1.11), mats["steel_dark"], bevel=0.015))

    out = MODELS_DIR / "alley_dumpster.glb"
    finalize_and_export(parts, "AlleyDumpster", out)
    return out


def build_loot_crate() -> Path:
    """Bonus beveled industrial supply crate so no raw BoxMesh cubes are used for loot props."""
    reset_scene()
    mats = setup_materials()
    parts: list[bpy.types.Object] = []

    parts.append(add_beveled_box("CrateBody", (0.94, 0.72, 0.52), (0.0, 0.0, 0.28), mats["dumpster_body"], bevel=0.028))
    parts.append(add_beveled_box("CrateSkidL", (0.98, 0.16, 0.06), (0.0, -0.26, 0.03), mats["steel_dark"], bevel=0.01))
    parts.append(add_beveled_box("CrateSkidR", (0.98, 0.16, 0.06), (0.0, 0.26, 0.03), mats["steel_dark"], bevel=0.01))
    parts.append(add_beveled_box("CrateLid", (1.00, 0.76, 0.14), (0.0, 0.0, 0.59), mats["steel_worn"], bevel=0.025))
    parts.append(add_beveled_box("CrateClaspL", (0.10, 0.06, 0.18), (-0.28, -0.38, 0.48), mats["hazard"], bevel=0.01))
    parts.append(add_beveled_box("CrateClaspR", (0.10, 0.06, 0.18), (0.28, -0.38, 0.48), mats["hazard"], bevel=0.01))

    out = MODELS_DIR / "loot_crate.glb"
    finalize_and_export(parts, "LootCrate", out)
    return out


def main() -> int:
    MODELS_DIR.mkdir(parents=True, exist_ok=True)
    exported = [
        build_streetlamp_double({}),
        build_rooftop_deck_truss(),
        build_retro_car_80s(),
        build_oil_drum_fire(),
        build_security_gantry(),
        build_alley_dumpster(),
        build_loot_crate(),
    ]
    print(f"[blender] Completed {len(exported)} .glb models in {MODELS_DIR.relative_to(ROOT_DIR)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
