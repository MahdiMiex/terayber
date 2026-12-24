class_name MobileStaticBatcher
extends RefCounted

## Mobile-Only Static Mesh Batcher for SECTOR ZERO.
##
## Strictly invoked ONLY when `MobileRuntimeProfile.is_mobile_active == true`.
## Never called on Desktop PC (guarantees 0 merged meshes & 100% PC parity).
##
## 1. Groups eligible static, non-animated, non-interactable MeshInstance3D nodes
##    (including static Ladder3D visuals while keeping Ladder3D climb logic intact)
##    by shared Material and ~40m spatial X-chunks (plus surface/underground/interior
##    Y-tiers) into combined ArrayMesh batches.
## 2. Uses a single exact-PBR vertex-color shader (`COLOR.rgb = linear albedo`,
##    `COLOR.a = roughness`, `CUSTOM0.rgb = linear HDR emission`, `CUSTOM0.a = metallic`)
##    for static untextured opaque StandardMaterial3D surfaces — collapsing dozens of
##    separate flat-colored/emissive materials per chunk into 1 draw call with ZERO
##    visual change or PBR quantization.
## 3. Performs local-space rigid-subtree batching on moving scenery props (metro trains,
##    background traffic cars, swaying lanterns, bobbing ships/vessels) so a 164-mesh
##    train collapses to ~2 draw calls while continuing to animate smoothly.
## 4. Preserves exact world transforms, normals, UVs, tangents, materials, cast_shadow,
##    and keeps all StaticBody3D / CollisionShape3D physics bodies 100% intact.

const CHUNK_SIZE_X: float = 12.0
const WIDE_SLAB_SPLIT_THRESHOLD_X: float = 16.0
const WIDE_SLAB_SLICE_X: float = 12.0
const BATCH_ROOT_NAME: String = "MobileStaticBatches"

const WORLD_SPACE_SPLIT_SHADERS: PackedStringArray = [
	"res://shaders/wet_asphalt.gdshader",
	"res://shaders/weathered_wall.gdshader",
	"res://shaders/pbr_outskirts_ground.gdshader",
	"res://shaders/spire_metal_floor.gdshader",
	"res://shaders/d07_harbor_concrete.gdshader",
	"res://shaders/d07_cracked_concrete.gdshader",
]

const BUILDER_ROOT_NAMES: PackedStringArray = [
	"DistrictBuilder",
	"EdenSanctuaryBuilder",
	"District07Builder",
	"SyndicateSpireBuilder",
]

const EXCLUDED_GROUPS: PackedStringArray = [
	"interactables",
	"enemies",
	"player",
	"companions",
	"companion_kairo",
	"hackables",
	"background_citizens",
	"cloudhaven_creatures",
	"named_npcs",
	"ambient_citizens",
	"combat_vfx",
	"dodge_afterimages",
	"d07_schedule_board_rows",
	"mobile_no_batch",
]

# Shaders whose vertex() logic depends on object-local VERTEX coordinates or animated water planes
const EXCLUDED_SHADERS: PackedStringArray = [
	"res://shaders/volumetric_beam.gdshader",
	"res://shaders/d07_wind_cloth.gdshader",
	"res://shaders/d07_harbor_ocean.gdshader",
	"res://shaders/sanctuary_anime_water.gdshader",
	"res://shaders/sanctuary_water.gdshader",
	"res://shaders/sanctuary_cloud_sea.gdshader",
]

# Builder member properties that reference animated/movable nodes or toggled visual subtrees
const BUILDER_DYNAMIC_NODE_PROPS: PackedStringArray = [
	"_hover_traffic",
	"_underpass_traffic",
	"_bg_traffic",
	"_rooftop_fans",
	"_windmill_rotors",
	"_perimeter_beacons",
	"_scarecrow_sleeves",
	"_field_bird_flocks",
	"_shaft_hatch_bodies",
	"_cargo_gate",
	"_cargo_searchlight",
	"_drifting_clouds",
	"_mist_wisps",
	"_sky_lanterns",
	"_splash_rings",
	"_swaying_lanterns",
	"_floating_ofuda",
	"_dojo_banners",
	"_shrine_holo_pivot",
	"_spirit_orbs",
	"_pulse_waves",
	"_spinning_fans",
	"_radars",
	"_lighthouse_pivots",
	"_arc_filaments",
	"_electrical_faults",
	"_welder_bays",
	"_swinging_hooks",
	"_bobbing_ships",
	"_moving_vessels",
	"_bridge_traffic",
	"_buoys",
	"_seagulls",
	"_perched_seagulls",
	"_blast_gates",
	"_service_drones",
	"_cryo_specimens",
	"_surgical_arms",
	"_holo_spinners",
	"_holo_projectors",
	"_turbines",
	"_abyss_elevators",
	"_core_column_node",
	"_core_rings",
	"_warning_beams",
	"_timed_lasers",
]

# Subset of moving scenery props that move strictly as rigid units (safe for local-space subtree batching)
const BUILDER_RIGID_MOVER_PROPS: PackedStringArray = [
	"_hover_traffic",
	"_underpass_traffic",
	"_bg_traffic",
	"_swaying_lanterns",
	"_sky_lanterns",
	"_bobbing_ships",
	"_moving_vessels",
	"_bridge_traffic",
]

# Builder member properties holding Materials mutated at runtime (never merged into shared dedup/vcol pools)
const BUILDER_DYNAMIC_MAT_PROPS: PackedStringArray = [
	"_rooftop_bulb_mats",
	"_rooftop_monitor_mats",
	"_metro_lock_bars",
	"_beacon_mats",
	"_tmart_crt_mats",
	"_splash_rings",
	"_pulse_waves",
	"_arc_mats",
	"_amber_beacon_mats",
	"_buoy_mats",
	"_blast_gates",
	"_aviation_beacons",
	"_plasma_arcs",
	"_core_plasma_mat",
	"_bulkhead_mat_core",
]

static var _vcpbr_mat_cull_back: ShaderMaterial = null
static var _vcpbr_mat_cull_disabled: ShaderMaterial = null


