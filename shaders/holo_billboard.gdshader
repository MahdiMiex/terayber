shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

// Weathered vertical holographic cyber-billboard shader for Layer 3 skyline facades (Z = -22..-34).
// Renders crisp pixel-typographic signage with fine CRT scanlines, subtle atmospheric haze,
// and gentle flicker without blowing out HDR bloom.

uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform vec4 tint_color : source_color = vec4(1.0, 0.72, 0.36, 1.0);
uniform vec4 haze_color : source_color = vec4(0.094, 0.173, 0.259, 1.0);
uniform float emission_strength : hint_range(0.1, 1.5) = 0.82;
uniform float flicker_phase = 0.0;
uniform float haze_amount : hint_range(0.0, 0.85) = 0.28;
uniform float scanline_density = 64.0;

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	float scan = 0.88 + 0.12 * sin(UV.y * scanline_density * 3.14159 - TIME * 4.5 + flicker_phase);
	float sweep_band = smoothstep(0.0, 0.12, abs(fract(UV.y - TIME * 0.14 + flicker_phase * 0.17) - 0.5));
	float sweep_boost = mix(1.16, 1.0, sweep_band);

	// Gentle irregular electrical flicker (stays subtle and non-strobing)
	float flick = 0.92 + 0.06 * sin(TIME * 7.3 + flicker_phase) + 0.02 * sin(TIME * 23.1 + flicker_phase * 2.7);
	if (sin(TIME * 1.9 + flicker_phase * 3.1) > 0.96) {
		flick *= 0.76;
	}

	// Dark metallic backing + glowing weathered holographic graphics
	vec3 panel_col = tex.rgb * scan * sweep_boost * flick;
	float luma = max(tex.r, max(tex.g, tex.b));
	vec3 lit_col = panel_col * mix(0.42, emission_strength, smoothstep(0.12, 0.65, luma));
	vec3 final_col = mix(lit_col, haze_color.rgb * 0.95, haze_amount);

	ALBEDO = final_col;
	ALPHA = 1.0;
}
