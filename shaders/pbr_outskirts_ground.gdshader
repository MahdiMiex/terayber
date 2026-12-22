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

	vec3 col_raw = pow(max(alb, vec3(0.001)), vec3(1.08)) * 1.24;
	vec3 col = col_raw * ground_tint.rgb * mix(0.62, 1.18, ao);

	// Rich golden-meadow straw & warm clover under-cover off the dirt lane (eliminates bald muddy soil!)
	float verge_noise = (fbm(wp * 0.55) - 0.5) * 0.55;
	float off_road_north = smoothstep(-1.15, -2.35, wp.y + verge_noise);
	float off_road_south = smoothstep(0.75, 1.75, wp.y + verge_noise);
	float meadow_mask = clamp(max(off_road_north, off_road_south), 0.0, 1.0);
	// Warm golden straw-meadow ground color with subtle olive-gold variation
	float patch_var = fbm(wp * 0.22 + vec2(4.2, 1.7));
	vec3 golden_bed = mix(vec3(0.48, 0.37, 0.15), vec3(0.64, 0.49, 0.19), patch_var);
	vec3 meadow_olive = vec3(0.38, 0.39, 0.17);
	float ridge_t = smoothstep(-116.0, -148.0, wp.x);
	vec3 off_road_col = mix(golden_bed, mix(golden_bed, meadow_olive, 0.52), ridge_t);
	col = mix(col, off_road_col * mix(0.78, 1.15, ao), meadow_mask * 0.82);

	// Country lane twin packed-earth wheel ruts (Z ~ -0.85 and Z ~ +0.18) + subtle sunlit pebbles & straw flecks
	float rut_noise = (fbm(wp * 0.75) - 0.5) * 0.26;
	float rut_a = exp(-pow((wp.y + 0.82 + rut_noise) / 0.34, 2.0));
	float rut_b = exp(-pow((wp.y - 0.16 + rut_noise) / 0.34, 2.0));
	float rut_mask = clamp(rut_a + rut_b, 0.0, 1.0) * (1.0 - meadow_mask * 0.85);
	col = mix(col, col * vec3(0.78, 0.69, 0.56), rut_mask * 0.44);

	// Subtle scattered warm pebbles & fallen golden straw flecks along the country track
	float pebble_cell = hash12(floor(wp * 7.5));
	float pebble_dot = smoothstep(0.91, 0.98, pebble_cell) * (1.0 - meadow_mask * 0.5);
	col = mix(col, vec3(0.74, 0.62, 0.42), pebble_dot * 0.42);
	float straw_fleck = smoothstep(0.86, 0.96, vnoise(wp * 5.2 + vec2(12.3, 3.1)));
	col = mix(col, vec3(0.82, 0.66, 0.28), straw_fleck * (0.22 + meadow_mask * 0.20));

	// Organic broken shoulder transition meeting city asphalt around X = -36..-29
	float edge_noise = (fbm(wp * 0.45) - 0.5) * 2.8;
	float shoulder_t = smoothstep(shoulder_start_x, shoulder_end_x, wp.x + edge_noise);
	col = mix(col, shoulder_asphalt_col.rgb, shoulder_t * 0.86);

	// Subtle reflective sunset dirt puddles tucked organically along the rural track (X = -41..-146)
	float in_track_x = smoothstep(-39.5, -43.5, wp.x) * (1.0 - smoothstep(-144.0, -149.0, wp.x));
	float on_lane_z = 1.0 - smoothstep(0.18, 1.35, abs(wp.y + 0.35));
	float puddle_n = fbm(vec2(wp.x * 0.16, wp.y * 0.48) + vec2(3.7, 9.2));
	float puddle_mask = smoothstep(0.58, 0.72, puddle_n) * in_track_x * on_lane_z * (1.0 - meadow_mask * 0.75);
	// Damp dark earth rim ringing each puddle + glossy golden-rose sunset sky reflection in center
	float damp_ring = smoothstep(0.49, 0.62, puddle_n) * in_track_x * on_lane_z * (1.0 - meadow_mask * 0.75);
	col = mix(col, col * vec3(0.62, 0.56, 0.50), damp_ring * 0.55);
	float ripple = 0.5 + 0.5 * sin(wp.x * 5.2 + wp.y * 6.8 + TIME * 1.15);
	vec3 puddle_sky_ref = mix(vec3(0.52, 0.34, 0.28), vec3(0.96, 0.68, 0.34), 0.45 + 0.45 * ripple);
	col = mix(col, puddle_sky_ref, puddle_mask * 0.72);

	vec3 world_grad = vec3(n_xy.x, 0.0, n_xy.y) * mix(normal_strength, normal_strength * 0.48, shoulder_t) * (1.0 - puddle_mask * 0.92);
	vec3 view_grad = (VIEW_MATRIX * vec4(world_grad, 0.0)).xyz;
	float nx = dot(view_grad, normalize(TANGENT + vec3(1e-5, 0.0, 0.0)));
	float ny = dot(view_grad, normalize(BINORMAL + vec3(0.0, 1e-5, 0.0)));

	ALBEDO = col;
	EMISSION = vec3(0.88, 0.54, 0.22) * puddle_mask * (0.14 + 0.08 * ripple);
	ROUGHNESS = mix(clamp(mix(0.56, 0.96, rough), 0.52, 0.96), 0.07, puddle_mask);
	METALLIC = mix(0.02, 0.24, puddle_mask);
	SPECULAR = mix(0.46, 0.88, puddle_mask);
	AO = ao;
	NORMAL_MAP = vec3(clamp(nx * 0.55 + 0.5, 0.04, 0.96), clamp(ny * 0.55 + 0.5, 0.04, 0.96), 1.0);
	NORMAL_MAP_DEPTH = mix(1.35, 0.14, puddle_mask);
}
