shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Procedural Coastal Sunrise Metropolis Skyline Shader (Layers 4-5).
// Renders crisp architectural curtain-wall micro-window grids, warm morning lit office windows,
// sky-reflecting glass panes, horizontal floor-slab spandrel bands, vertical structural mullions,
// rooftop mechanical darkening, and strong sunrise coastal mist fade by distance & elevation!
// Guarantees distant buildings read as a misty sunlit coastal city — NEVER solid brown bricks!

uniform vec4 facade_base_col : source_color = vec4(0.32, 0.37, 0.46, 1.0);
uniform vec4 glass_cool_col : source_color = vec4(0.24, 0.34, 0.48, 1.0);
uniform vec4 glass_sky_col : source_color = vec4(0.72, 0.56, 0.54, 1.0);
uniform vec4 office_warm_col : source_color = vec4(1.0, 0.78, 0.46, 1.0);
uniform vec4 mist_low_col : source_color = vec4(0.84, 0.62, 0.52, 1.0);
uniform vec4 mist_high_col : source_color = vec4(0.56, 0.54, 0.68, 1.0);

uniform float floor_height : hint_range(2.0, 6.0) = 3.2;
uniform float bay_width : hint_range(1.4, 4.5) = 2.3;
uniform float lit_density : hint_range(0.05, 0.75) = 0.28;
uniform float mist_start_z : hint_range(80.0, 260.0) = 135.0;
uniform float mist_end_z : hint_range(180.0, 380.0) = 315.0;
uniform float water_y = -2.6;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(127.13, 311.71));
	p += dot(p, p + 41.37);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = abs(v_world_normal);
	bool is_roof = (wn.y >= wn.x && wn.y >= wn.z);

	// Per-building seed from coarse X/Z grid so neighboring towers have distinct facade tints & lighting
	vec2 bldg_id = floor(vec2(v_world_pos.x * 0.065, v_world_pos.z * 0.08));
	float b_seed = hash21(bldg_id);
	vec3 bldg_tint = mix(facade_base_col.rgb * 0.84, facade_base_col.rgb * 1.16, b_seed);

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
		// Occasional mechanical refuge floor (dark louvered band every 10 floors)
		float mech_floor = step(9.0, mod(floor(vert_coord / floor_height), 10.0));
		float window_mask = (1.0 - max(mullion_v, slab_h)) * (1.0 - mech_floor * 0.85);

		// Per-window randomized office state: warm morning lit / sunrise-reflecting glass / dark interior
		vec2 win_id = floor(vec2(horiz_coord / bay_width, vert_coord / floor_height));
		float w_rand = hash21(win_id + bldg_id * 17.3);
		float cluster_rand = hash21(vec2(floor(win_id.x * 0.35), win_id.y) + bldg_id * 7.1);

		// Vertical sky reflection gradient across glass curtain walls
		float height_t = clamp(vert_coord / 68.0, 0.0, 1.0);
		vec3 glass_refl = mix(glass_sky_col.rgb, glass_cool_col.rgb, clamp(height_t * 0.75 + 0.15, 0.0, 1.0));
		// Sunlit east-facing rim reflection
		float sun_catch = clamp(dot(normalize(v_world_normal), normalize(vec3(0.45, 0.25, 0.85))), 0.0, 1.0);
		glass_refl = mix(glass_refl, vec3(0.92, 0.70, 0.54), sun_catch * 0.38 * (0.4 + 0.6 * height_t));

		float is_lit = step(1.0 - lit_density, w_rand * 0.65 + cluster_rand * 0.35) * window_mask;
		// Subtle warm tint variation between golden tungsten and cool cyan-white office floors
		vec3 lit_col = mix(office_warm_col.rgb, vec3(0.78, 0.90, 1.0), step(0.84, w_rand) * 0.55);

		col = mix(bldg_tint * (1.0 - mech_floor * 0.28), glass_refl, window_mask * 0.88);
		col = mix(col, lit_col, is_lit * 0.72);
		emit = lit_col * is_lit * (0.52 + 0.35 * w_rand);

		rough = mix(0.76, 0.14, window_mask);
		metal = mix(0.22, 0.68, window_mask);
	} else {
		// Darkened concrete rooftop deck with subtle mechanical penthouse tone
		col = bldg_tint * 0.64;
		rough = 0.88;
		metal = 0.12;
	}

	// Strong coastal sunrise atmospheric mist fade (distance + sea-level haze band)
	float dist_z = max(0.0, -v_world_pos.z);
	float dist_mist = smoothstep(mist_start_z, mist_end_z, dist_z);
	float elev = max(0.0, v_world_pos.y - water_y);
	float low_sea_mist = (1.0 - smoothstep(0.0, 34.0, elev)) * 0.42;
	float total_mist = clamp(dist_mist * 0.66 + low_sea_mist * (0.45 + 0.55 * dist_mist), 0.18, 0.82);

	vec3 mist_col = mix(mist_low_col.rgb, mist_high_col.rgb, smoothstep(6.0, 62.0, elev));
	col = mix(col, mist_col, total_mist);
	emit *= (1.0 - total_mist * 0.58);

	ALBEDO = col;
	EMISSION = emit + mist_col * total_mist * 0.08;
	ROUGHNESS = clamp(mix(rough, 0.92, total_mist), 0.14, 0.96);
	METALLIC = clamp(metal * (1.0 - total_mist * 0.8), 0.02, 0.72);
}
