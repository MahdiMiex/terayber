class_name VfxFactory
extends RefCounted

## Procedural Soft Volumetric Smoke, Steam, Sparks & Dust VFX Factory for SECTOR ZERO.
## Eliminates blocky/cubic particles by generating a crisp 64x64 soft radial wispy cloud
## ImageTexture (0.0 alpha at edges) mapped onto billboarded QuadMeshes with smooth alpha
## fade-in / fade-out and upward expansion.

const SMOKE_PNG_PATH: String = "res://assets/sprites/vfx/soft_smoke_64.png"

static var _smoke_tex: ImageTexture
static var _spark_tex: ImageTexture
static var _smoke_mats: Dictionary = {}
static var _spark_mat: StandardMaterial3D


static func get_soft_smoke_texture() -> ImageTexture:
	if _smoke_tex != null:
		return _smoke_tex
	if ResourceLoader.exists(SMOKE_PNG_PATH):
		var res := ResourceLoader.load(SMOKE_PNG_PATH)
		if res is Texture2D:
			var loaded := (res as Texture2D).get_image()
			if loaded != null and not loaded.is_empty():
				if loaded.is_compressed():
					loaded.decompress()
				if loaded.get_width() == 64 and loaded.get_height() == 64:
					_smoke_tex = ImageTexture.create_from_image(loaded)
					return _smoke_tex
	var img := generate_soft_smoke_image(64)
	_smoke_tex = ImageTexture.create_from_image(img)
	return _smoke_tex


static func get_soft_spark_texture() -> ImageTexture:
	if _spark_tex != null:
		return _spark_tex
	var sz := 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var nx := (float(x) - half) / half
			var ny := (float(y) - half) / half
			var r := sqrt(nx * nx + ny * ny)
			var a := pow(clampf(1.0 - smoothstep(0.0, 0.92, r), 0.0, 1.0), 2.0)
			if x == 0 or y == 0 or x == sz - 1 or y == sz - 1:
				a = 0.0
			img.set_pixel(x, y, Color(1.0, 0.92, 0.72, a))
	_spark_tex = ImageTexture.create_from_image(img)
	return _spark_tex


static func generate_soft_smoke_image(size_px: int = 64) -> Image:
	var img := Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	var half := float(size_px - 1) * 0.5
	for y in range(size_px):
		for x in range(size_px):
			var nx := (float(x) - half) / half
			var ny := (float(y) - half) / half
			var r := sqrt(nx * nx + ny * ny)
			if r >= 0.96 or x == 0 or y == 0 or x == size_px - 1 or y == size_px - 1:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.0))
				continue

			# Smooth radial envelope hitting strictly 0.0 at edges
			var radial := pow(clampf(1.0 - smoothstep(0.08, 0.93, r), 0.0, 1.0), 1.55)
			# Subtle multi-octave cloud wisp noise inside envelope
			var u := float(x) * 0.115
			var v := float(y) * 0.115
			var wisp := _fbm(Vector2(u + 2.3, v + 5.7)) * 0.65 + _fbm(Vector2(u * 2.1 - 1.7, v * 2.1 + 3.1)) * 0.35
			var lobe := _fbm(Vector2(nx * 2.4 + 4.1, ny * 2.4 + 1.9))
			var density := clampf(radial * (0.48 + 0.52 * wisp) * (0.72 + 0.35 * lobe), 0.0, 1.0)
			var shade := clampf(0.86 + 0.14 * wisp, 0.0, 1.0)
			img.set_pixel(x, y, Color(shade, shade, minf(1.0, shade + 0.03), density))
	return img


