shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Monumental Sunlit White-Concrete & Silver-Cable Bridge PBR Shader.
// Supports both soaring architectural white-concrete cable-stayed pylons & aerodynamic box-girder
// decks (warm sunlit ivory-white #eef2f6 contrasting cleanly against crisp cerulean sky-lit shadow
// faces with architectural formwork seams!) and pale metallic silver-white steel stay cables!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 steel_col : source_color = vec4(0.91, 0.94, 0.96, 1.0);      // Sunlit architectural white concrete / silver-white steel
uniform vec4 shadow_sky_col : source_color = vec4(0.56, 0.72, 0.88, 1.0); // Crisp cool cerulean sky-lit shadow fill
uniform vec4 rust_col : source_color = vec4(0.46, 0.44, 0.42, 1.0);       // Subtle marine concrete patina
uniform vec4 mist_low : source_color = vec4(0.68, 0.84, 0.96, 1.0);
uniform vec4 mist_high : source_color = vec4(0.58, 0.79, 0.95, 1.0);
uniform vec3 sun_dir = vec3(0.7404, 0.4703, 0.4803);
uniform float tex_scale : hint_range(0.05, 2.0) = 0.24;
uniform float mist_strength : hint_range(0.0, 1.0) = 0.14;
uniform float normal_depth : hint_range(0.0, 3.0) = 0.85;
uniform float rust_intensity : hint_range(0.0, 1.0) = 0.06;
uniform float metal_override : hint_range(0.0, 1.0) = 0.12;
uniform float rough_override : hint_range(0.1, 0.95) = 0.46;

varying vec3 v_world_pos;
varying vec3 v_obj_pos;
varying vec3 v_local_normal;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(143.7, 371.9));
	p += dot(p, p + 33.1);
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

float fbm2(vec2 p) {
	float v = 0.0;
	const mat2 R = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	v += 0.55 * value_noise(p);
	p = R * p * 2.1 + vec2(4.1, 8.7);
	v += 0.30 * value_noise(p);
	p = R * p * 2.05 + vec2(9.3, 3.7);
	v += 0.15 * value_noise(p);
	return v;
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
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 ln = abs(v_local_normal);
	vec3 wn = normalize(v_world_normal);
	vec2 tri_uv;
	if (ln.y >= ln.x && ln.y >= ln.z) {
		tri_uv = v_obj_pos.xz;
	} else if (ln.x >= ln.z) {
		tri_uv = vec2(v_obj_pos.z, -v_obj_pos.y);
	} else {
		tri_uv = vec2(v_obj_pos.x, -v_obj_pos.y);
	}

	vec2 uv = tri_uv * tex_scale;
	vec3 tex_alb = texture(albedo_tex, uv).rgb;
	vec3 tex_nrm = texture(normal_tex, uv).rgb;
	float tex_rgh = texture(rough_tex, uv).r;
	float tex_met = texture(metal_tex, uv).r;

	float lum = dot(tex_alb, vec3(0.299, 0.587, 0.114));
	float macro_n = fbm2(v_world_pos.xz * 0.08 + vec2(v_world_pos.y * 0.10, 4.2));

	// Architectural horizontal concrete formwork lift seams & subtle vertical expansion joints
	vec2 panel_uv = fract(vec2(tri_uv.x * 0.16, tri_uv.y * 0.24));
	float seam_x = 1.0 - smoothstep(0.008, 0.024, abs(panel_uv.x - 0.5));
	float seam_y = 1.0 - smoothstep(0.010, 0.028, abs(panel_uv.y - 0.5));
	float form_seam = max(seam_x * 0.55, seam_y);

	// Subtle waterline dampness near the ocean surface on pylon caissons & viaduct pier bases
	float wet_base = 1.0 - smoothstep(-2.6, 1.2, v_world_pos.y);

	// Crisp sunlit architectural white vs luminous cool cerulean sky-lit shadow faces!
	vec3 sdir = normalize(sun_dir);
	float sun_face = clamp(dot(wn, sdir) * 0.5 + 0.5, 0.0, 1.0);
	float up_face = clamp(wn.y, 0.0, 1.0);
	float under_face = clamp(-wn.y, 0.0, 1.0);

	vec3 base_col = steel_col.rgb * (0.88 + 0.16 * lum) * (0.94 + 0.10 * macro_n);
	vec3 lit_col = mix(base_col, vec3(0.97, 0.985, 1.0), clamp(up_face * 0.22 + sun_face * 0.12, 0.0, 0.30));
	vec3 shadow_col = base_col * mix(vec3(0.74, 0.82, 0.92), shadow_sky_col.rgb * 1.18, 0.55);
	vec3 col = mix(shadow_col, lit_col, smoothstep(0.20, 0.78, sun_face));
	col = mix(col, col * vec3(0.72, 0.80, 0.90), under_face * 0.45);

	// Clean formwork joint line micro-contrast + slight marine salt patina at base
	col *= (1.0 - form_seam * 0.12);
	col = mix(col, col * vec3(0.76, 0.80, 0.84), wet_base * 0.45);
	float patina = smoothstep(0.62, 0.90, macro_n) * rust_intensity;
	col = mix(col, rust_col.rgb * (0.86 + 0.24 * lum), patina * 0.35);

	// Graceful bright coastal morning aerial perspective
	float elev = max(0.0, v_world_pos.y + 2.6);
	float dist_z = max(0.0, -v_world_pos.z);
	float dist_m = smoothstep(115.0, 265.0, dist_z);
	float mf = clamp(dist_m * mist_strength, 0.0, 0.26);
	vec3 mcol = mix(mist_low.rgb, mist_high.rgb, smoothstep(4.0, 68.0, elev));
	col = mix(col, mcol, mf);

	float final_rough = clamp(mix(rough_override - 0.10, rough_override + 0.14, tex_rgh * 0.6) * (1.0 - wet_base * 0.35), 0.16, 0.82);
	float final_metal = clamp(mix(metal_override * 0.7, metal_override * 1.25, tex_met * 0.4 + up_face * 0.3), 0.04, 0.78);

	ALBEDO = col;
	AO = clamp(1.0 - form_seam * 0.18 - under_face * 0.14, 0.58, 1.0);
	ROUGHNESS = clamp(mix(final_rough, 0.56, mf * 0.4), 0.16, 0.84);
	METALLIC = clamp(final_metal * (1.0 - mf * 0.35), 0.04, 0.78);
	SPECULAR = mix(0.56, 0.86, clamp(metal_override + 0.18, 0.0, 1.0));
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth * (1.0 - mf * 0.35);
}
