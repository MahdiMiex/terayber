shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Real ambientCG Concrete034 PBR Pier Concrete & Quay Wall Shader.
// High-relief NormalGL (normal_depth = 1.8), crisp dark expansion slab joints, worn tire tracks,
// faded weathered yellow hazard stripes, grime near bollards/wall bases, and high-contrast
// procedural wet rainwater/sea-spray puddles (roughness = 0.05 mirroring sky & cranes via SSR
// vs dry weathered concrete roughness = 0.86)!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 concrete_tint : source_color = vec4(0.74, 0.76, 0.78, 1.0);
uniform vec4 puddle_tint : source_color = vec4(0.14, 0.24, 0.34, 1.0);
uniform vec4 hazard_yellow : source_color = vec4(0.88, 0.66, 0.14, 1.0);
uniform float slab_scale : hint_range(0.08, 2.0) = 0.40;
uniform float wetness : hint_range(0.0, 1.0) = 0.42;
uniform float enable_quay_stripes : hint_range(0.0, 1.0) = 1.0;
uniform float normal_depth : hint_range(0.0, 3.0) = 1.80;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_obj_pos;
varying vec3 v_local_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.3);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm2(vec2 p) {
	float v = 0.0;
	const mat2 R = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	v += 0.52 * value_noise(p);
	p = R * p * 2.13 + vec2(5.7, 3.1);
	v += 0.30 * value_noise(p);
	p = R * p * 2.09 + vec2(11.3, 8.9);
	v += 0.18 * value_noise(p);
	return v;
}

float crack_pattern(vec2 p) {
	vec2 warp = vec2(fbm2(p * 0.65 + vec2(3.1, 7.4)), fbm2(p * 0.65 + vec2(14.2, 2.8))) * 1.35;
	float n1 = abs(value_noise(p + warp) * 2.0 - 1.0);
	float n2 = abs(value_noise(p * 2.3 - warp * 0.7 + vec2(9.1, 4.3)) * 2.0 - 1.0);
	float c1 = 1.0 - smoothstep(0.0, 0.045, n1);
	float c2 = (1.0 - smoothstep(0.0, 0.038, n2)) * 0.68;
	float patch_mask = smoothstep(0.38, 0.72, fbm2(p * 0.24 + vec2(19.0, 6.2)));
	return clamp(max(c1, c2) * patch_mask, 0.0, 1.0);
}

