shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Dedicated Maritime Ship Hull & Cruise Superstructure PBR Shader.
// Supports both weathered PBR steel cargo/tugboat hulls (hull_mode = 0) with welded plate seams,
// vertical rust/salt streaks, portholes & wet waterline splash zone, AND sleek distant luxury
// cruise liner hulls/decks (hull_mode = 1) with pearl-white/navy plating, ultra-fine dark-tinted
// glass deck bands, delicate hairline balcony shadows, subtle warm cabin glints & sunrise mist fade!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 hull_tint : source_color = vec4(0.18, 0.28, 0.38, 1.0);
uniform vec4 upper_tint : source_color = vec4(0.84, 0.86, 0.88, 1.0);
uniform vec4 glass_tint : source_color = vec4(0.07, 0.14, 0.21, 1.0);
uniform vec4 haze_color : source_color = vec4(0.78, 0.61, 0.56, 1.0);

uniform float hull_mode : hint_range(0.0, 2.0) = 0.0; // 0 = cargo/tug steel, 1 = cruise liner decks, 2 = cargo superstructure
uniform float tex_scale : hint_range(0.05, 1.5) = 0.22;
uniform float waterline_y : hint_range(-5.0, 2.0) = -2.6;
uniform float salt_weathering : hint_range(0.0, 1.0) = 0.45;
uniform float mist_strength : hint_range(0.0, 1.0) = 0.35;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.10;
uniform float deck_spacing : hint_range(0.8, 4.0) = 1.65;

