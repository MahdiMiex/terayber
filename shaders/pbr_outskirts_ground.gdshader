shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Golden-Hour Outskirts ground shader using real Ground037 PBR maps (Color, NormalGL, Roughness, AO)
// with dual-scale anti-tiling and organic dirt/highway shoulder blending.

uniform sampler2D ground_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_roughness_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_ao_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float world_uv_scale : hint_range(0.05, 1.5) = 0.58;
uniform float normal_strength : hint_range(0.2, 3.0) = 1.65;
uniform vec4 ground_tint : source_color = vec4(0.87, 0.90, 0.80, 1.0);
uniform float shoulder_start_x = -38.0;
uniform float shoulder_end_x = -29.0;
uniform vec4 shoulder_asphalt_col : source_color = vec4(0.21, 0.22, 0.24, 1.0);

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = rot * p * 2.05;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	vec2 uv_a = wp * world_uv_scale;
	vec2 uv_b = (mat2(vec2(0.866, 0.5), vec2(-0.5, 0.866)) * wp) * (world_uv_scale * 0.53) + vec2(2.9, 5.1);
	float blend_t = smoothstep(0.32, 0.78, fbm(wp * 0.14)) * 0.24;

	vec3 alb = mix(texture(ground_albedo_tex, uv_a).rgb, texture(ground_albedo_tex, uv_b).rgb, blend_t);
	float ao = mix(texture(ground_ao_tex, uv_a).r, texture(ground_ao_tex, uv_b).r, blend_t);
	float rough = mix(texture(ground_roughness_tex, uv_a).r, texture(ground_roughness_tex, uv_b).r, blend_t);
	vec2 n_detail = texture(ground_normal_tex, uv_a * 1.85).xy * 2.0 - 1.0;
	vec2 n_xy = (mix(texture(ground_normal_tex, uv_a).xy, texture(ground_normal_tex, uv_b).xy, blend_t) * 2.0 - 1.0) * 0.72 + n_detail * 0.42;

	vec3 col_raw = pow(max(alb, vec3(0.001)), vec3(1.18)) * 1.16;
	vec3 col = col_raw * ground_tint.rgb * mix(0.46, 1.18, ao);

	// Worn packed-dirt tire rut along highway approach (Z ~ -0.35)
	float rut_noise = (fbm(wp * 0.85) - 0.5) * 0.38;
	float path_mask = exp(-pow((wp.y + 0.35 + rut_noise) / 1.05, 2.0));
	col = mix(col, col * vec3(0.76, 0.68, 0.60), path_mask * 0.55);

	// Organic broken shoulder transition meeting city asphalt around X = -34..-29
	float edge_noise = (fbm(wp * 0.45) - 0.5) * 2.8;
	float shoulder_t = smoothstep(shoulder_start_x, shoulder_end_x, wp.x + edge_noise);
	col = mix(col, shoulder_asphalt_col.rgb, shoulder_t * 0.86);

	vec3 world_grad = vec3(n_xy.x, 0.0, n_xy.y) * mix(normal_strength, normal_strength * 0.48, shoulder_t);
	vec3 view_grad = (VIEW_MATRIX * vec4(world_grad, 0.0)).xyz;
	float nx = dot(view_grad, normalize(TANGENT + vec3(1e-5, 0.0, 0.0)));
	float ny = dot(view_grad, normalize(BINORMAL + vec3(0.0, 1e-5, 0.0)));

	ALBEDO = col;
	ROUGHNESS = clamp(mix(0.56, 0.96, rough), 0.52, 0.96);
	METALLIC = 0.02;
	SPECULAR = 0.46;
	AO = ao;
	NORMAL_MAP = vec3(clamp(nx * 0.55 + 0.5, 0.04, 0.96), clamp(ny * 0.55 + 0.5, 0.04, 0.96), 1.0);
	NORMAL_MAP_DEPTH = 1.35;
}
