shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Cinematic Physically-Grounded Deep Reflective Coastal Ocean Shader.
// Smooth 7-octave non-orthogonal irrational-angle wave normals + domain-warped Simplex micro-ripples
// (ZERO square/waffle tiling!). Rich Fresnel depth contrast: deep sapphire-navy (#082942) at steep
// angles -> luminous coastal teal (#1a6585) at mid angles -> crisp sky & cloud Fresnel reflection
// at grazing angles, razor-sharp sparkling golden-white directional sun specular path, darker water
// contact occlusion beneath quay walls, and frothy organic white shoreline & whitecap foam!

uniform vec4 deep_water_color : source_color = vec4(0.031, 0.161, 0.259, 1.0);   // Deep sapphire-navy (#082942)
uniform vec4 mid_teal_color : source_color = vec4(0.102, 0.396, 0.522, 1.0);     // Luminous coastal teal (#1a6585)
uniform vec4 sky_reflect_color : source_color = vec4(0.28, 0.56, 0.80, 1.0);
uniform vec4 horizon_amber_glint : source_color = vec4(1.0, 0.94, 0.80, 1.0);    // Golden-white morning sun glint
uniform vec4 foam_color : source_color = vec4(0.95, 0.97, 1.0, 1.0);
uniform vec3 sun_dir = vec3(0.7404, 0.4703, 0.4803);

uniform float quay_wall_z = -5.8;
uniform float wave_height : hint_range(0.0, 0.5) = 0.14;
uniform float wave_speed : hint_range(0.1, 3.0) = 0.90;
uniform float normal_strength : hint_range(0.05, 1.5) = 0.68;

varying vec3 v_world_pos;

// Isotropic 2D Simplex Noise (triangular simplex grid — ZERO axis-aligned square/checkerboard cells!)
vec2 _hash22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

float snoise(vec2 p) {
	const float K1 = 0.366025404;
	const float K2 = 0.211324865;
	vec2 i = floor(p + (p.x + p.y) * K1);
	vec2 a = p - i + (i.x + i.y) * K2;
	float m = step(a.y, a.x);
	vec2 o = vec2(m, 1.0 - m);
	vec2 b = a - o + K2;
	vec2 c = a - 1.0 + 2.0 * K2;
	vec3 h = max(0.5 - vec3(dot(a, a), dot(b, b), dot(c, c)), 0.0);
	vec3 n = h * h * h * h * vec3(dot(a, _hash22(i)), dot(b, _hash22(i + o)), dot(c, _hash22(i + 1.0)));
	return dot(n, vec3(70.0));
}

float simplex_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	const mat2 R = mat2(vec2(0.7986, -0.6018), vec2(0.6018, 0.7986));
	for (int i = 0; i < 4; i++) {
		v += a * snoise(p);
		p = R * p * 2.07 + vec2(11.3, 6.7);
		a *= 0.48;
	}
	return v;
}

vec3 dir_wave(vec2 p, vec2 dir, float freq, float amp, float spd, float t, float phase_warp) {
	float ph = dot(p, dir) * freq + t * spd + phase_warp;
	float s = sin(ph);
	float c = cos(ph);
	float crest = exp(s * 0.55 - 0.55);
	float d_crest = crest * 0.55 * c * freq * amp;
	return vec3((crest - 0.62) * amp, d_crest * dir.x, d_crest * dir.y);
}

