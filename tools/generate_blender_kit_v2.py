#!/usr/bin/env python3
"""
Blender CLI procedural 3D architectural depth kit v2 for SECTOR ZERO.
Run headless via:
    blender --background --python tools/generate_blender_kit_v2.py

Exports 5 beveled, smooth-by-angle, UV-unwrapped multi-material .glb models
into assets/models/:
  1. gantry_arch_gears.glb
  2. grated_overpass_bridge.glb
  3. shop_kiosk_detailed.glb
  4. hanging_lantern_wire.glb
  5. street_clutter_kit.glb (6 named modular props at local origins)
"""

from __future__ import annotations

import math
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
        "steel_dark": get_or_create_material("Mat_V2_Steel_Dark", (0.12, 0.15, 0.20, 1.0), 0.74, 0.45),
        "steel_worn": get_or_create_material("Mat_V2_Steel_Worn", (0.24, 0.29, 0.36, 1.0), 0.65, 0.50),
        "steel_rust": get_or_create_material("Mat_V2_Steel_Rust", (0.25, 0.18, 0.15, 1.0), 0.48, 0.66),
        "brass_gear": get_or_create_material("Mat_V2_Brass_Gear", (0.42, 0.31, 0.17, 1.0), 0.78, 0.40),
        "concrete": get_or_create_material("Mat_V2_Concrete", (0.19, 0.22, 0.26, 1.0), 0.05, 0.85),
        "hazard": get_or_create_material("Mat_V2_Hazard_Amber", (0.68, 0.44, 0.14, 1.0), 0.18, 0.54),
        "cable_rubber": get_or_create_material("Mat_V2_Cable_Rubber", (0.04, 0.05, 0.07, 1.0), 0.08, 0.78),
        "awning_teal": get_or_create_material("Mat_V2_Awning_Teal", (0.14, 0.30, 0.34, 1.0), 0.22, 0.66),
        "counter_wood": get_or_create_material("Mat_V2_Counter_Wood", (0.24, 0.17, 0.12, 1.0), 0.06, 0.68),
        "crate_olive": get_or_create_material("Mat_V2_Crate_Olive", (0.18, 0.26, 0.25, 1.0), 0.36, 0.58),
        "lamp_warm": get_or_create_material(
            "Mat_V2_Lamp_Warm",
            (1.0, 0.76, 0.40, 1.0),
            0.0,
            0.22,
            (1.0, 0.68, 0.28, 1.0),
            3.2,
        ),
        "lantern_paper_amber": get_or_create_material(
            "Mat_V2_Lantern_Amber",
            (1.0, 0.70, 0.32, 1.0),
            0.0,
            0.40,
            (1.0, 0.64, 0.24, 1.0),
            2.6,
        ),
        "lantern_paper_red": get_or_create_material(
            "Mat_V2_Lantern_Red",
            (0.95, 0.32, 0.24, 1.0),
            0.0,
            0.40,
            (0.96, 0.30, 0.20, 1.0),
            2.1,
        ),
        "monitor_teal": get_or_create_material(
            "Mat_V2_Monitor_Teal",
            (0.24, 0.88, 0.82, 1.0),
            0.05,
            0.18,
            (0.24, 0.88, 0.82, 1.0),
            1.8,
        ),
        "led_amber": get_or_create_material(
            "Mat_V2_LED_Amber",
            (1.0, 0.66, 0.24, 1.0),
            0.0,
            0.25,
            (1.0, 0.66, 0.24, 1.0),
            1.9,
        ),
    }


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
    bevel: float = 0.01,
) -> bpy.types.Object:
    v0 = Vector(p0)
    v1 = Vector(p1)
    delta = v1 - v0
    length = max(0.01, delta.length)
    mid = (v0 + v1) * 0.5
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(thickness, thickness, length), verts=bm.verts)
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=1, affect="EDGES", clamp_overlap=True)
    quat = delta.normalized().to_track_quat("Z", "Y")
    bmesh.ops.transform(bm, matrix=Matrix.Translation(mid) @ quat.to_matrix().to_4x4(), verts=bm.verts)
    return create_mesh_object(name, bm, mat)


