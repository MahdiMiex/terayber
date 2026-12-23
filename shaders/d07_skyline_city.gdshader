shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Real ambientCG 1K PBR Endless Hazy Coastal Metropolis Facade Shader.
// Drives all 3 scanned facade packs (Facade005 glass_reflective, Facade023A skyscraper_modern,
// Facade022C office_grid) with micro-scale skyscraper floor/window UV tiling (~3.2x denser),
// crisp 3D sunlit vs cool sky-blue architectural shading on closer Band A/B buildings, and
// smooth progressive aerial perspective haze dissolving Band C/D into luminous coastal sky-blue
// mist (#9ecded -> #b8dcf4) matching ref/Gemini_Generated_Image (1).jpeg!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 facade_base_col : source_color = vec4(0.90, 0.94, 0.98, 1.0);
uniform vec4 sky_refl_low : source_color = vec4(0.56, 0.78, 0.94, 1.0);
uniform vec4 sky_refl_high : source_color = vec4(0.22, 0.50, 0.80, 1.0);
uniform vec4 mist_low_col : source_color = vec4(0.718, 0.863, 0.957, 1.0);   // Luminous coastal horizon sky-blue (#b7dcf4)
uniform vec4 mist_high_col : source_color = vec4(0.604, 0.800, 0.933, 1.0);  // Crisp sunlit coastal azure mist (#9accf0)
uniform vec3 sun_dir = vec3(0.7404, 0.4703, 0.4803);

uniform vec2 uv_scale = vec2(0.112, 0.120);
uniform float facade_lift : hint_range(0.5, 2.6) = 1.24;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.05;
uniform float glass_refl_boost : hint_range(0.0, 1.5) = 0.72;
uniform float mist_start_z : hint_range(80.0, 260.0) = 165.0;
uniform float mist_end_z : hint_range(220.0, 440.0) = 375.0;
uniform float water_y = -2.6;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_inst_col;

float hash21(vec2 p) {
	p = fract(p * vec2(127.13, 311.71));
	p += dot(p, p + 41.37);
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

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_inst_col = COLOR.rgb;
}

