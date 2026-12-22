shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Real ambientCG DiamondPlate001 Industrial Crane Boom Catwalk PBR Shader.
// High-relief metallic diamond-plate tread (normal_depth = 1.75) with sunlit specular glints,
// worn glossy foot-traffic centerline & dark oily edge grime so every elevated catwalk pops!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 grate_tint : source_color = vec4(0.68, 0.74, 0.80, 1.0);
uniform float grate_scale : hint_range(0.2, 4.0) = 0.92;
uniform float normal_depth : hint_range(0.0, 3.0) = 1.75;

varying vec3 v_world_pos;
varying vec3 v_obj_pos;
varying vec3 v_local_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.3);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	vec3 scl = vec3(
		length(MODEL_MATRIX[0].xyz),
		length(MODEL_MATRIX[1].xyz),
		length(MODEL_MATRIX[2].xyz)
	);
	v_obj_pos = VERTEX * scl;
	v_local_normal = normalize(NORMAL);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 ln = abs(v_local_normal);
	vec2 tri_uv;
	if (ln.y >= ln.x && ln.y >= ln.z) {
		tri_uv = v_obj_pos.xz;
	} else if (ln.x >= ln.z) {
		tri_uv = vec2(v_obj_pos.z, -v_obj_pos.y);
	} else {
		tri_uv = vec2(v_obj_pos.x, -v_obj_pos.y);
	}

	vec2 uv = tri_uv * grate_scale;
	vec3 tex_alb = texture(albedo_tex, uv).rgb;
	vec3 tex_nrm = texture(normal_tex, uv).rgb;
	float tex_rgh = texture(rough_tex, uv).r;
	float tex_met = texture(metal_tex, uv).r;

	// Welded walkway deck plate joints every 2.4m & boot-polished bright centerline
	float seam = 1.0 - smoothstep(0.012, 0.032, abs(fract(tri_uv.x / 2.4) - 0.5));
	float wear_n = value_noise(v_world_pos.xz * 0.55 + vec2(3.1, 7.4));
	float grime = smoothstep(0.55, 0.88, wear_n) * 0.45;

	vec3 col = tex_alb * grate_tint.rgb * (0.86 + 0.24 * (1.0 - grime));
	col = mix(col, vec3(0.14, 0.16, 0.18), grime * 0.48);
	col *= (1.0 - seam * 0.42);

	ALBEDO = col;
	AO = clamp(1.0 - seam * 0.40 - grime * 0.22, 0.42, 1.0);
	ROUGHNESS = clamp(mix(tex_rgh * 0.58 + 0.08, 0.62, grime), 0.14, 0.68);
	METALLIC = clamp(mix(0.62, 0.94, tex_met) * (1.0 - grime * 0.45), 0.32, 0.94);
	SPECULAR = 0.78;
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth;
}
