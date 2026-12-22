shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — High-Contrast Reflective Glass-and-Steel Coastal Metropolis Skyline Shader.
// Replaces flat pale-blue matte blocks with crisp modern skyscrapers (Hong Kong / Shanghai / Sydney):
// deep dark slate-navy reflective glass curtain-wall ribbons (roughness 0.06..0.14, metallic 0.35..0.65),
// per-pane micro-tilt sky/cloud Fresnel reflections + sparkling golden-white morning sun glints,
// architectural concrete-ribbed & anodized-steel variety, recessed shadow spandrels & clean depth!

uniform vec4 facade_base_col : source_color = vec4(0.32, 0.38, 0.46, 1.0);
uniform vec4 glass_cool_col : source_color = vec4(0.04, 0.10, 0.18, 1.0);
uniform vec4 glass_sky_col : source_color = vec4(0.24, 0.52, 0.78, 1.0);
uniform vec4 office_warm_col : source_color = vec4(1.0, 0.91, 0.72, 1.0);
uniform vec4 mist_low_col : source_color = vec4(0.58, 0.76, 0.90, 1.0);
uniform vec4 mist_high_col : source_color = vec4(0.46, 0.68, 0.86, 1.0);
uniform vec3 sun_dir = vec3(0.7404, 0.4703, 0.4803);

uniform float floor_height : hint_range(2.0, 6.0) = 3.2;
uniform float bay_width : hint_range(1.4, 4.5) = 2.3;
uniform float lit_density : hint_range(0.05, 0.75) = 0.24;
uniform float mist_start_z : hint_range(80.0, 260.0) = 175.0;
uniform float mist_end_z : hint_range(180.0, 380.0) = 320.0;
uniform float water_y = -2.6;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_inst_col;

float hash21(vec2 p) {
	p = fract(p * vec2(127.13, 311.71));
	p += dot(p, p + 41.37);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_inst_col = COLOR.rgb;
}