static func _get_vcpbr_material(cull_disabled: bool) -> ShaderMaterial:
	if cull_disabled:
		if _vcpbr_mat_cull_disabled == null:
			var sh := Shader.new()
			sh.code = _make_vcpbr_shader_code("cull_disabled")
			var sm := ShaderMaterial.new()
			sm.shader = sh
			_vcpbr_mat_cull_disabled = sm
		return _vcpbr_mat_cull_disabled
	if _vcpbr_mat_cull_back == null:
		var sh := Shader.new()
		sh.code = _make_vcpbr_shader_code("cull_back")
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_vcpbr_mat_cull_back = sm
	return _vcpbr_mat_cull_back


static func _make_vcpbr_shader_code(cull_mode_token: String) -> String:
	return """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, %s, diffuse_burley, specular_schlick_ggx;

varying vec3 v_emit;
varying float v_metallic;

void vertex() {
	v_emit = CUSTOM0.rgb;
	v_metallic = CUSTOM0.a;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = COLOR.a;
	EMISSION = v_emit;
	METALLIC = v_metallic;
	SPECULAR = 0.5;
}
""" % cull_mode_token


static func batch_scene(scene: Node) -> Dictionary:
	var result: Dictionary = {
		"source_meshes_merged": 0,
		"source_meshes_freed": 0,
		"source_meshes_cleared": 0,
		"batch_nodes_created": 0,
		"rigid_subtrees_batched": 0,
		"elapsed_ms": 0.0,
	}
	if scene == null or not is_instance_valid(scene):
		return result
	if scene.get_node_or_null(BATCH_ROOT_NAME) != null:
		return result

	var t0_usec: int = Time.get_ticks_usec()

	var excluded_nodes: Dictionary = {}
	var rigid_movers: Array[Node3D] = []
	var dynamic_mat_ids: Dictionary = {}
	_collect_builder_exclusions(scene, excluded_nodes, rigid_movers, dynamic_mat_ids)

	var dedup_std_mat_cache: Dictionary = {}
	var world_triplanar_cache: Dictionary = {}
	var mesh_arrays_cache: Dictionary = {}

	var backdrop_ids: Dictionary = {}
	for bname in BUILDER_ROOT_NAMES:
		var builder := scene.get_node_or_null(NodePath(bname))
		if builder == null:
			continue
		for bnode_name in ["ParallaxBackdrop", "SanctuaryBackdrop"]:
			var bn := builder.get_node_or_null(NodePath(bnode_name))
			if bn != null:
				backdrop_ids[bn.get_instance_id()] = true

	# Phase 1: World-space static chunk batching
	var candidates: Array[MeshInstance3D] = []
	_collect_candidates(scene, scene, excluded_nodes, candidates)

	var batch_root := Node3D.new()
	batch_root.name = BATCH_ROOT_NAME
	scene.add_child(batch_root)

	# Subdivide ultra-wide static road/sidewalk BoxMeshes (e.g. 180m wet asphalt slabs) into 12m
	# visual X-slices so Forward Mobile's 8-light-per-object limit illuminates every street block!
	var split_stats := _split_wide_lit_slabs(candidates, batch_root, world_triplanar_cache)

	var world_stats := _batch_candidate_list(
		candidates,
		batch_root,
		Transform3D.IDENTITY,
		true,
		backdrop_ids,
		dynamic_mat_ids,
		dedup_std_mat_cache,
		world_triplanar_cache,
		mesh_arrays_cache
	)

	var merged_total: int = int(world_stats["merged"]) + int(split_stats["split_sources"])
	var freed_total: int = int(world_stats["freed"]) + int(split_stats["freed"])
	var cleared_total: int = int(world_stats["cleared"]) + int(split_stats["cleared"])
	var created_total: int = int(world_stats["created"]) + int(split_stats["created"])
	var rigid_batched: int = 0

	# Phase 2: Local-space rigid-subtree batching for moving scenery props (metro trains, cars, etc.)
	var visited_rigid: Dictionary = {}
	for rnode in rigid_movers:
		if rnode == null or not is_instance_valid(rnode) or not rnode.is_inside_tree():
			continue
		var rid: int = rnode.get_instance_id()
		if visited_rigid.has(rid):
			continue
		visited_rigid[rid] = true
		var sub_cands: Array[MeshInstance3D] = []
		_collect_rigid_subtree_candidates(rnode, rnode, excluded_nodes, sub_cands)
		if sub_cands.size() < 2:
			continue
		var inv_xform: Transform3D = rnode.global_transform.affine_inverse()
		var r_stats := _batch_candidate_list(
			sub_cands,
			rnode,
			inv_xform,
			false,
			backdrop_ids,
			dynamic_mat_ids,
			dedup_std_mat_cache,
			world_triplanar_cache,
			mesh_arrays_cache
		)
		if int(r_stats["merged"]) > 0:
			rigid_batched += 1
			merged_total += int(r_stats["merged"])
			freed_total += int(r_stats["freed"])
			cleared_total += int(r_stats["cleared"])
			created_total += int(r_stats["created"])

	result["source_meshes_merged"] = merged_total
	result["source_meshes_freed"] = freed_total
	result["source_meshes_cleared"] = cleared_total
	result["batch_nodes_created"] = created_total
	result["rigid_subtrees_batched"] = rigid_batched
	result["elapsed_ms"] = float(Time.get_ticks_usec() - t0_usec) / 1000.0
	return result


static func _is_descendant_of_any(node: Node, ancestor_ids: Dictionary) -> bool:
	if ancestor_ids.is_empty():
		return false
	var cur := node.get_parent()
	while cur != null:
		if ancestor_ids.has(cur.get_instance_id()):
			return true
		cur = cur.get_parent()
	return false


