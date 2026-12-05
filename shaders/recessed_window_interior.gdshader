shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Recessed architectural interior window shader:
// Replaces flat solid glowing orange/cyan quads with deep room depth, angled venetian blinds,
// interior shadow gradients, and subtle muted tungsten corner bounce.

uniform vec4 dark_room_color : source_color = vec4(0.028, 0.042, 0.062, 1.0);
uniform vec4 warm_glow_color : source_color = vec4(0.68, 0.43, 0.20, 1.0);
uniform float is_lit : hint_range(0.0, 1.0) = 0.0;
uniform float blind_amount : hint_range(0.0, 1.0) = 0.55;
uniform float room_seed = 0.0;
uniform float glow_energy : hint_range(0.0, 0.6) = 0.24;

void fragment() {
	vec2 uv = UV;
	// Upper venetian blinds / horizontal shade slats in top 48% of room view
	float blind_zone = 1.0 - smoothstep(0.42, 0.54, uv.y);
	float slat = step(0.42, fract(uv.y * 14.0));
	float blind_shadow = mix(1.0, mix(0.28, 0.72, slat), blind_zone * blind_amount);

	// Soft interior room vignette & furniture/shelf silhouette near floor
	float ceiling_shadow = smoothstep(0.05, 0.48, uv.y);
	float side_vignette = smoothstep(0.0, 0.16, uv.x) * smoothstep(1.0, 0.84, uv.x);
	float furn_sil = step(0.74, uv.y) * step(0.25, fract(uv.x * 2.2 + room_seed));

	vec3 col = dark_room_color.rgb * (0.75 + 0.35 * ceiling_shadow);
	vec3 emit = vec3(0.0);

	if (is_lit > 0.05) {
		float lamp_x = 0.32 + 0.36 * fract(room_seed * 0.618);
		vec2 d = (uv - vec2(lamp_x, 0.62)) * vec2(1.15, 1.45);
		float falloff = exp(-dot(d, d) * 3.4) * blind_shadow * side_vignette * (1.0 - furn_sil * 0.65);
		vec3 warm = warm_glow_color.rgb * falloff;
		col = mix(col, warm * 0.65, clamp(falloff * 0.9, 0.0, 1.0));
		emit = warm * glow_energy * is_lit;
	}

	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = 0.85;
	METALLIC = 0.05;
}
