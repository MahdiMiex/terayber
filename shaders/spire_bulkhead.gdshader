shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Act 3 Syndicate Spire & Bio-Lab Bulkhead Shader (Restored & Polished 9caa5ba Aesthetic):
// Deep dark-gunmetal beveled titanium bulkhead plates, crisp chamfer bevel normals,
// micro-brushed metallic specular sheen, deep recessed expansion seams, corner hex-bolt
// rivet clusters, corrugated dado & upper frieze armor ribs, and crisp recessed glowing
// cyan/amber architectural trim channels.

uniform vec4 primary_color : source_color = vec4(0.19, 0.24, 0.30, 1.0);
uniform vec4 rib_color : source_color = vec4(0.075, 0.105, 0.145, 1.0);
uniform vec4 strip_color : source_color = vec4(0.34, 0.94, 1.0, 1.0);
uniform vec4 dado_trim_color : source_color = vec4(0.95, 0.64, 0.24, 1.0);
uniform vec4 alert_color : source_color = vec4(1.0, 0.20, 0.28, 1.0);
uniform float strip_energy : hint_range(0.0, 3.0) = 0.94;
uniform float dado_trim_energy : hint_range(0.0, 2.0) = 0.42;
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
	vec3 wn = abs(v_world_normal);
	float is_wall = 1.0 - step(0.65, wn.y);
	float horiz = wn.x > 0.6 ? v_world_pos.z : v_world_pos.x;
	float vert = wn.y >= 0.65 ? v_world_pos.z : v_world_pos.y;

	// Architectural vertical zones: armored plinth (Y < 1.35), main bulkhead (1.35..5.45), upper header (> 5.45)
	float lower_dado = (1.0 - smoothstep(1.28, 1.38, vert)) * is_wall;
	float upper_frieze = smoothstep(5.40, 5.52, vert) * is_wall;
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
	float v_seam = 1.0 - smoothstep(0.011, 0.025, ex);
	float h_seam = 1.0 - smoothstep(0.013, 0.029, ey);
	float zone_seam_low = (1.0 - smoothstep(0.018, 0.042, abs(vert - 1.34))) * is_wall;
	float zone_seam_hi = (1.0 - smoothstep(0.018, 0.042, abs(vert - 5.46))) * is_wall;
	float seam = clamp(max(max(v_seam, h_seam), max(zone_seam_low, zone_seam_hi)), 0.0, 1.0);

	// Secondary inner inset sub-panel groove inside main bulkhead plates
	float inset_x = min(abs(p_uv.x - 0.10), abs(p_uv.x - 0.90));
	float inset_y = min(abs(p_uv.y - 0.14), abs(p_uv.y - 0.86));
	float in_box = step(0.10, p_uv.x) * step(p_uv.x, 0.90) * step(0.14, p_uv.y) * step(p_uv.y, 0.86);
	float sub_seam = (1.0 - smoothstep(0.004, 0.011, min(inset_x, inset_y))) * mid_zone * step(0.09, p_uv.x) * step(p_uv.x, 0.91) * step(0.13, p_uv.y) * step(p_uv.y, 0.87);

	// Chamfer bevel highlight band right beside primary seams
	float bevel_band = smoothstep(0.020, 0.040, edge_d) * (1.0 - smoothstep(0.040, 0.072, edge_d));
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
	float panel_tone = (hash21(p_id) - 0.5) * 0.14;
	float panel_rough_var = (hash21(p_id + vec2(19.3, 7.1)) - 0.5) * 0.13;
	float brush = value_noise(vec2(horiz * 6.5, vert * 48.0)) * 0.6 + value_noise(vec2(horiz * 18.0, vert * 96.0)) * 0.4;
	float grime_macro = value_noise(vec2(horiz * 0.9, vert * 1.4));
	float vertical_streak = value_noise(vec2(horiz * 7.5, vert * 0.7)) * smoothstep(0.45, 0.85, value_noise(vec2(horiz * 1.8, vert * 0.35)));
	float lower_grime = smoothstep(1.45, 0.0, vert) * (0.45 + 0.55 * grime_macro) * is_wall;
	float seam_grime = (1.0 - smoothstep(0.02, 0.14, p_uv.y)) * vertical_streak * 0.42;
	float grime_total = clamp(lower_grime * 0.40 + seam_grime * 0.50 + (1.0 - grime_macro) * 0.08, 0.0, 0.58);

	// Compose layered dark gunmetal / anodized titanium surface color
	vec3 plate_col = primary_color.rgb * (0.95 + panel_tone + (brush - 0.5) * 0.11);
	plate_col = mix(plate_col, plate_col * 0.86, in_box * mid_zone * 0.38);
	plate_col = mix(plate_col, rib_color.rgb * 1.15, lower_dado * 0.36 + upper_frieze * 0.28);
	plate_col = mix(plate_col, rib_color.rgb * 0.74, dado_rib * 0.74);

	// Crisp brushed metallic chamfer highlights & edge sheen
	vec3 wear_tint = primary_color.rgb * 1.56 + vec3(0.065, 0.082, 0.102);
	float wear_mask = (bevel_band * 0.48 + top_edge_wear * 0.34) * (0.65 + 0.35 * brush) * (1.0 - seam);
	plate_col = mix(plate_col, wear_tint, clamp(wear_mask, 0.0, 0.48));

	// Rivet / bolt shading
	plate_col = mix(plate_col, rib_color.rgb * 0.42, bolt_ring * 0.88);
	plate_col = mix(plate_col, wear_tint * 1.16, bolt_head * 0.76);

	// Apply grime & dark recessed seams
	plate_col = mix(plate_col, rib_color.rgb * 0.46, grime_total * 0.52);
	plate_col = mix(plate_col, rib_color.rgb * 0.34, sub_seam * 0.68);
	plate_col = mix(plate_col, rib_color.rgb * 0.24, seam * 0.94);

	// Crisp recessed status LED micro-strips (main waist channel + upper telemetry pips + fine dado trim line)
	float strip_dist = abs(vert - strip_height_y);
	float led_dash = step(0.18, fract(horiz * 1.65)) * (1.0 - v_seam);
	float strip_core = (1.0 - smoothstep(0.020, 0.040, strip_dist)) * led_dash * enable_status_strip * is_wall;
	float strip_channel = (1.0 - smoothstep(0.040, 0.112, strip_dist)) * (1.0 - strip_core) * enable_status_strip * is_wall;

	float hi_dist = abs(vert - 5.26);
	float hi_pip = (1.0 - smoothstep(0.013, 0.028, hi_dist)) * step(0.66, fract(horiz * 0.85)) * (1.0 - v_seam) * enable_status_strip * is_wall;
	float hi_channel = (1.0 - smoothstep(0.028, 0.070, hi_dist)) * (1.0 - hi_pip) * enable_status_strip * is_wall;

	// Subtle recessed architectural hairline accent tucked cleanly along the lower dado rail
	float dado_line = (1.0 - smoothstep(0.008, 0.020, abs(vert - 1.34))) * step(0.12, fract(horiz * 0.55)) * enable_status_strip * is_wall;

	plate_col = mix(plate_col, rib_color.rgb * 0.20, clamp(strip_channel + hi_channel, 0.0, 1.0) * 0.92);

	vec3 active_strip_col = mix(strip_color.rgb, alert_color.rgb, alert_mix);
	vec3 active_dado_col = mix(dado_trim_color.rgb, alert_color.rgb, alert_mix);
	float pulse = 0.88 + 0.12 * sin(TIME * (2.0 + alert_mix * 4.8) + horiz * 0.32);
	float led_mask = clamp(strip_core + hi_pip * 0.78, 0.0, 1.0);

	// Procedural beveled architectural normal map (crisp chamfers + ribs + rivets + micro-brush)
	float n_x = 0.0;
	if (p_uv.x < 0.058) {
		n_x = -0.38 * (1.0 - v_seam);
	} else if (p_uv.x > 0.942) {
		n_x = 0.38 * (1.0 - v_seam);
	}
	float n_y = 0.0;
	if (p_uv.y < 0.058) {
		n_y = -0.38 * (1.0 - h_seam);
	} else if (p_uv.y > 0.942) {
		n_y = 0.38 * (1.0 - h_seam);
	}
	n_y += (rib_wave < 0.24 ? 0.34 : (rib_wave > 0.76 ? -0.34 : 0.0)) * clamp(lower_dado + upper_frieze * 0.85, 0.0, 1.0);
	n_y += (strip_dist < 0.11 ? sign(vert - strip_height_y) * 0.28 : 0.0) * enable_status_strip * is_wall;
	n_x += (bolt_head * 0.20 - bolt_ring * 0.22) + (brush - 0.5) * 0.07;
	vec3 n_vec = normalize(vec3(n_x, n_y, 1.0));
	NORMAL_MAP = n_vec * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.06;

	vec3 final_albedo = mix(plate_col, active_dado_col, dado_line * 0.72);
	final_albedo = mix(final_albedo, active_strip_col, led_mask);
	ALBEDO = final_albedo;
	METALLIC = clamp(0.72 + dado_rib * 0.14 + bolt_head * 0.18 + wear_mask * 0.15 - seam * 0.50 - grime_total * 0.30, 0.12, 0.94);
	ROUGHNESS = clamp(0.26 + panel_rough_var + dado_rib * 0.09 + seam * 0.42 + grime_total * 0.32 - wear_mask * 0.17 - (brush - 0.5) * 0.09, 0.12, 0.90);
	SPECULAR = 0.72;
	EMISSION = active_strip_col * (led_mask * strip_energy * pulse) + active_dado_col * (dado_line * dado_trim_energy);
}
