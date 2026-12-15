shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// District 07 Industrial Rust-Steel PBR Shader (Phase 11C):
// Weathered riveted iron plates, oxidized burnt-rust patches, vertical oil grime streaks,
// optional peeling diagonal yellow-black hazard stripes, and bright specular weld seams.

uniform vec4 base_iron_color : source_color = vec4(0.24, 0.23, 0.23, 1.0);
uniform vec4 rust_color : source_color = vec4(0.38, 0.24, 0.16, 1.0);
uniform vec4 dark_rust_color : source_color = vec4(0.22, 0.14, 0.10, 1.0);
uniform vec4 hazard_yellow : source_color = vec4(0.72, 0.50, 0.18, 1.0);
uniform float plate_scale : hint_range(0.2, 4.0) = 0.62;
uniform float rust_amount : hint_range(0.0, 1.0) = 0.44;
uniform float oil_streak_strength : hint_range(0.0, 1.0) = 0.48;
uniform float hazard_band_strength : hint_range(0.0, 1.0) = 0.0;
uniform float hazard_band_y : hint_range(0.0, 12.0) = 1.05;
uniform float hazard_band_half_h : hint_range(0.08, 1.2) = 0.26;
uniform float corrugation_strength : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(173.41, 419.27));
	p += dot(p, p + 37.91);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	for (int i = 0; i < 4; i++) {
		v += a * value_noise(p);
		p = p * 2.07 + vec2(13.1, 7.7);
		a *= 0.48;
	}
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = abs(v_world_normal);
	vec2 tri_uv;
	if (wn.y > 0.65) {
		tri_uv = v_world_pos.xz;
	} else if (wn.x > 0.65) {
		tri_uv = vec2(v_world_pos.z, v_world_pos.y);
	} else {
		tri_uv = vec2(v_world_pos.x, v_world_pos.y);
	}

	// Riveted iron plate grid
	vec2 grid = tri_uv * vec2(plate_scale, plate_scale * 1.15);
	vec2 cell_id = floor(grid);
	vec2 cell_uv = fract(grid);

	float ex = min(cell_uv.x, 1.0 - cell_uv.x);
	float ey = min(cell_uv.y, 1.0 - cell_uv.y);
	float edge_d = min(ex, ey);

	// Recessed plate seam + bright rough weld bead right along the seam edge
	float seam_groove = 1.0 - smoothstep(0.010, 0.024, edge_d);
	float weld_wobble = value_noise(tri_uv * 16.0) * 0.014;
	float weld_bead = smoothstep(0.016, 0.032, edge_d + weld_wobble) * (1.0 - smoothstep(0.034, 0.060, edge_d + weld_wobble));

	// Corner rivets (4 per plate + mid-edge studs)
	vec2 corner_uv = vec2(ex, ey);
	float d_r1 = length(corner_uv - vec2(0.068, 0.072));
	float d_r2 = length(corner_uv - vec2(0.128, 0.072));
	float d_riv = min(d_r1, d_r2);
	float rivet_head = 1.0 - smoothstep(0.010, 0.018, d_riv);
	float rivet_shadow = (1.0 - smoothstep(0.017, 0.030, d_riv)) * (1.0 - rivet_head);

	// Optional vertical corrugated sheet ribs
	float rib_wave = sin(tri_uv.x * 34.0) * 0.5 + 0.5;
	float rib_shade = mix(1.0, 0.78 + 0.34 * rib_wave, corrugation_strength);

	// Per-plate tonal variance & forged micro-grain
	float plate_var = (hash21(cell_id) - 0.5) * 0.14;
	float micro_grain = value_noise(tri_uv * 24.0) * 0.5 + value_noise(tri_uv * 64.0) * 0.5;

	// Oxidized rust patches concentrated near plate seams, lower edges, and fine multi-scale mottling
	float rust_noise = fbm(tri_uv * 1.45 + vec2(4.2, 9.1));
	float rust_detail = value_noise(tri_uv * 7.2);
	float seam_rust = (1.0 - smoothstep(0.02, 0.22, edge_d)) * 0.34;
	float base_rust_mask = smoothstep(0.74 - rust_amount * 0.44, 0.96 - rust_amount * 0.28, rust_noise * 0.68 + rust_detail * 0.32 + seam_rust) * 0.78;
	float deep_rust_mask = smoothstep(0.78 - rust_amount * 0.30, 0.98 - rust_amount * 0.20, rust_noise * 0.80 + seam_rust);

	// Vertical dark oil streaks dripping down from seams and rivets
	float oil_col_noise = value_noise(vec2(tri_uv.x * 5.8, tri_uv.y * 0.45));
	float oil_drip_fine = value_noise(vec2(tri_uv.x * 19.0, tri_uv.y * 1.15));
	float oil_mask = smoothstep(0.56, 0.84, oil_col_noise * 0.65 + oil_drip_fine * 0.35) * oil_streak_strength * (1.0 - smoothstep(0.0, 0.42, cell_uv.y) * 0.35);

	// Base forged iron color
	vec3 col = base_iron_color.rgb * (0.94 + plate_var + (micro_grain - 0.5) * 0.10) * rib_shade;

	// Optional peeling diagonal hazard stripe band
	float in_hazard_band = (1.0 - smoothstep(hazard_band_half_h * 0.82, hazard_band_half_h, abs(v_world_pos.y - hazard_band_y))) * hazard_band_strength;
	if (in_hazard_band > 0.01) {
		float diag = fract((tri_uv.x + tri_uv.y) * 2.1);
		float stripe_sel = step(0.48, diag);
		vec3 haz_col = mix(vec3(0.07, 0.06, 0.06), hazard_yellow.rgb, stripe_sel);
		float peel = smoothstep(0.32, 0.68, fbm(tri_uv * 3.6 + vec2(11.3, 2.7))) * (1.0 - base_rust_mask * 0.65);
		col = mix(col, haz_col * rib_shade, in_hazard_band * peel);
	}

	// Layer rust patches
	vec3 rust_mix = mix(rust_color.rgb, dark_rust_color.rgb, deep_rust_mask * 0.75) * (0.85 + 0.30 * rust_detail) * rib_shade;
	col = mix(col, rust_mix, base_rust_mask);

	// Weld seams (brighter metallic specular bead) & dark seam recess
	vec3 weld_col = mix(base_iron_color.rgb * 1.65 + vec3(0.12, 0.10, 0.08), rust_color.rgb * 1.25, base_rust_mask * 0.35);
	col = mix(col, weld_col, weld_bead * 0.72);
	col = mix(col, vec3(0.04, 0.035, 0.035), seam_groove * 0.88);

	// Rivet shading
	col = mix(col, vec3(0.05, 0.04, 0.04), rivet_shadow * 0.75);
	col = mix(col, base_iron_color.rgb * 1.42 + vec3(0.06, 0.05, 0.04), rivet_head * (1.0 - base_rust_mask * 0.55));

	// Oil grime streaks
	col = mix(col, vec3(0.045, 0.04, 0.038), clamp(oil_mask * 0.72, 0.0, 0.72));

	// PBR Roughness & Metallic: bare iron & weld seams gleam softly, rust is chalky matte, oil is slightly sheen-slick
	float rough = mix(0.50, 0.90, base_rust_mask);
	rough = mix(rough, 0.28, weld_bead * 0.75);
	rough = mix(rough, 0.34, clamp(oil_mask * 0.6, 0.0, 0.6));
	rough = clamp(rough + (micro_grain - 0.5) * 0.08, 0.20, 0.96);

	float metal = mix(0.68, 0.12, base_rust_mask);
	metal = mix(metal, 0.86, weld_bead * 0.7);
	metal = mix(metal, 0.15, clamp(in_hazard_band * 0.8, 0.0, 0.8));

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = clamp(metal, 0.05, 0.92);
	SPECULAR = 0.45;
}