varying vec3 v_world_pos;
varying vec3 v_local_pos;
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

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = abs(v_world_normal);
	bool is_top = (wn.y >= wn.x && wn.y >= wn.z);
	vec2 tri_uv;
	if (is_top) {
		tri_uv = v_world_pos.xz;
	} else if (wn.x >= wn.z) {
		tri_uv = vec2(v_world_pos.z, -v_world_pos.y);
	} else {
		tri_uv = vec2(v_world_pos.x, -v_world_pos.y);
	}

	vec2 uv = tri_uv * tex_scale;
	vec3 tex_alb = texture(albedo_tex, uv).rgb;
	vec3 tex_nrm = texture(normal_tex, uv).rgb;
	float tex_rgh = texture(rough_tex, uv).r;
	float tex_met = texture(metal_tex, uv).r;

	float lum = dot(tex_alb, vec3(0.299, 0.587, 0.114));
	float macro_n = value_noise(tri_uv * 0.18 + vec2(2.7, 8.1));
	float streak = value_noise(vec2(tri_uv.x * 0.52, tri_uv.y * 0.09));

	// Welded steel hull plating seam grid (breaks up any flat surface into authentic naval plates!)
	float plate_v = 1.0 - smoothstep(0.015, 0.045, abs(fract(tri_uv.x * 0.32) - 0.5));
	float plate_h = 1.0 - smoothstep(0.015, 0.045, abs(fract(tri_uv.y * 0.55) - 0.5));
	float plate_seam = max(plate_v, plate_h);
	float plate_var = (hash21(floor(vec2(tri_uv.x * 0.32, tri_uv.y * 0.55))) - 0.5) * 0.12;

	vec3 col = hull_tint.rgb * (0.56 + 0.72 * lum + plate_var) * (0.90 + 0.18 * macro_n);
	col *= (1.0 - plate_seam * 0.24);

	float rough = clamp(tex_rgh * 0.68 + 0.28, 0.30, 0.94);
	float metal = clamp(mix(0.22, 0.60, tex_met), 0.14, 0.64);
	vec3 emit = vec3(0.0);

	if (hull_mode > 0.5 && hull_mode < 1.5) {
		// MODE 1: Sleek Distant Luxury Cruise Liner Superstructure / Hull Decks
		// Pearl-white hull plating with ultra-fine dark-tinted glass deck bands & hairline balcony dividers!
		col = mix(hull_tint.rgb, upper_tint.rgb, smoothstep(1.2, 2.6, v_local_pos.y));
		col *= (0.78 + 0.34 * lum) * (1.0 - plate_seam * 0.12);
		if (!is_top) {
			float deck_u = fract(v_local_pos.y / max(deck_spacing, 0.6));
			float glass_band = smoothstep(0.24, 0.30, deck_u) * (1.0 - smoothstep(0.68, 0.74, deck_u));
			float overhang_shadow = smoothstep(0.66, 0.76, deck_u) * (1.0 - smoothstep(0.84, 0.92, deck_u));
			float div_line = 1.0 - smoothstep(0.03, 0.08, abs(fract(tri_uv.x * 0.58) - 0.5));

			// Subtle warm cabin glow in occasional distant staterooms (ZERO loud yellow stripes!)
			vec2 cab_id = floor(vec2(tri_uv.x * 0.58, v_local_pos.y / max(deck_spacing, 0.6)));
			float cab_h = hash21(cab_id);
			float lit_cab = step(0.76, cab_h) * glass_band * (1.0 - div_line);

			vec3 balc_col = mix(glass_tint.rgb, vec3(0.42, 0.50, 0.60), 0.18 * (1.0 - deck_u));
			col = mix(col, balc_col, glass_band * 0.88);
			col = mix(col, upper_tint.rgb * 0.82, div_line * glass_band * 0.78);
			col *= (1.0 - overhang_shadow * 0.32);
			rough = mix(rough, 0.16, glass_band * 0.85);
			metal = mix(metal, 0.58, glass_band * 0.85);
			emit = vec3(1.0, 0.76, 0.44) * lit_cab * 0.24;
		} else {
			// Teak/slate weathered upper decks
			col *= vec3(0.80, 0.78, 0.75);
		}
	} else {
		// MODE 0 (Cargo/Tug Hull) & MODE 2 (Cargo Bridge Superstructure)
		float rust_streak = smoothstep(0.56, 0.88, streak) * salt_weathering;
		col = mix(col, vec3(0.32, 0.15, 0.09) * (0.68 + 0.44 * lum), rust_streak * 0.54);

		if (hull_mode >= 1.5 && !is_top) {
			// Mode 2: Cargo ship bridge/accommodation superstructure — horizontal deck seams,
			// dark steel porthole rims, vertical rust drip streaks beneath portholes & scuppers!
			float deck_band = 1.0 - smoothstep(0.02, 0.055, abs(fract(v_local_pos.y * 0.36) - 0.5));
			col *= (1.0 - deck_band * 0.34);
			vec2 port_cell = fract(vec2(tri_uv.x * 0.52, v_local_pos.y * 0.36));
			vec2 port_d = (port_cell - vec2(0.5, 0.56)) * vec2(1.0, 1.35);
			float porthole = 1.0 - smoothstep(0.09, 0.125, length(port_d));
			float port_rim = smoothstep(0.09, 0.125, length(port_d)) * (1.0 - smoothstep(0.135, 0.185, length(port_d)));
			// Authentic downward rust-drip tear-streak right underneath each porthole!
			float drip_x = 1.0 - smoothstep(0.02, 0.095, abs(port_cell.x - 0.5));
			float drip_y = smoothstep(0.06, 0.45, port_cell.y) * (1.0 - smoothstep(0.45, 0.52, port_cell.y));
			float port_rust_drip = drip_x * drip_y * (0.45 + 0.55 * streak) * salt_weathering;
			col = mix(col, vec3(0.36, 0.17, 0.09), port_rust_drip * 0.72);

			vec2 port_id = floor(vec2(tri_uv.x * 0.52, v_local_pos.y * 0.36));
			float warm_p = step(0.80, hash21(port_id)) * porthole;
			col = mix(col, glass_tint.rgb, porthole * 0.94);
			col = mix(col, vec3(0.16, 0.20, 0.24), port_rim * 0.88);
			emit = vec3(1.0, 0.74, 0.42) * warm_p * 0.24;
			rough = mix(rough, 0.16, porthole * 0.82);
		}

		// Wet darkened splash zone & salt rim right above ocean waterline
		float wet_band = 1.0 - smoothstep(waterline_y, waterline_y + 1.85, v_world_pos.y);
		col *= mix(1.0, 0.58, wet_band);
		float salt_rim = smoothstep(waterline_y + 0.30, waterline_y + 0.85, v_world_pos.y)
			* (1.0 - smoothstep(waterline_y + 0.85, waterline_y + 1.50, v_world_pos.y));
		col = mix(col, vec3(0.68, 0.73, 0.77), salt_rim * salt_weathering * 0.26);
		rough = mix(rough, 0.22, wet_band * 0.80);

		if (is_top) {
			// Weather decks: slightly darker, non-slip textured slate steel
			col *= 0.78;
			rough = clamp(rough + 0.14, 0.45, 0.94);
		}
	}

	// Coastal sunrise atmospheric haze fade by distance (-Z) so distant ships blend gracefully into morning mist!
	float dist_z = max(0.0, -v_world_pos.z);
	float mist_f = smoothstep(55.0, 195.0, dist_z) * mist_strength;
	col = mix(col, haze_color.rgb, mist_f);
	emit *= (1.0 - mist_f * 0.55);

	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = clamp(mix(rough, 0.90, mist_f * 0.7), 0.18, 0.96);
	METALLIC = clamp(metal * (1.0 - mist_f * 0.75), 0.04, 0.68);
	SPECULAR = 0.42;
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth * 0.72 * (1.0 - mist_f * 0.7);
}
