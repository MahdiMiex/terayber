shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Fix Pass B — Dedicated Traditional Japanese Fluted Kawara Ceramic Roof Tile PBR Shader.
// Samples seamless 512x512 kawara_roof_{albedo,normal,rough}.png with slate-indigo anime glaze,
// crisp sunlit cerulean Fresnel highlights along curved tile ridges, and white Onigawara eave accents.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 roof_tint : source_color = vec4(0.95, 1.00, 1.08, 1.0);
uniform vec4 sky_sheen_color : source_color = vec4(0.62, 0.84, 1.0, 1.0);
uniform float tile_scale : hint_range(0.1, 4.0) = 0.42;
uniform float normal_depth : hint_range(0.0, 2.0) = 0.95;
uniform float sky_sheen_strength : hint_range(0.0, 0.8) = 0.24;

varying vec3 v_world_pos;
varying vec3 v_world_norm;
varying vec2 v_uv;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_uv = UV;
}

void fragment() {
	// Project along roof slope cleanly so flutes always run downward toward the eaves
	vec3 an = abs(v_world_norm);
	vec2 uv;
	if (an.y >= an.x && an.y >= an.z) {
		uv = vec2(v_world_pos.x, v_world_pos.z) * tile_scale;
	} else if (an.x >= an.z) {
		uv = vec2(v_world_pos.z, -v_world_pos.y) * tile_scale;
	} else {
		// Front-facing eave face shows the lower white Onigawara medallions cleanly
		uv = vec2(v_world_pos.x * tile_scale, v_uv.y);
	}

	vec3 tex_a = texture(albedo_tex, uv).rgb * roof_tint.rgb;
	vec3 tex_n = texture(normal_tex, uv).rgb;
	float tex_r = texture(rough_tex, uv).r;

	// Crisp Ghibli cerulean sky Fresnel reflection along glazed ceramic tile ridges
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.8) * clamp(v_world_norm.y * 0.65 + 0.35, 0.0, 1.0);
	vec3 final_col = mix(tex_a, mix(tex_a, sky_sheen_color.rgb, 0.62), fresnel * sky_sheen_strength);

	ALBEDO = final_col;
	ROUGHNESS = clamp(tex_r, 0.26, 0.84);
	METALLIC = 0.10;
	SPECULAR = 0.64;
	NORMAL_MAP = tex_n;
	NORMAL_MAP_DEPTH = normal_depth;
}
