shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Triplanar world-space procedural weathered architecture shader (concrete panels, brick, metal, sewer concrete).
// Features panel seams, tie-rod holes/rivets, rain grime streaks, ground wetness darkening (Y < 1.2),
// organic surface roughness (0.55..0.85), micro-bump NORMAL_MAP, and optional distant atmospheric haze.

uniform int surface_style : hint_range(0, 3) = 0; // 0=concrete, 1=brick, 2=ribbed metal, 3=sewer concrete
uniform vec4 base_color_a : source_color = vec4(0.149, 0.180, 0.224, 1.0);
uniform vec4 base_color_b : source_color = vec4(0.106, 0.129, 0.165, 1.0);
uniform vec4 seam_color : source_color = vec4(0.055, 0.067, 0.090, 1.0);
uniform vec4 grime_color : source_color = vec4(0.039, 0.047, 0.063, 1.0);

uniform vec2 panel_scale = vec2(1.8, 1.4);
uniform float roughness_min : hint_range(0.15, 0.95) = 0.55;
uniform float roughness_max : hint_range(0.20, 1.00) = 0.85;
uniform float metallic_amount : hint_range(0.0, 0.95) = 0.10;
uniform float wetness_floor_y = 0.0;
uniform float wetness_height : hint_range(0.0, 3.0) = 1.20;
uniform float enable_ground_wetness : hint_range(0.0, 1.0) = 1.0;
uniform float bump_strength : hint_range(0.0, 2.0) = 0.38;

// Optional twilight atmospheric distance haze for midground/skyline buildings
uniform float enable_distance_haze : hint_range(0.0, 1.0) = 0.0;
uniform vec4 haze_color : source_color = vec4(0.086, 0.157, 0.235, 1.0); // #16283c
uniform float haze_near_z = -16.0;
uniform float haze_far_z = -58.0;
uniform float haze_max_amount : hint_range(0.0, 0.95) = 0.60;
uniform float ambient_lift_energy : hint_range(0.0, 0.5) = 0.0;
uniform float mobile_fast_shader : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise_lut : filter_linear_mipmap, repeat_enable;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p *= 2.07;
		a *= 0.5;
	}
	return v;
}

