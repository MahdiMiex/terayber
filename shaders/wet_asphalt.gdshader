shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// World-space PBR wet asphalt & raised concrete sidewalk shader using real Asphalt019 and Concrete034 maps.
// Organic low-frequency puddle wetness smoothly interpolates roughness (0.06 in puddles -> 0.78 on damp tarmac),
// darkens albedo gently (* 0.55), and flattens normal relief over pooled water — ZERO ring/crack outlines.

uniform sampler2D asphalt_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_roughness_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D concrete_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_roughness_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float world_uv_scale : hint_range(0.05, 1.5) = 0.26;
uniform float sidewalk_uv_scale : hint_range(0.05, 1.5) = 0.34;
uniform vec4 asphalt_tint : source_color = vec4(0.56, 0.61, 0.69, 1.0);
uniform vec4 sidewalk_tint : source_color = vec4(0.64, 0.68, 0.74, 1.0);
uniform vec4 curb_color : source_color = vec4(0.28, 0.32, 0.38, 1.0);
uniform vec4 marking_color : source_color = vec4(0.56, 0.45, 0.23, 1.0);

uniform float sidewalk_z : hint_range(-3.0, 0.0) = -1.20;
uniform float enable_sidewalk : hint_range(0.0, 1.0) = 1.0;
uniform float lane_center_z = 0.48;
uniform float puddle_threshold : hint_range(0.30, 0.75) = 0.50;
uniform float puddle_roughness : hint_range(0.02, 0.14) = 0.06;
uniform float damp_roughness : hint_range(0.50, 0.92) = 0.78;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.90;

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
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = rot * p * 2.03;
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
	float top_mask = smoothstep(0.45, 0.85, v_world_normal.y);

	// Dual-scale anti-tiling world UVs for Asphalt019 PBR maps
	vec2 uv_a = wp * world_uv_scale;
	vec2 uv_b = (mat2(vec2(0.866, 0.5), vec2(-0.5, 0.866)) * wp) * (world_uv_scale * 0.63) + vec2(4.1, 2.7);
	float tile_blend = smoothstep(0.25, 0.75, fbm(wp * 0.19 + vec2(1.3, 4.8)));

	vec3 asp_alb_a = texture(asphalt_albedo_tex, uv_a).rgb;
	vec3 asp_alb_b = texture(asphalt_albedo_tex, uv_b).rgb;
	vec3 asp_alb = mix(asp_alb_a, asp_alb_b, tile_blend * 0.55) * asphalt_tint.rgb;

	vec2 asp_n_a = texture(asphalt_normal_tex, uv_a).xy * 2.0 - 1.0;
	vec2 asp_n_b = texture(asphalt_normal_tex, uv_b).xy * 2.0 - 1.0;
	vec2 asp_n = mix(asp_n_a, asp_n_b, tile_blend * 0.55);

	float asp_r_a = texture(asphalt_roughness_tex, uv_a).r;
	float asp_r_b = texture(asphalt_roughness_tex, uv_b).r;
	float asp_r_tex = mix(asp_r_a, asp_r_b, tile_blend * 0.55);

	// Macro tarmac weathering & tire wear bands
	float macro_wear = fbm(wp * 0.22);
	asp_alb *= mix(0.86, 1.14, macro_wear);
	float track_a = exp(-pow((wp.y + 0.35) / 0.58, 2.0));
	float track_b = exp(-pow((wp.y - 1.15) / 0.58, 2.0));
	float tracks = clamp(track_a + track_b * 0.85, 0.0, 1.0);
	asp_alb = mix(asp_alb, asp_alb * 0.85, tracks * 0.40);

	// Subtle weathered center lane dashes
	float dash_cycle = fract(wp.x / 4.2);
	float dash_shape = smoothstep(0.02, 0.06, dash_cycle) * (1.0 - smoothstep(0.44, 0.48, dash_cycle));
	float dash_z = 1.0 - smoothstep(0.055, 0.075, abs(wp.y - lane_center_z));
	float paint_wear = smoothstep(0.30, 0.68, fbm(wp * 2.1 + vec2(4.1, 2.3)));
	float marking_mask = dash_shape * dash_z * paint_wear * top_mask;
	asp_alb = mix(asp_alb, marking_color.rgb, marking_mask * 0.58);

	// Raised concrete sidewalk strip using real Concrete034 PBR maps
	float sw_mask = (1.0 - smoothstep(sidewalk_z - 0.04, sidewalk_z + 0.02, wp.y)) * top_mask * enable_sidewalk;
	float curb_gutter = exp(-pow((wp.y - (sidewalk_z + 0.10)) / 0.08, 2.0)) * top_mask * enable_sidewalk;
	float curb_face = (1.0 - smoothstep(0.0, 0.075, abs(wp.y - (sidewalk_z + 0.02)))) * top_mask * enable_sidewalk;
	float front_curb = smoothstep(3.12, 3.22, wp.y) * top_mask * enable_sidewalk;

	vec2 sw_uv = wp * sidewalk_uv_scale;
	vec3 conc_alb = texture(concrete_albedo_tex, sw_uv).rgb * sidewalk_tint.rgb;
	vec2 conc_n = texture(concrete_normal_tex, sw_uv).xy * 2.0 - 1.0;
	float conc_r_tex = texture(concrete_roughness_tex, sw_uv).r;

	float joint_x = 1.0 - smoothstep(0.0, 0.022, abs(fract(wp.x / 1.5) - 0.5) * 1.5);
	float sw_joint_z = 1.0 - smoothstep(0.0, 0.022, abs(fract(wp.y / 1.2) - 0.5) * 1.2);
	float sw_joints = clamp(joint_x + sw_joint_z * sw_mask, 0.0, 1.0);
	conc_alb = mix(conc_alb, conc_alb * 0.58, sw_joints * 0.72);
	float wall_damp = smoothstep(-1.9, -2.55, wp.y) * sw_mask;
	conc_alb = mix(conc_alb, conc_alb * 0.72, wall_damp * 0.62);

	float curb_top_hl = exp(-pow((wp.y - (sidewalk_z - 0.04)) / 0.032, 2.0)) * top_mask;
	vec3 curb_stone = mix(curb_color.rgb, curb_color.rgb * 1.22, curb_top_hl * 0.50);
	curb_stone = mix(curb_stone, curb_stone * 0.55, joint_x * 0.75);

	vec3 base_albedo = mix(asp_alb, curb_stone, clamp(curb_face * 0.92, 0.0, 1.0));
	base_albedo = mix(base_albedo, conc_alb, sw_mask);
	base_albedo = mix(base_albedo, conc_alb * 0.78, front_curb * 0.85);
	base_albedo *= (1.0 - curb_gutter * 0.36);

	// Smooth, organic low-frequency puddle wetness mask (ZERO sharp circles or crack outlines)
	float p_macro = fbm(wp * 0.16 + vec2(3.7, 1.9));
	float p_mid = fbm(wp * 0.42 - vec2(1.4, 5.2));
	float puddle_signal = p_macro * 0.68 + p_mid * 0.32 + tracks * 0.10;
	float road_zone_fg = smoothstep(sidewalk_z + 0.10, sidewalk_z + 0.42, wp.y) * (1.0 - smoothstep(2.80, 3.12, wp.y));
	float road_zone = mix(1.0, road_zone_fg, enable_sidewalk);
	float road_puddle = smoothstep(puddle_threshold, puddle_threshold + 0.18, puddle_signal) * road_zone * top_mask;
	float sw_puddle = smoothstep(0.68, 0.82, p_macro * 0.72 + p_mid * 0.28) * sw_mask * 0.35;
	float total_wet_pool = clamp(road_puddle + sw_puddle, 0.0, 1.0);

	// Smoothly darken wet patches (* 0.55) without sharp rings
	vec3 wet_pool_col = base_albedo * 0.55;
	vec3 final_albedo = mix(base_albedo, wet_pool_col, total_wet_pool);

	// Smooth roughness interpolation: 0.06 inside puddles -> ~0.78 on damp tarmac
	float tarmac_r = clamp(mix(damp_roughness - 0.10, damp_roughness + 0.08, asp_r_tex), 0.64, 0.88);
	float sw_r = clamp(mix(0.70, 0.88, conc_r_tex), 0.66, 0.90);
	float surface_r = mix(tarmac_r, sw_r, clamp(sw_mask + curb_face + front_curb, 0.0, 1.0));
	float final_rough = mix(surface_r, puddle_roughness, total_wet_pool);

	// Real Asphalt019 / Concrete034 normal map flattened smoothly over pooled water
	vec2 surf_n = mix(asp_n, conc_n, clamp(sw_mask + front_curb, 0.0, 1.0)) * normal_strength;
	surf_n += vec2(0.0, -curb_face * 0.65 + curb_gutter * 0.35);
	surf_n *= (1.0 - total_wet_pool * 0.94);

	vec3 world_grad = vec3(surf_n.x, 0.0, -surf_n.y);
	vec3 view_grad = (VIEW_MATRIX * vec4(world_grad, 0.0)).xyz;
	float nx = dot(view_grad, normalize(TANGENT + vec3(1e-5, 0.0, 0.0)));
	float ny = dot(view_grad, normalize(BINORMAL + vec3(0.0, 1e-5, 0.0)));

	ALBEDO = final_albedo;
	ROUGHNESS = final_rough;
	METALLIC = mix(0.03, 0.14, total_wet_pool);
	SPECULAR = mix(0.45, 0.92, total_wet_pool);
	NORMAL_MAP = vec3(clamp(nx * 0.42 + 0.5, 0.08, 0.92), clamp(ny * 0.42 + 0.5, 0.08, 0.92), 1.0);
	NORMAL_MAP_DEPTH = 1.0;
}