def add_toothed_gear(
    name: str,
    outer_r: float,
    thickness: float,
    teeth: int,
    center: tuple[float, float, float],
    mat_rim: bpy.types.Material,
    mat_hub: bpy.types.Material,
    rot_deg: tuple[float, float, float] = (0.0, 90.0, 0.0),
) -> list[bpy.types.Object]:
    objs: list[bpy.types.Object] = []
    # Main gear disc
    objs.append(add_cylinder(name + "_Disc", outer_r * 0.84, outer_r * 0.84, thickness, center, mat_rim, segs=max(12, teeth), bevel=0.012, rot_deg=rot_deg))
    # Hub axle collar
    objs.append(add_cylinder(name + "_Hub", outer_r * 0.30, outer_r * 0.30, thickness * 1.65, center, mat_hub, segs=12, bevel=0.01, rot_deg=rot_deg))

    rot_mat = (
        Matrix.Rotation(math.radians(rot_deg[2]), 4, "Z")
        @ Matrix.Rotation(math.radians(rot_deg[1]), 4, "Y")
        @ Matrix.Rotation(math.radians(rot_deg[0]), 4, "X")
    )
    tooth_w = (2.0 * math.pi * outer_r) / (teeth * 2.2)
    tooth_r = outer_r * 0.18
    for ti in range(teeth):
        ang = (2.0 * math.pi * ti) / teeth
        local_pos = Vector((math.cos(ang) * (outer_r * 0.88), math.sin(ang) * (outer_r * 0.88), 0.0))
        world_pos = Vector(center) + (rot_mat.to_3x3() @ local_pos)
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=(tooth_r, tooth_w, thickness * 0.92), verts=bm.verts)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.008, segments=1, affect="EDGES", clamp_overlap=True)
        local_rot = Matrix.Rotation(ang, 4, "Z")
        bmesh.ops.transform(bm, matrix=Matrix.Translation(world_pos) @ rot_mat @ local_rot, verts=bm.verts)
        objs.append(create_mesh_object(f"{name}_Tooth_{ti}", bm, mat_rim))
    return objs


def add_torus_coil(
    name: str,
    major_r: float,
    minor_r: float,
    center: tuple[float, float, float],
    mat: bpy.types.Material,
    major_segs: int = 20,
    minor_segs: int = 8,
    squash_z: float = 0.8,
) -> bpy.types.Object:
    bm = bmesh.new()
    rings: list[list[bmesh.types.BMVert]] = []
    for i in range(major_segs):
        theta = (2.0 * math.pi * i) / major_segs
        ct, st = math.cos(theta), math.sin(theta)
        ring: list[bmesh.types.BMVert] = []
        for j in range(minor_segs):
            phi = (2.0 * math.pi * j) / minor_segs
            r = major_r + minor_r * math.cos(phi)
            x = r * ct
            y = r * st
            z = minor_r * math.sin(phi) * squash_z
            ring.append(bm.verts.new((x + center[0], y + center[1], z + center[2])))
        rings.append(ring)
    for i in range(major_segs):
        ni = (i + 1) % major_segs
        for j in range(minor_segs):
            nj = (j + 1) % minor_segs
            bm.faces.new([rings[i][j], rings[ni][j], rings[ni][nj], rings[i][nj]])
    return create_mesh_object(name, bm, mat)


def join_parts(parts: list[bpy.types.Object], obj_name: str) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1:
        bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = obj_name
    obj.data.name = obj_name + "_Mesh"
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38.0))
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.015)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def export_selected(out_path: Path, objs: list[bpy.types.Object]) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objs:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=False,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    total_polys = sum(len(o.data.polygons) for o in objs)
    print(f"[blender_v2] Exported {out_path.relative_to(ROOT_DIR)} (objects={len(objs)}, polys={total_polys})")


