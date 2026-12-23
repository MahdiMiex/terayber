shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Realistic Natural Coastal Harbor Ocean Shader.
// Eliminates crinkled metallic foil noise completely (dielectric METALLIC = 0.0, smooth multi-scale
// coastal wave spectrum: broad 6m-14m harbor swells + delicate distance-attenuated 0.6m-1.8m wind
// ripples across non-orthogonal angles). Depth-driven coastal turquoise (#2a8ca8) inside harbor
// basins transitioning cleanly to rich maritime cerulean-blue (#114b73) out in the open channel,
// crisp broken white-silver sun-glitter ribbons dancing across wave crests, organic shoreline foam,
// directional shadow receiving, and dark water-contact occlusion along quay walls & basins!

uniform vec4 shallow_turquoise : source_color = vec4(0.165, 0.549, 0.659, 1.0);  // Luminous coastal turquoise (#2a8ca8)
uniform vec4 deep_cerulean : source_color = vec4(0.067, 0.294, 0.451, 1.0);      // Rich maritime cerulean-blue (#114b73)
uniform vec4 sky_reflect_low : source_color = vec4(0.56, 0.80, 0.94, 1.0);
uniform vec4 sky_reflect_high : source_color = vec4(0.18, 0.46, 0.78, 1.0);
uniform vec4 sun_sparkle_col : source_color = vec4(0.98, 0.99, 1.0, 1.0);
uniform vec4 foam_color : source_color = vec4(0.95, 0.97, 0.99, 1.0);
uniform vec3 sun_dir = vec3(0.7404, 0.4703, 0.4803);

uniform float quay_wall_z = -5.8;
uniform float wave_height : hint_range(0.0, 0.4) = 0.11;
uniform float wave_speed : hint_range(0.1, 2.5) = 0.75;
uniform float normal_strength : hint_range(0.05, 1.2) = 0.42;

varying vec3 v_world_pos;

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

float smooth_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	const mat2 R = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 3; i++) {
		v += a * snoise(p);
		p = R * p * 2.03 + vec2(9.1, 5.7);
		a *= 0.46;
	}
	return v;
}

// Smooth Gerstner-like wave train returning vec3(height, dH/dx, dH/dz)
vec3 swell_wave(vec2 p, vec2 dir, float wavelength, float amp, float spd, float t, float warp) {
	float k = 6.2831853 / wavelength;
	float ph = dot(p, dir) * k + t * spd + warp;
	float s = sin(ph);
	float c = cos(ph);
	// Gentle natural trochoidal crest rounding (never sharp noisy spikes!)
	float h = s * amp;
	float slope = c * k * amp;
	return vec3(h, slope * dir.x, slope * dir.y);
}

