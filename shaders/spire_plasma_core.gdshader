shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

// Phase 11D: High-Fidelity Animated Swirling Crimson-Amber Plasma Reactor Core Shader.
// Multi-octave swirling plasma turbulence, rising magnetic containment wave ripples,
// hot incandescent core filaments, and Director Vex Phase 2 overdrive reactivity.
// Strictly NO flat unshaded red slabs!

uniform vec4 core_deep : source_color = vec4(0.18, 0.02, 0.06, 1.0);
uniform vec4 core_crimson : source_color = vec4(0.95, 0.14, 0.24, 1.0);
uniform vec4 core_amber : source_color = vec4(1.0, 0.58, 0.22, 1.0);
uniform vec4 core_hot : source_color = vec4(1.0, 0.90, 0.74, 1.0);
uniform float pulse_boost : hint_range(0.0, 1.5) = 0.0;
uniform float swirl_speed : hint_range(0.1, 4.0) = 1.0;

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
	float fres = pow(1.0 - ndv, 2.1);

	// Cylindrical spiral coordinates for seamless wrapping around the reactor column
	float angle = atan(v_local_pos.z, v_local_pos.x);
	vec2 cyl_uv = vec2(angle * 1.91 + v_local_pos.y * 0.42 - t * 0.55, v_local_pos.y * 0.78 - t * 0.85);

	// Domain-warped swirling plasma turbulence
	vec2 warp = vec2(
		fbm(cyl_uv + vec2(0.0, t * 0.32)),
		fbm(cyl_uv + vec2(4.3, -t * 0.44))
	);
	float turb = fbm(cyl_uv * 1.45 + warp * 2.15);
	float ridge = 1.0 - abs(turb * 2.0 - 1.0);
	float filament = pow(clamp(ridge, 0.0, 1.0), 3.2);

	// Vertical magnetic containment pulse ripples & harmonic rings
	float wave_ripple = pow(0.5 + 0.5 * sin(v_local_pos.y * 3.8 - t * 3.6 + warp.x * 2.0), 5.0);
	float mag_ring = 1.0 - smoothstep(0.06, 0.18, abs(fract(v_local_pos.y * 0.36 - t * 0.14) - 0.5));

	// Compose deep crimson -> blazing amber -> incandescent plasma filament palette (rich turbulence, zero white blowout!)
	vec3 plasma = mix(core_deep.rgb, core_crimson.rgb, smoothstep(0.16, 0.72, turb));
	plasma = mix(plasma, core_amber.rgb, clamp(filament * 0.72 + wave_ripple * 0.32, 0.0, 0.85));
	plasma = mix(plasma, core_hot.rgb, clamp(pow(filament, 2.8) * 0.45 + mag_ring * 0.18 + fres * 0.16, 0.0, 0.52));

	float heartbeat = 0.88 + 0.12 * sin(TIME * (2.8 + pulse_boost * 3.8));
	float emit_str = (0.64 + filament * 0.44 + wave_ripple * 0.24 + fres * 0.20) * heartbeat * (1.0 + pulse_boost * 0.22);

	ALBEDO = plasma;
	METALLIC = 0.12;
	ROUGHNESS = 0.20;
	SPECULAR = 0.72;
	EMISSION = plasma * clamp(emit_str, 0.40, 1.18);
}
