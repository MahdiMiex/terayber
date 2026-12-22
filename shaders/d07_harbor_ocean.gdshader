shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Coastal Golden-Rose Sunrise 3D Ocean Shader (Layers 2-6, Z = -5.8 .. -345).
// Multi-octave animated swells & crisp wind chop, deep coastal turquoise-navy troughs,
// golden-peach rising sun specular glitter track aligned with the low morning sun,
// frothy white shoreline surf along the concrete quay wall, and seamless horizon mist blend!

uniform vec4 deep_water_color : source_color = vec4(0.055, 0.175, 0.265, 1.0);
uniform vec4 mid_teal_color : source_color = vec4(0.11, 0.30, 0.37, 1.0);
uniform vec4 sky_reflect_color : source_color = vec4(0.56, 0.46, 0.56, 1.0);
uniform vec4 horizon_amber_glint : source_color = vec4(0.98, 0.72, 0.40, 1.0);
uniform vec4 foam_color : source_color = vec4(0.95, 0.93, 0.90, 1.0);
uniform vec3 sun_dir = vec3(0.381, 0.241, -0.893);

uniform float quay_wall_z = -5.8;
uniform float wave_height : hint_range(0.0, 0.5) = 0.16;
uniform float wave_speed : hint_range(0.1, 3.0) = 0.85;
uniform float normal_strength : hint_range(0.05, 1.0) = 0.46;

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

float wave_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise2d(p);
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + vec2(7.3, 4.1);
		a *= 0.48;
	}
	return v;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float shore_damp = clamp((quay_wall_z - wp.z) / 10.0, 0.25, 1.0);
	float far_damp = 1.0 - smoothstep(180.0, 320.0, quay_wall_z - wp.z);
	float s1 = sin(wp.x * 0.13 + wp.z * 0.18 + t * 1.12) * 0.55;
	float s2 = cos(wp.x * 0.21 - wp.z * 0.14 + t * 0.84) * 0.35;
	float s3 = sin((wp.x - wp.z) * 0.36 - t * 1.42) * 0.18;
	VERTEX.y += (s1 + s2 + s3) * wave_height * shore_damp * (0.25 + 0.75 * far_damp);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed;
	vec2 wp = v_world_pos.xz;

	// Multi-octave ocean waves: long swells + medium harbor chop + fine golden-glint ripples
	vec2 uv_a = wp * 0.12 + vec2(t * 0.20, t * 0.12);
	vec2 uv_b = wp * 0.26 + vec2(-t * 0.17, t * 0.19) + vec2(11.4, 3.7);
	vec2 uv_c = wp * 0.58 + vec2(t * 0.32, -t * 0.24) + vec2(5.1, 19.2);

	float h_a = wave_fbm(uv_a);
	float h_b = wave_fbm(uv_b);
	float h_c = noise2d(uv_c);
	float wave_val = h_a * 0.46 + h_b * 0.36 + h_c * 0.18;

	float eps = 0.16;
	float hx = (wave_fbm(uv_a + vec2(eps, 0.0)) * 0.46 + wave_fbm(uv_b + vec2(eps, 0.0)) * 0.36 + noise2d(uv_c + vec2(eps * 2.0, 0.0)) * 0.18) - wave_val;
	float hz = (wave_fbm(uv_a + vec2(0.0, eps)) * 0.46 + wave_fbm(uv_b + vec2(0.0, eps)) * 0.36 + noise2d(uv_c + vec2(0.0, eps * 2.0)) * 0.18) - wave_val;
	vec3 wave_nrm = normalize(vec3(-hx * normal_strength * 6.8, -hz * normal_strength * 6.8, 1.0));

	float dist_from_quay = max(0.0, quay_wall_z - v_world_pos.z);
	float depth_t = smoothstep(0.0, 32.0, dist_from_quay);
	vec3 water_col = mix(mid_teal_color.rgb, deep_water_color.rgb, depth_t);

	// Fresnel sunrise sky reflection (rose-lavender mid-sky transitioning to warm peach-gold horizon!)
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.75);
	float far_horizon_t = smoothstep(35.0, 220.0, dist_from_quay);
	vec3 refl_tint = mix(sky_reflect_color.rgb, horizon_amber_glint.rgb * 0.92, clamp(far_horizon_t * 0.85, 0.0, 0.90));
	water_col = mix(water_col, refl_tint, fresnel * 0.76);

	// Shimmering Golden-Peach Rising Sun Path Reflection across the animated waves!
	vec3 cam_wpos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 view_w = normalize(cam_wpos - v_world_pos);
	vec3 world_wave_n = normalize(vec3(-hx * normal_strength * 5.2, 1.0, -hz * normal_strength * 5.2));
	vec3 sdir = normalize(sun_dir);
	vec3 half_v = normalize(sdir + view_w);
	float sun_spec_core = pow(max(dot(world_wave_n, half_v), 0.0), 96.0);
	float sun_spec_broad = pow(max(dot(world_wave_n, half_v), 0.0), 18.0);
	// Modulate glitter with fine wave ripples so it sparkles like real morning sun on water
	float ripple_sparkle = smoothstep(0.42, 0.84, h_b * 0.5 + h_c * 0.5);
	float sun_glitter = (sun_spec_core * 1.9 + sun_spec_broad * 0.36 * ripple_sparkle) * smoothstep(3.0, 22.0, dist_from_quay);

	// Seamless misty rose-amber coastal horizon blend at Z = -230..-340
	float mist_horizon = smoothstep(215.0, 336.0, dist_from_quay);
	vec3 horizon_mist_col = vec3(0.76, 0.54, 0.48);
	water_col = mix(water_col, horizon_mist_col, mist_horizon * 0.78);

	// Animated frothy white shoreline surf hugging the concrete quay wall (Z = -5.8..-8.6)
	float lap = sin(v_world_pos.x * 0.34 + t * 2.1) * 0.35 + sin(v_world_pos.x * 0.82 - t * 1.6) * 0.20;
	float shore_d = dist_from_quay + lap;
	float quay_foam_core = 1.0 - smoothstep(0.0, 1.45, shore_d);
	float quay_foam_lace = (1.0 - smoothstep(0.35, 3.0, shore_d)) * smoothstep(0.46, 0.74, h_b * 0.6 + h_c * 0.4);
	float open_whitecaps = smoothstep(0.75, 0.89, h_a * 0.55 + h_c * 0.45) * smoothstep(10.0, 38.0, dist_from_quay) * (1.0 - mist_horizon) * 0.28;
	float foam_mask = clamp(quay_foam_core * 0.88 + quay_foam_lace * 0.72 + open_whitecaps, 0.0, 0.92);

	vec3 final_col = mix(water_col, foam_color.rgb, foam_mask);

	ALBEDO = final_col;
	ROUGHNESS = mix(0.065, 0.54, clamp(foam_mask + mist_horizon * 0.42, 0.0, 1.0));
	METALLIC = mix(0.18, 0.0, clamp(foam_mask + mist_horizon, 0.0, 1.0));
	SPECULAR = 0.92;
	EMISSION = horizon_amber_glint.rgb * sun_glitter * (1.0 - foam_mask * 0.75) * 0.38 + vec3(0.84, 0.58, 0.40) * mist_horizon * 0.10;
	NORMAL_MAP = wave_nrm * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = mix(1.0, 0.18, mist_horizon);
}
