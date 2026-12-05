shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Triplanar world-space procedural weathered architecture shader supporting 5 natural urban materials:
//   0 = Weathered poured concrete panels with expansion joints & rust streaks
//   1 = Aged dark brick (low-frequency organic weathering & natural mortar seams, zero TV-static)
//   2 = Corrugated dark galvanized steel siding with rivets & weathering
//   3 = Glossy wet ceramic subway / Chinatown market tiles (jade/cream/slate)
//   4 = Painted plaster facades with grime, weathered street posters & flaking paint under awnings

uniform int surface_style : hint_range(0, 4) = 0;
uniform vec4 base_color_a : source_color = vec4(0.24, 0.28, 0.33, 1.0);
uniform vec4 base_color_b : source_color = vec4(0.16, 0.20, 0.24, 1.0);
uniform vec4 seam_color : source_color = vec4(0.06, 0.08, 0.11, 1.0);
uniform vec4 grime_color : source_color = vec4(0.04, 0.05, 0.07, 1.0);
uniform vec4 rust_color : source_color = vec4(0.28, 0.14, 0.08, 1.0);
uniform vec4 undercoat_color : source_color = vec4(0.14, 0.13, 0.14, 1.0);

uniform vec2 panel_scale = vec2(2.10, 1.55);
uniform float roughness_min : hint_range(0.10, 0.95) = 0.56;
uniform float roughness_max : hint_range(0.15, 1.00) = 0.84;
uniform float metallic_amount : hint_range(0.0, 0.95) = 0.10;
uniform float wetness_floor_y = 0.0;
uniform float wetness_height : hint_range(0.0, 3.0) = 1.45;
uniform float enable_ground_wetness : hint_range(0.0, 1.0) = 1.0;
uniform float bump_strength : hint_range(0.0, 2.0) = 0.48;
uniform float rust_strength : hint_range(0.0, 1.0) = 0.42;
uniform float poster_strength : hint_range(0.0, 1.0) = 0.65;

// Optional real PBR texture maps (e.g., Concrete034 Color, NormalGL, Roughness) via triplanar mapping
uniform float use_pbr_maps : hint_range(0.0, 1.0) = 0.0;
uniform float pbr_uv_scale : hint_range(0.05, 1.5) = 0.30;
uniform float pbr_tint_mix : hint_range(0.0, 1.0) = 0.45;
uniform sampler2D pbr_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pbr_roughness_tex : filter_linear_mipmap_anisotropic, repeat_enable;

// Optional embedded pixel-window grid & atmospheric twilight distance haze for 3D midground/skyline towers
uniform float enable_window_grid : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D window_grid_tex : filter_nearest, repeat_enable;
uniform sampler2D window_emit_tex : filter_nearest, repeat_enable;
uniform vec2 window_uv_scale = vec2(0.068, 0.058);
uniform float window_emission_energy : hint_range(0.0, 1.5) = 0.48;
uniform float enable_distance_haze : hint_range(0.0, 1.0) = 0.0;
uniform vec4 haze_color : source_color = vec4(0.094, 0.173, 0.259, 1.0); // #182c42
uniform float haze_near_z = -16.0;
uniform float haze_far_z = -56.0;
uniform float haze_max_amount : hint_range(0.0, 0.95) = 0.62;
uniform float ambient_lift_energy : hint_range(0.0, 0.5) = 0.0;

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
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = rot * p * 2.05;
		a *= 0.5;
	}
	return v;
}

