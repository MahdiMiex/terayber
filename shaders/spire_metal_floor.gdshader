shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Act 3 Syndicate Spire & Bio-Lab Floor Shader (Restored 9caa5ba Glossy Dark Deck + Optical Circuit Fusion):
// Layered dark anodized steel deck plates + brushed titanium walkways + recessed perforated
// cable grating troughs + crisp floor lane guide LEDs + mirror-glossy smoked-glass center
// inlay with traveling glowing optical circuit traces & razor-sharp SSR reflections.

uniform vec4 titanium_color : source_color = vec4(0.16, 0.21, 0.27, 1.0);
uniform vec4 glass_panel_color : source_color = vec4(0.045, 0.082, 0.125, 1.0);
uniform vec4 seam_color : source_color = vec4(0.018, 0.028, 0.044, 1.0);
uniform vec4 accent_strip_color : source_color = vec4(0.32, 0.94, 1.0, 1.0);
uniform vec4 alert_strip_color : source_color = vec4(1.0, 0.22, 0.26, 1.0);
uniform float accent_energy : hint_range(0.0, 3.0) = 0.80;
uniform float circuit_energy : hint_range(0.0, 2.0) = 0.68;
uniform float panel_scale : hint_range(0.2, 4.0) = 0.52;
uniform float glass_roughness : hint_range(0.04, 0.40) = 0.068;
uniform float titanium_roughness : hint_range(0.10, 0.55) = 0.23;
uniform float metallic_base : hint_range(0.2, 1.0) = 0.86;
uniform float alert_mix : hint_range(0.0, 1.0) = 0.0;
uniform float keep_cyan_rim : hint_range(0.0, 1.0) = 0.0;
uniform float enable_lane_inlay : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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
	float is_top = step(0.65, wn.y) * enable_lane_inlay;
	vec2 wp = v_world_pos.xz;
	vec2 grid = wp * panel_scale;
	vec2 cell_id = floor(grid);
	vec2 cell_uv = fract(grid);

	// Primary beveled deck plate seams & corner fastener bolts
	float ex = min(cell_uv.x, 1.0 - cell_uv.x);
	float ey = min(cell_uv.y, 1.0 - cell_uv.y);
	float edge = min(ex, ey);
	float seam_mask = 1.0 - smoothstep(0.011, 0.026, edge);
	float bevel_mask = smoothstep(0.018, 0.046, edge) * (1.0 - smoothstep(0.046, 0.086, edge));
	vec2 c_uv = vec2(ex, ey);
	float bolt_d = length(c_uv - vec2(0.068, 0.068));
	float bolt_mask = 1.0 - smoothstep(0.011, 0.020, bolt_d);

	// Directional brushed titanium micro-grain + subtle traffic scuff variation
	float brush = value_noise(vec2(wp.x * 22.0, wp.y * 5.0)) * 0.55 + value_noise(vec2(wp.x * 58.0, wp.y * 12.0)) * 0.45;
	float panel_tone = (hash21(cell_id) - 0.5) * 0.095;
	float panel_rough_var = (hash21(cell_id + vec2(11.7, 29.1)) - 0.5) * 0.065;

	// Corridor Z-zone layering (walk lane centered at Z = -0.28):
	// 1) Central reflective smoked-glass & optical circuit inlay spine (Z in -0.82 .. +0.26)
	float dist_center = abs(wp.y + 0.28);
	float center_inlay_zone = (1.0 - smoothstep(0.48, 0.56, dist_center)) * is_top;
	// Structural brushed-titanium cross-ribs every ~5.8m breaking up the glass spine
	float cross_rib_open = smoothstep(0.09, 0.155, abs(fract(wp.x * 0.172) - 0.5));
	float glass_mask = center_inlay_zone * cross_rib_open * (1.0 - seam_mask);

	// Crisp glowing optical circuit traces running beneath the mirror-glossy smoked-glass inlay
	float trace_lane1 = 1.0 - smoothstep(0.011, 0.024, abs(wp.y + 0.46));
	float trace_lane2 = 1.0 - smoothstep(0.011, 0.024, abs(wp.y + 0.10));
	float trace_cross = (1.0 - smoothstep(0.013, 0.028, abs(fract(wp.x * 0.344) - 0.5))) * step(abs(wp.y + 0.28), 0.19);
	float circuit_mask = clamp((trace_lane1 + trace_lane2) * 0.68 + trace_cross * 0.82, 0.0, 1.0) * glass_mask;
	float data_wave = 0.40 + 0.60 * pow(0.5 + 0.5 * sin(wp.x * 0.85 - TIME * 2.6), 3.0);

	// 2) Brushed titanium walkway strips flanking the spine (dist_center in 0.56 .. 1.04)
	float walkway_zone = smoothstep(0.48, 0.56, dist_center) * (1.0 - smoothstep(1.00, 1.08, dist_center)) * is_top;

	// 3) Recessed perforated cable grating channels (Z ~ -1.66..-1.32 and Z ~ +0.76..+1.10)
	float grate_back = smoothstep(1.04, 1.09, -(wp.y + 0.28)) * (1.0 - smoothstep(1.38, 1.43, -(wp.y + 0.28)));
	float grate_front = smoothstep(1.04, 1.09, (wp.y + 0.28)) * (1.0 - smoothstep(1.38, 1.43, (wp.y + 0.28)));
	float grate_zone = clamp(grate_back + grate_front, 0.0, 1.0) * is_top;
	float slat_x = smoothstep(0.32, 0.44, abs(fract(wp.x * 6.5) - 0.5));
	float slat_z = smoothstep(0.40, 0.47, abs(fract(wp.y * 5.2) - 0.5));
	float grate_bar = clamp(max(slat_x, slat_z), 0.0, 1.0);
	float grate_hole = grate_zone * (1.0 - grate_bar);

	// Compose sleek dark anodized & brushed titanium colors
	vec3 anodized_col = titanium_color.rgb * 0.54 * (0.94 + panel_tone + (brush - 0.5) * 0.09);
	vec3 brushed_ti_col = titanium_color.rgb * 1.14 * (0.94 + panel_tone + (brush - 0.5) * 0.12);
	vec3 glass_col = glass_panel_color.rgb * (0.90 + panel_tone * 0.4);
	// Dark cable conduits faintly visible inside recessed grating voids
	float cable_line = smoothstep(0.28, 0.48, sin(wp.y * 28.0));
	vec3 trough_col = mix(seam_color.rgb * 0.62, vec3(0.10, 0.16, 0.21) * (1.0 - alert_mix * 0.35), cable_line * 0.46);

	vec3 base_col = anodized_col;
	base_col = mix(base_col, brushed_ti_col, clamp(walkway_zone + (center_inlay_zone * (1.0 - cross_rib_open)) + (1.0 - is_top) * 0.35, 0.0, 1.0));
	base_col = mix(base_col, glass_col, glass_mask);
	base_col = mix(base_col, brushed_ti_col * 0.78, grate_zone * grate_bar);
	base_col = mix(base_col, trough_col, grate_hole);

	// Crisp bevel highlights & fastener studs (not on glass inlay or grating holes)
	float non_glass = (1.0 - glass_mask) * (1.0 - grate_hole);
	base_col += vec3(0.062, 0.082, 0.102) * bevel_mask * non_glass;
	base_col = mix(base_col, brushed_ti_col * 1.30, bolt_mask * non_glass * 0.68);
	base_col = mix(base_col, seam_color.rgb, seam_mask);

	// Crisp recessed floor lane guide LED strips flanking the walkway (Z ~ -1.32 and Z ~ +0.76)
	float rail_back = 1.0 - smoothstep(0.018, 0.038, abs(wp.y + 1.32));
	float rail_front = 1.0 - smoothstep(0.018, 0.038, abs(wp.y - 0.76));
	float rail_dash = step(0.18, fract(wp.x * 0.38));
	float strip_mask = clamp((rail_back + rail_front) * rail_dash, 0.0, 1.0) * is_top;

	// Recessed guide housing dark groove
	float rail_groove = clamp(
		(1.0 - smoothstep(0.038, 0.068, abs(wp.y + 1.32))) +
		(1.0 - smoothstep(0.038, 0.068, abs(wp.y - 0.76))),
		0.0, 1.0
	) * (1.0 - strip_mask) * is_top;
	base_col = mix(base_col, seam_color.rgb * 0.72, rail_groove * 0.88);

	// Color routing: in Sub-Zone 5 Reactor Core (keep_cyan_rim=1.0), center circuit pulses molten crimson-amber
	// while the outer floor-circuit rim rails stay razor-sharp cool cyan for cinematic two-tone contrast!
	vec3 center_col = mix(accent_strip_color.rgb, alert_strip_color.rgb, alert_mix);
	vec3 rim_col = mix(center_col, accent_strip_color.rgb, keep_cyan_rim);
	float pulse = 0.88 + 0.12 * sin(TIME * (1.8 + alert_mix * 4.0) + wp.x * 0.24);

	// Architectural normal map (crisp plate bevels + cable grating slats + brushed grain)
	float bx = (cell_uv.x < 0.05 ? -1.0 : (cell_uv.x > 0.95 ? 1.0 : 0.0)) * bevel_mask * 0.30 * non_glass;
	float by = (cell_uv.y < 0.05 ? -1.0 : (cell_uv.y > 0.95 ? 1.0 : 0.0)) * bevel_mask * 0.30 * non_glass;
	float gx = (fract(wp.x * 6.5) < 0.5 ? -0.28 : 0.28) * grate_zone * grate_bar;
	vec3 n_map = normalize(vec3(bx + gx + (brush - 0.5) * 0.045 * non_glass, by, 1.0));
	NORMAL_MAP = n_map * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.88;

	// Crisp SSR roughness contrast: polished glass/inlay ~0.068, brushed titanium ~0.23, anodized steel ~0.35, grating hole ~0.84
	float mat_rough = mix(0.35, titanium_roughness, clamp(walkway_zone + (center_inlay_zone * (1.0 - cross_rib_open)), 0.0, 1.0));
	mat_rough = mix(mat_rough, glass_roughness, glass_mask);
	mat_rough = mix(mat_rough, 0.28, grate_zone * grate_bar);
	mat_rough = mix(mat_rough, 0.84, grate_hole);
	mat_rough += panel_rough_var * (1.0 - glass_mask) + (brush - 0.5) * 0.05 * non_glass + seam_mask * 0.42 + rail_groove * 0.24;

	float mat_metal = mix(metallic_base * 0.88, metallic_base, walkway_zone);
	mat_metal = mix(mat_metal, 0.96, glass_mask);
	mat_metal = mix(mat_metal, 0.18, grate_hole);
	mat_metal *= (1.0 - seam_mask * 0.65 - rail_groove * 0.50);

	vec3 final_albedo = mix(base_col, rim_col, strip_mask * 0.88);
	final_albedo = mix(final_albedo, center_col, circuit_mask * 0.48);

	ALBEDO = final_albedo;
	METALLIC = clamp(mat_metal, 0.10, 0.96);
	ROUGHNESS = clamp(mat_rough, 0.045, 0.90);
	SPECULAR = mix(0.70, 0.96, glass_mask);
	EMISSION = (rim_col * strip_mask * accent_energy + center_col * circuit_mask * circuit_energy * data_wave) * pulse;
}
