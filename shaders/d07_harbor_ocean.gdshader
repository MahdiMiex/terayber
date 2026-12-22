shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Vast Stormy Maritime Dusk 3D Ocean Shader.
// Multi-layered dual-direction Gerstner/FBM wave normals, slow realistic ocean swell,
// deep petrol-navy & sea-teal shading, dramatic Fresnel dusk sky + amber crane/cruise light
// specular glints, and animated white surf/foam hugging the concrete quay wall!

uniform vec4 deep_water_color : source_color = vec4(0.024, 0.082, 0.135, 1.0);
uniform vec4 mid_teal_color : source_color = vec4(0.055, 0.168, 0.228, 1.0);
uniform vec4 sky_reflect_color : source_color = vec4(0.14, 0.27, 0.39, 1.0);
uniform vec4 horizon_amber_glint : source_color = vec4(0.92, 0.58, 0.28, 1.0);
uniform vec4 foam_color : source_color = vec4(0.82, 0.90, 0.94, 1.0);

uniform float quay_wall_z = -6.0;
uniform float wave_height : hint_range(0.0, 0.5) = 0.14;
uniform float wave_speed : hint_range(0.1, 3.0) = 0.85;
uniform float normal_strength : hint_range(0.05, 1.0) = 0.42;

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
	// Multi-directional slow harbor swell (damped slightly right next to the quay wall)
	float shore_damp = clamp((quay_wall_z - wp.z) / 8.0, 0.28, 1.0);
	float s1 = sin(wp.x * 0.14 + wp.z * 0.19 + t * 1.15) * 0.55;
	float s2 = cos(wp.x * 0.23 - wp.z * 0.15 + t * 0.88) * 0.35;
	float s3 = sin((wp.x - wp.z) * 0.38 - t * 1.45) * 0.18;
	VERTEX.y += (s1 + s2 + s3) * wave_height * shore_damp;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed;
	vec2 wp = v_world_pos.xz;

	// Dual-direction animated ocean wave layers (large harbor swells + crisp wind chop)
	vec2 uv_a = wp * 0.14 + vec2(t * 0.22, t * 0.13);
	vec2 uv_b = wp * 0.27 + vec2(-t * 0.18, t * 0.21) + vec2(11.4, 3.7);
	vec2 uv_c = wp * 0.62 + vec2(t * 0.34, -t * 0.26) + vec2(5.1, 19.2);

	float h_a = wave_fbm(uv_a);
	float h_b = wave_fbm(uv_b);
	float h_c = noise2d(uv_c);
	float wave_val = h_a * 0.48 + h_b * 0.36 + h_c * 0.16;

	// Analytical finite-difference normal from dual-layer waves
	float eps = 0.16;
	float hx = (wave_fbm(uv_a + vec2(eps, 0.0)) * 0.48 + wave_fbm(uv_b + vec2(eps, 0.0)) * 0.36 + noise2d(uv_c + vec2(eps * 2.0, 0.0)) * 0.16) - wave_val;
	float hz = (wave_fbm(uv_a + vec2(0.0, eps)) * 0.48 + wave_fbm(uv_b + vec2(0.0, eps)) * 0.36 + noise2d(uv_c + vec2(0.0, eps * 2.0)) * 0.16) - wave_val;
	vec3 wave_nrm = normalize(vec3(-hx * normal_strength * 6.5, -hz * normal_strength * 6.5, 1.0));

	// Distance from concrete quay sea wall (Z = quay_wall_z going negative into deep sea)
	float dist_from_quay = max(0.0, quay_wall_z - v_world_pos.z);
	float depth_t = smoothstep(0.0, 26.0, dist_from_quay);
	vec3 water_col = mix(mid_teal_color.rgb, deep_water_color.rgb, depth_t);

	// Fresnel sky & distant harbor horizon reflection
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.0);
	float far_horizon_t = smoothstep(50.0, 165.0, dist_from_quay);
	vec3 refl_tint = mix(sky_reflect_color.rgb, horizon_amber_glint.rgb * 0.36, far_horizon_t * 0.35);
	water_col = mix(water_col, refl_tint, fresnel * 0.72);

	// Seamless misty stormy-blue horizon fade near far ocean edge so ZERO hard seam appears
	float mist_horizon = smoothstep(115.0, 188.0, dist_from_quay);
	water_col = mix(water_col, vec3(0.085, 0.195, 0.285), mist_horizon * 0.85);

	// Subtle wave-crest specular glints catching amber port floodlights & twilight glow
	float crest_sparkle = smoothstep(0.66, 0.86, wave_val) * (0.28 + 0.72 * fresnel) * (1.0 - mist_horizon * 0.7);

	// Animated white surf / sea-foam lapping along the concrete quay wall (Z = -6.0 .. -8.8)
	float lap = sin(v_world_pos.x * 0.34 + t * 2.1) * 0.35 + sin(v_world_pos.x * 0.82 - t * 1.6) * 0.20;
	float shore_d = dist_from_quay + lap;
	float quay_foam_core = 1.0 - smoothstep(0.0, 1.35, shore_d);
	float quay_foam_lace = (1.0 - smoothstep(0.4, 2.85, shore_d)) * smoothstep(0.48, 0.76, h_b * 0.6 + h_c * 0.4);
	// Secondary gentle ocean whitecap flecks out in open harbor
	float open_whitecaps = smoothstep(0.76, 0.90, h_a * 0.55 + h_c * 0.45) * smoothstep(8.0, 32.0, dist_from_quay) * (1.0 - mist_horizon) * 0.30;
	float foam_mask = clamp(quay_foam_core * 0.85 + quay_foam_lace * 0.72 + open_whitecaps, 0.0, 0.92);

	vec3 final_col = mix(water_col, foam_color.rgb, foam_mask);

	ALBEDO = final_col;
	ROUGHNESS = mix(0.085, 0.52, clamp(foam_mask + mist_horizon * 0.45, 0.0, 1.0));
	METALLIC = mix(0.16, 0.0, clamp(foam_mask + mist_horizon, 0.0, 1.0));
	SPECULAR = 0.88;
	EMISSION = horizon_amber_glint.rgb * crest_sparkle * (0.14 + 0.10 * far_horizon_t) + foam_color.rgb * foam_mask * 0.05;
	NORMAL_MAP = wave_nrm * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = mix(0.95, 0.25, mist_horizon);
}
