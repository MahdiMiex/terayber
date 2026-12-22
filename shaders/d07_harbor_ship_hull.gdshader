shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Real ambientCG PaintedMetal004 Maritime Ship Hull PBR Shader.
// Binds PaintedMetal004_1K-JPG_{Color,NormalGL,Roughness,Metalness}.jpg in world-space UVs
// for Commercial Container Ships and Luxury Cruise Liners, featuring salt-spray waterline stains
// and authentic weathered maritime hull steel plates.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 hull_tint : source_color = vec4(0.16, 0.24, 0.34, 1.0);
uniform float tex_scale : hint_range(0.06, 1.5) = 0.22;
uniform float waterline_y : hint_range(-5.0, 2.0) = -2.6;
uniform float salt_weathering : hint_range(0.0, 1.0) = 0.45;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.05;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(129.3, 357.9));
	p += dot(p, p + 43.1);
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

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = abs(v_world_normal);
	vec2 tri_uv;
	if (wn.y >= wn.x && wn.y >= wn.z) {
		tri_uv = v_world_pos.xz;
	} else if (wn.x >= wn.z) {
		tri_uv = vec2(v_world_pos.z, -v_world_pos.y);
	} else {
		tri_uv = vec2(v_world_pos.x, -v_world_pos.y);
	}

	vec2 uv = tri_uv * tex_scale;
	vec3 tex_alb = texture(albedo_tex, uv).rgb;
	vec3 tex_nrm = texture(normal_tex, uv).rgb;
	float tex_rgh = texture(rough_tex, uv).r;
	float tex_met = texture(metal_tex, uv).r;

	float lum = dot(tex_alb, vec3(0.299, 0.587, 0.114));
	float streak = value_noise(vec2(tri_uv.x * 0.45, tri_uv.y * 0.10));

	vec3 col = hull_tint.rgb * (0.58 + 0.72 * lum);
	// Vertical maritime rust/salt run streaks down ship plating
	float rust_streak = smoothstep(0.62, 0.90, streak) * salt_weathering;
	col = mix(col, vec3(0.36, 0.19, 0.12) * (0.7 + 0.4 * lum), rust_streak * 0.48);

	// Wet darkened splash zone right above the ocean waterline
	float wet_band = 1.0 - smoothstep(waterline_y, waterline_y + 1.85, v_world_pos.y);
	col *= mix(1.0, 0.62, wet_band);
	// Thin whitish salt crust right at the upper spray edge
	float salt_rim = smoothstep(waterline_y + 0.35, waterline_y + 0.85, v_world_pos.y) * (1.0 - smoothstep(waterline_y + 0.85, waterline_y + 1.45, v_world_pos.y));
	col = mix(col, vec3(0.70, 0.76, 0.80), salt_rim * salt_weathering * 0.24);

	ALBEDO = col;
	ROUGHNESS = clamp(mix(tex_rgh * 0.85 + 0.10, 0.16, wet_band), 0.14, 0.92);
	METALLIC = clamp(mix(0.22, 0.72, tex_met) * (1.0 - salt_rim * 0.4), 0.12, 0.76);
	SPECULAR = 0.56;
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth;
}
