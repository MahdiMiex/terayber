shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Soft translucent horizontal atmospheric mist ribbon separating skyline Layer 3 (-22..-36)
// from distant Layer 4 megastructures (-42..-68).

uniform vec4 mist_color : source_color = vec4(0.11, 0.21, 0.32, 1.0);
uniform float mist_opacity : hint_range(0.0, 0.6) = 0.22;
uniform float drift_speed = 0.012;
uniform float phase_seed = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	// Smooth bell fade vertically (dense near low/mid-city, soft fade at top & bottom)
	float v_fade = smoothstep(0.0, 0.28, UV.y) * smoothstep(1.0, 0.18, UV.y);
	float h_edge = smoothstep(0.0, 0.06, UV.x) * smoothstep(1.0, 0.94, UV.x);
	vec2 n_uv = vec2(UV.x * 14.0 + TIME * drift_speed + phase_seed, UV.y * 2.4 + phase_seed * 0.3);
	float wisp = 0.68 + 0.32 * value_noise(n_uv);
	float wisp2 = 0.78 + 0.22 * value_noise(n_uv * 2.3 - vec2(TIME * drift_speed * 1.6, 0.0));
	float alpha = v_fade * h_edge * wisp * wisp2 * mist_opacity;
	ALBEDO = mist_color.rgb;
	ALPHA = clamp(alpha, 0.0, 0.55);
}
