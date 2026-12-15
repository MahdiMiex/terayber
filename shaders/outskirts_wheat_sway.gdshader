shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Phase 11E: Replaced-Style Golden Wheat & Tall Dry Meadow Sway Shader.
// Crisp filter_nearest pixel-art wheat cards with layered rolling wind-wave gusts,
// warm sunlit backlit golden rim translucency along stalk tips, and rich ochre-to-amber gradient.

uniform sampler2D wheat_tex : source_color, filter_nearest, repeat_disable;
uniform vec4 base_color : source_color = vec4(0.36, 0.25, 0.11, 1.0);
uniform vec4 mid_color : source_color = vec4(0.68, 0.49, 0.18, 1.0);
uniform vec4 tip_color : source_color = vec4(0.92, 0.72, 0.30, 1.0);
uniform vec4 backlight_color : source_color = vec4(0.95, 0.68, 0.26, 1.0);
uniform float wind_speed : hint_range(0.4, 4.0) = 2.1;
uniform float sway_amount : hint_range(0.0, 0.45) = 0.14;
uniform float backlight_strength : hint_range(0.0, 0.85) = 0.34;
uniform float alpha_cut : hint_range(0.1, 0.9) = 0.44;
uniform float dark_foreground_factor : hint_range(0.25, 1.15) = 1.0;

varying float v_height_t;
varying float v_gust_wave;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_height_t = clamp(1.0 - UV.y, 0.0, 1.0);

	// Layered rolling wind-wave gusts sweeping across the golden valley
	float primary_wave = sin(wp.x * 0.25 + TIME * wind_speed + wp.z * 0.14);
	float secondary_wave = sin(wp.x * 0.68 - TIME * (wind_speed * 1.42) + wp.z * 0.42);
	float micro_flutter = cos(wp.x * 1.55 + TIME * (wind_speed * 2.15));
	float gust = primary_wave * 0.62 + secondary_wave * 0.28 + micro_flutter * 0.10;
	v_gust_wave = clamp(primary_wave * 0.5 + 0.5, 0.0, 1.0);

	float bend = v_height_t * v_height_t;
	VERTEX.x += gust * sway_amount * bend;
	VERTEX.y -= abs(gust) * sway_amount * 0.14 * bend;
	VERTEX.z += (secondary_wave * 0.32) * sway_amount * bend;
}

void fragment() {
	vec4 tex = texture(wheat_tex, UV);
	if (tex.a < alpha_cut) {
		discard;
	}

	// Rich ochre -> honey -> sunlit gold vertical gradient with subtle wind-wave shimmer
	vec3 grad_low = mix(base_color.rgb, mid_color.rgb, smoothstep(0.0, 0.55, v_height_t));
	vec3 grad_col = mix(grad_low, tip_color.rgb, smoothstep(0.42, 0.98, v_height_t));
	float wave_boost = mix(0.92, 1.09, v_gust_wave * smoothstep(0.35, 1.0, v_height_t));

	vec3 final_col = tex.rgb * grad_col * wave_boost * dark_foreground_factor;

	ALBEDO = final_col;
	ROUGHNESS = 0.86;
	METALLIC = 0.0;
	SPECULAR = 0.20;
	// Warm backlit translucency along stalk tips without blowing out to white
	float tip_mask = smoothstep(0.38, 0.96, v_height_t);
	BACKLIGHT = backlight_color.rgb * (backlight_strength * tip_mask * dark_foreground_factor);
	NORMAL = normalize(vec3(0.0, 0.72, 0.69));
}
