class_name CombatImpactVFX
extends Node3D

## Crisp pixel-harmonized 2.5D directional impact sparks & razor-sharp shockwave rings.
## Uses unshaded/controlled alpha materials (zero bloom blowout) and real-time wall-clock
## cleanup so all nodes auto-free reliably with zero orphans, in both Vulkan and headless.

const PARRY_GOLD_COLOR: Color = Color("#ffd25a")
const CRIMSON_SLAM_COLOR: Color = Color("#ff354d")
const CYAN_SPARK_COLOR: Color = Color("#8cf4ff")

static var _ring_tex: ImageTexture
static var _spark_flash_tex: ImageTexture

var vfx_kind: String = "sparks"

var _duration: float = 0.24
var _elapsed: float = 0.0
var _last_wall_usec: int = 0

# Spark MultiMesh state
var _multi_mesh_inst: MultiMeshInstance3D
var _spark_positions: Array[Vector3] = []
var _spark_velocities: Array[Vector3] = []
var _spark_sizes: Array[float] = []
var _spark_lifetimes: Array[float] = []
var _spark_color: Color = Color.WHITE
var _flash_mesh: MeshInstance3D
var _flash_mat: StandardMaterial3D

# Shockwave Ring state
var _ring_mesh: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _secondary_ring_mesh: MeshInstance3D
var _secondary_ring_mat: StandardMaterial3D
var _start_radius: float = 0.28
var _end_radius: float = 2.0
var _ground_aligned: bool = false
var _ring_base_alpha: float = 0.94


static func get_shockwave_ring_texture() -> ImageTexture:
	if _ring_tex != null:
		return _ring_tex
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var half := float(sz - 1) * 0.5
	for py in range(sz):
		for px in range(sz):
			var nx := (float(px) - half) / half
			var ny := (float(py) - half) / half
			var r := sqrt(nx * nx + ny * ny)
			# Razor-thin crisp outer ring (0.86..0.96) + faint hairline inner echo (0.72..0.76)
			var main_band := 0.0
			if r >= 0.86 and r <= 0.96:
				var d := absf(r - 0.91) / 0.05
				main_band = clampf(1.0 - d * d, 0.0, 1.0)
			var inner_echo := 0.0
			if r >= 0.72 and r <= 0.76:
				var d2 := absf(r - 0.74) / 0.02
				inner_echo = clampf(1.0 - d2 * d2, 0.0, 1.0) * 0.30
			var a := maxf(main_band, inner_echo)
			if a <= 0.02:
				continue
			# Subtle bright white-tinted core along exact ring ridge
			var bright := smoothstep(0.55, 0.95, main_band)
			var shade := lerpf(0.88, 1.0, bright)
			img.set_pixel(px, py, Color(shade, shade, shade, a))
	_ring_tex = ImageTexture.create_from_image(img)
	return _ring_tex


static func get_impact_star_texture() -> ImageTexture:
	if _spark_flash_tex != null:
		return _spark_flash_tex
	var sz := 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var half := float(sz - 1) * 0.5
	for py in range(sz):
		for px in range(sz):
			var ax := absf((float(px) - half) / half)
			var ay := absf((float(py) - half) / half)
			# Sharp 4-point pixel diamond starburst
			var cross := clampf(1.0 - minf(ax * 5.2 + ay * 0.85, ay * 5.2 + ax * 0.85), 0.0, 1.0)
			var core := clampf(1.0 - (ax + ay) * 2.2, 0.0, 1.0)
			var a := clampf(maxf(cross, core), 0.0, 1.0)
			if a > 0.08:
				img.set_pixel(px, py, Color(1.0, 1.0, 1.0, a))
	_spark_flash_tex = ImageTexture.create_from_image(img)
	return _spark_flash_tex


static func spawn_impact_sparks(
	host: Node,
	world_pos: Vector3,
	hit_dir: Vector3 = Vector3.RIGHT,
	tint: Color = Color("#ffd25a"),
	count: int = 14,
	speed_scale: float = 1.0
) -> CombatImpactVFX:
	if host == null or not is_instance_valid(host):
		return null
	var vfx := CombatImpactVFX.new()
	vfx.name = "CombatImpactSparks"
	vfx.vfx_kind = "sparks"
	vfx._spark_color = tint
	vfx._duration = clampf(0.26 * maxf(0.85, speed_scale), 0.22, 0.38)
	host.add_child(vfx)
	vfx.global_position = world_pos
	vfx._init_sparks(hit_dir, clampi(count, 4, 32), speed_scale)
	return vfx


