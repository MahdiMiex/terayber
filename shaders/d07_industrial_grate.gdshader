shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Fix Pass C — District 07 Industrial Expanded-Steel / Diamond-Plate Catwalk Grate PBR Shader.
// Samples seamless 512x512 d07_industrial_grate_{albedo,normal,rough}.png with brushed metal
// highlights along worn diamond treads and oxidized rusty recesses.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 grate_tint : source_color = vec4(0.95, 0.97, 1.0, 1.0);
uniform float grate_scale : hint_range(0.2, 4.0) = 0.68;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.25;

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
	vec3 tex_albedo = texture(albedo_tex, uv).rgb;
	vec3 tex_normal = texture(normal_tex, uv).rgb;
	float tex_rough = texture(rough_tex, uv).r;

	// Bright worn treads catch metallic highlights while dark recesses stay deep & matte
	float metal = clamp((0.88 - tex_rough) * 1.35, 0.05, 0.86);

	ALBEDO = tex_albedo * grate_tint.rgb * 1.15;
	ROUGHNESS = clamp(tex_rough, 0.22, 0.96);
	METALLIC = metal;
	SPECULAR = 0.56;
	NORMAL_MAP = tex_normal;
	NORMAL_MAP_DEPTH = normal_depth;
}
