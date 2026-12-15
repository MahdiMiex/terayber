shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

// Phase 11D: Reflective Reinforced Architectural & Holographic Glass Shader.
// Crisp Fresnel specular edge highlight, subtle parallax scanlines & micro-etching grid,
// strictly controlled low-bloom emission so vistas and cryo-pods stay crystal clear.

uniform vec4 tint_color : source_color = vec4(0.34, 0.78, 0.94, 0.13);
uniform vec4 rim_color : source_color = vec4(0.58, 0.95, 1.0, 1.0);
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.22;
uniform float grid_strength : hint_range(0.0, 1.0) = 0.14;
uniform float emission_scale : hint_range(0.0, 1.0) = 0.24;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n_v = normalize(NORMAL);
	vec3 v_v = normalize(VIEW);
	float ndv = clamp(dot(n_v, v_v), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.35);

	// Subtle view-parallax holographic micro-scanlines & etched security grid
	vec2 parallax_uv = v_world_pos.xy + v_v.xy * 0.18;
	float scan = 0.5 + 0.5 * sin(parallax_uv.y * 42.0 - TIME * 1.4);
	float scan_band = pow(scan, 6.0) * scanline_strength;
	float gx = 1.0 - smoothstep(0.012, 0.032, abs(fract(parallax_uv.x * 0.45) - 0.5));
	float gy = 1.0 - smoothstep(0.012, 0.032, abs(fract(parallax_uv.y * 0.45) - 0.5));
	float grid_etch = max(gx, gy) * grid_strength;

	// Clean diagonal architectural reflection sheen
	float diag_sheen = pow(max(0.0, sin((v_world_pos.x * 0.35 + v_world_pos.y * 0.55) + ndv * 1.6)), 12.0) * 0.16;

	vec3 col = mix(tint_color.rgb, rim_color.rgb, clamp(fres * 0.72 + diag_sheen + grid_etch, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(tint_color.a + fres * 0.34 + scan_band * 0.10 + grid_etch * 0.16 + diag_sheen * 0.24, 0.07, 0.56);
	METALLIC = 0.24;
	ROUGHNESS = 0.04;
	SPECULAR = 0.96;
	EMISSION = rim_color.rgb * ((fres * 0.55 + scan_band * 0.28 + grid_etch * 0.45) * emission_scale);
}