static func spawn_shockwave_ring(
	host: Node,
	world_pos: Vector3,
	style: String = "parry_gold",
	max_radius: float = 2.15,
	duration: float = 0.22
) -> CombatImpactVFX:
	if host == null or not is_instance_valid(host):
		return null
	var vfx := CombatImpactVFX.new()
	vfx.name = "CombatShockwave_%s" % style
	vfx.vfx_kind = "ring_%s" % style
	vfx._duration = maxf(0.14, duration)
	vfx._end_radius = maxf(0.8, max_radius)
	host.add_child(vfx)
	vfx.global_position = world_pos
	vfx._init_ring(style)
	return vfx


func _ready() -> void:
	add_to_group("combat_vfx")
	add_to_group("combat_impact_vfx")
	_last_wall_usec = Time.get_ticks_usec()


func _init_sparks(hit_dir: Vector3, count: int, speed_scale: float) -> void:
	var base_dir := hit_dir
	if base_dir.length_squared() < 0.001:
		base_dir = Vector3.RIGHT
	base_dir = base_dir.normalized()

	if DisplayServer.get_name() != "headless":
		var quad := QuadMesh.new()
		quad.size = Vector2(0.082, 0.082)

		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.vertex_color_use_as_albedo = true
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		quad.material = mat

		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = quad
		mm.instance_count = count

		_multi_mesh_inst = MultiMeshInstance3D.new()
		_multi_mesh_inst.name = "PixelSparksMultiMesh"
		_multi_mesh_inst.multimesh = mm
		_multi_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_multi_mesh_inst)

	_spark_positions.clear()
	_spark_velocities.clear()
	_spark_sizes.clear()
	_spark_lifetimes.clear()

	for i in range(count):
		var spread_angle := randf_range(-0.92, 0.92)
		var elev := randf_range(-0.22, 0.78)
		var vx := base_dir.x * cos(spread_angle) - base_dir.y * sin(spread_angle)
		var vy := base_dir.x * sin(spread_angle) + base_dir.y * cos(spread_angle) + elev
		var vz := randf_range(-0.35, 0.35)
		var vel_dir := Vector3(vx, vy, vz).normalized()
		var spd := randf_range(3.6, 8.8) * speed_scale
		_spark_positions.append(Vector3(randf_range(-0.08, 0.08), randf_range(-0.08, 0.08), randf_range(-0.04, 0.08)))
		_spark_velocities.append(vel_dir * spd)
		_spark_sizes.append(randf_range(0.75, 1.42))
		_spark_lifetimes.append(randf_range(0.68, 1.0) * _duration)

	# Sharp, compact pixel starburst contact flash (zero bloom blowout!)
	_flash_mesh = MeshInstance3D.new()
	_flash_mesh.name = "ContactStarFlash"
	var fquad := QuadMesh.new()
	fquad.size = Vector2(0.58 * clampf(speed_scale, 0.85, 1.35), 0.58 * clampf(speed_scale, 0.85, 1.35))
	_flash_mesh.mesh = fquad
	_flash_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_flash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_flash_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_flash_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_flash_mat.albedo_texture = get_impact_star_texture()
	var flash_col := _spark_color.lerp(Color.WHITE, 0.45)
	_flash_mat.albedo_color = Color(flash_col.r, flash_col.g, flash_col.b, 0.92)
	_flash_mesh.material_override = _flash_mat
	_flash_mesh.position = Vector3(0.0, 0.0, 0.14)
	add_child(_flash_mesh)

	_update_sparks(0.0)


