shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Real ambientCG CorrugatedSteel009 + CorrugatedSteel008C Blended PBR Container Shader.
// Metric object-space UVs guarantee razor-sharp vertical corrugated ribs aligned 1:1 with tangent space
// on BOTH straight AND 3/4-angled receding finger piers & cargo ships!
// Blends CorrugatedSteel008C rust patches via world-space noise mask + vertical rust streaks, darkened
// structural corner-frame beams & corner castings, metallic specular contrast & painted cargo stencils!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

// Secondary real scanned ambientCG CorrugatedSteel008C rust pack blended via world-space weathering mask
uniform sampler2D rust_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rust_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rust_rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 container_tint : source_color = vec4(0.56, 0.15, 0.17, 1.0);
uniform vec4 stripe_color : source_color = vec4(0.84, 0.82, 0.76, 1.0);
uniform float tex_scale : hint_range(0.15, 2.5) = 0.62;
uniform float rotate_uv_90 : hint_range(0.0, 1.0) = 1.0;
uniform float rust_grime : hint_range(0.0, 1.0) = 0.36;
uniform float enable_stencil_band : hint_range(0.0, 1.0) = 0.85;
uniform float normal_depth : hint_range(0.0, 3.0) = 2.00;

varying vec3 v_world_pos;
varying vec3 v_obj_pos;
varying vec3 v_local_pos;
varying vec3 v_local_normal;
varying vec3 v_box_half;

float hash21(vec2 p) {
	p = fract(p * vec2(173.41, 419.27));
	p += dot(p, p + 37.91);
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
	p = R * p * 2.1 + vec2(4.7, 9.3);
	v += 0.30 * value_noise(p);
	p = R * p * 2.05 + vec2(11.1, 3.7);
	v += 0.15 * value_noise(p);
	return v;
}

void vertex() {
	vec3 scl = vec3(
		length(MODEL_MATRIX[0].xyz),
		length(MODEL_MATRIX[1].xyz),
		length(MODEL_MATRIX[2].xyz)
	);
	v_local_pos = VERTEX;
	v_obj_pos = VERTEX * scl;
	v_local_normal = normalize(NORMAL);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Estimate container half-extents for procedural corner-frame rails & corner castings
	v_box_half = max(abs(v_obj_pos), vec3(1.1, 1.2, 1.1));
}

