shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Carved mossy Japanese granite flagstones, cobblestone promenade tiles,
// shrine retaining walls & optional sacred golden inlay shader for Cloudhaven Sanctuary (Phase 8B).

uniform vec4 limestone_color : source_color = vec4(0.76, 0.73, 0.66, 1.0);
uniform vec4 weathered_color : source_color = vec4(0.45, 0.43, 0.39, 1.0);
uniform vec4 moss_color : source_color = vec4(0.22, 0.46, 0.25, 1.0);
uniform vec4 rune_cyan_color : source_color = vec4(0.32, 0.90, 0.85, 1.0);
uniform vec4 rune_gold_color : source_color = vec4(0.98, 0.82, 0.42, 1.0);

uniform float moss_amount : hint_range(0.0, 1.0) = 0.32;
uniform float rune_intensity : hint_range(0.0, 2.0) = 0.0;
uniform float rune_scale : hint_range(0.2, 4.0) = 1.05;
uniform float block_scale : hint_range(0.2, 5.0) = 1.15;
uniform float mortar_strength : hint_range(0.0, 1.0) = 0.75;
uniform float wet_sheen : hint_range(0.0, 1.0) = 0.16;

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
	vec3 an = abs(v_world_norm);
	vec2 proj_uv = v_world_pos.xy;
	if (an.y > an.x && an.y > an.z) {
		proj_uv = v_world_pos.xz;
	} else if (an.x > an.z) {
		proj_uv = v_world_pos.zy;
	}

	float grain = fbm(proj_uv * 1.65 * block_scale);
	float fine = noise2d(proj_uv * 8.5 * block_scale);

	// Staggered carved Japanese granite flagstone / Ishigaki masonry blocks
	vec2 block_uv = proj_uv * 0.78 * block_scale;
	float row_id = floor(block_uv.y);
	block_uv.x += mod(row_id, 2.0) * 0.45 + hash21(vec2(row_id, 1.3)) * 0.18;
	vec2 cell_id = floor(block_uv);
	float block_tone = hash21(cell_id) * 0.22 - 0.11;

	vec2 seam = abs(fract(block_uv) - 0.5);
	float mortar = smoothstep(0.445, 0.492, max(seam.x, seam.y));
	float bevel = 1.0 - smoothstep(0.40, 0.455, max(seam.x, seam.y));

	vec3 stone_col = mix(weathered_color.rgb, limestone_color.rgb, clamp(grain * 0.78 + fine * 0.22 + block_tone, 0.0, 1.0));
	stone_col *= (0.94 + 0.08 * bevel);
	stone_col = mix(stone_col, weathered_color.rgb * 0.54, mortar * mortar_strength);

	// Organic moss nestled in stone crevices & top ledges
	float moss_noise = fbm(v_world_pos.xz * 0.85 + vec2(v_world_pos.y * 0.42, 3.1));
	float top_bias = clamp(v_world_norm.y * 0.82 + 0.22, 0.0, 1.0);
	float moss_mask = smoothstep(1.0 - moss_amount * 0.90, 1.0 - moss_amount * 0.18, moss_noise * 0.68 + top_bias * 0.34 + mortar * 0.36);
	moss_mask *= step(0.01, moss_amount);

	vec3 final_albedo = mix(stone_col, moss_color.rgb * (0.85 + 0.30 * fine), moss_mask * 0.86);

	// Optional sacred shrine inlay pattern (only when rune_intensity > 0)
	float rune_mask = 0.0;
	if (rune_intensity > 0.005) {
		vec2 ruv = proj_uv * rune_scale;
		vec2 cell = fract(ruv * 0.55) - 0.5;
		float diamond = abs(abs(cell.x) + abs(cell.y) - 0.28);
		float ring = abs(length(cell) - 0.16);
		float line_d = min(diamond, ring);
		float carve = 1.0 - smoothstep(0.012, 0.032, line_d);
		float cluster = smoothstep(0.46, 0.68, noise2d(floor(ruv * 0.55) * 3.17));
		rune_mask = carve * cluster * (1.0 - moss_mask * 0.82);
	}

	float pulse = 0.78 + 0.22 * sin(TIME * 1.7 + v_world_pos.x * 0.35 + v_world_pos.y * 0.45);
	vec3 rune_col = mix(rune_gold_color.rgb, rune_cyan_color.rgb, 0.35 + 0.35 * sin(v_world_pos.x * 0.4 + TIME * 0.6));

	ALBEDO = mix(final_albedo, rune_col * 0.9, rune_mask * 0.45);
	ROUGHNESS = clamp(mix(0.74 - wet_sheen * 0.22, 0.90, moss_mask) + mortar * 0.12 - rune_mask * 0.32, 0.25, 0.95);
	METALLIC = rune_mask * 0.22;
	SPECULAR = 0.36 + wet_sheen * 0.16;
	EMISSION = rune_col * rune_mask * rune_intensity * pulse;

	// Crisp granite block normal relief
	float h_val = bevel * 0.35 + grain * 0.25 - mortar * 0.6;
	NORMAL_MAP = normalize(vec3(-dFdx(h_val) * 3.5, -dFdy(h_val) * 3.5, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.52;
}