def build_gantry_arch_gears() -> Path:
    """
    Overhead riveted steel industrial archway spanning the street with decorative
    interlocking gears, pipes, and hanging lamp mounts.
    Blender Y maps to Godot -Z. Spans Z_godot = -2.35 (Y_bl = +2.35) to Z_godot = +3.10 (Y_bl = -3.10).
    Clear vertical headroom inside arch: Z_bl >= 5.3m.
    """
    reset_scene()
    mats = setup_materials()
    parts: list[bpy.types.Object] = []

    y_back = 2.35
    y_front = -3.10
    y_mid = (y_back + y_front) * 0.5
    span_y = y_back - y_front

    # Heavy concrete footings & twin steel riveted lattice piers
    for pname, py in [("Back", y_back), ("Front", y_front)]:
        parts.append(add_beveled_box(f"Footing_{pname}", (0.76, 0.76, 0.34), (0.0, py, 0.17), mats["concrete"], bevel=0.03))
        for dx in (-0.20, 0.20):
            parts.append(add_beveled_box(f"Leg_{pname}_{dx}", (0.18, 0.36, 5.75), (dx, py, 3.16), mats["steel_worn"], bevel=0.02))
        for rz in [0.9, 1.8, 2.7, 3.6, 4.5, 5.4]:
            parts.append(add_beveled_box(f"RivetBand_{pname}_{rz}", (0.64, 0.42, 0.10), (0.0, py, rz), mats["steel_dark"], bevel=0.012))
            if rz < 5.0:
                parts.append(add_beam_between(f"Diag_{pname}_{rz}", (-0.18, py, rz), (0.18, py, rz + 0.85), 0.055, mats["steel_dark"]))
        # Vertical conduit pipes running up each pier
        parts.append(add_cylinder(f"ConduitA_{pname}", 0.05, 0.05, 5.6, (-0.34, py + 0.12, 3.1), mats["steel_rust"], segs=10, bevel=0.008))
        parts.append(add_cylinder(f"ConduitB_{pname}", 0.04, 0.04, 5.6, (-0.34, py - 0.12, 3.1), mats["steel_worn"], segs=10, bevel=0.008))

    # Overhead arched truss bridge beam (Z_bl = 5.65 .. 6.75) + angled knee-braces
    parts.append(add_beveled_box("ArchLowerGirder", (0.74, span_y + 0.72, 0.26), (0.0, y_mid, 5.65), mats["steel_dark"], bevel=0.025))
    parts.append(add_beveled_box("ArchUpperGirder", (0.80, span_y + 0.88, 0.28), (0.0, y_mid, 6.62), mats["steel_worn"], bevel=0.025))
    parts.append(add_beveled_box("ArchHazardTrim", (0.78, span_y + 0.40, 0.09), (0.0, y_mid, 5.48), mats["hazard"], bevel=0.01))

    # Truss struts along overhead arch span
    truss_ys = [y_front + i * (span_y / 5.0) for i in range(6)]
    for i in range(len(truss_ys) - 1):
        ya, yb = truss_ys[i], truss_ys[i + 1]
        for sx in (-0.28, 0.28):
            parts.append(add_beveled_box(f"Post_{i}_{sx}", (0.10, 0.10, 0.96), (sx, ya, 6.13), mats["steel_dark"], bevel=0.01))
            parts.append(add_beam_between(f"WebA_{i}_{sx}", (sx, ya, 5.72), (sx, yb, 6.54), 0.075, mats["steel_worn"]))
            parts.append(add_beam_between(f"WebB_{i}_{sx}", (sx, ya, 6.54), (sx, yb, 5.72), 0.075, mats["steel_dark"]))

    # Corner angled knee braces connecting piers to overhead girder
    parts.append(add_beam_between("KneeB_L", (-0.20, y_back - 0.12, 4.45), (-0.20, y_back - 1.20, 5.60), 0.12, mats["steel_worn"]))
    parts.append(add_beam_between("KneeB_R", (0.20, y_back - 0.12, 4.45), (0.20, y_back - 1.20, 5.60), 0.12, mats["steel_worn"]))
    parts.append(add_beam_between("KneeF_L", (-0.20, y_front + 0.12, 4.45), (-0.20, y_front + 1.20, 5.60), 0.12, mats["steel_worn"]))
    parts.append(add_beam_between("KneeF_R", (0.20, y_front + 0.12, 4.45), (0.20, y_front + 1.20, 5.60), 0.12, mats["steel_worn"]))

    # Overhead horizontal steam pipes + valve wheel
    parts.append(add_cylinder("ArchPipeA", 0.11, 0.11, span_y + 0.4, (0.38, y_mid, 6.12), mats["steel_rust"], segs=12, bevel=0.01, rot_deg=(90.0, 0.0, 0.0)))
    parts.append(add_cylinder("ArchPipeB", 0.08, 0.08, span_y + 0.4, (-0.38, y_mid, 6.24), mats["steel_worn"], segs=12, bevel=0.01, rot_deg=(90.0, 0.0, 0.0)))

    # Decorative interlocking toothed gears mounted prominently on both sides of the arch + front arch fascia!
    for side_x in (-0.44, 0.44):
        parts.extend(add_toothed_gear(f"GearBigA_{side_x}", 0.68, 0.16, 14, (side_x, y_mid + 0.75, 6.18), mats["brass_gear"], mats["steel_dark"], rot_deg=(0.0, 90.0, 0.0)))
        parts.extend(add_toothed_gear(f"GearMedB_{side_x}", 0.46, 0.15, 10, (side_x, y_mid - 0.25, 5.95), mats["steel_worn"], mats["brass_gear"], rot_deg=(0.0, 90.0, 18.0)))
        parts.extend(add_toothed_gear(f"GearSmallC_{side_x}", 0.34, 0.14, 8, (side_x, y_mid + 1.55, 5.82), mats["steel_rust"], mats["steel_dark"], rot_deg=(0.0, 90.0, 10.0)))
    parts.extend(add_toothed_gear("GearFrontBig", 0.56, 0.16, 12, (0.0, y_front - 0.42, 6.14), mats["brass_gear"], mats["steel_dark"], rot_deg=(90.0, 0.0, 0.0)))
    parts.extend(add_toothed_gear("GearFrontSmall", 0.32, 0.14, 8, (0.58, y_front - 0.42, 5.92), mats["steel_worn"], mats["brass_gear"], rot_deg=(90.0, 0.0, 14.0)))

    # Hanging industrial cage lamp mounts beneath the arch
    for ly in [y_back - 1.4, y_front + 1.4]:
        parts.append(add_cylinder(f"LampStem_{ly}", 0.025, 0.025, 0.34, (0.0, ly, 5.36), mats["steel_dark"], segs=8, bevel=0.005))
        parts.append(add_cylinder(f"LampShade_{ly}", 0.24, 0.12, 0.14, (0.0, ly, 5.18), mats["steel_worn"], segs=10, bevel=0.01))
        parts.append(add_cylinder(f"LampBulb_{ly}", 0.13, 0.10, 0.10, (0.0, ly, 5.10), mats["lamp_warm"], segs=10, bevel=0.01))

    obj = join_parts(parts, "GantryArchGears")
    out = MODELS_DIR / "gantry_arch_gears.glb"
    export_selected(out, [obj])
    return out


