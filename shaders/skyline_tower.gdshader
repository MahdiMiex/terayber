shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Atmospheric 3D Mid-Rise & Distant Skyline Tower Shader (Layers 4 & 5):
// - Tiny, sparse, low-contrast warm/cool windows (3x smaller & 50% dimmer than Phase 3F, zero Lego blocks!)
// - Heavy depth-based atmospheric haze blending seamlessly into the active biome fog.

uniform int tower_style : hint_range(0, 3) = 0;
uniform float tower_seed = 0.0;
uniform vec4 tower_dark : source_color = vec4(0.062, 0.105, 0.160, 1.0);
uniform vec4 tower_light : source_color = vec4(0.095, 0.155, 0.228, 1.0);
uniform vec4 haze_color : source_color = vec4(0.094, 0.173, 0.259, 1.0);
uniform vec4 window_amber : source_color = vec4(0.820, 0.540, 0.260, 1.0);
uniform vec4 window_teal : source_color = vec4(0.260, 0.560, 0.600, 1.0);
uniform vec4 window_crimson : source_color = vec4(0.680, 0.240, 0.240, 1.0);
uniform float window_density : hint_range(0.0, 0.45) = 0.12;
uniform float window_emission_energy : hint_range(0.0, 0.9) = 0.20;
uniform float near_z = -22.0;
uniform float far_z = -84.0;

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

	// Tiny, fine architectural bay sizing (~3x smaller than old Lego blocks)
	vec2 bay_size = vec2(0.62, 0.54);
	if (tower_style == 1) {
		bay_size = vec2(0.78, 0.58);
	} else if (tower_style == 2) {
		bay_size = vec2(0.98, 0.72);
	} else if (tower_style == 3) {
		bay_size = vec2(0.52, 0.48);
	}

	vec2 bay_uv = vec2((horiz_coord + tower_seed * 13.7) / bay_size.x, v_world_pos.y / bay_size.y);
	vec2 bay_id = floor(bay_uv);
	vec2 f = fract(bay_uv);

	float pilaster = step(f.x, 0.24) + step(0.76, f.x);
	float spandrel = step(f.y, 0.30) + step(0.84, f.y);
	if (tower_style == 0) {
		float mech_floor = step(0.5, step(6.0, mod(bay_id.y + floor(tower_seed), 8.0)));
		spandrel = clamp(spandrel + mech_floor, 0.0, 1.0);
	} else if (tower_style == 2) {
		pilaster = step(f.x, 0.28) + step(0.72, f.x);
		spandrel = step(f.y, 0.40) + step(0.70, f.y);
	}
	float frame_mask = clamp(max(pilaster, spandrel), 0.0, 1.0);

	float facade_var = hash12(floor(vec2(horiz_coord / 7.5, v_world_pos.y / 9.0)) + vec2(tower_seed, 2.0));
	float side_shade = (n_abs.x > n_abs.z) ? (v_world_normal.x > 0.0 ? 0.82 : 0.40) : 0.62;
	float height_fade = clamp((v_world_pos.y + 4.0) / 48.0, 0.0, 1.0);
	vec3 hull_col = mix(tower_dark.rgb, tower_light.rgb, clamp(side_shade * 0.55 + facade_var * 0.25 + (1.0 - height_fade) * 0.25, 0.0, 1.0));
	hull_col = mix(hull_col * 0.86, hull_col * 1.08, 1.0 - frame_mask);

	// Sparse, muted, softly glowing micro-windows (zero blinding neon squares)
	float above_base = smoothstep(2.0, 4.5, v_world_pos.y);
	float suite_cluster = hash12(vec2(floor(bay_id.x / 4.0), floor(bay_id.y / 3.0)) + vec2(tower_seed * 3.1, 1.7));
	float floor_band = hash12(vec2(floor(bay_id.x / 6.0), bay_id.y) + vec2(tower_seed, 9.3));
	float pane_rand = hash12(bay_id + vec2(3.1 + tower_seed, 7.7));
	float density_mod = (tower_style == 2) ? window_density * 0.45 : window_density;
	float is_lit = step(1.0 - density_mod, pane_rand)
		* step(0.46, suite_cluster * 0.55 + floor_band * 0.45)
		* (1.0 - frame_mask) * is_wall * above_base;

	// Soft interior pane gradient instead of sharp hard square
	float soft_pane = smoothstep(0.0, 0.14, min(f.x - 0.24, 0.76 - f.x)) * smoothstep(0.0, 0.14, min(f.y - 0.30, 0.84 - f.y));
	float color_pick = hash12(bay_id + vec2(19.0 + tower_seed, 5.0));
	vec3 win_col = mix(window_teal.rgb, window_amber.rgb, step(0.28, color_pick));
	if (color_pick > 0.93) {
		win_col = window_crimson.rgb;
	}
	float win_dim = (0.32 + 0.42 * hash12(bay_id + vec2(41.0, 13.0))) * soft_pane;

	float depth_t = clamp((near_z - v_world_pos.z) / max(1.0, near_z - far_z), 0.0, 1.0);
	float haze_amt = clamp(0.28 + depth_t * 0.56 + (1.0 - height_fade) * 0.12, 0.0, 0.88);

	vec3 base_lit = mix(hull_col, win_col * (0.48 * win_dim), is_lit);
	vec3 final_albedo = mix(base_lit, haze_color.rgb * 0.92, haze_amt);

	vec3 ambient_lift = mix(final_albedo * 0.22, haze_color.rgb * 0.42, haze_amt);
	vec3 win_emit = win_col * (is_lit * win_dim * window_emission_energy * (1.0 - depth_t * 0.65));

	ALBEDO = final_albedo;
	EMISSION = ambient_lift + win_emit;
	ROUGHNESS = 0.90;
	METALLIC = 0.05;
}
