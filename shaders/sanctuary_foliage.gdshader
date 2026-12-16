shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Painterly pixel-PBR Sakura, Maple, Pine & Wisteria foliage shader for
// Cloudhaven Sanctuary (Phase 8B). Designed for multi-layered crossed
// alpha-cutout blossom & leaf cluster cards with crisp filter_nearest sampling,
// gentle wind flutter, and warm golden-hour backlit translucency.

uniform bool use_texture = true;
uniform sampler2D foliage_tex : source_color, filter_nearest, repeat_disable;
uniform float alpha_cut : hint_range(0.1, 0.9) = 0.40;
uniform bool preserve_painted_colors = true;

uniform vec4 base_color : source_color = vec4(0.13, 0.42, 0.24, 1.0);
uniform vec4 tip_color : source_color = vec4(0.42, 0.76, 0.36, 1.0);
uniform vec4 blossom_tint : source_color = vec4(1.0, 0.88, 0.78, 1.0);
uniform float blossom_amount : hint_range(0.0, 1.0) = 0.20;

uniform float wind_speed : hint_range(0.2, 4.0) = 1.25;
uniform float sway_amount : hint_range(0.0, 0.35) = 0.085;
uniform float translucency : hint_range(0.0, 1.0) = 0.56;
uniform float warm_emissive : hint_range(0.0, 0.5) = 0.05;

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
		// Preserve our crisp painted pixel-art Sakura/Maple/Pine card shading & add luminous Ghibli sunlit canopy lift
		vec3 sun_lift = mix(vec3(0.92, 0.96, 1.02), blossom_tint.rgb, clamp(v_height_t * 0.62 + dapple * 0.25, 0.0, 0.90));
		final_col = tex_rgb * mix(vec3(1.0), sun_lift, 0.28);
	} else {
		float leaf_grain = noise2d(v_world_pos.xy * 3.4 + v_world_pos.zy * 2.7);
		vec3 grad_col = mix(base_color.rgb, tip_color.rgb, clamp(v_height_t * 0.85 + dapple * 0.32, 0.0, 1.0));
		float blossom_mask = smoothstep(0.54, 0.84, dapple * 0.65 + leaf_grain * 0.35) * blossom_amount * (0.45 + 0.55 * v_height_t);
		final_col = mix(grad_col, blossom_tint.rgb, blossom_mask) * (0.90 + 0.18 * leaf_grain) * tex_rgb;
	}

	// Warm golden-hour fresnel rim highlight along sunlit petal edges
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = pow(clamp(1.0 - ndv, 0.0, 1.0), 2.2) * (0.35 + 0.65 * v_height_t);

	ALBEDO = final_col;
	ROUGHNESS = 0.72;
	METALLIC = 0.0;
	SPECULAR = 0.22;

	// Warm sunlit subsurface leaf translucency + golden rim backlight
	vec3 sss_col = mix(final_col, blossom_tint.rgb, 0.42);
	BACKLIGHT = sss_col * translucency * (0.50 + 0.50 * v_height_t);
	EMISSION = mix(final_col, blossom_tint.rgb, 0.45) * (warm_emissive * (0.5 + 0.5 * v_height_t) + rim * 0.12);
}
