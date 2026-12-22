shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Real ambientCG Concrete034 Wet Industrial Pier & Quay Wall PBR Shader.
// Samples Concrete034_1K-JPG_{Color,NormalGL,Roughness}.jpg via crisp world-space triplanar UV,
// adds damp sea-spray & rain specular puddles on horizontal pier decks for SSR floodlight reflections,
// plus weathered yellow-black harbor apron safety striping near the quay edge.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 concrete_tint : source_color = vec4(0.68, 0.74, 0.80, 1.0);
uniform vec4 puddle_tint : source_color = vec4(0.18, 0.26, 0.34, 1.0);
uniform vec4 hazard_yellow : source_color = vec4(0.88, 0.64, 0.14, 1.0);
uniform float slab_scale : hint_range(0.08, 2.0) = 0.28;
uniform float wetness : hint_range(0.0, 1.0) = 0.62;
uniform float enable_quay_stripes : hint_range(0.0, 1.0) = 1.0;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.15;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.3);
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

float fbm2(vec2 p) {
	float v = 0.0;
	v += 0.55 * value_noise(p);
	v += 0.30 * value_noise(p * 2.13 + vec2(5.7, 3.1));
	v += 0.15 * value_noise(p * 4.31 + vec2(11.3, 8.9));
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = abs(v_world_normal);
	bool is_top = (wn.y >= wn.x && wn.y >= wn.z);
	vec2 wp;
	if (is_top) {
		wp = v_world_pos.xz;
	} else if (wn.x >= wn.z) {
		wp = vec2(v_world_pos.z, -v_world_pos.y);
	} else {
		wp = vec2(v_world_pos.x, -v_world_pos.y);
	}

	vec2 uv = wp * slab_scale;
	vec3 tex_albedo = texture(albedo_tex, uv).rgb;
	vec3 tex_normal = texture(normal_tex, uv).rgb;
	float tex_rough = texture(rough_tex, uv).r;

	// Macro variation across 400m concrete dock so tiling never looks uniform
	float macro_n = fbm2(wp * 0.09 + vec2(2.4, 7.1));
	vec3 col = tex_albedo * concrete_tint.rgb * (0.84 + 0.30 * macro_n);

	// Subtle dark maritime salt/tide staining near bottom of vertical quay sea walls
	if (!is_top) {
		float tide_wet = 1.0 - smoothstep(-2.8, -0.35, v_world_pos.y);
		col *= mix(1.0, 0.42, tide_wet);
	}

	// Dock apron weathered yellow-black hazard striping along rear curb (Z ~ -1.86) and sea wall apron (Z ~ -5.85)
	float paint_mask = 0.0;
	if (is_top && enable_quay_stripes > 0.05) {
		float rear_band = 1.0 - smoothstep(0.11, 0.16, abs(v_world_pos.z + 1.84));
		float sea_band = 1.0 - smoothstep(0.22, 0.28, abs(v_world_pos.z + 5.75));
		float center_dash = (1.0 - smoothstep(0.055, 0.09, abs(v_world_pos.z + 0.25))) * step(0.42, fract(v_world_pos.x * 0.12));
		float wear = smoothstep(0.26, 0.68, fbm2(wp * 1.45));

		// Diagonal yellow-black hazard chevrons on quay apron & rear dock line
		float diag = step(0.48, fract((v_world_pos.x + v_world_pos.z) * 1.35));
		vec3 haz_col = mix(vec3(0.08, 0.09, 0.10), hazard_yellow.rgb, diag);
		float haz_w = clamp(max(rear_band * 0.85, sea_band), 0.0, 1.0) * wear * enable_quay_stripes;
		col = mix(col, haz_col * (0.76 + 0.35 * tex_albedo.g), haz_w * 0.88);
		paint_mask = haz_w;

		// Faded white-amber freight vehicle center dashed line
		float dash_w = center_dash * wear * 0.58 * enable_quay_stripes;
		col = mix(col, vec3(0.84, 0.72, 0.42), dash_w);
		paint_mask = max(paint_mask, dash_w);
	}

	// Damp sea-spray & glossy rain puddle patches on horizontal pier deck (gorgeous SSR crane reflections!)
	float puddle_mask = 0.0;
	if (is_top && wetness > 0.01) {
		float p_noise = fbm2(wp * 0.20 + vec2(17.3, 4.9));
		float p_detail = value_noise(wp * 0.95 + vec2(3.1, 12.7));
		puddle_mask = smoothstep(0.56 - wetness * 0.16, 0.74 - wetness * 0.12, p_noise * 0.78 + p_detail * 0.22) * wetness;
		// Darken damp concrete around puddles & give glossy mirror surface inside puddle cores
		float damp_ring = smoothstep(0.38 - wetness * 0.14, 0.62 - wetness * 0.10, p_noise) * wetness;
		col = mix(col, col * 0.62, damp_ring * 0.55);
		col = mix(col, mix(col * 0.48, puddle_tint.rgb, 0.32), puddle_mask * 0.75);
	}

	float base_rough = clamp(tex_rough * 0.92 + 0.08, 0.35, 0.96);
	float rough = mix(base_rough, 0.075, puddle_mask);
	if (is_top) {
		rough = mix(rough, max(0.32, rough - 0.14), wetness * 0.45 * (1.0 - puddle_mask));
	} else {
		float tide_wet_r = 1.0 - smoothstep(-2.8, -0.35, v_world_pos.y);
		rough = mix(rough, 0.22, tide_wet_r);
	}

	// Flatten normal inside mirror puddles so specular crane floodlights reflect cleanly
	vec3 flat_nrm = vec3(0.5, 0.5, 1.0);
	vec3 final_nrm = mix(tex_normal, flat_nrm, puddle_mask * 0.88);

	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.06, 0.96);
	METALLIC = puddle_mask * 0.12;
	SPECULAR = mix(0.42, 0.88, puddle_mask);
	NORMAL_MAP = final_nrm;
	NORMAL_MAP_DEPTH = normal_depth * (1.0 - puddle_mask * 0.85);
}
