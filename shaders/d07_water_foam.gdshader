shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Port Sector 07 — Animated Waterline Lapping White Surf Foam & Underwater Contact Shadow Skirt.
// Supports 3 authentic harbor waterline craft modes:
//   foam_mode = 0: Linear Pier / Pilings Quay Wall Skirt (UV.y = 0 at wall -> 1 into open water)
//   foam_mode = 1: Oval / Hull Waterline Surf Collar (hugs moored cargo ship hulls & bulbous bows)
//   foam_mode = 2: Rocky Breakwater / Riprap Perimeter Surf (frothy broken white waves around boulders)

uniform vec4 foam_col : source_color = vec4(0.955, 0.988, 1.0, 0.86);
uniform vec4 shadow_col : source_color = vec4(0.020, 0.092, 0.148, 0.62);
uniform int foam_mode = 0;
uniform float foam_scale = 1.0;
uniform float lap_speed = 1.45;
uniform float foam_intensity = 0.88;
uniform float shadow_intensity = 0.62;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.13, 311.71));
	p += dot(p, p + 41.37);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm2(vec2 p) {
	float v = vnoise(p) * 0.62;
	v += vnoise(p * 2.13 + vec2(5.2, 3.7)) * 0.28;
	v += vnoise(p * 4.41 - vec2(2.9, 7.1)) * 0.10;
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * lap_speed;
	vec2 wp = v_world_pos.xz * foam_scale;

	float dark_a = 0.0;
	float foam_a = 0.0;

	if (foam_mode == 0) {
		// Linear Pier / Quay Wall Skirt: UV.y = 0.0 right under overhanging pier, UV.y = 1.0 outward in water
		float end_fade = smoothstep(0.0, 0.06, UV.x) * smoothstep(1.0, 0.94, UV.x);
		float n_lap = fbm2(vec2(wp.x * 0.42 + t * 0.22, wp.y * 0.65 - t * 0.36));
		float n_lace = fbm2(vec2(wp.x * 1.15 - t * 0.18, wp.y * 1.65 + t * 0.28));
		float surge = 0.07 * sin(wp.x * 0.55 + t * 1.35) + (n_lap - 0.5) * 0.26;
		float d = UV.y + surge;

		// Deep dark shadow recess right under the pier deck & pilings (UV.y = 0.0..0.52)
		dark_a = (1.0 - smoothstep(0.05, 0.72, UV.y)) * shadow_intensity * end_fade;

		// Crisp bright lapping white foam line right at the piling/waterline edge (UV.y ~ 0.10..0.46)
		float core = smoothstep(0.01, 0.09, UV.y) * (1.0 - smoothstep(0.14, 0.42, d));
		float frothy_lace = smoothstep(0.06, 0.18, UV.y) * (1.0 - smoothstep(0.28, 0.82, d)) * smoothstep(0.46, 0.76, n_lace);
		float pulse = 0.78 + 0.22 * sin(wp.x * 0.48 - t * 1.6 + n_lap * 4.0);
		foam_a = clamp((core * 0.95 + frothy_lace * 0.68) * pulse, 0.0, 1.0) * foam_intensity * end_fade;
	} else if (foam_mode == 1) {
		// Ship Hull Waterline & Bulbous Bow Collar: crisp bright white surf hugging tightly OUTSIDE the red hull!
		vec2 d2 = (UV - vec2(0.5)) * 2.0;
		float r = length(d2);
		float n_lap = fbm2(vec2(wp.x * 0.48 + t * 0.22, wp.y * 0.48 - t * 0.26));
		float n_lace = fbm2(vec2(wp.x * 1.35 - t * 0.26, wp.y * 1.35 + t * 0.24));
		float r_w = r + (n_lap - 0.5) * 0.11 + 0.025 * sin(atan(d2.y, d2.x) * 10.0 + t * 1.7);

		// Dark hull underwater contact reflection spreading cleanly outside the hull footprint
		dark_a = smoothstep(1.0, 0.62, r) * shadow_intensity;

		// Crisp bright white lapping surf ribbon cleanly outside hull waterline (r ~ 0.72..0.92!)
		float ring_core = smoothstep(0.66, 0.76, r_w) * smoothstep(0.92, 0.79, r_w);
		float ring_lace = smoothstep(0.72, 0.82, r_w) * smoothstep(0.99, 0.84, r_w) * smoothstep(0.42, 0.74, n_lace);
		float pulse = 0.82 + 0.18 * sin(wp.x * 0.55 + wp.y * 0.45 + t * 1.85);
		foam_a = clamp((ring_core * 1.0 + ring_lace * 0.68) * pulse, 0.0, 1.0) * foam_intensity;
	} else {
		// Armored Stone Breakwater / Riprap Perimeter Surf: frothy surging white waves breaking around outer boulders!
		vec2 d2 = (UV - vec2(0.5)) * 2.0;
		float r = length(d2);
		float n_big = fbm2(vec2(wp.x * 0.38 + t * 0.18, wp.y * 0.38 - t * 0.22));
		float n_froth = fbm2(vec2(wp.x * 1.25 - t * 0.30, wp.y * 1.25 + t * 0.26));
		float r_w = r + (n_big - 0.5) * 0.16 + 0.038 * sin(wp.x * 0.65 + t * 2.1);

		dark_a = smoothstep(1.0, 0.58, r) * shadow_intensity;
		float surf_band = smoothstep(0.62, 0.74, r_w) * smoothstep(0.95, 0.77, r_w);
		float froth_breaks = smoothstep(0.68, 0.80, r_w) * smoothstep(1.0, 0.82, r_w) * smoothstep(0.36, 0.70, n_froth);
		float surge_pulse = 0.78 + 0.22 * sin(t * 1.75 + n_big * 5.2);
		foam_a = clamp((surf_band * 1.0 + froth_breaks * 0.82) * surge_pulse, 0.0, 1.0) * foam_intensity;
	}

	// Composite crisp white foam OVER dark underwater contact shadow cleanly
	float out_a = clamp(foam_a + dark_a * (1.0 - foam_a), 0.0, 0.96);
	vec3 out_col = mix(shadow_col.rgb, foam_col.rgb, clamp(foam_a / max(out_a, 0.001), 0.0, 1.0));
	ALBEDO = out_col;
	ALPHA = out_a;
}
