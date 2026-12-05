shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Lightweight vertex-wind sway shader for Outskirts tall grass tufts & foreground weeds.
uniform vec4 base_color : source_color = vec4(0.18, 0.21, 0.11, 1.0);
uniform vec4 tip_color : source_color = vec4(0.46, 0.39, 0.18, 1.0);
uniform float wind_speed : hint_range(0.2, 4.0) = 1.45;
uniform float sway_amount : hint_range(0.0, 0.35) = 0.11;
uniform float alpha_cut : hint_range(0.1, 0.9) = 0.45;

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
	// Tapered grass-blade cluster silhouette using UV so simple quads look organic
	float x_centered = abs(UV.x - 0.5) * 2.0;
	float blade_a = 1.0 - smoothstep(0.06, 0.28 * (1.0 - v_height_t * 0.78), abs(UV.x - 0.26));
	float blade_b = 1.0 - smoothstep(0.06, 0.32 * (1.0 - v_height_t * 0.82), abs(UV.x - 0.50));
	float blade_c = 1.0 - smoothstep(0.06, 0.26 * (1.0 - v_height_t * 0.76), abs(UV.x - 0.74));
	float mask = max(blade_a, max(blade_b, blade_c)) * smoothstep(0.0, 0.08, v_height_t);
	if (mask < alpha_cut) {
		discard;
	}
	ALBEDO = mix(base_color.rgb, tip_color.rgb, pow(v_height_t, 1.15));
	ROUGHNESS = 0.86;
	METALLIC = 0.0;
	NORMAL = vec3(0.0, 0.85, 0.52);
}
