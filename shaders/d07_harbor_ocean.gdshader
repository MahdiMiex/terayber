shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Photorealistic Perspective-Fine Anisotropic Coastal Harbor Ocean Shader.
// Combines very gentle, broad, low-amplitude bay swells with dense, crisp, horizontally elongated
// wind-chop micro-ripples (anisotropic X-elongated frequency matching calm coastal harbor water!),
// physical Schlick Fresnel (F0 = 0.02, METALLIC = 0.0) transitioning from deep coastal teal-blue
// (#165a78) -> luminous cerulean-turquoise (#2d8aa8) -> clean sky-blue grazing reflection (#9bcceb),
// plus a sharp, natural sparkling sunlight glitter column shimmering across the inner harbor channel!

uniform vec4 deep_teal_blue : source_color = vec4(0.086, 0.353, 0.471, 1.0);       // Deep coastal teal-blue (#165a78)
uniform vec4 mid_cerulean : source_color = vec4(0.176, 0.541, 0.659, 1.0);         // Luminous cerulean-turquoise (#2d8aa8)
uniform vec4 grazing_sky_col : source_color = vec4(0.608, 0.800, 0.922, 1.0);      // Clean sky-blue Fresnel reflection (#9bcceb)
uniform vec4 zenith_sky_col : source_color = vec4(0.240, 0.545, 0.820, 1.0);       // Upper morning coastal sky blue
uniform vec4 sun_sparkle_col : source_color = vec4(0.99, 1.0, 1.0, 1.0);
uniform vec4 foam_color : source_color = vec4(0.95, 0.985, 1.0, 1.0);
uniform vec3 sun_dir = vec3(0.7404, 0.4703, 0.4803);

uniform float quay_wall_z = -5.8;
uniform float wave_height : hint_range(0.0, 0.25) = 0.042;
uniform float wave_speed : hint_range(0.1, 2.5) = 0.68;
uniform float normal_strength : hint_range(0.05, 1.2) = 0.34;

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