def build_grated_overpass_bridge() -> Path:
    """
    Open-grate steel walkway bridge spanning X = -3.5..+3.5 (7.0m), Z_godot = -2.7..+3.4 (Y_bl = -3.4..+2.7),
    top walkable deck surface at Y_godot = 0.0 (Z_bl = 0.0).
    Leaves open gaps between grate slats so passing cars & wet asphalt below are visible!
    """
    reset_scene()
    mats = setup_materials()
    parts: list[bpy.types.Object] = []

    span_x = 7.0
    y_back = 2.68    # Godot Z = -2.68
    y_front = -3.32  # Godot Z = +3.32
    y_mid = (y_back + y_front) * 0.5
    width_y = y_back - y_front

    # Heavy longitudinal perimeter I-beam girders (top at Z_bl = 0.0)
    for gname, gy in [("Back", y_back), ("Front", y_front)]:
        parts.append(add_beveled_box(f"GirderTopFlange_{gname}", (span_x + 0.24, 0.30, 0.08), (0.0, gy, -0.04), mats["steel_worn"], bevel=0.012))
        parts.append(add_beveled_box(f"GirderWeb_{gname}", (span_x + 0.18, 0.14, 0.34), (0.0, gy, -0.24), mats["steel_dark"], bevel=0.01))
        parts.append(add_beveled_box(f"GirderBotFlange_{gname}", (span_x + 0.24, 0.30, 0.08), (0.0, gy, -0.44), mats["steel_worn"], bevel=0.012))
        parts.append(add_beveled_box(f"HazardStrip_{gname}", (span_x, 0.06, 0.06), (0.0, gy + (-0.15 if gy < 0 else 0.15), -0.04), mats["hazard"], bevel=0.008))

    # Transverse under-deck structural I-beams every 1.4m
    for ix in [-3.3, -1.9, -0.5, 0.9, 2.3, 3.3]:
        parts.append(add_beveled_box(f"CrossBeam_{ix}", (0.16, width_y - 0.16, 0.34), (ix, y_mid, -0.25), mats["steel_dark"], bevel=0.015))
        # Gusset plates at girder junctions
        parts.append(add_beveled_box(f"GussetB_{ix}", (0.26, 0.12, 0.26), (ix, y_back - 0.16, -0.22), mats["steel_worn"], bevel=0.01))
        parts.append(add_beveled_box(f"GussetF_{ix}", (0.26, 0.12, 0.26), (ix, y_front + 0.16, -0.22), mats["steel_worn"], bevel=0.01))

    # Open steel grating bars along X (spaced with visible air gaps!) + cross tie-bars
    num_slats = 16
    for si in range(num_slats):
        t = (si + 0.5) / float(num_slats)
        sy = y_front + 0.24 + t * (width_y - 0.48)
        parts.append(add_beveled_box(f"GrateSlat_{si}", (span_x - 0.10, 0.11, 0.05), (0.0, sy, -0.025), mats["steel_worn"], bevel=0.008))
    for cx in [-3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0]:
        parts.append(add_beveled_box(f"GrateTie_{cx}", (0.07, width_y - 0.34, 0.06), (cx, y_mid, -0.045), mats["steel_dark"], bevel=0.006))

    # Beveled steel back safety railing (Z_godot = -2.68, Y_bl = +2.68) + low front curb safety rail
    for rx in [-3.3, -2.2, -1.1, 0.0, 1.1, 2.2, 3.3]:
        parts.append(add_beveled_box(f"BackRailPost_{rx}", (0.08, 0.08, 1.02), (rx, y_back, 0.51), mats["steel_worn"], bevel=0.012))
    parts.append(add_cylinder("BackRailTop", 0.04, 0.04, span_x + 0.1, (0.0, y_back, 1.02), mats["steel_worn"], segs=10, bevel=0.008, rot_deg=(0.0, 90.0, 0.0)))
    parts.append(add_cylinder("BackRailMid", 0.03, 0.03, span_x + 0.1, (0.0, y_back, 0.56), mats["steel_dark"], segs=10, bevel=0.006, rot_deg=(0.0, 90.0, 0.0)))
    parts.append(add_beveled_box("BackToeBoard", (span_x + 0.1, 0.05, 0.12), (0.0, y_back, 0.06), mats["hazard"], bevel=0.008))

    # Low front curb toe-rail (0.28m tall so player silhouette stays 100% clear)
    for rx in [-3.3, -1.1, 1.1, 3.3]:
        parts.append(add_beveled_box(f"FrontCurbPost_{rx}", (0.08, 0.08, 0.28), (rx, y_front, 0.14), mats["steel_dark"], bevel=0.01))
    parts.append(add_cylinder("FrontCurbRail", 0.035, 0.035, span_x + 0.1, (0.0, y_front, 0.26), mats["hazard"], segs=10, bevel=0.008, rot_deg=(0.0, 90.0, 0.0)))

    # Sagging under-deck industrial cable bundles suspended below the girders
    for cy, sag in [(y_back - 0.65, 0.42), (y_mid, 0.55), (y_front + 0.70, 0.38)]:
        segs = 8
        for i in range(segs):
            t0 = i / float(segs)
            t1 = (i + 1) / float(segs)
            x0 = -3.4 + t0 * 6.8
            x1 = -3.4 + t1 * 6.8
            z0 = -0.46 - math.sin(t0 * math.pi) * sag
            z1 = -0.46 - math.sin(t1 * math.pi) * sag
            parts.append(add_beam_between(f"UnderCable_{cy}_{i}", (x0, cy, z0), (x1, cy, z1), 0.065, mats["cable_rubber"], bevel=0.006))

    obj = join_parts(parts, "GratedOverpassBridge")
    out = MODELS_DIR / "grated_overpass_bridge.glb"
    export_selected(out, [obj])
    return out


