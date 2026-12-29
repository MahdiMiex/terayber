shader_type canvas_item;

// Lightweight Fullscreen Neural Purge Glitch Post-Effect for SECTOR ZERO Beat 4 Climax.
// Escalating horizontal tear slices, RGB chromatic aberration split, high-frequency
// scanline & digital static interference, and collapsing vignette into pure black.

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float chroma_split : hint_range(0.0, 1.0) = 0.0;
uniform float tear_strength : hint_range(0.0, 1.0) = 0.0;
uniform float vignette_collapse : hint_range(0.0, 1.0) = 0.0;
uniform float blackout_mix : hint_range(0.0, 1.0) = 0.0;
uniform float glitch_time = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t_step = floor(glitch_time * 28.0);
	float t_fast = floor(glitch_time * 52.0);

	// 1. Escalating horizontal tear slices (coarse & fine bands)
	float band_coarse = floor(uv.y * 18.0);
	float band_fine = floor(uv.y * 64.0);
	float n_coarse = hash12(vec2(band_coarse, t_step));
	float n_fine = hash12(vec2(band_fine, t_fast + 7.1));

	float tear_mask_c = step(1.0 - tear_strength * 0.62, n_coarse);
	float tear_mask_f = step(1.0 - tear_strength * 0.42, n_fine);
	float dx_c = (hash12(vec2(band_coarse + 3.1, t_step)) - 0.5) * 0.14 * tear_strength * tear_mask_c;
	float dx_f = (hash12(vec2(band_fine + 9.7, t_fast)) - 0.5) * 0.065 * tear_strength * tear_mask_f;

	// Occasional vertical sync jitter at peak intensity
	float dy_jitter = (hash12(vec2(t_fast, 19.3)) - 0.5) * 0.014 * tear_strength * step(0.68, glitch_intensity);
	vec2 torn_uv = clamp(vec2(uv.x + dx_c + dx_f, uv.y + dy_jitter), vec2(0.001), vec2(0.999));

	// 2. RGB Chromatic Aberration Split (lateral + subtle radial prism separation)
	vec2 from_center = uv - vec2(0.5);
	float rad_d = length(from_center);
	float split_x = (0.004 + 0.032 * chroma_split) * (0.55 + rad_d * 0.90) + abs(dx_c) * 0.35;
	float split_y = 0.006 * chroma_split * from_center.y;

	float r = texture(SCREEN_TEXTURE, clamp(torn_uv + vec2(split_x, split_y), vec2(0.001), vec2(0.999))).r;
	float g = texture(SCREEN_TEXTURE, torn_uv).g;
	float b = texture(SCREEN_TEXTURE, clamp(torn_uv - vec2(split_x, split_y), vec2(0.001), vec2(0.999))).b;
	vec3 col = vec3(r, g, b);

	// 3. High-frequency CRT scanlines + digital interference static
	float scan = 0.5 + 0.5 * sin(uv.y * 540.0 + glitch_time * 42.0);
	float scan_darken = mix(1.0, 0.72 + 0.28 * scan, glitch_intensity * 0.85);
	col *= scan_darken;

	float grain = hash12(vec2(floor(uv.x * 320.0), floor(uv.y * 180.0)) + t_fast * 13.7);
	float static_spike = step(0.84 - glitch_intensity * 0.26, grain);
	vec3 glitch_tint = mix(vec3(0.24, 0.92, 1.0), vec3(1.0, 0.16, 0.30), step(0.52, n_coarse));
	col = mix(col, glitch_tint, tear_mask_c * glitch_intensity * 0.36);
	col += (grain - 0.45) * 0.28 * glitch_intensity + glitch_tint * static_spike * 0.22 * glitch_intensity;

	// Bright traveling neural-wipe horizontal interference bar
	float bar_y = fract(glitch_time * 1.85);
	float bar_mask = (1.0 - smoothstep(0.005, 0.038, abs(uv.y - bar_y))) * glitch_intensity;
	col = mix(col, vec3(0.82, 0.98, 1.0), bar_mask * 0.55);

	// 4. Collapsing tunnel vignette + hard snap to pure black
	vec2 vig_p = (uv - vec2(0.5)) * vec2(1.18, 1.0 + vignette_collapse * 1.45);
	float vig_r = length(vig_p);
	float open_radius = mix(1.05, 0.04, vignette_collapse);
	float vig = 1.0 - smoothstep(open_radius * 0.55, open_radius + 0.18, vig_r);
	col *= mix(1.0, vig, clamp(glitch_intensity * 0.45 + vignette_collapse * 0.95, 0.0, 1.0));

	// Hard snap to pure black as blackout_mix -> 1.0
	col = mix(col, vec3(0.002, 0.003, 0.006), blackout_mix);

	COLOR = vec4(col, clamp(max(glitch_intensity, max(vignette_collapse, blackout_mix)), 0.0, 1.0));
}
