shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

// Port Sector 07 — 3-Layer Atmospheric Parallax Coastal Metropolis Shader.
// Samples high-resolution RGBA transparent skyline panoramas (skyline_front/mid/far.png)
// with crisp anti-halo edge blending (eliminating white/grey mipmap fringing along rooftops),
// smooth depth-tuned 10:00 AM coastal sky-blue atmospheric haze, soft sea-mist grounding at the
// waterline base, and gentle outer-wing horizontal feathering so skyline bands melt seamlessly
// into the open ocean horizon with zero harsh vertical cuts!

uniform sampler2D skyline_tex : source_color, filter_linear_mipmap, repeat_disable;

uniform vec3 haze_color : source_color = vec3(0.68, 0.84, 0.96);
uniform vec3 sun_tint : source_color = vec3(1.03, 1.01, 0.98);
uniform float haze_amount : hint_range(0.0, 0.95) = 0.25;
uniform float brightness : hint_range(0.5, 1.6) = 1.08;
uniform float contrast : hint_range(0.7, 1.4) = 1.06;
uniform float base_mist_strength : hint_range(0.0, 0.6) = 0.14;
uniform float flip_x : hint_range(0.0, 1.0) = 0.0;
uniform float edge_fade_left : hint_range(0.0, 0.35) = 0.06;
uniform float edge_fade_right : hint_range(0.0, 0.35) = 0.06;
uniform float layer_opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = UV;
	if (flip_x > 0.5) {
		uv.x = 1.0 - uv.x;
	}

	vec4 tex = texture(skyline_tex, uv);

	// Crisp anti-halo edge alpha remapping: cuts pale semi-transparent mipmap bleed along roofs
	// while preserving clean anti-aliased skyscraper spires & antennas!
	float alpha_clean = smoothstep(0.36, 0.78, tex.a);
	if (alpha_clean < 0.015) {
		discard;
	}

	// Subtle de-fringe on boundary pixels where transparent background RGB can brighten roof edges
	float edge_band = (1.0 - smoothstep(0.70, 0.96, tex.a));
	vec3 raw_rgb = tex.rgb;
	// Gently suppress pale halo luminance along the 1px roofline silhouette
	vec3 dehalo_rgb = mix(raw_rgb, raw_rgb * 0.82, edge_band * 0.55);

	// Harmonize photo exposure & warmth with our bright 10:00 AM coastal ACES Filmic lighting
	vec3 lit_rgb = ((dehalo_rgb - 0.5) * contrast + 0.5) * brightness * sun_tint;
	lit_rgb = clamp(lit_rgb, vec3(0.0), vec3(1.18));

	// Subtle cool sky-blue lift in deep shadows so dark glass facades never crush to flat black
	float lum = dot(lit_rgb, vec3(0.299, 0.587, 0.114));
	lit_rgb += haze_color * (1.0 - clamp(lum * 1.4, 0.0, 1.0)) * 0.06;

	// Soft waterline sea-mist veil hugging the bottom 10% of the backdrop so seawalls melt into water
	float base_mist = smoothstep(0.88, 1.0, UV.y) * base_mist_strength;
	// Clean depth-tuned coastal blue atmospheric haze (fog_disabled prevents double-fog washout!)
	float total_haze = clamp(haze_amount + base_mist * (1.0 - haze_amount * 0.60), 0.0, 0.88);
	vec3 final_col = mix(lit_rgb, haze_color, total_haze);

	// Gentle horizontal alpha feathering ONLY on extreme far-left / far-right outer wings
	float wing_l = (edge_fade_left > 0.001) ? smoothstep(0.0, edge_fade_left, UV.x) : 1.0;
	float wing_r = (edge_fade_right > 0.001) ? smoothstep(0.0, edge_fade_right, 1.0 - UV.x) : 1.0;

	ALBEDO = final_col;
	ALPHA = alpha_clean * wing_l * wing_r * layer_opacity;
}
