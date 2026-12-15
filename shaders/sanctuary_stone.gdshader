shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Moss-dappled pale limestone/marble ruin shader with carved glowing cyan-gold
// geometric inlay runes for Verdant Sanctuary (Phase 8).

uniform vec4 limestone_color : source_color = vec4(0.84, 0.82, 0.74, 1.0);
uniform vec4 weathered_color : source_color = vec4(0.60, 0.59, 0.52, 1.0);
uniform vec4 moss_color : source_color = vec4(0.24, 0.50, 0.26, 1.0);
uniform vec4 rune_cyan_color : source_color = vec4(0.32, 0.92, 0.86, 1.0);
uniform vec4 rune_gold_color : source_color = vec4(0.98, 0.84, 0.44, 1.0);

uniform float moss_amount : hint_range(0.0, 1.0) = 0.48;
uniform float rune_intensity : hint_range(0.0, 2.0) = 0.55;
uniform float rune_scale : hint_range(0.2, 4.0) = 1.05;
uniform float block_scale : hint_range(0.2, 4.0) = 0.85;
uniform float mortar_strength : hint_range(0.0, 1.0) = 0.65;

varying vec3 v_world_pos;
varying vec3 v_world_norm;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise2d(p);
		p = p * 2.07 + vec2(19.3, 7.1);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Triplanar-style projected coordinates to avoid stretching on arches/pillars/flagstones
	vec3 an = abs(v_world_norm);
	vec2 proj_uv = v_world_pos.xy;
	if (an.y > an.x && an.y > an.z) {
		proj_uv = v_world_pos.xz;
	} else if (an.x > an.z) {
		proj_uv = v_world_pos.zy;
	}

	float grain = fbm(proj_uv * 1.45 * block_scale);
	float fine = noise2d(proj_uv * 7.5 * block_scale);

	// Subtle carved limestone ashlar block seams
	vec2 block_uv = proj_uv * 0.72 * block_scale;
	block_uv.x += floor(block_uv.y) * 0.37;
	vec2 seam = abs(fract(block_uv) - 0.5);
	float mortar = smoothstep(0.455, 0.495, max(seam.x, seam.y));

	vec3 stone_col = mix(weathered_color.rgb, limestone_color.rgb, clamp(grain * 0.85 + fine * 0.25, 0.0, 1.0));
	stone_col = mix(stone_col, weathered_color.rgb * 0.64, mortar * mortar_strength);

	// Organic moss dappling concentrated on top-facing surfaces and mortar crevices
	float moss_noise = fbm(v_world_pos.xz * 0.85 + vec2(v_world_pos.y * 0.42, 3.1));
	float top_bias = clamp(v_world_norm.y * 0.85 + 0.25, 0.0, 1.0);
	float moss_mask = smoothstep(1.0 - moss_amount * 0.92, 1.0 - moss_amount * 0.22, moss_noise * 0.72 + top_bias * 0.38 + mortar * 0.22);
	moss_mask *= step(0.01, moss_amount);

	vec3 final_albedo = mix(stone_col, moss_color.rgb * (0.85 + 0.3 * fine), moss_mask * 0.88);

	// Subtle geometric carved cyan-gold inlay runes
	float rune_mask = 0.0;
	if (rune_intensity > 0.005) {
		vec2 ruv = proj_uv * rune_scale;
		vec2 cell = fract(ruv * 0.55) - 0.5;
		float diamond = abs(abs(cell.x) + abs(cell.y) - 0.28);
		float ring = abs(length(cell) - 0.16);
		float bar = abs(cell.y) * step(abs(cell.x), 0.36);
		float line_d = min(diamond, min(ring, bar + 0.06));
		float carve = 1.0 - smoothstep(0.012, 0.032, line_d);
		float cluster = smoothstep(0.46, 0.68, noise2d(floor(ruv * 0.55) * 3.17));
		rune_mask = carve * cluster * (1.0 - moss_mask * 0.82);
	}

	float pulse = 0.76 + 0.24 * sin(TIME * 1.85 + v_world_pos.x * 0.35 + v_world_pos.y * 0.45);
	vec3 rune_col = mix(rune_cyan_color.rgb, rune_gold_color.rgb, 0.5 + 0.5 * sin(v_world_pos.x * 0.45 + v_world_pos.y * 0.6 + TIME * 0.7));

	ALBEDO = mix(final_albedo, rune_col * 0.9, rune_mask * 0.45);
	ROUGHNESS = mix(0.76, 0.90, moss_mask) - rune_mask * 0.35;
	METALLIC = rune_mask * 0.25;
	SPECULAR = 0.35;
	EMISSION = rune_col * rune_mask * rune_intensity * pulse;
}
