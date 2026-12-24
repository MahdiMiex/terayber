shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Enriched Sunlit Maritime Ship Hull PBR Shader (PaintedMetal004).
// Uses smooth triplanar-blended world-scale UVs (ZERO stretched vertical streaks on flared bows!),
// sharpened welded steel hull-plate lap & butt seams, realistic subtle salt-spray/waterline patina
// along the crimson-to-navy boot-top stripe, crisp white draft numbers + Plimsoll & hull lettering
// markings, luminous cool sky-blue shadow fill, and glossy dark-tinted reflective bridge glass!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 hull_tint : source_color = vec4(0.11, 0.137, 0.176, 1.0); // Deep matte marine charcoal-navy (#1c232d)
uniform vec4 upper_tint : source_color = vec4(0.84, 0.87, 0.90, 1.0);
uniform vec4 glass_tint : source_color = vec4(0.05, 0.12, 0.21, 1.0);
uniform vec4 haze_color : source_color = vec4(0.70, 0.85, 0.95, 1.0);

uniform float hull_mode : hint_range(0.0, 2.0) = 0.0; // 0 = cargo steel hull, 1 = cruise liner, 2 = bridge superstructure
uniform float tex_scale : hint_range(0.05, 1.5) = 0.38;
uniform float waterline_y : hint_range(-5.0, 2.0) = -2.60;
uniform float salt_weathering : hint_range(0.0, 1.0) = 0.28;
uniform float mist_strength : hint_range(0.0, 1.0) = 0.12;
uniform float normal_depth : hint_range(0.0, 3.0) = 1.35;
uniform float deck_spacing : hint_range(0.8, 4.0) = 1.65;
uniform float mobile_fast_shader : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise_lut : filter_linear_mipmap, repeat_enable;

varying vec3 v_world_pos;
varying vec3 v_obj_pos;
varying vec3 v_local_pos;
varying vec3 v_local_normal;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(129.31, 357.93));
	p += dot(p, p + 43.17);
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
	v += 0.54 * value_noise(p);
	p = R * p * 2.1 + vec2(5.1, 8.7);
	v += 0.30 * value_noise(p);
	p = R * p * 2.08 + vec2(11.3, 2.9);
	v += 0.16 * value_noise(p);
	return v;
}

