shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Crisp nearest-neighbor 2.5D pixel-art palette swap & controlled lighting shader.
// Preserves crisp pixel edges (TEXTURE_FILTER_NEAREST) and applies controlled local light tinting
// with capped diffuse irradiance, SPECULAR = 0.0, and subtle ambient fill so characters NEVER blow out.

uniform sampler2D sprite_texture : source_color, filter_nearest;

uniform float enable_palette_swap : hint_range(0.0, 1.0) = 1.0;
uniform float saturation_mult : hint_range(0.3, 1.2) = 0.85;
uniform vec4 modulate_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

uniform vec4 src_jacket_primary : source_color = vec4(1.000, 0.847, 0.000, 1.0);
uniform vec4 src_jacket_secondary : source_color = vec4(0.925, 0.471, 0.035, 1.0);
uniform vec4 src_hair_primary : source_color = vec4(0.773, 0.102, 0.918, 1.0);
uniform vec4 src_hair_secondary : source_color = vec4(0.576, 0.153, 0.561, 1.0);
uniform vec4 src_trim_primary : source_color = vec4(0.988, 0.988, 0.988, 1.0);
uniform vec4 src_trim_secondary : source_color = vec4(0.627, 0.588, 0.820, 1.0);
uniform vec4 src_glow_color : source_color = vec4(1.000, 0.133, 0.271, 1.0);

uniform vec4 jacket_primary : source_color = vec4(0.290, 0.325, 0.263, 1.0);   // #4a5343
uniform vec4 jacket_secondary : source_color = vec4(0.173, 0.196, 0.153, 1.0); // #2c3227
uniform vec4 hair_primary : source_color = vec4(0.286, 0.275, 0.302, 1.0);     // #49464d
uniform vec4 hair_secondary : source_color = vec4(0.176, 0.169, 0.188, 1.0);   // #2d2b30
uniform vec4 trim_primary : source_color = vec4(0.361, 0.267, 0.204, 1.0);     // #5c4434
uniform vec4 trim_secondary : source_color = vec4(0.212, 0.149, 0.110, 1.0);   // #36261c
uniform vec4 glow_color : source_color = vec4(0.306, 0.804, 0.769, 1.0);
uniform float band_tolerance : hint_range(0.01, 0.25) = 0.085;

uniform vec4 hit_flash_tint : source_color = vec4(1.0, 0.35, 0.35, 1.0);
uniform float hit_flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.84, 0.62, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.18;
uniform float wrap_backlight : hint_range(0.0, 1.0) = 0.45;
uniform float diffuse_response : hint_range(0.1, 1.2) = 0.65;
uniform float ambient_floor : hint_range(0.0, 0.8) = 0.38;
uniform float max_irradiance : hint_range(0.4, 1.5) = 0.92;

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
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

bool match_band(vec3 srgb, vec3 hsv, vec3 target_srgb, float tol) {
	float dist = length(srgb - target_srgb);
	if (dist <= tol) {
		return true;
	}
	vec3 t_hsv = rgb_to_hsv(target_srgb);
	float dh = min(abs(hsv.x - t_hsv.x), 1.0 - abs(hsv.x - t_hsv.x));
	return (t_hsv.y > 0.24 && hsv.y > 0.24 && dh < 0.065 && dist < tol * 2.2);
}

void fragment() {
	vec4 tex = texture(sprite_texture, UV);
	ALPHA = tex.a * modulate_tint.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;

	vec3 final_albedo = tex.rgb;
	vec3 final_emission = vec3(0.0);

	if (enable_palette_swap > 0.5) {
		// Compare in matching sRGB space (source_color uniforms are Linear when entering fragment)
		vec3 srgb = linear_to_srgb(tex.rgb);
		vec3 hsv = rgb_to_hsv(srgb);
		vec3 s_jp = linear_to_srgb(src_jacket_primary.rgb);
		vec3 s_js = linear_to_srgb(src_jacket_secondary.rgb);
		vec3 s_hp = linear_to_srgb(src_hair_primary.rgb);
		vec3 s_hs = linear_to_srgb(src_hair_secondary.rgb);
		vec3 s_tp = linear_to_srgb(src_trim_primary.rgb);
		vec3 s_ts = linear_to_srgb(src_trim_secondary.rgb);
		vec3 s_gw = linear_to_srgb(src_glow_color.rgb);

		if (match_band(srgb, hsv, s_jp, band_tolerance)) {
			final_albedo = jacket_primary.rgb;
		} else if (match_band(srgb, hsv, s_js, band_tolerance)) {
			final_albedo = jacket_secondary.rgb;
		} else if (match_band(srgb, hsv, s_hp, band_tolerance)) {
			final_albedo = hair_primary.rgb;
		} else if (match_band(srgb, hsv, s_hs, band_tolerance)) {
			final_albedo = hair_secondary.rgb;
		} else if (match_band(srgb, hsv, s_tp, band_tolerance * 0.85)) {
			final_albedo = trim_primary.rgb;
		} else if (match_band(srgb, hsv, s_ts, band_tolerance)) {
			final_albedo = trim_secondary.rgb;
		} else if (match_band(srgb, hsv, s_gw, band_tolerance)) {
			final_albedo = glow_color.rgb;
			final_emission = glow_color.rgb * 0.28;
		}
	}

	float luma = dot(final_albedo, vec3(0.2126, 0.7152, 0.0722));
	final_albedo = mix(vec3(luma), final_albedo, saturation_mult) * modulate_tint.rgb;

	if (hit_flash_amount > 0.001) {
		float flash_mix = clamp(hit_flash_amount, 0.0, 0.42);
		vec3 flash_color = clamp(hit_flash_tint.rgb, vec3(0.0), vec3(0.82, 0.52, 0.52));
		final_albedo = mix(final_albedo, flash_color, flash_mix);
		final_emission += flash_color * (flash_mix * 0.45);
	}

	// Subtle ambient shadow floor (~0.38 perceptual fill -> ~0.145 linear) keeps dark silhouettes readable without glowing
	final_emission += final_albedo * (ambient_floor * 0.38);

	ALBEDO = final_albedo;
	EMISSION = final_emission;
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

void light() {
	// Controlled diffuse lighting: soft local warm/cool tinting capped below blow-out threshold
	float ndotl_front = max(dot(NORMAL, LIGHT), 0.0);
	float ndotl_back = max(dot(-NORMAL, LIGHT), 0.0) * wrap_backlight;
	float lit = clamp(ndotl_front + ndotl_back, 0.0, 1.0);
	vec3 contrib = ALBEDO * LIGHT_COLOR * ATTENUATION * lit * diffuse_response;
	vec3 ceiling = max(ALBEDO * max_irradiance, vec3(0.035));
	DIFFUSE_LIGHT = min(DIFFUSE_LIGHT + contrib, ceiling);
	SPECULAR_LIGHT = vec3(0.0);
}