def build_shop_kiosk_detailed() -> Path:
    """
    Detailed open-front cyberpunk street shop / parts booth (~3.4m W x 1.6m D x 2.30m H).
    Faces forward toward +Z_godot (-Y_bl). Grounded at Z_bl = 0.0.
    """
    reset_scene()
    mats = setup_materials()
    parts: list[bpy.types.Object] = []

    w = 3.40
    d = 1.50
    h = 2.26

    # Concrete plinth base + back/side structural enclosure
    parts.append(add_beveled_box("KioskFloor", (w, d, 0.10), (0.0, 0.0, 0.05), mats["concrete"], bevel=0.015))
    parts.append(add_beveled_box("KioskBackWall", (w, 0.14, h - 0.10), (0.0, d * 0.5 - 0.07, h * 0.5 + 0.05), mats["steel_dark"], bevel=0.02))
    for side in (-1.0, 1.0):
        sx = side * (w * 0.5 - 0.07)
        parts.append(add_beveled_box(f"KioskSide_{int(side)}", (0.14, d - 0.12, h - 0.10), (sx, 0.0, h * 0.5 + 0.05), mats["steel_worn"], bevel=0.02))
        # Front corner pillars
        parts.append(add_beveled_box(f"KioskCornerPost_{int(side)}", (0.12, 0.12, h), (sx, -d * 0.5 + 0.08, h * 0.5), mats["steel_dark"], bevel=0.015))

    # Flat ceiling deck + sloped corrugated metal awning protruding forward (-Y_bl -> +Z_godot)
    parts.append(add_beveled_box("KioskRoof", (w + 0.12, d + 0.16, 0.14), (0.0, 0.0, h - 0.05), mats["steel_dark"], bevel=0.02))
    parts.append(add_beveled_box("AwningBase", (w + 0.32, 1.05, 0.08), (0.0, -d * 0.5 - 0.34, h - 0.18), mats["awning_teal"], bevel=0.015, rot_deg=(-14.0, 0.0, 0.0)))
    for ax in [-1.5, -0.9, -0.3, 0.3, 0.9, 1.5]:
        parts.append(add_beveled_box(f"AwningRib_{ax}", (0.08, 1.06, 0.04), (ax, -d * 0.5 - 0.34, h - 0.14), mats["steel_worn"], bevel=0.008, rot_deg=(-14.0, 0.0, 0.0)))
    parts.append(add_beveled_box("AwningLightBar", (w - 0.40, 0.08, 0.06), (0.0, -d * 0.5 - 0.56, h - 0.34), mats["lamp_warm"], bevel=0.01))

    # Serving counter desk across front opening + lower storage panels + metal trim
    parts.append(add_beveled_box("CounterBody", (w - 0.32, 0.56, 0.86), (0.0, -d * 0.5 + 0.32, 0.48), mats["steel_worn"], bevel=0.02))
    parts.append(add_beveled_box("CounterTop", (w - 0.18, 0.72, 0.08), (0.0, -d * 0.5 + 0.28, 0.93), mats["counter_wood"], bevel=0.015))
    parts.append(add_beveled_box("CounterHazard", (w - 0.42, 0.04, 0.08), (0.0, -d * 0.5 + 0.02, 0.80), mats["hazard"], bevel=0.008))

    # Interior wall shelving racks & tech clutter (canisters, ammo/parts boxes, cables)
    for rx in [-0.95, 0.0, 0.95]:
        parts.append(add_beveled_box(f"RackPost_{rx}", (0.05, 0.30, 1.45), (rx, d * 0.5 - 0.28, 1.15), mats["steel_worn"], bevel=0.008))
    for ry in [0.95, 1.45, 1.92]:
        parts.append(add_beveled_box(f"RackShelf_{ry}", (w - 0.48, 0.34, 0.04), (0.0, d * 0.5 - 0.30, ry), mats["steel_dark"], bevel=0.008))
    # Assorted shelf stock props
    for sx, sy, sz_w, sz_h, mat_k in [
        (-1.05, 1.08, 0.32, 0.22, "crate_olive"),
        (-0.55, 1.07, 0.22, 0.20, "hazard"),
        (0.42, 1.09, 0.36, 0.24, "steel_rust"),
        (1.02, 1.08, 0.28, 0.22, "crate_olive"),
        (-0.85, 1.58, 0.26, 0.22, "steel_worn"),
        (0.78, 1.58, 0.30, 0.22, "hazard"),
    ]:
        parts.append(add_beveled_box(f"ShelfItem_{sx}_{sy}", (sz_w, 0.22, sz_h), (sx, d * 0.5 - 0.28, sy), mats[mat_k], bevel=0.012))

    # Glowing interior POS / diagnostic monitor on counter + hanging back-wall screen
    parts.append(add_beveled_box("CounterCRTBody", (0.42, 0.32, 0.34), (-0.75, -d * 0.5 + 0.32, 1.14), mats["steel_dark"], bevel=0.02, rot_deg=(0.0, 0.0, 14.0)))
    parts.append(add_beveled_box("CounterCRTScreen", (0.34, 0.04, 0.24), (-0.75, -d * 0.5 + 0.16, 1.15), mats["monitor_teal"], bevel=0.006, rot_deg=(0.0, 0.0, 14.0)))
    parts.append(add_beveled_box("BackScreenFrame", (0.86, 0.08, 0.46), (0.05, d * 0.5 - 0.16, 1.68), mats["steel_dark"], bevel=0.015))
    parts.append(add_beveled_box("BackScreenGlow", (0.74, 0.04, 0.34), (0.05, d * 0.5 - 0.20, 1.68), mats["led_amber"], bevel=0.006))

    # Countertop noodle/coffee pot & parts tray
    parts.append(add_cylinder("CounterPot", 0.14, 0.13, 0.24, (0.65, -d * 0.5 + 0.30, 1.09), mats["steel_worn"], segs=12, bevel=0.01))
    parts.append(add_cylinder("CounterMugA", 0.055, 0.055, 0.10, (0.22, -d * 0.5 + 0.22, 1.02), mats["hazard"], segs=10, bevel=0.006))
    parts.append(add_cylinder("CounterMugB", 0.055, 0.055, 0.10, (0.36, -d * 0.5 + 0.25, 1.02), mats["steel_worn"], segs=10, bevel=0.006))

    # Side exhaust pipes + mounted side wall AC box with grille slats
    parts.append(add_cylinder("SidePipeA", 0.065, 0.065, 1.85, (w * 0.5 + 0.08, 0.22, 1.10), mats["steel_rust"], segs=10, bevel=0.008))
    parts.append(add_cylinder("SidePipeB", 0.045, 0.045, 1.65, (w * 0.5 + 0.08, 0.40, 1.00), mats["steel_worn"], segs=10, bevel=0.006))
    parts.append(add_beveled_box("SideACBox", (0.34, 0.62, 0.48), (-w * 0.5 - 0.16, 0.10, 1.56), mats["steel_worn"], bevel=0.02))
    parts.append(add_cylinder("SideACFan", 0.18, 0.18, 0.06, (-w * 0.5 - 0.33, 0.10, 1.56), mats["steel_dark"], segs=14, bevel=0.008, rot_deg=(0.0, 90.0, 0.0)))

    obj = join_parts(parts, "ShopKioskDetailed")
    out = MODELS_DIR / "shop_kiosk_detailed.glb"
    export_selected(out, [obj])
    return out


