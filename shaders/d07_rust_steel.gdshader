shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Fix Pass C — District 07 Industrial Corrugated Rust-Steel PBR Shader.
// Samples seamless 512x512 Albedo + Normal + Roughness PNG maps (d07_rusted_corrugated_*)
// via crisp world-aligned triplanar projection with macro weathering modulation, optional
// peeling diagonal hazard stripe bands, and high-contrast Blade Runner 2049 sun/teal response.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 base_iron_color : source_color = vec4(0.76, 0.78, 0.82, 1.0);
uniform vec4 rust_color : source_color = vec4(0.68, 0.34, 0.18, 1.0);
uniform vec4 dark_rust_color : source_color = vec4(0.32, 0.17, 0.11, 1.0);
uniform vec4 hazard_yellow : source_color = vec4(0.84, 0.58, 0.18, 1.0);
uniform float plate_scale : hint_range(0.1, 4.0) = 0.42;
uniform float rust_amount : hint_range(0.0, 1.0) = 0.44;
uniform float oil_streak_strength : hint_range(0.0, 1.0) = 0.45;
uniform float hazard_band_strength : hint_range(0.0, 1.0) = 0.0;
uniform float hazard_band_y : hint_range(0.0, 12.0) = 1.05;
uniform float hazard_band_half_h : hint_range(0.08, 1.2) = 0.26;
uniform float corrugation_strength : hint_range(0.0, 1.0) = 0.85;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.15;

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

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = abs(v_world_normal);
	vec2 tri_uv;
	if (wn.y >= wn.x && wn.y >= wn.z) {
		tri_uv = v_world_pos.xz;
	} else if (wn.x >= wn.z) {
		tri_uv = vec2(v_world_pos.z, -v_world_pos.y);
	} else {
		tri_uv = vec2(v_world_pos.x, -v_world_pos.y);
	}

	vec2 uv = tri_uv * plate_scale;
	vec3 tex_albedo = texture(albedo_tex, uv).rgb;
	vec3 tex_normal = texture(normal_tex, uv).rgb;
	float tex_rough = texture(rough_tex, uv).r;

	// Macro world-space grime & tonal variation to prevent large-wall tiling repetition
	float macro_n = value_noise(tri_uv * 0.22 + vec2(3.7, 8.1));
	float grime_n = value_noise(vec2(tri_uv.x * 0.65, tri_uv.y * 0.14) + vec2(11.2, 2.4));

	// Tint base PBR texture gently so each container / booth / girder retains its identity
	// while keeping the crafted corrugated ribs, rivets, paint chips & rust crisp!
	vec3 tint_scale = clamp(base_iron_color.rgb * 1.45 + vec3(0.24), vec3(0.52), vec3(1.28));
	vec3 col = tex_albedo * tint_scale * (0.90 + 0.20 * macro_n);

	// Extra oxidized rust bloom controlled by rust_amount uniform
	float rust_boost = smoothstep(0.62 - rust_amount * 0.34, 0.88 - rust_amount * 0.18, macro_n * 0.65 + grime_n * 0.35) * rust_amount * 0.42;
	vec3 extra_rust = mix(rust_color.rgb, dark_rust_color.rgb, grime_n * 0.65);
	col = mix(col, extra_rust * (0.78 + 0.44 * tex_albedo.r), rust_boost);

	// Optional peeling diagonal yellow-black industrial hazard stripe band
	float in_hazard_band = (1.0 - smoothstep(hazard_band_half_h * 0.80, hazard_band_half_h, abs(v_world_pos.y - hazard_band_y))) * hazard_band_strength;
	if (in_hazard_band > 0.01) {
		float diag = fract((tri_uv.x + tri_uv.y) * 2.1);
		float stripe_sel = step(0.48, diag);
		vec3 haz_col = mix(vec3(0.08, 0.075, 0.075), hazard_yellow.rgb, stripe_sel);
		float peel = smoothstep(0.30, 0.66, value_noise(tri_uv * 2.8 + vec2(7.3, 1.9))) * (1.0 - rust_boost * 0.7);
		col = mix(col, haz_col * (0.80 + 0.32 * tex_albedo.g), in_hazard_band * peel);
	}

	// Subtle vertical oil/smog streaks near top/bottom edges
	float oil_m = smoothstep(0.64, 0.88, grime_n) * oil_streak_strength * 0.28;
	col = mix(col, col * vec3(0.42, 0.40, 0.40), oil_m);

	// Derive metallic response from roughness map (bare steel gleams, oxidized rust is matte)
	float rough = clamp(tex_rough + rust_boost * 0.24 - oil_m * 0.25, 0.22, 0.96);
	float metal = clamp((1.0 - rough) * 1.15 - in_hazard_band * 0.55, 0.08, 0.82);

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.48;
	NORMAL_MAP = tex_normal;
	NORMAL_MAP_DEPTH = normal_depth * (0.65 + 0.35 * corrugation_strength);
}
