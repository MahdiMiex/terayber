shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Fix Pass B — Cloudhaven Japanese Machiya Architecture Shader.
// Samples real seamless 512x512 Machiya Shikkui plaster + dark-cedar timber PBR maps for walls,
// paired with fine dark/warm cedar wood, luminous golden Shoji screens, and vivid cinnabar vermilion lacquer.
//
// surface_mode:
//   0 = Finely grained cedar timber framing & deck planks
//   1 = Warm glowing rice-paper Shoji Kumiko lattice screen
//   2 = Legacy Kawara fallback (dedicated sanctuary_kawara_roof.gdshader used for roofs)
//   3 = Real-textured Machiya white Shikkui lime plaster + dark-cedar beams & Koshi lattice
//   4 = Sacred vermilion cinnabar lacquered wood (Torii gates, Taikobashi drum bridge, balustrades)

uniform int surface_mode : hint_range(0, 4) = 0;
uniform sampler2D plaster_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D plaster_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D plaster_rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform bool use_plaster_textures = false;

uniform vec4 primary_color : source_color = vec4(0.32, 0.21, 0.14, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.18, 0.11, 0.08, 1.0);
uniform vec4 shoji_glow_color : source_color = vec4(1.0, 0.82, 0.48, 1.0);
uniform float shoji_glow_energy : hint_range(0.0, 2.5) = 0.78;
uniform float pattern_scale : hint_range(0.1, 6.0) = 1.0;
uniform float weathering : hint_range(0.0, 1.0) = 0.20;
uniform float moss_amount : hint_range(0.0, 1.0) = 0.08;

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
	float rough = 0.72;
	float metal = 0.02;
	float spec = 0.38;
	vec3 emit = vec3(0.0);
	bool used_tex_normal = false;
	vec3 out_normal = vec3(0.5, 0.5, 1.0);
	float bump_h = 0.0;

	if (surface_mode == 0 || surface_mode == 4) {
		// Rich oiled cedar wood or vibrant Ghibli cinnabar-vermilion lacquer
		float warp = fbm(puv * vec2(1.2, 0.8)) * 0.36;
		float grain = fbm(vec2(puv.x * 1.8 + warp, puv.y * 12.5));
		float micro_fiber = noise2d(vec2(puv.x * 4.5, puv.y * 38.0));
		float plank_id = floor(puv.x * 2.4);
		float plank_tone = (hash21(vec2(plank_id, 3.7)) - 0.5) * 0.11;
		float plank_f = abs(fract(puv.x * 2.4) - 0.5);
		float plank_seam = smoothstep(0.458, 0.494, plank_f);
		float plank_bevel = 1.0 - smoothstep(0.41, 0.46, plank_f);

		float wood_mix = clamp(grain * 0.65 + micro_fiber * 0.35 + plank_tone, 0.0, 1.0);
		albedo = mix(secondary_color.rgb, primary_color.rgb, wood_mix);
		albedo *= (0.95 + 0.08 * plank_bevel);
		albedo = mix(albedo, secondary_color.rgb * 0.52, plank_seam * 0.62);

		if (surface_mode == 4) {
			// Crisp vibrant Ghibli vermilion cinnabar lacquer that POPS against cerulean sky!
			rough = mix(0.28, 0.50, weathering * 0.45 + plank_seam * 0.32);
			metal = 0.06;
			spec = 0.58;
		} else {
			rough = mix(0.62, 0.82, 1.0 - wood_mix * 0.42);
			metal = 0.02;
			spec = 0.36;
		}
		bump_h = wood_mix * 0.30 + plank_bevel * 0.18 - plank_seam * 0.60;
	} else if (surface_mode == 1) {
		// Crisp dark-cedar Kumiko lattice Shoji screen with cozy sunlit amber rice-paper glow
		vec2 grid = v_uv * vec2(4.0, 5.0) * pattern_scale;
		vec2 gf = abs(fract(grid) - 0.5);
		float mullion_x = smoothstep(0.415, 0.468, gf.x);
		float mullion_y = smoothstep(0.425, 0.478, gf.y);
		vec2 edge = abs(v_uv - 0.5);
		float outer_frame = max(smoothstep(0.438, 0.482, edge.x), smoothstep(0.438, 0.482, edge.y));
		float wood_mask = clamp(max(max(mullion_x, mullion_y), outer_frame), 0.0, 1.0);

		float fiber = fbm(v_uv * 18.0 + v_world_pos.xy * 1.2);
		float lantern_dist = length((v_uv - vec2(0.5, 0.58)) * vec2(1.05, 1.28));
		float lantern_falloff = exp(-lantern_dist * lantern_dist * 1.85);
		float warm_var = clamp(0.46 + 0.54 * lantern_falloff, 0.35, 1.0);
		float gentle_flicker = 0.96 + 0.04 * sin(TIME * 2.2 + v_world_pos.x * 1.7 + v_world_pos.y * 0.6);

		vec3 paper_edge = mix(vec3(0.94, 0.86, 0.72), shoji_glow_color.rgb, 0.32);
		vec3 paper_core = mix(shoji_glow_color.rgb, vec3(1.0, 0.96, 0.84), 0.48);
		vec3 paper_col = mix(paper_edge, paper_core, warm_var) * (0.93 + 0.10 * fiber);
		vec3 frame_col = secondary_color.rgb * (0.82 + 0.22 * fiber);

		albedo = mix(paper_col, frame_col, wood_mask);
		rough = mix(0.60, 0.80, wood_mask);
		emit = mix(shoji_glow_color.rgb * 0.78, vec3(1.0, 0.92, 0.68), lantern_falloff * 0.50)
			* (1.0 - wood_mask) * shoji_glow_energy * warm_var * gentle_flicker;
		bump_h = wood_mask * 0.70 + fiber * 0.06;
	} else if (surface_mode == 3 && use_plaster_textures) {
		// Real 512x512 seamless Machiya Shikkui cream-white plaster + dark cedar beam framing + Koshi lattice!
		vec2 tuv = proj * (0.24 * pattern_scale);
		vec3 tex_a = texture(plaster_albedo_tex, tuv).rgb;
		vec3 tex_n = texture(plaster_normal_tex, tuv).rgb;
		float tex_r = texture(plaster_rough_tex, tuv).r;
		float macro = noise2d(v_world_pos.xy * 0.22 + vec2(3.1, 7.4));
		albedo = tex_a * primary_color.rgb * (0.96 + 0.08 * macro);
		rough = clamp(tex_r, 0.48, 0.94);
		metal = 0.01;
		spec = 0.34;
		out_normal = tex_n;
		used_tex_normal = true;
	} else {
		// Fallback bright Shikkui plaster wall with cedar framing
		float plaster = fbm(puv * 2.4);
		vec3 wall_col = mix(primary_color.rgb * 0.90, primary_color.rgb * 1.02, plaster);
		vec2 beam_uv = vec2(puv.x * 0.48, puv.y * 0.52);
		vec2 bf = abs(fract(beam_uv) - 0.5);
		float beam_m = clamp(max(smoothstep(0.45, 0.485, bf.x), smoothstep(0.46, 0.492, bf.y)), 0.0, 1.0);
		albedo = mix(wall_col, secondary_color.rgb, beam_m);
		rough = mix(0.84, 0.68, beam_m);
		bump_h = beam_m * 0.60 + plaster * 0.14;
	}

	ALBEDO = albedo;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emit;

	if (used_tex_normal) {
		NORMAL_MAP = out_normal;
		NORMAL_MAP_DEPTH = 0.88;
	} else {
		float dx = dFdx(bump_h) * 3.4;
		float dy = dFdy(bump_h) * 3.4;
		NORMAL_MAP = normalize(vec3(-dx, -dy, 1.0)) * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 0.55;
	}
}
