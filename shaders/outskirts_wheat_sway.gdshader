shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Phase 11E + Fix Pass A: Lush Replaced-Style Interactive Golden Wheat & Wildflower Sway Shader.
// Crisp filter_nearest pixel-art wheat/wildflower cards with rolling wind-wave gusts,
// real-time player & companion stalk parting + springy rustle bounce, and warm backlit golden rim.

uniform sampler2D wheat_tex : source_color, filter_nearest, repeat_disable;
uniform vec4 base_color : source_color = vec4(0.56, 0.40, 0.14, 1.0);
uniform vec4 mid_color : source_color = vec4(0.88, 0.67, 0.24, 1.0);
uniform vec4 tip_color : source_color = vec4(1.00, 0.85, 0.38, 1.0);
uniform vec4 backlight_color : source_color = vec4(1.00, 0.78, 0.32, 1.0);
uniform float wind_speed : hint_range(0.4, 4.0) = 2.1;
uniform float sway_amount : hint_range(0.0, 0.45) = 0.16;
uniform float backlight_strength : hint_range(0.0, 0.95) = 0.48;
uniform float alpha_cut : hint_range(0.1, 0.9) = 0.40;
uniform float dark_foreground_factor : hint_range(0.25, 1.20) = 1.0;
uniform float preserve_tex_color : hint_range(0.0, 1.0) = 0.0;

// Real-time interactive stalk parting around Player & Kairo
uniform vec3 player_world_pos = vec3(9999.0, 0.0, 9999.0);
uniform float player_speed : hint_range(0.0, 16.0) = 0.0;
uniform vec3 companion_world_pos = vec3(9999.0, 0.0, 9999.0);
uniform float companion_speed : hint_range(0.0, 16.0) = 0.0;
uniform float interact_radius : hint_range(0.4, 3.0) = 1.65;
uniform float interact_strength : hint_range(0.0, 1.2) = 0.68;

varying float v_height_t;
varying float v_gust_wave;
varying float v_part_factor;

vec3 compute_char_push(vec3 wp, vec3 cpos, float cspd) {
	vec2 diff = wp.xz - cpos.xz;
	float dist = length(diff);
	if (dist >= interact_radius || abs(wp.y - cpos.y) > 2.4) {
		return vec3(0.0);
	}
	float t = 1.0 - smoothstep(0.08, interact_radius, dist);
	float falloff = t * t;
	vec2 dir = (dist > 0.001) ? (diff / dist) : vec2(1.0, 0.0);
	float spd_boost = 1.0 + clamp(cspd * 0.08, 0.0, 0.65);
	float rustle = sin(TIME * 12.5 + wp.x * 4.8 + wp.z * 3.7) * 0.14 * falloff * clamp(cspd * 0.22, 0.15, 1.0);
	float push = falloff * interact_strength * spd_boost;
	return vec3(dir.x * push + rustle, -push * 0.28, dir.y * push + rustle * 0.5);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_height_t = clamp(1.0 - UV.y, 0.0, 1.0);

	// Layered rolling wind-wave gusts sweeping across the golden valley
	float primary_wave = sin(wp.x * 0.24 + TIME * wind_speed + wp.z * 0.14);
	float secondary_wave = sin(wp.x * 0.64 - TIME * (wind_speed * 1.42) + wp.z * 0.38);
	float micro_flutter = cos(wp.x * 1.55 + TIME * (wind_speed * 2.15));
	float gust = primary_wave * 0.62 + secondary_wave * 0.28 + micro_flutter * 0.10;
	v_gust_wave = clamp(primary_wave * 0.5 + 0.5, 0.0, 1.0);

	float bend = v_height_t * v_height_t;
	vec3 world_disp = vec3(
		gust * sway_amount * bend,
		-abs(gust) * sway_amount * 0.14 * bend,
		(secondary_wave * 0.34) * sway_amount * bend
	);

	// Interactive character parting in world-space (works accurately on rotated/crossed cards!)
	vec3 push_p = compute_char_push(wp, player_world_pos, player_speed);
	vec3 push_c = compute_char_push(wp, companion_world_pos, companion_speed);
	vec3 total_push = (push_p + push_c) * bend;
	world_disp += total_push;
	v_part_factor = clamp(length(push_p.xz + push_c.xz) * 1.6, 0.0, 1.0);

	vec3 local_disp = (inverse(MODEL_MATRIX) * vec4(world_disp, 0.0)).xyz;
	VERTEX += local_disp;
}

void fragment() {
	vec4 tex = texture(wheat_tex, UV);
	if (tex.a < alpha_cut) {
		discard;
	}

	// Rich golden-ochre -> warm honey -> sunlit butter-gold gradient with wind-wave shimmer
	vec3 grad_low = mix(base_color.rgb, mid_color.rgb, smoothstep(0.0, 0.50, v_height_t));
	vec3 grad_col = mix(grad_low, tip_color.rgb, smoothstep(0.36, 0.96, v_height_t));
	float wave_boost = mix(0.95, 1.14, v_gust_wave * smoothstep(0.30, 1.0, v_height_t));
	// Subtle sunlit highlight glint as stalks part around player
	float part_glint = 1.0 + v_part_factor * 0.12;

	vec3 tinted = tex.rgb * grad_col;
	vec3 natural = tex.rgb * mix(vec3(0.86, 0.80, 0.68), vec3(1.12, 1.04, 0.86), v_height_t);
	vec3 final_col = mix(tinted, natural, preserve_tex_color) * wave_boost * part_glint * dark_foreground_factor;

	ALBEDO = final_col;
	ROUGHNESS = 0.82;
	METALLIC = 0.0;
	SPECULAR = 0.24;
	// Warm sunlit backlit translucency along stalk tips without blowing out to white
	float tip_mask = smoothstep(0.32, 0.95, v_height_t);
	BACKLIGHT = backlight_color.rgb * (backlight_strength * tip_mask * dark_foreground_factor);
	NORMAL = normalize(vec3(0.0, 0.76, 0.65));
}
