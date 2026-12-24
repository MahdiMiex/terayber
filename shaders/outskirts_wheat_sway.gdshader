shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Visual Rescue Overhaul 2: True Replaced-Style Deep Tactile Interactive Golden Wheat Shader.
// - Crisp filter_nearest pixel-art wheat/wildflower cards with rolling wind-wave gusts
// - Directional velocity-aligned stalk parting + trailing spring-back ripple wake around Player & Kairo
// - Deep cool-indigo-tinted troughs vs glowing backlit golden-amber tips + drifting cloud shadows

uniform sampler2D wheat_tex : source_color, filter_nearest, repeat_disable;
uniform vec4 base_color : source_color = vec4(0.32, 0.24, 0.14, 1.0);
uniform vec4 mid_color : source_color = vec4(0.84, 0.62, 0.22, 1.0);
uniform vec4 tip_color : source_color = vec4(1.00, 0.87, 0.42, 1.0);
uniform vec4 backlight_color : source_color = vec4(1.00, 0.78, 0.34, 1.0);
uniform float wind_speed : hint_range(0.4, 4.0) = 2.1;
uniform float sway_amount : hint_range(0.0, 0.45) = 0.17;
uniform float backlight_strength : hint_range(0.0, 0.95) = 0.56;
uniform float alpha_cut : hint_range(0.1, 0.9) = 0.40;
uniform float dark_foreground_factor : hint_range(0.25, 1.25) = 1.0;
uniform float preserve_tex_color : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_shadow_strength : hint_range(0.0, 0.55) = 0.24;
uniform float mobile_root_ao_strength : hint_range(0.0, 1.0) = 0.0;

// Real-time interactive stalk parting + directional stride wake around Player & Kairo
uniform vec3 player_world_pos = vec3(9999.0, 0.0, 9999.0);
uniform vec2 player_vel_xz = vec2(0.0, 0.0);
uniform float player_speed : hint_range(0.0, 16.0) = 0.0;
uniform float player_wake_boost : hint_range(0.0, 2.0) = 0.0;
uniform vec3 companion_world_pos = vec3(9999.0, 0.0, 9999.0);
uniform vec2 companion_vel_xz = vec2(0.0, 0.0);
uniform float companion_speed : hint_range(0.0, 16.0) = 0.0;
uniform float interact_radius : hint_range(0.4, 3.5) = 1.95;
uniform float interact_strength : hint_range(0.0, 1.4) = 0.88;

varying float v_height_t;
varying float v_gust_wave;
varying float v_part_factor;
varying float v_cloud_shadow;

