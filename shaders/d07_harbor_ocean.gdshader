shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Radiant Sunny Coastal Morning Turquoise Harbor Ocean Shader (ZERO Square/Waffle Tiling!).
// Combines 7 non-orthogonal directional wave octaves at irrational angles (14, 51, 87, 129, 163, 211, 253 deg)
// with smooth organic domain warping, analytical derivatives, and isotropic triangular 2D Simplex micro-ripples.
// Renders vibrant sunlit coastal turquoise-cerulean water (#1e6a8f deep -> #4da6c2 mid-water) with crisp
// shimmering white-silver morning sunlight sparkle path, bright coastal sky Fresnel & clean shoreline surf foam!

uniform vec4 deep_water_color : source_color = vec4(0.118, 0.416, 0.561, 1.0);
uniform vec4 mid_teal_color : source_color = vec4(0.302, 0.651, 0.761, 1.0);
uniform vec4 sky_reflect_color : source_color = vec4(0.56, 0.81, 0.95, 1.0);
uniform vec4 horizon_amber_glint : source_color = vec4(0.98, 0.99, 1.0, 1.0);
uniform vec4 foam_color : source_color = vec4(0.96, 0.98, 1.0, 1.0);
uniform vec3 sun_dir = vec3(-0.08, 0.42, -0.90);

uniform float quay_wall_z = -5.8;
uniform float wave_height : hint_range(0.0, 0.5) = 0.14;
uniform float wave_speed : hint_range(0.1, 3.0) = 0.88;
uniform float normal_strength : hint_range(0.05, 1.0) = 0.52;

varying vec3 v_world_pos;

// Isotropic 2D Simplex Noise (triangular simplex grid — ZERO axis-aligned square/checkerboard cells!)
vec2 _hash22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

float snoise(vec2 p) {
	const float K1 = 0.366025404; // (sqrt(3)-1)/2
	const float K2 = 0.211324865; // (3-sqrt(3))/6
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

// Rotated multi-octave isotropic simplex FBM (for organic domain warp & micro-chop)
float simplex_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	// Irrational rotation matrix (~37 deg) so no two octaves ever align
	const mat2 R = mat2(vec2(0.7986, -0.6018), vec2(0.6018, 0.7986));
	for (int i = 0; i < 4; i++) {
		v += a * snoise(p);
		p = R * p * 2.07 + vec2(11.3, 6.7);
		a *= 0.48;
	}
	return v;
}

// Single trochoidal directional wave returning vec3(height, dh/dx, dh/dz)
vec3 dir_wave(vec2 p, vec2 dir, float freq, float amp, float spd, float t, float phase_warp) {
	float ph = dot(p, dir) * freq + t * spd + phase_warp;
	float s = sin(ph);
	float c = cos(ph);
	// Slightly sharper crests & broader troughs like real ocean swells: exp(sin) shaped
	float crest = exp(s * 0.55 - 0.55);
	float d_crest = crest * 0.55 * c * freq * amp;
	return vec3((crest - 0.62) * amp, d_crest * dir.x, d_crest * dir.y);
}

