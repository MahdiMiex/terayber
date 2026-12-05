shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Tier 3 Towering Megacity Skyscraper Shader:
// - Distinct per-tower architectural archetypes (0=corporate strips, 1=vertical atrium slots,
//   2=industrial refinery slits, 3=irregular mixed office bays) using tower_seed
// - Varied, low-contrast, irregular window lights (amber, jade-teal, rare crimson — NEVER uniform white grid)
// - Deep twilight-teal atmospheric perspective haze (#112233 .. #1c364f) separating depth tiers cleanly

uniform int tower_style : hint_range(0, 3) = 0;
uniform float tower_seed = 0.0;
uniform vec4 tower_dark : source_color = vec4(0.068, 0.120, 0.184, 1.0);   // #111f2f
uniform vec4 tower_light : source_color = vec4(0.112, 0.184, 0.275, 1.0);  // #1c2f46
uniform vec4 haze_color : source_color = vec4(0.094, 0.173, 0.259, 1.0);   // #182c42
uniform vec4 window_amber : source_color = vec4(0.920, 0.620, 0.290, 1.0);
uniform vec4 window_teal : source_color = vec4(0.280, 0.660, 0.700, 1.0);
uniform vec4 window_crimson : source_color = vec4(0.760, 0.260, 0.260, 1.0);
uniform float window_density : hint_range(0.04, 0.55) = 0.28;
uniform float window_emission_energy : hint_range(0.0, 1.2) = 0.44;
uniform float near_z = -24.0;
uniform float far_z = -82.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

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
	float horiz_coord = (n_abs.z >= n_abs.x) ? v_world_pos.x : v_world_pos.z;

	// Vary bay sizing by tower_style so neighboring skyscrapers never share one identical grid
	vec2 bay_size = vec2(1.75, 1.45);
	if (tower_style == 1) {
		bay_size = vec2(2.35, 1.65);
	} else if (tower_style == 2) {
		bay_size = vec2(3.10, 2.20);
	} else if (tower_style == 3) {
		bay_size = vec2(1.45, 1.30);
	}

	vec2 bay_uv = vec2((horiz_coord + tower_seed * 13.7) / bay_size.x, v_world_pos.y / bay_size.y);
	vec2 bay_id = floor(bay_uv);
	vec2 f = fract(bay_uv);

	float pilaster = step(f.x, 0.20) + step(0.80, f.x);
	float spandrel = step(f.y, 0.26) + step(0.86, f.y);
	if (tower_style == 0) {
		// Horizontal ribbon windows with mechanical dark bands every 6th floor
		float mech_floor = step(0.5, step(5.0, mod(bay_id.y + floor(tower_seed), 7.0)));
		spandrel = clamp(spandrel + mech_floor, 0.0, 1.0);
		pilaster = step(f.x, 0.11) + step(0.89, f.x);
	} else if (tower_style == 1) {
		// Tall vertical cyber-atrium slots
		pilaster = step(f.x, 0.28) + step(0.72, f.x);
		spandrel = step(f.y, 0.14) + step(0.88, f.y);
	} else if (tower_style == 2) {
		// Heavy brutalist industrial facade with sparse horizontal service slits
		pilaster = step(f.x, 0.24) + step(0.76, f.x);
		spandrel = step(f.y, 0.38) + step(0.72, f.y);
	}
	float frame_mask = clamp(max(pilaster, spandrel), 0.0, 1.0);

	// Side-face illumination & macro architectural cladding variation
	float facade_var = hash12(floor(vec2(horiz_coord / 9.5, v_world_pos.y / 11.0)) + vec2(tower_seed, 2.0));
	float side_shade = (n_abs.x > n_abs.z) ? (v_world_normal.x > 0.0 ? 0.85 : 0.42) : 0.64;
	float height_fade = clamp((v_world_pos.y + 4.0) / 48.0, 0.0, 1.0);
	vec3 hull_col = mix(tower_dark.rgb, tower_light.rgb, clamp(side_shade * 0.58 + facade_var * 0.26 + (1.0 - height_fade) * 0.28, 0.0, 1.0));
	hull_col = mix(hull_col * 0.80, hull_col * 1.12, 1.0 - frame_mask);

	// Irregular low-contrast lit office bays (clustered suites + dark blind lines)
	float above_base = smoothstep(2.0, 4.0, v_world_pos.y);
	float suite_cluster = hash12(vec2(floor(bay_id.x / 3.0), floor(bay_id.y / 2.0)) + vec2(tower_seed * 3.1, 1.7));
	float floor_band = hash12(vec2(floor(bay_id.x / 5.0), bay_id.y) + vec2(tower_seed, 9.3));
	float pane_rand = hash12(bay_id + vec2(3.1 + tower_seed, 7.7));
	float density_mod = (tower_style == 2) ? window_density * 0.48 : window_density;
	float is_lit = step(1.0 - density_mod, pane_rand)
		* step(0.32, suite_cluster * 0.55 + floor_band * 0.45)
		* (1.0 - frame_mask) * is_wall * above_base;

	float blind_line = 0.62 + 0.38 * step(0.45, fract(f.y * 3.0));
	float color_pick = hash12(bay_id + vec2(19.0 + tower_seed, 5.0));
	vec3 win_col = mix(window_teal.rgb, window_amber.rgb, step(0.36, color_pick));
	if (color_pick > 0.90) {
		win_col = window_crimson.rgb;
	}
	float win_dim = (0.38 + 0.46 * hash12(bay_id + vec2(41.0, 13.0))) * blind_line;

	// Heavy twilight-teal atmospheric perspective haze so distant towers separate visibly
	float depth_t = clamp((near_z - v_world_pos.z) / max(1.0, near_z - far_z), 0.0, 1.0);
	float haze_amt = clamp(0.14 + depth_t * 0.56 + (1.0 - height_fade) * 0.12, 0.0, 0.82);

	vec3 base_lit = mix(hull_col, win_col * (0.58 * win_dim), is_lit);
	vec3 final_albedo = mix(base_lit, haze_color.rgb * 0.90, haze_amt);

	// Lifted dark-teal architectural silhouette bounce + warm/teal hazy window glow
	vec3 ambient_lift = mix(final_albedo * 0.30, haze_color.rgb * 0.48, haze_amt);
	vec3 win_emit = win_col * (is_lit * win_dim * window_emission_energy * (1.0 - depth_t * 0.52));

	ALBEDO = final_albedo;
	EMISSION = ambient_lift + win_emit;
	ROUGHNESS = 0.88;
	METALLIC = 0.06;
}