vec3 compute_char_push(vec3 wp, vec3 cpos, vec2 cvel, float cspd, float wake_boost) {
	vec2 diff = wp.xz - cpos.xz;
	float dist = length(diff);
	float max_r = interact_radius + 1.45;
	if (dist >= max_r || abs(wp.y - cpos.y) > 2.4) {
		return vec3(0.0);
	}

	vec2 rad_dir = (dist > 0.001) ? (diff / dist) : vec2(1.0, 0.0);
	float vlen = length(cvel);
	vec2 vel_dir = (vlen > 0.15) ? (cvel / vlen) : vec2(0.0, 0.0);

	// 1. Direct radial + forward-stride parting right around legs/boots
	vec3 disp = vec3(0.0);
	if (dist < interact_radius) {
		float t = 1.0 - smoothstep(0.06, interact_radius, dist);
		float falloff = t * t;
		float spd_boost = 1.0 + clamp(cspd * 0.11, 0.0, 0.85) + wake_boost * 0.42;
		// Blend radial outward parting with forward velocity lean so stalks sweep along your stride
		vec2 push_dir = normalize(rad_dir + vel_dir * (0.58 * clamp(cspd * 0.18, 0.0, 1.0)) + vec2(0.0001, 0.0));
		float rustle = sin(TIME * 14.5 + wp.x * 5.2 + wp.z * 4.1) * 0.18 * falloff * clamp(cspd * 0.25 + wake_boost * 0.5, 0.18, 1.25);
		float push = falloff * interact_strength * spd_boost;
		disp += vec3(push_dir.x * push + rustle, -push * 0.34, push_dir.y * push + rustle * 0.65);
	}

	// 2. Trailing spring-back ripple wake behind moving character
	if (vlen > 0.8) {
		float behind = dot(diff, -vel_dir);
		float lateral = abs(diff.x * (-vel_dir.y) + diff.y * vel_dir.x);
		if (behind > 0.15 && behind < 2.85 && lateral < 1.35) {
			float lat_mask = 1.0 - smoothstep(0.15, 1.35, lateral);
			float wake_env = exp(-behind * 0.95) * lat_mask * clamp(cspd * 0.16 + wake_boost * 0.4, 0.0, 1.1);
			float spring_osc = sin(TIME * 16.0 - behind * 4.4 + wp.z * 3.1);
			float wake_amp = 0.26 * interact_strength * wake_env;
			disp += vec3(
				(vel_dir.x * 0.45 + rad_dir.x * 0.55) * spring_osc * wake_amp,
				-abs(spring_osc) * wake_amp * 0.22,
				rad_dir.y * spring_osc * wake_amp * 0.85
			);
		}
	}
	return disp;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_height_t = clamp(1.0 - UV.y, 0.0, 1.0);

	// Layered rolling wind-wave gusts sweeping across the golden valley
	float primary_wave = sin(wp.x * 0.22 + TIME * wind_speed + wp.z * 0.15);
	float secondary_wave = sin(wp.x * 0.62 - TIME * (wind_speed * 1.44) + wp.z * 0.36);
	float micro_flutter = cos(wp.x * 1.65 + TIME * (wind_speed * 2.25));
	float gust = primary_wave * 0.60 + secondary_wave * 0.28 + micro_flutter * 0.12;
	v_gust_wave = clamp(primary_wave * 0.5 + 0.5, 0.0, 1.0);

	// Slow drifting sunset cloud-shadow patches sweeping across the hills and fields
	float cloud_a = sin(wp.x * 0.048 - TIME * 0.18 + wp.z * 0.032);
	float cloud_b = cos(wp.x * 0.027 - TIME * 0.11 - wp.z * 0.044);
	v_cloud_shadow = smoothstep(-0.25, 0.72, cloud_a * 0.62 + cloud_b * 0.38);

	float bend = v_height_t * v_height_t;
	vec3 world_disp = vec3(
		gust * sway_amount * bend,
		-abs(gust) * sway_amount * 0.15 * bend,
		(secondary_wave * 0.36) * sway_amount * bend
	);

	// Interactive character parting + wake ripple in world-space (works accurately on rotated/crossed cards!)
	vec3 push_p = compute_char_push(wp, player_world_pos, player_vel_xz, player_speed, player_wake_boost);
	vec3 push_c = compute_char_push(wp, companion_world_pos, companion_vel_xz, companion_speed, 0.0);
	vec3 total_push = (push_p + push_c) * bend;
	world_disp += total_push;
	v_part_factor = clamp(length(push_p.xz + push_c.xz) * 1.5, 0.0, 1.0);

	vec3 local_disp = inverse(mat3(MODEL_MATRIX)) * world_disp;
	VERTEX += local_disp;
}

void fragment() {
	vec4 tex = texture(wheat_tex, UV);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;

	// Deep warm umber-shadowed stalk bases -> rich golden-amber mid -> luminous backlit golden-cream tips
	float root_ao = mix(0.46, 1.0, smoothstep(0.0, 0.44, v_height_t));
	float mobile_contact_ao = mix(1.0, mix(0.30, 1.0, smoothstep(0.0, 0.38, v_height_t)), mobile_root_ao_strength);
	vec3 grad_low = mix(base_color.rgb, mid_color.rgb, smoothstep(0.04, 0.56, v_height_t));
	vec3 grad_col = mix(grad_low, tip_color.rgb, smoothstep(0.42, 0.96, v_height_t));
	// Stronger wave trough/crest contrast so wind waves visibly roll across the valley
	float wave_boost = mix(0.76, 1.24, v_gust_wave * smoothstep(0.20, 1.0, v_height_t));
	// Drifting cloud-shadow modulation (deepens shadowed swaths into twilight warmth)
	float cloud_mult = mix(1.0 - cloud_shadow_strength, 1.10, v_cloud_shadow);
	// Sunlit highlight glint as stalks part around boots
	float part_glint = 1.0 + v_part_factor * 0.18;

	vec3 tinted = tex.rgb * grad_col * root_ao;
	vec3 natural = tex.rgb * mix(vec3(0.44, 0.39, 0.34), vec3(1.18, 1.08, 0.84), smoothstep(0.0, 0.92, v_height_t));
	vec3 final_col = mix(tinted, natural, preserve_tex_color) * wave_boost * cloud_mult * part_glint * dark_foreground_factor * mobile_contact_ao;

	ALBEDO = final_col;
	ROUGHNESS = mix(0.92, 0.74, smoothstep(0.35, 0.95, v_height_t));
	METALLIC = 0.0;
	SPECULAR = 0.28;
	// Luminous backlit golden-amber translucency concentrated along upper stalks & feathery seed tips
	float tip_mask = smoothstep(0.34, 0.96, v_height_t);
	float cloud_sun = mix(0.42, 1.16, v_cloud_shadow);
	BACKLIGHT = backlight_color.rgb * (backlight_strength * tip_mask * cloud_sun * dark_foreground_factor);
	NORMAL = normalize(vec3(0.0, 0.78, 0.62));
}
