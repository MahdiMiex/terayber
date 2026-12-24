shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

// Visual Rescue Overhaul 1 — Blue-Hour / Golden-Lantern Twilight Sea of Clouds Shader.
// Deep sapphire-indigo troughs catching glowing amber-peach horizon light along billowing crests.

uniform vec4 cloud_sun_color : source_color = vec4(0.86, 0.58, 0.44, 1.0);
uniform vec4 cloud_peach_color : source_color = vec4(0.32, 0.38, 0.58, 1.0);
uniform vec4 cloud_shadow_color : source_color = vec4(0.08, 0.13, 0.25, 1.0);
uniform float drift_speed : hint_range(0.0, 1.5) = 0.14;
uniform float cloud_scale : hint_range(0.01, 0.25) = 0.048;
uniform float billow_height : hint_range(0.0, 4.0) = 1.45;
uniform float base_opacity : hint_range(0.1, 1.0) = 0.94;
uniform float edge_softness : hint_range(0.01, 0.45) = 0.14;
uniform float mobile_fast_shader : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise_lut : filter_linear_mipmap, repeat_enable;

varying vec3 v_world_pos;
varying vec2 v_uv;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise2d(p);
		p = p * 2.04 + vec2(11.3, 6.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 cuv = wp.xz * cloud_scale + vec2(TIME * drift_speed * 0.35, TIME * drift_speed * 0.08);
	float h = mobile_fast_shader > 0.5
		? mix(0.20, 0.82, textureLod(noise_lut, cuv * 0.125, 0.0).g)
		: fbm(cuv);
	VERTEX.y += (h - 0.5) * billow_height;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_uv = UV;
}

void fragment() {
	vec2 flow1 = v_world_pos.xz * cloud_scale + vec2(TIME * drift_speed * 0.35, TIME * drift_speed * 0.08);
	vec2 flow2 = v_world_pos.xz * (cloud_scale * 2.15) - vec2(TIME * drift_speed * 0.22, -TIME * drift_speed * 0.11);

	float n1;
	float n2;
	float sun_catch;
	if (mobile_fast_shader > 0.5) {
		vec4 lut1 = texture(noise_lut, flow1 * 0.125);
		vec4 lut2 = texture(noise_lut, flow2 * 0.125 + vec2(0.23, 0.41));
		n1 = mix(0.18, 0.82, lut1.g);
		n2 = mix(0.18, 0.82, lut2.r);
		sun_catch = mix(0.18, 0.82, texture(noise_lut, (flow1 + vec2(-0.18, -0.10)) * 0.125).g);
	} else {
		n1 = fbm(flow1);
		n2 = fbm(flow2);
		sun_catch = fbm(flow1 + vec2(-0.18, -0.10));
	}
	float billows = clamp(n1 * 0.68 + n2 * 0.32, 0.0, 1.0);

	// Low-angled amber twilight horizon light catches billowing cloud crests
	float crest = smoothstep(0.36, 0.80, billows + (billows - sun_catch) * 1.25);

	vec3 col = mix(cloud_shadow_color.rgb, cloud_peach_color.rgb, smoothstep(0.22, 0.66, billows));
	col = mix(col, cloud_sun_color.rgb, smoothstep(0.50, 0.88, crest) * 0.78);

	float edge_x = smoothstep(0.0, edge_softness, v_uv.x) * smoothstep(0.0, edge_softness, 1.0 - v_uv.x);
	float edge_y = smoothstep(0.0, edge_softness, v_uv.y) * smoothstep(0.0, edge_softness, 1.0 - v_uv.y);
	float alpha = base_opacity * edge_x * edge_y * smoothstep(0.14, 0.42, billows + 0.16);

	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.98);
}
