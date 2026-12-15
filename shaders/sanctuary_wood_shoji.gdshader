shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Phase 11A Upgraded Japanese traditional architecture shader for Cloudhaven Sky-Citadel.
// surface_mode:
//   0 = Finely grained weathered dark cedar timber framing & planks
//   1 = Warm glowing rice-paper Shoji lattice screen (crisp dark cedar kumiko + warm lantern falloff)
//   2 = Curved dark-slate Kawara scalloped clay roof tiles with crisp twilight rim silhouettes
//   3 = Warm Shikkui lime plaster wall with dark cedar timber beam framing & subtle rain patina
//   4 = Sacred vermilion cinnabar lacquered wood (Torii gates, Grand Stairway rails & Taikobashi bridge)

uniform int surface_mode : hint_range(0, 4) = 0;
uniform vec4 primary_color : source_color = vec4(0.24, 0.16, 0.12, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.14, 0.09, 0.07, 1.0);
uniform vec4 shoji_glow_color : source_color = vec4(1.0, 0.74, 0.36, 1.0);
uniform float shoji_glow_energy : hint_range(0.0, 2.5) = 0.92;
uniform float pattern_scale : hint_range(0.2, 6.0) = 1.0;
uniform float weathering : hint_range(0.0, 1.0) = 0.32;
uniform float moss_amount : hint_range(0.0, 1.0) = 0.12;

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
	vec2 proj = v_world_pos.xy;
	if (an.y > an.x && an.y > an.z) {
		proj = v_world_pos.xz;
	} else if (an.x > an.z) {
		proj = v_world_pos.zy;
	}
	vec2 puv = proj * pattern_scale;

	vec3 albedo = primary_color.rgb;
	float rough = 0.76;
	float metal = 0.02;
	float spec = 0.36;
	vec3 emit = vec3(0.0);
	float bump_h = 0.0;

	if (surface_mode == 0 || surface_mode == 4) {
		// Fine multi-octave cedar timber grain + subtle wood knots + bevelled plank seams
		float warp = fbm(puv * vec2(1.2, 0.8)) * 0.42;
		float grain = fbm(vec2(puv.x * 1.8 + warp, puv.y * 13.5));
		float micro_fiber = noise2d(vec2(puv.x * 4.5, puv.y * 42.0));
		float plank_id = floor(puv.x * 2.4);
		float plank_tone = (hash21(vec2(plank_id, 3.7)) - 0.5) * 0.14;
		float plank_f = abs(fract(puv.x * 2.4) - 0.5);
		float plank_seam = smoothstep(0.455, 0.495, plank_f);
		float plank_bevel = 1.0 - smoothstep(0.41, 0.46, plank_f);

		float wood_mix = clamp(grain * 0.66 + micro_fiber * 0.34 + plank_tone, 0.0, 1.0);
		albedo = mix(secondary_color.rgb, primary_color.rgb, wood_mix);
		albedo *= (0.93 + 0.09 * plank_bevel);
		albedo = mix(albedo, secondary_color.rgb * 0.42, plank_seam * 0.68);

		// Subtle moisture & age patina near deck/ground level
		float base_wear = (1.0 - smoothstep(0.0, 1.45, fract(max(0.0, v_world_pos.y) / 4.5) * 4.5)) * weathering;
		albedo = mix(albedo, secondary_color.rgb * 0.56, base_wear * 0.48);

		if (surface_mode == 4) {
			// Rich lacquered cinnabar sheen catching twilight gold!
			rough = mix(0.32, 0.58, weathering * 0.55 + plank_seam * 0.35);
			metal = 0.08;
			spec = 0.54;
		} else {
			rough = mix(0.68, 0.88, 1.0 - wood_mix * 0.45);
			metal = 0.02;
			spec = 0.34;
		}
		bump_h = wood_mix * 0.32 + plank_bevel * 0.18 - plank_seam * 0.65;
	} else if (surface_mode == 1) {
		// Crisp dark-cedar Kumiko lattice Shoji screen with warm interior lantern radial falloff
		vec2 grid = v_uv * vec2(4.0, 5.0) * pattern_scale;
		vec2 gf = abs(fract(grid) - 0.5);
		float mullion_x = smoothstep(0.41, 0.465, gf.x);
		float mullion_y = smoothstep(0.42, 0.475, gf.y);
		vec2 edge = abs(v_uv - 0.5);
		float outer_frame = max(smoothstep(0.435, 0.48, edge.x), smoothstep(0.435, 0.48, edge.y));
		float wood_mask = clamp(max(max(mullion_x, mullion_y), outer_frame), 0.0, 1.0);

		// Delicate washi rice-paper fibers & warm interior lantern core (brighter amber center, darker cozy top eaves)
		float fiber = fbm(v_uv * 20.0 + v_world_pos.xy * 1.4);
		float lantern_dist = length((v_uv - vec2(0.5, 0.60)) * vec2(1.05, 1.32));
		float lantern_falloff = exp(-lantern_dist * lantern_dist * 2.1);
		float eave_shade = smoothstep(0.0, 0.32, v_uv.y);
		float warm_var = clamp(0.34 + 0.66 * lantern_falloff * (0.65 + 0.35 * eave_shade), 0.25, 1.0);
		float gentle_flicker = 0.95 + 0.05 * sin(TIME * 2.4 + v_world_pos.x * 1.9 + v_world_pos.y * 0.7);

		vec3 paper_edge = mix(vec3(0.76, 0.62, 0.44), shoji_glow_color.rgb, 0.35);
		vec3 paper_core = mix(shoji_glow_color.rgb, vec3(1.0, 0.92, 0.74), 0.35);
		vec3 paper_col = mix(paper_edge, paper_core, warm_var) * (0.90 + 0.14 * fiber);
		vec3 frame_col = secondary_color.rgb * (0.78 + 0.24 * fiber);

		albedo = mix(paper_col, frame_col, wood_mask);
		rough = mix(0.64, 0.84, wood_mask);
		emit = mix(shoji_glow_color.rgb * 0.75, vec3(1.0, 0.88, 0.58), lantern_falloff * 0.55)
			* (1.0 - wood_mask) * shoji_glow_energy * warm_var * gentle_flicker;
		bump_h = wood_mask * 0.72 + fiber * 0.08;
	} else if (surface_mode == 2) {
		// Deep-fluted Kawara curved clay roof tiles with crisp ridge silhouettes & twilight rim specular
		vec2 tile_uv = vec2(puv.x * 2.75, puv.y * 2.15);
		float row = floor(tile_uv.y);
		vec2 tf = fract(tile_uv);
		float flute = sin(tf.x * 6.2831853) * 0.5 + 0.5;
		float trough = smoothstep(0.0, 0.12, tf.x) * (1.0 - smoothstep(0.88, 1.0, tf.x));
		float lip = smoothstep(0.0, 0.14, tf.y) * (1.0 - smoothstep(0.84, 1.0, tf.y) * 0.78);
		float shade = 0.58 + 0.42 * flute * trough;
		float tile_var = hash21(vec2(floor(tile_uv.x), row));
		float slate_n = fbm(puv * 3.6);

		vec3 tile_col = mix(secondary_color.rgb * 0.82, primary_color.rgb * 1.08, clamp(shade * 0.78 + tile_var * 0.22, 0.0, 1.0));
		tile_col *= (0.70 + 0.34 * lip) * (0.88 + 0.20 * slate_n);

		// Subtle twilight-amber catch on upper tile ribs + moss tucked in old troughs
		float moss_n = fbm(v_world_pos.xz * 1.2 + vec2(3.4, 7.2));
		float moss_m = smoothstep(0.68 - moss_amount * 0.42, 0.85, moss_n) * moss_amount * clamp(v_world_norm.y + 0.3, 0.0, 1.0);
		albedo = mix(tile_col, vec3(0.20, 0.39, 0.23), moss_m * 0.65);

		rough = mix(0.42, 0.86, moss_m * 0.7 + (1.0 - flute) * 0.32);
		metal = 0.12 * (1.0 - moss_m);
		spec = 0.58;
		bump_h = flute * 0.62 + lip * 0.46;
	} else {
		// Mode 3: Warm Shikkui plaster wall with dark cedar timber framing (kigumi)
		float plaster = fbm(puv * 2.8);
		float fine = noise2d(puv * 13.5);
		vec3 wall_col = mix(primary_color.rgb * 0.84, primary_color.rgb * 1.02, plaster * 0.74 + fine * 0.26);

		vec2 beam_uv = vec2(puv.x * 0.50, puv.y * 0.54);
		vec2 bf = abs(fract(beam_uv) - 0.5);
		float beam_v = smoothstep(0.45, 0.485, bf.x);
		float beam_h = smoothstep(0.46, 0.492, bf.y);
		float beam_m = clamp(max(beam_v, beam_h), 0.0, 1.0);

		float stain = smoothstep(0.52, 0.86, fbm(vec2(puv.x * 1.8, puv.y * 0.75))) * weathering * 0.28;
		wall_col = mix(wall_col, vec3(0.52, 0.46, 0.40), stain);

		albedo = mix(wall_col, secondary_color.rgb * (0.82 + 0.26 * fine), beam_m);
		rough = mix(0.84, 0.74, beam_m);
		bump_h = beam_m * 0.62 + plaster * 0.18;
	}

	ALBEDO = albedo;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emit;

	float dx = dFdx(bump_h) * 3.8;
	float dy = dFdy(bump_h) * 3.8;
	NORMAL_MAP = normalize(vec3(-dx, -dy, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.58;
}
