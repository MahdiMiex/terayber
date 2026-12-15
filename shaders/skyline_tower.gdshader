shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// High-Detail Cyber-Noir Megastructure Skyline Shader (Layers 3 & 4):
// - 4 distinct architectural facade grammars:
//     0 = Corporate horizontal ribbon strip-windows + dark mechanical bands + recessed vertical light shaft
//     1 = Brutalist heavy-pier office bands + darkened abandoned floor zones
//     2 = Industrial ribbed concrete/steel monolith + sparse high-bay slits + vertical service shaft
//     3 = Dense mixed cyber-tenement strips + irregular lit office suites + subtle architectural light seams
// - Zero uniform repeating square dots; subtle non-blooming emissive accents.
// - Smooth depth-based cool atmospheric separation between Layer 3 (-20..-36) and Layer 4 (-42..-68).

uniform int tower_style : hint_range(0, 3) = 0;
uniform float tower_seed = 0.0;
uniform vec4 tower_dark : source_color = vec4(0.055, 0.095, 0.148, 1.0);
uniform vec4 tower_light : source_color = vec4(0.090, 0.148, 0.220, 1.0);
uniform vec4 haze_color : source_color = vec4(0.094, 0.173, 0.259, 1.0);
uniform vec4 window_amber : source_color = vec4(0.860, 0.560, 0.260, 1.0);
uniform vec4 window_teal : source_color = vec4(0.240, 0.620, 0.660, 1.0);
uniform vec4 window_crimson : source_color = vec4(0.720, 0.240, 0.280, 1.0);
uniform float window_density : hint_range(0.0, 0.55) = 0.16;
uniform float window_emission_energy : hint_range(0.0, 0.9) = 0.24;
uniform float near_z = -20.0;
uniform float far_z = -74.0;
uniform float far_cool_shift : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n_abs = abs(v_world_normal);
	float is_wall = 1.0 - smoothstep(0.30, 0.55, n_abs.y);
	float is_front = smoothstep(0.35, 0.65, n_abs.z);
	float horiz_coord = (n_abs.z >= n_abs.x) ? v_world_pos.x : v_world_pos.z;
	float h_shifted = horiz_coord + tower_seed * 17.3;

	// Architectural floor & horizontal strip dimensions (wide horizontal strips, NOT square dots)
	float floor_h = 1.18;
	float bay_w = 2.85;
	if (tower_style == 1) {
		floor_h = 1.32;
		bay_w = 3.40;
	} else if (tower_style == 2) {
		floor_h = 1.65;
		bay_w = 4.20;
	} else if (tower_style == 3) {
		floor_h = 1.05;
		bay_w = 2.35;
	}

	float floor_id = floor(v_world_pos.y / floor_h);
	float fy = fract(v_world_pos.y / floor_h);
	float bay_id = floor(h_shifted / bay_w);
	float fx = fract(h_shifted / bay_w);

	// Structural vertical columns/pilasters & horizontal floor slabs/spandrels
	float spandrel = step(fy, 0.34) + step(0.80, fy);
	float pilaster = step(fx, 0.08) + step(0.92, fx);

	// Darkened mechanical/equipment floors every 6-9 stories + abandoned dark blocks
	float mech_cycle = (tower_style == 0) ? 7.0 : ((tower_style == 1) ? 8.0 : 6.0);
	float is_mech_floor = step(mech_cycle - 1.0, mod(floor_id + floor(tower_seed * 2.0), mech_cycle));
	float abandoned_zone = step(0.62, hash11(floor(floor_id / 3.0) + tower_seed * 5.7));

	// Fine vertical window mullions inside horizontal strip bands
	float mullion_count = (tower_style == 0) ? 5.0 : ((tower_style == 1) ? 4.0 : 3.0);
	float mf = fract(fx * mullion_count);
	float mullion = step(mf, 0.09) + step(0.91, mf);

	if (tower_style == 1) {
		// Brutalist heavier concrete piers
		pilaster = step(fx, 0.18) + step(0.82, fx);
		spandrel = step(fy, 0.38) + step(0.78, fy);
	} else if (tower_style == 2) {
		// Industrial narrow high-bay slits
		pilaster = step(fx, 0.14) + step(0.86, fx);
		spandrel = step(fy, 0.48) + step(0.72, fy);
	}

	float frame_mask = clamp(max(max(pilaster, spandrel), mullion * 0.85), 0.0, 1.0);
	float struct_rib = clamp(max(pilaster, spandrel), 0.0, 1.0);

	// Subtle large-scale concrete panel variation + directional side shading
	float panel_var = hash12(floor(vec2(h_shifted / 5.5, v_world_pos.y / 6.5)) + vec2(tower_seed, 3.0));
	float side_shade = (n_abs.x > n_abs.z) ? (v_world_normal.x > 0.0 ? 0.84 : 0.36) : 0.62;
	float height_fade = clamp((v_world_pos.y + 4.0) / 54.0, 0.0, 1.0);

	// Darken recessed mechanical floors slightly for strong horizontal banding silhouette
	vec3 hull_col = mix(tower_dark.rgb, tower_light.rgb, clamp(side_shade * 0.56 + panel_var * 0.24 + (1.0 - height_fade) * 0.22, 0.0, 1.0));
	hull_col = mix(hull_col * 0.78, hull_col * 1.12, 1.0 - struct_rib);
	hull_col *= mix(1.0, 0.72, is_mech_floor);

	// Varied architectural office strip-bands (whole floors or wide multi-bay suites lit together)
	float above_base = smoothstep(2.5, 5.2, v_world_pos.y);
	float floor_band_rand = hash11(floor_id * 1.37 + tower_seed * 11.3);
	float suite_rand = hash12(vec2(floor(bay_id / 2.0), floor_id) + vec2(tower_seed * 3.1, 7.9));
	float pane_rand = hash12(vec2(bay_id, floor_id) + vec2(tower_seed * 2.3, 13.1));

	// Continuous lit office ribbon on select floors + clustered suites on others
	float lit_office_band = step(1.0 - window_density * 0.95, floor_band_rand) * step(0.24, suite_rand);
	float lit_suite_strip = step(1.0 - window_density * 1.35, suite_rand) * step(0.32, pane_rand);
	float style_mod = (tower_style == 2) ? 0.45 : 1.0;

	float strip_lit = clamp(max(lit_office_band, lit_suite_strip), 0.0, 1.0)
		* (1.0 - is_mech_floor)
		* (1.0 - abandoned_zone * 0.85)
		* (1.0 - frame_mask)
		* is_wall
		* above_base
		* style_mod;

	// Interior warm/cool gradient inside each strip window (brighter ceiling wash, darker sill)
	float pane_grad = smoothstep(0.32, 0.46, fy) * smoothstep(0.82, 0.66, fy);
	float horiz_interior = 0.62 + 0.38 * hash12(vec2(floor(fx * mullion_count) + bay_id * 7.0, floor_id) + vec2(tower_seed, 4.1));

	// Recessed vertical architectural light shaft (1 narrow recessed slit per ~11m facade)
	float shaft_cell = fract((h_shifted + 3.2) / 11.5);
	float shaft_id = floor((h_shifted + 3.2) / 11.5);
	float has_shaft = step(0.52, hash11(shaft_id * 3.7 + tower_seed * 9.1));
	float in_shaft = smoothstep(0.465, 0.485, shaft_cell) * smoothstep(0.535, 0.515, shaft_cell);
	float shaft_break = 1.0 - step(0.86, fract(v_world_pos.y / 6.5));
	float shaft_mask = in_shaft * has_shaft * shaft_break * is_front * is_wall * smoothstep(4.0, 9.0, v_world_pos.y);

	// Architectural color palette per floor/suite (cohesive floor lighting, not random Christmas confetti)
	float floor_col_pick = hash11(floor_id * 2.13 + tower_seed * 4.7);
	vec3 win_col = mix(window_teal.rgb, window_amber.rgb, step(0.36, floor_col_pick));
	if (floor_col_pick > 0.92) {
		win_col = window_crimson.rgb;
	}
	vec3 shaft_col = mix(window_teal.rgb, window_amber.rgb, step(0.55, hash11(shaft_id + tower_seed)));

	float depth_t = clamp((near_z - v_world_pos.z) / max(1.0, near_z - far_z), 0.0, 1.0);
	// Stronger cool twilight atmospheric separation for Layer 4 (-42..-68)
	vec3 cool_haze = mix(haze_color.rgb, haze_color.rgb * vec3(0.78, 0.92, 1.14), clamp(depth_t * 0.65 + far_cool_shift * 0.45, 0.0, 1.0));
	float haze_amt = clamp(0.22 + depth_t * 0.62 + far_cool_shift * 0.14 + (1.0 - height_fade) * 0.12, 0.0, 0.90);

	float win_strength = strip_lit * pane_grad * horiz_interior;
	vec3 base_lit = mix(hull_col, win_col * 0.55, win_strength);
	base_lit = mix(base_lit, shaft_col * 0.48, shaft_mask * 0.72);
	vec3 final_albedo = mix(base_lit, cool_haze * 0.88, haze_amt);

	vec3 ambient_lift = mix(final_albedo * 0.20, cool_haze * 0.40, haze_amt);
	float emit_depth_atten = 1.0 - depth_t * 0.58;
	vec3 win_emit = win_col * (win_strength * window_emission_energy * 1.15 * emit_depth_atten);
	vec3 shaft_emit = shaft_col * (shaft_mask * window_emission_energy * 0.78 * emit_depth_atten);

	ALBEDO = final_albedo;
	EMISSION = ambient_lift + win_emit + shaft_emit;
	ROUGHNESS = 0.88;
	METALLIC = 0.08;
}
