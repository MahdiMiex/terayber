shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Multi-Row Coastal Sunrise Metropolis Skyline Shader (10 Depth Tiers, Z = -178 .. -254).
// Supports MultiMeshInstance3D per-instance COLOR tinting & world-space architectural curtain-wall
// micro-window grids, warm morning lit office windows, sky-reflecting glass panes, horizontal floor-slab
// spandrel bands, vertical mullions, rooftop darkening, and depth-stratified sunrise mist fade!

uniform vec4 facade_base_col : source_color = vec4(0.32, 0.37, 0.46, 1.0);
uniform vec4 glass_cool_col : source_color = vec4(0.22, 0.33, 0.48, 1.0);
uniform vec4 glass_sky_col : source_color = vec4(0.76, 0.58, 0.54, 1.0);
uniform vec4 office_warm_col : source_color = vec4(1.0, 0.78, 0.46, 1.0);
uniform vec4 mist_low_col : source_color = vec4(0.84, 0.62, 0.52, 1.0);
uniform vec4 mist_high_col : source_color = vec4(0.54, 0.52, 0.68, 1.0);

uniform float floor_height : hint_range(2.0, 6.0) = 3.2;
uniform float bay_width : hint_range(1.4, 4.5) = 2.3;
uniform float lit_density : hint_range(0.05, 0.75) = 0.28;
uniform float mist_start_z : hint_range(80.0, 260.0) = 165.0;
uniform float mist_end_z : hint_range(180.0, 380.0) = 285.0;
uniform float water_y = -2.6;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_inst_col;

float hash21(vec2 p) {
	p = fract(p * vec2(127.13, 311.71));
	p += dot(p, p + 41.37);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_inst_col = COLOR.rgb;
}

void fragment() {
	vec3 wn = abs(v_world_normal);
	bool is_roof = (wn.y >= wn.x && wn.y >= wn.z);

	// Per-building seed from coarse X/Z grid combined with MultiMesh per-instance COLOR!
	vec2 bldg_id = floor(vec2(v_world_pos.x * 0.072, v_world_pos.z * 0.11));
	float b_seed = hash21(bldg_id);
	vec3 inst_tint = mix(vec3(1.0), v_inst_col, 0.85);
	vec3 bldg_tint = facade_base_col.rgb * inst_tint * mix(0.82, 1.18, b_seed);

	vec3 col = bldg_tint;
	vec3 emit = vec3(0.0);
	float rough = 0.78;
	float metal = 0.24;

	if (!is_roof) {
		float horiz_coord = (wn.x >= wn.z) ? v_world_pos.z : v_world_pos.x;
		float vert_coord = v_world_pos.y - water_y;

		// Architectural floor-slab spandrels & vertical curtain-wall mullions
		float fx = fract(horiz_coord / bay_width);
		float fy = fract(vert_coord / floor_height);

		float mullion_v = 1.0 - (smoothstep(0.09, 0.14, fx) * (1.0 - smoothstep(0.86, 0.91, fx)));
		float slab_h = 1.0 - (smoothstep(0.16, 0.22, fy) * (1.0 - smoothstep(0.76, 0.82, fy)));
		// Occasional mechanical refuge floor (dark louvered band every 9 floors)
		float mech_floor = step(8.0, mod(floor(vert_coord / floor_height), 9.0));
		float window_mask = (1.0 - max(mullion_v, slab_h)) * (1.0 - mech_floor * 0.85);

		// Per-window randomized office state: warm morning lit / sunrise-reflecting glass / dark interior
		vec2 win_id = floor(vec2(horiz_coord / bay_width, vert_coord / floor_height));
		float w_rand = hash21(win_id + bldg_id * 17.3);
		float cluster_rand = hash21(vec2(floor(win_id.x * 0.35), win_id.y) + bldg_id * 7.1);

		// Vertical sky reflection gradient across glass curtain walls
		float height_t = clamp(vert_coord / 74.0, 0.0, 1.0);
		vec3 glass_refl = mix(glass_sky_col.rgb * 0.72, glass_cool_col.rgb * 0.86, clamp(height_t * 0.72 + 0.18, 0.0, 1.0));
		// Sunlit east/southeast-facing sunrise rim catch
		float sun_catch = clamp(dot(normalize(v_world_normal), normalize(vec3(0.55, 0.26, 0.78))), 0.0, 1.0);
		glass_refl = mix(glass_refl, vec3(0.88, 0.64, 0.48), sun_catch * 0.36 * (0.35 + 0.65 * height_t));

		// Tasteful early-morning office lighting (most windows dark/reflective in coastal sunrise, subtle warm pockets!)
		float is_lit = step(1.0 - lit_density * 0.58, w_rand * 0.64 + cluster_rand * 0.36) * window_mask;
		vec3 lit_col = mix(office_warm_col.rgb, vec3(0.76, 0.88, 1.0), step(0.84, w_rand) * 0.45);

		col = mix(bldg_tint * (1.0 - mech_floor * 0.32), glass_refl, window_mask * 0.82);
		col = mix(col, lit_col, is_lit * 0.52);
		emit = lit_col * is_lit * (0.22 + 0.20 * w_rand);

		rough = mix(0.76, 0.16, window_mask);
		metal = mix(0.22, 0.62, window_mask);
	} else {
		// Darkened concrete rooftop deck
		col = bldg_tint * 0.60;
		rough = 0.88;
		metal = 0.12;
	}

	// Depth-stratified coastal sunrise atmospheric mist:
	// Front waterfront rows (Z = -178..-194) read dark & grounded; deep skyscrapers (Z = -234..-254) melt softly into golden-violet horizon mist!
	float dist_z = max(0.0, -v_world_pos.z);
	float dist_mist = smoothstep(mist_start_z, mist_end_z, dist_z);
	float elev = max(0.0, v_world_pos.y - water_y);
	float low_sea_mist = (1.0 - smoothstep(0.0, 30.0, elev)) * 0.36;
	float total_mist = clamp(dist_mist * 0.74 + low_sea_mist * (0.28 + 0.72 * dist_mist), 0.10, 0.80);

	vec3 mist_col = mix(mist_low_col.rgb, mist_high_col.rgb, smoothstep(8.0, 72.0, elev));
	col = mix(col, mist_col, total_mist);
	emit *= (1.0 - total_mist * 0.56);

	ALBEDO = col;
	EMISSION = emit + mist_col * total_mist * 0.075;
	ROUGHNESS = clamp(mix(rough, 0.92, total_mist), 0.14, 0.96);
	METALLIC = clamp(metal * (1.0 - total_mist * 0.8), 0.02, 0.70);
}