void vertex() {
	vec3 scl = vec3(
		length(MODEL_MATRIX[0].xyz),
		length(MODEL_MATRIX[1].xyz),
		length(MODEL_MATRIX[2].xyz)
	);
	v_local_pos = VERTEX;
	v_obj_pos = VERTEX * scl;
	v_local_normal = normalize(NORMAL);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = abs(v_world_normal);
	vec3 ln = abs(v_local_normal);
	bool is_top = (wn.y >= wn.x && wn.y >= wn.z);

	// Smooth non-stretched metric hull-surface UVs (blends X/Z seamlessly across curved flared bows!)
	vec2 uv_zface = vec2(v_obj_pos.x, -v_obj_pos.y);
	vec2 uv_xface = vec2(v_obj_pos.z, -v_obj_pos.y);
	vec2 uv_top   = v_obj_pos.xz;
	vec3 w_tri = pow(max(ln, vec3(0.001)), vec3(4.0));
	w_tri /= (w_tri.x + w_tri.y + w_tri.z);

	vec2 tri_uv = is_top ? uv_top : vec2(
		(v_obj_pos.x * w_tri.z + v_obj_pos.z * w_tri.x) / max(w_tri.x + w_tri.z, 0.001),
		-v_obj_pos.y
	);

	vec3 tex_alb;
	vec3 tex_nrm;
	float tex_rgh;
	float tex_met;
	float micro_wear;
	vec4 mobile_lut = vec4(0.5);

	if (mobile_fast_shader > 0.5) {
		// Mobile fast path: dominant-axis single-plane PBR sampling (4 taps instead of 12) + 1 Noise LUT tap
		vec2 p_uv = tri_uv * tex_scale;
		tex_alb = texture(albedo_tex, p_uv).rgb;
		tex_nrm = texture(normal_tex, p_uv).rgb;
		tex_rgh = texture(rough_tex, p_uv).r;
		tex_met = texture(metal_tex, p_uv).r;
		mobile_lut = texture(noise_lut, tri_uv * 0.055 + vec2(0.19, 0.43));
		micro_wear = mix(0.20, 0.82, mobile_lut.r);
	} else {
		// Desktop PC exact original 3-plane triplanar PBR path (100% parity)
		tex_alb = texture(albedo_tex, uv_zface * tex_scale).rgb * w_tri.z
				+ texture(albedo_tex, uv_xface * tex_scale).rgb * w_tri.x
				+ texture(albedo_tex, uv_top   * tex_scale).rgb * w_tri.y;
		tex_nrm = texture(normal_tex, uv_zface * tex_scale).rgb * w_tri.z
				+ texture(normal_tex, uv_xface * tex_scale).rgb * w_tri.x
				+ texture(normal_tex, uv_top   * tex_scale).rgb * w_tri.y;
		tex_rgh = texture(rough_tex, uv_zface * tex_scale).r * w_tri.z
				+ texture(rough_tex, uv_xface * tex_scale).r * w_tri.x
				+ texture(rough_tex, uv_top   * tex_scale).r * w_tri.y;
		tex_met = texture(metal_tex, uv_zface * tex_scale).r * w_tri.z
				+ texture(metal_tex, uv_xface * tex_scale).r * w_tri.x
				+ texture(metal_tex, uv_top   * tex_scale).r * w_tri.y;
		micro_wear = fbm2(tri_uv * 0.28 + vec2(2.7, 8.1));
	}

	float lum = dot(tex_alb, vec3(0.299, 0.587, 0.114));

	// Sharpened welded steel hull-plate strake seams (staggered naval plate grid with subtle oil-canning!)
	float row_id = floor(tri_uv.y * 0.78);
	float stagger_x = fract(row_id * 0.5) * 0.5;
	vec2 plate_coord = vec2(tri_uv.x * 0.30 + stagger_x, tri_uv.y * 0.78);
	float plate_v = 1.0 - smoothstep(0.006, 0.022, abs(fract(plate_coord.x) - 0.5));
	float plate_h = 1.0 - smoothstep(0.010, 0.032, abs(fract(plate_coord.y) - 0.5));
	// Highlight lip just above horizontal weld seam for tactile welded-plate relief
	float weld_hl = (1.0 - smoothstep(0.018, 0.050, abs(fract(plate_coord.y) - 0.53))) * 0.10;
	float plate_seam = max(plate_v * 0.65, plate_h);
	float plate_var = (hash21(floor(plate_coord)) - 0.5) * 0.11;

	// Rich painted marine steel with welded strake plate variation
	vec3 col = hull_tint.rgb * (0.80 + 0.34 * lum + plate_var) * (0.92 + 0.15 * micro_wear);
	col = col * (1.0 - plate_seam * 0.28) + col * weld_hl;

	float rough = clamp(tex_rgh * 0.36 + 0.40 + plate_var * 0.22, 0.34, 0.78);
	float metal = clamp(mix(0.24, 0.50, tex_met), 0.20, 0.56);
	float ao_val = 1.0 - plate_seam * 0.26;
	vec3 emit = vec3(0.0);

	if (hull_mode > 0.5 && hull_mode < 1.5) {
		// MODE 1: Luxury Cruise Liner Hull & Tiered Reflective Glass Decks
		col = mix(hull_tint.rgb, upper_tint.rgb, smoothstep(1.2, 2.6, v_local_pos.y));
		col *= (0.84 + 0.24 * lum) * (1.0 - plate_seam * 0.10);
		if (!is_top) {
			float deck_u = fract(v_local_pos.y / max(deck_spacing, 0.6));
			float glass_band = smoothstep(0.24, 0.30, deck_u) * (1.0 - smoothstep(0.68, 0.74, deck_u));
			float overhang_shadow = smoothstep(0.66, 0.76, deck_u) * (1.0 - smoothstep(0.84, 0.92, deck_u));
			float div_line = 1.0 - smoothstep(0.03, 0.08, abs(fract(tri_uv.x * 0.58) - 0.5));

			vec2 cab_id = floor(vec2(tri_uv.x * 0.58, v_local_pos.y / max(deck_spacing, 0.6)));
			float cab_h = hash21(cab_id);
			float lit_cab = step(0.76, cab_h) * glass_band * (1.0 - div_line);

			vec3 balc_col = mix(glass_tint.rgb, vec3(0.24, 0.42, 0.60), 0.30 * (1.0 - deck_u));
			col = mix(col, balc_col, glass_band * 0.90);
			col = mix(col, upper_tint.rgb * 0.86, div_line * glass_band * 0.78);
			col *= (1.0 - overhang_shadow * 0.28);
			rough = mix(rough, 0.07, glass_band * 0.92);
			metal = mix(metal, 0.30, glass_band * 0.82);
			emit = vec3(1.0, 0.84, 0.58) * lit_cab * 0.22;
		} else {
			col *= vec3(0.82, 0.80, 0.76);
		}
	} else {
		// MODE 0 (Cargo Steel Hull) & MODE 2 (Bridge Superstructure)
		// Subtle maritime salt-air & scupper weathering
		float subtle_wear = smoothstep(0.58, 0.90, micro_wear) * salt_weathering * 0.28;
		col = mix(col, col * vec3(1.08, 1.04, 0.98) + vec3(0.04, 0.035, 0.028), subtle_wear);

		// Crisp white painted naval draft marks, Plimsoll load-line circle & hull lettering on cargo hulls!
		if (hull_mode < 0.5 && !is_top) {
			float h_above_water = v_world_pos.y - waterline_y;

			// Vertical draft measurement ticks along forward, midship & aft stations
			float draft_station = 1.0 - smoothstep(0.010, 0.032, abs(fract(tri_uv.x * 0.072 + 0.18) - 0.5));
			float draft_ticks = step(0.54, fract(h_above_water * 3.1));
			float draft_band = smoothstep(0.30, 0.55, h_above_water) * (1.0 - smoothstep(3.4, 3.8, h_above_water));
			float draft_mark = draft_station * draft_ticks * draft_band;

			// Midships Plimsoll circle-and-line load mark near the crimson/navy boot-top transition
			vec2 plim_d = vec2(v_local_pos.x * 0.9, h_above_water - 3.35);
			float plim_r = length(plim_d);
			float plim_ring = smoothstep(0.28, 0.34, plim_r) * (1.0 - smoothstep(0.42, 0.48, plim_r));
			float plim_bar = (1.0 - smoothstep(0.05, 0.09, abs(plim_d.y))) * (1.0 - smoothstep(0.58, 0.66, abs(plim_d.x)));
			float plimsoll = clamp(plim_ring + plim_bar, 0.0, 1.0);

			// Bold white maritime fleet name stencil blocks along upper mid-hull freeboard (Y ~ +4.8..+5.7 above water)
			float name_y = (1.0 - smoothstep(0.28, 0.40, abs(h_above_water - 5.15)));
			float name_span = (1.0 - smoothstep(6.2, 7.6, abs(v_local_pos.x - 2.0)));
			float letter_cells = step(0.26, fract(v_local_pos.x * 1.15)) * step(0.18, hash21(floor(vec2(v_local_pos.x * 1.15, 3.7))));
			float hull_name = name_y * name_span * letter_cells;

			float paint_chip = mobile_fast_shader > 0.5
				? smoothstep(0.18, 0.52, mobile_lut.b)
				: smoothstep(0.18, 0.52, value_noise(tri_uv * 2.4));
			float all_marks = clamp((draft_mark * 0.85 + plimsoll * 0.92 + hull_name * 0.78) * paint_chip, 0.0, 0.92);
			col = mix(col, vec3(0.93, 0.95, 0.97), all_marks);
			rough = mix(rough, 0.56, all_marks * 0.6);
		}

		if (hull_mode >= 1.5 && !is_top) {
			// Mode 2: Clean sunlit white maritime bridge superstructure with crisp deck seams & glossy dark portholes
			float deck_band = 1.0 - smoothstep(0.016, 0.044, abs(fract(v_local_pos.y * 0.36) - 0.5));
			col *= (1.0 - deck_band * 0.24);
			vec2 port_cell = fract(vec2(tri_uv.x * 0.52, v_local_pos.y * 0.36));
			vec2 port_d = (port_cell - vec2(0.5, 0.56)) * vec2(1.0, 1.35);
			float porthole = 1.0 - smoothstep(0.09, 0.125, length(port_d));
			float port_rim = smoothstep(0.09, 0.125, length(port_d)) * (1.0 - smoothstep(0.135, 0.185, length(port_d)));

			vec2 port_id = floor(vec2(tri_uv.x * 0.52, v_local_pos.y * 0.36));
			float warm_p = step(0.80, hash21(port_id)) * porthole;
			col = mix(col, glass_tint.rgb, porthole * 0.96);
			col = mix(col, vec3(0.22, 0.28, 0.35), port_rim * 0.88);
			emit = vec3(1.0, 0.80, 0.50) * warm_p * 0.18;
			rough = mix(rough, 0.06, porthole * 0.95);
			metal = mix(metal, 0.30, porthole * 0.84);
		}

		// Realistic salt-spray & wet-sheen patina along the waterline & crimson-to-navy boot-top!
		float h_wl = v_world_pos.y - waterline_y;
		float wet_band = 1.0 - smoothstep(0.0, 1.45, h_wl);
		float splash_noise = mobile_fast_shader > 0.5
			? mix(0.20, 0.84, texture(noise_lut, vec2(tri_uv.x * 0.08, h_wl * 0.18) + vec2(0.41, 0.17)).g)
			: fbm2(vec2(tri_uv.x * 0.55, h_wl * 1.4) + vec2(6.2, 1.9));
		col *= mix(1.0, 0.74, wet_band * 0.70);

		// Organic mineral salt-crust rim right above the waterline + subtle boot-top sea-spray patina
		float salt_rim = smoothstep(0.28, 0.85, h_wl) * (1.0 - smoothstep(0.85, 1.85, h_wl)) * smoothstep(0.36, 0.76, splash_noise);
		float boot_patina = smoothstep(2.15, 2.65, h_wl) * (1.0 - smoothstep(2.65, 3.35, h_wl)) * smoothstep(0.42, 0.80, splash_noise);
		col = mix(col, vec3(0.80, 0.85, 0.89), (salt_rim * 0.30 + boot_patina * 0.18) * salt_weathering);
		rough = mix(rough, 0.12, wet_band * 0.78);
		rough = mix(rough, 0.74, salt_rim * salt_weathering * 0.45);

		if (is_top) {
			col *= 0.82;
			rough = clamp(rough + 0.14, 0.46, 0.90);
		}
	}

	// Luminous cool coastal sky-blue shadow bounce (prevents dark navy/crimson hulls from crushing to black!)
	vec3 sky_bounce = vec3(0.24, 0.38, 0.54) * (0.06 + 0.05 * clamp(v_world_normal.y * 0.5 + 0.5, 0.0, 1.0));
	emit += sky_bounce * mix(0.85, 0.35, clamp(dot(col, vec3(0.333)), 0.0, 1.0));

	// Restrained distant atmospheric recession out in the outer bay
	float dist_z = max(0.0, -v_world_pos.z);
	float mist_f = smoothstep(105.0, 250.0, dist_z) * mist_strength;
	col = mix(col, haze_color.rgb, mist_f);
	emit *= (1.0 - mist_f * 0.4);

	ALBEDO = col;
	AO = clamp(ao_val, 0.56, 1.0);
	EMISSION = emit;
	ROUGHNESS = clamp(mix(rough, 0.84, mist_f * 0.6), 0.06, 0.92);
	METALLIC = clamp(metal * (1.0 - mist_f * 0.55), 0.08, 0.58);
	SPECULAR = mix(0.54, 0.88, clamp(1.0 - rough, 0.0, 1.0));
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth * (1.0 - mist_f * 0.50);
}