// Horizontally elongated anisotropic harbor ripple field (wider along X than Z -> realistic calm bay water!)
float sample_aniso_ripple_height(vec2 wp, float t, float detail_fade, float micro_fade) {
	// Broad ultra-gentle bay breathing swell (low amplitude — ZERO chunky lumps!)
	float broad = sin(wp.x * 0.14 + wp.y * 0.42 + t * 0.72) * 0.16
				+ sin(wp.x * -0.19 + wp.y * 0.56 + t * 0.94) * 0.10;

	// Layer 1: Medium harbor wind-chop ridges (elongated 3.4:1 horizontally along X!)
	vec2 u1 = vec2(wp.x * 0.28 + t * 0.12, wp.y * 0.96 - t * 0.24);
	float l1 = snoise(u1) * 0.34 + sin(wp.y * 1.85 + snoise(u1 * 0.55) * 1.45 + t * 1.15) * 0.14;

	// Layer 2: Crisp fine harbor wavelets (elongated 3.8:1 horizontally, fades smoothly into far distance!)
	vec2 u2 = vec2(wp.x * 0.62 - t * 0.19, wp.y * 2.38 + t * 0.34);
	float l2 = snoise(u2) * 0.24 * detail_fade;

	// Layer 3: High-frequency wind-capillary micro-chop (elongated 4.2:1 for sparkling sunlight facets!)
	vec2 u3 = vec2(wp.x * 1.35 + t * 0.28, wp.y * 5.65 - t * 0.48);
	vec2 u4 = vec2(wp.x * 2.45 - t * 0.36, wp.y * 9.80 + t * 0.62);
	float l3 = (snoise(u3) * 0.13 + snoise(u4) * 0.065) * micro_fade;

	return broad + l1 + l2 + l3;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float shore_damp = clamp((quay_wall_z - wp.z) / 8.0, 0.15, 1.0);
	float far_damp = 1.0 - smoothstep(140.0, 360.0, quay_wall_z - wp.z);

	// Subtle, graceful broad bay swell displacement (keeps waterline foam skirts tightly coupled!)
	float h = sin(wp.x * 0.14 + wp.y * 0.42 + t * 0.72) * 0.58
			+ sin(wp.x * -0.19 + wp.y * 0.56 + t * 0.94) * 0.42;
	VERTEX.y += h * wave_height * shore_damp * (0.20 + 0.80 * far_damp);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed;
	vec2 wp = v_world_pos.xz;
	float dist_from_quay = max(0.0, quay_wall_z - v_world_pos.z);

	vec3 cam_wpos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float cam_dist = length(cam_wpos - v_world_pos);
	float detail_fade = 1.0 - smoothstep(32.0, 210.0, cam_dist);
	float micro_fade  = 1.0 - smoothstep(16.0, 105.0, cam_dist);

	// Analytical-style fine central-difference gradient over anisotropic harbor ripples (ZERO chunky blobs!)
	float eps_x = mix(0.14, 0.48, smoothstep(20.0, 180.0, cam_dist));
	float eps_z = mix(0.065, 0.24, smoothstep(20.0, 180.0, cam_dist));
	float h0 = sample_aniso_ripple_height(wp, t, 0.22 + 0.78 * detail_fade, micro_fade);
	float hx = sample_aniso_ripple_height(wp + vec2(eps_x, 0.0), t, 0.22 + 0.78 * detail_fade, micro_fade);
	float hz = sample_aniso_ripple_height(wp + vec2(0.0, eps_z), t, 0.22 + 0.78 * detail_fade, micro_fade);

	float slope_x = (hx - h0) / eps_x;
	float slope_z = (hz - h0) / eps_z;
	// Damp slopes gently with perspective distance so far bay reads silky & photorealistic
	float n_scale = normal_strength * mix(0.24, 1.0, detail_fade);
	vec3 wave_nrm_tan = normalize(vec3(-slope_x * n_scale * 0.55, -slope_z * n_scale * 0.62, 1.0));
	vec3 world_wave_n = normalize(vec3(-slope_x * n_scale * 0.55, 1.0, -slope_z * n_scale * 0.62));

	// 1. Physical Schlick Fresnel (F0 = 0.02, METALLIC = 0.0)
	// Deep coastal teal-blue (#165a78) at steep view angles -> cerulean-turquoise (#2d8aa8) mid-bay -> sky-blue (#9bcceb) grazing!
	vec3 view_w = normalize(cam_wpos - v_world_pos);
	float ndv = clamp(dot(world_wave_n, view_w), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - ndv, 5.0);
	float grazing_t = smoothstep(0.08, 0.72, 1.0 - ndv);

	float mid_bay_t = smoothstep(10.0, 88.0, dist_from_quay) * (1.0 - smoothstep(160.0, 340.0, dist_from_quay));
	vec3 body_col = mix(deep_teal_blue.rgb, mid_cerulean.rgb, clamp(0.42 + mid_bay_t * 0.42 + smoothstep(-0.25, 0.35, h0) * 0.16, 0.0, 0.96));
	// Fine anisotropic wave-trough shading (gives crisp calm-water texture without chunky contrast!)
	float ripple_shade = clamp(0.90 + 0.14 * (-slope_z * 0.22) + 0.06 * h0, 0.78, 1.12);
	body_col *= ripple_shade;

	// 2. Grounded Underwater Contact Darkness along Foreground Quay, West-Flank Wharf & City Seawall
	float quay_dark = (1.0 - smoothstep(0.0, 4.6, dist_from_quay)) * step(v_world_pos.z, quay_wall_z + 0.5);
	float west_wharf_d = max(0.0, v_world_pos.x - (-24.0));
	float west_wharf_dark = (1.0 - smoothstep(0.0, 5.2, west_wharf_d)) * step(v_world_pos.z, -5.8) * (1.0 - smoothstep(98.0, 114.0, dist_from_quay));
	float contact_occ = clamp(max(quay_dark * 0.72, west_wharf_dark * 0.66), 0.0, 0.75);
	body_col *= mix(1.0, 0.42, contact_occ);

	// 3. Clean Physical Sky Reflection via Schlick Fresnel (keeps mid-bay richly turquoise-cerulean even from crane height!)
	vec3 refl_dir = reflect(-view_w, world_wave_n);
	float sky_elev = clamp(refl_dir.y, 0.0, 1.0);
	vec3 env_sky = mix(grazing_sky_col.rgb, zenith_sky_col.rgb, pow(sky_elev, 0.62));
	float refl_blend = clamp(fresnel * 0.56, 0.04, 0.52);
	vec3 water_col = mix(body_col, env_sky, refl_blend);

	// 4. Sharp, Natural Sparkling Sunlight Glitter Column (pow 180..240 broken organically by high-freq ripple normals!)
	// Shimmers crisply across the inner harbor channel without washing out surrounding cerulean-turquoise water!
	vec3 sdir = normalize(sun_dir);
	vec3 half_sun = normalize(sdir + view_w);
	float ndh_sun = max(dot(world_wave_n, half_sun), 0.0);

	// Primary coastal morning sun-path azimuth directly across the foreground harbor channel
	vec3 sun_lane_dir = normalize(vec3(0.16, 0.31, -0.94));
	vec3 half_lane = normalize(sun_lane_dir + view_w);
	float ndh_lane = max(dot(world_wave_n, half_lane), 0.0);

	// Focused perspective glitter column centered along the camera's forward-right sun lane
	float view_az_x = (v_world_pos.x - cam_wpos.x) / max(cam_dist, 1.0);
	float lane_focus = exp(-pow((view_az_x - 0.06) / 0.22, 2.0));

	// Organic high-frequency micro-ripple sparkle facets (elongated horizontally like real sunlit water glints!)
	float glint_facets = smoothstep(0.28, 0.78, snoise(vec2(wp.x * 1.15, wp.y * 4.80) + vec2(t * 0.34, -t * 0.42)) * 0.5 + 0.5);
	float fine_streaks = smoothstep(0.42, 0.86, sin(wp.y * 5.2 + h0 * 6.5 + t * 1.85) * 0.5 + 0.5);

	float tight_spec = pow(ndh_sun, 240.0) * 4.2 * (0.35 + 0.65 * glint_facets);
	float glitter_col = (pow(ndh_lane, 210.0) * 4.6 + pow(ndh_lane, 160.0) * 1.85) * lane_focus * glint_facets * fine_streaks;
	float channel_mask = smoothstep(0.8, 4.8, dist_from_quay) * (1.0 - smoothstep(78.0, 165.0, dist_from_quay)) * (1.0 - contact_occ * 0.88);
	float sun_glitter = (tight_spec + glitter_col) * channel_mask;

	// 5. Smooth Far-Horizon Aerial Perspective Blend (Z = -260 .. -520 -> #c3e3f8 coastal horizon sky)
	float mist_horizon = smoothstep(250.0, 485.0, dist_from_quay);
	vec3 horizon_col = vec3(0.765, 0.890, 0.973);
	water_col = mix(water_col, horizon_col, mist_horizon * 0.74);

	// 6. Crisp Animated Lapping White Surf Foam along Foreground Quay Wall & West-Flank Wharf
	float lap_wave = sin(wp.x * 0.38 + t * 1.95) * 0.18 + sin(wp.x * 0.92 - t * 1.35) * 0.10;
	float foam_warp = snoise(vec2(wp.x * 0.32 + t * 0.14, wp.y * 0.44 - t * 0.18)) * 0.42
					+ snoise(vec2(wp.x * 0.88 - t * 0.24, wp.y * 1.15)) * 0.16;
	float shore_d = dist_from_quay + foam_warp + lap_wave;
	float quay_foam_core = (1.0 - smoothstep(0.0, 0.78, shore_d)) * step(v_world_pos.z, quay_wall_z + 0.4);
	float lace_n = snoise(vec2(wp.x * 0.95 + t * 0.18, wp.y * 1.65 - t * 0.22)) * 0.5 + 0.5;
	float quay_foam_lace = (1.0 - smoothstep(0.16, 1.95, shore_d)) * smoothstep(0.46, 0.78, lace_n) * step(v_world_pos.z, quay_wall_z + 0.4);
	float west_foam = (1.0 - smoothstep(0.0, 0.95, west_wharf_d + foam_warp * 0.6 + lap_wave)) * step(v_world_pos.z, -5.8) * (1.0 - smoothstep(98.0, 112.0, dist_from_quay)) * 0.82;
	float foam_mask = clamp(quay_foam_core * 0.92 + quay_foam_lace * 0.56 + west_foam, 0.0, 0.94);

	vec3 final_col = mix(water_col, foam_color.rgb, foam_mask);

	ALBEDO = final_col;
	float base_rough = mix(0.08, 0.22, smoothstep(18.0, 180.0, cam_dist));
	ROUGHNESS = mix(base_rough, 0.74, clamp(foam_mask + mist_horizon * 0.55, 0.0, 1.0));
	METALLIC = 0.0;
	SPECULAR = mix(0.68, 0.20, foam_mask);
	EMISSION = sun_sparkle_col.rgb * sun_glitter * (1.0 - foam_mask * 0.85) * 0.95;
	NORMAL_MAP = wave_nrm_tan * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = mix(0.42, 0.14, smoothstep(20.0, 190.0, cam_dist));
}
