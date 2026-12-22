shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Real ambientCG PaintedMetal001 Yellow Steel Port Gantry Crane PBR Shader.
// Binds PaintedMetal001_1K-JPG_{Color,NormalGL,Roughness,Metalness}.jpg in world-space triplanar UVs
// with industrial port-crane safety yellow paint, weathered chipped bare-steel edges, and optional
// yellow-black hazard striping at base legs & spreader bumpers.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 crane_paint_tint : source_color = vec4(0.92, 0.68, 0.14, 1.0);
uniform float tex_scale : hint_range(0.15, 2.5) = 0.48;
uniform float hazard_band_strength : hint_range(0.0, 1.0) = 0.0;
uniform float hazard_band_y : hint_range(0.0, 16.0) = 1.1;
uniform float hazard_band_half_h : hint_range(0.1, 1.5) = 0.65;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.15;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(151.1, 389.7));
	p += dot(p, p + 31.7);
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
	float macro_n = value_noise(tri_uv * 0.24 + vec2(4.1, 9.2));

	// Keep chipped bare-metal areas metallic steel gray while painted coat is rich gantry yellow
	vec3 painted = crane_paint_tint.rgb * (0.58 + 0.72 * lum) * (0.90 + 0.20 * macro_n);
	vec3 bare_steel = tex_alb * vec3(0.75, 0.78, 0.82);
	vec3 col = mix(painted, bare_steel, clamp(tex_met * 0.75, 0.0, 0.72));

	// Optional hazard chevron stripes on crane leg feet & collision bumpers
	float haz_w = (1.0 - smoothstep(hazard_band_half_h * 0.78, hazard_band_half_h, abs(v_world_pos.y - hazard_band_y))) * hazard_band_strength;
	if (haz_w > 0.01) {
		float stripe = step(0.48, fract((tri_uv.x + tri_uv.y) * 1.95));
		vec3 haz_col = mix(vec3(0.07, 0.08, 0.09), crane_paint_tint.rgb * 1.05, stripe);
		col = mix(col, haz_col * (0.78 + 0.30 * lum), haz_w * 0.90);
	}

	ALBEDO = col;
	ROUGHNESS = clamp(tex_rgh * 0.88 + 0.08, 0.22, 0.92);
	METALLIC = clamp(mix(0.24, 0.85, tex_met) * (1.0 - haz_w * 0.5), 0.12, 0.86);
	SPECULAR = 0.54;
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth;
}
