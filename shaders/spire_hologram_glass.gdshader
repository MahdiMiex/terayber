shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

// Fix Pass D: Crystal-Clear Reflective Architectural & Holographic Glass Shader.
// Crisp Fresnel specular edge reflections, fine parallax holographic scanlines,
// subtle etched calibration grid, and strictly controlled low-bloom emission so
// panoramic nocturnal skyline, Bio-Lab Cryo-Pods & Reactor Core remain vivid and sharp.

uniform vec4 tint_color : source_color = vec4(0.28, 0.76, 0.94, 0.10);
uniform vec4 rim_color : source_color = vec4(0.58, 0.96, 1.0, 1.0);
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.16;
uniform float grid_strength : hint_range(0.0, 1.0) = 0.11;
uniform float emission_scale : hint_range(0.0, 1.0) = 0.18;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n_v = normalize(NORMAL);
	vec3 v_v = normalize(VIEW);
	float ndv = clamp(dot(n_v, v_v), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.55);

	// Fine parallax holographic scanlines & crisp security micro-grid
	vec2 parallax_uv = v_world_pos.xy + v_v.xy * 0.16;
	float scan = 0.5 + 0.5 * sin(parallax_uv.y * 46.0 - TIME * 1.5);
	float scan_band = pow(scan, 8.0) * scanline_strength;
	float gx = 1.0 - smoothstep(0.008, 0.022, abs(fract(parallax_uv.x * 0.42) - 0.5));
	float gy = 1.0 - smoothstep(0.008, 0.022, abs(fract(parallax_uv.y * 0.42) - 0.5));
	float grid_etch = max(gx, gy) * grid_strength;

	// Crisp diagonal architectural glass reflection band (zero milky fog!)
	float diag_sheen = pow(max(0.0, sin((v_world_pos.x * 0.34 + v_world_pos.y * 0.52) + ndv * 1.8)), 16.0) * 0.20;

	vec3 col = mix(tint_color.rgb, rim_color.rgb, clamp(fres * 0.76 + diag_sheen + grid_etch, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(tint_color.a + fres * 0.32 + scan_band * 0.09 + grid_etch * 0.14 + diag_sheen * 0.22, 0.05, 0.48);
	METALLIC = 0.26;
	ROUGHNESS = 0.03;
	SPECULAR = 0.98;
	EMISSION = rim_color.rgb * ((fres * 0.50 + scan_band * 0.26 + grid_etch * 0.42) * emission_scale);
}
