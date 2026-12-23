shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Real ambientCG 1K PBR Coastal Metropolis Facade Shader.
// Drives all 3 scanned facade packs (Facade005 glass_reflective, Facade023A skyscraper_modern,
// Facade022C office_grid) with crisp world-scale non-stretching UV tiling, real NormalGL relief,
// PBR Roughness/Metalness glass-vs-mullion separation, realistic Fresnel sky-and-sunlight glass
// reflections, and a bright sunlit azure-silver coastal atmospheric depth blend!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec4 facade_base_col : source_color = vec4(0.92, 0.96, 1.0, 1.0);
uniform vec4 sky_refl_low : source_color = vec4(0.56, 0.78, 0.94, 1.0);
uniform vec4 sky_refl_high : source_color = vec4(0.18, 0.44, 0.76, 1.0);
uniform vec4 mist_low_col : source_color = vec4(0.68, 0.83, 0.94, 1.0);
uniform vec4 mist_high_col : source_color = vec4(0.50, 0.72, 0.90, 1.0);
uniform vec3 sun_dir = vec3(0.7404, 0.4703, 0.4803);

uniform vec2 uv_scale = vec2(0.036, 0.036);
uniform float facade_lift : hint_range(0.5, 2.6) = 1.55;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.15;
uniform float glass_refl_boost : hint_range(0.0, 1.5) = 0.76;
uniform float mist_start_z : hint_range(80.0, 260.0) = 172.0;
uniform float mist_end_z : hint_range(180.0, 420.0) = 335.0;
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
	// Threshold 0.88 lets 30-45 deg sloped/chamfered architectural glass crowns keep crisp facade glass!
	bool is_roof = (wn.y > 0.88);

	vec2 bldg_id = floor(vec2(v_world_pos.x * 0.055, v_world_pos.z * 0.075));
	float b_seed = hash21(bldg_id);
	vec3 inst_tint = mix(vec3(1.0), v_inst_col, 0.75);

	vec3 col = vec3(0.55, 0.62, 0.68);
	vec3 emit = vec3(0.0);
	float rough = 0.80;
	float metal = 0.16;
	float ao_val = 1.0;
	vec3 final_nrm = vec3(0.5, 0.5, 1.0);
	float nrm_depth = 0.0;

	if (!is_roof) {
		// World-scale non-stretching architectural UVs (aligned cleanly to horizontal & vertical axes)
		float horiz = (wn.x >= wn.z) ? v_world_pos.z : v_world_pos.x;
		float vert = -(v_world_pos.y - water_y);
		vec2 uv = vec2(horiz, vert) * uv_scale + vec2(floor(b_seed * 6.0) * 0.1667, 0.0);

		vec3 tex_alb = texture(albedo_tex, uv).rgb;
		vec3 tex_nrm = texture(normal_tex, uv).rgb;
		float tex_rgh = texture(rough_tex, uv).r;
		float tex_met = texture(metal_tex, uv).r;

		// Real PBR roughness map separates glossy glass panes (rgh < 0.18) from matte mullions/stone (rgh > 0.36)!
		float glass_mask = 1.0 - smoothstep(0.14, 0.36, tex_rgh);
		float mullion_mask = 1.0 - glass_mask;

		// Lift scanned facade albedo cleanly for bright sunny 10 AM coastal clarity
		vec3 base_alb = tex_alb * facade_lift * facade_base_col.rgb * inst_tint * mix(0.88, 1.12, b_seed);

		// Subtle architectural height luminance lift (base slightly grounded, upper stories catch bright sky!)
		float elev = max(0.0, v_world_pos.y - water_y);
		float elev_lift = mix(0.84, 1.10, smoothstep(0.0, 68.0, elev));
		base_alb *= elev_lift;

		// Cool cerulean sky-fill on shadow-facing side walls vs crisp bright sunlit front/east faces
		vec3 sdir = normalize(sun_dir);
		float sun_catch = clamp(dot(N, sdir), 0.0, 1.0);
		vec3 sky_shade_tint = mix(vec3(0.76, 0.87, 0.98), vec3(1.04, 1.02, 0.98), sun_catch);
		base_alb *= sky_shade_tint;

		// Realistic Fresnel Coastal Sky + Cloud Reflection shimmering strictly on glass panes!
		vec3 cam_wpos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 view_w = normalize(cam_wpos - v_world_pos);
		// Subtle normal perturbation from NormalGL so each pane tilts slightly for lively sky reflections
		vec2 n_tilt = (tex_nrm.xy - vec2(0.5)) * 0.28;
		vec3 glass_N = normalize(N + vec3(n_tilt.x, n_tilt.y, n_tilt.x * 0.5));
		float ndv = clamp(dot(glass_N, view_w), 0.0, 1.0);
		float fresnel = clamp(0.20 + 0.80 * pow(1.0 - ndv, 2.8), 0.20, 0.96);

		vec3 refl_dir = reflect(-view_w, glass_N);
		float refl_elev = clamp(refl_dir.y * 0.55 + 0.35 + (elev / 110.0) * 0.25, 0.0, 1.0);
		vec3 sky_refl = mix(sky_refl_low.rgb, sky_refl_high.rgb, pow(refl_elev, 0.82));
		// Soft sunlit coastal cloud bands gliding across reflective glass curtain walls
		float cloud_n = value_noise(vec2(v_world_pos.x * 0.032 + v_world_pos.y * 0.018, v_world_pos.y * 0.042) + vec2(TIME * 0.012, 0.0));
		float cloud_band = smoothstep(0.46, 0.78, cloud_n);
		sky_refl = mix(sky_refl, vec3(0.98, 0.97, 0.93), cloud_band * 0.58);

		// Crisp Directional Morning Sunlight Specular Glints off sunlit glass panes (restrained — zero blown-out blobs!)
		vec3 half_v = normalize(sdir + view_w);
		float ndh = max(dot(glass_N, half_v), 0.0);
		float sun_glint = pow(ndh, 52.0) * (0.30 + 0.70 * sun_catch) * glass_mask;
		float sun_sheen = pow(ndh, 12.0) * 0.18 * sun_catch * glass_mask;

		// Blend crisp glass reflections into glass panes while keeping stone/steel mullions authentic & matte!
		col = mix(base_alb, mix(base_alb * 0.64, sky_refl, fresnel * glass_refl_boost), glass_mask);
		col += vec3(1.0, 0.96, 0.88) * sun_sheen;

		// Subtle HDR sunlit sparkle on glass curtain walls
		emit = vec3(0.96, 0.97, 1.0) * sun_glint * 0.36;

		// Real PBR Roughness & Metalness modulated directly by scanned ambientCG maps
		rough = mix(clamp(tex_rgh * 0.88 + 0.10, 0.42, 0.90), clamp(tex_rgh * 0.45 + 0.05, 0.05, 0.18), glass_mask);
		metal = mix(clamp(tex_met * 0.85, 0.05, 0.75), clamp(max(tex_met, 0.42), 0.35, 0.72), glass_mask);
		ao_val = mix(0.82, 1.0, glass_mask * 0.5 + mullion_mask * 0.35);
		final_nrm = tex_nrm;
		nrm_depth = normal_depth;
	} else {
		// Weathered concrete/gravel architectural roof deck with subtle HVAC unit contrast
		float hvac = step(0.64, value_noise(v_world_pos.xz * 0.38));
		col = mix(vec3(0.46, 0.51, 0.56), vec3(0.62, 0.67, 0.72), hvac) * inst_tint;
		rough = 0.88;
		metal = 0.14;
		ao_val = 0.92;
	}

	// Graceful bright sunlit azure-silver coastal atmospheric depth blend (keeps architecture crisp!)
	float dist_z = max(0.0, -v_world_pos.z);
	float dist_mist = smoothstep(mist_start_z, mist_end_z, dist_z);
	float elev = max(0.0, v_world_pos.y - water_y);
	float low_mist = (1.0 - smoothstep(0.0, 26.0, elev)) * 0.18;
	float total_mist = clamp(dist_mist * 0.26 + low_mist * (0.20 + 0.55 * dist_mist), 0.04, 0.34);

	vec3 mist_col = mix(mist_low_col.rgb, mist_high_col.rgb, smoothstep(6.0, 78.0, elev));
	col = mix(col, mist_col, total_mist);
	emit *= (1.0 - total_mist * 0.35);

	ALBEDO = col;
	AO = clamp(ao_val, 0.45, 1.0);
	EMISSION = emit;
	ROUGHNESS = clamp(mix(rough, 0.62, total_mist * 0.45), 0.05, 0.92);
	METALLIC = clamp(metal * (1.0 - total_mist * 0.30), 0.04, 0.74);
	SPECULAR = 0.86;
	NORMAL_MAP = final_nrm;
	NORMAL_MAP_DEPTH = nrm_depth * (1.0 - total_mist * 0.45);
}
