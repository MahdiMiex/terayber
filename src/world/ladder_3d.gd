class_name Ladder3D
extends Node3D

## Climbable 2.5D vertical ladder, fire-escape stairs, and underground shaft connector.
## Provides smooth zone detection, diegetic prompt generation, and optional pass-through
## landing/hatch colliders that Player3D temporarily exempts during climbing traversal.

enum LadderStyle {
	FIRE_ESCAPE = 0,
	WALL_LADDER = 1,
	STAIRS = 2,
	SEWER_HATCH = 3
}

@export var style: LadderStyle = LadderStyle.FIRE_ESCAPE
@export var ladder_title: String = "FIRE ESCAPE"
@export var bottom_y: float = 0.0
@export var top_y: float = 3.8
@export var climb_z: float = -0.85
@export var half_width_x: float = 0.95
@export var half_depth_z: float = 1.20
@export var is_shaft: bool = false
@export var accent_color: Color = Color("#ffb057")

var pass_through_bodies: Array[StaticBody3D] = []


func setup_ladder(world_x: float, p_bottom_y: float, p_top_y: float, p_climb_z: float, opts: Dictionary = {}) -> void:
	style = int(opts.get("style", LadderStyle.FIRE_ESCAPE)) as LadderStyle
	ladder_title = str(opts.get("title", "FIRE ESCAPE" if style == LadderStyle.FIRE_ESCAPE else "LADDER"))
	bottom_y = minf(p_bottom_y, p_top_y)
	top_y = maxf(p_bottom_y, p_top_y)
	climb_z = p_climb_z
	half_width_x = float(opts.get("half_width_x", 0.95))
	half_depth_z = float(opts.get("half_depth_z", 1.20))
	is_shaft = bool(opts.get("is_shaft", style == LadderStyle.SEWER_HATCH))
	accent_color = opts.get("accent_color", Color("#4ecdc4") if is_shaft else Color("#ffb057"))

	position = Vector3(world_x, bottom_y, p_climb_z)
	add_to_group("ladders")

	var extra_body := opts.get("pass_through_body", null) as StaticBody3D
	if extra_body != null and not pass_through_bodies.has(extra_body):
		pass_through_bodies.append(extra_body)

	_build_visuals(opts)


func add_pass_through_body(body: StaticBody3D) -> void:
	if body != null and not pass_through_bodies.has(body):
		pass_through_bodies.append(body)


func get_pass_through_bodies() -> Array[StaticBody3D]:
	return pass_through_bodies


func is_player_in_zone(world_pos: Vector3) -> bool:
	var dx := absf(world_pos.x - global_position.x)
	var dz := absf(world_pos.z - climb_z)
	if dx > half_width_x or dz > half_depth_z:
		return false
	return world_pos.y >= (bottom_y - 0.35) and world_pos.y <= (top_y + 0.45)


func can_climb_up(world_pos: Vector3) -> bool:
	return world_pos.y < (top_y - 0.14)


func can_climb_down(world_pos: Vector3) -> bool:
	return world_pos.y > (bottom_y + 0.14)


func get_prompt_text(world_pos: Vector3, is_currently_climbing: bool = false) -> String:
	if is_currently_climbing:
		return "[W/S] CLIMB  •  [SPACE] JUMP OFF"
	if is_shaft and world_pos.y >= (top_y - 0.55):
		return "[E / S] DESCEND %s" % ladder_title.to_upper()
	if world_pos.y <= (bottom_y + 0.55):
		return "[W] CLIMB %s  ([W/S] CLIMB)" % ladder_title.to_upper()
	if world_pos.y >= (top_y - 0.55):
		return "[S] CLIMB DOWN %s" % ladder_title.to_upper()
	return "[W/S] CLIMB %s" % ladder_title.to_upper()


