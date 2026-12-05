shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Crisp nearest-neighbor 2.5D pixel-art palette swap shader.
// Detects the sprite's distinct color bands in sRGB + HSV tolerance space
// while preserving hand-drawn shading, skin, outlines, and alpha cutout shadows.

uniform sampler2D sprite_texture : source_color, filter_nearest;

uniform vec4 src_jacket_primary : source_color = vec4(1.000, 0.847, 0.000, 1.0);
uniform vec4 src_jacket_secondary : source_color = vec4(0.925, 0.471, 0.035, 1.0);
uniform vec4 src_hair_primary : source_color = vec4(0.773, 0.102, 0.918, 1.0);
uniform vec4 src_hair_secondary : source_color = vec4(0.576, 0.153, 0.561, 1.0);
uniform vec4 src_trim_primary : source_color = vec4(0.988, 0.988, 0.988, 1.0);
uniform vec4 src_trim_secondary : source_color = vec4(0.627, 0.588, 0.820, 1.0);
uniform vec4 src_glow_color : source_color = vec4(1.000, 0.133, 0.271, 1.0);

uniform vec4 jacket_primary : source_color = vec4(1.0, 0.847, 0.0, 1.0);
uniform vec4 jacket_secondary : source_color = vec4(0.925, 0.471, 0.035, 1.0);

uniform vec4 hair_primary : source_color = vec4(0.773, 0.102, 0.918, 1.0);
uniform vec4 hair_secondary : source_color = vec4(0.576, 0.153, 0.561, 1.0);

uniform vec4 trim_primary : source_color = vec4(0.988, 0.988, 0.988, 1.0);
uniform vec4 trim_secondary : source_color = vec4(0.627, 0.588, 0.820, 1.0);

uniform vec4 glow_color : source_color = vec4(0.306, 0.804, 0.769, 1.0);
uniform float band_tolerance : hint_range(0.01, 0.25) = 0.085;

uniform vec4 hit_flash_tint : source_color = vec4(1.0, 0.35, 0.35, 1.0);
uniform float hit_flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.81, 0.56, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.26;

vec3 linear_to_srgb(vec3 c) {
	vec3 lo = c * 12.92;
	vec3 hi = 1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055;
	return mix(lo, hi, step(vec3(0.0031308), c));
}

vec3 rgb_to_hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-6;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

bool match_band(vec3 srgb, vec3 hsv, vec3 target_srgb, float tol) {
	float rgb_dist = distance(srgb, target_srgb);
	if (rgb_dist <= tol) {
		return true;
	}
	vec3 target_hsv = rgb_to_hsv(target_srgb);
	float dh = min(abs(hsv.x - target_hsv.x), 1.0 - abs(hsv.x - target_hsv.x));
	if (target_hsv.y > 0.20 && hsv.y > 0.20) {
		return (dh < 0.045 && abs(hsv.y - target_hsv.y) < 0.14 && abs(hsv.z - target_hsv.z) < 0.14 && rgb_dist < tol * 1.45);
	}
	return false;
}

void fragment() {
	vec4 tex = texture(sprite_texture, UV);
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;

	vec3 srgb = linear_to_srgb(tex.rgb);
	vec3 hsv = rgb_to_hsv(srgb);

	vec3 final_albedo = tex.rgb;
	vec3 final_emission = vec3(0.0);

	// Detect source archetype color bands (Vex defaults or Arthur overrides)
	if (match_band(srgb, hsv, src_jacket_primary.rgb, band_tolerance)) {
		final_albedo = jacket_primary.rgb;
	} else if (match_band(srgb, hsv, src_jacket_secondary.rgb, band_tolerance)) {
		final_albedo = jacket_secondary.rgb;
	} else if (match_band(srgb, hsv, src_hair_primary.rgb, band_tolerance)) {
		final_albedo = hair_primary.rgb;
	} else if (match_band(srgb, hsv, src_hair_secondary.rgb, band_tolerance)) {
		final_albedo = hair_secondary.rgb;
	} else if (match_band(srgb, hsv, src_trim_primary.rgb, band_tolerance * 0.85)) {
		final_albedo = trim_primary.rgb;
	} else if (match_band(srgb, hsv, src_trim_secondary.rgb, band_tolerance)) {
		final_albedo = trim_secondary.rgb;
	} else if (match_band(srgb, hsv, src_glow_color.rgb, band_tolerance)) {
		final_albedo = glow_color.rgb;
		final_emission = glow_color.rgb * 0.45;
	}

	if (hit_flash_amount > 0.001) {
		final_albedo = mix(final_albedo, hit_flash_tint.rgb, hit_flash_amount);
		final_emission += hit_flash_tint.rgb * (hit_flash_amount * 1.2);
	}

	// Crisp 1-pixel warm silhouette rim-light on upper/edge sprite pixels so protagonist pops cleanly
	if (tex.a >= 0.5 && rim_strength > 0.01) {
		vec2 px_step = 1.0 / max(vec2(textureSize(sprite_texture, 0)), vec2(1.0));
		float alpha_up = texture(sprite_texture, UV - vec2(0.0, px_step.y)).a;
		float alpha_side = min(
			texture(sprite_texture, UV - vec2(px_step.x, 0.0)).a,
			texture(sprite_texture, UV + vec2(px_step.x, 0.0)).a
		);
		float edge_rim = step(alpha_up, 0.45) * 0.85 + step(alpha_side, 0.45) * 0.35;
		edge_rim = clamp(edge_rim, 0.0, 1.0);
		final_albedo = mix(final_albedo, rim_color.rgb, edge_rim * rim_strength);
		final_emission += rim_color.rgb * (edge_rim * rim_strength * 0.42);
	}

	ALBEDO = final_albedo;
	EMISSION = final_emission;
	ROUGHNESS = 0.78;
	METALLIC = 0.05;
}