vec4 eval_wall_plane(
	vec2 uv,
	bool is_vertical_face,
	out float out_height,
	out float out_rust,
	out float out_flake,
	out vec3 out_poster_col,
	out float out_poster_mask
) {
	// Smooth low-frequency architectural mineral & paint wash (zero speckled static grain)
	float smooth_grain = vnoise(uv * 1.9) * 0.65 + vnoise(uv * 3.8) * 0.35;
	float macro = fbm(uv * 0.38);

	float seam = 0.0;
	float cell_tint = 0.5;
	float relief = smooth_grain * 0.08;
	out_rust = 0.0;
	out_flake = 0.0;
	out_poster_col = vec3(0.0);
	out_poster_mask = 0.0;

	if (surface_style == 1) {
		// 1: Realistic damp brick with softer mortar contrast & smooth face tone
		vec2 b_uv = vec2(uv.x / 0.52, uv.y / 0.20);
		float row = floor(b_uv.y);
		b_uv.x += mod(row, 2.0) * 0.5;
		vec2 f = fract(b_uv);
		vec2 id = floor(b_uv);
		cell_tint = hash12(id) * 0.52 + macro * 0.48;
		float mx = 1.0 - smoothstep(0.0, 0.065, min(f.x, 1.0 - f.x));
		float my = 1.0 - smoothstep(0.0, 0.115, min(f.y, 1.0 - f.y));
		seam = clamp(max(mx, my), 0.0, 1.0) * 0.72;
		float brick_face_var = vnoise(uv * 1.2 + id * 0.23);
		relief = (1.0 - seam) * (0.28 + brick_face_var * 0.05) + cell_tint * 0.06;
	} else if (surface_style == 2) {
		// 2: Weathered metal shutters & galvanized steel panels
		vec2 p_uv = uv / vec2(1.65, 1.85);
		vec2 f = fract(p_uv);
		vec2 id = floor(p_uv);
		cell_tint = hash12(id) * 0.48 + vnoise(uv * 1.1) * 0.52;
		float sx = 1.0 - smoothstep(0.0, 0.032, min(f.x, 1.0 - f.x));
		float sy = 1.0 - smoothstep(0.0, 0.028, min(f.y, 1.0 - f.y));
		seam = clamp(max(sx, sy), 0.0, 1.0) * 0.85;
		float rib = sin(uv.x * 18.0) * 0.5 + 0.5;
		relief = rib * 0.24 - seam * 0.36 + smooth_grain * 0.05;
		float rust_noise = fbm(vec2(uv.x * 1.2, uv.y * 0.55));
		out_rust = smoothstep(0.58, 0.82, rust_noise + sy * 0.30) * rust_strength;
	} else if (surface_style == 3) {
		// 3: Clean glazed night-market ceramic tiles
		vec2 t_uv = vec2(uv.x / 0.42, uv.y / 0.21);
		float row = floor(t_uv.y);
		t_uv.x += mod(row, 2.0) * 0.5;
		vec2 f = fract(t_uv);
		vec2 id = floor(t_uv);
		cell_tint = hash12(id + vec2(5.2, 9.1)) * 0.65 + macro * 0.35;
		float gx = 1.0 - smoothstep(0.0, 0.048, min(f.x, 1.0 - f.x));
		float gy = 1.0 - smoothstep(0.0, 0.085, min(f.y, 1.0 - f.y));
		seam = clamp(max(gx, gy), 0.0, 1.0) * 0.82;
		float edge_d = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y) * 0.5);
		float bevel = smoothstep(0.02, 0.14, edge_d);
		relief = bevel * 0.22 - seam * 0.30;
	} else if (surface_style == 4) {
		// 4: Painted plaster facades with soft grime, subtle weathered patches, and posters
		float stucco = fbm(uv * 1.4);
		float peel_field = fbm(uv * 0.95 + vec2(4.2, 1.7));
		float under_awning_band = exp(-pow((uv.y - 2.6) / 0.95, 2.0)) * (is_vertical_face ? 1.0 : 0.0);
		out_flake = smoothstep(0.46, 0.78, peel_field + under_awning_band * 0.12);
		cell_tint = macro * 0.65 + stucco * 0.35;
		seam = 0.0;
		relief = stucco * 0.06 - out_flake * 0.02;

		if (is_vertical_face && poster_strength > 0.01 && uv.y > 0.65 && uv.y < 2.38) {
			vec2 pcell = floor(vec2(uv.x / 1.25, uv.y / 1.10));
			vec2 pf = fract(vec2(uv.x / 1.25, uv.y / 1.10));
			float has_poster = step(0.64, hash12(pcell + vec2(17.3, 3.1)));
			float px0 = 0.18 + 0.16 * hash12(pcell + vec2(1.1, 2.2));
			float py0 = 0.15 + 0.16 * hash12(pcell + vec2(4.7, 8.3));
			float pw = 0.36 + 0.16 * hash12(pcell + vec2(9.2, 1.4));
			float ph = 0.48 + 0.18 * hash12(pcell + vec2(6.5, 5.9));
			float tear = (vnoise(uv * 4.5) - 0.5) * 0.04;
			float inside_x = step(px0 + tear, pf.x) * step(pf.x, px0 + pw + tear);
			float inside_y = step(py0 + tear, pf.y) * step(pf.y, py0 + ph + tear);
			float pmask = has_poster * inside_x * inside_y * poster_strength;
			if (pmask > 0.01) {
				float pick = hash12(pcell + vec2(31.0, 12.0));
				vec3 pcol = (pick < 0.34)
					? vec3(0.46, 0.28, 0.22)
					: ((pick < 0.68) ? vec3(0.22, 0.34, 0.36) : vec3(0.42, 0.38, 0.30));
				float band = step(0.35, fract((pf.y - py0) * 5.0));
				pcol *= mix(0.80, 1.05, band);
				pcol *= (0.84 + 0.16 * vnoise(uv * 3.0));
				out_poster_col = pcol;
				out_poster_mask = pmask;
			}
		}
	} else {
		// 0: Larger architectural concrete panels with crisp bevel joints & subtle rust drips
		vec2 p_uv = uv / panel_scale;
		vec2 f = fract(p_uv);
		vec2 id = floor(p_uv);
		cell_tint = hash12(id) * 0.45 + macro * 0.55;
		float sx = 1.0 - smoothstep(0.0, 0.028, min(f.x, 1.0 - f.x));
		float sy = 1.0 - smoothstep(0.0, 0.032, min(f.y, 1.0 - f.y));
		seam = clamp(max(sx, sy), 0.0, 1.0);
		vec2 corner = abs(f - 0.5);
		float bolt_d = length(corner - vec2(0.40, 0.38));
		float tie_hole = 1.0 - smoothstep(0.014, 0.028, bolt_d);
		seam = clamp(seam + tie_hole * 0.72, 0.0, 1.0);
		relief -= seam * 0.42;

		float tie_streak_x = exp(-pow((corner.x - 0.40) / 0.035, 2.0));
		float streak_n = vnoise(vec2(uv.x * 3.2, uv.y * 0.32));
		float seam_rust = sy * smoothstep(0.48, 0.80, streak_n);
		out_rust = clamp((tie_streak_x * (1.0 - f.y) * 0.72 + seam_rust * 0.55) * streak_n * rust_strength, 0.0, 1.0);
	}

	// Soft vertical rain / soot weathering streaks (low-frequency, zero TV-static)
	float streak_x = vnoise(vec2(uv.x * 1.6, uv.y * 0.14));
	float streak_fine = vnoise(vec2(uv.x * 3.2, uv.y * 0.26));
	float grime = smoothstep(0.45, 0.78, streak_x * 0.68 + streak_fine * 0.32);

	out_height = relief;
	return vec4(cell_tint, seam, grime, macro * 0.70 + smooth_grain * 0.30);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n_abs = abs(v_world_normal);
	vec3 weights = pow(max(n_abs, vec3(0.001)), vec3(4.0));
	weights /= (weights.x + weights.y + weights.z);

	vec2 uv_xy = v_world_pos.xy;
	vec2 uv_zy = v_world_pos.zy;
	vec2 uv_xz = v_world_pos.xz;

	float h_xy = 0.0, h_zy = 0.0, h_xz = 0.0;
	float r_xy = 0.0, r_zy = 0.0, r_xz = 0.0;
	float fl_xy = 0.0, fl_zy = 0.0, fl_xz = 0.0;
	vec3 pcol_xy = vec3(0.0), pcol_zy = vec3(0.0), pcol_xz = vec3(0.0);
	float pm_xy = 0.0, pm_zy = 0.0, pm_xz = 0.0;

	vec4 d_xy = eval_wall_plane(uv_xy, true, h_xy, r_xy, fl_xy, pcol_xy, pm_xy);
	vec4 d_zy = eval_wall_plane(uv_zy, true, h_zy, r_zy, fl_zy, pcol_zy, pm_zy);
	vec4 d_xz = eval_wall_plane(uv_xz, false, h_xz, r_xz, fl_xz, pcol_xz, pm_xz);

	vec4 blended = d_xy * weights.z + d_zy * weights.x + d_xz * weights.y;
	float cell_tint = blended.x;
	float seam = blended.y;
	float grime = blended.z;
	float wear = blended.w;
	float rust = r_xy * weights.z + r_zy * weights.x + r_xz * weights.y;
	float flake = fl_xy * weights.z + fl_zy * weights.x + fl_xz * weights.y;
	vec3 poster_col = pcol_xy * weights.z + pcol_zy * weights.x + pcol_xz * weights.y;
	float poster_mask = pm_xy * weights.z + pm_zy * weights.x + pm_xz * weights.y;

	// Local finite-difference bump for dominant axis (smooth architectural bevels)
	float eps = 0.036;
	float h_u = 0.0, h_v = 0.0;
	float tr, tf, tpm;
	vec3 tpc;
	vec3 world_grad = vec3(0.0);
	if (weights.z >= weights.x && weights.z >= weights.y) {
		eval_wall_plane(uv_xy + vec2(eps, 0.0), true, h_u, tr, tf, tpc, tpm);
		eval_wall_plane(uv_xy + vec2(0.0, eps), true, h_v, tr, tf, tpc, tpm);
		world_grad = vec3((h_u - h_xy) / eps, (h_v - h_xy) / eps, 0.0);
	} else if (weights.x >= weights.y) {
		eval_wall_plane(uv_zy + vec2(eps, 0.0), true, h_u, tr, tf, tpc, tpm);
		eval_wall_plane(uv_zy + vec2(0.0, eps), true, h_v, tr, tf, tpc, tpm);
		world_grad = vec3(0.0, (h_v - h_zy) / eps, (h_u - h_zy) / eps);
	} else {
		eval_wall_plane(uv_xz + vec2(eps, 0.0), false, h_u, tr, tf, tpc, tpm);
		eval_wall_plane(uv_xz + vec2(0.0, eps), false, h_v, tr, tf, tpc, tpm);
		world_grad = vec3((h_u - h_xz) / eps, 0.0, (h_v - h_xz) / eps);
	}

	vec3 col = mix(base_color_a.rgb, base_color_b.rgb, clamp(cell_tint * 0.62 + wear * 0.38, 0.0, 1.0));
	float pbr_rough_val = 0.72;
	vec2 pbr_n_xy = vec2(0.0);
	if (use_pbr_maps > 0.5) {
		vec3 pbr_alb = texture(pbr_albedo_tex, uv_xy * pbr_uv_scale).rgb * weights.z
			+ texture(pbr_albedo_tex, uv_zy * pbr_uv_scale).rgb * weights.x
			+ texture(pbr_albedo_tex, uv_xz * pbr_uv_scale).rgb * weights.y;
		pbr_rough_val = texture(pbr_roughness_tex, uv_xy * pbr_uv_scale).r * weights.z
			+ texture(pbr_roughness_tex, uv_zy * pbr_uv_scale).r * weights.x
			+ texture(pbr_roughness_tex, uv_xz * pbr_uv_scale).r * weights.y;
		if (weights.z >= weights.x && weights.z >= weights.y) {
			pbr_n_xy = texture(pbr_normal_tex, uv_xy * pbr_uv_scale).xy * 2.0 - 1.0;
		} else if (weights.x >= weights.y) {
			pbr_n_xy = texture(pbr_normal_tex, uv_zy * pbr_uv_scale).xy * 2.0 - 1.0;
		} else {
			pbr_n_xy = texture(pbr_normal_tex, uv_xz * pbr_uv_scale).xy * 2.0 - 1.0;
		}
		col = mix(pbr_alb * (base_color_a.rgb * 1.45), col, pbr_tint_mix * 0.55);
	}
	if (surface_style == 4) {
		col = mix(col, undercoat_color.rgb, clamp(flake * 0.35, 0.0, 1.0));
		col = mix(col, poster_col, clamp(poster_mask * 0.72, 0.0, 1.0));
	}
	col = mix(col, seam_color.rgb, clamp(seam * 0.72, 0.0, 1.0));
	col = mix(col, rust_color.rgb, clamp(rust * 0.56, 0.0, 1.0));
	col = mix(col, grime_color.rgb, clamp(grime * 0.36, 0.0, 1.0));

	// Subtle wet sheen & dampness near wall base (Y < 1.5m) without crushing dark masonry
	float rel_y = v_world_pos.y - wetness_floor_y;
	float wet_jitter = (fbm(v_world_pos.xz * 0.65 + vec2(v_world_pos.y, 0.0)) - 0.5) * 0.42;
	float wet_band = (1.0 - smoothstep(0.10, wetness_height + wet_jitter, rel_y))
		* step(-0.35, rel_y)
		* enable_ground_wetness;
	col = mix(col, col * 0.72, clamp(wet_band * 0.78, 0.0, 1.0));

	float base_rough = mix(roughness_min, roughness_max, clamp(wear * 0.60 + grime * 0.40, 0.0, 1.0));
	if (use_pbr_maps > 0.5) {
		base_rough = mix(base_rough, clamp(mix(roughness_min, roughness_max, pbr_rough_val), 0.25, 0.96), 0.75);
	}
	if (surface_style == 3) {
		// Glossy ceramic tiles vs matte mortar grout
		base_rough = mix(base_rough, 0.85, seam);
	}
	float final_rough = mix(base_rough, max(0.20, roughness_min * 0.54), clamp(wet_band * 0.78, 0.0, 1.0));

	world_grad = clamp(world_grad, vec3(-0.85), vec3(0.85));
	if (use_pbr_maps > 0.5) {
		if (weights.z >= weights.x && weights.z >= weights.y) {
			world_grad -= vec3(pbr_n_xy.x, pbr_n_xy.y, 0.0) * 0.55;
		} else if (weights.x >= weights.y) {
			world_grad -= vec3(0.0, pbr_n_xy.y, pbr_n_xy.x) * 0.55;
		} else {
			world_grad -= vec3(pbr_n_xy.x, 0.0, -pbr_n_xy.y) * 0.55;
		}
	}
	vec3 view_grad = (VIEW_MATRIX * vec4(world_grad * bump_strength, 0.0)).xyz;
	float nx = dot(view_grad, normalize(TANGENT + vec3(1e-5, 0.0, 0.0)));
	float ny = dot(view_grad, normalize(BINORMAL + vec3(0.0, 1e-5, 0.0)));

	vec3 final_emit = vec3(0.0);
	if (enable_window_grid > 0.01) {
		float is_wall = 1.0 - smoothstep(0.32, 0.58, n_abs.y);
		float above_street = smoothstep(1.8, 3.1, v_world_pos.y);
		float horiz_coord = (n_abs.z >= n_abs.x) ? v_world_pos.x : v_world_pos.z;
		vec2 w_uv = vec2(horiz_coord, -v_world_pos.y) * window_uv_scale;
		vec3 w_alb = texture(window_grid_tex, w_uv).rgb;
		vec3 w_em = texture(window_emit_tex, w_uv).rgb;
		float pane_mask = step(0.04, max(max(w_em.r, w_em.g), w_em.b)) * is_wall * above_street * enable_window_grid;
		float dark_glass = step(0.001, is_wall * above_street) * (1.0 - pane_mask) * enable_window_grid;
		col = mix(col, mix(col, w_alb, 0.35), dark_glass * 0.45);
		col = mix(col, w_alb, pane_mask * 0.82);
		final_emit += w_em * pane_mask * window_emission_energy;
	}

	if (enable_distance_haze > 0.01) {
		float haze_t = clamp((haze_near_z - v_world_pos.z) / max(1.0, haze_near_z - haze_far_z), 0.0, 1.0);
		float haze_amt = haze_t * haze_max_amount * enable_distance_haze;
		float height_grad = clamp((v_world_pos.y + 2.0) / 38.0, 0.0, 1.0);
		col = mix(col, haze_color.rgb * 0.90, haze_amt);
		final_emit *= (1.0 - haze_t * 0.45);
		final_emit += mix(col * ambient_lift_energy, haze_color.rgb * (ambient_lift_energy * 1.45), haze_t * 0.78 + (1.0 - height_grad) * 0.22);
	}

	ALBEDO = col;
	EMISSION = final_emit;
	ROUGHNESS = final_rough;
	METALLIC = metallic_amount * (1.0 - grime * 0.45) * (1.0 - rust * 0.65);
	SPECULAR = (surface_style == 3) ? mix(0.76, 0.35, seam) : mix(0.45, 0.78, wet_band);
	NORMAL_MAP = vec3(clamp(-nx * 0.22 + 0.5, 0.10, 0.90), clamp(-ny * 0.22 + 0.5, 0.10, 0.90), 1.0);
	NORMAL_MAP_DEPTH = 1.0;
}