func _build_visuals(opts: Dictionary) -> void:
	PixelArtFactory.ensure_initialized()
	var height := maxf(0.5, top_y - bottom_y)
	var rail_mat := PixelArtFactory.get_metal_material()
	var rung_mat := StandardMaterial3D.new()
	rung_mat.albedo_color = accent_color.darkened(0.25)
	rung_mat.roughness = 0.55
	rung_mat.metallic = 0.45

	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = accent_color
	glow_mat.emission_enabled = true
	glow_mat.emission = accent_color
	glow_mat.emission_energy_multiplier = 0.72
	glow_mat.roughness = 0.6

	var visual_z_offset := float(opts.get("visual_z_offset", -0.25))
	var rail_span_x := 0.58
	var top_ext := 0.16 if not is_shaft else 0.0

	if style == LadderStyle.STAIRS:
		# Stepped industrial stair treads with solid diagonal side stringer beams & handrails
		var step_count := maxi(6, int(round(height / 0.34)))
		var run_span := 0.90
		var stringer_len := Vector2(run_span, height).length()
		var stringer_angle := rad_to_deg(atan2(height, run_span))
		for sz_off in [-0.56, 0.56]:
			var stringer := MeshInstance3D.new()
			var st_box := BoxMesh.new()
			st_box.size = Vector3(stringer_len + 0.18, 0.11, 0.07)
			stringer.mesh = st_box
			stringer.material_override = rail_mat
			stringer.position = Vector3(0.0, height * 0.5, visual_z_offset + sz_off)
			stringer.rotation_degrees = Vector3(0.0, 0.0, stringer_angle)
			add_child(stringer)

			# Upper vertical handrail post on back side
			var post := MeshInstance3D.new()
			var pbox := BoxMesh.new()
			pbox.size = Vector3(0.07, height + 0.35, 0.07)
			post.mesh = pbox
			post.material_override = rail_mat
			post.position = Vector3(run_span * 0.5, (height + 0.35) * 0.5, visual_z_offset + sz_off)
			add_child(post)

		for i in range(step_count):
			var t := float(i + 0.5) / float(step_count)
			var tread := MeshInstance3D.new()
			var tbox := BoxMesh.new()
			tbox.size = Vector3(0.32, 0.07, 1.12)
			tread.mesh = tbox
			tread.material_override = rail_mat
			var sx := lerpf(-run_span * 0.46, run_span * 0.46, t)
			tread.position = Vector3(sx, t * height, visual_z_offset)
			add_child(tread)

		if is_shaft:
			# Grounded steel stair rail post + subtle weathered SUB-METRO marker plate (no floating neon bar)
			var sign_post := MeshInstance3D.new()
			var sp_box := BoxMesh.new()
			sp_box.size = Vector3(0.07, 0.95, 0.07)
			sign_post.mesh = sp_box
			sign_post.material_override = rail_mat
			sign_post.position = Vector3(0.54, height + 0.48, visual_z_offset - 0.56)
			add_child(sign_post)

			var sign_plate := MeshInstance3D.new()
			var sbox := BoxMesh.new()
			sbox.size = Vector3(0.68, 0.22, 0.06)
			sign_plate.mesh = sbox
			sign_plate.material_override = PixelArtFactory.create_weathered_sign_material("SUBWAY", accent_color, Color("#0a141a"), 84, 24, 0.65)
			sign_plate.position = Vector3(0.24, height + 0.88, visual_z_offset - 0.52)
			add_child(sign_plate)
	else:
		# Side steel rails anchored cleanly to backing wall/stanchions
		for side_x in [-rail_span_x * 0.5, rail_span_x * 0.5]:
			var rail := MeshInstance3D.new()
			var rbox := BoxMesh.new()
			rbox.size = Vector3(0.07, height + top_ext, 0.07)
			rail.mesh = rbox
			rail.material_override = rail_mat
			rail.position = Vector3(side_x, (height + top_ext) * 0.5, visual_z_offset)
			add_child(rail)

		# Horizontal wall-anchor stand-off brackets connecting rails back to wall/stanchion (-Z)
		var bracket_depth := float(opts.get("bracket_depth", 0.52 if not is_shaft else 0.72))
		var bracket_count := maxi(2, int(floor(height / 1.05)) + 1)
		for b in range(bracket_count):
			var by := lerpf(0.28, maxf(0.35, height - 0.14), float(b) / float(maxi(1, bracket_count - 1)))
			for side_x in [-rail_span_x * 0.5, rail_span_x * 0.5]:
				var br := MeshInstance3D.new()
				var br_box := BoxMesh.new()
				br_box.size = Vector3(0.06, 0.06, bracket_depth)
				br.mesh = br_box
				br.material_override = rail_mat
				br.position = Vector3(side_x, by, visual_z_offset - bracket_depth * 0.5)
				add_child(br)

		# Horizontal ladder rungs every 0.36m
		var rung_count := maxi(3, int(floor(height / 0.36)))
		for i in range(rung_count):
			var ry := 0.25 + float(i) * (height - 0.35) / float(maxi(1, rung_count - 1))
			var rung := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.028
			cyl.bottom_radius = 0.028
			cyl.height = rail_span_x
			cyl.radial_segments = 8
			rung.mesh = cyl
			rung.material_override = rung_mat
			rung.position = Vector3(0.0, ry, visual_z_offset)
			rung.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			add_child(rung)

	if style == LadderStyle.FIRE_ESCAPE:
		# Top safety rail grab bar aligned neatly at platform edge
		var top_bar := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(rail_span_x + 0.14, 0.05, 0.05)
		top_bar.mesh = tb
		top_bar.material_override = glow_mat
		top_bar.position = Vector3(0.0, height + 0.14, visual_z_offset)
		add_child(top_bar)

	if is_shaft:
		# Top hatch collar / entry frame + subtle maintenance light (no bright neon blowout)
		var rim_mat := PixelArtFactory.get_crate_material()
		var rim_l := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(0.16, 0.09, 1.45)
		rim_l.mesh = rb
		rim_l.material_override = rim_mat
		rim_l.position = Vector3(-0.98, height + 0.04, 0.0)
		add_child(rim_l)

		var rim_r := MeshInstance3D.new()
		rim_r.mesh = rb
		rim_r.material_override = rim_mat
		rim_r.position = Vector3(0.98, height + 0.04, 0.0)
		add_child(rim_r)

		# Hinged open hatch grate visual propped beside shaft
		var lid := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(0.92, 0.06, 1.25)
		lid.mesh = lb
		lid.material_override = rail_mat
		lid.position = Vector3(-1.25, height + 0.42, 0.0)
		lid.rotation_degrees = Vector3(0.0, 0.0, 74.0)
		add_child(lid)

		var indicator := MeshInstance3D.new()
		var ib := BoxMesh.new()
		ib.size = Vector3(0.45, 0.06, 0.08)
		indicator.mesh = ib
		indicator.material_override = glow_mat
		indicator.position = Vector3(0.0, height + 0.06, 0.65)
		add_child(indicator)

		var marker := OmniLight3D.new()
		marker.light_color = accent_color
		marker.light_energy = 0.75
		marker.omni_range = 3.2
		marker.light_volumetric_fog_energy = 0.0
		marker.shadow_enabled = false
		marker.position = Vector3(0.0, height + 0.45, 0.25)
		add_child(marker)
	else:
		# Subtle bottom & top rungs glow marker for fire-escape readability
		var bot_strip := MeshInstance3D.new()
		var bsb := BoxMesh.new()
		bsb.size = Vector3(rail_span_x + 0.08, 0.05, 0.05)
		bot_strip.mesh = bsb
		bot_strip.material_override = glow_mat
		bot_strip.position = Vector3(0.0, 0.24, visual_z_offset + 0.04)
		add_child(bot_strip)
