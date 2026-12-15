shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Act 3 Syndicate Spire & Bio-Lab Bulkhead Shader (Phase 7A PBR Overhaul):
// High-detail beveled titanium bulkhead plates, micro-brushed metallic roughness variation,
// deep recessed expansion seams, corner rivet/bolt clusters, edge wear & seam grime,
// corrugated dado ribs, and crisp low-bloom recessed status LED micro-strips.

uniform vec4 primary_color : source_color = vec4(0.20, 0.25, 0.31, 1.0);
uniform vec4 rib_color : source_color = vec4(0.09, 0.12, 0.16, 1.0);
uniform vec4 strip_color : source_color = vec4(0.36, 0.92, 0.98, 1.0);
uniform vec4 alert_color : source_color = vec4(1.0, 0.20, 0.28, 1.0);
uniform float strip_energy : hint_range(0.0, 3.0) = 0.92;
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

	// Primary beveled bulkhead plate grid (staggered slightly on upper rows for authentic megastructure framing)
	float row_idx = floor(vert * 0.46);
	float row_offset = mod(row_idx, 2.0) * 0.5 * mid_zone;
	vec2 p_scaled = vec2(horiz * panel_width_x + row_offset, vert * 0.46);
	vec2 p_id = floor(p_scaled);
	vec2 p_uv = fract(p_scaled);

	// Recessed dark expansion seams + crisp metallic chamfer bevels
	float ex = min(p_uv.x, 1.0 - p_uv.x);
	float ey = min(p_uv.y, 1.0 - p_uv.y);
	float edge_d = min(ex, ey);
	float v_seam = 1.0 - smoothstep(0.012, 0.026, ex);
	float h_seam = 1.0 - smoothstep(0.014, 0.030, ey);
	float zone_seam_low = 1.0 - smoothstep(0.018, 0.042, abs(vert - 1.34));
	float zone_seam_hi = 1.0 - smoothstep(0.018, 0.042, abs(vert - 5.46));
	float seam = clamp(max(max(v_seam, h_seam), max(zone_seam_low, zone_seam_hi)), 0.0, 1.0);

	// Secondary inner inset sub-panel groove inside main bulkhead plates
	float inset_x = min(abs(p_uv.x - 0.10), abs(p_uv.x - 0.90));
	float inset_y = min(abs(p_uv.y - 0.14), abs(p_uv.y - 0.86));
	float in_box = step(0.10, p_uv.x) * step(p_uv.x, 0.90) * step(0.14, p_uv.y) * step(p_uv.y, 0.86);
	float sub_seam = (1.0 - smoothstep(0.004, 0.011, min(inset_x, inset_y))) * mid_zone * step(0.09, p_uv.x) * step(p_uv.x, 0.91) * step(0.13, p_uv.y) * step(p_uv.y, 0.87);

	// Chamfer bevel highlight band right beside primary seams
	float bevel_band = smoothstep(0.022, 0.042, edge_d) * (1.0 - smoothstep(0.042, 0.072, edge_d));
	float top_edge_wear = smoothstep(0.91, 0.968, p_uv.y) * (1.0 - h_seam);

	// Corner rivet / hex-bolt clusters at all 4 panel corners (2 bolts per corner horizontally)
	vec2 corner_uv = vec2(min(p_uv.x, 1.0 - p_uv.x), min(p_uv.y, 1.0 - p_uv.y));
	float d_bolt1 = length((corner_uv - vec2(0.056, 0.068)) * vec2(1.0, 0.85));
	float d_bolt2 = length((corner_uv - vec2(0.102, 0.068)) * vec2(1.0, 0.85));
	float d_bolt = min(d_bolt1, d_bolt2);
	float bolt_head = 1.0 - smoothstep(0.008, 0.015, d_bolt);
	float bolt_ring = (1.0 - smoothstep(0.014, 0.024, d_bolt)) * (1.0 - bolt_head);

	// Corrugated industrial armor ribs on lower plinth & upper structural frieze
	float rib_wave = fract(vert * rib_density_y);
	float rib_groove = smoothstep(0.16, 0.28, rib_wave) * (1.0 - smoothstep(0.72, 0.84, rib_wave));
	float dado_rib = clamp(lower_dado + upper_frieze * 0.85, 0.0, 1.0) * rib_groove;

	// Micro-brushed titanium horizontal streaks, per-panel anodized variation & subtle grime
	float panel_tone = (hash21(p_id) - 0.5) * 0.13;
	float panel_rough_var = (hash21(p_id + vec2(19.3, 7.1)) - 0.5) * 0.14;
	float brush = value_noise(vec2(horiz * 6.5, vert * 48.0)) * 0.6 + value_noise(vec2(horiz * 18.0, vert * 96.0)) * 0.4;
	float grime_macro = value_noise(vec2(horiz * 0.9, vert * 1.4));
	float vertical_streak = value_noise(vec2(horiz * 7.5, vert * 0.7)) * smoothstep(0.45, 0.85, value_noise(vec2(horiz * 1.8, vert * 0.35)));
	float lower_grime = smoothstep(1.45, 0.0, vert) * (0.45 + 0.55 * grime_macro);
	float seam_grime = (1.0 - smoothstep(0.02, 0.14, p_uv.y)) * vertical_streak * 0.45;
	float grime_total = clamp(lower_grime * 0.42 + seam_grime * 0.55 + (1.0 - grime_macro) * 0.08, 0.0, 0.62);

	// Compose layered titanium / dark gunmetal surface color
	vec3 plate_col = primary_color.rgb * (0.95 + panel_tone + (brush - 0.5) * 0.10);
	plate_col = mix(plate_col, plate_col * 0.88, in_box * mid_zone * 0.35);
	plate_col = mix(plate_col, rib_color.rgb * 1.18, lower_dado * 0.32 + upper_frieze * 0.25);
	plate_col = mix(plate_col, rib_color.rgb * 0.78, dado_rib * 0.72);

	// Subtle brushed metallic chamfer highlights & edge wear
	vec3 wear_tint = primary_color.rgb * 1.48 + vec3(0.06, 0.075, 0.09);
	float wear_mask = (bevel_band * 0.42 + top_edge_wear * 0.32) * (0.65 + 0.35 * brush) * (1.0 - seam);
	plate_col = mix(plate_col, wear_tint, clamp(wear_mask, 0.0, 0.45));

	// Rivet / bolt shading
	plate_col = mix(plate_col, rib_color.rgb * 0.45, bolt_ring * 0.85);
	plate_col = mix(plate_col, wear_tint * 1.12, bolt_head * 0.72);

	// Apply grime & dark recessed seams
	plate_col = mix(plate_col, rib_color.rgb * 0.48, grime_total * 0.55);
	plate_col = mix(plate_col, rib_color.rgb * 0.38, sub_seam * 0.65);
	plate_col = mix(plate_col, rib_color.rgb * 0.28, seam * 0.92);

	// Crisp recessed status LED micro-strips (main waist channel + upper micro-pips, low-bloom!)
	float strip_dist = abs(vert - strip_height_y);
	float led_dash = step(0.18, fract(horiz * 1.65)) * (1.0 - v_seam);
	float strip_core = (1.0 - smoothstep(0.022, 0.044, strip_dist)) * led_dash * enable_status_strip;
	float strip_channel = (1.0 - smoothstep(0.044, 0.115, strip_dist)) * (1.0 - strip_core) * enable_status_strip;

	float hi_dist = abs(vert - 5.26);
	float hi_pip = (1.0 - smoothstep(0.014, 0.030, hi_dist)) * step(0.68, fract(horiz * 0.85)) * (1.0 - v_seam) * enable_status_strip;
	float hi_channel = (1.0 - smoothstep(0.030, 0.072, hi_dist)) * (1.0 - hi_pip) * enable_status_strip;

	plate_col = mix(plate_col, rib_color.rgb * 0.24, clamp(strip_channel + hi_channel, 0.0, 1.0) * 0.90);

	vec3 active_strip_col = mix(strip_color.rgb, alert_color.rgb, alert_mix);
	float pulse = 0.88 + 0.12 * sin(TIME * (2.0 + alert_mix * 4.8) + horiz * 0.32);
	float led_mask = clamp(strip_core + hi_pip * 0.75, 0.0, 1.0);

	// Procedural beveled architectural normal map (chamfers + ribs + rivets + micro-brush)
	float n_x = 0.0;
	if (p_uv.x < 0.055) {
		n_x = -0.34 * (1.0 - v_seam);
	} else if (p_uv.x > 0.945) {
		n_x = 0.34 * (1.0 - v_seam);
	}
	float n_y = 0.0;
	if (p_uv.y < 0.055) {
		n_y = -0.34 * (1.0 - h_seam);
	} else if (p_uv.y > 0.945) {
		n_y = 0.34 * (1.0 - h_seam);
	}
	n_y += (rib_wave < 0.24 ? 0.32 : (rib_wave > 0.76 ? -0.32 : 0.0)) * clamp(lower_dado + upper_frieze * 0.85, 0.0, 1.0);
	n_y += (strip_dist < 0.11 ? sign(vert - strip_height_y) * 0.25 : 0.0) * enable_status_strip;
	n_x += (bolt_head * 0.18 - bolt_ring * 0.20) + (brush - 0.5) * 0.06;
	vec3 n_vec = normalize(vec3(n_x, n_y, 1.0));
	NORMAL_MAP = n_vec * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.92;

	ALBEDO = mix(plate_col, active_strip_col, led_mask);
	METALLIC = clamp(0.68 + dado_rib * 0.14 + bolt_head * 0.18 + wear_mask * 0.14 - seam * 0.48 - grime_total * 0.32, 0.12, 0.92);
	ROUGHNESS = clamp(0.30 + panel_rough_var + dado_rib * 0.10 + seam * 0.40 + grime_total * 0.34 - wear_mask * 0.16 - (brush - 0.5) * 0.08, 0.14, 0.90);
	SPECULAR = 0.65;
	EMISSION = active_strip_col * (led_mask * strip_energy * pulse);
}
