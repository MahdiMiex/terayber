shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Visual Rescue Overhaul 1 — Cloudhaven Twilight Machiya Architecture PBR Shader.
// Charred Shou Sugi Ban cedar, aged Shikkui plaster with rainwater weathering, rich glossy
// vermilion cinnabar lacquer, and luminous golden-amber Shoji screens with interior silhouette hints!
//
// surface_mode:
//   0 = Weathered charred Shou Sugi Ban / warm cedar timber framing & deck planks
//   1 = Warm glowing rice-paper Shoji Kumiko lattice screen with interior silhouette shadows
//   2 = Legacy Kawara fallback
//   3 = Real-textured Machiya aged Shikkui plaster + charred cedar beams & Koshi lattice
//   4 = Sacred glossy vermilion cinnabar lacquered wood (Torii gates, Taikobashi bridge, rails)

uniform int surface_mode : hint_range(0, 4) = 0;
uniform sampler2D plaster_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D plaster_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D plaster_rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform bool use_plaster_textures = false;

uniform vec4 primary_color : source_color = vec4(0.24, 0.16, 0.11, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.11, 0.07, 0.05, 1.0);
uniform vec4 shoji_glow_color : source_color = vec4(1.0, 0.72, 0.34, 1.0);
uniform float shoji_glow_energy : hint_range(0.0, 3.5) = 1.45;
uniform float pattern_scale : hint_range(0.1, 6.0) = 1.0;
uniform float weathering : hint_range(0.0, 1.0) = 0.28;
uniform float moss_amount : hint_range(0.0, 1.0) = 0.08;
uniform float mobile_fast_shader : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise_lut : filter_linear_mipmap, repeat_enable;

varying vec3 v_world_pos;
varying vec3 v_world_norm;
varying vec2 v_uv;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise2d(p);
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_uv = UV;
}

