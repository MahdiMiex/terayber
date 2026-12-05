shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Layer C Towering Megacity Skyscraper Shader:
// - Distinct dark indigo-slate building masses (#0a121c .. #121f2e) with subtle distance haze
// - Architectural structural pilasters, floor spandrels, and recessed lit window grids
//   integrated strictly inside vertical facade bays (zero floating detached squares)

uniform vec4 tower_dark : source_color = vec4(0.039, 0.071, 0.110, 1.0);   // #0a121c
uniform vec4 tower_light : source_color = vec4(0.071, 0.122, 0.180, 1.0);  // #121f2e
uniform vec4 haze_color : source_color = vec4(0.094, 0.165, 0.231, 1.0);   // #182a3b
uniform vec4 window_amber : source_color = vec4(0.840, 0.540, 0.250, 1.0);
uniform vec4 window_teal : source_color = vec4(0.240, 0.570, 0.610, 1.0);
uniform float window_density : hint_range(0.05, 0.60) = 0.26;
uniform float window_emission_energy : hint_range(0.0, 1.5) = 0.52;
uniform float near_z = -24.0;
uniform float far_z = -66.0;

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

	// Architectural bay grid (1.6m wide bays x 1.35m tall floors)
	vec2 bay_uv = vec2(horiz_coord / 1.55, v_world_pos.y / 1.35);
	vec2 bay_id = floor(bay_uv);
	vec2 f = fract(bay_uv);

	// Structural vertical pilasters & horizontal floor spandrel bands
	float pilaster = step(f.x, 0.18) + step(0.82, f.x);
	float spandrel = step(f.y, 0.24) + step(0.86, f.y);
	float frame_mask = clamp(max(pilaster, spandrel), 0.0, 1.0);

	// Macro facade paneling + subtle upward vertical silhouette gradient + side-face rim separation
	float facade_var = hash12(floor(vec2(horiz_coord / 7.5, v_world_pos.y / 8.0)));
	float side_shade = (n_abs.x > n_abs.z) ? (v_world_normal.x > 0.0 ? 0.85 : 0.45) : 0.65;
	float height_fade = clamp((v_world_pos.y + 2.0) / 36.0, 0.0, 1.0);
	vec3 hull_col = mix(tower_dark.rgb, tower_light.rgb, clamp(side_shade * 0.65 + facade_var * 0.25 + (1.0 - height_fade) * 0.25, 0.0, 1.0));
	hull_col = mix(hull_col * 0.82, hull_col * 1.12, 1.0 - frame_mask);

	// Subtle architectural window grid strictly inside recessed wall bays (above street Y=2)
	float above_base = smoothstep(1.8, 3.0, v_world_pos.y);
	float floor_band = hash12(vec2(floor(bay_id.x / 4.0), bay_id.y));
	float suite_on = step(0.36, floor_band);
	float pane_rand = hash12(bay_id + vec2(3.1, 7.7));
	float is_lit = step(1.0 - window_density, pane_rand) * suite_on * (1.0 - frame_mask) * is_wall * above_base;

	// Subtle horizontal blinds / double-pane divider inside each lit office bay
	float blind_line = 0.72 + 0.28 * step(0.45, fract(f.y * 3.0));
	float color_pick = hash12(bay_id + vec2(19.0, 5.0));
	vec3 win_col = mix(window_teal.rgb, window_amber.rgb, step(0.34, color_pick));
	float win_dim = (0.52 + 0.48 * hash12(bay_id + vec2(41.0, 13.0))) * blind_line;

	// Distance haze tinting along -Z so towers separate cleanly by depth tier
	float depth_t = clamp((near_z - v_world_pos.z) / max(1.0, near_z - far_z), 0.0, 1.0);
	float haze_amt = depth_t * 0.48;

	// Lift base visibility slightly via ambient city bounce so towers NEVER collapse to #000000
	vec3 base_lit = mix(hull_col, win_col * (0.45 * win_dim), is_lit);
	vec3 final_albedo = mix(base_lit, haze_color.rgb * 0.65, haze_amt);

	// Subtle ambient silhouette separation + restrained window glow fading into distance haze
	vec3 ambient_lift = final_albedo * (0.28 + (1.0 - height_fade) * 0.14);
	vec3 win_emit = win_col * (is_lit * win_dim * window_emission_energy * (1.0 - depth_t * 0.55));

	ALBEDO = final_albedo;
	EMISSION = ambient_lift + win_emit;
	ROUGHNESS = 0.86;
	METALLIC = 0.08;
}
