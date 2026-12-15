shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Act 3 Syndicate Spire & Bio-Lab Floor Shader (Phase 7A PBR Overhaul):
// Layered dark anodized steel deck plates + brushed titanium walkways + recessed cable grating
// strips + crisp floor lane guide LEDs + low-roughness center inlays for razor-sharp SSR reflections.

uniform vec4 titanium_color : source_color = vec4(0.17, 0.21, 0.26, 1.0);
uniform vec4 glass_panel_color : source_color = vec4(0.055, 0.085, 0.125, 1.0);
uniform vec4 seam_color : source_color = vec4(0.022, 0.032, 0.048, 1.0);
uniform vec4 accent_strip_color : source_color = vec4(0.34, 0.92, 0.98, 1.0);
uniform float accent_energy : hint_range(0.0, 3.0) = 0.72;
uniform float panel_scale : hint_range(0.2, 4.0) = 0.52;
uniform float glass_roughness : hint_range(0.04, 0.40) = 0.075;
uniform float titanium_roughness : hint_range(0.10, 0.55) = 0.26;
uniform float metallic_base : hint_range(0.2, 1.0) = 0.84;
uniform float alert_mix : hint_range(0.0, 1.0) = 0.0;
uniform vec4 alert_strip_color : source_color = vec4(1.0, 0.18, 0.26, 1.0);

