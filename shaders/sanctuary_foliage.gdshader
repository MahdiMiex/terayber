shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Visual Rescue Overhaul 1 — Twilight Pixel-PBR Sakura, Maple, Pine & Wisteria Foliage Shader.
// Preserves crisp nearest-neighbor blossom cards while letting deep blue-hour shadows and
// warm golden-lantern / low-sun rim light sculpt every canopy cluster in true 3D!

uniform bool use_texture = true;
uniform sampler2D foliage_tex : source_color, filter_nearest, repeat_disable;
uniform float alpha_cut : hint_range(0.1, 0.9) = 0.40;
uniform bool preserve_painted_colors = true;

uniform vec4 base_color : source_color = vec4(0.09, 0.28, 0.18, 1.0);
uniform vec4 tip_color : source_color = vec4(0.28, 0.54, 0.28, 1.0);
uniform vec4 blossom_tint : source_color = vec4(1.0, 0.78, 0.58, 1.0);
uniform float blossom_amount : hint_range(0.0, 1.0) = 0.20;

uniform float wind_speed : hint_range(0.2, 4.0) = 1.25;
uniform float sway_amount : hint_range(0.0, 0.35) = 0.085;
uniform float translucency : hint_range(0.0, 1.0) = 0.52;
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

	float phase = wp.x * 0.52 + wp.z * 0.38 + wp.y * 0.28 + TIME * wind_speed;
	float gust = sin(phase) * 0.62 + sin(phase * 1.85 + wp.x * 0.31) * 0.38;
	float weight = use_texture ? (0.28 + 0.72 * v_height_t) : (0.35 + 0.65 * v_height_t);

	VERTEX.x += gust * sway_amount * weight;
	VERTEX.z += cos(phase * 0.85) * sway_amount * 0.45 * weight;
	VERTEX.y += sin(phase * 1.30) * sway_amount * 0.16 * weight;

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

	float dapple = noise2d(v_world_pos.xz * 0.65 + vec2(v_world_pos.y * 0.45, 0.0));
	vec3 final_col;
	if (use_texture && preserve_painted_colors) {
		// Deepen under-canopy twilight indigo shadow while keeping warm golden upper rim catchlights!
		vec3 twilight_grad = mix(vec3(0.56, 0.60, 0.78), blossom_tint.rgb * 1.05, clamp(v_height_t * 0.74 + dapple * 0.22, 0.0, 0.94));
		final_col = tex_rgb * mix(vec3(0.84), twilight_grad, 0.46);
	} else {
		float leaf_grain = noise2d(v_world_pos.xy * 3.4 + v_world_pos.zy * 2.7);
		vec3 grad_col = mix(base_color.rgb, tip_color.rgb, clamp(v_height_t * 0.85 + dapple * 0.32, 0.0, 1.0));
		float blossom_mask = smoothstep(0.54, 0.84, dapple * 0.65 + leaf_grain * 0.35) * blossom_amount * (0.45 + 0.55 * v_height_t);
		final_col = mix(grad_col, blossom_tint.rgb, blossom_mask) * (0.82 + 0.22 * leaf_grain) * tex_rgb;
	}

	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = pow(clamp(1.0 - ndv, 0.0, 1.0), 2.4) * (0.28 + 0.72 * v_height_t);

	ALBEDO = final_col;
	ROUGHNESS = 0.74;
	METALLIC = 0.0;
	SPECULAR = 0.24;

	vec3 sss_col = mix(final_col, blossom_tint.rgb, 0.46);
	BACKLIGHT = sss_col * translucency * (0.38 + 0.62 * v_height_t);
	EMISSION = mix(final_col, blossom_tint.rgb, 0.55) * (warm_emissive * (0.35 + 0.65 * v_height_t) + rim * 0.09);
}
