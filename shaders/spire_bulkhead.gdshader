shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Act 3 Syndicate Spire & Bio-Lab Bulkhead Shader:
// Ribbed industrial titanium/composite bulkhead paneling with recessed horizontal status strips
// and clean metallic/roughness PBR variation. Supports dynamic cyan-clinical -> crimson-lockdown shift.

uniform vec4 primary_color : source_color = vec4(0.18, 0.22, 0.27, 1.0);
uniform vec4 rib_color : source_color = vec4(0.10, 0.13, 0.17, 1.0);
uniform vec4 strip_color : source_color = vec4(0.38, 0.92, 0.98, 1.0);
uniform vec4 alert_color : source_color = vec4(1.0, 0.20, 0.28, 1.0);
uniform float strip_energy : hint_range(0.0, 3.0) = 1.15;
uniform float alert_mix : hint_range(0.0, 1.0) = 0.0;
uniform float rib_density_y : hint_range(0.5, 8.0) = 2.4;
uniform float panel_width_x : hint_range(0.2, 4.0) = 0.45;
uniform float strip_height_y : hint_range(0.0, 10.0) = 2.85;
uniform float enable_status_strip : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(217.31, 513.79));
	p += dot(p, p + 31.17);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Tri-planar friendly horizontal coordinate (uses X on front/back walls, Z on side walls)
	float horiz = abs(v_world_normal.x) > 0.6 ? v_world_pos.z : v_world_pos.x;
	float vert = v_world_pos.y;

	vec2 p_uv = vec2(fract(horiz * panel_width_x), fract(vert * 0.42));
	vec2 p_id = vec2(floor(horiz * panel_width_x), floor(vert * 0.42));

	// Vertical panel seams & structural bevels
	float v_seam = 1.0 - smoothstep(0.015, 0.032, min(p_uv.x, 1.0 - p_uv.x));
	float h_seam = 1.0 - smoothstep(0.016, 0.034, min(p_uv.y, 1.0 - p_uv.y));
	float seam = clamp(v_seam + h_seam, 0.0, 1.0);

	// Horizontal industrial corrugation ribs on lower & upper dado bands
	float rib_wave = fract(vert * rib_density_y);
	float rib_groove = smoothstep(0.18, 0.30, rib_wave) * (1.0 - smoothstep(0.70, 0.82, rib_wave));
	float dado_band = step(vert, 1.45) + step(4.8, vert);
	float rib_factor = clamp(dado_band, 0.0, 1.0) * rib_groove;

	// Subtle anodized plate variation & brushed metallic micro-grain
	float plate_var = (hash21(p_id) - 0.5) * 0.08;
	float micro = hash21(vec2(floor(horiz * 24.0), floor(vert * 10.0))) * 0.05;

	vec3 col = mix(primary_color.rgb * (0.96 + plate_var + micro), rib_color.rgb, rib_factor * 0.65);
	col = mix(col, rib_color.rgb * 0.55, seam);

	// Recessed glowing horizontal status strip (pulsing calmly in cyan or urgently in crimson alert)
	float strip_dist = abs(vert - strip_height_y);
	float strip_core = (1.0 - smoothstep(0.035, 0.068, strip_dist)) * (1.0 - v_seam) * enable_status_strip;
	float strip_recess = (1.0 - smoothstep(0.068, 0.14, strip_dist)) * (1.0 - strip_core) * enable_status_strip;
	col = mix(col, rib_color.rgb * 0.45, strip_recess * 0.85);

	vec3 active_strip_col = mix(strip_color.rgb, alert_color.rgb, alert_mix);
	float pulse = 0.86 + 0.14 * sin(TIME * (2.2 + alert_mix * 5.0) + horiz * 0.35);

	// Crisp ribbed normal perturbation
	float n_y = (rib_wave < 0.25 ? 0.28 : (rib_wave > 0.75 ? -0.28 : 0.0)) * clamp(dado_band, 0.0, 1.0);
	float n_x = (p_uv.x < 0.04 ? -0.22 : (p_uv.x > 0.96 ? 0.22 : 0.0));
	vec3 n_vec = normalize(vec3(n_x, n_y, 1.0));
	NORMAL_MAP = n_vec * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.8;

	ALBEDO = mix(col, active_strip_col, strip_core);
	METALLIC = clamp(0.62 + rib_factor * 0.18 - seam * 0.35, 0.15, 0.88);
	ROUGHNESS = clamp(0.32 + rib_factor * 0.16 + seam * 0.35 - micro * 0.5, 0.16, 0.86);
	SPECULAR = 0.60;
	EMISSION = active_strip_col * (strip_core * strip_energy * pulse);
}
