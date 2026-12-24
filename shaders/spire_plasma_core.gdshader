shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

// Fix Pass D: High-Contrast Swirling Molten Crimson-Amber Plasma Reactor Core Shader.
// Multi-octave domain-warped helical plasma turbulence, magnetic harmonic wave ripples,
// deep obsidian-crimson troughs contrasting blazing amber-gold plasma filaments,
// Director Vex Phase 2 overdrive reactivity, and strictly controlled HDR ceiling (ZERO bloom washout!).

uniform vec4 core_deep : source_color = vec4(0.11, 0.015, 0.045, 1.0);
uniform vec4 core_crimson : source_color = vec4(0.92, 0.12, 0.22, 1.0);
uniform vec4 core_amber : source_color = vec4(1.0, 0.54, 0.16, 1.0);
uniform vec4 core_hot : source_color = vec4(1.0, 0.88, 0.64, 1.0);
uniform float pulse_boost : hint_range(0.0, 1.5) = 0.0;
uniform float swirl_speed : hint_range(0.1, 4.0) = 1.15;
uniform float mobile_fast_shader : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise_lut : filter_linear_mipmap, repeat_enable;

varying vec3 v_local_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.52;
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p = mat2(vec2(1.62, 1.24), vec2(-1.24, 1.62)) * p + vec2(1.7, 3.1);
		amp *= 0.5;
	}
	return v;
}

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	float t = TIME * swirl_speed * (1.0 + pulse_boost * 0.75);
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.3);

	// Seamless cylindrical helical coordinates wrapping smoothly around the reactor column
	float angle = atan(v_local_pos.z, v_local_pos.x);
	vec2 cyl_uv = vec2(angle * 1.91 + v_local_pos.y * 0.44 - t * 0.58, v_local_pos.y * 0.82 - t * 0.88);

	// Domain-warped swirling molten plasma turbulence
	vec2 warp;
	float turb;
	if (mobile_fast_shader > 0.5) {
		vec4 lut_w = texture(noise_lut, cyl_uv * 0.12 + vec2(0.0, t * 0.045));
		warp = mix(vec2(0.18), vec2(0.84), lut_w.rg);
		turb = mix(0.16, 0.88, texture(noise_lut, cyl_uv * 0.19 + warp * 0.28 + vec2(0.13, -t * 0.05)).g);
	} else {
		warp = vec2(
			fbm(cyl_uv + vec2(0.0, t * 0.34)),
			fbm(cyl_uv + vec2(4.3, -t * 0.46))
		);
		turb = fbm(cyl_uv * 1.55 + warp * 2.30);
	}
	float ridge = 1.0 - abs(turb * 2.0 - 1.0);
	float filament = pow(clamp(ridge, 0.0, 1.0), 3.6);

	// Vertical magnetic containment harmonic waves & pulse bands
	float wave_ripple = pow(0.5 + 0.5 * sin(v_local_pos.y * 4.2 - t * 3.8 + warp.x * 2.2), 6.0);
	float mag_ring = 1.0 - smoothstep(0.04, 0.14, abs(fract(v_local_pos.y * 0.38 - t * 0.16) - 0.5));

	// High-contrast molten palette: deep obsidian-crimson troughs -> fiery crimson -> incandescent amber filaments
	vec3 plasma = mix(core_deep.rgb, core_crimson.rgb, smoothstep(0.24, 0.78, turb));
	plasma = mix(plasma, core_amber.rgb, clamp(filament * 0.72 + wave_ripple * 0.28, 0.0, 0.82));
	plasma = mix(plasma, core_hot.rgb, clamp(pow(filament, 3.0) * 0.36 + mag_ring * 0.14 + fres * 0.14, 0.0, 0.38));

	float heartbeat = 0.88 + 0.12 * sin(TIME * (2.8 + pulse_boost * 3.8));
	float emit_str = (0.48 + filament * 0.42 + wave_ripple * 0.20 + fres * 0.18) * heartbeat * (1.0 + pulse_boost * 0.18);

	ALBEDO = plasma;
	METALLIC = 0.10;
	ROUGHNESS = 0.18;
	SPECULAR = 0.78;
	EMISSION = plasma * clamp(emit_str, 0.30, 0.96);
}
