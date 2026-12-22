shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Gritty Tactile ambientCG Concrete034 Port Apron & Quay Wall PBR Shader.
// Strong wet-vs-dry puddle contrast: distinct matte gritty dry concrete/asphalt patches (roughness ~0.82-0.92)
// contrasted against realistic irregular rain/sea-spray puddles (roughness ~0.07-0.09) with rainbow oil-sheen!
// Includes concrete expansion slab grid, weathered branching cracks, worn rubber truck/forklift tire tracks,
// faded yellow-white harbor safety stripes & pedestrian zebra crosswalks, and rusted crane-rail groove edges!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 concrete_tint : source_color = vec4(0.92, 0.90, 0.85, 1.0);
uniform vec4 puddle_tint : source_color = vec4(0.32, 0.52, 0.66, 1.0);
uniform vec4 hazard_yellow : source_color = vec4(0.96, 0.76, 0.16, 1.0);
uniform float slab_scale : hint_range(0.08, 2.0) = 0.34;
uniform float wetness : hint_range(0.0, 1.0) = 0.18;
uniform float enable_quay_stripes : hint_range(0.0, 1.0) = 1.0;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.42;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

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

// Sharp ridged hairline crack pattern for weathered industrial concrete slabs
float crack_pattern(vec2 p) {
	vec2 warp = vec2(fbm2(p * 0.65 + vec2(3.1, 7.4)), fbm2(p * 0.65 + vec2(14.2, 2.8))) * 1.35;
	float n1 = abs(value_noise(p + warp) * 2.0 - 1.0);
	float n2 = abs(value_noise(p * 2.3 - warp * 0.7 + vec2(9.1, 4.3)) * 2.0 - 1.0);
	float c1 = 1.0 - smoothstep(0.0, 0.042, n1);
	float c2 = (1.0 - smoothstep(0.0, 0.036, n2)) * 0.65;
	float patch_mask = smoothstep(0.42, 0.74, fbm2(p * 0.24 + vec2(19.0, 6.2)));
	return clamp(max(c1, c2) * patch_mask, 0.0, 1.0);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = abs(v_world_normal);
	bool is_top = (wn.y >= wn.x && wn.y >= wn.z);
	vec2 wp;
	if (is_top) {
		wp = v_world_pos.xz;
	} else if (wn.x >= wn.z) {
		wp = vec2(v_world_pos.z, -v_world_pos.y);
	} else {
		wp = vec2(v_world_pos.x, -v_world_pos.y);
	}

	vec2 uv = wp * slab_scale;
	vec3 tex_albedo = texture(albedo_tex, uv).rgb;
	vec3 tex_normal = texture(normal_tex, uv).rgb;
	float tex_rough = texture(rough_tex, uv).r;

	// High-frequency gritty aggregate micro-detail layered over Concrete034 so dry pier looks genuinely rough & weathered
	float grit_micro = value_noise(wp * 9.5) * 0.6 + value_noise(wp * 23.0) * 0.4;
	float macro_n = fbm2(wp * 0.11 + vec2(2.4, 7.1));
	float grime_patch = smoothstep(0.38, 0.78, fbm2(wp * 0.34 + vec2(8.1, 15.6)));
	vec3 col = tex_albedo * concrete_tint.rgb * (0.76 + 0.34 * macro_n) * (0.90 + 0.20 * grit_micro);
	col = mix(col, col * vec3(0.76, 0.74, 0.71), grime_patch * 0.42);

	float seam = 0.0;
	float cracks = 0.0;
	float tire_wear = 0.0;
	float rust_edge = 0.0;
	float paint_mask = 0.0;

	if (is_top) {
		// 1. Crisp 3.6m x 3.6m Concrete Expansion Slab Grid + per-slab subtle tonal variation
		vec2 slab_coord = v_world_pos.xz / 3.6;
		vec2 slab_id = floor(slab_coord);
		float slab_var = (hash21(slab_id) - 0.5) * 0.14;
		col *= (1.0 + slab_var);

		float seam_x = 1.0 - smoothstep(0.008, 0.024, abs(fract(slab_coord.x) - 0.5));
		float seam_z = 1.0 - smoothstep(0.008, 0.024, abs(fract(slab_coord.y) - 0.5));
		seam = max(seam_x, seam_z);
		col *= (1.0 - seam * 0.46);

		// 2. Subtle Weathered Concrete Hairline Cracks
		cracks = crack_pattern(v_world_pos.xz * 0.48);
		col *= (1.0 - cracks * 0.44);

		// 3. Worn Dark Rubber Tire Tracks from Container Trucks & Forklifts along main harbor lane!
		float t_break = 0.55 + 0.45 * fbm2(vec2(v_world_pos.x * 0.28, v_world_pos.z * 1.4));
		float trk1 = exp(-pow((v_world_pos.z + 1.12) / 0.28, 2.0));
		float trk2 = exp(-pow((v_world_pos.z - 0.58) / 0.30, 2.0));
		float trk3 = exp(-pow((v_world_pos.z + 0.26) / 0.22, 2.0)) * 0.48;
		float tread_fine = 0.78 + 0.22 * sin(v_world_pos.x * 18.0 + value_noise(wp * 3.0) * 2.5);
		tire_wear = clamp((trk1 + trk2 + trk3) * t_break * tread_fine * 0.72, 0.0, 0.75);
		col = mix(col, vec3(0.13, 0.14, 0.16), tire_wear * 0.56);

		// 4. Recessed Steel Crane-Rail Groove Rust & Grime Halos (Z = -2.35 & Z = -5.55)
		float rail_a = 1.0 - smoothstep(0.18, 0.58, abs(v_world_pos.z + 2.35));
		float rail_b = 1.0 - smoothstep(0.18, 0.58, abs(v_world_pos.z + 5.55));
		float rail_rust_n = fbm2(wp * 2.1 + vec2(4.4, 9.2));
		rust_edge = clamp(max(rail_a, rail_b) * (0.45 + 0.55 * rail_rust_n), 0.0, 1.0);
		col = mix(col, vec3(0.32, 0.17, 0.10), rust_edge * 0.62);

		// Darkened drainage & salt-stain halo along storm grates (Z = +1.72)
		float drain_band = (1.0 - smoothstep(0.15, 0.62, abs(v_world_pos.z - 1.72))) * (0.45 + 0.55 * fbm2(wp * 1.6));
		col *= (1.0 - drain_band * 0.28);
	} else {
		// Maritime tide & algae darkening along vertical quay sea wall
		float tide_wet = 1.0 - smoothstep(-2.7, -0.35, v_world_pos.y);
		col *= mix(1.0, 0.42, tide_wet);
		float algae_band = smoothstep(-2.6, -1.8, v_world_pos.y) * (1.0 - smoothstep(-1.4, -0.8, v_world_pos.y));
		col = mix(col, vec3(0.15, 0.24, 0.17), algae_band * 0.46);
	}

	// 5. Crisp Yellow-Black Front Quay Coping Hazard Striping, Rear Curb Stripes & Harbor Markings!
	if (is_top && enable_quay_stripes > 0.05) {
		float rear_band = 1.0 - smoothstep(0.11, 0.16, abs(v_world_pos.z + 1.88));
		float front_haz_band = 1.0 - smoothstep(0.26, 0.32, abs(v_world_pos.z - 2.94));
		float sea_band = 1.0 - smoothstep(0.19, 0.25, abs(v_world_pos.z + 5.60));
		float center_dash = (1.0 - smoothstep(0.055, 0.09, abs(v_world_pos.z + 0.24))) * step(0.42, fract(v_world_pos.x * 0.14));

		// Subtle pedestrian Zebra Crosswalks repeating every 56m across walking lane
		float x_mod = mod(v_world_pos.x - 14.0, 56.0);
		float in_cross_x = step(0.0, x_mod) * (1.0 - step(3.0, x_mod));
		float in_cross_z = step(-1.62, v_world_pos.z) * step(v_world_pos.z, 1.18);
		float zebra_bar = step(0.46, fract((v_world_pos.z + 1.62) * 1.95));
		float zebra_mask = in_cross_x * in_cross_z * zebra_bar;

		// Authentic crisp weathered paint mask (front coping stays bold & readable!)
		float chip_n = fbm2(wp * 1.85 + vec2(3.3, 6.7));
		float wear = smoothstep(0.18, 0.52, chip_n) * (1.0 - tire_wear * 0.42);
		float coping_wear = mix(0.78, 1.0, smoothstep(0.15, 0.55, chip_n));

		// Bold Diagonal Yellow-and-Black Hazard Chevron Coping along Front Quay Edge (Z = +2.66..+3.22)!
		float diag_front = step(0.46, fract((v_world_pos.x * 0.62 - v_world_pos.z * 0.72)));
		vec3 front_haz_col = mix(vec3(0.22, 0.22, 0.22), hazard_yellow.rgb, diag_front);
		float front_haz_w = front_haz_band * coping_wear * enable_quay_stripes;
		col = mix(col, front_haz_col * (0.86 + 0.22 * tex_albedo.g), front_haz_w * 0.94);

		// Rear curb & sea-wall diagonal hazard stripes
		float diag = step(0.48, fract((v_world_pos.x + v_world_pos.z) * 1.25));
		vec3 haz_col = mix(vec3(0.14, 0.15, 0.17), hazard_yellow.rgb, diag);
		float haz_w = clamp(max(rear_band * 0.85, sea_band), 0.0, 1.0) * wear * enable_quay_stripes;
		col = mix(col, haz_col * (0.82 + 0.26 * tex_albedo.g), haz_w * 0.86);

		// Crisp painted zebra crosswalks
		float white_w = clamp(zebra_mask * 0.68, 0.0, 1.0) * wear * enable_quay_stripes;
		col = mix(col, vec3(0.90, 0.90, 0.86), white_w * 0.76);

		// Subtle yellow-amber dashed lane line
		float dash_w = center_dash * wear * 0.58 * enable_quay_stripes;
		col = mix(col, vec3(0.95, 0.78, 0.24), dash_w);

		paint_mask = clamp(front_haz_w + haz_w + white_w + dash_w, 0.0, 1.0);
	}

	// 6. Crisp Irregular Wet-vs-Dry Puddle Mask (distinct matte gritty dry concrete vs mirror rain puddles!)
	float puddle_mask = 0.0;
	float damp_ring = 0.0;
	if (is_top && wetness > 0.01) {
		// Multi-scale warped puddle shapes pooling naturally in low spots & slab seams
		vec2 p_warp = vec2(fbm2(wp * 0.18 + vec2(4.2, 11.8)), fbm2(wp * 0.18 + vec2(15.7, 2.3))) * 1.4;
		float p_macro = fbm2(wp * 0.14 + p_warp * 0.45 + vec2(17.3, 4.9));
		float p_detail = value_noise(wp * 0.88 + vec2(3.1, 12.7));
		float p_field = p_macro * 0.80 + p_detail * 0.20 + seam * 0.08;

		// Sharp, natural puddle edge so ~30-38% is mirror-wet puddle and ~62-70% is distinctly DRY matte concrete!
		float thresh = 0.64 - wetness * 0.13;
		puddle_mask = smoothstep(thresh, thresh + 0.075, p_field) * clamp(wetness * 1.25, 0.0, 1.0);
		damp_ring = smoothstep(thresh - 0.11, thresh + 0.01, p_field) * (1.0 - puddle_mask) * wetness;

		// Darkened damp concrete ring hugging puddle shoreline
		col = mix(col, col * 0.66, damp_ring * 0.68);
		// Deep reflective puddle water tint
		col = mix(col, mix(col * 0.48, puddle_tint.rgb, 0.34), puddle_mask * 0.76);

		// Subtle iridescent diesel/marine oil-sheen ring inside harbor puddles
		float oil_ring = smoothstep(0.18, 0.48, puddle_mask) * (1.0 - smoothstep(0.55, 0.90, puddle_mask));
		float oil_ph = wp.x * 1.6 + wp.y * 1.2 + p_macro * 5.0;
		vec3 oil_col = vec3(
			0.48 + 0.36 * sin(oil_ph),
			0.40 + 0.34 * sin(oil_ph + 2.094),
			0.54 + 0.34 * sin(oil_ph + 4.188)
		);
		col = mix(col, oil_col * 0.68, oil_ring * 0.28);
	}

	// Strong Wet-vs-Dry Roughness Separation:
	// Dry gritty concrete = 0.80..0.93 (MATTE & TACTILE!), Damp rim = ~0.56, Puddles = 0.07..0.09 (MIRROR SSR!)
	float dry_rough = clamp(0.76 + tex_rough * 0.20 + (grit_micro - 0.5) * 0.08 - paint_mask * 0.12 + rust_edge * 0.08, 0.74, 0.95);
	float rough = mix(dry_rough, 0.54, damp_ring * 0.72);
	rough = mix(rough, 0.075, puddle_mask);
	if (!is_top) {
		float tide_wet_r = 1.0 - smoothstep(-2.7, -0.35, v_world_pos.y);
		rough = mix(dry_rough, 0.22, tide_wet_r);
	}

	// Combine Concrete034 normal map with subtle expansion-seam/crack normal perturbation, flattened smoothly inside puddles
	vec3 flat_nrm = vec3(0.5, 0.5, 1.0);
	vec3 gritty_nrm = tex_normal;
	gritty_nrm.xy = clamp(gritty_nrm.xy + (vec2(grit_micro, value_noise(wp * 13.0 + vec2(7.0, 3.0))) - 0.5) * 0.14, 0.0, 1.0);
	vec3 final_nrm = mix(gritty_nrm, flat_nrm, puddle_mask * 0.94);

	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.06, 0.95);
	METALLIC = puddle_mask * 0.12;
	SPECULAR = mix(0.28, 0.92, puddle_mask);
	NORMAL_MAP = final_nrm;
	NORMAL_MAP_DEPTH = normal_depth * (1.0 - puddle_mask * 0.92);
}