void fragment() {
	vec3 an = abs(v_world_norm);
	vec2 proj = vec2(v_world_pos.x, -v_world_pos.y);
	if (an.y > an.x && an.y > an.z) {
		proj = v_world_pos.xz;
	} else if (an.x > an.z) {
		proj = vec2(v_world_pos.z, -v_world_pos.y);
	}
	vec2 puv = proj * pattern_scale;

	vec3 albedo = primary_color.rgb;
	float rough = 0.68;
	float metal = 0.02;
	float spec = 0.44;
	vec3 emit = vec3(0.0);
	bool used_tex_normal = false;
	vec3 out_normal = vec3(0.5, 0.5, 1.0);
	float bump_h = 0.0;

	if (surface_mode == 0 || surface_mode == 4) {
		float grain;
		float micro_fiber;
		float damp_n;
		if (mobile_fast_shader > 0.5) {
			vec4 lut_w = texture(noise_lut, vec2(puv.x * 0.24, puv.y * 1.45));
			grain = mix(0.20, 0.82, lut_w.g);
			micro_fiber = mix(0.18, 0.82, lut_w.b);
			damp_n = mix(0.20, 0.85, texture(noise_lut, v_world_pos.xy * 0.042).a);
		} else {
			float warp = fbm(puv * vec2(1.2, 0.8)) * 0.36;
			grain = fbm(vec2(puv.x * 1.9 + warp, puv.y * 13.5));
			micro_fiber = noise2d(vec2(puv.x * 5.0, puv.y * 42.0));
			damp_n = surface_mode == 4 ? 0.0 : fbm(v_world_pos.xy * 0.25);
		}
		float plank_id = floor(puv.x * 2.5);
		float plank_tone = (hash21(vec2(plank_id, 3.7)) - 0.5) * 0.14;
		float plank_f = abs(fract(puv.x * 2.5) - 0.5);
		float plank_seam = smoothstep(0.456, 0.494, plank_f);
		float plank_bevel = 1.0 - smoothstep(0.40, 0.46, plank_f);

		float wood_mix = clamp(grain * 0.64 + micro_fiber * 0.36 + plank_tone, 0.0, 1.0);
		albedo = mix(secondary_color.rgb, primary_color.rgb, wood_mix);
		albedo *= (0.90 + 0.14 * plank_bevel);
		albedo = mix(albedo, secondary_color.rgb * 0.42, plank_seam * 0.72);

		if (surface_mode == 4) {
			// Rich satin-glossy cinnabar vermilion lacquer catching golden lantern & blue twilight speculars!
			rough = mix(0.22, 0.44, weathering * 0.45 + plank_seam * 0.38);
			metal = 0.08;
			spec = 0.74;
		} else {
			// Oiled/damp charred Shou Sugi Ban cedar with subtle specular catchlights on wood ridges
			float damp = smoothstep(0.55, 0.85, damp_n) * 0.20;
			rough = clamp(mix(0.48, 0.76, 1.0 - wood_mix * 0.45) - damp, 0.28, 0.84);
			metal = 0.04;
			spec = 0.48 + damp * 0.35;
		}
		bump_h = wood_mix * 0.38 + plank_bevel * 0.22 - plank_seam * 0.72;
	} else if (surface_mode == 1) {
		// Dark-cedar Kumiko lattice Shoji screen with rich glowing warm amber lantern interior & silhouette hints!
		vec2 grid = v_uv * vec2(4.0, 5.0) * pattern_scale;
		vec2 gf = abs(fract(grid) - 0.5);
		float mullion_x = smoothstep(0.415, 0.468, gf.x);
		float mullion_y = smoothstep(0.425, 0.478, gf.y);
		vec2 edge = abs(v_uv - 0.5);
		float outer_frame = max(smoothstep(0.438, 0.482, edge.x), smoothstep(0.438, 0.482, edge.y));
		float wood_mask = clamp(max(max(mullion_x, mullion_y), outer_frame), 0.0, 1.0);

		float seed = hash21(floor(v_world_pos.xz * 0.35));
		float fiber;
		float sil_wave;
		if (mobile_fast_shader > 0.5) {
			vec4 lut_s = texture(noise_lut, v_uv * 0.42 + vec2(seed, 0.17));
			fiber = mix(0.22, 0.82, lut_s.b);
			sil_wave = mix(0.20, 0.82, lut_s.r);
		} else {
			fiber = fbm(v_uv * 20.0 + v_world_pos.xy * 1.1);
			sil_wave = fbm(vec2(v_uv.x * 3.4 + seed * 9.0, v_uv.y * 2.6));
		}
		vec2 lantern_center = vec2(0.42 + seed * 0.18, 0.54 + fract(seed * 7.3) * 0.14);
		float lantern_dist = length((v_uv - lantern_center) * vec2(1.05, 1.32));
		float lantern_falloff = exp(-lantern_dist * lantern_dist * 2.15);

		// Subtle interior room silhouette shadow (shelf / screen / hanging lantern shadow cast onto rice paper)
		float interior_sil = smoothstep(0.48, 0.74, sil_wave) * smoothstep(0.18, 0.82, v_uv.y) * 0.50;

		float warm_var = clamp((0.26 + 0.74 * lantern_falloff) * (1.0 - interior_sil), 0.14, 1.0);
		float gentle_flicker = 0.94 + 0.06 * sin(TIME * 2.6 + v_world_pos.x * 1.7 + v_world_pos.y * 0.8);

		vec3 paper_edge = mix(vec3(0.32, 0.18, 0.10), shoji_glow_color.rgb * 0.56, 0.38);
		vec3 paper_core = mix(shoji_glow_color.rgb * 0.92, vec3(0.98, 0.74, 0.36), 0.42);
		vec3 paper_col = mix(paper_edge, paper_core, warm_var) * (0.86 + 0.16 * fiber);
		vec3 frame_col = secondary_color.rgb * (0.62 + 0.24 * fiber);

		albedo = mix(paper_col, frame_col, wood_mask);
		rough = mix(0.62, 0.82, wood_mask);
		emit = mix(shoji_glow_color.rgb * 0.76, vec3(0.98, 0.68, 0.28), lantern_falloff * 0.48)
			* (1.0 - wood_mask) * shoji_glow_energy * warm_var * gentle_flicker;
		bump_h = wood_mask * 0.80 + fiber * 0.08;
	} else if (surface_mode == 3 && use_plaster_textures) {
		// Real 512x512 seamless aged Machiya Shikkui plaster + charred Shou Sugi Ban cedar + Koshi lattice!
		vec2 tuv = proj * (0.24 * pattern_scale);
		vec3 tex_a = texture(plaster_albedo_tex, tuv).rgb;
		vec3 tex_n = texture(plaster_normal_tex, tuv).rgb;
		float tex_r = texture(plaster_rough_tex, tuv).r;
		float macro = mobile_fast_shader > 0.5
			? mix(0.20, 0.82, texture(noise_lut, v_world_pos.xy * 0.042 + vec2(0.21, 0.53)).g)
			: fbm(v_world_pos.xy * 0.24 + vec2(3.1, 7.4));
		albedo = tex_a * primary_color.rgb * (0.86 + 0.22 * macro);
		rough = clamp(tex_r, 0.38, 0.92);
		metal = 0.02;
		spec = 0.42;
		out_normal = tex_n;
		used_tex_normal = true;
	} else {
		float plaster = mobile_fast_shader > 0.5
			? mix(0.20, 0.82, texture(noise_lut, puv * 0.32).g)
			: fbm(puv * 2.6);
		vec3 wall_col = mix(primary_color.rgb * 0.80, primary_color.rgb * 1.02, plaster);
		vec2 beam_uv = vec2(puv.x * 0.48, puv.y * 0.52);
		vec2 bf = abs(fract(beam_uv) - 0.5);
		float beam_m = clamp(max(smoothstep(0.45, 0.485, bf.x), smoothstep(0.46, 0.492, bf.y)), 0.0, 1.0);
		albedo = mix(wall_col, secondary_color.rgb, beam_m);
		rough = mix(0.84, 0.54, beam_m);
		bump_h = beam_m * 0.72 + plaster * 0.16;
	}

	ALBEDO = albedo;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emit;

	if (used_tex_normal) {
		NORMAL_MAP = out_normal;
		NORMAL_MAP_DEPTH = 1.35;
	} else {
		float dx = dFdx(bump_h) * 4.2;
		float dy = dFdy(bump_h) * 4.2;
		NORMAL_MAP = normalize(vec3(-dx, -dy, 1.0)) * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 0.82;
	}
}
