shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Act 3 Syndicate Spire & Bio-Lab Bulkhead Shader (Phase 11D Grand Sci-Fi Overhaul):
// Razor-sharp futuristic titanium bulkhead plates, subtle directional brushed anisotropy,
// deep recessed expansion seams, machined corner bolt plates, holographic micro-etching,
// and crisp low-bloom recessed LED light channels.

uniform vec4 primary_color : source_color = vec4(0.20, 0.26, 0.33, 1.0);
uniform vec4 rib_color : source_color = vec4(0.08, 0.11, 0.16, 1.0);
uniform vec4 strip_color : source_color = vec4(0.32, 0.94, 1.0, 1.0);
uniform vec4 alert_color : source_color = vec4(1.0, 0.22, 0.30, 1.0);
uniform float strip_energy : hint_range(0.0, 3.0) = 0.88;
uniform float alert_mix : hint_range(0.0, 1.0) = 0.0;
uniform float rib_density_y : hint_range(0.5, 8.0) = 3.2;
uniform float panel_width_x : hint_range(0.2, 4.0) = 0.38;
uniform float strip_height_y : hint_range(0.0, 10.0) = 2.65;
uniform float enable_status_strip : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(217.31, 513.79));
	p += dot(p, p + 31.17);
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
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float horiz = abs(v_world_normal.x) > 0.6 ? v_world_pos.z : v_world_pos.x;
	float vert = v_world_pos.y;

	// Architectural vertical zones: armored plinth (Y < 1.35), main bulkhead (1.35..5.45), upper header (> 5.45)
	float lower_dado = 1.0 - smoothstep(1.28, 1.38, vert);
	float upper_frieze = smoothstep(5.40, 5.52, vert);
	float mid_zone = clamp(1.0 - lower_dado - upper_frieze, 0.0, 1.0);

	// Primary beveled bulkhead plate grid (staggered on alternate rows for clean corporate paneling)
	float row_idx = floor(vert * 0.46);
	float row_offset = mod(row_idx, 2.0) * 0.5 * mid_zone;
	vec2 p_scaled = vec2(horiz * panel_width_x + row_offset, vert * 0.46);
	vec2 p_id = floor(p_scaled);
	vec2 p_uv = fract(p_scaled);

	// Recessed dark expansion seams + crisp metallic chamfer bevels
	float ex = min(p_uv.x, 1.0 - p_uv.x);
	float ey = min(p_uv.y, 1.0 - p_uv.y);
	float edge_d = min(ex, ey);
	float v_seam = 1.0 - smoothstep(0.010, 0.024, ex);
	float h_seam = 1.0 - smoothstep(0.012, 0.028, ey);
	float zone_seam_low = 1.0 - smoothstep(0.016, 0.038, abs(vert - 1.34));
	float zone_seam_hi = 1.0 - smoothstep(0.016, 0.038, abs(vert - 5.46));
	float seam = clamp(max(max(v_seam, h_seam), max(zone_seam_low, zone_seam_hi)), 0.0, 1.0);

	// Precision chamfered inset sub-panel groove + angled technical corner notch
	float inset_x = min(abs(p_uv.x - 0.095), abs(p_uv.x - 0.905));
	float inset_y = min(abs(p_uv.y - 0.135), abs(p_uv.y - 0.865));
	float in_box = step(0.095, p_uv.x) * step(p_uv.x, 0.905) * step(0.135, p_uv.y) * step(p_uv.y, 0.865);
	float sub_seam = (1.0 - smoothstep(0.0035, 0.010, min(inset_x, inset_y))) * mid_zone * step(0.085, p_uv.x) * step(p_uv.x, 0.915) * step(0.125, p_uv.y) * step(p_uv.y, 0.875);

	// Subtle circuit-trace bus line etched across select mid-zone titanium plates
	float has_trace = step(0.55, hash21(p_id + vec2(5.1, 13.7))) * mid_zone * in_box;
	float trace_h = (1.0 - smoothstep(0.005, 0.013, abs(p_uv.y - 0.50))) * step(0.18, p_uv.x) * step(p_uv.x, 0.82);
	float trace_node = 1.0 - smoothstep(0.014, 0.026, length((p_uv - vec2(0.82, 0.50)) * vec2(1.0, 0.72)));
	float circuit_etch = clamp((trace_h + trace_node) * has_trace, 0.0, 1.0);
	float trace_pulse = smoothstep(0.82, 0.98, sin(horiz * 1.15 - TIME * 2.4 + p_id.y * 1.9));

	// Chamfer bevel highlight band right beside primary seams
	float bevel_band = smoothstep(0.020, 0.038, edge_d) * (1.0 - smoothstep(0.038, 0.066, edge_d));
	float top_edge_wear = smoothstep(0.915, 0.970, p_uv.y) * (1.0 - h_seam);

	// Corner hex-bolt clusters at all 4 panel corners
	vec2 corner_uv = vec2(min(p_uv.x, 1.0 - p_uv.x), min(p_uv.y, 1.0 - p_uv.y));
	float d_bolt1 = length((corner_uv - vec2(0.054, 0.066)) * vec2(1.0, 0.85));
	float d_bolt2 = length((corner_uv - vec2(0.098, 0.066)) * vec2(1.0, 0.85));
	float d_bolt = min(d_bolt1, d_bolt2);
	float bolt_head = 1.0 - smoothstep(0.007, 0.014, d_bolt);
	float bolt_ring = (1.0 - smoothstep(0.013, 0.022, d_bolt)) * (1.0 - bolt_head);

	// Corrugated industrial armor ribs on lower plinth & upper structural frieze
	float rib_wave = fract(vert * rib_density_y);
	float rib_groove = smoothstep(0.16, 0.28, rib_wave) * (1.0 - smoothstep(0.72, 0.84, rib_wave));
	float dado_rib = clamp(lower_dado + upper_frieze * 0.85, 0.0, 1.0) * rib_groove;

	// Directional brushed titanium anisotropy (fine horizontal micro-grain + subtle view sheen)
	float panel_tone = (hash21(p_id) - 0.5) * 0.12;
	float panel_rough_var = (hash21(p_id + vec2(19.3, 7.1)) - 0.5) * 0.11;
	float aniso_grain = value_noise(vec2(horiz * 4.5, vert * 64.0)) * 0.65 + value_noise(vec2(horiz * 14.0, vert * 128.0)) * 0.35;
	float view_aniso = pow(1.0 - abs(dot(normalize(VIEW), vec3(0.0, 1.0, 0.0))), 3.0) * 0.08 * (1.0 - seam);

	float grime_macro = value_noise(vec2(horiz * 0.85, vert * 1.3));
	float lower_grime = smoothstep(1.35, 0.0, vert) * (0.35 + 0.45 * grime_macro);
	float grime_total = clamp(lower_grime * 0.34 + (1.0 - grime_macro) * 0.06, 0.0, 0.44);

	// Compose layered sterile brushed titanium / dark anodized gunmetal color
	vec3 plate_col = primary_color.rgb * (0.96 + panel_tone + (aniso_grain - 0.5) * 0.12) + vec3(view_aniso);
	plate_col = mix(plate_col, plate_col * 0.89, in_box * mid_zone * 0.36);
	plate_col = mix(plate_col, rib_color.rgb * 1.16, lower_dado * 0.34 + upper_frieze * 0.28);
	plate_col = mix(plate_col, rib_color.rgb * 0.74, dado_rib * 0.72);

	// Crisp brushed metallic chamfer highlights
	vec3 wear_tint = primary_color.rgb * 1.52 + vec3(0.06, 0.085, 0.105);
	float wear_mask = (bevel_band * 0.48 + top_edge_wear * 0.30) * (0.68 + 0.32 * aniso_grain) * (1.0 - seam);
	plate_col = mix(plate_col, wear_tint, clamp(wear_mask, 0.0, 0.48));

	// Bolt shading & recessed seams
	plate_col = mix(plate_col, rib_color.rgb * 0.42, bolt_ring * 0.85);
	plate_col = mix(plate_col, wear_tint * 1.14, bolt_head * 0.78);
	plate_col = mix(plate_col, rib_color.rgb * 0.46, grime_total * 0.45);
	plate_col = mix(plate_col, rib_color.rgb * 0.34, sub_seam * 0.72);
	plate_col = mix(plate_col, rib_color.rgb * 0.24, seam * 0.94);

	// Crisp recessed status LED light strips (main waist channel + upper accent pips, controlled low-bloom)
	float strip_dist = abs(vert - strip_height_y);
	float led_dash = step(0.16, fract(horiz * 1.45)) * (1.0 - v_seam);
	float strip_core = (1.0 - smoothstep(0.018, 0.038, strip_dist)) * led_dash * enable_status_strip;
	float strip_channel = (1.0 - smoothstep(0.038, 0.105, strip_dist)) * (1.0 - strip_core) * enable_status_strip;

	float hi_dist = abs(vert - 5.26);
	float hi_pip = (1.0 - smoothstep(0.012, 0.026, hi_dist)) * step(0.64, fract(horiz * 0.82)) * (1.0 - v_seam) * enable_status_strip;
	float hi_channel = (1.0 - smoothstep(0.026, 0.068, hi_dist)) * (1.0 - hi_pip) * enable_status_strip;

	plate_col = mix(plate_col, rib_color.rgb * 0.22, clamp(strip_channel + hi_channel, 0.0, 1.0) * 0.92);

	vec3 active_strip_col = mix(strip_color.rgb, alert_color.rgb, alert_mix);
	float pulse = 0.88 + 0.12 * sin(TIME * (2.0 + alert_mix * 4.5) + horiz * 0.30);
	float led_mask = clamp(strip_core + hi_pip * 0.72 + circuit_etch * (0.18 + trace_pulse * 0.42), 0.0, 1.0);

	// Procedural beveled architectural normal map
	float n_x = 0.0;
	if (p_uv.x < 0.052) {
		n_x = -0.36 * (1.0 - v_seam);
	} else if (p_uv.x > 0.948) {
		n_x = 0.36 * (1.0 - v_seam);
	}
	float n_y = 0.0;
	if (p_uv.y < 0.052) {
		n_y = -0.36 * (1.0 - h_seam);
	} else if (p_uv.y > 0.948) {
		n_y = 0.36 * (1.0 - h_seam);
	}
	n_y += (rib_wave < 0.24 ? 0.32 : (rib_wave > 0.76 ? -0.32 : 0.0)) * clamp(lower_dado + upper_frieze * 0.85, 0.0, 1.0);
	n_y += (strip_dist < 0.10 ? sign(vert - strip_height_y) * 0.26 : 0.0) * enable_status_strip;
	n_x += (bolt_head * 0.18 - bolt_ring * 0.20) + (aniso_grain - 0.5) * 0.07;
	vec3 n_vec = normalize(vec3(n_x, n_y, 1.0));
	NORMAL_MAP = n_vec * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.94;

	ALBEDO = mix(plate_col, active_strip_col, clamp(strip_core + hi_pip * 0.75 + circuit_etch * 0.35, 0.0, 1.0));
	METALLIC = clamp(0.74 + dado_rib * 0.12 + bolt_head * 0.16 + wear_mask * 0.14 - seam * 0.52 - grime_total * 0.26, 0.14, 0.94);
	ROUGHNESS = clamp(0.24 + panel_rough_var + dado_rib * 0.09 + seam * 0.42 + grime_total * 0.28 - wear_mask * 0.14 - (aniso_grain - 0.5) * 0.09, 0.12, 0.86);
	SPECULAR = 0.72;
	EMISSION = active_strip_col * (led_mask * strip_energy * pulse);
}
