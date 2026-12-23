shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Grand Sunlit Silver-Steel Arch Bridge PBR Shader.
// Bright sunlit light silver-slate painted structural steel (Sydney / Shanghai monumental arch finish!):
// crisp bright silver-white sunlit upper/front faces contrasting cleanly against cool cerulean sky-lit
// shadow faces, real PaintedMetal001 riveted plate normal detail, metallic specular highlights along
// steel chords, restrained subtle joint weathering, and sharp shadow depth across the truss lattice!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 steel_col : source_color = vec4(0.62, 0.69, 0.76, 1.0);  // Sunlit light silver-slate structural steel
uniform vec4 shadow_sky_col : source_color = vec4(0.42, 0.56, 0.74, 1.0); // Cool cerulean sky-lit shadow face tint
uniform vec4 rust_col : source_color = vec4(0.38, 0.22, 0.14, 1.0);
uniform vec4 mist_low : source_color = vec4(0.70, 0.84, 0.95, 1.0);
uniform vec4 mist_high : source_color = vec4(0.58, 0.78, 0.94, 1.0);
uniform vec3 sun_dir = vec3(0.7404, 0.4703, 0.4803);
uniform float tex_scale : hint_range(0.08, 2.0) = 0.30;
uniform float mist_strength : hint_range(0.0, 1.0) = 0.14;
uniform float normal_depth : hint_range(0.0, 3.0) = 1.25;
uniform float rust_intensity : hint_range(0.0, 1.0) = 0.14;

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
	float macro_n = fbm2(v_world_pos.xz * 0.10 + vec2(v_world_pos.y * 0.14, 4.2));

	// Crisp riveted structural steel plate paneling along chords & girders
	vec2 panel_uv = fract(tri_uv * 0.42);
	float seam_x = 1.0 - smoothstep(0.012, 0.036, abs(panel_uv.x - 0.5));
	float seam_y = 1.0 - smoothstep(0.012, 0.036, abs(panel_uv.y - 0.5));
	float plate_seam = max(seam_x, seam_y);
	float rivet_band = 1.0 - smoothstep(0.018, 0.052, abs(abs(panel_uv.x - 0.5) - 0.09));
	float rivet_dots = 1.0 - smoothstep(0.18, 0.34, length(fract(panel_uv * 10.0) - 0.5));
	float rivets = rivet_band * rivet_dots;

	// Subtle coastal joint patina at truss gussets (clean, never muddy brown!)
	float gusset_band = 1.0 - smoothstep(0.05, 0.16, abs(fract(v_obj_pos.z * 0.15 + 0.5) - 0.5));
	float rust_n = fbm2(vec2(tri_uv.x * 0.8, tri_uv.y * 0.35) + vec2(11.4, 3.8));
	float rust_mask = clamp((gusset_band * 0.52 + smoothstep(0.58, 0.88, rust_n) * 0.48) * rust_intensity, 0.0, 0.32);

	// Bright sunlit silver-white upper/front chord highlight vs cool cerulean sky-lit shadow faces!
	vec3 sdir = normalize(sun_dir);
	float sun_face = clamp(dot(wn, sdir) * 0.5 + 0.5, 0.0, 1.0);
	float up_face = clamp(wn.y, 0.0, 1.0);
	float under_face = clamp(-wn.y, 0.0, 1.0);

	vec3 base_silver = steel_col.rgb * (0.72 + 0.32 * lum) * (0.90 + 0.18 * macro_n);
	// Crisp sunlit silver-steel upper/front catch (zero white highlight clipping!)
	vec3 lit_silver = mix(base_silver, vec3(0.84, 0.89, 0.94), clamp(up_face * 0.28 + sun_face * 0.14, 0.0, 0.36));
	// Cool cerulean sky-lit contrast on shaded sides & undersides of the truss lattice
	vec3 col = mix(base_silver * shadow_sky_col.rgb * 1.12, lit_silver, smoothstep(0.22, 0.78, sun_face));
	col = mix(col, col * vec3(0.66, 0.76, 0.88), under_face * 0.55);

	// Subtle joint patina & crisp dark plate seam/rivet micro-contrast
	col = mix(col, rust_col.rgb * (0.80 + 0.35 * lum), rust_mask * 0.48);
	col *= (1.0 - plate_seam * 0.24 - rivets * 0.16 - gusset_band * 0.08);

	// Graceful bright coastal atmospheric aerial perspective
	float elev = max(0.0, v_world_pos.y + 2.6);
	float dist_z = max(0.0, -v_world_pos.z);
	float dist_m = smoothstep(115.0, 260.0, dist_z);
	float mf = clamp(dist_m * mist_strength, 0.0, 0.22);
	vec3 mcol = mix(mist_low.rgb, mist_high.rgb, smoothstep(4.0, 56.0, elev));
	col = mix(col, mcol, mf);

	float final_rough = clamp(mix(0.28, 0.46, tex_rgh * 0.65 + rust_mask * 0.85), 0.24, 0.74);
	float final_metal = clamp(mix(0.48, 0.68, tex_met * 0.55 + up_face * 0.35) * (1.0 - rust_mask * 0.55), 0.24, 0.74);

	ALBEDO = col;
	AO = clamp(1.0 - plate_seam * 0.30 - gusset_band * 0.16 - under_face * 0.18, 0.48, 1.0);
	ROUGHNESS = clamp(mix(final_rough, 0.58, mf * 0.45), 0.24, 0.82);
	METALLIC = clamp(final_metal * (1.0 - mf * 0.30), 0.18, 0.74);
	SPECULAR = 0.82;
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth * (1.0 - mf * 0.35);
}
