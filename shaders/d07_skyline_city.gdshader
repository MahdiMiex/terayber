shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx, fog_disabled;

// Port Sector 07 — Pure Z-Depth Aerial Perspective Coastal Metropolis PBR Facade Shader.
// Drives all 3 scanned ambientCG 1K facade packs (Facade005 glass_reflective, Facade023A
// skyscraper_modern, Facade022C office_grid) with crisp micro-scale skyscraper floor/window
// UV density, distinct cool-vs-sunlit architectural face shading, and STRICTLY Z-distance-driven
// atmospheric perspective across 12-14 diagonal depth layers (Z = -165m .. -510m) — ZERO vertical
// Y-axis bottom-cutout fog washout!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 facade_base_col : source_color = vec4(0.90, 0.94, 0.98, 1.0);
uniform vec4 sky_refl_low : source_color = vec4(0.58, 0.80, 0.95, 1.0);
uniform vec4 sky_refl_high : source_color = vec4(0.24, 0.54, 0.84, 1.0);
uniform vec4 mist_near_col : source_color = vec4(0.655, 0.827, 0.941, 1.0);   // Crisp sunlit coastal azure (#a7d3f0)
uniform vec4 mist_far_col : source_color = vec4(0.765, 0.890, 0.973, 1.0);    // Luminous far-horizon sky-blue (#c3e3f8)
uniform vec3 sun_dir = vec3(0.7404, 0.4703, 0.4803);

