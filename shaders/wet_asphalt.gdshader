shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// World-space PBR wet asphalt & raised concrete sidewalk shader using real Asphalt019 and Concrete034 maps.
// Organic low-frequency puddle wetness smoothly interpolates roughness (0.05 in puddles -> 0.72 on damp tarmac),
// flattens surface normals over pooled water for crisp SSR reflections, and eliminates ring outlines.

uniform sampler2D asphalt_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_roughness_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D concrete_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_roughness_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float world_uv_scale : hint_range(0.05, 1.5) = 0.30;
uniform float sidewalk_uv_scale : hint_range(0.05, 1.5) = 0.36;
uniform vec4 asphalt_tint : source_color = vec4(0.886, 0.918, 0.949, 1.0);
uniform vec4 sidewalk_tint : source_color = vec4(0.812, 0.843, 0.875, 1.0);
uniform vec4 curb_color : source_color = vec4(0.36, 0.40, 0.47, 1.0);
uniform vec4 marking_color : source_color = vec4(0.62, 0.51, 0.27, 1.0);

uniform float sidewalk_z : hint_range(-3.0, 0.0) = -1.20;
uniform float enable_sidewalk : hint_range(0.0, 1.0) = 1.0;
uniform float lane_center_z = 0.48;
uniform float puddle_threshold : hint_range(0.30, 0.75) = 0.47;
uniform float puddle_roughness : hint_range(0.02, 0.14) = 0.05;
uniform float damp_roughness : hint_range(0.50, 0.92) = 0.72;
uniform float normal_strength : hint_range(0.0, 2.0) = 1.05;
uniform float mobile_wet_reflection_boost : hint_range(0.0, 1.0) = 0.0;
uniform float mobile_fast_shader : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise_lut : filter_linear_mipmap, repeat_enable;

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

	vec3 asp_alb;
	vec2 asp_n;
	float asp_r_tex;
	vec3 conc_alb;
	vec2 conc_n;
	float conc_r_tex;
	float macro_wear;
	float paint_wear;
	float p_macro;
	float p_mid;

	// Raised concrete sidewalk strip masks (computed early so mobile can skip unused road/sidewalk PBR taps)
	float sw_mask = (1.0 - smoothstep(sidewalk_z - 0.04, sidewalk_z + 0.02, wp.y)) * top_mask * enable_sidewalk;
	float curb_gutter = exp(-pow((wp.y - (sidewalk_z + 0.10)) / 0.08, 2.0)) * top_mask * enable_sidewalk;
	float curb_face = (1.0 - smoothstep(0.0, 0.075, abs(wp.y - (sidewalk_z + 0.02)))) * top_mask * enable_sidewalk;

	vec2 uv_a = wp * world_uv_scale;
	vec2 sw_uv = wp * sidewalk_uv_scale;

	if (mobile_fast_shader > 0.5) {
		// Mobile fast path: 2 seamless Noise LUT lookups replace 5x 4-octave FBM loops (80x hash12),
		// and single-scale PBR sampling with road/sidewalk branch cuts 9 taps -> 3 taps per pixel!
		vec4 lut_lo = texture(noise_lut, wp * 0.036 + vec2(0.17, 0.29));
		vec4 lut_hi = texture(noise_lut, wp * 0.078 - vec2(0.11, 0.41));
		macro_wear = mix(0.22, 0.78, lut_lo.r);
		paint_wear = smoothstep(0.30, 0.68, mix(0.20, 0.80, lut_hi.b));
		p_macro = mix(0.20, 0.78, lut_lo.a);
		p_mid = mix(0.20, 0.78, lut_hi.g);

		if (sw_mask < 0.995) {
			asp_alb = texture(asphalt_albedo_tex, uv_a).rgb * asphalt_tint.rgb * 1.65;
			asp_n = texture(asphalt_normal_tex, uv_a).xy * 2.0 - 1.0;
			asp_r_tex = texture(asphalt_roughness_tex, uv_a).r;
		} else {
			asp_alb = vec3(0.0);
			asp_n = vec2(0.0);
			asp_r_tex = 0.72;
		}

		if (sw_mask > 0.005) {
			conc_alb = texture(concrete_albedo_tex, sw_uv).rgb * sidewalk_tint.rgb;
			conc_n = texture(concrete_normal_tex, sw_uv).xy * 2.0 - 1.0;
			conc_r_tex = texture(concrete_roughness_tex, sw_uv).r;
		} else {
			conc_alb = vec3(0.0);
			conc_n = vec2(0.0);
			conc_r_tex = 0.78;
		}
	} else {
		// Desktop PC exact original procedural path (100% parity)
		vec2 uv_b = (mat2(vec2(0.866, 0.5), vec2(-0.5, 0.866)) * wp) * (world_uv_scale * 0.67) + vec2(4.1, 2.7);
		float tile_blend = smoothstep(0.25, 0.75, fbm(wp * 0.19 + vec2(1.3, 4.8)));

		vec3 asp_alb_a = texture(asphalt_albedo_tex, uv_a).rgb;
		vec3 asp_alb_b = texture(asphalt_albedo_tex, uv_b).rgb;
		asp_alb = mix(asp_alb_a, asp_alb_b, tile_blend * 0.50);
		// Preserve Asphalt019 stone grain without crushing Linear values into flat black void
		asp_alb = asp_alb * asphalt_tint.rgb * 1.65;

		vec2 asp_n_a = texture(asphalt_normal_tex, uv_a).xy * 2.0 - 1.0;
		vec2 asp_n_b = texture(asphalt_normal_tex, uv_b).xy * 2.0 - 1.0;
		asp_n = mix(asp_n_a, asp_n_b, tile_blend * 0.50);

		float asp_r_a = texture(asphalt_roughness_tex, uv_a).r;
		float asp_r_b = texture(asphalt_roughness_tex, uv_b).r;
		asp_r_tex = mix(asp_r_a, asp_r_b, tile_blend * 0.50);

		macro_wear = fbm(wp * 0.22);
		paint_wear = smoothstep(0.30, 0.68, fbm(wp * 2.1 + vec2(4.1, 2.3)));

		conc_alb = texture(concrete_albedo_tex, sw_uv).rgb * sidewalk_tint.rgb;
		conc_n = texture(concrete_normal_tex, sw_uv).xy * 2.0 - 1.0;
		conc_r_tex = texture(concrete_roughness_tex, sw_uv).r;

		p_macro = fbm(wp * 0.14 + vec2(3.7, 1.9));
		p_mid = fbm(wp * 0.36 - vec2(1.4, 5.2));
	}

	// Macro tarmac weathering & tire wear bands
	asp_alb *= mix(0.82, 1.18, macro_wear);
	float track_a = exp(-pow((wp.y + 0.35) / 0.58, 2.0));
	float track_b = exp(-pow((wp.y - 1.15) / 0.58, 2.0));
	float tracks = clamp(track_a + track_b * 0.85, 0.0, 1.0);
	asp_alb = mix(asp_alb, asp_alb * 0.86, tracks * 0.38);

	// Subtle weathered center lane dashes
	float dash_cycle = fract(wp.x / 4.2);
	float dash_shape = smoothstep(0.02, 0.06, dash_cycle) * (1.0 - smoothstep(0.44, 0.48, dash_cycle));
	float dash_z = 1.0 - smoothstep(0.055, 0.075, abs(wp.y - lane_center_z));
	float marking_mask = dash_shape * dash_z * paint_wear * top_mask;
	asp_alb = mix(asp_alb, marking_color.rgb, marking_mask * 0.56);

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
	base_albedo *= (1.0 - curb_gutter * 0.36);

	// Smooth, organic low-frequency puddle wetness mask (ZERO sharp circles or ring outlines)
	float puddle_signal = p_macro * 0.68 + p_mid * 0.32 + tracks * 0.08;
	float road_zone_fg = smoothstep(sidewalk_z + 0.10, sidewalk_z + 0.40, wp.y);
	float road_zone = mix(1.0, road_zone_fg, enable_sidewalk);
	float road_puddle = smoothstep(puddle_threshold - 0.04, puddle_threshold + 0.05, puddle_signal) * road_zone * top_mask;
	float sw_puddle = smoothstep(0.56, 0.64, puddle_signal) * sw_mask * 0.38;
	float total_wet_pool = clamp(road_puddle + sw_puddle, 0.0, 1.0);

	// Darken pooled water gently while keeping mirror SSR reflections clear
	vec3 wet_pool_col = base_albedo * 0.56;
	vec3 final_albedo = mix(base_albedo, wet_pool_col, total_wet_pool);

	// Crisp wetness roughness contrast: 0.05 inside organic puddle patches -> 0.72 on damp tarmac
	float tarmac_r = clamp(mix(damp_roughness - 0.08, damp_roughness + 0.08, asp_r_tex), 0.58, 0.86);
	float sw_r = clamp(mix(0.68, 0.88, conc_r_tex), 0.62, 0.90);
	float surface_r = mix(tarmac_r, sw_r, clamp(sw_mask + curb_face, 0.0, 1.0));
	float final_rough = mix(surface_r, puddle_roughness, total_wet_pool);

	// Real Asphalt019 / Concrete034 normal map flattened smoothly over pooled water
	vec2 surf_n = mix(asp_n, conc_n, sw_mask) * normal_strength;
	surf_n += vec2(0.0, -curb_face * 0.65 + curb_gutter * 0.35);
	surf_n *= (1.0 - total_wet_pool * 0.96);

	vec3 world_grad = vec3(surf_n.x, 0.0, surf_n.y);
	vec3 view_grad = (VIEW_MATRIX * vec4(world_grad, 0.0)).xyz;
	float nx = dot(view_grad, normalize(TANGENT + vec3(1e-5, 0.0, 0.0)));
	float ny = dot(view_grad, normalize(BINORMAL + vec3(0.0, 1e-5, 0.0)));

	ALBEDO = final_albedo;
	ROUGHNESS = mix(final_rough, max(0.03, final_rough * 0.80), mobile_wet_reflection_boost * total_wet_pool);
	METALLIC = mix(0.03, mix(0.16, 0.24, mobile_wet_reflection_boost), total_wet_pool);
	SPECULAR = mix(0.45, mix(0.95, 1.0, mobile_wet_reflection_boost), total_wet_pool);
	if (mobile_wet_reflection_boost > 0.001) {
		// Subtle mobile-only wet-puddle grazing Fresnel sheen complementing box-projected ReflectionProbes
		float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
		float fresnel = pow(1.0 - ndv, 3.6);
		float shimmer = 0.88 + 0.12 * sin(wp.x * 2.4 + TIME * 1.8) * cos(wp.y * 3.1 - TIME * 1.4);
		float neon_band = 0.5 + 0.5 * sin(wp.x * 0.24 + 0.6);
		vec3 neon_bounce = mix(vec3(0.07, 0.24, 0.36), vec3(0.32, 0.12, 0.28), neon_band * 0.55);
		EMISSION = neon_bounce * total_wet_pool * (0.04 + fresnel * 0.16) * shimmer * mobile_wet_reflection_boost;
	}
	NORMAL_MAP = vec3(clamp(nx * 0.48 + 0.5, 0.05, 0.95), clamp(ny * 0.48 + 0.5, 0.05, 0.95), 1.0);
	NORMAL_MAP_DEPTH = 1.0;
}
