shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Translucent shimmering turquoise spring stream, waterfall & mirror pond shader
// for Verdant Sanctuary (Phase 8). Features animated gentle sunlit ripples,
// soft shore foam, crisp sky/tree Fresnel reflections, and sparkling sun glints.

uniform vec4 shallow_color : source_color = vec4(0.22, 0.78, 0.74, 0.86);
uniform vec4 deep_color : source_color = vec4(0.06, 0.36, 0.48, 0.94);
uniform vec4 foam_color : source_color = vec4(0.92, 0.98, 0.96, 0.95);
uniform vec4 sky_reflect_tint : source_color = vec4(0.84, 0.95, 0.98, 1.0);
uniform vec4 sun_glint_color : source_color = vec4(1.0, 0.95, 0.78, 1.0);

uniform vec2 flow_dir = vec2(0.18, 0.24);
uniform float ripple_scale : hint_range(0.2, 8.0) = 1.65;
uniform float ripple_strength : hint_range(0.0, 0.4) = 0.095;
uniform float foam_edge_width : hint_range(0.0, 0.35) = 0.085;
uniform float is_waterfall : hint_range(0.0, 1.0) = 0.0;
uniform float mirror_clarity : hint_range(0.0, 1.0) = 0.82;
uniform float mobile_fast_shader : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise_lut : filter_linear_mipmap, repeat_enable;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise2d(p);
		p = p * 2.03 + vec2(13.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (is_waterfall < 0.5) {
		float wave = sin(wp.x * 1.15 + TIME * 1.45) * 0.018 + cos(wp.z * 1.35 - TIME * 1.15) * 0.014;
		VERTEX.y += wave;
	}
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv_flow = v_world_pos.xz * 0.28 * ripple_scale + flow_dir * TIME;
	if (is_waterfall > 0.5) {
		uv_flow = vec2(UV.x * 4.5 * ripple_scale, UV.y * 2.6 * ripple_scale - TIME * 1.75);
	}

	float n1;
	float n2;
	if (mobile_fast_shader > 0.5) {
		n1 = mix(0.18, 0.82, texture(noise_lut, uv_flow * 0.14).r);
		n2 = mix(0.18, 0.82, texture(noise_lut, uv_flow * 0.26 - flow_dir * TIME * 0.19 + vec2(0.31, 0.57)).g);
	} else {
		n1 = fbm(uv_flow);
		n2 = fbm(uv_flow * 1.85 - flow_dir * TIME * 1.35 + vec2(4.2, 7.1));
	}
	float ripple = (n1 * 0.6 + n2 * 0.4);

	// Soft shore / edge foam mask
	float edge_x = min(UV.x, 1.0 - UV.x);
	float edge_y = min(UV.y, 1.0 - UV.y);
	float edge_dist = min(edge_x, edge_y);
	float foam_band = 1.0 - smoothstep(0.0, max(0.001, foam_edge_width), edge_dist - (ripple - 0.5) * 0.045);

	// Waterfall frothy streaks & base mist
	float fall_streaks = 0.0;
	if (is_waterfall > 0.5) {
		float streak_n = mobile_fast_shader > 0.5
			? mix(0.18, 0.84, texture(noise_lut, vec2(UV.x * 1.5, UV.y * 0.44 - TIME * 0.33)).r)
			: fbm(vec2(UV.x * 12.0, UV.y * 3.5 - TIME * 2.6));
		fall_streaks = smoothstep(0.46, 0.78, streak_n) * 0.55;
		float top_bottom_foam = smoothstep(0.76, 1.0, UV.y) * 0.85 + (1.0 - smoothstep(0.0, 0.14, UV.y)) * 0.55;
		foam_band = clamp(foam_band * 0.55 + fall_streaks + top_bottom_foam, 0.0, 1.0);
	}

	// Shallow-to-deep turquoise gradient
	float depth_t = smoothstep(0.02, 0.42, edge_dist);
	vec3 water_col = mix(shallow_color.rgb, deep_color.rgb, depth_t);
	// Subtle caustic shimmer in shallow turquoise water
	float caustic = smoothstep(0.56, 0.82, n1 * n2 * 2.15);
	water_col += vec3(0.14, 0.34, 0.30) * caustic * (1.0 - depth_t * 0.45);

	// Crisp sky & sunlit Fresnel reflection
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.0);
	water_col = mix(water_col, sky_reflect_tint.rgb, fresnel * (0.28 + 0.26 * mirror_clarity));

	// Gentle sunlit sparkle glints (clamped to avoid harsh bloom blowout)
	float glint = smoothstep(0.76, 0.93, ripple) * (0.30 + 0.60 * fresnel);
	vec3 final_col = mix(water_col, foam_color.rgb, clamp(foam_band * 0.80, 0.0, 0.86));

	ALBEDO = final_col;
	ROUGHNESS = mix(0.06, 0.44, clamp(foam_band * 0.82 + is_waterfall * 0.22, 0.0, 1.0));
	METALLIC = mix(0.14 * mirror_clarity, 0.0, foam_band);
	SPECULAR = 0.80;
	EMISSION = sun_glint_color.rgb * glint * 0.18 + foam_color.rgb * (is_waterfall * 0.10 + foam_band * 0.04);
	ALPHA = clamp(mix(shallow_color.a, deep_color.a, depth_t) + foam_band * 0.14, 0.68, 0.97);

	// Procedural animated normal perturbation for shimmering SSR ripples
	float dx = (n1 - 0.5) * 2.0;
	float dz = (n2 - 0.5) * 2.0;
	NORMAL_MAP = normalize(vec3(dx * ripple_strength, dz * ripple_strength, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.85;
}