func _init_ring(style: String) -> void:
	var ring_col := PARRY_GOLD_COLOR
	_ground_aligned = false
	_start_radius = 0.28
	_ring_base_alpha = 0.94

	if style == "crimson_slam":
		ring_col = CRIMSON_SLAM_COLOR
		_ground_aligned = true
		_start_radius = 0.42
		_ring_base_alpha = 0.92
	elif style == "finisher_burst":
		ring_col = PARRY_GOLD_COLOR
		_ground_aligned = false
		_start_radius = 0.34
		_ring_base_alpha = 0.96

	var ring_tex := get_shockwave_ring_texture()

	_ring_mesh = MeshInstance3D.new()
	_ring_mesh.name = "PrimaryShockwaveRing"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	if _ground_aligned:
		quad.orientation = PlaneMesh.FACE_Y
	_ring_mesh.mesh = quad
	_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_ring_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_ring_mat.albedo_texture = ring_tex
	_ring_mat.albedo_color = Color(ring_col.r, ring_col.g, ring_col.b, _ring_base_alpha)
	_ring_mesh.material_override = _ring_mat
	if _ground_aligned:
		_ring_mesh.position = Vector3(0.0, 0.09, 0.0)
	else:
		_ring_mesh.position = Vector3(0.0, 0.0, 0.16)
	add_child(_ring_mesh)

	# Secondary thin torus rim for 3D depth presence on ground slams or parry bursts (zero bloom!)
	_secondary_ring_mesh = MeshInstance3D.new()
	_secondary_ring_mesh.name = "RazorRingRim"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.93
	torus.outer_radius = 0.97
	torus.rings = 24
	torus.ring_segments = 6
	_secondary_ring_mesh.mesh = torus
	_secondary_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var sec_col := Color("#fff0b3") if style == "parry_gold" else (Color("#ff8a98") if style == "crimson_slam" else CYAN_SPARK_COLOR)
	_secondary_ring_mat = StandardMaterial3D.new()
	_secondary_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_secondary_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_secondary_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_secondary_ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_secondary_ring_mat.albedo_color = Color(sec_col.r, sec_col.g, sec_col.b, _ring_base_alpha * 0.72)
	_secondary_ring_mesh.material_override = _secondary_ring_mat
	if _ground_aligned:
		_secondary_ring_mesh.position = Vector3(0.0, 0.11, 0.0)
	else:
		_secondary_ring_mesh.rotation_degrees.x = 90.0
		_secondary_ring_mesh.position = Vector3(0.0, 0.0, 0.18)
	add_child(_secondary_ring_mesh)

	_update_ring(0.0)


func _process(_delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	var real_dt := clampf(float(now_usec - _last_wall_usec) / 1000000.0, 0.0, 0.05)
	_last_wall_usec = now_usec

	_elapsed += real_dt
	var t := clampf(_elapsed / maxf(0.01, _duration), 0.0, 1.0)
	if vfx_kind == "sparks":
		_update_sparks(real_dt)
	else:
		_update_ring(t)

	if _elapsed >= _duration:
		queue_free()


func _update_sparks(real_dt: float) -> void:
	if _flash_mesh != null and _flash_mat != null:
		var flash_t := clampf(_elapsed / 0.075, 0.0, 1.0)
		var f_sc := lerpf(0.65, 1.25, flash_t)
		_flash_mesh.scale = Vector3(f_sc, f_sc, 1.0)
		_flash_mat.albedo_color.a = 0.92 * (1.0 - flash_t * flash_t)
		_flash_mesh.visible = flash_t < 1.0

	if _multi_mesh_inst == null or _multi_mesh_inst.multimesh == null:
		return
	var mm := _multi_mesh_inst.multimesh
	var count := _spark_positions.size()
	var drag := exp(-4.8 * real_dt)
	for i in range(count):
		var vel: Vector3 = _spark_velocities[i]
		vel.y -= 11.5 * real_dt
		vel *= drag
		_spark_velocities[i] = vel
		var pos: Vector3 = _spark_positions[i] + vel * real_dt
		_spark_positions[i] = pos

		var life := maxf(0.05, _spark_lifetimes[i])
		var pt := clampf(_elapsed / life, 0.0, 1.0)
		var sc := _spark_sizes[i] * maxf(0.01, 1.0 - pt * 0.85)
		var xform := Transform3D(Basis.from_scale(Vector3(sc, sc, sc)), pos)
		mm.set_instance_transform(i, xform)

		var bright_mix := clampf(1.0 - pt * 1.4, 0.0, 1.0) * 0.40
		var col := _spark_color.lerp(Color.WHITE, bright_mix)
		col.a = clampf(1.0 - pt * pt, 0.0, 1.0)
		mm.set_instance_color(i, col)


func _update_ring(t: float) -> void:
	var ease_out := 1.0 - pow(1.0 - t, 2.8)
	var cur_r := lerpf(_start_radius, _end_radius, ease_out)
	var alpha_curve := clampf(1.0 - pow(t, 1.65), 0.0, 1.0)

	if _ring_mesh != null:
		if _ground_aligned:
			_ring_mesh.scale = Vector3(cur_r, 1.0, cur_r)
		else:
			_ring_mesh.scale = Vector3(cur_r, cur_r, 1.0)
	if _ring_mat != null:
		_ring_mat.albedo_color.a = _ring_base_alpha * alpha_curve

	if _secondary_ring_mesh != null:
		var sec_r := cur_r * 0.86
		if _ground_aligned:
			_secondary_ring_mesh.scale = Vector3(sec_r, 0.25, sec_r)
		else:
			_secondary_ring_mesh.scale = Vector3(sec_r, 0.28, sec_r)
	if _secondary_ring_mat != null:
		_secondary_ring_mat.albedo_color.a = _ring_base_alpha * 0.72 * alpha_curve * alpha_curve
