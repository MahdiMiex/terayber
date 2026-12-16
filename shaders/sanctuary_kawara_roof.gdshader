shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Visual Rescue Overhaul 1 — Deep Indigo-Charcoal Glazed Ceramic Kawara Roof Tile PBR Shader.
// High-curvature normal relief (>= 1.35) + damp twilight specular glaze catching both
// cool sapphire moonlight and warm golden-lantern rim reflections along every tile ridge.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 roof_tint : source_color = vec4(0.84, 0.90, 1.00, 1.0);
uniform vec4 sky_sheen_color : source_color = vec4(0.46, 0.64, 0.96, 1.0);
uniform vec4 warm_rim_color : source_color = vec4(1.0, 0.72, 0.42, 1.0);
uniform float tile_scale : hint_range(0.1, 4.0) = 0.42;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.42;
uniform float sky_sheen_strength : hint_range(0.0, 0.8) = 0.30;

varying vec3 v_world_pos;
varying vec3 v_world_norm;
varying vec2 v_uv;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_uv = UV;
}

void fragment() {
	vec3 an = abs(v_world_norm);
	vec2 uv;
	if (an.y >= an.x && an.y >= an.z) {
		uv = vec2(v_world_pos.x, v_world_pos.z) * tile_scale;
	} else if (an.x >= an.z) {
		uv = vec2(v_world_pos.z, -v_world_pos.y) * tile_scale;
	} else {
		uv = vec2(v_world_pos.x * tile_scale, v_uv.y);
	}

	vec3 tex_a = texture(albedo_tex, uv).rgb * roof_tint.rgb;
	vec3 tex_n = texture(normal_tex, uv).rgb;
	float tex_r = texture(rough_tex, uv).r;

	// Damp ceramic glaze Fresnel catching twilight sapphire sky on top & warm lantern rim on lower edges
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.0);
	float up_mask = clamp(v_world_norm.y * 0.70 + 0.30, 0.0, 1.0);
	vec3 sheen_col = mix(warm_rim_color.rgb * 0.65, sky_sheen_color.rgb, up_mask);
	vec3 final_col = mix(tex_a, mix(tex_a, sheen_col, 0.58), fresnel * sky_sheen_strength);

	ALBEDO = final_col;
	ROUGHNESS = clamp(tex_r, 0.18, 0.76);
	METALLIC = 0.16;
	SPECULAR = 0.80;
	NORMAL_MAP = tex_n;
	NORMAL_MAP_DEPTH = normal_depth;
}