void fragment() {
	vec3 N = normalize(v_world_normal);
	vec3 wn = abs(N);
	bool is_roof = (wn.y > 0.88);

	vec2 bldg_id = floor(vec2(v_world_pos.x * 0.072, v_world_pos.z * 0.088));
	float b_seed = hash21(bldg_id);
	vec3 inst_tint = mix(vec3(1.0), v_inst_col, 0.82);

	float dist_z = max(0.0, -v_world_pos.z);
	float elev = max(0.0, v_world_pos.y - water_y);

	// Calibrated progressive coastal aerial perspective haze:
	//  - Band A (Z = -175..-205): ~16-28% haze (crisp readable waterfront architecture & window bands!)
	//  - Band B (Z = -210..-255): ~32-48% airy sky-blue haze
	//  - Band C (Z = -260..-305): ~50-68% soft coastal azure haze (iconic Hong Kong / Shanghai skyline!)
	//  - Band D (Z = -315..-380): ~72-86% soft horizon-dissolved sky-blue silhouettes!
	float dist_t = clamp((dist_z - mist_start_z) / max(mist_end_z - mist_start_z, 1.0), 0.0, 1.0);
	float base_haze = mix(0.14, 0.86, pow(dist_t, 0.92));
	float low_haze_boost = (1.0 - smoothstep(0.0, 34.0, elev)) * mix(0.08, 0.04, dist_t);
	float total_mist = clamp(base_haze + low_haze_boost, 0.14, 0.88);

	vec3 col = vec3(0.58, 0.66, 0.74);
	vec3 emit = vec3(0.0);
	float rough = 0.74;
	float metal = 0.18;
	float ao_val = 1.0;
	vec3 final_nrm = vec3(0.5, 0.5, 1.0);
	float nrm_depth = 0.0;

	if (!is_roof) {
		// Micro-scale non-stretching skyscraper UVs (~3.2x denser floor bands & crisp micro-windows!)
		float horiz = (wn.x >= wn.z) ? v_world_pos.z : v_world_pos.x;
		float vert = -(v_world_pos.y - water_y);
		vec2 uv = vec2(horiz, vert) * uv_scale + vec2(floor(b_seed * 8.0) * 0.125, floor(b_seed * 5.0) * 0.20);

		vec3 tex_alb = texture(albedo_tex, uv).rgb;
		vec3 tex_nrm = texture(normal_tex, uv).rgb;
		float tex_rgh = texture(rough_tex, uv).r;
		float tex_met = texture(metal_tex, uv).r;

		// Fine skyscraper floor-slab & window mullion contrast (keeps real-scale stories super crisp!)
		float floor_band = 0.86 + 0.14 * sin(vert * 2.35 + b_seed * 6.28);
		float glass_mask = 1.0 - smoothstep(0.16, 0.38, tex_rgh);
		float mullion_mask = 1.0 - glass_mask;

		// Crisp architectural albedo preserving glass-vs-stone contrast (NEVER chalky washed white!)
		vec3 lifted_tex = mix(vec3(0.32, 0.42, 0.52), tex_alb * facade_lift, 0.86);
		vec3 base_alb = lifted_tex * facade_base_col.rgb * inst_tint * mix(0.86, 1.12, b_seed) * floor_band;

		// Subtle vertical daylight lift
		float elev_lift = mix(0.86, 1.08, smoothstep(0.0, 80.0, elev));
		base_alb *= elev_lift;

		// Distinct 3D architectural shading: cool coastal sky-blue shadow faces vs bright sunlit faces!
		vec3 sdir = normalize(sun_dir);
		float sun_catch = clamp(dot(N, sdir), 0.0, 1.0);
		vec3 sky_shade_tint = mix(vec3(0.60, 0.73, 0.88), vec3(1.06, 1.04, 1.00), sun_catch);
		base_alb *= sky_shade_tint;

		// Crisp Coastal Sky Reflection on glass curtain-wall panes
		vec3 cam_wpos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 view_w = normalize(cam_wpos - v_world_pos);
		vec2 n_tilt = (tex_nrm.xy - vec2(0.5)) * 0.22;
		vec3 glass_N = normalize(N + vec3(n_tilt.x, n_tilt.y, n_tilt.x * 0.5));
		float ndv = clamp(dot(glass_N, view_w), 0.0, 1.0);
		float fresnel = clamp(0.22 + 0.78 * pow(1.0 - ndv, 2.7), 0.22, 0.92);

		vec3 refl_dir = reflect(-view_w, glass_N);
		float refl_elev = clamp(refl_dir.y * 0.52 + 0.36 + (elev / 120.0) * 0.22, 0.0, 1.0);
		vec3 sky_refl = mix(sky_refl_low.rgb, sky_refl_high.rgb, pow(refl_elev, 0.80));
		float cloud_n = value_noise(vec2(v_world_pos.x * 0.028 + v_world_pos.y * 0.015, v_world_pos.y * 0.036) + vec2(TIME * 0.010, 0.0));
		sky_refl = mix(sky_refl, vec3(0.95, 0.97, 0.99), smoothstep(0.50, 0.80, cloud_n) * 0.42);

		vec3 half_v = normalize(sdir + view_w);
		float ndh = max(dot(glass_N, half_v), 0.0);
		float sun_glint = pow(ndh, 64.0) * (0.28 + 0.72 * sun_catch) * glass_mask;
		float sun_sheen = pow(ndh, 16.0) * 0.14 * sun_catch * glass_mask;

		col = mix(base_alb, mix(base_alb * 0.58, sky_refl, fresnel * glass_refl_boost), glass_mask);
		col += vec3(1.0, 0.97, 0.90) * sun_sheen;
		emit = vec3(0.94, 0.97, 1.0) * sun_glint * 0.22 * (1.0 - total_mist * 0.75);

		rough = mix(clamp(tex_rgh * 0.82 + 0.14, 0.44, 0.90), clamp(tex_rgh * 0.42 + 0.06, 0.06, 0.20), glass_mask);
		metal = mix(clamp(tex_met * 0.75, 0.04, 0.65), clamp(max(tex_met, 0.36), 0.30, 0.66), glass_mask);
		ao_val = mix(0.84, 1.0, glass_mask * 0.5 + mullion_mask * 0.35);
		final_nrm = tex_nrm;
		nrm_depth = normal_depth;
	} else {
		float hvac = step(0.64, value_noise(v_world_pos.xz * 0.42));
		col = mix(vec3(0.56, 0.64, 0.72), vec3(0.70, 0.76, 0.82), hvac) * inst_tint;
		rough = 0.86;
		metal = 0.10;
		ao_val = 0.92;
	}

	// Progressive sky-blue aerial perspective blend (#b7dcf4 low -> #9accf0 upper)
	vec3 mist_col = mix(mist_low_col.rgb, mist_high_col.rgb, smoothstep(8.0, 105.0, elev));
	col = mix(col, mist_col, total_mist);
	// Restrained luminous sky in-scattering ONLY on deep Band C/D horizon silhouettes (prevents chalky white Band A!)
	emit += mist_col * (pow(total_mist, 2.4) * 0.24 + max(0.0, total_mist - 0.45) * 0.10);

	ALBEDO = col;
	AO = clamp(mix(ao_val, 1.0, total_mist * 0.85), 0.60, 1.0);
	EMISSION = emit;
	ROUGHNESS = clamp(mix(rough, 0.92, total_mist * 0.82), 0.06, 0.96);
	METALLIC = clamp(metal * (1.0 - total_mist * 0.82), 0.0, 0.68);
	SPECULAR = mix(0.78, 0.18, total_mist);
	NORMAL_MAP = final_nrm;
	NORMAL_MAP_DEPTH = nrm_depth * (1.0 - total_mist * 0.78);
}
