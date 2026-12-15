shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Lush sunlit emerald & golden-blossom foliage shader for Verdant Sanctuary (Phase 8).
// Supports both textured alpha-cut tufts/cards and procedural canopy/vine meshes,
// with gentle breeze sway and warm subsurface sunlit translucency.

uniform bool use_texture = false;
uniform sampler2D foliage_tex : source_color, filter_nearest, repeat_disable;
uniform float alpha_cut : hint_range(0.1, 0.9) = 0.42;

uniform vec4 base_color : source_color = vec4(0.13, 0.42, 0.24, 1.0);
uniform vec4 tip_color : source_color = vec4(0.42, 0.76, 0.36, 1.0);
uniform vec4 blossom_tint : source_color = vec4(0.98, 0.84, 0.56, 1.0);
uniform float blossom_amount : hint_range(0.0, 1.0) = 0.18;

uniform float wind_speed : hint_range(0.2, 4.0) = 1.25;
uniform float sway_amount : hint_range(0.0, 0.35) = 0.085;
uniform float translucency : hint_range(0.0, 1.0) = 0.42;
uniform float warm_emissive : hint_range(0.0, 0.5) = 0.04;

varying float v_height_t;
varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_height_t = use_texture ? clamp(1.0 - UV.y, 0.0, 1.0) : clamp(VERTEX.y * 0.5 + 0.5, 0.0, 1.0);

	float phase = wp.x * 0.55 + wp.z * 0.42 + wp.y * 0.25 + TIME * wind_speed;
	float gust = sin(phase) * 0.65 + sin(phase * 1.9 + wp.x * 0.28) * 0.35;
	float weight = use_texture ? (v_height_t * v_height_t) : (0.35 + 0.65 * v_height_t);

	VERTEX.x += gust * sway_amount * weight;
	VERTEX.z += cos(phase * 0.82) * sway_amount * 0.42 * weight;
	VERTEX.y += sin(phase * 1.35) * sway_amount * 0.14 * weight;

	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 tex_rgb = vec3(1.0);
	if (use_texture) {
		vec4 tex = texture(foliage_tex, UV);
		if (tex.a < alpha_cut) {
			discard;
		}
		tex_rgb = tex.rgb;
	}

	float dapple = noise2d(v_world_pos.xz * 0.85 + vec2(v_world_pos.y * 0.5, 0.0));
	float leaf_grain = noise2d(v_world_pos.xy * 3.4 + v_world_pos.zy * 2.7);
	vec3 grad_col = mix(base_color.rgb, tip_color.rgb, clamp(v_height_t * 0.85 + dapple * 0.32, 0.0, 1.0));

	// Golden/blossom sunlit clusters dappled across canopy crown
	float blossom_mask = smoothstep(0.54, 0.84, dapple * 0.65 + leaf_grain * 0.35) * blossom_amount * (0.45 + 0.55 * v_height_t);
	vec3 final_col = mix(grad_col, blossom_tint.rgb, blossom_mask);
	final_col *= (0.90 + 0.18 * leaf_grain) * tex_rgb;

	ALBEDO = final_col;
	ROUGHNESS = 0.76 - 0.12 * blossom_mask;
	METALLIC = 0.0;
	SPECULAR = 0.24;

	// Warm sunlit subsurface leaf translucency
	vec3 sss_col = mix(tip_color.rgb, blossom_tint.rgb, 0.38);
	BACKLIGHT = sss_col * translucency * (0.45 + 0.55 * v_height_t);
	EMISSION = mix(tip_color.rgb, blossom_tint.rgb, blossom_mask) * warm_emissive * (0.5 + 0.5 * v_height_t);
}
