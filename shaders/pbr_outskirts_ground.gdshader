shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Golden-Hour Outskirts ground shader using real Ground037 PBR maps (Color, NormalGL, Roughness, AO)
// with dual-scale anti-tiling and organic dirt/highway shoulder blending.

uniform sampler2D ground_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_roughness_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_ao_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float world_uv_scale : hint_range(0.05, 1.5) = 0.24;
uniform vec4 ground_tint : source_color = vec4(0.86, 0.78, 0.68, 1.0);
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
	vec2 uv_b = (mat2(vec2(0.866, 0.5), vec2(-0.5, 0.866)) * wp) * (world_uv_scale * 0.67) + vec2(2.9, 5.1);
	float blend_t = smoothstep(0.25, 0.75, fbm(wp * 0.18));

	vec3 alb = mix(texture(ground_albedo_tex, uv_a).rgb, texture(ground_albedo_tex, uv_b).rgb, blend_t * 0.50);
	float ao = mix(texture(ground_ao_tex, uv_a).r, texture(ground_ao_tex, uv_b).r, blend_t * 0.50);
	float rough = mix(texture(ground_roughness_tex, uv_a).r, texture(ground_roughness_tex, uv_b).r, blend_t * 0.50);
	vec2 n_xy = mix(texture(ground_normal_tex, uv_a).xy, texture(ground_normal_tex, uv_b).xy, blend_t * 0.50) * 2.0 - 1.0;

	vec3 col = alb * ground_tint.rgb * mix(0.75, 1.05, ao);

	// Worn dirt tire rut along highway approach (Z ~ -0.35)
	float path_mask = exp(-pow((wp.y + 0.35) / 1.15, 2.0));
	col = mix(col, col * vec3(0.84, 0.78, 0.72), path_mask * 0.52);

	// Organic broken shoulder transition meeting city asphalt around X = -34..-29
	float edge_noise = (fbm(wp * 0.45) - 0.5) * 2.8;
	float shoulder_t = smoothstep(shoulder_start_x, shoulder_end_x, wp.x + edge_noise);
	col = mix(col, shoulder_asphalt_col.rgb, shoulder_t * 0.86);

	vec3 world_grad = vec3(n_xy.x, 0.0, -n_xy.y) * mix(0.85, 0.42, shoulder_t);
	vec3 view_grad = (VIEW_MATRIX * vec4(world_grad, 0.0)).xyz;
	float nx = dot(view_grad, normalize(TANGENT + vec3(1e-5, 0.0, 0.0)));
	float ny = dot(view_grad, normalize(BINORMAL + vec3(0.0, 1e-5, 0.0)));

	ALBEDO = col;
	ROUGHNESS = clamp(mix(0.74, 0.94, rough), 0.68, 0.95);
	METALLIC = 0.02;
	SPECULAR = 0.38;
	AO = ao;
	NORMAL_MAP = vec3(clamp(nx * 0.45 + 0.5, 0.08, 0.92), clamp(ny * 0.45 + 0.5, 0.08, 0.92), 1.0);
	NORMAL_MAP_DEPTH = 1.0;
}
