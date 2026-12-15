shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Dedicated Japanese traditional architecture shader for Cloudhaven Sanctuary (Phase 8B).
// surface_mode:
//   0 = Weathered dark cedar timber framing & planks
//   1 = Warm glowing rice-paper Shoji lattice screen (dark cedar kumiko + warm amber interior)
//   2 = Curved dark-slate Kawara scalloped clay roof tiles
//   3 = White Shikkui plaster wall with dark cedar timber beam framing
//   4 = Sacred vermilion cinnabar lacquered wood (Torii gates & Taikobashi bridge)

uniform int surface_mode : hint_range(0, 4) = 0;
uniform vec4 primary_color : source_color = vec4(0.24, 0.16, 0.12, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.14, 0.09, 0.07, 1.0);
uniform vec4 shoji_glow_color : source_color = vec4(1.0, 0.80, 0.46, 1.0);
uniform float shoji_glow_energy : hint_range(0.0, 2.0) = 0.72;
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
	// Triplanar-style world projection so wood/plaster/tiles never stretch across arbitrary BoxMeshes
	vec3 an = abs(v_world_norm);
	vec2 proj = v_world_pos.xy;
	if (an.y > an.x && an.y > an.z) {
		proj = v_world_pos.xz;
	} else if (an.x > an.z) {
		proj = v_world_pos.zy;
	}
	vec2 puv = proj * pattern_scale;

	vec3 albedo = primary_color.rgb;
	float rough = 0.78;
	float metal = 0.02;
	vec3 emit = vec3(0.0);
	float bump_h = 0.0;

	if (surface_mode == 0 || surface_mode == 4) {
		// Weathered dark cedar timber (0) or sacred vermilion cinnabar lacquer (4)
		float grain = fbm(vec2(puv.x * 1.4, puv.y * 9.5));
		float fine_grain = noise2d(vec2(puv.x * 3.5, puv.y * 28.0));
		float plank_seam = smoothstep(0.46, 0.495, abs(fract(puv.x * 2.2) - 0.5));
		float wood_mix = clamp(grain * 0.72 + fine_grain * 0.28, 0.0, 1.0);
		albedo = mix(secondary_color.rgb, primary_color.rgb, wood_mix);
		albedo = mix(albedo, secondary_color.rgb * 0.52, plank_seam * 0.55);

		// Subtle base grime / weathering near ground
		float base_wear = (1.0 - smoothstep(0.0, 1.35, v_world_pos.y)) * weathering;
		albedo = mix(albedo, secondary_color.rgb * 0.62, base_wear * 0.55);

		rough = (surface_mode == 4) ? mix(0.42, 0.64, weathering * 0.6 + plank_seam * 0.3) : mix(0.74, 0.90, 1.0 - wood_mix * 0.5);
		metal = (surface_mode == 4) ? 0.06 : 0.02;
		bump_h = wood_mix * 0.35 - plank_seam * 0.5;
	} else if (surface_mode == 1) {
		// Warm glowing rice-paper Shoji lattice screen (dark cedar kumiko mullions + warm lantern glow)
		vec2 grid = v_uv * vec2(4.0, 5.0) * pattern_scale;
		vec2 gf = abs(fract(grid) - 0.5);
		float mullion_x = smoothstep(0.415, 0.465, gf.x);
		float mullion_y = smoothstep(0.425, 0.475, gf.y);
		// Outer heavier wooden sash frame
		vec2 edge = abs(v_uv - 0.5);
		float outer_frame = max(smoothstep(0.44, 0.48, edge.x), smoothstep(0.44, 0.48, edge.y));
		float wood_mask = clamp(max(max(mullion_x, mullion_y), outer_frame), 0.0, 1.0);

		// Soft organic paper fiber & warm lantern glow concentration toward lower-center
		float fiber = fbm(v_uv * 16.0 + v_world_pos.xy * 1.3);
		float lantern_falloff = 1.0 - clamp(length((v_uv - vec2(0.5, 0.62)) * vec2(1.05, 1.25)), 0.0, 1.0);
		float warm_var = 0.62 + 0.38 * lantern_falloff;
		float gentle_flicker = 0.96 + 0.04 * sin(TIME * 2.2 + v_world_pos.x * 1.7);

		vec3 paper_col = mix(vec3(0.92, 0.84, 0.68), shoji_glow_color.rgb, 0.45 + 0.35 * warm_var);
		paper_col *= (0.92 + 0.12 * fiber);
		vec3 frame_col = secondary_color.rgb * (0.85 + 0.25 * fiber);

		albedo = mix(paper_col, frame_col, wood_mask);
		rough = mix(0.68, 0.84, wood_mask);
		emit = shoji_glow_color.rgb * (1.0 - wood_mask) * shoji_glow_energy * warm_var * gentle_flicker;
		bump_h = wood_mask * 0.6;
	} else if (surface_mode == 2) {
		// Dark-slate Kawara scalloped clay roof tiles
		vec2 tile_uv = vec2(puv.x * 2.4, puv.y * 1.9);
		float row = floor(tile_uv.y);
		vec2 tf = fract(tile_uv);
		// Curved barrel tile wave across X, overlapping lip across Y
		float flute = sin(tf.x * 6.2831853) * 0.5 + 0.5;
		float lip = smoothstep(0.0, 0.14, tf.y) * (1.0 - smoothstep(0.86, 1.0, tf.y) * 0.65);
		float shade = 0.72 + 0.28 * flute;
		float tile_var = hash21(vec2(floor(tile_uv.x), row));
		float slate_n = fbm(puv * 3.2);

		vec3 tile_col = mix(secondary_color.rgb, primary_color.rgb, clamp(shade * 0.75 + tile_var * 0.25, 0.0, 1.0));
		tile_col *= (0.78 + 0.26 * lip) * (0.90 + 0.18 * slate_n);

		// Delicate golden-moss weathering tucked between old roof tiles
		float moss_n = fbm(v_world_pos.xz * 1.15 + vec2(3.4, 7.2));
		float moss_m = smoothstep(0.68 - moss_amount * 0.45, 0.85, moss_n) * moss_amount * clamp(v_world_norm.y + 0.3, 0.0, 1.0);
		albedo = mix(tile_col, vec3(0.24, 0.44, 0.25), moss_m * 0.65);

		rough = mix(0.56, 0.86, moss_m * 0.7 + (1.0 - flute) * 0.25);
		metal = 0.08 * (1.0 - moss_m);
		bump_h = flute * 0.45 + lip * 0.35;
	} else {
		// Mode 3: Traditional white Shikkui plaster wall with dark cedar timber framing (kigumi)
		float plaster = fbm(puv * 2.6);
		float fine = noise2d(puv * 11.0);
		vec3 wall_col = mix(primary_color.rgb * 0.88, primary_color.rgb * 1.03, plaster * 0.75 + fine * 0.25);

		// Horizontal & vertical dark cedar half-timber framing beams
		vec2 beam_uv = vec2(puv.x * 0.48, puv.y * 0.52);
		vec2 bf = abs(fract(beam_uv) - 0.5);
		float beam_v = smoothstep(0.455, 0.485, bf.x);
		float beam_h = smoothstep(0.465, 0.492, bf.y);
		float beam_m = clamp(max(beam_v, beam_h), 0.0, 1.0);

		// Subtle rain-stain weathering beneath eaves
		float stain = smoothstep(0.55, 0.88, fbm(vec2(puv.x * 1.8, puv.y * 0.7))) * weathering * 0.24;
		wall_col = mix(wall_col, vec3(0.62, 0.57, 0.49), stain);

		albedo = mix(wall_col, secondary_color.rgb * (0.85 + 0.25 * fine), beam_m);
		rough = mix(0.84, 0.78, beam_m);
		bump_h = beam_m * 0.55 + plaster * 0.15;
	}

	ALBEDO = albedo;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.36;
	EMISSION = emit;

	// Subtle procedural normal micro-relief
	float dx = dFdx(bump_h) * 3.2;
	float dy = dFdy(bump_h) * 3.2;
	NORMAL_MAP = normalize(vec3(-dx, -dy, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.45;
}
