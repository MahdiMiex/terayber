class_name SlashArcVFX
extends Node3D

## Crisp pixel-harmonized 2.5D crescent melee slash arc trail (zero bloom washout).
## Oriented to Player3D facing direction with alternating combo angles and a radiant
## gold-amber riposte variant for Perfect Counter-Parries.

const CYAN_EDGE_COLOR: Color = Color("#8cf4ff")
const GOLD_PARRY_COLOR: Color = Color("#ffd25a")

static var _crescent_tex: ImageTexture

var facing_dir: int = 1
var is_parry_riposte: bool = false
var combo_step: int = 0
var tint_override: Color = Color(0.0, 0.0, 0.0, 0.0)
var scale_override: float = 0.0
var vfx_style: String = "slash"

var _mesh_pivot: Node3D
var _arc_mesh: MeshInstance3D
var _arc_mat: StandardMaterial3D
var _inner_mesh: MeshInstance3D
var _inner_mat: StandardMaterial3D

var _duration: float = 0.135
var _elapsed: float = 0.0
var _start_angle_deg: float = -26.0
var _end_angle_deg: float = 28.0
var _base_scale: float = 1.0
var _vertical_flip: float = 1.0
var _base_alpha: float = 0.94
var _last_wall_usec: int = 0


static func get_crescent_texture() -> ImageTexture:
	if _crescent_tex != null:
		return _crescent_tex
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Outer circle centered near (-0.18, 0.0), inner cutout shifted further left (-0.42, 0.0)
	# forming a sharp, tapered rightward crescent blade sweep with a crisp leading lip.
	var outer_center := Vector2(-0.18, 0.0)
	var inner_center := Vector2(-0.46, 0.0)
	var r_outer := 0.96
	var r_inner := 0.88

	for py in range(sz):
		for px in range(sz):
			var nx := (float(px) + 0.5) / float(sz) * 2.0 - 1.0
			var ny := (float(py) + 0.5) / float(sz) * 2.0 - 1.0
			var p := Vector2(nx, ny)
			var d_out := p.distance_to(outer_center)
			var d_in := p.distance_to(inner_center)

			if d_out > r_outer or d_in < r_inner:
				continue

			# Restrict crescent to forward arc (~ -74 deg to +74 deg)
			var rel := p - outer_center
			var ang := atan2(rel.y, rel.x)
			if absf(ang) > 1.32:
				continue

			# Taper cleanly toward tips
			var tip_factor := clampf(1.0 - pow(absf(ang) / 1.32, 1.9), 0.0, 1.0)
			if tip_factor <= 0.04:
				continue

			# Thickness across the crescent from inner trailing edge (0.0) to outer blade lip (1.0)
			var dist_from_outer := r_outer - d_out
			var dist_from_inner := d_in - r_inner
			var local_width := maxf(0.001, dist_from_outer + dist_from_inner)
			var across := clampf(dist_from_inner / local_width, 0.0, 1.0)

			# Crisp pixel-art leading edge + stepped fading tail
			var alpha := tip_factor * pow(across, 0.65)
			if dist_from_outer < 0.045:
				alpha = maxf(alpha, tip_factor * 0.95)
			# Quantize slightly for crisp pixel-harmonized trail aesthetic
			alpha = clampf(floor(alpha * 6.0 + 0.35) / 6.0, 0.0, 1.0)
			if alpha <= 0.02:
				continue

			# Bright white-tinted leading blade edge fading to pure tint in tail
			var edge_whiteness := smoothstep(0.66, 0.96, across)
			var rgb_v := lerpf(0.84, 1.0, edge_whiteness)
			img.set_pixel(px, py, Color(rgb_v, rgb_v, rgb_v, alpha))

	_crescent_tex = ImageTexture.create_from_image(img)
	return _crescent_tex