def build_hanging_lantern_wire() -> Path:
    """
    Catenary sagged wire spanning X = -4.0 .. +4.0 (8.0m) with 5 glowing warm paper/glass
    street lanterns hanging along the curve. Origin at midpoint (0, 0, 0) at anchor height.
    """
    reset_scene()
    mats = setup_materials()
    parts: list[bpy.types.Object] = []

    half_span = 4.0
    sag = 0.65
    segs = 12
    for i in range(segs):
        t0 = i / float(segs)
        t1 = (i + 1) / float(segs)
        x0 = -half_span + t0 * (2.0 * half_span)
        x1 = -half_span + t1 * (2.0 * half_span)
        z0 = -math.sin(t0 * math.pi) * sag
        z1 = -math.sin(t1 * math.pi) * sag
        parts.append(add_beam_between(f"WireSeg_{i}", (x0, 0.0, z0), (x1, 0.0, z1), 0.026, mats["cable_rubber"], bevel=0.004))

    # 5 warm glowing paper/glass lanterns along the wire
    lantern_ts = [0.16, 0.33, 0.50, 0.67, 0.84]
    for idx, t in enumerate(lantern_ts):
        lx = -half_span + t * (2.0 * half_span)
        wire_z = -math.sin(t * math.pi) * sag
        cord_len = 0.16 + (idx % 2) * 0.08
        lantern_z = wire_z - cord_len - 0.18

        parts.append(add_cylinder(f"LanternCord_{idx}", 0.012, 0.012, cord_len + 0.06, (lx, 0.0, wire_z - cord_len * 0.5), mats["cable_rubber"], segs=6, bevel=0.002))
        parts.append(add_cylinder(f"LanternCapTop_{idx}", 0.11, 0.08, 0.06, (lx, 0.0, lantern_z + 0.17), mats["steel_dark"], segs=10, bevel=0.008))
        parts.append(add_cylinder(f"LanternCapBot_{idx}", 0.07, 0.10, 0.05, (lx, 0.0, lantern_z - 0.17), mats["steel_dark"], segs=10, bevel=0.008))

        glow_mat = mats["lantern_paper_red"] if (idx == 2) else mats["lantern_paper_amber"]
        # Barrel-shaped glowing lantern globe (two joined tapered cones / beveled cylinder)
        parts.append(add_cylinder(f"LanternBody_{idx}", 0.145, 0.145, 0.28, (lx, 0.0, lantern_z), glow_mat, segs=12, bevel=0.035))
        # Subtle tassel ring underneath
        parts.append(add_cylinder(f"LanternFinial_{idx}", 0.022, 0.015, 0.08, (lx, 0.0, lantern_z - 0.22), mats["brass_gear"], segs=8, bevel=0.004))

    obj = join_parts(parts, "HangingLanternWire")
    out = MODELS_DIR / "hanging_lantern_wire.glb"
    export_selected(out, [obj])
    return out