void fragment() {
	vec3 wn = abs(v_world_normal);
	vec3 N = normalize(v_world_normal);
	bool is_roof = (wn.y >= wn.x && wn.y >= wn.z);

	// Distinct per-building architectural archetype (Glass Curtain-Wall / Dark Anodized / Concrete-Ribbed)
	vec2 bldg_id = floor(vec2(v_world_pos.x * 0.075, v_world_pos.z * 0.11));
	float b_seed = hash21(bldg_id);
	float style_seed = hash21(bldg_id + vec2(37.2, 19.8));
	bool is_glass_tower = (style_seed < 0.58);
	bool is_dark_anodized = (style_seed >= 0.78);

	vec3 inst_tint = mix(vec3(1.0), v_inst_col, 0.70);
	vec3 bldg_tint = facade_base_col.rgb * inst_tint * mix(0.62, 1.06, b_seed);
	if (is_dark_anodized) {
		bldg_tint *= vec3(0.36, 0.40, 0.48);
	} else if (is_glass_tower) {
		bldg_tint *= vec3(0.44, 0.52, 0.62);
	} else {
		// Sunlit modernist concrete-ribbed tower with crisp dark recessed glass strips
		bldg_tint *= vec3(1.12, 1.08, 1.02);
	}

	vec3 col = bldg_tint;
	vec3 emit = vec3(0.0);
	float rough = 0.74;
	float metal = 0.28;
	float ao_val = 1.0;

	if (!is_roof) {
		float horiz_coord = (wn.x >= wn.z) ? v_world_pos.z : v_world_pos.x;
		float vert_coord = v_world_pos.y - water_y;

		// Bold legible architectural ribbon spacing (readable even at 220m distance!)
		float eff_bay = is_glass_tower ? (bay_width * 1.18) : (bay_width * 1.28);
		float eff_flr = mix(floor_height * 1.05, floor_height * 1.28, fract(b_seed * 7.3));

		float fx = fract(horiz_coord / eff_bay);
		float fy = fract(vert_coord / eff_flr);
		vec2 win_id = floor(vec2(horiz_coord / eff_bay, vert_coord / eff_flr));

		// Glass curtain-wall towers have continuous wide horizontal dark glass ribbons; concrete towers have strong vertical piers!
		float m_w = is_glass_tower ? 0.05 : 0.18;
		float s_w = is_glass_tower ? 0.14 : 0.22;
		float mullion_v = 1.0 - (smoothstep(m_w, m_w + 0.035, fx) * (1.0 - smoothstep(1.0 - m_w - 0.035, 1.0 - m_w, fx)));
		float slab_h = 1.0 - (smoothstep(s_w, s_w + 0.045, fy) * (1.0 - smoothstep(1.0 - s_w - 0.04, 1.0 - s_w, fy)));

		// Deep recessed shadow overhang band under each floor spandrel
		float spandrel_shadow = smoothstep(0.68, 0.78, fy) * (1.0 - smoothstep(0.84, 0.90, fy));

		// Dark louvered mechanical refuge floor every 9-10 stories (breaks up tower height!)
		float mech_period = is_glass_tower ? 10.0 : 8.0;
		float mech_floor = step(mech_period - 1.0, mod(floor(vert_coord / eff_flr), mech_period));
		float window_mask = (1.0 - max(mullion_v * (is_glass_tower ? 0.65 : 1.0), slab_h)) * (1.0 - mech_floor * 0.94);

		float w_rand = hash21(win_id + bldg_id * 17.3);
		float cluster_rand = hash21(vec2(floor(win_id.x * 0.35), win_id.y) + bldg_id * 7.1);
		float floor_band = hash21(vec2(bldg_id.x * 3.1, win_id.y));

		// Per-pane micro-tilt so sunlit glass facades catch individual sparkling sun & cloud reflections!
		vec3 pane_tilt = vec3((w_rand - 0.5) * 0.22, (cluster_rand - 0.5) * 0.14, (hash21(win_id * 2.3) - 0.5) * 0.18);
		vec3 glass_N = normalize(N + pane_tilt);

		vec3 cam_wpos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 view_w = normalize(cam_wpos - v_world_pos);
		vec3 sdir = normalize(sun_dir);

		// Rich Fresnel Coastal Sky + Sunlit Cloud Reflection mirrored across skyscraper glass!
		float ndv = clamp(dot(glass_N, view_w), 0.0, 1.0);
		float fresnel = clamp(0.18 + 0.82 * pow(1.0 - ndv, 2.6), 0.18, 0.96);
		vec3 refl_dir = reflect(-view_w, glass_N);

		// Diagonal reflected sky gradient + bright drifting coastal cloud bands across glass curtain walls!
		float refl_elev = clamp(refl_dir.y * 0.55 + 0.38 + (vert_coord / 90.0) * 0.25, 0.0, 1.0);
		vec3 sky_refl = mix(vec3(0.28, 0.54, 0.80), vec3(0.06, 0.22, 0.50), pow(refl_elev, 0.80));
		float cloud_band = smoothstep(0.42, 0.72, value_noise(vec2(v_world_pos.x * 0.048 + v_world_pos.y * 0.022, v_world_pos.y * 0.055) + vec2(TIME * 0.015, 0.0)));
		sky_refl = mix(sky_refl, vec3(0.98, 0.95, 0.86), cloud_band * 0.65);

		// Crisp Directional Golden Morning Sun Specular Glints shimmering off angled glass panes!
		vec3 half_v = normalize(sdir + view_w);
		float ndh = max(dot(glass_N, half_v), 0.0);
		float face_sun_catch = clamp(dot(N, sdir), 0.0, 1.0);
		float sun_sparkle = pow(ndh, 28.0) * (0.45 + 1.85 * step(0.68, w_rand)) * (0.35 + 0.65 * face_sun_catch);
		float sun_sheen = pow(ndh, 8.0) * 0.32 * face_sun_catch;

		// Deep dark slate-navy / emerald-tinted glass interior + subtle office blinds
		vec3 glass_base = glass_cool_col.rgb * mix(vec3(0.75, 0.95, 1.15), vec3(0.85, 1.08, 1.02), fract(b_seed * 3.7));
		float blind_h = step(0.45 + 0.38 * w_rand, fy);
		vec3 interior_col = mix(glass_base * 0.55, vec3(0.18, 0.24, 0.30), blind_h * 0.45 * step(0.38, floor_band));

		// High contrast: dark slate-navy glass base reflecting crisp azure sky + sunlit clouds!
		vec3 glass_final = mix(interior_col, sky_refl, fresnel * (is_glass_tower ? 0.64 : 0.46));
		glass_final += vec3(1.0, 0.92, 0.74) * sun_sheen;

		// Occasional subtle lit office bays
		float is_lit = step(1.0 - lit_density * 0.48, w_rand * 0.58 + cluster_rand * 0.42) * window_mask;
		vec3 lit_col = mix(office_warm_col.rgb, vec3(0.86, 0.94, 1.0), step(0.60, w_rand));

		// Architectural spandrel & structural frame (crisp dark contrast on mechanical floors & mullions!)
		vec3 frame_col = bldg_tint * (1.0 - mech_floor * 0.62) * (1.0 - spandrel_shadow * 0.48);
		col = mix(frame_col, glass_final, window_mask * 0.96);
		col = mix(col, lit_col, is_lit * 0.26);

		// Crisp HDR golden sun glints on sunlit glass skyscrapers (catches ACES glow cleanly!)
		emit = vec3(1.0, 0.93, 0.78) * sun_sparkle * window_mask * (is_glass_tower ? 0.95 : 0.55);
		emit += lit_col * is_lit * (0.10 + 0.14 * w_rand);

		// Real PBR reflective glass (roughness 0.06..0.14, metallic 0.35..0.65)
		float glass_rough = mix(0.06, 0.14, w_rand);
		float glass_metal = is_glass_tower ? mix(0.48, 0.65, w_rand) : mix(0.35, 0.52, w_rand);
		rough = mix(is_dark_anodized ? 0.38 : 0.72, glass_rough, window_mask);
		metal = mix(is_dark_anodized ? 0.68 : 0.18, glass_metal, window_mask);
		ao_val = 1.0 - spandrel_shadow * 0.48 - mech_floor * 0.40;
	} else {
		float hvac = step(0.68, value_noise(v_world_pos.xz * 0.45));
		col = bldg_tint * mix(0.36, 0.50, hvac);
		rough = 0.88;
		metal = 0.18;
	}

	// Restrained blue-silver coastal atmospheric depth (Environment fog already adds aerial depth — ZERO chalky washout!)
	float dist_z = max(0.0, -v_world_pos.z);
	float dist_mist = smoothstep(mist_start_z, mist_end_z, dist_z);
	float elev = max(0.0, v_world_pos.y - water_y);
	float low_sea_mist = (1.0 - smoothstep(0.0, 22.0, elev)) * 0.14;
	float total_mist = clamp(dist_mist * 0.16 + low_sea_mist * (0.12 + 0.45 * dist_mist), 0.0, 0.20);

	vec3 mist_col = mix(mist_low_col.rgb, mist_high_col.rgb, smoothstep(8.0, 72.0, elev));
	col = mix(col, mist_col, total_mist);
	emit *= (1.0 - total_mist * 0.22);

	ALBEDO = col;
	AO = clamp(ao_val, 0.30, 1.0);
	EMISSION = emit;
	ROUGHNESS = clamp(rough, 0.06, 0.92);
	METALLIC = clamp(metal, 0.10, 0.72);
	SPECULAR = 0.92;
}
