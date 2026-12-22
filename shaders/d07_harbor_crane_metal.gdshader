shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Real ambientCG PaintedMetal001 Industrial Weathered Golden-Ochre Gantry Crane PBR Shader.
// Eliminates flat neon yellow completely! Drives strong NormalGL relief (1.6), rich metallic specular
// highlights, bolted structural plate seams, oil/grease weathering near trolley joints & undersides,
// bare-steel chipped edges, and crisp weathered hazard chevrons at base feet!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 crane_paint_tint : source_color = vec4(0.788, 0.580, 0.133, 1.0); // Realistic weathered ochre #c99422
uniform float tex_scale : hint_range(0.15, 2.5) = 0.56;
uniform float hazard_band_strength : hint_range(0.0, 1.0) = 0.0;
uniform float hazard_band_y : hint_range(0.0, 16.0) = 1.1;
uniform float hazard_band_half_h : hint_range(0.1, 1.5) = 0.65;
uniform float normal_depth : hint_range(0.0, 3.0) = 1.60;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_obj_pos;
varying vec3 v_local_normal;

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

float fbm2(vec2 p) {
	float v = 0.0;
	const mat2 R = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	v += 0.55 * value_noise(p);
	p = R * p * 2.1 + vec2(7.3, 4.1);
	v += 0.30 * value_noise(p);
	p = R * p * 2.05 + vec2(3.1, 11.9);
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
	float macro_n = fbm2(v_world_pos.xy * 0.28 + vec2(v_world_pos.z * 0.22, 9.2));

	// Bolted structural steel plate seams every 1.6m along girders & legs
	vec2 plate_uv = fract(tri_uv * 0.625);
	float seam_x = 1.0 - smoothstep(0.012, 0.035, abs(plate_uv.x - 0.5));
	float seam_y = 1.0 - smoothstep(0.012, 0.035, abs(plate_uv.y - 0.5));
	float plate_seam = max(seam_x, seam_y);
	// Subtle rivet line parallel to plate seams
	float rivet_row = (1.0 - smoothstep(0.02, 0.055, abs(plate_uv.x - 0.42))) * (1.0 - smoothstep(0.18, 0.34, length(fract(plate_uv * 8.0) - 0.5)));

	// Realistic weathered industrial golden-ochre enamel + chipped bare-steel scratches
	vec3 painted = crane_paint_tint.rgb * (0.48 + 0.66 * lum) * (0.84 + 0.30 * macro_n);
	vec3 bare_steel = vec3(0.32, 0.36, 0.40) * (0.72 + 0.55 * lum);
	float chip_mask = clamp(tex_met * 0.72 + smoothstep(0.70, 0.90, value_noise(tri_uv * 3.8)) * 0.28, 0.0, 0.75);
	vec3 col = mix(painted, bare_steel, chip_mask * 0.62);

	// Oil, hydraulic grease & rust weathering near trolley boom heights (Y ~ 15..19.5m) & lower bogie joints!
	float boom_joint_band = exp(-pow((v_world_pos.y - 17.4) / 2.2, 2.0));
	float lower_grime = 1.0 - smoothstep(0.0, 3.8, v_world_pos.y);
	float underside_grime = clamp(-v_world_normal.y, 0.0, 1.0) * 0.45;
	float grease_n = fbm2(vec2(tri_uv.x * 1.4, tri_uv.y * 0.55) + vec2(3.7, 8.2));
	float grease_mask = clamp((boom_joint_band * 0.55 + lower_grime * 0.60 + underside_grime) * smoothstep(0.36, 0.78, grease_n), 0.0, 0.72);
	col = mix(col, vec3(0.10, 0.09, 0.08), grease_mask * 0.72);
	col *= (1.0 - plate_seam * 0.38 - rivet_row * 0.22);

	// Weathered yellow-and-black hazard chevrons on crane feet & collision bumpers
	float haz_w = (1.0 - smoothstep(hazard_band_half_h * 0.76, hazard_band_half_h, abs(v_world_pos.y - hazard_band_y))) * hazard_band_strength;
	if (haz_w > 0.01) {
		float stripe = step(0.48, fract((tri_uv.x + tri_uv.y) * 1.95));
		vec3 haz_col = mix(vec3(0.06, 0.07, 0.08), crane_paint_tint.rgb * 1.02, stripe);
		col = mix(col, haz_col * (0.72 + 0.34 * lum), haz_w * 0.92);
	}

	// Crisp metallic crane enamel speculars contrasting with oily matte grease & scuffed paint
	float final_rough = clamp(mix(tex_rgh * 0.62 + 0.14, 0.24, chip_mask * 0.55), 0.22, 0.72);
	final_rough = mix(final_rough, 0.58, grease_mask * 0.65);
	float final_metal = clamp(mix(0.48, 0.88, tex_met * 0.65 + chip_mask * 0.35) * (1.0 - haz_w * 0.45 - grease_mask * 0.45), 0.18, 0.88);

	ALBEDO = col;
	AO = clamp(1.0 - plate_seam * 0.38 - grease_mask * 0.25, 0.38, 1.0);
	ROUGHNESS = final_rough;
	METALLIC = final_metal;
	SPECULAR = 0.66;
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth;
}