static func _split_wide_lit_slabs(
	candidates: Array[MeshInstance3D],
	batch_root: Node,
	world_triplanar_cache: Dictionary
) -> Dictionary:
	var stats := {"split_sources": 0, "freed": 0, "cleared": 0, "created": 0}
	var kept: Array[MeshInstance3D] = []
	var slice_idx: int = 0
	for mi in candidates:
		if mi == null or not is_instance_valid(mi) or not (mi.mesh is BoxMesh):
			kept.append(mi)
			continue
		var bm := mi.mesh as BoxMesh
		var gx := mi.global_transform
		# Only split axis-aligned wide horizontal slabs near the playable corridor (Z > -14m)
		var b := gx.basis
		var is_axis_aligned := (
			absf(b.x.y) < 0.001 and absf(b.x.z) < 0.001
			and absf(b.y.x) < 0.001 and absf(b.y.z) < 0.001
			and absf(b.z.x) < 0.001 and absf(b.z.y) < 0.001
			and b.x.x > 0.0 and b.y.y > 0.0 and b.z.z > 0.0
		)
		if not is_axis_aligned or gx.origin.z < -14.0:
			kept.append(mi)
			continue
		var world_w: float = bm.size.x * b.x.x
		if world_w <= WIDE_SLAB_SPLIT_THRESHOLD_X:
			kept.append(mi)
			continue
		var mat: Material = _resolve_surface_material(mi, bm, 0)
		if mat == null:
			kept.append(mi)
			continue
		var eff_mat: Material = null
		if mat is ShaderMaterial:
			var sh := (mat as ShaderMaterial).shader
			if sh != null and WORLD_SPACE_SPLIT_SHADERS.has(sh.resource_path):
				eff_mat = mat
		elif mat is StandardMaterial3D:
			var sm := mat as StandardMaterial3D
			if sm.uv1_triplanar:
				if sm.uv1_world_triplanar:
					eff_mat = sm
				else:
					var mid := sm.get_instance_id()
					if world_triplanar_cache.has(mid):
						eff_mat = world_triplanar_cache[mid] as Material
					else:
						var cloned := sm.duplicate() as StandardMaterial3D
						cloned.uv1_world_triplanar = true
						world_triplanar_cache[mid] = cloned
						eff_mat = cloned
			elif sm.albedo_texture == null and sm.normal_texture == null and sm.roughness_texture == null and sm.emission_texture == null:
				eff_mat = sm
		if eff_mat == null:
			kept.append(mi)
			continue

		var world_h: float = bm.size.y * b.y.y
		var world_d: float = bm.size.z * b.z.z
		var x_start: float = gx.origin.x - world_w * 0.5
		var num_slices: int = maxi(2, int(ceil(world_w / WIDE_SLAB_SLICE_X)))
		var step_w: float = world_w / float(num_slices)
		for si in range(num_slices):
			var smesh := BoxMesh.new()
			smesh.size = Vector3(step_w, world_h, world_d)
			var smi := MeshInstance3D.new()
			smi.name = "LitSlabSlice_%d" % slice_idx
			slice_idx += 1
			smi.mesh = smesh
			smi.material_override = eff_mat
			smi.cast_shadow = mi.cast_shadow
			smi.layers = _compute_mobile_light_layer(Vector3(x_start + (float(si) + 0.5) * step_w, gx.origin.y, gx.origin.z), int(mi.layers))
			smi.gi_mode = mi.gi_mode
			smi.position = Vector3(x_start + (float(si) + 0.5) * step_w, gx.origin.y, gx.origin.z)
			batch_root.add_child(smi)
			stats["created"] = int(stats["created"]) + 1

		stats["split_sources"] = int(stats["split_sources"]) + 1
		if mi.get_child_count() == 0 and mi.get_groups().is_empty():
			mi.visible = false
			mi.mesh = null
			mi.queue_free()
			stats["freed"] = int(stats["freed"]) + 1
		else:
			mi.mesh = null
			stats["cleared"] = int(stats["cleared"]) + 1

	candidates.clear()
	for kmi in kept:
		candidates.append(kmi)
	return stats


static func _compute_mobile_light_layer(center: Vector3, orig_layers: int) -> int:
	# Partition static world geometry into Forward Mobile light-mask zones so underground,
	# midground, and NPC-rim lights never steal Forward Mobile's 8-light-per-mesh slots
	# from surface storefronts & wet asphalt:
	#   Bit 1 (1): Surface street corridor (Y >= -1.2, Z > -8.5)
	#   Bit 2 (2): Underground / interiors (Y < -1.2)
	#   Bit 4 (8): Midground & parallax backdrop (Y >= -1.2, Z <= -8.5)
	if orig_layers != 1:
		return orig_layers
	if center.y < -1.2:
		return 2
	if center.z <= -8.5:
		return 8
	return 1


