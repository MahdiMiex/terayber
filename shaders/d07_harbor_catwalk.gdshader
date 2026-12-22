shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Real ambientCG DiamondPlate001 Industrial Crane Boom Catwalk PBR Shader.
// Samples DiamondPlate001_1K-JPG_{Color,NormalGL,Roughness,Metalness}.jpg in crisp world-space UVs
// so elevated gantry crane boom walkways gleam realistically under warm sodium floodlights.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 grate_tint : source_color = vec4(0.86, 0.90, 0.95, 1.0);
uniform float grate_scale : hint_range(0.2, 4.0) = 0.78;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.35;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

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

	vec2 uv = tri_uv * grate_scale;
	vec3 tex_alb = texture(albedo_tex, uv).rgb;
	vec3 tex_nrm = texture(normal_tex, uv).rgb;
	float tex_rgh = texture(rough_tex, uv).r;
	float tex_met = texture(metal_tex, uv).r;

	ALBEDO = tex_alb * grate_tint.rgb * 1.12;
	ROUGHNESS = clamp(tex_rgh * 0.85 + 0.06, 0.16, 0.88);
	METALLIC = clamp(mix(0.35, 0.92, tex_met), 0.25, 0.92);
	SPECULAR = 0.65;
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth;
}