def build_street_clutter_kit() -> Path:
    """
    Modular detailed street clutter props packed as 6 distinct named objects inside
    street_clutter_kit.glb (each with its mesh centered at its own local origin z=0,
    positioned apart along X for clean previewing; Godot loader resets instance position):
      - Clutter_CoiledCable
      - Clutter_ACUnit
      - Clutter_FuseBox
      - Clutter_MetalBench
      - Clutter_StrappedCrates
      - Clutter_Bollard
    """
    reset_scene()
    mats = setup_materials()
    kit_objs: list[bpy.types.Object] = []

    def make_modular(prop_name: str, parts: list[bpy.types.Object], preview_x: float) -> bpy.types.Object:
        obj = join_parts(parts, prop_name)
        obj.location = (preview_x, 0.0, 0.0)
        return obj

    # 1. Coiled floor cables (local Z_bl = 0.0)
    p1 = [
        add_torus_coil("CableLoopA", 0.34, 0.045, (0.0, 0.0, 0.04), mats["cable_rubber"], 20, 8),
        add_torus_coil("CableLoopB", 0.27, 0.040, (0.04, -0.02, 0.09), mats["cable_rubber"], 18, 8),
        add_torus_coil("CableLoopC", 0.20, 0.036, (-0.02, 0.02, 0.13), mats["steel_dark"], 16, 8),
        add_beveled_box("CableConnector", (0.18, 0.10, 0.08), (0.36, -0.14, 0.04), mats["hazard"], bevel=0.012),
    ]
    kit_objs.append(make_modular("Clutter_CoiledCable", p1, -6.0))

    # 2. Vented AC Box (wall/ground mountable, centered local X/Y, base Z_bl = 0.0)
    p2 = [
        add_beveled_box("ACBody", (0.86, 0.48, 0.62), (0.0, 0.0, 0.31), mats["steel_worn"], bevel=0.025),
        add_beveled_box("ACTopCap", (0.90, 0.52, 0.06), (0.0, 0.0, 0.62), mats["steel_dark"], bevel=0.012),
        add_cylinder("ACFanRing", 0.22, 0.22, 0.06, (-0.16, -0.24, 0.32), mats["steel_dark"], segs=16, bevel=0.008, rot_deg=(90.0, 0.0, 0.0)),
        add_cylinder("ACFanHub", 0.07, 0.07, 0.08, (-0.16, -0.25, 0.32), mats["steel_rust"], segs=10, bevel=0.006, rot_deg=(90.0, 0.0, 0.0)),
        add_beveled_box("ACMountL", (0.06, 0.44, 0.24), (-0.36, 0.06, 0.12), mats["steel_dark"], bevel=0.008),
        add_beveled_box("ACMountR", (0.06, 0.44, 0.24), (0.36, 0.06, 0.12), mats["steel_dark"], bevel=0.008),
    ]
    for si in range(4):
        p2.append(add_beveled_box(f"ACVentSlat_{si}", (0.28, 0.04, 0.04), (0.22, -0.24, 0.18 + si * 0.09), mats["steel_dark"], bevel=0.005))
    kit_objs.append(make_modular("Clutter_ACUnit", p2, -3.6))

    # 3. Industrial Fuse Box with Conduits
    p3 = [
        add_beveled_box("FuseCabinet", (0.56, 0.28, 0.82), (0.0, 0.0, 0.41), mats["steel_worn"], bevel=0.022),
        add_beveled_box("FuseDoor", (0.48, 0.05, 0.72), (0.0, -0.14, 0.41), mats["steel_dark"], bevel=0.012),
        add_beveled_box("FuseHazard", (0.22, 0.03, 0.12), (0.0, -0.17, 0.58), mats["hazard"], bevel=0.006),
        add_beveled_box("FuseLED", (0.06, 0.03, 0.06), (0.16, -0.17, 0.66), mats["led_amber"], bevel=0.004),
        add_cylinder("FuseConduitL", 0.038, 0.038, 1.35, (-0.18, 0.02, 0.78), mats["steel_rust"], segs=10, bevel=0.006),
        add_cylinder("FuseConduitR", 0.032, 0.032, 1.20, (0.16, 0.02, 0.72), mats["steel_worn"], segs=10, bevel=0.006),
    ]
    kit_objs.append(make_modular("Clutter_FuseBox", p3, -1.2))

    # 4. Metal Street Bench
    p4 = [
        add_beveled_box("BenchLegL", (0.10, 0.44, 0.44), (-0.64, 0.0, 0.22), mats["steel_dark"], bevel=0.012),
        add_beveled_box("BenchLegR", (0.10, 0.44, 0.44), (0.64, 0.0, 0.22), mats["steel_dark"], bevel=0.012),
        add_beveled_box("BenchArmL", (0.08, 0.46, 0.24), (-0.74, 0.0, 0.52), mats["steel_worn"], bevel=0.012),
        add_beveled_box("BenchArmR", (0.08, 0.46, 0.24), (0.74, 0.0, 0.52), mats["steel_worn"], bevel=0.012),
        add_beveled_box("BenchBackPostL", (0.08, 0.08, 0.44), (-0.64, 0.19, 0.64), mats["steel_dark"], bevel=0.01),
        add_beveled_box("BenchBackPostR", (0.08, 0.08, 0.44), (0.64, 0.19, 0.64), mats["steel_dark"], bevel=0.01),
    ]
    for sy in [-0.14, 0.0, 0.14]:
        p4.append(add_beveled_box(f"BenchSeatSlat_{sy}", (1.56, 0.11, 0.055), (0.0, sy, 0.44), mats["counter_wood"], bevel=0.01))
    for bz in [0.58, 0.74]:
        p4.append(add_beveled_box(f"BenchBackSlat_{bz}", (1.56, 0.06, 0.11), (0.0, 0.18, bz), mats["counter_wood"], bevel=0.01))
    kit_objs.append(make_modular("Clutter_MetalBench", p4, 1.4))

    # 5. Stacked Crates with Cargo Straps
    p5 = [
        add_beveled_box("CrateLower", (0.92, 0.68, 0.52), (0.0, 0.0, 0.26), mats["crate_olive"], bevel=0.025),
        add_beveled_box("CrateLowerRim", (0.96, 0.72, 0.08), (0.0, 0.0, 0.50), mats["steel_dark"], bevel=0.015),
        add_beveled_box("CrateUpper", (0.64, 0.50, 0.38), (0.10, -0.02, 0.73), mats["steel_worn"], bevel=0.02, rot_deg=(0.0, 0.0, 14.0)),
        add_beveled_box("CrateStrapA", (0.07, 0.73, 0.54), (-0.24, 0.0, 0.27), mats["hazard"], bevel=0.008),
        add_beveled_box("CrateStrapB", (0.07, 0.73, 0.54), (0.24, 0.0, 0.27), mats["hazard"], bevel=0.008),
    ]
    kit_objs.append(make_modular("Clutter_StrappedCrates", p5, 4.0))

    # 6. Heavy Sidewalk Bollard
    p6 = [
        add_cylinder("BollardBase", 0.17, 0.15, 0.08, (0.0, 0.0, 0.04), mats["steel_dark"], segs=10, bevel=0.01),
        add_cylinder("BollardPost", 0.105, 0.095, 0.68, (0.0, 0.0, 0.42), mats["steel_worn"], segs=12, bevel=0.015),
        add_cylinder("BollardBand", 0.108, 0.108, 0.12, (0.0, 0.0, 0.62), mats["hazard"], segs=12, bevel=0.008),
        add_cylinder("BollardCap", 0.10, 0.06, 0.06, (0.0, 0.0, 0.79), mats["steel_dark"], segs=12, bevel=0.01),
    ]
    kit_objs.append(make_modular("Clutter_Bollard", p6, 6.2))

    out = MODELS_DIR / "street_clutter_kit.glb"
    export_selected(out, kit_objs)
    return out


def main() -> int:
    MODELS_DIR.mkdir(parents=True, exist_ok=True)
    exported = [
        build_gantry_arch_gears(),
        build_grated_overpass_bridge(),
        build_shop_kiosk_detailed(),
        build_hanging_lantern_wire(),
        build_street_clutter_kit(),
    ]
    print(f"[blender_v2] Completed {len(exported)} architectural .glb assets in {MODELS_DIR.relative_to(ROOT_DIR)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