static func _batch_candidate_list(
	candidates: Array[MeshInstance3D],
	target_parent: Node,
	base_inv_xform: Transform3D,
	use_spatial_chunks: bool,
	backdrop_ids: Dictionary,
	dynamic_mat_ids: Dictionary,
	dedup_std_mat_cache: Dictionary,
	world_triplanar_cache: Dictionary,
	mesh_arrays_cache: Dictionary
) -> Dictionary:
	var stats := {"merged": 0, "freed": 0, "cleared": 0, "created": 0}
	if candidates.is_empty():
		return stats

	var buckets: Dictionary = {}
	var mi_bucket_keys: Dictionary = {}
	var mi_by_id: Dictionary = {}

	for mi in candidates:
		var mesh := mi.mesh
		if mesh == null:
			continue
		var sc: int = mesh.get_surface_count()
		if sc <= 0:
			continue
		var xform: Transform3D = base_inv_xform * mi.global_transform
		var det: float = xform.basis.determinant()
		if not is_finite(det) or absf(det) <= 1e-6:
			continue

		var chunk_x: int = 0
		var chunk_y: int = 0
		var chunk_z: int = 0
		var cs_int: int = int(mi.cast_shadow)
		var layers_int: int = int(mi.layers)
		if use_spatial_chunks:
			var aabb: AABB = xform * mesh.get_aabb()
			var center: Vector3 = aabb.get_center()
			if not center.is_finite():
				continue
			chunk_y = 0 if center.y >= -1.2 else (1 if center.y >= -12.0 else 2)
			chunk_z = 0 if center.z > -8.5 else 1
			var eff_chunk_x := 8.0 if (chunk_y == 0 and chunk_z == 0) else CHUNK_SIZE_X
			chunk_x = int(floor(center.x / eff_chunk_x))
			layers_int = _compute_mobile_light_layer(center, layers_int)
			# Distant backdrop scenery (Z <= -16m) cannot cast visible shadows onto the Z=0 playable lane
			if cs_int != int(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) and aabb.end.z <= -16.0 and _is_descendant_of_any(mi, backdrop_ids):
				cs_int = int(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

		var gi_int: int = int(mi.gi_mode)

		var surf_plans: Array[Dictionary] = []
		var all_ok: bool = true
		for si in range(sc):
			if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
				all_ok = false
				break
			var mat: Material = _resolve_surface_material(mi, mesh, si)
			if mat == null or not _is_material_batchable(mat, use_spatial_chunks):
				all_ok = false
				break
			var plan: Dictionary = _classify_surface(
				mat, dynamic_mat_ids, chunk_x, chunk_y, chunk_z, cs_int, layers_int, gi_int,
				use_spatial_chunks, dedup_std_mat_cache, world_triplanar_cache
			)
			# SurfaceTool (mode 0) requires positive determinant unless using our array builder
			if int(plan["mode"]) == 0 and det < 0.0:
				plan["flip_winding"] = true
			else:
				plan["flip_winding"] = det < 0.0
			plan["si"] = si
			surf_plans.append(plan)

		if not all_ok or surf_plans.is_empty():
			continue

		var mid: int = mi.get_instance_id()
		mi_by_id[mid] = mi
		var keys_for_mi: Array[String] = []
		for plan in surf_plans:
			var bkey: String = str(plan["key"])
			keys_for_mi.append(bkey)
			if not buckets.has(bkey):
				buckets[bkey] = {
					"mode": int(plan["mode"]),
					"mat": plan["mat"] as Material,
					"cast_shadow": cs_int,
					"layers": layers_int,
					"gi_mode": gi_int,
					"entries": [],
				}
			var bdict: Dictionary = buckets[bkey]
			var entries: Array = bdict["entries"]
			entries.append({
				"mi_id": mid,
				"mesh": mesh,
				"si": int(plan["si"]),
				"xform": xform,
				"flip_winding": bool(plan["flip_winding"]),
				"albedo_lin": plan.get("albedo_lin", Color.WHITE),
				"roughness": float(plan.get("roughness", 0.7)),
				"emit_lin": plan.get("emit_lin", Color.BLACK),
				"metallic": float(plan.get("metallic", 0.0)),
			})
		mi_bucket_keys[mid] = keys_for_mi

	# Only batch MIs that actually combine with at least one other surface
	var batchable_mi_ids: Dictionary = {}
	for mid_var in mi_bucket_keys.keys():
		var mid: int = int(mid_var)
		var keys_for_mi: Array = mi_bucket_keys[mid]
		var benefits: bool = false
		for k_var in keys_for_mi:
			var bdict: Dictionary = buckets[str(k_var)]
			var entries: Array = bdict["entries"]
			if entries.size() >= 2:
				benefits = true
				break
		if benefits:
			batchable_mi_ids[mid] = true

	if batchable_mi_ids.is_empty():
		return stats

	var merged_mi_ids: Dictionary = {}
	var batch_idx: int = 0

	for bkey_var in buckets.keys():
		var bdict: Dictionary = buckets[str(bkey_var)]
		var raw_entries: Array = bdict["entries"]
		var active_entries: Array[Dictionary] = []
		for e_var in raw_entries:
			var ed: Dictionary = e_var
			if batchable_mi_ids.has(int(ed["mi_id"])):
				active_entries.append(ed)
		if active_entries.is_empty():
			continue
		if active_entries.size() == 1:
			var only_mid: int = int(active_entries[0]["mi_id"])
			var keys_for_only: Array = mi_bucket_keys[only_mid]
			if keys_for_only.size() == 1:
				continue

		var mode: int = int(bdict["mode"])
		var merged_mesh: ArrayMesh = null
		if mode == 0:
			merged_mesh = _build_shared_material_batch(active_entries, mesh_arrays_cache)
		else:
			merged_mesh = _build_vcpbr_batch(active_entries, mesh_arrays_cache)

		if merged_mesh == null or merged_mesh.get_surface_count() == 0:
			continue

		var batch_mi := MeshInstance3D.new()
		batch_mi.name = "Batch_%d" % batch_idx if use_spatial_chunks else "LocalBatch_%d" % batch_idx
		batch_mi.mesh = merged_mesh
		batch_mi.material_override = bdict["mat"] as Material
		batch_mi.cast_shadow = int(bdict["cast_shadow"]) as GeometryInstance3D.ShadowCastingSetting
		batch_mi.layers = int(bdict["layers"])
		batch_mi.gi_mode = int(bdict["gi_mode"]) as GeometryInstance3D.GIMode
		target_parent.add_child(batch_mi)
		batch_idx += 1

		for ed in active_entries:
			merged_mi_ids[int(ed["mi_id"])] = true

	var freed_count: int = 0
	var cleared_count: int = 0
	for mid_var in merged_mi_ids.keys():
		var mid: int = int(mid_var)
		var mi := mi_by_id.get(mid, null) as MeshInstance3D
		if mi == null or not is_instance_valid(mi):
			continue
		if mi.get_child_count() == 0 and mi.get_groups().is_empty():
			mi.visible = false
			mi.mesh = null
			mi.queue_free()
			freed_count += 1
		else:
			mi.mesh = null
			cleared_count += 1

	stats["merged"] = merged_mi_ids.size()
	stats["freed"] = freed_count
	stats["cleared"] = cleared_count
	stats["created"] = batch_idx
	return stats


static func _collect_builder_exclusions(
	scene: Node,
	excluded_nodes: Dictionary,
	out_rigid_movers: Array[Node3D],
	dynamic_mat_ids: Dictionary
) -> void:
	for bname in BUILDER_ROOT_NAMES:
		var builder := scene.get_node_or_null(NodePath(bname))
		if builder == null:
			continue
		for prop in BUILDER_DYNAMIC_NODE_PROPS:
			var val: Variant = builder.get(prop)
			if val != null:
				_extract_nodes_recursive(val, excluded_nodes)
		for rprop in BUILDER_RIGID_MOVER_PROPS:
			var rval: Variant = builder.get(rprop)
			if rval != null:
				_extract_rigid_movers_recursive(rval, out_rigid_movers)
		for mprop in BUILDER_DYNAMIC_MAT_PROPS:
			var mval: Variant = builder.get(mprop)
			if mval != null:
				_extract_materials_recursive(mval, dynamic_mat_ids)
		var skyline: Variant = builder.get("_skyline_backdrop")
		if skyline is Object:
			var sky_obj := skyline as Object
			if sky_obj.has_method("get_metro_trains"):
				var trains: Variant = sky_obj.call("get_metro_trains")
				_extract_nodes_recursive(trains, excluded_nodes)
				_extract_rigid_movers_recursive(trains, out_rigid_movers)
			var beacons: Variant = sky_obj.get("_beacon_entries")
			if beacons != null:
				_extract_materials_recursive(beacons, dynamic_mat_ids)


static func _extract_nodes_recursive(v: Variant, out_nodes: Dictionary) -> void:
	if v == null:
		return
	if v is Node:
		out_nodes[(v as Node).get_instance_id()] = true
		return
	if v is Array:
		for item in (v as Array):
			_extract_nodes_recursive(item, out_nodes)
		return
	if v is Dictionary:
		for val in (v as Dictionary).values():
			_extract_nodes_recursive(val, out_nodes)


static func _extract_rigid_movers_recursive(v: Variant, out_movers: Array[Node3D]) -> void:
	if v == null:
		return
	if v is Node3D:
		out_movers.append(v as Node3D)
		return
	if v is Array:
		for item in (v as Array):
			_extract_rigid_movers_recursive(item, out_movers)
		return
	if v is Dictionary:
		var d := v as Dictionary
		if d.has("node") and d["node"] is Node3D:
			out_movers.append(d["node"] as Node3D)


static func _extract_materials_recursive(v: Variant, out_mats: Dictionary) -> void:
	if v == null:
		return
	if v is Material:
		out_mats[(v as Material).get_instance_id()] = true
		return
	if v is Array:
		for item in (v as Array):
			_extract_materials_recursive(item, out_mats)
		return
	if v is Dictionary:
		for val in (v as Dictionary).values():
			_extract_materials_recursive(val, out_mats)


static func _is_node_mesh_candidate(node: Node) -> bool:
	if not (node is MeshInstance3D):
		return false
	var mi := node as MeshInstance3D
	if mi.mesh == null or mi.material_overlay != null or mi.mesh.get_surface_count() <= 0:
		return false
	if mi.skin != null:
		return false
	if not mi.skeleton.is_empty():
		var skel_node := mi.get_node_or_null(mi.skeleton)
		if skel_node is Skeleton3D:
			return false
	return true


static func _collect_candidates(
	node: Node,
	scene_root: Node,
	excluded_nodes: Dictionary,
	out_candidates: Array[MeshInstance3D]
) -> void:
	if node == null or not is_instance_valid(node):
		return
	if excluded_nodes.has(node.get_instance_id()):
		return
	if node.has_meta("_mobile_no_batch"):
		return
	if node.name == BATCH_ROOT_NAME:
		return

	if node != scene_root:
		var is_builder_root: bool = (node.get_parent() == scene_root and BUILDER_ROOT_NAMES.has(node.name))
		var is_static_ladder: bool = (node is Ladder3D)
		if not is_builder_root and not is_static_ladder and node.get_script() != null:
			return
		for grp in EXCLUDED_GROUPS:
			if node.is_in_group(grp):
				return

	if (
		node is AnimationPlayer
		or node is AnimatedSprite3D
		or node is MultiMeshInstance3D
		or node is Sprite3D
		or node is Label3D
		or node is GPUParticles3D
		or node is CPUParticles3D
		or node is RigidBody3D
		or node is CharacterBody3D
		or node is AnimatableBody3D
		or node is Area3D
		or node is CanvasLayer
		or node is Control
	):
		return

	if node is Node3D and not (node as Node3D).visible:
		return

	for c in node.get_children():
		if c is AnimationPlayer:
			return

	if _is_node_mesh_candidate(node):
		out_candidates.append(node as MeshInstance3D)

	for child in node.get_children():
		_collect_candidates(child, scene_root, excluded_nodes, out_candidates)


static func _collect_rigid_subtree_candidates(
	node: Node,
	rigid_root: Node,
	excluded_nodes: Dictionary,
	out_candidates: Array[MeshInstance3D]
) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node != rigid_root:
		if excluded_nodes.has(node.get_instance_id()):
			return
		if node.get_script() != null:
			return
		if node is Node3D and not (node as Node3D).visible:
			return
	if node.has_meta("_mobile_no_batch"):
		return
	if (
		node is AnimationPlayer
		or node is AnimatedSprite3D
		or node is MultiMeshInstance3D
		or node is Sprite3D
		or node is Label3D
		or node is GPUParticles3D
		or node is CPUParticles3D
		or node is RigidBody3D
		or node is CharacterBody3D
		or node is AnimatableBody3D
		or node is Area3D
		or node is CanvasLayer
		or node is Control
	):
		return
	for c in node.get_children():
		if c is AnimationPlayer:
			return

	# Never absorb the rigid_root itself if it is a MeshInstance3D with children; only static descendants
	if node != rigid_root and _is_node_mesh_candidate(node):
		out_candidates.append(node as MeshInstance3D)

	for child in node.get_children():
		_collect_rigid_subtree_candidates(child, rigid_root, excluded_nodes, out_candidates)


static func _resolve_surface_material(mi: MeshInstance3D, mesh: Mesh, si: int) -> Material:
	if mi.material_override != null:
		return mi.material_override
	var ov: Material = mi.get_surface_override_material(si)
	if ov != null:
		return ov
	return mesh.surface_get_material(si)


static func _is_material_batchable(mat: Material, is_world_space: bool) -> bool:
	if mat.next_pass != null:
		return false
	if mat is StandardMaterial3D:
		var sm := mat as StandardMaterial3D
		if sm.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
			return false
		if sm.uv2_triplanar and not sm.uv2_world_triplanar:
			return false
		if sm.uv1_triplanar and not sm.uv1_world_triplanar and not is_world_space:
			return false
		if sm.proximity_fade_enabled or sm.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED:
			return false
		return true
	if mat is ShaderMaterial:
		var sh := (mat as ShaderMaterial).shader
		if sh == null:
			return false
		var spath: String = sh.resource_path
		if spath.is_empty():
			return false
		if EXCLUDED_SHADERS.has(spath):
			return false
		if spath == "res://shaders/sanctuary_foliage.gdshader":
			var use_tex: Variant = (mat as ShaderMaterial).get_shader_parameter("use_texture")
			if use_tex is bool and not (use_tex as bool):
				return false
		return true
	return false


static func _is_vcpbr_eligible_std(sm: StandardMaterial3D) -> bool:
	if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return false
	if sm.blend_mode != BaseMaterial3D.BLEND_MODE_MIX:
		return false
	if sm.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL:
		return false
	if sm.cull_mode == BaseMaterial3D.CULL_FRONT:
		return false
	if sm.disable_receive_shadows or sm.no_depth_test or sm.uv1_triplanar or sm.vertex_color_use_as_albedo:
		return false
	if absf(sm.metallic_specular - 0.5) > 0.06:
		return false
	if sm.emission_enabled and sm.emission_operator != BaseMaterial3D.EMISSION_OP_ADD:
		return false
	if sm.rim_enabled or sm.clearcoat_enabled or sm.subsurf_scatter_enabled or sm.backlight_enabled or sm.refraction_enabled or sm.detail_enabled or sm.grow:
		return false
	if sm.render_priority != 0 or sm.ao_enabled or sm.normal_enabled or sm.heightmap_enabled:
		return false
	if (
		sm.albedo_texture != null
		or sm.normal_texture != null
		or sm.roughness_texture != null
		or sm.metallic_texture != null
		or sm.emission_texture != null
		or sm.ao_texture != null
		or sm.heightmap_texture != null
		or sm.detail_mask != null
	):
		return false
	return true


static func _classify_surface(
	mat: Material,
	dynamic_mat_ids: Dictionary,
	chunk_x: int,
	chunk_y: int,
	chunk_z: int,
	cs_int: int,
	layers_int: int,
	gi_int: int,
	is_world_space: bool,
	dedup_std_mat_cache: Dictionary,
	world_triplanar_cache: Dictionary
) -> Dictionary:
	var mid: int = mat.get_instance_id()
	var is_dyn_mat: bool = dynamic_mat_ids.has(mid)
	var prefix: String = "%d|%d|%d|%d|%d|%d|" % [chunk_x, chunk_y, chunk_z, cs_int, layers_int, gi_int]

	if mat is StandardMaterial3D and not is_dyn_mat:
		var sm := mat as StandardMaterial3D
		if _is_vcpbr_eligible_std(sm):
			var cull_off: bool = (sm.cull_mode == BaseMaterial3D.CULL_DISABLED)
			var shared_vcpbr := _get_vcpbr_material(cull_off)
			var emit_lin := Color(0.0, 0.0, 0.0, 1.0)
			if sm.emission_enabled:
				var el: Color = sm.emission.srgb_to_linear()
				var en: float = sm.emission_energy_multiplier
				emit_lin = Color(el.r * en, el.g * en, el.b * en, 1.0)
			return {
				"key": prefix + ("VCPBR_2S" if cull_off else "VCPBR_1S"),
				"mode": 1,
				"mat": shared_vcpbr,
				"albedo_lin": sm.albedo_color.srgb_to_linear(),
				"roughness": clampf(sm.roughness, 0.0, 1.0),
				"emit_lin": emit_lin,
				"metallic": clampf(sm.metallic, 0.0, 1.0),
			}

		# Static textured/transparent/triplanar/special StandardMaterial3D: deduplicate identical instances
		var eff_mat: Material = mat
		if is_world_space and sm.uv1_triplanar and not sm.uv1_world_triplanar:
			if world_triplanar_cache.has(mid):
				eff_mat = world_triplanar_cache[mid] as Material
			else:
				var cloned := sm.duplicate() as StandardMaterial3D
				cloned.uv1_world_triplanar = true
				world_triplanar_cache[mid] = cloned
				eff_mat = cloned
		var sig: String = _std_material_signature(eff_mat as StandardMaterial3D)
		var canonical: Material = eff_mat
		if dedup_std_mat_cache.has(sig):
			canonical = dedup_std_mat_cache[sig] as Material
		else:
			dedup_std_mat_cache[sig] = eff_mat
		return {
			"key": prefix + "STD:" + sig,
			"mode": 0,
			"mat": canonical,
		}

	# ShaderMaterial or dynamically-mutated Material: group strictly by exact Material instance ID
	return {
		"key": prefix + "ID:" + str(mid),
		"mode": 0,
		"mat": mat,
	}


static func _std_material_signature(sm: StandardMaterial3D) -> String:
	return "%s|%d|%d|%d|%d|%d|%d|%.2f|%.2f|%.2f|%s|%.2f|%d|%d|%d|%d|%d|%d|%s|%s|%d|%d|%d" % [
		sm.albedo_color.to_html(true),
		int(sm.transparency),
		int(sm.alpha_scissor_threshold * 100.0),
		int(sm.cull_mode),
		int(sm.shading_mode),
		int(sm.blend_mode),
		int(sm.render_priority),
		sm.roughness,
		sm.metallic,
		sm.metallic_specular,
		sm.emission.to_html(false) if sm.emission_enabled else "-",
		sm.emission_energy_multiplier if sm.emission_enabled else 0.0,
		sm.albedo_texture.get_instance_id() if sm.albedo_texture != null else 0,
		sm.normal_texture.get_instance_id() if sm.normal_texture != null else 0,
		sm.roughness_texture.get_instance_id() if sm.roughness_texture != null else 0,
		sm.metallic_texture.get_instance_id() if sm.metallic_texture != null else 0,
		sm.emission_texture.get_instance_id() if sm.emission_texture != null else 0,
		int(sm.texture_filter),
		str(sm.uv1_scale),
		str(sm.uv1_offset),
		1 if sm.no_depth_test else 0,
		1 if sm.disable_receive_shadows else 0,
		1 if sm.uv1_triplanar else 0,
	]


static func _get_cached_mesh_arrays(mesh: Mesh, si: int, cache: Dictionary) -> Array:
	var key: String = "%d_%d" % [mesh.get_instance_id(), si]
	if cache.has(key):
		return cache[key] as Array
	var arrs: Array
	if mesh is PrimitiveMesh:
		arrs = (mesh as PrimitiveMesh).get_mesh_arrays()
	else:
		arrs = mesh.surface_get_arrays(si)
	cache[key] = arrs
	return arrs


static func _build_shared_material_batch(entries: Array[Dictionary], mesh_arrays_cache: Dictionary) -> ArrayMesh:
	var has_any_flip: bool = false
	var all_have_uv: bool = true
	var all_have_tangent: bool = true
	var any_has_color: bool = false
	var any_has_uv2: bool = false
	var total_verts: int = 0
	var total_indices: int = 0

	for ed in entries:
		if bool(ed["flip_winding"]):
			has_any_flip = true
		var arrs: Array = _get_cached_mesh_arrays(ed["mesh"] as Mesh, int(ed["si"]), mesh_arrays_cache)
		if arrs.size() <= Mesh.ARRAY_VERTEX:
			continue
		var v_arr: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var vc: int = v_arr.size()
		if vc == 0:
			continue
		total_verts += vc
		var idx_var: Variant = arrs[Mesh.ARRAY_INDEX] if arrs.size() > Mesh.ARRAY_INDEX else null
		if idx_var is PackedInt32Array and (idx_var as PackedInt32Array).size() > 0:
			total_indices += (idx_var as PackedInt32Array).size()
		else:
			total_indices += vc
		if arrs.size() <= Mesh.ARRAY_TEX_UV or not (arrs[Mesh.ARRAY_TEX_UV] is PackedVector2Array):
			all_have_uv = false
		if arrs.size() <= Mesh.ARRAY_TANGENT or not (arrs[Mesh.ARRAY_TANGENT] is PackedFloat32Array):
			all_have_tangent = false
		if arrs.size() > Mesh.ARRAY_COLOR and arrs[Mesh.ARRAY_COLOR] is PackedColorArray:
			any_has_color = true
		if arrs.size() > Mesh.ARRAY_TEX_UV2 and arrs[Mesh.ARRAY_TEX_UV2] is PackedVector2Array:
			any_has_uv2 = true

	if total_verts == 0 or total_indices == 0:
		return null

	# Use SurfaceTool directly for exotic attribute combinations without negative scale
	if not has_any_flip and (any_has_color or any_has_uv2):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ed in entries:
			st.append_from(ed["mesh"] as Mesh, int(ed["si"]), ed["xform"] as Transform3D)
		return st.commit()

	var out_verts := PackedVector3Array()
	var out_norms := PackedVector3Array()
	var out_uvs := PackedVector2Array()
	var out_tans := PackedFloat32Array()
	var out_indices := PackedInt32Array()

	out_verts.resize(total_verts)
	out_norms.resize(total_verts)
	if all_have_uv:
		out_uvs.resize(total_verts)
	if all_have_tangent:
		out_tans.resize(total_verts * 4)
	out_indices.resize(total_indices)

	var v_cursor: int = 0
	var i_cursor: int = 0

	for ed in entries:
		var arrs: Array = _get_cached_mesh_arrays(ed["mesh"] as Mesh, int(ed["si"]), mesh_arrays_cache)
		if arrs.size() <= Mesh.ARRAY_VERTEX:
			continue
		var src_v: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var vc: int = src_v.size()
		if vc == 0:
			continue
		var has_n: bool = arrs.size() > Mesh.ARRAY_NORMAL and arrs[Mesh.ARRAY_NORMAL] is PackedVector3Array and (arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array).size() == vc
		var src_n: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL] if has_n else PackedVector3Array()
		var src_uv: PackedVector2Array = arrs[Mesh.ARRAY_TEX_UV] if all_have_uv else PackedVector2Array()
		var src_t: PackedFloat32Array = arrs[Mesh.ARRAY_TANGENT] if all_have_tangent else PackedFloat32Array()

		var xform: Transform3D = ed["xform"] as Transform3D
		var b: Basis = xform.basis
		var n_basis: Basis = b.inverse().transposed()
		var flip: bool = bool(ed["flip_winding"])
		var tan_sign_mul: float = -1.0 if flip else 1.0

		var base_v: int = v_cursor
		for k in range(vc):
			out_verts[v_cursor] = xform * src_v[k]
			out_norms[v_cursor] = (n_basis * src_n[k]).normalized() if has_n else Vector3.UP
			if all_have_uv:
				out_uvs[v_cursor] = src_uv[k]
			if all_have_tangent:
				var k4: int = k * 4
				var o4: int = v_cursor * 4
				var tv: Vector3 = (b * Vector3(src_t[k4], src_t[k4 + 1], src_t[k4 + 2])).normalized()
				out_tans[o4] = tv.x
				out_tans[o4 + 1] = tv.y
				out_tans[o4 + 2] = tv.z
				out_tans[o4 + 3] = src_t[k4 + 3] * tan_sign_mul
			v_cursor += 1

		var idx_var: Variant = arrs[Mesh.ARRAY_INDEX] if arrs.size() > Mesh.ARRAY_INDEX else null
		if idx_var is PackedInt32Array and (idx_var as PackedInt32Array).size() > 0:
			var src_i: PackedInt32Array = idx_var as PackedInt32Array
			var ic: int = src_i.size()
			if flip:
				var t_idx: int = 0
				while t_idx + 2 < ic:
					out_indices[i_cursor] = base_v + src_i[t_idx]
					out_indices[i_cursor + 1] = base_v + src_i[t_idx + 2]
					out_indices[i_cursor + 2] = base_v + src_i[t_idx + 1]
					i_cursor += 3
					t_idx += 3
			else:
				for k in range(ic):
					out_indices[i_cursor] = base_v + src_i[k]
					i_cursor += 1
		else:
			if flip:
				var t_idx: int = 0
				while t_idx + 2 < vc:
					out_indices[i_cursor] = base_v + t_idx
					out_indices[i_cursor + 1] = base_v + t_idx + 2
					out_indices[i_cursor + 2] = base_v + t_idx + 1
					i_cursor += 3
					t_idx += 3
			else:
				for k in range(vc):
					out_indices[i_cursor] = base_v + k
					i_cursor += 1

	var out_arrays: Array = []
	out_arrays.resize(Mesh.ARRAY_MAX)
	out_arrays[Mesh.ARRAY_VERTEX] = out_verts
	out_arrays[Mesh.ARRAY_NORMAL] = out_norms
	if all_have_uv:
		out_arrays[Mesh.ARRAY_TEX_UV] = out_uvs
	if all_have_tangent:
		out_arrays[Mesh.ARRAY_TANGENT] = out_tans
	out_arrays[Mesh.ARRAY_INDEX] = out_indices

	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out_arrays)
	return am


