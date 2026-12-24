shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Visual Rescue Overhaul 1 — True 3D Twilight Kyoto Basalt Ishigaki & Damp Temple Flagstone PBR Shader.
// World-aligned triplanar sampling of 512x512 dark weathered Kyoto stone Albedo + Normal + Roughness
// with high-relief normal depth (>= 1.35), wet rain/mist specular puddles reflecting warm lantern glow
// (Sector 04 wet-asphalt magic adapted to ancient Kyoto stone), and dark twilight moss patina.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 limestone_color : source_color = vec4(0.86, 0.88, 0.92, 1.0);
uniform vec4 weathered_color : source_color = vec4(0.26, 0.32, 0.42, 1.0);
uniform vec4 moss_color : source_color = vec4(0.14, 0.28, 0.16, 1.0);
uniform float moss_amount : hint_range(0.0, 1.0) = 0.22;
uniform float block_scale : hint_range(0.1, 4.0) = 0.30;
uniform float wet_sheen : hint_range(0.0, 1.0) = 0.58;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.48;
uniform float shrine_gold_sheen : hint_range(0.0, 1.0) = 0.0;
uniform float rune_intensity : hint_range(0.0, 2.0) = 0.0;
uniform float mobile_fast_shader : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise_lut : filter_linear_mipmap, repeat_enable;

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
	for (int i = 0; i < 3; i++) {
		v += a * noise2d(p);
		p = p * 2.04 + vec2(13.7, 7.3);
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

	// Macro world-space weathering & water-seepage variation breaking up long wall repetition
	float macro_n;
	float streak_n;
	float moss_n;
	float puddle_n;
	if (mobile_fast_shader > 0.5) {
		vec4 lut_lo = texture(noise_lut, v_world_pos.xz * 0.038 + vec2(v_world_pos.y * 0.025, 0.19));
		vec4 lut_st = texture(noise_lut, vec2((v_world_pos.x + v_world_pos.z) * 0.085, v_world_pos.y * 0.024));
		macro_n = mix(0.20, 0.82, lut_lo.r);
		streak_n = mix(0.18, 0.84, lut_st.g);
		moss_n = mix(0.20, 0.84, lut_st.r);
		puddle_n = mix(0.20, 0.82, lut_lo.a);
	} else {
		macro_n = fbm(v_world_pos.xz * 0.16 + vec2(v_world_pos.y * 0.14, 1.7));
		streak_n = noise2d(vec2(v_world_pos.x * 0.65 + v_world_pos.z * 0.65, v_world_pos.y * 0.14));
		moss_n = fbm(v_world_pos.xz * 0.42 + vec2(v_world_pos.y * 0.36, 5.2));
		puddle_n = fbm(v_world_pos.xz * 0.24 + vec2(4.1, 9.2));
	}
	vec3 stone_col = tex_albedo * limestone_color.rgb * (0.86 + 0.26 * macro_n);

	float top_f = clamp(v_world_norm.y, 0.0, 1.0);

	// Vertical wall damp mineral streaks & deeper twilight patina
	float wall_seep = (1.0 - top_f) * smoothstep(0.45, 0.82, streak_n);
	stone_col = mix(stone_col, stone_col * weathered_color.rgb * 1.45, (1.0 - top_f) * 0.28 + wall_seep * 0.26);

	// Subtle sacred warm bronze-stone patina on shrine plinths & stair accents
	if (shrine_gold_sheen > 0.01) {
		stone_col = mix(stone_col, stone_col * vec3(1.14, 1.04, 0.90), shrine_gold_sheen * 0.55);
	}

	// Selective dark Kyoto moss along damp ledges, wall bases & crevices
	float moss_m = smoothstep(0.68 - moss_amount * 0.36, 0.88, moss_n + top_f * 0.16 + wall_seep * 0.12) * moss_amount;
	stone_col = mix(stone_col, moss_color.rgb * (0.76 + 0.38 * macro_n), moss_m * 0.72);

	// Rain/mist wet specular puddles on horizontal flagstones & damp sheen on wall stone faces
	float puddle_m = smoothstep(0.50, 0.68, puddle_n) * top_f * wet_sheen * (1.0 - moss_m * 0.85);
	float damp_m = clamp(smoothstep(0.36, 0.64, puddle_n) * top_f * wet_sheen + wall_seep * wet_sheen * 0.45, 0.0, 1.0);

	// Wet stone darkens realistically while catching mirror-like golden lantern & sky reflections!
	stone_col *= (1.0 - damp_m * 0.18 - puddle_m * 0.22);

	ALBEDO = stone_col;
	float base_r = clamp(tex_rough - damp_m * 0.26 + moss_m * 0.18, 0.16, 0.95);
	ROUGHNESS = mix(base_r, 0.10, puddle_m * 0.85);
	METALLIC = clamp(shrine_gold_sheen * 0.08 + puddle_m * 0.10, 0.0, 0.22);
	SPECULAR = clamp(0.48 + damp_m * 0.24 + puddle_m * 0.26 + shrine_gold_sheen * 0.10, 0.35, 0.96);

	// Smooth out normal map slightly inside mirror-flat rain puddles while keeping crisp stone relief everywhere else
	vec3 flat_n = vec3(0.5, 0.5, 1.0);
	NORMAL_MAP = mix(tex_normal, flat_n, puddle_m * 0.62);
	NORMAL_MAP_DEPTH = normal_depth;
}