void vertex() {
	vec3 scl = vec3(
		length(MODEL_MATRIX[0].xyz),
		length(MODEL_MATRIX[1].xyz),
		length(MODEL_MATRIX[2].xyz)
	);
	v_obj_pos = VERTEX * scl;
	v_local_normal = normalize(NORMAL);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = abs(v_world_normal);
	vec3 ln = abs(v_local_normal);
	bool is_top = (wn.y >= wn.x && wn.y >= wn.z);

	// Metric local UVs align texture & NormalGL 1:1 with mesh tangent space on straight & angled finger piers!
	vec2 tex_p;
	if (ln.y >= ln.x && ln.y >= ln.z) {
		tex_p = v_obj_pos.xz;
	} else if (ln.x >= ln.z) {
		tex_p = vec2(v_obj_pos.z, -v_obj_pos.y);
	} else {
		tex_p = vec2(v_obj_pos.x, -v_obj_pos.y);
	}
	vec2 wp = is_top ? v_world_pos.xz : vec2(v_world_pos.x + v_world_pos.z, -v_world_pos.y);

	vec2 uv = tex_p * slab_scale;
	vec3 tex_albedo = texture(albedo_tex, uv).rgb;
	vec3 tex_normal = texture(normal_tex, uv).rgb;
	float tex_rough = texture(rough_tex, uv).r;

	// Neutralize excessive warm-yellow cast on Concrete034 toward clean sunlit warm-neutral grey-sandstone
	float tex_lum = dot(tex_albedo, vec3(0.299, 0.587, 0.114));
	vec3 neutral_albedo = mix(tex_albedo, vec3(tex_lum * 0.98, tex_lum * 0.99, tex_lum * 1.02), 0.38);

	// Grounded weathered concrete albedo with gritty aggregate micro-relief & grime variation
	float grit_micro = value_noise(tex_p * 8.5) * 0.62 + value_noise(tex_p * 21.0) * 0.38;
	float macro_n = fbm2(wp * 0.12 + vec2(2.4, 7.1));
	float grime_patch = smoothstep(0.36, 0.76, fbm2(wp * 0.34 + vec2(8.1, 15.6)));
	vec3 col = neutral_albedo * concrete_tint.rgb * (0.72 + 0.38 * macro_n) * (0.88 + 0.24 * grit_micro);
	col = mix(col, col * vec3(0.70, 0.71, 0.72), grime_patch * 0.42);

	float seam = 0.0;
	float cracks = 0.0;
	float tire_wear = 0.0;
	float rust_edge = 0.0;
	float paint_mask = 0.0;
	float ao_occ = 1.0;

	if (is_top) {
		// 1. Crisp 3.4m x 3.4m Concrete Expansion Slab Joints + per-slab tonal shift
		vec2 slab_coord = tex_p / 3.4;
		vec2 slab_id = floor(slab_coord);
		float slab_var = (hash21(slab_id) - 0.5) * 0.16;
		col *= (1.0 + slab_var);

		float seam_x = 1.0 - smoothstep(0.008, 0.026, abs(fract(slab_coord.x) - 0.5));
		float seam_z = 1.0 - smoothstep(0.008, 0.026, abs(fract(slab_coord.y) - 0.5));
		seam = max(seam_x, seam_z);
		col *= (1.0 - seam * 0.56);
		ao_occ *= (1.0 - seam * 0.48);

		// 2. Sharp Branching Weathered Cracks
		cracks = crack_pattern(tex_p * 0.50);
		col *= (1.0 - cracks * 0.52);
		ao_occ *= (1.0 - cracks * 0.35);

		// 3. Worn Rubber Tire Tracks along the main harbor corridor
		if (enable_quay_stripes > 0.05) {
			float t_break = 0.52 + 0.48 * fbm2(vec2(v_world_pos.x * 0.28, v_world_pos.z * 1.4));
			float trk1 = exp(-pow((v_world_pos.z + 1.12) / 0.28, 2.0));
			float trk2 = exp(-pow((v_world_pos.z - 0.58) / 0.30, 2.0));
			float trk3 = exp(-pow((v_world_pos.z + 0.26) / 0.22, 2.0)) * 0.45;
			float tread_fine = 0.78 + 0.22 * sin(v_world_pos.x * 18.0 + value_noise(wp * 3.0) * 2.5);
			tire_wear = clamp((trk1 + trk2 + trk3) * t_break * tread_fine * 0.78, 0.0, 0.80);
			col = mix(col, vec3(0.11, 0.12, 0.14), tire_wear * 0.60);

			// 4. Crane-Rail Rust & Grime + Bollard/Curb Edge Darkening
			float rail_a = 1.0 - smoothstep(0.18, 0.62, abs(v_world_pos.z + 2.35));
			float rail_b = 1.0 - smoothstep(0.18, 0.62, abs(v_world_pos.z + 5.55));
			float rail_rust_n = fbm2(wp * 2.1 + vec2(4.4, 9.2));
			rust_edge = clamp(max(rail_a, rail_b) * (0.45 + 0.55 * rail_rust_n), 0.0, 1.0);
			col = mix(col, vec3(0.28, 0.14, 0.08), rust_edge * 0.68);

			// Grime & contact darkening along curb base (Z = -1.96), drain grates (Z = +1.72) & bollard line (Z = -5.36)
			float curb_grime = (1.0 - smoothstep(0.08, 0.72, abs(v_world_pos.z + 1.96))) * (0.5 + 0.5 * fbm2(wp * 1.4));
			float bollard_grime = (1.0 - smoothstep(0.15, 0.85, abs(v_world_pos.z + 5.36))) * (0.5 + 0.5 * fbm2(wp * 1.1));
			float drain_band = (1.0 - smoothstep(0.15, 0.65, abs(v_world_pos.z - 1.72))) * (0.45 + 0.55 * fbm2(wp * 1.6));
			float edge_dark = clamp(curb_grime * 0.42 + bollard_grime * 0.36 + drain_band * 0.34, 0.0, 0.65);
			col *= (1.0 - edge_dark);
			ao_occ *= (1.0 - edge_dark * 0.45);
		}
	} else {
		// Vertical concrete quay wall: dark wet tide splash zone + coastal algae band
		float tide_wet = 1.0 - smoothstep(-2.65, -0.35, v_world_pos.y);
		col *= mix(1.0, 0.36, tide_wet);
		float algae_band = smoothstep(-2.6, -1.75, v_world_pos.y) * (1.0 - smoothstep(-1.35, -0.75, v_world_pos.y));
		col = mix(col, vec3(0.11, 0.19, 0.13), algae_band * 0.54);
	}

	// 5. Faded Weathered Yellow-Black Hazard Coping Stripes & Harbor Markings
	if (is_top && enable_quay_stripes > 0.05) {
		float rear_band = 1.0 - smoothstep(0.11, 0.16, abs(v_world_pos.z + 1.88));
		float front_haz_band = 1.0 - smoothstep(0.26, 0.32, abs(v_world_pos.z - 2.94));
		float sea_band = 1.0 - smoothstep(0.19, 0.25, abs(v_world_pos.z + 5.60));
		float center_dash = (1.0 - smoothstep(0.055, 0.09, abs(v_world_pos.z + 0.24))) * step(0.42, fract(v_world_pos.x * 0.14));

		float x_mod = mod(v_world_pos.x - 14.0, 56.0);
		float in_cross_x = step(0.0, x_mod) * (1.0 - step(3.0, x_mod));
		float in_cross_z = step(-1.62, v_world_pos.z) * step(v_world_pos.z, 1.18);
		float zebra_bar = step(0.46, fract((v_world_pos.z + 1.62) * 1.95));
		float zebra_mask = in_cross_x * in_cross_z * zebra_bar;

		float chip_n = fbm2(wp * 1.85 + vec2(3.3, 6.7));
		float wear = smoothstep(0.22, 0.58, chip_n) * (1.0 - tire_wear * 0.48);
		float coping_wear = mix(0.68, 0.96, smoothstep(0.18, 0.58, chip_n));

		float diag_front = step(0.46, fract((v_world_pos.x * 0.62 - v_world_pos.z * 0.72)));
		vec3 front_haz_col = mix(vec3(0.12, 0.13, 0.14), hazard_yellow.rgb, diag_front);
		float front_haz_w = front_haz_band * coping_wear * enable_quay_stripes;
		col = mix(col, front_haz_col * (0.76 + 0.28 * tex_albedo.g), front_haz_w * 0.90);

		float diag = step(0.48, fract((v_world_pos.x + v_world_pos.z) * 1.25));
		vec3 haz_col = mix(vec3(0.10, 0.11, 0.13), hazard_yellow.rgb, diag);
		float haz_w = clamp(max(rear_band * 0.82, sea_band), 0.0, 1.0) * wear * enable_quay_stripes;
		col = mix(col, haz_col * (0.76 + 0.28 * tex_albedo.g), haz_w * 0.84);

		float white_w = clamp(zebra_mask * 0.62, 0.0, 1.0) * wear * enable_quay_stripes;
		col = mix(col, vec3(0.76, 0.76, 0.72), white_w * 0.72);

		float dash_w = center_dash * wear * 0.52 * enable_quay_stripes;
		col = mix(col, hazard_yellow.rgb * 0.95, dash_w);

		paint_mask = clamp(front_haz_w + haz_w + white_w + dash_w, 0.0, 1.0);
	}

	// 6. HIGH-CONTRAST PROCEDURAL RAINWATER & SEA-SPRAY PUDDLES (Full 0.05 Roughness SSR Mirror!)
	float puddle_mask = 0.0;
	float damp_ring = 0.0;
	if (is_top && wetness > 0.01) {
		vec2 p_warp = vec2(fbm2(wp * 0.16 + vec2(4.2, 11.8)), fbm2(wp * 0.16 + vec2(15.7, 2.3))) * 1.5;
		float p_macro = fbm2(wp * 0.13 + p_warp * 0.48 + vec2(17.3, 4.9));
		float p_detail = value_noise(wp * 0.85 + vec2(3.1, 12.7));
		float p_field = p_macro * 0.82 + p_detail * 0.18 + seam * 0.07;

		// Crisp natural threshold: ~30-40% of the pier pools into true mirror-wet puddles (mask = 1.0!)
		// while the remaining ~60-70% stays genuinely DRY gritty concrete (roughness = 0.86)!
		float thresh = mix(0.78, 0.49, clamp(wetness, 0.0, 1.0));
		puddle_mask = smoothstep(thresh, thresh + 0.055, p_field);
		damp_ring = smoothstep(thresh - 0.10, thresh + 0.015, p_field) * (1.0 - puddle_mask);

		// Darkened capillary damp halo around each puddle shoreline
		col = mix(col, col * 0.56, damp_ring * 0.74);
		// Deep wet concrete darkened under standing water so SSR sky & yellow crane reflections POP!
		col = mix(col, mix(col * 0.34, puddle_tint.rgb, 0.28), puddle_mask * 0.86);

		// Subtle marine diesel oil-sheen near puddle edges
		float oil_ring = smoothstep(0.15, 0.45, puddle_mask) * (1.0 - smoothstep(0.58, 0.92, puddle_mask));
		float oil_ph = wp.x * 1.8 + wp.y * 1.3 + p_macro * 5.4;
		vec3 oil_col = vec3(
			0.42 + 0.34 * sin(oil_ph),
			0.36 + 0.32 * sin(oil_ph + 2.094),
			0.48 + 0.34 * sin(oil_ph + 4.188)
		);
		col = mix(col, oil_col * 0.55, oil_ring * 0.24);
	}

	// Crisp Wet-vs-Dry PBR Roughness Separation:
	// Dry concrete = 0.82..0.94 (tactile matte), Damp ring = 0.44, Puddle interior = 0.05 (true SSR mirror!)
	float dry_rough = clamp(0.78 + tex_rough * 0.18 + (grit_micro - 0.5) * 0.08 - paint_mask * 0.10 + rust_edge * 0.08, 0.76, 0.96);
	float rough = mix(dry_rough, 0.44, damp_ring * 0.75);
	rough = mix(rough, 0.05, puddle_mask);
	if (!is_top) {
		float tide_wet_r = 1.0 - smoothstep(-2.65, -0.35, v_world_pos.y);
		rough = mix(dry_rough, 0.14, tide_wet_r);
	}

	// Concrete034 NormalGL relief + micro-grit, smoothed cleanly inside water puddles (with subtle breeze ripple!)
	vec3 flat_nrm = vec3(0.5, 0.5, 1.0);
	float ripple_x = sin(wp.x * 7.0 + wp.y * 4.5 + TIME * 2.2) * 0.012;
	float ripple_y = cos(wp.x * 5.2 - wp.y * 6.8 + TIME * 1.9) * 0.012;
	vec3 puddle_nrm = vec3(0.5 + ripple_x, 0.5 + ripple_y, 1.0);
	vec3 gritty_nrm = tex_normal;
	gritty_nrm.xy = clamp(gritty_nrm.xy + (vec2(grit_micro, value_noise(tex_p * 13.0 + vec2(7.0, 3.0))) - 0.5) * 0.16, 0.0, 1.0);
	// Induce subtle normal bevel along expansion joints
	vec3 final_nrm = mix(gritty_nrm, puddle_nrm, puddle_mask * 0.96);

	ALBEDO = col;
	AO = clamp(ao_occ, 0.35, 1.0);
	ROUGHNESS = clamp(rough, 0.045, 0.96);
	METALLIC = puddle_mask * 0.16;
	SPECULAR = mix(0.32, 0.98, puddle_mask);
	NORMAL_MAP = final_nrm;
	NORMAL_MAP_DEPTH = mix(normal_depth, 0.12, puddle_mask);
}