varying vec3 v_world_pos;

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
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	vec2 grid = wp * panel_scale;
	vec2 cell_id = floor(grid);
	vec2 cell_uv = fract(grid);

	// Primary beveled deck plate seams & corner fastener bolts
	float ex = min(cell_uv.x, 1.0 - cell_uv.x);
	float ey = min(cell_uv.y, 1.0 - cell_uv.y);
	float edge = min(ex, ey);
	float seam_mask = 1.0 - smoothstep(0.012, 0.028, edge);
	float bevel_mask = smoothstep(0.018, 0.048, edge) * (1.0 - smoothstep(0.048, 0.088, edge));
	vec2 c_uv = vec2(ex, ey);
	float bolt_d = length(c_uv - vec2(0.068, 0.068));
	float bolt_mask = 1.0 - smoothstep(0.011, 0.020, bolt_d);

	// Directional brushed titanium micro-grain + subtle traffic scuff variation
	float brush = value_noise(vec2(wp.x * 22.0, wp.y * 5.0)) * 0.55 + value_noise(vec2(wp.x * 58.0, wp.y * 12.0)) * 0.45;
	float panel_tone = (hash21(cell_id) - 0.5) * 0.09;
	float panel_rough_var = (hash21(cell_id + vec2(11.7, 29.1)) - 0.5) * 0.07;

	// Corridor Z-zone layering (walk lane centered at Z = -0.28):
	// 1) Central reflective smoked-titanium/glass inlay spine (Z in -0.82 .. +0.26)
	float dist_center = abs(wp.y + 0.28);
	float center_inlay_zone = 1.0 - smoothstep(0.50, 0.58, dist_center);
	// Structural brushed-titanium cross-ribs every ~5.8m breaking up the glass spine
	float cross_rib_open = smoothstep(0.09, 0.16, abs(fract(wp.x * 0.172) - 0.5));
	float glass_mask = center_inlay_zone * cross_rib_open * (1.0 - seam_mask);

	// 2) Brushed titanium walkway strips flanking the spine (dist_center in 0.58 .. 1.04)
	float walkway_zone = smoothstep(0.50, 0.58, dist_center) * (1.0 - smoothstep(1.00, 1.08, dist_center));

	// 3) Recessed perforated cable grating channels (Z ≈ -1.66..-1.32 and Z ≈ +0.76..+1.10)
	float grate_back = smoothstep(1.04, 1.09, -(wp.y + 0.28)) * (1.0 - smoothstep(1.38, 1.43, -(wp.y + 0.28)));
	float grate_front = smoothstep(1.04, 1.09, (wp.y + 0.28)) * (1.0 - smoothstep(1.38, 1.43, (wp.y + 0.28)));
	float grate_zone = clamp(grate_back + grate_front, 0.0, 1.0);
	// Grating slats running across X + longitudinal support ribs
	float slat_x = smoothstep(0.32, 0.44, abs(fract(wp.x * 6.5) - 0.5));
	float slat_z = smoothstep(0.40, 0.47, abs(fract(wp.y * 5.2) - 0.5));
	float grate_bar = clamp(max(slat_x, slat_z), 0.0, 1.0);
	float grate_hole = grate_zone * (1.0 - grate_bar);

	// 4) Outer dark anodized steel structural deck skirts (dist_center > 1.42)
	float outer_steel_zone = smoothstep(1.38, 1.45, dist_center);

	// Compose material colors
	vec3 anodized_col = titanium_color.rgb * 0.56 * (0.94 + panel_tone + (brush - 0.5) * 0.08);
	vec3 brushed_ti_col = titanium_color.rgb * 1.12 * (0.94 + panel_tone + (brush - 0.5) * 0.11);
	vec3 glass_col = glass_panel_color.rgb * (0.92 + panel_tone * 0.4);
	// Dark cable conduits faintly visible inside recessed grating voids
	float cable_line = smoothstep(0.28, 0.48, sin(wp.y * 28.0));
	vec3 trough_col = mix(seam_color.rgb * 0.65, vec3(0.11, 0.16, 0.20) * (1.0 - alert_mix * 0.35), cable_line * 0.45);

	vec3 base_col = anodized_col;
	base_col = mix(base_col, brushed_ti_col, walkway_zone + (center_inlay_zone * (1.0 - cross_rib_open)));
	base_col = mix(base_col, glass_col, glass_mask);
	base_col = mix(base_col, brushed_ti_col * 0.78, grate_zone * grate_bar);
	base_col = mix(base_col, trough_col, grate_hole);

	// Crisp bevel highlights & fastener studs (not on glass inlay or grating holes)
	float non_glass = (1.0 - glass_mask) * (1.0 - grate_hole);
	base_col += vec3(0.055, 0.072, 0.090) * bevel_mask * non_glass;
	base_col = mix(base_col, brushed_ti_col * 1.25, bolt_mask * non_glass * 0.65);
	base_col = mix(base_col, seam_color.rgb, seam_mask);

	// Subtle recessed floor lane guide LED strips flanking the walkway (Z ≈ -1.32 and Z ≈ +0.76)
	float rail_back = 1.0 - smoothstep(0.022, 0.044, abs(wp.y + 1.32));
	float rail_front = 1.0 - smoothstep(0.022, 0.044, abs(wp.y - 0.76));
	float rail_dash = step(0.20, fract(wp.x * 0.38));
	float strip_mask = clamp((rail_back + rail_front) * rail_dash, 0.0, 1.0);

	// Recessed guide housing dark groove
	float rail_groove = clamp(
		(1.0 - smoothstep(0.042, 0.072, abs(wp.y + 1.32))) +
		(1.0 - smoothstep(0.042, 0.072, abs(wp.y - 0.76))),
		0.0, 1.0
	) * (1.0 - strip_mask);
	base_col = mix(base_col, seam_color.rgb * 0.75, rail_groove * 0.85);

	vec3 strip_col = mix(accent_strip_color.rgb, alert_strip_color.rgb, alert_mix);
	float pulse = 0.88 + 0.12 * sin(TIME * (1.8 + alert_mix * 4.2) + wp.x * 0.24);

	// Architectural normal map (bevels + cable grating slats + brushed grain)
	float bx = (cell_uv.x < 0.05 ? -1.0 : (cell_uv.x > 0.95 ? 1.0 : 0.0)) * bevel_mask * 0.26 * non_glass;
	float by = (cell_uv.y < 0.05 ? -1.0 : (cell_uv.y > 0.95 ? 1.0 : 0.0)) * bevel_mask * 0.26 * non_glass;
	float gx = (fract(wp.x * 6.5) < 0.5 ? -0.25 : 0.25) * grate_zone * grate_bar;
	vec3 n_map = normalize(vec3(bx + gx + (brush - 0.5) * 0.04 * non_glass, by, 1.0));
	NORMAL_MAP = n_map * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.78;

	// Crisp SSR roughness contrast: polished glass/inlay ~0.075, brushed titanium ~0.26, anodized steel ~0.38, grating hole ~0.82
	float mat_rough = mix(0.38, titanium_roughness, walkway_zone + (center_inlay_zone * (1.0 - cross_rib_open)));
	mat_rough = mix(mat_rough, glass_roughness, glass_mask);
	mat_rough = mix(mat_rough, 0.30, grate_zone * grate_bar);
	mat_rough = mix(mat_rough, 0.84, grate_hole);
	mat_rough += panel_rough_var * (1.0 - glass_mask) + (brush - 0.5) * 0.05 * non_glass + seam_mask * 0.42;

	float mat_metal = mix(metallic_base * 0.88, metallic_base, walkway_zone);
	mat_metal = mix(mat_metal, 0.95, glass_mask);
	mat_metal = mix(mat_metal, 0.20, grate_hole);
	mat_metal *= (1.0 - seam_mask * 0.65);

	ALBEDO = mix(base_col, strip_col, strip_mask * 0.88);
	METALLIC = clamp(mat_metal, 0.10, 0.96);
	ROUGHNESS = clamp(mat_rough, 0.05, 0.90);
	SPECULAR = mix(0.66, 0.95, glass_mask);
	EMISSION = strip_col * (strip_mask * accent_energy * pulse);
}
