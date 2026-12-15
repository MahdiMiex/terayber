shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Act 3 Syndicate Spire & Bio-Lab Floor Shader:
// Polished brushed-titanium & dark smoked-glass reflective deck panels with crisp geometric seams
// and strong SSR reflections (zero rain puddles, zero outdoor street asphalt).

uniform vec4 titanium_color : source_color = vec4(0.14, 0.175, 0.22, 1.0);
uniform vec4 glass_panel_color : source_color = vec4(0.055, 0.082, 0.118, 1.0);
uniform vec4 seam_color : source_color = vec4(0.025, 0.038, 0.055, 1.0);
uniform vec4 accent_strip_color : source_color = vec4(0.32, 0.90, 0.96, 1.0);
uniform float accent_energy : hint_range(0.0, 3.0) = 0.72;
uniform float panel_scale : hint_range(0.2, 4.0) = 0.55;
uniform float glass_roughness : hint_range(0.04, 0.40) = 0.09;
uniform float titanium_roughness : hint_range(0.10, 0.55) = 0.24;
uniform float metallic_base : hint_range(0.2, 1.0) = 0.82;
uniform float alert_mix : hint_range(0.0, 1.0) = 0.0;
uniform vec4 alert_strip_color : source_color = vec4(1.0, 0.18, 0.24, 1.0);

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	vec2 grid = wp * panel_scale;
	vec2 cell_id = floor(grid);
	vec2 cell_uv = fract(grid);

	// Crisp recessed panel seams
	float edge_x = min(cell_uv.x, 1.0 - cell_uv.x);
	float edge_y = min(cell_uv.y, 1.0 - cell_uv.y);
	float edge = min(edge_x, edge_y);
	float seam_mask = 1.0 - smoothstep(0.014, 0.032, edge);
	float bevel_mask = smoothstep(0.018, 0.055, edge) * (1.0 - smoothstep(0.055, 0.095, edge));

	// Brushed-titanium fine directional micro-grain
	float brush = hash21(vec2(floor(wp.x * 26.0), floor(wp.y * 6.0))) * 0.5
		+ hash21(vec2(floor(wp.x * 52.0), floor(wp.y * 12.0))) * 0.5;
	float panel_tone = (hash21(cell_id) - 0.5) * 0.06;

	// Central dark smoked-glass reflective inlay strip along the main combat corridor (Z in -1.1..+0.55)
	float center_lane = smoothstep(1.32, 0.88, abs(wp.y + 0.28));
	// Alternating structural titanium cross-ribs every ~6.5m
	float cross_rib = smoothstep(0.08, 0.18, abs(fract(wp.x * 0.155) - 0.5));
	float glass_mask = center_lane * cross_rib * (1.0 - seam_mask);

	vec3 ti_col = titanium_color.rgb * (0.94 + panel_tone + (brush - 0.5) * 0.08);
	vec3 gl_col = glass_panel_color.rgb * (0.92 + panel_tone * 0.5);
	vec3 base_col = mix(ti_col, gl_col, glass_mask);
	base_col += vec3(0.045, 0.06, 0.075) * bevel_mask;
	base_col = mix(base_col, seam_color.rgb, seam_mask);

	// Subtle recessed deck guide light rails flanking the main corridor (Z ≈ -1.55 and Z ≈ +0.92)
	float rail_back = 1.0 - smoothstep(0.028, 0.058, abs(wp.y + 1.56));
	float rail_front = 1.0 - smoothstep(0.028, 0.058, abs(wp.y - 0.94));
	float rail_dash = step(0.14, fract(wp.x * 0.25));
	float strip_mask = clamp((rail_back + rail_front) * rail_dash, 0.0, 1.0);

	vec3 strip_col = mix(accent_strip_color.rgb, alert_strip_color.rgb, alert_mix);
	float pulse = 0.88 + 0.12 * sin(TIME * (1.8 + alert_mix * 4.2) + wp.x * 0.22);

	// Crisp geometric bevel normal map for architectural panel sheen
	float nx = (smoothstep(0.015, 0.055, cell_uv.x) - smoothstep(0.945, 0.985, cell_uv.x)) * 0.0;
	float bx = (cell_uv.x < 0.05 ? -1.0 : (cell_uv.x > 0.95 ? 1.0 : 0.0)) * bevel_mask * 0.22;
	float by = (cell_uv.y < 0.05 ? -1.0 : (cell_uv.y > 0.95 ? 1.0 : 0.0)) * bevel_mask * 0.22;
	vec3 n_map = normalize(vec3(bx + (brush - 0.5) * 0.04 + nx, by, 1.0));
	NORMAL_MAP = n_map * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.65;

	ALBEDO = mix(base_col, strip_col, strip_mask * 0.85);
	METALLIC = mix(metallic_base, 0.94, glass_mask) * (1.0 - seam_mask * 0.6);
	ROUGHNESS = clamp(mix(titanium_roughness + (brush - 0.5) * 0.05, glass_roughness, glass_mask) + seam_mask * 0.42, 0.05, 0.88);
	SPECULAR = mix(0.65, 0.92, glass_mask);
	EMISSION = strip_col * (strip_mask * accent_energy * pulse);
}
