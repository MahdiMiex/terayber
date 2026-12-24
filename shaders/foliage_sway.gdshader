shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Lightweight vertex-wind sway shader for Outskirts tall grass tufts & foreground weeds.
uniform sampler2D grass_tex : source_color, filter_nearest, repeat_disable;
uniform vec4 base_color : source_color = vec4(0.18, 0.21, 0.11, 1.0);
uniform vec4 tip_color : source_color = vec4(0.46, 0.39, 0.18, 1.0);
uniform float wind_speed : hint_range(0.2, 4.0) = 1.35;
uniform float sway_amount : hint_range(0.0, 0.35) = 0.09;
uniform float alpha_cut : hint_range(0.1, 0.9) = 0.45;
uniform float mobile_root_ao_strength : hint_range(0.0, 1.0) = 0.0;

varying float v_height_t;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_height_t = clamp(1.0 - UV.y, 0.0, 1.0);
	float phase = wp.x * 0.72 + wp.z * 0.48 + TIME * wind_speed;
	float gust = sin(phase) * 0.68 + sin(phase * 2.13 + wp.x * 0.35) * 0.32;
	VERTEX.x += gust * sway_amount * v_height_t * v_height_t;
	VERTEX.z += cos(phase * 0.85) * sway_amount * 0.35 * v_height_t * v_height_t;
}

void fragment() {
	vec4 tex = texture(grass_tex, UV);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	float mobile_contact_ao = mix(1.0, mix(0.32, 1.0, smoothstep(0.0, 0.40, v_height_t)), mobile_root_ao_strength);
	vec3 grad_col = mix(base_color.rgb, tip_color.rgb, pow(v_height_t, 1.05));
	ALBEDO = tex.rgb * grad_col * mobile_contact_ao;
	ROUGHNESS = 0.88;
	METALLIC = 0.0;
	BACKLIGHT = tip_color.rgb * 0.28 * v_height_t;
	NORMAL = vec3(0.0, 0.75, 0.66);
}