vec4 eval_wall_plane(vec2 uv, out float out_height) {
	// Smooth continuous architectural mineral grain (no discontinuous step hash static noise)
	float grain = vnoise(uv * 5.2) * 0.65 + vnoise(uv * 10.5) * 0.35;
	float macro = fbm(uv * 0.48);

	float seam = 0.0;
	float cell_tint = 0.5;
	float relief = grain * 0.14;

	if (surface_style == 1) {
		// Running-bond brick masonry (sharpened mortar relief & brick tone variation)
		vec2 b_uv = vec2(uv.x / 0.44, uv.y / 0.17);
		float row = floor(b_uv.y);
		b_uv.x += mod(row, 2.0) * 0.5;
		vec2 f = fract(b_uv);
		vec2 id = floor(b_uv);
		cell_tint = hash12(id);
		float mx = 1.0 - smoothstep(0.0, 0.06, min(f.x, 1.0 - f.x));
		float my = 1.0 - smoothstep(0.0, 0.11, min(f.y, 1.0 - f.y));
		seam = clamp(max(mx, my), 0.0, 1.0);
		relief += (1.0 - seam) * 0.44 + cell_tint * 0.15;
	} else if (surface_style == 2) {
		// Corrugated / riveted industrial steel panels
		vec2 p_uv = uv / vec2(1.35, 1.65);
		vec2 f = fract(p_uv);
		vec2 id = floor(p_uv);
		cell_tint = hash12(id);
		float sx = 1.0 - smoothstep(0.0, 0.032, min(f.x, 1.0 - f.x));
		float sy = 1.0 - smoothstep(0.0, 0.028, min(f.y, 1.0 - f.y));
		seam = clamp(max(sx, sy), 0.0, 1.0);
		float rib = sin(uv.x * 26.0) * 0.5 + 0.5;
		float rivet_x = step(abs(f.x - 0.06), 0.018) + step(abs(f.x - 0.94), 0.018);
		float rivet_y = step(abs(fract(f.y * 4.0) - 0.5), 0.08);
		float rivets = clamp(rivet_x * rivet_y, 0.0, 1.0);
		relief += rib * 0.32 - seam * 0.45 + rivets * 0.25;
	} else {
		// Brutalist concrete / sewer cast slabs with tie-rod recesses
		vec2 p_uv = uv / panel_scale;
		vec2 f = fract(p_uv);
		vec2 id = floor(p_uv);
		cell_tint = hash12(id);
		float sx = 1.0 - smoothstep(0.0, 0.028, min(f.x, 1.0 - f.x));
		float sy = 1.0 - smoothstep(0.0, 0.032, min(f.y, 1.0 - f.y));
		seam = clamp(max(sx, sy), 0.0, 1.0);
		vec2 corner = abs(f - 0.5);
		float bolt_d = length(corner - vec2(0.39, 0.37));
		float tie_hole = 1.0 - smoothstep(0.014, 0.030, bolt_d);
		seam = clamp(seam + tie_hole * 0.82, 0.0, 1.0);
		relief -= seam * 0.56;
	}

	// Vertical rain / soot grime streaks running downward along Y
	float streak_x = vnoise(vec2(uv.x * 3.6, uv.y * 0.16));
	float streak_fine = vnoise(vec2(uv.x * 10.5, uv.y * 0.32));
	float grime = smoothstep(0.40, 0.72, streak_x * 0.65 + streak_fine * 0.35);

	out_height = relief;
	return vec4(cell_tint, seam, grime, macro * 0.6 + grain * 0.4);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n_abs = abs(v_world_normal);
	float cell_tint;
	float seam;
	float grime;
	float wear;
	float wet_jitter;
	vec3 final_normal_map;

	if (mobile_fast_shader > 0.5) {
		// Mobile fast path: dominant-axis single-plane UV + 2 seamless Noise LUT lookups
		// replaces 5x eval_wall_plane (140x hash12) + wetness FBM (12x hash12)!
		vec2 uv;
		if (n_abs.z >= n_abs.x && n_abs.z >= n_abs.y) {
			uv = v_world_pos.xy;
		} else if (n_abs.x >= n_abs.y) {
			uv = v_world_pos.zy;
		} else {
			uv = v_world_pos.xz;
		}

		vec4 lut_wall = texture(noise_lut, uv * 0.085);
		vec4 lut_streak = texture(noise_lut, vec2(uv.x * 0.36, uv.y * 0.024));
		float grain = mix(0.20, 0.80, lut_wall.b);
		float macro = mix(0.20, 0.80, lut_wall.r);

		seam = 0.0;
		cell_tint = 0.5;
		float relief = grain * 0.14;

		if (surface_style == 1) {
			vec2 b_uv = vec2(uv.x / 0.44, uv.y / 0.17);
			float row = floor(b_uv.y);
			b_uv.x += mod(row, 2.0) * 0.5;
			vec2 f = fract(b_uv);
			vec2 id = floor(b_uv);
			cell_tint = hash12(id);
			float mx = 1.0 - smoothstep(0.0, 0.06, min(f.x, 1.0 - f.x));
			float my = 1.0 - smoothstep(0.0, 0.11, min(f.y, 1.0 - f.y));
			seam = clamp(max(mx, my), 0.0, 1.0);
			relief += (1.0 - seam) * 0.44 + cell_tint * 0.15;
		} else if (surface_style == 2) {
			vec2 p_uv = uv / vec2(1.35, 1.65);
			vec2 f = fract(p_uv);
			vec2 id = floor(p_uv);
			cell_tint = hash12(id);
			float sx = 1.0 - smoothstep(0.0, 0.032, min(f.x, 1.0 - f.x));
			float sy = 1.0 - smoothstep(0.0, 0.028, min(f.y, 1.0 - f.y));
			seam = clamp(max(sx, sy), 0.0, 1.0);
			float rib = sin(uv.x * 26.0) * 0.5 + 0.5;
			float rivet_x = step(abs(f.x - 0.06), 0.018) + step(abs(f.x - 0.94), 0.018);
			float rivet_y = step(abs(fract(f.y * 4.0) - 0.5), 0.08);
			float rivets = clamp(rivet_x * rivet_y, 0.0, 1.0);
			relief += rib * 0.32 - seam * 0.45 + rivets * 0.25;
		} else {
			vec2 p_uv = uv / panel_scale;
			vec2 f = fract(p_uv);
			vec2 id = floor(p_uv);
			cell_tint = hash12(id);
			float sx = 1.0 - smoothstep(0.0, 0.028, min(f.x, 1.0 - f.x));
			float sy = 1.0 - smoothstep(0.0, 0.032, min(f.y, 1.0 - f.y));
			seam = clamp(max(sx, sy), 0.0, 1.0);
			vec2 corner = abs(f - 0.5);
			float bolt_d = length(corner - vec2(0.39, 0.37));
			float tie_hole = 1.0 - smoothstep(0.014, 0.030, bolt_d);
			seam = clamp(seam + tie_hole * 0.82, 0.0, 1.0);
			relief -= seam * 0.56;
		}

		float streak_val = mix(0.20, 0.82, lut_streak.r * 0.65 + lut_streak.b * 0.35);
		grime = smoothstep(0.40, 0.72, streak_val);
		wear = macro * 0.6 + grain * 0.4;
		wet_jitter = (mix(0.20, 0.80, lut_wall.g) - 0.5) * 0.45;

		float d_rx = clamp(dFdx(relief) * 3.8 * bump_strength, -0.38, 0.38);
		float d_ry = clamp(dFdy(relief) * 3.8 * bump_strength, -0.38, 0.38);
		final_normal_map = vec3(clamp(-d_rx + 0.5, 0.10, 0.90), clamp(-d_ry + 0.5, 0.10, 0.90), 1.0);
	} else {
		// Desktop PC exact original triplanar + finite-difference bump path (100% parity)
		vec3 weights = pow(max(n_abs, vec3(0.001)), vec3(4.0));
		weights /= (weights.x + weights.y + weights.z);

		vec2 uv_xy = v_world_pos.xy;
		vec2 uv_zy = v_world_pos.zy;
		vec2 uv_xz = v_world_pos.xz;

		float h_xy = 0.0;
		float h_zy = 0.0;
		float h_xz = 0.0;
		vec4 d_xy = eval_wall_plane(uv_xy, h_xy);
		vec4 d_zy = eval_wall_plane(uv_zy, h_zy);
		vec4 d_xz = eval_wall_plane(uv_xz, h_xz);

		vec4 blended = d_xy * weights.z + d_zy * weights.x + d_xz * weights.y;
		cell_tint = blended.x;
		seam = blended.y;
		grime = blended.z;
		wear = blended.w;

		// Local finite-difference bump for dominant axis
		float eps = 0.025;
		float h_u = 0.0;
		float h_v = 0.0;
		vec3 world_grad = vec3(0.0);
		if (weights.z >= weights.x && weights.z >= weights.y) {
			eval_wall_plane(uv_xy + vec2(eps, 0.0), h_u);
			eval_wall_plane(uv_xy + vec2(0.0, eps), h_v);
			world_grad = vec3((h_u - h_xy) / eps, (h_v - h_xy) / eps, 0.0);
		} else if (weights.x >= weights.y) {
			eval_wall_plane(uv_zy + vec2(eps, 0.0), h_u);
			eval_wall_plane(uv_zy + vec2(0.0, eps), h_v);
			world_grad = vec3(0.0, (h_v - h_zy) / eps, (h_u - h_zy) / eps);
		} else {
			eval_wall_plane(uv_xz + vec2(eps, 0.0), h_u);
			eval_wall_plane(uv_xz + vec2(0.0, eps), h_v);
			world_grad = vec3((h_u - h_xz) / eps, 0.0, (h_v - h_xz) / eps);
		}

		wet_jitter = (fbm(v_world_pos.xz * 0.75 + vec2(v_world_pos.y, 0.0)) - 0.5) * 0.45;
		world_grad = clamp(world_grad, vec3(-0.75), vec3(0.75));
		vec3 view_grad = (VIEW_MATRIX * vec4(world_grad * bump_strength, 0.0)).xyz;
		float nx = dot(view_grad, normalize(TANGENT + vec3(1e-5, 0.0, 0.0)));
		float ny = dot(view_grad, normalize(BINORMAL + vec3(0.0, 1e-5, 0.0)));
		final_normal_map = vec3(clamp(-nx * 0.24 + 0.5, 0.10, 0.90), clamp(-ny * 0.24 + 0.5, 0.10, 0.90), 1.0);
	}

	vec3 col = mix(base_color_a.rgb, base_color_b.rgb, clamp(cell_tint * 0.58 + wear * 0.42, 0.0, 1.0));
	col = mix(col, seam_color.rgb, clamp(seam * 0.90, 0.0, 1.0));
	col = mix(col, grime_color.rgb, clamp(grime * 0.62, 0.0, 1.0));

	// Ground-level moisture & splash darkening near Y < wetness_floor_y + 1.2
	float rel_y = v_world_pos.y - wetness_floor_y;
	float wet_band = (1.0 - smoothstep(0.08, wetness_height + wet_jitter, rel_y))
		* step(-0.35, rel_y)
		* enable_ground_wetness;
	col = mix(col, col * 0.54, clamp(wet_band * 0.85, 0.0, 1.0));

	float base_rough = mix(roughness_min, roughness_max, clamp(wear * 0.65 + grime * 0.35, 0.0, 1.0));
	float final_rough = mix(base_rough, max(0.32, roughness_min * 0.62), clamp(wet_band * 0.75, 0.0, 1.0));

	vec3 final_emit = vec3(0.0);
	if (enable_distance_haze > 0.01) {
		float haze_t = clamp((haze_near_z - v_world_pos.z) / max(1.0, haze_near_z - haze_far_z), 0.0, 1.0);
		float haze_amt = haze_t * haze_max_amount * enable_distance_haze;
		float height_grad = clamp((v_world_pos.y + 2.0) / 38.0, 0.0, 1.0);
		col = mix(col, haze_color.rgb * 0.90, haze_amt);
		final_emit += mix(col * ambient_lift_energy, haze_color.rgb * (ambient_lift_energy * 1.45), haze_t * 0.78 + (1.0 - height_grad) * 0.22);
	}

	ALBEDO = col;
	EMISSION = final_emit;
	ROUGHNESS = final_rough;
	METALLIC = metallic_amount * (1.0 - grime * 0.45);
	SPECULAR = mix(0.45, 0.72, wet_band);
	NORMAL_MAP = final_normal_map;
	NORMAL_MAP_DEPTH = 1.0;
}
