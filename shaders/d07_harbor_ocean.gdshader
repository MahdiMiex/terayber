shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Natural Dual-NormalMap Coastal Harbor Ocean Shader.
// Replaces mathematical sine lumps with two seamless scrolling NoiseTexture2D normal maps:
//  1. Macro Swell NormalMap: smooth, broad, slow coastal harbor swells drifting across the bay.
//  2. Micro Wind-Chop NormalMap: fine, horizontally stretched anisotropic coastal wind ripples
//     (UV * vec2(1.0, 2.4)) scrolling at a cross-angle with distance-based detail attenuation.
// Features physical Schlick Fresnel (METALLIC = 0.0, dynamic low roughness 0.06..0.14 for crisp
// Vulkan Forward+ SSR of white bridge pylons, cargo ships & sky), rich coastal turquoise-teal
// (#1a7496) -> deeper sunlit cerulean (#104d73), natural broken white-silver sun-sparkle pool,
// and organic white shoreline/quay/wharf surf foam!

uniform sampler2D normal_map_macro : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_map_micro : hint_normal, filter_linear_mipmap, repeat_enable;

uniform vec4 inner_turquoise : source_color = vec4(0.102, 0.455, 0.588, 1.0);      // Rich coastal turquoise-teal (#1a7496)
uniform vec4 outer_cerulean : source_color = vec4(0.063, 0.302, 0.451, 1.0);       // Deeper sunlit coastal cerulean (#104d73)
uniform vec4 grazing_sky_col : source_color = vec4(0.640, 0.825, 0.945, 1.0);      // Crisp 10:00 AM coastal sky reflection
uniform vec4 zenith_sky_col : source_color = vec4(0.245, 0.560, 0.835, 1.0);       // Bright morning coastal sky zenith
uniform vec4 sun_sparkle_col : source_color = vec4(0.985, 0.995, 1.0, 1.0);
uniform vec4 foam_color : source_color = vec4(0.955, 0.988, 1.0, 1.0);
uniform vec3 sun_dir = vec3(0.7404, 0.4703, 0.4803);

uniform float quay_wall_z = -5.8;
uniform float wave_height : hint_range(0.0, 0.25) = 0.036;
uniform float wave_speed : hint_range(0.1, 2.5) = 0.58;
uniform float macro_scale : hint_range(0.002, 0.08) = 0.014;
uniform float micro_scale : hint_range(0.01, 0.20) = 0.046;
uniform float normal_strength : hint_range(0.1, 1.6) = 0.72;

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

