shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Fix Pass B — Real Painterly Tileable Japanese Ishigaki Stonework & Kyoto Flagstone PBR Shader.
// Samples seamless 512x512 Albedo + Normal + Roughness PNG maps via clean world-aligned triplanar
// projection with crisp Studio Ghibli / Makoto Shinkai anime sunlight & sky-blue shadow harmony.
// Completely eliminates the old procedural diamond/ring oval-eye artifacts!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 limestone_color : source_color = vec4(1.0, 0.99, 0.96, 1.0);
uniform vec4 weathered_color : source_color = vec4(0.62, 0.68, 0.76, 1.0);
uniform vec4 moss_color : source_color = vec4(0.24, 0.56, 0.30, 1.0);
uniform float moss_amount : hint_range(0.0, 1.0) = 0.18;
uniform float block_scale : hint_range(0.1, 4.0) = 0.32;
uniform float wet_sheen : hint_range(0.0, 1.0) = 0.18;
uniform float normal_depth : hint_range(0.0, 2.0) = 0.85;
uniform float shrine_gold_sheen : hint_range(0.0, 1.0) = 0.0;
// Legacy compatibility uniform (kept inert — ZERO procedural oval/eye artifacts!)
uniform float rune_intensity : hint_range(0.0, 2.0) = 0.0;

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

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(v_world_norm);
	vec2 proj_uv;
	if (an.y >= an.x && an.y >= an.z) {
		proj_uv = v_world_pos.xz;
	} else if (an.x >= an.z) {
		proj_uv = vec2(v_world_pos.z, -v_world_pos.y);
	} else {
		proj_uv = vec2(v_world_pos.x, -v_world_pos.y);
	}

	vec2 uv = proj_uv * block_scale;
	vec3 tex_albedo = texture(albedo_tex, uv).rgb;
	vec3 tex_normal = texture(normal_tex, uv).rgb;
	float tex_rough = texture(rough_tex, uv).r;

	// Subtle macro anime brushstroke color modulation to break up any long-range repetition
	float macro_n = noise2d(v_world_pos.xz * 0.14 + vec2(v_world_pos.y * 0.11, 1.7));
	vec3 stone_col = tex_albedo * limestone_color.rgb * (0.94 + 0.12 * macro_n);

	// Gentle sunlit warm lift on horizontal top surfaces + cool anime sky tint on vertical walls
	float top_f = clamp(v_world_norm.y, 0.0, 1.0);
	stone_col = mix(stone_col * mix(vec3(1.0), weathered_color.rgb * 1.38, 0.22), stone_col * vec3(1.04, 1.03, 0.99), top_f);

	// Optional subtle sunlit temple warmth for sacred shrine plinths & stair accents
	if (shrine_gold_sheen > 0.01) {
		stone_col = mix(stone_col, stone_col * vec3(1.08, 1.04, 0.94), shrine_gold_sheen * 0.55);
	}

	// Selective soft moss patina along horizontal ledges & cliff shoulders
	float moss_n = noise2d(v_world_pos.xz * 0.48 + vec2(v_world_pos.y * 0.32, 5.2));
	float moss_m = smoothstep(0.76 - moss_amount * 0.42, 0.90, moss_n + top_f * 0.22) * moss_amount;
	stone_col = mix(stone_col, moss_color.rgb * (0.86 + 0.24 * macro_n), moss_m * 0.65);

	// Gentle rain-washed sunlight sheen on top flagstone centers
	float damp_m = smoothstep(0.55, 0.85, macro_n) * top_f * wet_sheen;

	ALBEDO = stone_col;
	ROUGHNESS = clamp(tex_rough - damp_m * 0.28 + moss_m * 0.15, 0.22, 0.95);
	METALLIC = shrine_gold_sheen * 0.06;
	SPECULAR = 0.40 + damp_m * 0.25 + shrine_gold_sheen * 0.10;
	NORMAL_MAP = tex_normal;
	NORMAL_MAP_DEPTH = normal_depth;
}
