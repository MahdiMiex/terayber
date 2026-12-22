shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Real ambientCG PaintedMetal004 High-Detail Maritime Ship Hull PBR Shader.
// Drives real PaintedMetal004 NormalGL (1.55), welded hull-plate grid seams with per-plate oil-canning
// tonal shift, vertical rust drip streaks below hawsepipes & deck scuppers, dark glossy wet splash-zone
// waterline (roughness = 0.08 near ocean Y = -2.60), white painted draft marks, metallic sheen, and
// reflective tinted bridge/porthole glass catching sky & sun glints!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 hull_tint : source_color = vec4(0.15, 0.24, 0.34, 1.0);
uniform vec4 upper_tint : source_color = vec4(0.82, 0.85, 0.88, 1.0);
uniform vec4 glass_tint : source_color = vec4(0.05, 0.12, 0.20, 1.0);
uniform vec4 haze_color : source_color = vec4(0.68, 0.84, 0.94, 1.0);

uniform float hull_mode : hint_range(0.0, 2.0) = 0.0; // 0 = cargo/tug steel hull, 1 = cruise liner, 2 = bridge superstructure
uniform float tex_scale : hint_range(0.05, 1.5) = 0.28;
uniform float waterline_y : hint_range(-5.0, 2.0) = -2.60;
uniform float salt_weathering : hint_range(0.0, 1.0) = 0.52;
uniform float mist_strength : hint_range(0.0, 1.0) = 0.14;
uniform float normal_depth : hint_range(0.0, 3.0) = 1.55;
uniform float deck_spacing : hint_range(0.8, 4.0) = 1.65;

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

	// Metric object-space UVs align welded naval hull plates & PaintedMetal004 NormalGL cleanly on rotated ships!
	vec2 tri_uv;
	if (ln.y >= ln.x && ln.y >= ln.z) {
		tri_uv = v_obj_pos.xz;
	} else if (ln.x >= ln.z) {
		tri_uv = vec2(v_obj_pos.z, -v_obj_pos.y);
	} else {
		tri_uv = vec2(v_obj_pos.x, -v_obj_pos.y);
	}

	vec2 uv = tri_uv * tex_scale;
	vec3 tex_alb = texture(albedo_tex, uv).rgb;
	vec3 tex_nrm = texture(normal_tex, uv).rgb;
	float tex_rgh = texture(rough_tex, uv).r;
	float tex_met = texture(metal_tex, uv).r;

	float lum = dot(tex_alb, vec3(0.299, 0.587, 0.114));
	float macro_n = fbm2(tri_uv * 0.18 + vec2(2.7, 8.1));
	float streak = fbm2(vec2(tri_uv.x * 0.65, tri_uv.y * 0.11) + vec2(4.2, 1.9));

	// Welded steel hull-plate grid seams (3.2m x 1.8m naval hull plates with oil-canning tonal shift)
	vec2 plate_coord = vec2(tri_uv.x * 0.31, tri_uv.y * 0.56);
	float plate_v = 1.0 - smoothstep(0.014, 0.044, abs(fract(plate_coord.x) - 0.5));
	float plate_h = 1.0 - smoothstep(0.014, 0.044, abs(fract(plate_coord.y) - 0.5));
	float plate_seam = max(plate_v, plate_h);
	float plate_var = (hash21(floor(plate_coord)) - 0.5) * 0.16;

	vec3 col = hull_tint.rgb * (0.48 + 0.78 * lum + plate_var) * (0.86 + 0.24 * macro_n);
	col *= (1.0 - plate_seam * 0.34);

	float rough = clamp(tex_rgh * 0.54 + 0.24 + plate_var * 0.25, 0.24, 0.78);
	float metal = clamp(mix(0.42, 0.74, tex_met), 0.36, 0.78);
	float ao_val = 1.0 - plate_seam * 0.35;
	vec3 emit = vec3(0.0);

	if (hull_mode > 0.5 && hull_mode < 1.5) {
		// MODE 1: Luxury Cruise Liner Hull & Tiered Reflective Glass Decks
		col = mix(hull_tint.rgb, upper_tint.rgb, smoothstep(1.2, 2.6, v_local_pos.y));
		col *= (0.76 + 0.36 * lum) * (1.0 - plate_seam * 0.14);
		if (!is_top) {
			float deck_u = fract(v_local_pos.y / max(deck_spacing, 0.6));
			float glass_band = smoothstep(0.24, 0.30, deck_u) * (1.0 - smoothstep(0.68, 0.74, deck_u));
			float overhang_shadow = smoothstep(0.66, 0.76, deck_u) * (1.0 - smoothstep(0.84, 0.92, deck_u));
			float div_line = 1.0 - smoothstep(0.03, 0.08, abs(fract(tri_uv.x * 0.58) - 0.5));

			vec2 cab_id = floor(vec2(tri_uv.x * 0.58, v_local_pos.y / max(deck_spacing, 0.6)));
			float cab_h = hash21(cab_id);
			float lit_cab = step(0.76, cab_h) * glass_band * (1.0 - div_line);

			vec3 balc_col = mix(glass_tint.rgb, vec3(0.22, 0.36, 0.52), 0.24 * (1.0 - deck_u));
			col = mix(col, balc_col, glass_band * 0.92);
			col = mix(col, upper_tint.rgb * 0.80, div_line * glass_band * 0.78);
			col *= (1.0 - overhang_shadow * 0.38);
			rough = mix(rough, 0.06, glass_band * 0.92);
			metal = mix(metal, 0.32, glass_band * 0.85);
			emit = vec3(1.0, 0.80, 0.50) * lit_cab * 0.28;
		} else {
			col *= vec3(0.76, 0.74, 0.70);
		}
	} else {
		// MODE 0 (Cargo/Tug Hull) & MODE 2 (Cargo Bridge Superstructure)
		// Authentic vertical rust drip streaks below deck scuppers & anchor hawsepipes!
		float scupper_cols = 1.0 - smoothstep(0.08, 0.26, abs(fract(tri_uv.x * 0.22 + 0.15) - 0.5));
		float scupper_drip = scupper_cols * smoothstep(0.32, 0.76, streak) * salt_weathering;
		float general_rust = smoothstep(0.54, 0.86, streak) * salt_weathering;
		float rust_mask = clamp(general_rust * 0.62 + scupper_drip * 0.72, 0.0, 0.82);
		col = mix(col, vec3(0.28, 0.12, 0.06) * (0.64 + 0.50 * lum), rust_mask * 0.70);
		rough = mix(rough, 0.86, rust_mask * 0.78);
		metal = mix(metal, 0.14, rust_mask * 0.75);

		// Crisp white painted naval draft marks along vertical waterline station lines on hull sides!
		if (hull_mode < 0.5 && !is_top) {
			float draft_station = 1.0 - smoothstep(0.015, 0.045, abs(fract(tri_uv.x * 0.075 + 0.22) - 0.5));
			float draft_ticks = step(0.54, fract((v_world_pos.y - waterline_y) * 2.8));
			float draft_band = smoothstep(waterline_y + 0.3, waterline_y + 0.6, v_world_pos.y)
				* (1.0 - smoothstep(waterline_y + 3.2, waterline_y + 3.7, v_world_pos.y));
			float draft_mark = draft_station * draft_ticks * draft_band * (1.0 - rust_mask * 0.55);
			col = mix(col, vec3(0.90, 0.91, 0.89), draft_mark * 0.82);
		}

		if (hull_mode >= 1.5 && !is_top) {
			// Mode 2: Cargo bridge superstructure — horizontal deck seams, dark reflective tinted portholes & rust drips
			float deck_band = 1.0 - smoothstep(0.02, 0.055, abs(fract(v_local_pos.y * 0.36) - 0.5));
			col *= (1.0 - deck_band * 0.38);
			vec2 port_cell = fract(vec2(tri_uv.x * 0.52, v_local_pos.y * 0.36));
			vec2 port_d = (port_cell - vec2(0.5, 0.56)) * vec2(1.0, 1.35);
			float porthole = 1.0 - smoothstep(0.09, 0.125, length(port_d));
			float port_rim = smoothstep(0.09, 0.125, length(port_d)) * (1.0 - smoothstep(0.135, 0.185, length(port_d)));
			float drip_x = 1.0 - smoothstep(0.02, 0.095, abs(port_cell.x - 0.5));
			float drip_y = smoothstep(0.04, 0.45, port_cell.y) * (1.0 - smoothstep(0.45, 0.52, port_cell.y));
			float port_rust_drip = drip_x * drip_y * (0.48 + 0.52 * streak) * salt_weathering;
			col = mix(col, vec3(0.32, 0.14, 0.07), port_rust_drip * 0.78);

			vec2 port_id = floor(vec2(tri_uv.x * 0.52, v_local_pos.y * 0.36));
			float warm_p = step(0.80, hash21(port_id)) * porthole;
			col = mix(col, glass_tint.rgb, porthole * 0.96);
			col = mix(col, vec3(0.14, 0.18, 0.22), port_rim * 0.92);
			emit = vec3(1.0, 0.76, 0.44) * warm_p * 0.26;
			rough = mix(rough, 0.06, porthole * 0.94);
			metal = mix(metal, 0.26, porthole * 0.85);
		}

		// Dark Glossy Wet Splash-Zone Waterline (roughness = 0.08 right above ocean surface!)
		float wet_band = 1.0 - smoothstep(waterline_y, waterline_y + 1.95, v_world_pos.y);
		col *= mix(1.0, 0.42, wet_band);
		// Faint whitish sea-salt crust rim at upper splash edge
		float salt_rim = smoothstep(waterline_y + 0.55, waterline_y + 1.15, v_world_pos.y)
			* (1.0 - smoothstep(waterline_y + 1.15, waterline_y + 1.85, v_world_pos.y));
		col = mix(col, vec3(0.66, 0.72, 0.76), salt_rim * salt_weathering * 0.26);
		rough = mix(rough, 0.08, wet_band * 0.92);
		metal = mix(metal, 0.25, wet_band * 0.45);

		if (is_top) {
			// Non-slip dark slate weather decks
			col *= 0.72;
			rough = clamp(rough + 0.16, 0.44, 0.92);
		}
	}

	// Restrained distant atmospheric recession ONLY far out in the bay (preserves rich dark steel on moored ships!)
	float dist_z = max(0.0, -v_world_pos.z);
	float mist_f = smoothstep(105.0, 250.0, dist_z) * mist_strength;
	col = mix(col, haze_color.rgb, mist_f);
	emit *= (1.0 - mist_f * 0.5);

	ALBEDO = col;
	AO = clamp(ao_val, 0.35, 1.0);
	EMISSION = emit;
	ROUGHNESS = clamp(mix(rough, 0.82, mist_f * 0.6), 0.06, 0.95);
	METALLIC = clamp(metal * (1.0 - mist_f * 0.55), 0.08, 0.82);
	SPECULAR = mix(0.62, 0.92, clamp(1.0 - rough, 0.0, 1.0));
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth * (1.0 - mist_f * 0.55);
}