void fragment() {
	vec3 ln = abs(v_local_normal);
	vec2 proj_uv;
	vec2 face_edge_d;
	bool is_side_wall = false;
	bool is_top = false;
	if (ln.y >= ln.x && ln.y >= ln.z) {
		proj_uv = v_obj_pos.xz;
		face_edge_d = vec2(abs(abs(v_obj_pos.x) - v_box_half.x), abs(abs(v_obj_pos.z) - v_box_half.z));
		is_top = true;
	} else if (ln.x >= ln.z) {
		proj_uv = vec2(v_obj_pos.z, v_obj_pos.y);
		face_edge_d = vec2(abs(abs(v_obj_pos.z) - v_box_half.z), abs(abs(v_obj_pos.y) - v_box_half.y));
		is_side_wall = true;
	} else {
		proj_uv = vec2(v_obj_pos.x, v_obj_pos.y);
		face_edge_d = vec2(abs(abs(v_obj_pos.x) - v_box_half.x), abs(abs(v_obj_pos.y) - v_box_half.y));
		is_side_wall = true;
	}

	vec2 uv = proj_uv * tex_scale;
	if (rotate_uv_90 > 0.5 && is_side_wall) {
		uv = vec2(uv.y, uv.x);
	}

	vec3 tex_alb = texture(albedo_tex, uv).rgb;
	vec3 tex_nrm = texture(normal_tex, uv).rgb;
	if (rotate_uv_90 > 0.5 && is_side_wall) {
		tex_nrm = vec3(tex_nrm.y, 1.0 - tex_nrm.x, tex_nrm.z);
	}
	float tex_rgh = texture(rough_tex, uv).r;
	float tex_met = texture(metal_tex, uv).r;
	float tex_ao = texture(ao_tex, uv).r;

	// Sample real ambientCG CorrugatedSteel008C rust pack in world-offset UVs
	vec2 rust_uv = proj_uv * (tex_scale * 0.92) + vec2(0.17, 0.31);
	vec3 rust_alb = texture(rust_albedo_tex, rust_uv).rgb;
	vec3 rust_nrm = texture(rust_normal_tex, rust_uv).rgb;
	float rust_rgh = texture(rust_rough_tex, rust_uv).r;

	// Crisp ribbed luminance preserving deep corrugated valleys & sunlit ridges
	float lum = dot(tex_alb, vec3(0.299, 0.587, 0.114));
	float rib_contrast = mix(0.42, 1.24, clamp(lum * 1.15, 0.0, 1.0));
	// Per-container subtle industrial weathering variation using world position
	float macro_wear = fbm2(v_world_pos.xz * 0.24 + vec2(v_world_pos.y * 0.18, 4.3));
	vec3 painted = container_tint.rgb * rib_contrast * mix(0.84, 1.12, macro_wear);

	// World-space rust blend mask + vertical rust drip streaks from roof eaves & bottom rails
	float bot_rail_t = 1.0 - smoothstep(-1.26, -0.45, v_obj_pos.y);
	float top_drip_t = smoothstep(0.65, 1.24, v_obj_pos.y);
	float vert_drip = fbm2(vec2(proj_uv.x * 1.85 + v_world_pos.x * 0.15, proj_uv.y * 0.28 + 3.1));
	float patch_noise = fbm2(v_world_pos.xz * 0.42 + vec2(v_world_pos.y * 0.35, 9.2));
	float rust_blend = clamp(
		smoothstep(0.44, 0.78, patch_noise) * rust_grime * 0.95
		+ smoothstep(0.48, 0.82, vert_drip) * (bot_rail_t * 0.78 + top_drip_t * 0.42 + 0.18) * rust_grime * 1.15,
		0.0, 0.76
	);

	// Authentic dark iron-oxide weathered steel blending real CorrugatedSteel008C texture detail!
	float rust_lum = dot(rust_alb, vec3(0.299, 0.587, 0.114));
	vec3 oxide_col = mix(vec3(0.24, 0.10, 0.055), rust_alb * vec3(0.62, 0.36, 0.24), 0.55) * (0.65 + 0.55 * rust_lum);
	vec3 col = mix(painted, oxide_col, rust_blend);
	vec3 blended_nrm = normalize(mix(tex_nrm * 2.0 - 1.0, rust_nrm * 2.0 - 1.0, rust_blend * 0.65)) * 0.5 + 0.5;

	// Darkened structural perimeter steel frame rails & heavy corner castings (gives unmistakable box-frame depth!)
	float frame_mask = 0.0;
	if (is_side_wall) {
		float top_rail = smoothstep(1.06, 1.18, abs(v_obj_pos.y));
		float corner_cast = smoothstep(1.00, 1.14, abs(v_obj_pos.y)) * (1.0 - smoothstep(0.22, 0.34, face_edge_d.x));
		float side_post = 1.0 - smoothstep(0.10, 0.18, face_edge_d.x);
		frame_mask = clamp(max(max(top_rail * 0.75, side_post * 0.80), corner_cast), 0.0, 1.0);
		col = mix(col, col * vec3(0.46, 0.48, 0.52), frame_mask * 0.78);
	}

	// Weathered darkened container roof with standing rain streaks & salt crust
	if (is_top) {
		float roof_stain = fbm2(v_world_pos.xz * 0.52 + vec2(11.4, 3.2));
		col = mix(col * vec3(0.62, 0.64, 0.67), vec3(0.18, 0.14, 0.12) * (0.6 + 0.5 * lum), smoothstep(0.42, 0.78, roof_stain) * 0.54);
	}

	// Crisp maritime shipping line stripe & container serial stencil code blocks
	float stencil_mask = 0.0;
	if (is_side_wall && enable_stencil_band > 0.05) {
		// Horizontal company livery stripe
		float band = 1.0 - smoothstep(0.08, 0.12, abs(v_obj_pos.y - 0.54));
		float chip = smoothstep(0.24, 0.58, value_noise(proj_uv * 2.8 + vec2(v_world_pos.x * 0.2)));
		// Segmented cargo ID stencil blocks in upper-right corner (MSC/MAERSK/EVERGREEN style!)
		float code_y = 1.0 - smoothstep(0.06, 0.095, abs(v_obj_pos.y - 0.86));
		float code_cells = step(0.32, fract(proj_uv.x * 2.2)) * step(0.15, hash21(floor(vec2(proj_uv.x * 2.2, v_world_pos.x * 0.1))));
		float code_zone = smoothstep(0.25, 0.55, sin(proj_uv.x * 0.55 + v_world_pos.x * 0.3));
		stencil_mask = clamp((band * 0.75 + code_y * code_cells * code_zone * 0.90) * chip * enable_stencil_band, 0.0, 1.0) * (1.0 - frame_mask);
		col = mix(col, stripe_color.rgb * (0.68 + 0.38 * lum), stencil_mask * 0.80);
	}

	// Ground contact grime along container bottom edge
	col *= mix(0.68, 1.0, smoothstep(-1.32, -0.68, v_obj_pos.y));

	// Rich Glossy-vs-Matte Painted Steel PBR Response:
	// Painted ribs = metallic 0.55..0.72, roughness 0.28..0.54; Rusted pockets = metallic 0.18, roughness 0.76..0.92!
	float paint_rough = clamp(mix(0.28, 0.64, tex_rgh * 0.72 + (1.0 - macro_wear) * 0.28), 0.26, 0.68);
	float final_rough = mix(paint_rough, clamp(rust_rgh * 0.5 + 0.44, 0.72, 0.94), rust_blend);
	final_rough = mix(final_rough, 0.52, frame_mask * 0.65);

	float paint_metal = clamp(mix(0.55, 0.75, tex_met * 0.65 + macro_wear * 0.35), 0.50, 0.78);
	float final_metal = mix(paint_metal, 0.16, rust_blend);
	final_metal = mix(final_metal, 0.30, stencil_mask * 0.7);

	ALBEDO = col;
	AO = clamp(mix(0.36, 1.0, tex_ao) * (1.0 - frame_mask * 0.25), 0.28, 1.0);
	ROUGHNESS = final_rough;
	METALLIC = final_metal;
	SPECULAR = 0.62;
	NORMAL_MAP = blended_nrm;
	NORMAL_MAP_DEPTH = normal_depth * (1.0 - frame_mask * 0.45);
}