uniform vec2 uv_scale = vec2(0.118, 0.126);
uniform float facade_lift : hint_range(0.5, 2.6) = 1.26;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.05;
uniform float glass_refl_boost : hint_range(0.0, 1.5) = 0.74;
uniform float mist_start_z : hint_range(80.0, 260.0) = 165.0;
uniform float mist_end_z : hint_range(260.0, 620.0) = 480.0;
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

	// Per-tower architectural variation seed (finer spatial grid for slender towers!)
	vec2 bldg_id = floor(vec2(v_world_pos.x * 0.095, v_world_pos.z * 0.095));
	float b_seed = hash21(bldg_id);
	vec3 inst_tint = mix(vec3(1.0), v_inst_col, 0.88);

	// STRICTLY Z-distance-driven aerial perspective (ZERO Y-axis washout or bottom-erasing fog!)
	// Layers 1-4 (Z = -175..-255): 18%-38% crisp morning coastal haze
	// Layers 5-8 (Z = -245..-350): 42%-66% atmospheric bay mist
	// Layers 9-14 (Z = -340..-510): 68%-88% faint sky-blue horizon silhouettes!
	float dist_z = max(0.0, -v_world_pos.z);
	float depth_t = clamp((dist_z - mist_start_z) / max(mist_end_z - mist_start_z, 1.0), 0.0, 1.0);
	float total_mist = clamp(mix(0.22, 0.88, pow(depth_t, 0.85)), 0.22, 0.88);

	vec3 col = vec3(0.56, 0.65, 0.74);
	vec3 emit = vec3(0.0);
	float rough = 0.72;
	float metal = 0.18;
	float ao_val = 1.0;
	vec3 final_nrm = vec3(0.5, 0.5, 1.0);
	float nrm_depth = 0.0;

	if (!is_roof) {
		// Micro-scale non-stretching skyscraper UVs aligned to horizontal & vertical facade faces
		float horiz = (wn.x >= wn.z) ? v_world_pos.z : v_world_pos.x;
		float vert = -(v_world_pos.y - water_y);
		vec2 uv = vec2(horiz, vert) * uv_scale + vec2(floor(b_seed * 8.0) * 0.125, floor(b_seed * 5.0) * 0.20);

		vec3 tex_alb = texture(albedo_tex, uv).rgb;
		vec3 tex_nrm = texture(normal_tex, uv).rgb;
		float tex_rgh = texture(rough_tex, uv).r;
		float tex_met = texture(metal_tex, uv).r;

		// Fine skyscraper floor-slab spandrel rhythm + vertical curtain-wall fin articulation
		float floor_band = 0.84 + 0.16 * sin(vert * 2.55 + b_seed * 6.28);
		float fin_rhythm = 0.90 + 0.10 * cos(horiz * 2.10 + b_seed * 9.42);
		float glass_mask = 1.0 - smoothstep(0.16, 0.40, tex_rgh);
		float mullion_mask = 1.0 - glass_mask;

		// Rich architectural albedo contrast (preserves crisp sunlit stone/aluminum vs deep reflective glass)
		vec3 lifted_tex = mix(vec3(0.28, 0.38, 0.49), tex_alb * facade_lift, 0.88);
		vec3 base_alb = lifted_tex * facade_base_col.rgb * inst_tint * mix(0.84, 1.12, b_seed) * floor_band * fin_rhythm;

		// Airy coastal architectural sun-vs-sky-shadow face separation (crisp sunlit cream/silver vs luminous sky-blue shadow!)
		vec3 sdir = normalize(sun_dir);
		float sun_catch = clamp(dot(N, sdir), 0.0, 1.0);
		vec3 sky_shade_tint = mix(vec3(0.68, 0.79, 0.91), vec3(1.08, 1.05, 1.00), sun_catch);
		base_alb *= sky_shade_tint;

		// Crisp Coastal Sky Reflection & Sunlit Glass Specular Glints on curtain-wall windows
		vec3 cam_wpos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 view_w = normalize(cam_wpos - v_world_pos);
		vec2 n_tilt = (tex_nrm.xy - vec2(0.5)) * 0.24;
		vec3 glass_N = normalize(N + vec3(n_tilt.x, n_tilt.y, n_tilt.x * 0.5));
		float ndv = clamp(dot(glass_N, view_w), 0.0, 1.0);
		float fresnel = clamp(0.20 + 0.80 * pow(1.0 - ndv, 2.8), 0.20, 0.92);

		vec3 refl_dir = reflect(-view_w, glass_N);
		float refl_elev = clamp(refl_dir.y * 0.52 + 0.40, 0.0, 1.0);
		vec3 sky_refl = mix(sky_refl_low.rgb, sky_refl_high.rgb, pow(refl_elev, 0.82));
		float cloud_n = value_noise(vec2(v_world_pos.x * 0.026 + v_world_pos.y * 0.014, v_world_pos.y * 0.032) + vec2(TIME * 0.008, 0.0));
		sky_refl = mix(sky_refl, vec3(0.96, 0.98, 1.0), smoothstep(0.52, 0.82, cloud_n) * 0.36);

		vec3 half_v = normalize(sdir + view_w);
		float ndh = max(dot(glass_N, half_v), 0.0);
		float sun_glint = pow(ndh, 72.0) * (0.30 + 0.70 * sun_catch) * glass_mask;
		float sun_sheen = pow(ndh, 18.0) * 0.16 * sun_catch * glass_mask;

		col = mix(base_alb, mix(base_alb * 0.54, sky_refl, fresnel * glass_refl_boost), glass_mask);
		col += vec3(1.0, 0.97, 0.90) * sun_sheen;
		emit = vec3(0.95, 0.98, 1.0) * sun_glint * 0.24 * (1.0 - total_mist * 0.78);

		rough = mix(clamp(tex_rgh * 0.82 + 0.14, 0.42, 0.90), clamp(tex_rgh * 0.40 + 0.06, 0.06, 0.20), glass_mask);
		metal = mix(clamp(tex_met * 0.75, 0.04, 0.64), clamp(max(tex_met, 0.36), 0.30, 0.68), glass_mask);
		ao_val = mix(0.84, 1.0, glass_mask * 0.5 + mullion_mask * 0.35);
		final_nrm = tex_nrm;
		nrm_depth = normal_depth;
	} else {
		float hvac = step(0.62, value_noise(v_world_pos.xz * 0.44));
		col = mix(vec3(0.54, 0.62, 0.70), vec3(0.68, 0.75, 0.82), hvac) * inst_tint;
		rough = 0.86;
		metal = 0.10;
		ao_val = 0.92;
	}

	// Pure Z-distance atmospheric sky-blue color shift (#a7d3f0 near-mid -> #c3e3f8 deep horizon)
	// Keeps vertical silhouettes 100% uniform and crisp from waterline to spire tip!
	vec3 mist_col = mix(mist_near_col.rgb, mist_far_col.rgb, smoothstep(0.15, 0.95, depth_t));
	col = mix(col, mist_col, total_mist);
	// Soft sky-scattered luminance on far depth layers so distant towers dissolve naturally into sunlit sky!
	emit += mist_col * (pow(depth_t, 1.85) * 0.30 + smoothstep(0.42, 1.0, depth_t) * 0.14);

	ALBEDO = col;
	AO = clamp(mix(ao_val, 1.0, total_mist * 0.88), 0.62, 1.0);
	EMISSION = emit;
	ROUGHNESS = clamp(mix(rough, 0.94, total_mist * 0.84), 0.06, 0.96);
	METALLIC = clamp(metal * (1.0 - total_mist * 0.86), 0.0, 0.68);
	SPECULAR = mix(0.76, 0.14, total_mist);
	NORMAL_MAP = final_nrm;
	NORMAL_MAP_DEPTH = nrm_depth * (1.0 - total_mist * 0.84);
}