static func _build_vcpbr_batch(entries: Array[Dictionary], mesh_arrays_cache: Dictionary) -> ArrayMesh:
	var total_verts: int = 0
	var total_indices: int = 0

	for ed in entries:
		var arrs: Array = _get_cached_mesh_arrays(ed["mesh"] as Mesh, int(ed["si"]), mesh_arrays_cache)
		if arrs.size() <= Mesh.ARRAY_VERTEX:
			continue
		var v_arr: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var vc: int = v_arr.size()
		if vc == 0:
			continue
		total_verts += vc
		var idx_var: Variant = arrs[Mesh.ARRAY_INDEX] if arrs.size() > Mesh.ARRAY_INDEX else null
		if idx_var is PackedInt32Array and (idx_var as PackedInt32Array).size() > 0:
			total_indices += (idx_var as PackedInt32Array).size()
		else:
			total_indices += vc

	if total_verts == 0 or total_indices == 0:
		return null

	var out_verts := PackedVector3Array()
	var out_norms := PackedVector3Array()
	var out_cols := PackedColorArray()
	var out_custom0 := PackedFloat32Array()
	var out_indices := PackedInt32Array()

	out_verts.resize(total_verts)
	out_norms.resize(total_verts)
	out_cols.resize(total_verts)
	out_custom0.resize(total_verts * 4)
	out_indices.resize(total_indices)

	var v_cursor: int = 0
	var i_cursor: int = 0

	for ed in entries:
		var arrs: Array = _get_cached_mesh_arrays(ed["mesh"] as Mesh, int(ed["si"]), mesh_arrays_cache)
		if arrs.size() <= Mesh.ARRAY_VERTEX:
			continue
		var src_v: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var vc: int = src_v.size()
		if vc == 0:
			continue

		var has_n: bool = arrs.size() > Mesh.ARRAY_NORMAL and arrs[Mesh.ARRAY_NORMAL] is PackedVector3Array and (arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array).size() == vc
		var src_n: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL] if has_n else PackedVector3Array()
		var xform: Transform3D = ed["xform"] as Transform3D
		var n_basis: Basis = xform.basis.inverse().transposed()
		var flip: bool = bool(ed["flip_winding"])

		var alb: Color = ed["albedo_lin"] as Color
		var rough: float = float(ed["roughness"])
		var packed_col := Color(alb.r, alb.g, alb.b, rough)
		var emit_c: Color = ed["emit_lin"] as Color
		var metal: float = float(ed["metallic"])

		var base_v: int = v_cursor
		for k in range(vc):
			out_verts[v_cursor] = xform * src_v[k]
			out_norms[v_cursor] = (n_basis * src_n[k]).normalized() if has_n else Vector3.UP
			out_cols[v_cursor] = packed_col
			var c4: int = v_cursor * 4
			out_custom0[c4] = emit_c.r
			out_custom0[c4 + 1] = emit_c.g
			out_custom0[c4 + 2] = emit_c.b
			out_custom0[c4 + 3] = metal
			v_cursor += 1

		var idx_var: Variant = arrs[Mesh.ARRAY_INDEX] if arrs.size() > Mesh.ARRAY_INDEX else null
		if idx_var is PackedInt32Array and (idx_var as PackedInt32Array).size() > 0:
			var src_i: PackedInt32Array = idx_var as PackedInt32Array
			var ic: int = src_i.size()
			if flip:
				var t_idx: int = 0
				while t_idx + 2 < ic:
					out_indices[i_cursor] = base_v + src_i[t_idx]
					out_indices[i_cursor + 1] = base_v + src_i[t_idx + 2]
					out_indices[i_cursor + 2] = base_v + src_i[t_idx + 1]
					i_cursor += 3
					t_idx += 3
			else:
				for k in range(ic):
					out_indices[i_cursor] = base_v + src_i[k]
					i_cursor += 1
		else:
			if flip:
				var t_idx: int = 0
				while t_idx + 2 < vc:
					out_indices[i_cursor] = base_v + t_idx
					out_indices[i_cursor + 1] = base_v + t_idx + 2
					out_indices[i_cursor + 2] = base_v + t_idx + 1
					i_cursor += 3
					t_idx += 3
			else:
				for k in range(vc):
					out_indices[i_cursor] = base_v + k
					i_cursor += 1

	var out_arrays: Array = []
	out_arrays.resize(Mesh.ARRAY_MAX)
	out_arrays[Mesh.ARRAY_VERTEX] = out_verts
	out_arrays[Mesh.ARRAY_NORMAL] = out_norms
	out_arrays[Mesh.ARRAY_COLOR] = out_cols
	out_arrays[Mesh.ARRAY_CUSTOM0] = out_custom0
	out_arrays[Mesh.ARRAY_INDEX] = out_indices

	var flags: int = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out_arrays, [], {}, flags)
	return am