// Natural Multi-Scale Wave Spectrum:
//  - Broad, slow, smooth harbor swells (wavelength 6m..14m)
//  - Delicate wind-chop micro-ripples (wavelength 0.6m..1.8m, gently attenuated with distance)
vec3 sample_natural_waves(vec2 wp, float t, float swell_fade, float chop_fade) {
	float warp_slow = snoise(wp * 0.032 + vec2(t * 0.04, -t * 0.03)) * 1.10;
	float warp_med  = snoise(wp * 0.065 + vec2(-t * 0.05, t * 0.06) + vec2(11.4, 7.2)) * 0.85;

	vec3 acc = vec3(0.0);
	// 1. Broad, slow harbor swells (wavelengths 13.8m, 9.6m, 6.8m)
	acc += swell_wave(wp, normalize(vec2(0.26,  0.96)), 13.8, 0.16, 0.85, t, warp_slow);
	acc += swell_wave(wp, normalize(vec2(-0.58, 0.81)),  9.6, 0.11, 1.05, t, warp_med);
	acc += swell_wave(wp, normalize(vec2(0.74,  0.67)),  6.8, 0.075 * swell_fade, 1.24, t, -warp_slow * 0.7);

	// 2. Medium coastal wavelets (wavelengths 3.6m, 2.3m)
	acc += swell_wave(wp, normalize(vec2(-0.18, 0.98)),  3.6, 0.036 * swell_fade, 1.55, t, warp_med * 0.6);
	acc += swell_wave(wp, normalize(vec2(0.88, -0.47)),  2.3, 0.022 * swell_fade, 1.85, t, warp_slow * 0.5);

	// 3. Delicate fine wind-chop micro-ripples (wavelengths 1.45m, 0.85m — silky, zero foil noise!)
	acc += swell_wave(wp, normalize(vec2(0.42,  0.91)),  1.45, 0.011 * chop_fade, 2.35, t, warp_med * 0.35);
	acc += swell_wave(wp, normalize(vec2(-0.79, 0.61)),  0.88, 0.006 * chop_fade, 2.85, t, -warp_slow * 0.30);
	return acc;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float shore_damp = clamp((quay_wall_z - wp.z) / 10.0, 0.18, 1.0);
	float far_damp = 1.0 - smoothstep(130.0, 300.0, quay_wall_z - wp.z);

	float h = 0.0;
	h += sin(dot(wp.xz, normalize(vec2(0.26, 0.96))) * (6.28318 / 13.8) + t * 0.85) * 0.52;
	h += sin(dot(wp.xz, normalize(vec2(-0.58, 0.81))) * (6.28318 / 9.6) + t * 1.05) * 0.32;
	h += sin(dot(wp.xz, normalize(vec2(0.74, 0.67))) * (6.28318 / 6.8) + t * 1.24) * 0.16;
	VERTEX.y += h * wave_height * shore_damp * (0.20 + 0.80 * far_damp);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed;
	vec2 wp = v_world_pos.xz;
	float dist_from_quay = max(0.0, quay_wall_z - v_world_pos.z);

	vec3 cam_wpos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float cam_dist = length(cam_wpos - v_world_pos);
	float swell_fade = 1.0 - smoothstep(45.0, 240.0, cam_dist);
	float chop_fade  = 1.0 - smoothstep(14.0, 95.0, cam_dist);

	vec3 w = sample_natural_waves(wp, t, 0.28 + 0.72 * swell_fade, chop_fade);

	// Subtle organic liquid wind-ripple variation (anisotropic horizontally like real harbor chop!)
	vec2 rip_uv1 = vec2(wp.x * 0.28, wp.y * 0.72) + vec2(t * 0.14, -t * 0.11);
	vec2 rip_uv2 = vec2(wp.x * 0.52, wp.y * 1.15) + vec2(-t * 0.18, t * 0.13);
	float r0 = smooth_fbm(rip_uv1) * 0.68 + snoise(rip_uv2) * 0.32;
	float eps = 0.12;
	float rx = (smooth_fbm(rip_uv1 + vec2(eps, 0.0)) * 0.68 + snoise(rip_uv2 + vec2(eps * 1.4, 0.0)) * 0.32) - r0;
	float rz = (smooth_fbm(rip_uv1 + vec2(0.0, eps)) * 0.68 + snoise(rip_uv2 + vec2(0.0, eps * 1.4)) * 0.32) - r0;

	// Clean gentle slopes (prevents high-frequency foil aliasing completely!)
	float slope_x = w.y * 1.15 + rx * 0.22 * chop_fade;
	float slope_z = w.z * 1.35 + rz * 0.28 * chop_fade;
	float n_scale = normal_strength * mix(0.32, 1.0, swell_fade);
	vec3 wave_nrm_tan = normalize(vec3(-slope_x * n_scale, -slope_z * n_scale, 1.0));
	vec3 world_wave_n = normalize(vec3(-slope_x * n_scale, 1.0, -slope_z * n_scale));

	// 1. Depth-Driven Coastal Turquoise (#2a8ca8) -> Rich Maritime Cerulean (#114b73) Palette
	vec3 view_w = normalize(cam_wpos - v_world_pos);
	float ndv = clamp(dot(world_wave_n, view_w), 0.0, 1.0);
	// Physically accurate dielectric water Schlick Fresnel (F0 = 0.02)
	float fresnel = 0.02 + 0.98 * pow(1.0 - ndv, 4.6);

	// Inner harbor basin (Z = -5.8..-78) stays luminous sunlit coastal turquoise;
	// Open shipping channel (Z < -78) deepens smoothly to rich maritime cerulean-blue!
	float basin_depth = smoothstep(18.0, 108.0, dist_from_quay);
	float shallow_scatter = (1.0 - basin_depth) * 0.82 + smoothstep(-0.08, 0.18, w.x) * 0.20;
	vec3 body_col = mix(deep_cerulean.rgb, shallow_turquoise.rgb, clamp(shallow_scatter, 0.0, 0.96));
	// Gentle darker troughs vs subtly brighter turquoise wave crests
	body_col *= mix(0.84, 1.12, smoothstep(-0.14, 0.16, w.x));

	// 2. Grounded Quay Wall & West-Wharf Contact Occlusion / Dark Water Reflection Band
	float quay_dark = (1.0 - smoothstep(0.0, 5.8, dist_from_quay)) * step(v_world_pos.z, quay_wall_z + 0.6);
	float west_wharf_d = max(0.0, v_world_pos.x - (-23.0));
	float west_wharf_dark = (1.0 - smoothstep(0.0, 6.5, west_wharf_d)) * step(v_world_pos.z, -5.8) * (1.0 - smoothstep(95.0, 114.0, dist_from_quay));
	// Subtle dark reflection footprint along distant island seawall (Z near -168..-176, X > 165)
	float island_wall_d = abs(v_world_pos.z - (-170.0));
	float island_dark = (1.0 - smoothstep(0.0, 6.0, island_wall_d)) * smoothstep(155.0, 178.0, v_world_pos.x);
	float contact_occ = clamp(max(max(quay_dark * 0.78, west_wharf_dark * 0.72), island_dark * 0.55), 0.0, 0.82);
	body_col *= mix(1.0, 0.36, contact_occ);

	// 3. Soft Physical Coastal Sky Reflection (silky azure-cerulean — never metallic grey foil!)
	vec3 refl_dir = reflect(-view_w, world_wave_n);
	float sky_elev = clamp(refl_dir.y, 0.0, 1.0);
	vec3 env_sky = mix(sky_reflect_low.rgb, sky_reflect_high.rgb, pow(sky_elev, 0.58));
	float refl_cloud = smoothstep(0.52, 0.82, smooth_fbm(wp * 0.015 + refl_dir.xz * 2.2 + vec2(t * 0.02, 0.0)) * 0.5 + 0.5);
	env_sky = mix(env_sky, vec3(0.96, 0.97, 0.98), refl_cloud * 0.24 * (1.0 - sky_elev * 0.5));
	vec3 water_col = mix(body_col, env_sky, clamp(fresnel * 0.62, 0.04, 0.66));

	// 4. Crisp Sparkling Broken White-Silver Sun-Glitter Ribbons dancing across Wave Crests!
	// Matches the focused sunlit shimmer lane in front of the moored cargo ship in the reference!
	vec3 sdir = normalize(sun_dir);
	vec3 half_sun = normalize(sdir + view_w);
	float ndh_sun = max(dot(world_wave_n, half_sun), 0.0);
	// Forward coastal morning bounce-glint path angling slightly across the inner harbor basin
	vec3 basin_sun = normalize(vec3(0.32, 0.34, -0.88));
	vec3 half_basin = normalize(basin_sun + view_w);
	float ndh_basin = max(dot(world_wave_n, half_basin), 0.0);

	// Horizontally elongated liquid wave-crest ribbon mask (breaks shimmer into crisp liquid horizontal glints!)
	float ribbon_chop = smoothstep(0.16, 0.52, sin(wp.y * 2.45 + w.x * 10.5 + r0 * 4.2 + t * 1.45) * 0.5 + 0.5);
	float crest_catch = smoothstep(-0.04, 0.12, w.x + r0 * 0.06);
	float sun_lane = (pow(ndh_sun, 150.0) * 3.8 + pow(ndh_sun, 38.0) * 0.52) * (0.45 + 0.55 * ribbon_chop);
	float basin_lane = (pow(ndh_basin, 92.0) * 2.8 + pow(ndh_basin, 28.0) * 0.68) * ribbon_chop * crest_catch;
	float glitter_mask = smoothstep(1.2, 6.5, dist_from_quay) * (1.0 - smoothstep(118.0, 215.0, dist_from_quay)) * (1.0 - contact_occ * 0.85);
	float sun_glitter = (sun_lane + basin_lane) * glitter_mask;

	// 5. Gentle Far Horizon Aerial Blend (Z = -245..-355)
	float mist_horizon = smoothstep(245.0, 355.0, dist_from_quay);
	vec3 horizon_col = vec3(0.66, 0.82, 0.94);
	water_col = mix(water_col, horizon_col, mist_horizon * 0.52);

	// 6. Clean Organic White Shoreline Foam along Quay Wall & West Wharf
	float foam_warp = snoise(vec2(wp.x * 0.24 + t * 0.12, wp.y * 0.34 - t * 0.16)) * 0.62
					+ snoise(vec2(wp.x * 0.58 - t * 0.22, wp.y * 0.72)) * 0.24;
	float shore_d = dist_from_quay + foam_warp;
	float quay_foam_core = (1.0 - smoothstep(0.0, 0.95, shore_d)) * step(v_world_pos.z, quay_wall_z + 0.4);
	float lace_n = smooth_fbm(wp * 0.48 + vec2(t * 0.14, -t * 0.10));
	float quay_foam_lace = (1.0 - smoothstep(0.18, 2.5, shore_d)) * smoothstep(0.14, 0.56, lace_n) * step(v_world_pos.z, quay_wall_z + 0.4);
	float west_foam = (1.0 - smoothstep(0.0, 1.25, west_wharf_d + foam_warp * 0.65)) * step(v_world_pos.z, -5.8) * (1.0 - smoothstep(98.0, 112.0, dist_from_quay)) * 0.78;
	float gentle_caps = smoothstep(0.16, 0.30, w.x + r0 * 0.08) * smoothstep(14.0, 48.0, dist_from_quay) * (1.0 - mist_horizon) * 0.18;
	float foam_mask = clamp(quay_foam_core * 0.88 + quay_foam_lace * 0.56 + west_foam + gentle_caps, 0.0, 0.92);

	vec3 final_col = mix(water_col, foam_color.rgb, foam_mask);

	ALBEDO = final_col;
	// Dielectric coastal water: METALLIC strictly 0.0, silky roughness smoothly rising with distance!
	float base_rough = mix(0.09, 0.22, smoothstep(18.0, 160.0, cam_dist));
	ROUGHNESS = mix(base_rough, 0.68, clamp(foam_mask + mist_horizon * 0.45, 0.0, 1.0));
	METALLIC = 0.0;
	SPECULAR = mix(0.72, 0.25, foam_mask);
	EMISSION = sun_sparkle_col.rgb * sun_glitter * (1.0 - foam_mask * 0.80) * 0.75;
	NORMAL_MAP = wave_nrm_tan * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = mix(0.46, 0.16, smoothstep(20.0, 190.0, cam_dist));
}