static func get_soft_smoke_material(tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key := tint.to_html(true)
	if _smoke_mats.has(key):
		return _smoke_mats[key] as StandardMaterial3D

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = get_soft_smoke_texture()
	mat.albedo_color = tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.roughness = 1.0
	_smoke_mats[key] = mat
	return mat


static func get_soft_spark_material() -> StandardMaterial3D:
	if _spark_mat != null:
		return _spark_mat
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = get_soft_spark_texture()
	mat.albedo_color = Color(1.0, 0.72, 0.36, 1.0)
	mat.emission_enabled = true
	mat.emission = Color("#ff8a36")
	mat.emission_energy_multiplier = 2.1
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_spark_mat = mat
	return mat


static func create_steam_particles(kind: String = "sewer_grate") -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = "SoftSteam_%s" % kind
	particles.add_to_group("soft_steam_vfx")
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-3.0, -1.0, -3.0), Vector3(6.0, 8.0, 6.0))
	var is_headless := (DisplayServer.get_name() == "headless")
	particles.emitting = not is_headless
	particles.visible = not is_headless

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.angle_min = -180.0
	proc.angle_max = 180.0
	proc.angular_velocity_min = -20.0
	proc.angular_velocity_max = 20.0

	var quad := QuadMesh.new()
	var peak_col := Color(0.72, 0.83, 0.92, 0.24)
	var mid_col := Color(0.66, 0.78, 0.88, 0.15)
	var start_scale := 0.48
	var end_scale := 1.85

	match kind:
		"noodle_steam":
			particles.amount = 14
			particles.lifetime = 2.05
			particles.preprocess = 1.2
			quad.size = Vector2(0.58, 0.58)
			proc.emission_box_extents = Vector3(0.32, 0.04, 0.14)
			proc.direction = Vector3(0.06, 1.0, 0.0)
			proc.spread = 14.0
			proc.initial_velocity_min = 0.42
			proc.initial_velocity_max = 0.78
			proc.gravity = Vector3(0.10, 0.14, 0.0)
			proc.damping_min = 0.25
			proc.damping_max = 0.40
			peak_col = Color(1.0, 0.90, 0.74, 0.22)
			mid_col = Color(0.95, 0.84, 0.68, 0.14)
			start_scale = 0.42
			end_scale = 1.55
		"fire_smoke":
			particles.amount = 16
			particles.lifetime = 2.5
			particles.preprocess = 1.5
			quad.size = Vector2(0.78, 0.78)
			proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			proc.emission_sphere_radius = 0.20
			proc.direction = Vector3(-0.08, 1.0, 0.0)
			proc.spread = 18.0
			proc.initial_velocity_min = 0.52
			proc.initial_velocity_max = 0.95
			proc.gravity = Vector3(-0.10, 0.18, 0.0)
			proc.damping_min = 0.25
			proc.damping_max = 0.45
			peak_col = Color(0.55, 0.44, 0.36, 0.24)
			mid_col = Color(0.34, 0.34, 0.38, 0.16)
			start_scale = 0.45
			end_scale = 1.95
		_:
			# sewer_grate / alley_vent
			particles.amount = 18
			particles.lifetime = 2.65
			particles.preprocess = 1.6
			quad.size = Vector2(0.92, 0.92)
			proc.emission_box_extents = Vector3(0.28, 0.04, 0.18)
			proc.direction = Vector3(-0.08, 1.0, 0.0)
			proc.spread = 16.0
			proc.initial_velocity_min = 0.50
			proc.initial_velocity_max = 0.92
			proc.gravity = Vector3(-0.12, 0.18, 0.0)
			proc.damping_min = 0.22
			proc.damping_max = 0.38

	proc.scale_min = 0.82
	proc.scale_max = 1.18
	proc.scale_curve = _build_scale_curve(start_scale, end_scale)
	proc.color_ramp = _build_alpha_gradient(peak_col, mid_col)

	quad.material = get_soft_smoke_material(Color.WHITE)
	particles.process_material = proc
	particles.draw_pass_1 = quad
	return particles


static func create_fire_embers_particles() -> GPUParticles3D:
	var sparks := GPUParticles3D.new()
	sparks.name = "FireEmbers"
	sparks.add_to_group("soft_steam_vfx")
	sparks.amount = 22
	sparks.lifetime = 0.90
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.visibility_aabb = AABB(Vector3(-2.0, -1.0, -2.0), Vector3(4.0, 5.0, 4.0))
	var is_headless := (DisplayServer.get_name() == "headless")
	sparks.emitting = not is_headless
	sparks.visible = not is_headless

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	proc.emission_sphere_radius = 0.22
	proc.direction = Vector3(0.0, 1.0, 0.0)
	proc.spread = 22.0
	proc.initial_velocity_min = 1.1
	proc.initial_velocity_max = 2.3
	proc.gravity = Vector3(-0.25, 0.4, 0.0)
	proc.scale_min = 0.65
	proc.scale_max = 1.25
	proc.color_ramp = _build_alpha_gradient(Color(1.0, 0.82, 0.42, 0.95), Color(1.0, 0.46, 0.16, 0.65))

	var sp_quad := QuadMesh.new()
	sp_quad.size = Vector2(0.085, 0.085)
	sp_quad.material = get_soft_spark_material()
	sparks.process_material = proc
	sparks.draw_pass_1 = sp_quad
	return sparks


static func create_foot_dust_quad() -> QuadMesh:
	var qm := QuadMesh.new()
	qm.size = Vector2(0.28, 0.28)
	qm.material = get_soft_smoke_material(Color(0.68, 0.78, 0.88, 0.42))
	return qm


static func _build_scale_curve(start_val: float, end_val: float) -> CurveTexture:
	var c := Curve.new()
	c.min_value = 0.0
	c.max_value = maxf(2.0, end_val + 0.2)
	c.add_point(Vector2(0.0, start_val))
	c.add_point(Vector2(0.35, lerpf(start_val, end_val, 0.45)))
	c.add_point(Vector2(1.0, end_val))
	var ct := CurveTexture.new()
	ct.curve = c
	return ct


static func _build_alpha_gradient(peak_col: Color, mid_col: Color) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.22, 0.62, 1.0])
	g.colors = PackedColorArray([
		Color(peak_col.r, peak_col.g, peak_col.b, 0.0),
		peak_col,
		mid_col,
		Color(mid_col.r, mid_col.g, mid_col.b, 0.0),
	])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	return gt


static func _hash12(p: Vector2) -> float:
	var d := p.x * 127.1 + p.y * 311.7
	return fposmod(sin(d) * 43758.5453123, 1.0)


static func _vnoise(p: Vector2) -> float:
	var i := p.floor()
	var f := p - i
	var u := f * f * (Vector2.ONE * 3.0 - 2.0 * f)
	var a := _hash12(i)
	var b := _hash12(i + Vector2(1.0, 0.0))
	var c := _hash12(i + Vector2(0.0, 1.0))
	var d := _hash12(i + Vector2(1.0, 1.0))
	return lerpf(lerpf(a, b, u.x), lerpf(c, d, u.x), u.y)


static func _fbm(p: Vector2) -> float:
	var v := 0.0
	var amp := 0.5
	var pos := p
	for _i in range(3):
		v += amp * _vnoise(pos)
		pos *= 2.05
		amp *= 0.5
	return v
