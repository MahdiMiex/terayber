shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Dedicated Weathered-Steel Arch Bridge PBR Shader.
// Replaces raw uniform solid-grey bridge boxes with real PaintedMetal001 normal/roughness/metalness
// in weathered battleship-grey painted structural steel (metallic ~0.68, roughness 0.32..0.58,
// normal_depth = 1.4), riveted steel plate paneling, rusted gusset plates at truss nodes,
// sunlit metallic edge highlights, and clean shadow receiving across the entire space-truss!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 steel_col : source_color = vec4(0.36, 0.41, 0.46, 1.0); // Weathered battleship-grey steel
uniform vec4 rust_col : source_color = vec4(0.28, 0.13, 0.07, 1.0);
uniform vec4 mist_low : source_color = vec4(0.64, 0.80, 0.92, 1.0);
uniform vec4 mist_high : source_color = vec4(0.54, 0.74, 0.90, 1.0);
uniform float tex_scale : hint_range(0.08, 2.0) = 0.32;
uniform float mist_strength : hint_range(0.0, 1.0) = 0.16;
uniform float normal_depth : hint_range(0.0, 3.0) = 1.40;
uniform float rust_intensity : hint_range(0.0, 1.0) = 0.42;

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
	float macro_n = fbm2(v_world_pos.xz * 0.12 + vec2(v_world_pos.y * 0.16, 4.2));

	// Riveted structural steel plate paneling (every 2.2m along chords/girders)
	vec2 panel_uv = fract(tri_uv * 0.45);
	float seam_x = 1.0 - smoothstep(0.014, 0.042, abs(panel_uv.x - 0.5));
	float seam_y = 1.0 - smoothstep(0.014, 0.042, abs(panel_uv.y - 0.5));
	float plate_seam = max(seam_x, seam_y);
	// Double rivet rows flanking gusset joints
	float rivet_band = 1.0 - smoothstep(0.02, 0.06, abs(abs(panel_uv.x - 0.5) - 0.09));
	float rivet_dots = 1.0 - smoothstep(0.18, 0.34, length(fract(panel_uv * 10.0) - 0.5));
	float rivets = rivet_band * rivet_dots;

	// Darker rusted joint gusset bands near truss node intervals + rain-drip weathering
	float gusset_band = 1.0 - smoothstep(0.06, 0.20, abs(fract(v_obj_pos.z * 0.16 + 0.5) - 0.5));
	float rust_n = fbm2(vec2(tri_uv.x * 0.9, tri_uv.y * 0.35) + vec2(11.4, 3.8));
	float rust_mask = clamp((gusset_band * 0.65 + smoothstep(0.50, 0.84, rust_n) * 0.60) * rust_intensity, 0.0, 0.72);

	// Sunlit metallic edge wear along flange corners
	float edge_wear = clamp(tex_met * 0.6 + smoothstep(0.68, 0.92, value_noise(tri_uv * 2.4)) * 0.35, 0.0, 0.75);

	vec3 col = steel_col.rgb * (0.52 + 0.74 * lum) * (0.84 + 0.30 * macro_n);
	col = mix(col, steel_col.rgb * 1.28, edge_wear * 0.25);
	col = mix(col, rust_col.rgb * (0.65 + 0.50 * lum), rust_mask * 0.72);
	col *= (1.0 - plate_seam * 0.42 - rivets * 0.28 - gusset_band * 0.16);

	// Underside shadow grime for deeper structural lattice contrast
	float under_grime = clamp(-v_world_normal.y, 0.0, 1.0);
	col *= mix(1.0, 0.66, under_grime * 0.65);

	// Restrained coastal depth perspective (keeps steel metallic & readable from crane boom!)
	float elev = max(0.0, v_world_pos.y + 2.6);
	float dist_z = max(0.0, -v_world_pos.z);
	float dist_m = smoothstep(125.0, 265.0, dist_z);
	float mf = clamp(dist_m * mist_strength, 0.0, 0.24);
	vec3 mcol = mix(mist_low.rgb, mist_high.rgb, smoothstep(4.0, 48.0, elev));
	col = mix(col, mcol, mf);

	float base_rough = clamp(mix(0.32, 0.58, tex_rgh * 0.72 + (1.0 - edge_wear) * 0.28), 0.30, 0.62);
	float final_rough = mix(base_rough, 0.84, rust_mask * 0.72);
	float final_metal = clamp(mix(0.68, 0.84, tex_met * 0.5 + edge_wear * 0.5) * (1.0 - rust_mask * 0.65), 0.20, 0.86);

	ALBEDO = col;
	AO = clamp(1.0 - plate_seam * 0.40 - gusset_band * 0.24, 0.36, 1.0);
	ROUGHNESS = clamp(mix(final_rough, 0.68, mf * 0.5), 0.28, 0.90);
	METALLIC = clamp(final_metal * (1.0 - mf * 0.35), 0.16, 0.86);
	SPECULAR = 0.74;
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth * (1.0 - mf * 0.35);
}