static func spawn_slash_arc(
	host: Node,
	world_pos: Vector3,
	dir: int = 1,
	step: int = 0,
	parry_riposte: bool = false,
	custom_tint: Color = Color(0.0, 0.0, 0.0, 0.0),
	custom_scale: float = 0.0,
	style: String = "slash"
) -> SlashArcVFX:
	if host == null or not is_instance_valid(host):
		return null
	var vfx := SlashArcVFX.new()
	vfx.name = "SlashArcVFX_Parry" if parry_riposte else ("SlashArcVFX_%s_%d" % [style, step])
	vfx.facing_dir = 1 if dir >= 0 else -1
	vfx.is_parry_riposte = parry_riposte
	vfx.combo_step = step
	vfx.tint_override = custom_tint
	vfx.scale_override = custom_scale
	vfx.vfx_style = style
	host.add_child(vfx)
	vfx.global_position = world_pos
	return vfx


func _ready() -> void:
	add_to_group("combat_vfx")
	add_to_group("slash_arc_vfx")
	_last_wall_usec = Time.get_ticks_usec()

	# Orient local +X along facing_dir (rotation.y = 0 for right, PI for left)
	rotation.y = 0.0 if facing_dir >= 0 else PI

	var tint := tint_override if tint_override.a > 0.05 else (GOLD_PARRY_COLOR if is_parry_riposte else CYAN_EDGE_COLOR)
	var quad_aspect := Vector2(2.05, 1.55)
	var forward_offset := 0.45
	var pitch_deg := 0.0
	if is_parry_riposte:
		_duration = 0.165
		_base_scale = 1.38
		_start_angle_deg = -30.0
		_end_angle_deg = 32.0
		_vertical_flip = 1.0
		_base_alpha = 0.98
	elif vfx_style == "uppercut":
		_duration = 0.145
		_base_scale = 1.18
		_start_angle_deg = -35.0
		_end_angle_deg = 78.0
		_vertical_flip = 1.0
		_base_alpha = 0.96
		quad_aspect = Vector2(1.78, 1.95)
		forward_offset = 0.38
	elif vfx_style == "low_arc" or vfx_style == "low_sweep":
		_duration = 0.140
		_base_scale = 1.20
		_start_angle_deg = -14.0
		_end_angle_deg = 12.0
		_vertical_flip = -1.0
		_base_alpha = 0.94
		quad_aspect = Vector2(2.35, 0.92)
		forward_offset = 0.56
		pitch_deg = 52.0 if vfx_style == "low_sweep" else 34.0
	elif vfx_style == "pierce":
		_duration = 0.130
		_base_scale = 1.24
		_start_angle_deg = -4.0
		_end_angle_deg = 4.0
		_vertical_flip = 1.0
		_base_alpha = 0.96
		quad_aspect = Vector2(2.65, 0.78)
		forward_offset = 0.72
	elif vfx_style == "kick_arc" or vfx_style == "kick_arc_high":
		_duration = 0.115
		_base_scale = 0.98 if vfx_style == "kick_arc" else 1.08
		_start_angle_deg = -28.0 if vfx_style == "kick_arc" else 24.0
		_end_angle_deg = 22.0 if vfx_style == "kick_arc" else -24.0
		_vertical_flip = 1.0 if vfx_style == "kick_arc" else -1.0
		_base_alpha = 0.95
		quad_aspect = Vector2(1.88, 1.18)
		forward_offset = 0.44
	elif vfx_style == "push_kick":
		_duration = 0.125
		_base_scale = 1.12
		_start_angle_deg = -8.0
		_end_angle_deg = 8.0
		_vertical_flip = 1.0
		_base_alpha = 0.96
		quad_aspect = Vector2(2.25, 1.02)
		forward_offset = 0.58
	elif vfx_style == "roundhouse":
		_duration = 0.155
		_base_scale = 1.30
		_start_angle_deg = -18.0
		_end_angle_deg = 42.0
		_vertical_flip = 1.0
		_base_alpha = 0.98
		quad_aspect = Vector2(2.30, 1.48)
		forward_offset = 0.52
	else:
		match combo_step % 3:
			0:
				_duration = 0.130
				_base_scale = 1.04
				_start_angle_deg = -24.0
				_end_angle_deg = 26.0
				_vertical_flip = 1.0
			1:
				_duration = 0.130
				_base_scale = 1.08
				_start_angle_deg = 26.0
				_end_angle_deg = -26.0
				_vertical_flip = -1.0
			_:
				_duration = 0.145
				_base_scale = 1.24
				_start_angle_deg = -16.0
				_end_angle_deg = 18.0
				_vertical_flip = 1.0
	if scale_override > 0.1:
		_base_scale = scale_override

	_mesh_pivot = Node3D.new()
	_mesh_pivot.name = "ArcPivot"
	_mesh_pivot.rotation_degrees.x = pitch_deg
	add_child(_mesh_pivot)

	var tex := get_crescent_texture()

	_arc_mesh = MeshInstance3D.new()
	_arc_mesh.name = "PrimaryCrescent"
	var quad := QuadMesh.new()
	quad.size = quad_aspect * _base_scale
	_arc_mesh.mesh = quad
	_arc_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Controlled unshaded alpha material (RGB <= 1.0, NO emission bloom washout!)
	_arc_mat = StandardMaterial3D.new()
	_arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_arc_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_arc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_arc_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_arc_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_arc_mat.albedo_texture = tex
	_arc_mat.albedo_color = Color(tint.r, tint.g, tint.b, _base_alpha)
	_arc_mesh.material_override = _arc_mat
	_arc_mesh.position = Vector3(forward_offset * _base_scale, 0.0, 0.08)
	_arc_mesh.scale = Vector3(1.0, _vertical_flip, 1.0)
	_mesh_pivot.add_child(_arc_mesh)

	# Razor-sharp secondary inner highlight trail for crisp kinetic layering
	_inner_mesh = MeshInstance3D.new()
	_inner_mesh.name = "InnerHighlightCrescent"
	var inner_quad := QuadMesh.new()
	inner_quad.size = Vector2(quad_aspect.x * 0.85, quad_aspect.y * 0.82) * _base_scale
	_inner_mesh.mesh = inner_quad
	_inner_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var highlight_col := tint.lerp(Color.WHITE, 0.72) if tint_override.a > 0.05 else (Color("#fff5cc") if is_parry_riposte else Color("#e6fcff"))
	_inner_mat = StandardMaterial3D.new()
	_inner_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_inner_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_inner_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_inner_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_inner_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_inner_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_inner_mat.albedo_texture = tex
	_inner_mat.albedo_color = Color(highlight_col.r, highlight_col.g, highlight_col.b, _base_alpha * 0.65)
	_inner_mesh.material_override = _inner_mat
	_inner_mesh.position = Vector3((forward_offset + 0.07) * _base_scale, 0.0, 0.11)
	_inner_mesh.scale = Vector3(0.92, _vertical_flip * 0.92, 1.0)
	_mesh_pivot.add_child(_inner_mesh)

	_apply_animation_state(0.0)


func _process(_delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	var real_dt := clampf(float(now_usec - _last_wall_usec) / 1000000.0, 0.0, 0.05)
	_last_wall_usec = now_usec

	_elapsed += real_dt
	var t := clampf(_elapsed / maxf(0.01, _duration), 0.0, 1.0)
	_apply_animation_state(t)
	if _elapsed >= _duration:
		queue_free()


func _apply_animation_state(t: float) -> void:
	if _mesh_pivot == null:
		return
	var ease_out := 1.0 - pow(1.0 - t, 2.4)
	_mesh_pivot.rotation_degrees.z = lerpf(_start_angle_deg, _end_angle_deg, ease_out)
	var sc := lerpf(0.84, 1.14, ease_out)
	_mesh_pivot.scale = Vector3(sc, sc, 1.0)

	# Keep peak crisp through first 35% of sweep, then taper cleanly to 0
	var fade := 1.0 if t < 0.30 else clampf(1.0 - ((t - 0.30) / 0.70), 0.0, 1.0)
	var fade_curve := fade * fade
	if _arc_mat != null:
		_arc_mat.albedo_color.a = _base_alpha * fade_curve
	if _inner_mat != null:
		_inner_mat.albedo_color.a = _base_alpha * 0.68 * fade_curve * fade