// 7 Non-orthogonal irrational-angle directional wave octaves (14, 51, 87, 129, 163, 211, 253 deg)
vec3 sample_ocean_waves(vec2 wp, float t, float detail_fade) {
	float warp_a = snoise(wp * 0.043 + vec2(t * 0.07, -t * 0.05)) * 1.45;
	float warp_b = snoise(wp * 0.071 + vec2(-t * 0.06, t * 0.08) + vec2(17.2, 9.4)) * 1.15;

	vec3 acc = vec3(0.0);
	acc += dir_wave(wp, vec2(0.9703,  0.2419), 0.165, 0.28, 1.05, t, warp_a);
	acc += dir_wave(wp, vec2(0.6293,  0.7771), 0.245, 0.21, 1.24, t, warp_b);
	acc += dir_wave(wp, vec2(0.0523,  0.9986), 0.370, 0.15, 1.48, t, warp_a * 0.7);
	acc += dir_wave(wp, vec2(-0.6293, 0.7771), 0.540, 0.11, 1.72, t, -warp_b * 0.8);
	acc += dir_wave(wp, vec2(-0.9563, 0.2924), 0.830, 0.078 * detail_fade, 2.05, t, warp_a * 0.5);
	acc += dir_wave(wp, vec2(-0.8572, -0.5150), 1.320, 0.052 * detail_fade, 2.45, t, warp_b * 0.6);
	acc += dir_wave(wp, vec2(-0.2924, -0.9563), 2.150, 0.034 * detail_fade, 2.95, t, -warp_a * 0.4);
	return acc;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float shore_damp = clamp((quay_wall_z - wp.z) / 11.0, 0.20, 1.0);
	float far_damp = 1.0 - smoothstep(140.0, 310.0, quay_wall_z - wp.z);

	float h = 0.0;
	h += sin(dot(wp.xz, vec2(0.9703,  0.2419)) * 0.165 + t * 1.05) * 0.44;
	h += sin(dot(wp.xz, vec2(0.6293,  0.7771)) * 0.235 + t * 1.22) * 0.30;
	h += sin(dot(wp.xz, vec2(-0.6293, 0.7771)) * 0.340 - t * 1.45) * 0.16;
	h += sin(dot(wp.xz, vec2(-0.8572, -0.5150)) * 0.480 + t * 1.75) * 0.10;
	VERTEX.y += h * wave_height * shore_damp * (0.20 + 0.80 * far_damp);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed;
	vec2 wp = v_world_pos.xz;
	float dist_from_quay = max(0.0, quay_wall_z - v_world_pos.z);

	vec3 cam_wpos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float cam_dist = length(cam_wpos - v_world_pos);
	float detail_fade = 1.0 - smoothstep(35.0, 230.0, cam_dist);
	float micro_fade = 1.0 - smoothstep(20.0, 130.0, cam_dist);

	vec3 w = sample_ocean_waves(wp, t, 0.38 + 0.62 * detail_fade);

	vec2 m_uv1 = mat2(vec2(0.866, -0.500), vec2(0.500, 0.866)) * (wp * 0.44) + vec2(t * 0.24, -t * 0.17);
	vec2 m_uv2 = mat2(vec2(-0.423, -0.906), vec2(0.906, -0.423)) * (wp * 1.04) + vec2(-t * 0.31, t * 0.22);
	float m0 = simplex_fbm(m_uv1) * 0.65 + snoise(m_uv2) * 0.35;
	float eps = 0.085;
	float mx = (simplex_fbm(m_uv1 + vec2(eps, 0.0)) * 0.65 + snoise(m_uv2 + vec2(eps * 1.8, 0.0)) * 0.35) - m0;
	float mz = (simplex_fbm(m_uv1 + vec2(0.0, eps)) * 0.65 + snoise(m_uv2 + vec2(0.0, eps * 1.8)) * 0.35) - m0;

	float slope_x = w.y * 0.92 + mx * 0.84 * micro_fade;
	float slope_z = w.z * 0.92 + mz * 0.84 * micro_fade;
	float n_scale = normal_strength * mix(0.36, 1.0, detail_fade);
	vec3 wave_nrm_tan = normalize(vec3(-slope_x * n_scale * 2.2, -slope_z * n_scale * 2.2, 1.0));
	vec3 world_wave_n = normalize(vec3(-slope_x * n_scale * 2.0, 1.0, -slope_z * n_scale * 2.0));

	// Physically grounded Fresnel & view-angle coastal depth absorption:
	// Steep view -> deep dark sapphire-navy (#082942); Mid angle & backlit wave crests -> luminous teal (#1a6585)!
	vec3 view_w = normalize(cam_wpos - v_world_pos);
	float ndv = clamp(dot(world_wave_n, view_w), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 4.2);

	float depth_t = smoothstep(2.0, 48.0, dist_from_quay);
	float mid_angle_teal = smoothstep(0.18, 0.68, 1.0 - ndv) * (1.0 - fresnel * 0.65);
	float crest_scatter = smoothstep(-0.06, 0.26, w.x) * (0.45 + 0.55 * (1.0 - depth_t * 0.4));

	vec3 water_col = mix(deep_water_color.rgb, mid_teal_color.rgb, clamp(mid_angle_teal * 0.62 + crest_scatter * 0.48, 0.0, 0.85));
	// Deeper sapphire ocean color in open deep shipping channel
	water_col = mix(water_col, deep_water_color.rgb * 0.82, depth_t * 0.38 * ndv);

	// Darker water-contact occlusion beneath the concrete quay wall & piers (Z near -5.8)
	float quay_contact_dark = (1.0 - smoothstep(0.0, 6.2, dist_from_quay)) * step(v_world_pos.z, quay_wall_z + 0.8);
	water_col *= mix(1.0, 0.42, quay_contact_dark * 0.72);

	// Crisp Fresnel Sky & Cloud Reflection at grazing angles (keeps deep sapphire-teal bay rich & non-chalky!)
	vec3 refl_dir = reflect(-view_w, world_wave_n);
	float sky_elev = clamp(refl_dir.y, 0.0, 1.0);
	vec3 env_sky = mix(vec3(0.42, 0.64, 0.82), sky_reflect_color.rgb, pow(sky_elev, 0.48));
	env_sky = mix(env_sky, vec3(0.05, 0.20, 0.44), pow(sky_elev, 1.18));
	// Subtle soft reflected clouds drifting across grazing water facets
	float refl_cloud = smoothstep(0.48, 0.80, simplex_fbm(wp * 0.018 + refl_dir.xz * 2.6 + vec2(t * 0.03, 0.0)) * 0.5 + 0.5);
	env_sky = mix(env_sky, vec3(0.92, 0.93, 0.92), refl_cloud * 0.30 * (1.0 - sky_elev * 0.5));
	water_col = mix(water_col, env_sky, clamp(fresnel * 0.58, 0.04, 0.62));

	// Razor-Sharp Sparkling Golden-White Morning Sunlight Glints dancing across animated wave facets!
	vec3 sdir = normalize(sun_dir);
	vec3 half_v = normalize(sdir + view_w);
	float ndh = max(dot(world_wave_n, half_v), 0.0);
	float spec_spark = pow(ndh, 190.0);
	float spec_glint = pow(ndh, 36.0);
	// Secondary sunlit sea-glitter shimmer across open bay wave crests!
	vec3 fwd_sun = normalize(vec3(0.46, 0.32, -0.82));
	vec3 half_fwd = normalize(fwd_sun + view_w);
	float ndh_fwd = max(dot(world_wave_n, half_fwd), 0.0);
	float micro_facet_mask = smoothstep(0.06, 0.50, m0 * 0.82 + w.x * 2.4);
	float fwd_spark = pow(ndh_fwd, 140.0) * 3.0 * micro_facet_mask * smoothstep(10.0, 55.0, dist_from_quay);

	float sun_glitter = (spec_spark * 5.8 + spec_glint * 0.58 * micro_facet_mask + fwd_spark)
		* smoothstep(1.5, 9.0, dist_from_quay);

	// Subtle coastal horizon aerial blend far out at Z = -260..-355 (keeps bay rich deep sapphire-teal!)
	float mist_horizon = smoothstep(260.0, 355.0, dist_from_quay);
	vec3 horizon_mist_col = vec3(0.58, 0.76, 0.90);
	water_col = mix(water_col, horizon_mist_col, mist_horizon * 0.58);

	// Frothy Organic White Shoreline & Quay Surf Foam + Wind-Driven Whitecaps
	float foam_warp = snoise(vec2(wp.x * 0.22 + t * 0.15, wp.y * 0.35 - t * 0.22)) * 0.72
					+ snoise(vec2(wp.x * 0.62 - t * 0.32, wp.y * 0.85)) * 0.28;
	float shore_d = dist_from_quay + foam_warp;
	float quay_foam_core = (1.0 - smoothstep(0.0, 1.15, shore_d)) * step(v_world_pos.z, quay_wall_z + 0.4);
	float lace_noise = simplex_fbm(wp * 0.55 + vec2(t * 0.18, -t * 0.14));
	float quay_foam_lace = (1.0 - smoothstep(0.22, 3.0, shore_d)) * smoothstep(0.08, 0.56, lace_noise) * step(v_world_pos.z, quay_wall_z + 0.4);
	float wind_caps = smoothstep(0.18, 0.35, w.x + m0 * 0.15) * smoothstep(12.0, 42.0, dist_from_quay) * (1.0 - mist_horizon) * 0.32;
	float foam_mask = clamp(quay_foam_core * 0.90 + quay_foam_lace * 0.66 + wind_caps, 0.0, 0.94);

	vec3 final_col = mix(water_col, foam_color.rgb, foam_mask);

	ALBEDO = final_col;
	ROUGHNESS = mix(0.045, 0.60, clamp(foam_mask + mist_horizon * 0.40, 0.0, 1.0));
	METALLIC = mix(0.14, 0.0, clamp(foam_mask + mist_horizon, 0.0, 1.0));
	SPECULAR = 0.98;
	EMISSION = horizon_amber_glint.rgb * sun_glitter * (1.0 - foam_mask * 0.76) * 0.72;
	NORMAL_MAP = wave_nrm_tan * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = mix(1.15, 0.22, mist_horizon);
}