// Reoriented normal blending for clean physical dual-NormalMap combination
vec3 blend_rnm(vec3 n1, vec3 n2) {
	vec3 t = n1 + vec3(0.0, 0.0, 1.0);
	vec3 u = n2 * vec3(-1.0, -1.0, 1.0);
	return normalize(t * dot(t, u) - u * t.z);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float shore_damp = clamp((quay_wall_z - wp.z) / 8.0, 0.15, 1.0);
	float far_damp = 1.0 - smoothstep(140.0, 380.0, quay_wall_z - wp.z);

	// Ultra-gentle broad harbor swell breathing (keeps waterline foam collars tightly seated!)
	float h = sin(wp.x * 0.11 + wp.z * 0.29 + t * 0.65) * 0.56
			+ sin(wp.x * -0.15 + wp.z * 0.38 + t * 0.84) * 0.44;
	VERTEX.y += h * wave_height * shore_damp * (0.20 + 0.80 * far_damp);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed;
	vec2 wp = v_world_pos.xz;
	float dist_from_quay = max(0.0, quay_wall_z - v_world_pos.z);

	vec3 cam_wpos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float cam_dist = length(cam_wpos - v_world_pos);
	// Distance-based normal detail attenuation (crisp near ripples, silky alias-free far bay!)
	float detail_fade = 1.0 - smoothstep(38.0, 235.0, cam_dist);
	float micro_fade = 1.0 - smoothstep(18.0, 145.0, cam_dist);

	// 1. Dual Seamless Scrolling NormalMaps:
	// Layer A: Broad, slow coastal harbor swells
	vec2 uv_macro_1 = wp * vec2(macro_scale, macro_scale * 1.35) + vec2(t * 0.011, -t * 0.015);
	vec2 uv_macro_2 = wp * vec2(macro_scale * 0.72, macro_scale * 1.05) + vec2(-t * 0.008, t * 0.012) + vec2(0.37, 0.61);
	vec3 n_mac1 = texture(normal_map_macro, uv_macro_1).rgb * 2.0 - 1.0;
	vec3 n_mac2 = texture(normal_map_macro, uv_macro_2).rgb * 2.0 - 1.0;
	vec3 n_macro = normalize(vec3((n_mac1.xy + n_mac2.xy) * 0.52, 1.0));

	// Layer B: Horizontally stretched anisotropic coastal wind-chop (UV * vec2(1.0, 2.4)!)
	vec2 aniso_uv = wp * vec2(micro_scale, micro_scale * 2.40);
	vec2 uv_micro_1 = aniso_uv + vec2(-t * 0.022, t * 0.032);
	vec2 uv_micro_2 = aniso_uv * 1.48 + vec2(t * 0.018, -t * 0.026) + vec2(0.19, 0.43);
	vec3 n_mic1 = texture(normal_map_micro, uv_micro_1).rgb * 2.0 - 1.0;
	vec3 n_mic2 = texture(normal_map_micro, uv_micro_2).rgb * 2.0 - 1.0;
	vec3 n_micro = normalize(vec3((n_mic1.xy * 0.65 + n_mic2.xy * 0.45) * (0.28 + 0.72 * micro_fade), 1.0));

	// Blend macro swell + anisotropic micro wind-chop cleanly
	vec3 combined_tan = blend_rnm(n_macro, n_micro);
	float atten_strength = normal_strength * mix(0.28, 1.0, detail_fade);
	vec3 wave_nrm_tan = normalize(vec3(combined_tan.xy * atten_strength, 1.0));
	// PlaneMesh normal is +Y, tangent is +X, bitangent is +Z
	vec3 world_wave_n = normalize(vec3(wave_nrm_tan.x, 1.0, wave_nrm_tan.y));

	// 2. Physical Coastal Color & Schlick Fresnel (F0 = 0.02, METALLIC = 0.0)
	vec3 view_w = normalize(cam_wpos - v_world_pos);
	float ndv = clamp(dot(world_wave_n, view_w), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - ndv, 5.0);

	// Rich coastal turquoise-teal (#1a7496) in inner harbor basin -> deeper sunlit cerulean (#104d73) out toward horizon!
	float horizon_depth_t = smoothstep(26.0, 220.0, dist_from_quay);
	float swell_mod = clamp(0.5 + (n_mac1.y - n_mac2.x) * 0.35, 0.0, 1.0);
	vec3 body_col = mix(inner_turquoise.rgb, outer_cerulean.rgb, clamp(horizon_depth_t * 0.85 + 0.10, 0.0, 0.95));
	body_col *= mix(0.92, 1.08, swell_mod);

	// Grounded underwater contact darkening along foreground quay wall & west-flank wharf
	float quay_dark = (1.0 - smoothstep(0.0, 4.4, dist_from_quay)) * step(v_world_pos.z, quay_wall_z + 0.5);
	float west_wharf_d = max(0.0, v_world_pos.x - (-24.0));
	float west_wharf_dark = (1.0 - smoothstep(0.0, 5.0, west_wharf_d)) * step(v_world_pos.z, -5.8) * (1.0 - smoothstep(98.0, 114.0, dist_from_quay));
	float contact_occ = clamp(max(quay_dark * 0.68, west_wharf_dark * 0.62), 0.0, 0.72);
	body_col *= mix(1.0, 0.44, contact_occ);

	// Subtle sky Fresnel blend (lets Vulkan Forward+ SSR reflections of white bridge pylons & ships shine cleanly!)
	vec3 refl_dir = reflect(-view_w, world_wave_n);
	float sky_elev = clamp(refl_dir.y, 0.0, 1.0);
	vec3 env_sky = mix(grazing_sky_col.rgb, zenith_sky_col.rgb, pow(sky_elev, 0.60));
	float refl_blend = clamp(fresnel * 0.52, 0.04, 0.48);
	vec3 water_col = mix(body_col, env_sky, refl_blend);

	// 3. Natural Broken White-Silver Morning Sun-Sparkle Pool down the Central Channel
	vec3 sdir = normalize(sun_dir);
	vec3 half_sun = normalize(sdir + view_w);
	float ndh_sun = max(dot(world_wave_n, half_sun), 0.0);

	// Central morning harbor sun-path lane reflecting across the open channel
	vec3 sun_lane_dir = normalize(vec3(0.14, 0.30, -0.94));
	vec3 half_lane = normalize(sun_lane_dir + view_w);
	float ndh_lane = max(dot(world_wave_n, half_lane), 0.0);

	float view_az_x = (v_world_pos.x - cam_wpos.x) / max(cam_dist, 1.0);
	float lane_focus = exp(-pow((view_az_x - 0.04) / 0.24, 2.0));

	// Broken natural sparkle facets driven directly by the dual normal-map micro-ripples!
	float micro_facet = smoothstep(0.18, 0.64, abs(n_mic1.y - n_mic2.y) + abs(n_mic1.x) * 0.5);
	float tight_spec = pow(ndh_sun, 260.0) * 3.6 * (0.40 + 0.60 * micro_facet);
	float glitter_pool = (pow(ndh_lane, 220.0) * 3.8 + pow(ndh_lane, 140.0) * 1.15) * lane_focus * micro_facet;
	float channel_mask = smoothstep(1.2, 6.0, dist_from_quay) * (1.0 - smoothstep(110.0, 235.0, dist_from_quay)) * (1.0 - contact_occ * 0.88);
	float sun_glitter = (tight_spec + glitter_pool) * channel_mask;

	// 4. Smooth Far-Horizon Aerial Perspective Mist (Z = -260 .. -520 -> coastal horizon sky)
	float mist_horizon = smoothstep(240.0, 480.0, dist_from_quay);
	vec3 horizon_col = vec3(0.71, 0.86, 0.96);
	water_col = mix(water_col, horizon_col, mist_horizon * 0.72);

	// 5. Crisp Organic Animated White Shoreline & Wharf Surf Foam
	float lap_wave = sin(wp.x * 0.36 + t * 1.85) * 0.16 + sin(wp.x * 0.88 - t * 1.30) * 0.09;
	float foam_warp = snoise(vec2(wp.x * 0.30 + t * 0.13, wp.y * 0.42 - t * 0.16)) * 0.40
					+ snoise(vec2(wp.x * 0.86 - t * 0.22, wp.y * 1.12)) * 0.15;
	float shore_d = dist_from_quay + foam_warp + lap_wave;
	float quay_foam_core = (1.0 - smoothstep(0.0, 0.74, shore_d)) * step(v_world_pos.z, quay_wall_z + 0.4);
	float lace_n = snoise(vec2(wp.x * 0.92 + t * 0.16, wp.y * 1.60 - t * 0.20)) * 0.5 + 0.5;
	float quay_foam_lace = (1.0 - smoothstep(0.14, 1.85, shore_d)) * smoothstep(0.46, 0.78, lace_n) * step(v_world_pos.z, quay_wall_z + 0.4);
	float west_foam = (1.0 - smoothstep(0.0, 0.92, west_wharf_d + foam_warp * 0.6 + lap_wave)) * step(v_world_pos.z, -5.8) * (1.0 - smoothstep(98.0, 112.0, dist_from_quay)) * 0.80;
	float foam_mask = clamp(quay_foam_core * 0.92 + quay_foam_lace * 0.54 + west_foam, 0.0, 0.94);

	vec3 final_col = mix(water_col, foam_color.rgb, foam_mask);

	// Dynamic low roughness (0.06..0.14) enables crisp Vulkan Forward+ SSR reflections of bridge pylons & ships!
	float base_rough = mix(0.06, 0.14, smoothstep(22.0, 210.0, cam_dist));

	ALBEDO = final_col;
	ROUGHNESS = mix(base_rough, 0.72, clamp(foam_mask + mist_horizon * 0.45, 0.0, 1.0));
	METALLIC = 0.0;
	SPECULAR = mix(0.76, 0.22, foam_mask);
	EMISSION = sun_sparkle_col.rgb * sun_glitter * (1.0 - foam_mask * 0.88) * 0.82;
	NORMAL_MAP = wave_nrm_tan * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = mix(0.88, 0.28, smoothstep(24.0, 210.0, cam_dist));
}
