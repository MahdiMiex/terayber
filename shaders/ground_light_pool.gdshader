shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// Soft radial/elliptical wet-asphalt headlight/underbody pool shader.
// Smoothly fades to 0.0 alpha at quad borders — ZERO hard edges or glowing boxes.

uniform vec4 pool_color : source_color = vec4(1.0, 0.84, 0.56, 1.0);
uniform float pool_opacity : hint_range(0.0, 1.0) = 0.28;
uniform float dual_beam_split : hint_range(0.0, 1.0) = 0.65;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0; // -1..+1
	float r = length(p);
	float radial = (1.0 - smoothstep(0.15, 0.96, r));
	radial = radial * radial;
	// Twin subtle headlight lobes along V (car Z axis) when dual_beam_split > 0
	float lobe_a = exp(-pow((p.y - 0.32) / 0.34, 2.0));
	float lobe_b = exp(-pow((p.y + 0.32) / 0.34, 2.0));
	float lobes = mix(1.0, clamp(lobe_a + lobe_b, 0.0, 1.0), dual_beam_split);
	// Taper off slightly toward near edge so pool connects smoothly under bumper
	float x_env = smoothstep(-0.98, -0.45, p.x) * (1.0 - smoothstep(0.20, 0.98, p.x));
	float a = clamp(pool_opacity * radial * lobes * mix(1.0, x_env, dual_beam_split * 0.7), 0.0, 1.0);
	ALBEDO = pool_color.rgb * a;
	ALPHA = a;
}