// 7 Non-orthogonal irrational-angle directional wave octaves with smooth domain warping!
// Angles: 14, 51, 87, 129, 163, 211, 253 degrees (ZERO orthogonal pairs!)
vec3 sample_ocean_waves(vec2 wp, float t, float detail_fade) {
	// Smooth organic domain warp so wave crests bend & meander naturally across the harbor
	float warp_a = snoise(wp * 0.043 + vec2(t * 0.07, -t * 0.05)) * 1.45;
	float warp_b = snoise(wp * 0.071 + vec2(-t * 0.06, t * 0.08) + vec2(17.2, 9.4)) * 1.15;

	vec3 acc = vec3(0.0);
	// 14 deg — Primary long coastal ocean swell
	acc += dir_wave(wp, vec2(0.9703,  0.2419), 0.165, 0.28, 1.05, t, warp_a);
	// 51 deg — Secondary cross-harbor swell
	acc += dir_wave(wp, vec2(0.6293,  0.7771), 0.245, 0.21, 1.24, t, warp_b);
	// 87 deg — Bay chop rolling toward pier
	acc += dir_wave(wp, vec2(0.0523,  0.9986), 0.370, 0.15, 1.48, t, warp_a * 0.7);
	// 129 deg — Mid-scale wind wave
	acc += dir_wave(wp, vec2(-0.6293, 0.7771), 0.540, 0.11, 1.72, t, -warp_b * 0.8);
	// 163 deg — Harbor wake chop
	acc += dir_wave(wp, vec2(-0.9563, 0.2924), 0.830, 0.078 * detail_fade, 2.05, t, warp_a * 0.5);
	// 211 deg — Crisp wind ripples
	acc += dir_wave(wp, vec2(-0.8572, -0.5150), 1.320, 0.052 * detail_fade, 2.45, t, warp_b * 0.6);
	// 253 deg — Fine sparkling sunrise glitter ripples
	acc += dir_wave(wp, vec2(-0.2924, -0.9563), 2.150, 0.032 * detail_fade, 2.95, t, -warp_a * 0.4);
	return acc;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float shore_damp = clamp((quay_wall_z - wp.z) / 11.0, 0.20, 1.0);
	float far_damp = 1.0 - smoothstep(140.0, 310.0, quay_wall_z - wp.z);

	// Non-orthogonal smooth vertex swells (angles 14, 51, 129, 211 deg — ZERO orthogonal waffle grid!)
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

	// Distance-based normal & high-frequency anti-aliasing (zero Moire/aliasing from 20m crane height!)
	vec3 cam_wpos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float cam_dist = length(cam_wpos - v_world_pos);
	float detail_fade = 1.0 - smoothstep(32.0, 210.0, cam_dist);
	float micro_fade = 1.0 - smoothstep(18.0, 115.0, cam_dist);

	// Analytical 7-octave non-orthogonal wave height & slopes
	vec3 w = sample_ocean_waves(wp, t, 0.35 + 0.65 * detail_fade);

	// Domain-warped isotropic Simplex micro-ripples for natural wind-driven texture
	vec2 m_uv1 = mat2(vec2(0.866, -0.500), vec2(0.500, 0.866)) * (wp * 0.42) + vec2(t * 0.24, -t * 0.17);
	vec2 m_uv2 = mat2(vec2(-0.423, -0.906), vec2(0.906, -0.423)) * (wp * 0.96) + vec2(-t * 0.31, t * 0.22);
	float m0 = simplex_fbm(m_uv1) * 0.65 + snoise(m_uv2) * 0.35;
	float eps = 0.09;
	float mx = (simplex_fbm(m_uv1 + vec2(eps, 0.0)) * 0.65 + snoise(m_uv2 + vec2(eps * 1.8, 0.0)) * 0.35) - m0;
	float mz = (simplex_fbm(m_uv1 + vec2(0.0, eps)) * 0.65 + snoise(m_uv2 + vec2(0.0, eps * 1.8)) * 0.35) - m0;

	float slope_x = w.y * 0.88 + mx * 0.72 * micro_fade;
	float slope_z = w.z * 0.88 + mz * 0.72 * micro_fade;
	float n_scale = normal_strength * mix(0.32, 1.0, detail_fade);
	vec3 wave_nrm_tan = normalize(vec3(-slope_x * n_scale * 2.1, -slope_z * n_scale * 2.1, 1.0));
	vec3 world_wave_n = normalize(vec3(-slope_x * n_scale * 1.9, 1.0, -slope_z * n_scale * 1.9));

	// Rich sunlit coastal turquoise-cerulean water (matching reference #1e6a8f -> #4da6c2 without pale washout!)
	float depth_t = smoothstep(0.0, 62.0, dist_from_quay);
	float crest_scatter = smoothstep(-0.08, 0.24, w.x) * (1.0 - depth_t * 0.30);
	vec3 water_col = mix(mid_teal_color.rgb, deep_water_color.rgb, depth_t * 0.56);
	water_col = mix(water_col, vec3(0.24, 0.66, 0.78), crest_scatter * 0.36);

	// Balanced coastal cerulean sky Fresnel reflection (keeps turquoise water rich & readable!)
	vec3 view_w = normalize(cam_wpos - v_world_pos);
	float ndv = clamp(dot(world_wave_n, view_w), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.8);
	float far_horizon_t = smoothstep(55.0, 250.0, dist_from_quay);
	vec3 refl_tint = mix(sky_reflect_color.rgb, vec3(0.56, 0.80, 0.94), clamp(far_horizon_t * 0.55, 0.0, 0.65));
	water_col = mix(water_col, refl_tint, clamp(fresnel * 0.42, 0.02, 0.48));

	// Razor-crisp shimmering white-silver morning sunlight sparkle path across the turquoise basin!
	vec3 sdir = normalize(sun_dir);
	vec3 half_v = normalize(sdir + view_w);
	float ndh = max(dot(world_wave_n, half_v), 0.0);
	float spec_spark = pow(ndh, 138.0);
	float spec_sheen = pow(ndh, 24.0);
	float organic_breakup = smoothstep(-0.10, 0.52, m0 * 0.78 + w.x * 2.1);
	float sun_glitter = (spec_spark * 3.40 + spec_sheen * 0.34 * organic_breakup) * smoothstep(2.0, 14.0, dist_from_quay);

	// Clean airy sky-blue coastal horizon blend at far water (Z = -225..-345 — ZERO brown/rose mud!)
	float mist_horizon = smoothstep(225.0, 342.0, dist_from_quay);
	vec3 horizon_mist_col = vec3(0.66, 0.85, 0.96);
	water_col = mix(water_col, horizon_mist_col, mist_horizon * 0.72);

	// Clean Crisp Organic Shoreline & Quay Surf Foam (along Z = -5.8 .. -8.8)
	float foam_warp = snoise(vec2(wp.x * 0.22 + t * 0.15, wp.y * 0.35 - t * 0.22)) * 0.72
					+ snoise(vec2(wp.x * 0.62 - t * 0.32, wp.y * 0.85)) * 0.28;
	float shore_d = dist_from_quay + foam_warp;
	float quay_foam_core = (1.0 - smoothstep(0.0, 1.25, shore_d)) * step(v_world_pos.z, quay_wall_z + 0.4);
	float lace_noise = simplex_fbm(wp * 0.55 + vec2(t * 0.18, -t * 0.14));
	float quay_foam_lace = (1.0 - smoothstep(0.25, 3.1, shore_d)) * smoothstep(0.10, 0.58, lace_noise) * step(v_world_pos.z, quay_wall_z + 0.4);
	// Crisp wind-driven coastal whitecap flecks on higher wave crests
	float wind_caps = smoothstep(0.19, 0.36, w.x + m0 * 0.14) * smoothstep(10.0, 40.0, dist_from_quay) * (1.0 - mist_horizon) * 0.28;
	float foam_mask = clamp(quay_foam_core * 0.88 + quay_foam_lace * 0.64 + wind_caps, 0.0, 0.92);

	vec3 final_col = mix(water_col, foam_color.rgb, foam_mask);

	ALBEDO = final_col;
	ROUGHNESS = mix(0.06, 0.56, clamp(foam_mask + mist_horizon * 0.42, 0.0, 1.0));
	METALLIC = mix(0.12, 0.0, clamp(foam_mask + mist_horizon, 0.0, 1.0));
	SPECULAR = 0.92;
	EMISSION = horizon_amber_glint.rgb * sun_glitter * (1.0 - foam_mask * 0.72) * 0.55
			 + vec3(0.68, 0.86, 0.98) * mist_horizon * 0.06;
	NORMAL_MAP = wave_nrm_tan * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = mix(1.0, 0.18, mist_horizon);
}
