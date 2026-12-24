shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Craggy Ridged Coastal Mountain Range Shader (Layer 5, strictly Z <= -258).
// Multi-octave rock & cliff striations, sharp ridged crevices, cool blue-indigo shadowed slopes,
// warm golden-peach sunrise rim-lighting on sunlit upper crests, and smooth coastal atmospheric
// perspective so distant ranges look like dramatic craggy coastal peaks — NEVER pale clay blobs!

uniform vec4 shadow_indigo : source_color = vec4(0.075, 0.115, 0.225, 1.0);
uniform vec4 cliff_slate : source_color = vec4(0.145, 0.185, 0.295, 1.0);
uniform vec4 rock_ochre : source_color = vec4(0.24, 0.22, 0.30, 1.0);
uniform vec4 sunrise_rim_gold : source_color = vec4(0.92, 0.58, 0.36, 1.0);
uniform vec4 mist_low_col : source_color = vec4(0.76, 0.54, 0.48, 1.0);
uniform vec4 mist_high_col : source_color = vec4(0.32, 0.34, 0.52, 1.0);
uniform vec3 sun_dir = vec3(0.381, 0.241, -0.893);
uniform float water_y = -2.6;
uniform float peak_scale = 95.0;
uniform float mobile_fast_shader : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise_lut : filter_linear_mipmap, repeat_enable;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

// Isotropic 2D Simplex noise (zero square-grid artifacts!)
vec2 _hash22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

float snoise(vec2 p) {
	const float K1 = 0.366025404; // (sqrt(3)-1)/2
	const float K2 = 0.211324865; // (3-sqrt(3))/6
	vec2 i = floor(p + (p.x + p.y) * K1);
	vec2 a = p - i + (i.x + i.y) * K2;
	float m = step(a.y, a.x);
	vec2 o = vec2(m, 1.0 - m);
	vec2 b = a - o + K2;
	vec2 c = a - 1.0 + 2.0 * K2;
	vec3 h = max(0.5 - vec3(dot(a, a), dot(b, b), dot(c, c)), 0.0);
	vec3 n = h * h * h * h * vec3(dot(a, _hash22(i)), dot(b, _hash22(i + o)), dot(c, _hash22(i + 1.0)));
	return dot(n, vec3(70.0));
}

float ridged_fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.52;
	float weight = 1.0;
	mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		float n = 1.0 - abs(snoise(p));
		n = n * n * weight;
		weight = clamp(n * 1.85, 0.2, 1.0);
		sum += n * amp;
		p = rot * p * 2.12 + vec2(13.7, 7.9);
		amp *= 0.48;
	}
	return clamp(sum, 0.0, 1.0);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = normalize(v_world_normal);
	float elev = max(0.0, v_world_pos.y - water_y);
	float h_t = clamp(elev / max(peak_scale, 20.0), 0.0, 1.0);

	// World-space craggy rock & tilted sedimentary cliff striations
	vec2 cliff_uv = vec2(v_world_pos.x * 0.032 + v_world_pos.z * 0.018, elev * 0.085);
	float crag;
	float fine_rock;
	float strata_warp;
	vec3 rock_nrm;
	if (mobile_fast_shader > 0.5) {
		vec4 lut_c = texture(noise_lut, cliff_uv * 0.14);
		vec4 lut_f = texture(noise_lut, cliff_uv * 0.38 + vec2(0.29, 0.63));
		float r1 = 1.0 - abs(lut_c.g * 2.0 - 1.0);
		float r2 = 1.0 - abs(lut_f.r * 2.0 - 1.0);
		crag = clamp(r1 * r1 * 0.72 + r2 * 0.28, 0.0, 1.0);
		fine_rock = clamp(r2 * r2, 0.0, 1.0);
		strata_warp = (lut_c.a * 2.0 - 1.0) * 4.5;
		float cx = clamp(dFdx(crag) * 4.5, -0.8, 0.8);
		float cy = clamp(dFdy(crag) * 4.5, -0.8, 0.8);
		rock_nrm = normalize(vec3(-cx, -cy, 1.0));
	} else {
		crag = ridged_fbm(cliff_uv);
		fine_rock = ridged_fbm(cliff_uv * 2.8 + vec2(4.1, 9.3));
		strata_warp = snoise(vec2(v_world_pos.x * 0.016, elev * 0.025)) * 4.5;
		float eps = 0.08;
		float cx = ridged_fbm(cliff_uv + vec2(eps, 0.0)) - crag;
		float cy = ridged_fbm(cliff_uv + vec2(0.0, eps)) - crag;
		rock_nrm = normalize(vec3(-cx * 2.4, -cy * 2.4, 1.0));
	}
	float strata = 0.5 + 0.5 * sin((elev * 0.65 + strata_warp) * 2.4);
	float steepness = clamp(1.0 - wn.y, 0.0, 1.0);

	// Directional sunrise shading: deep blue-indigo shadowed slopes vs sunlit craggy upper crests!
	vec3 sdir = normalize(vec3(sun_dir.x, max(sun_dir.y, 0.22), 0.42));
	float ndl = dot(wn, sdir);
	float lit_slope = smoothstep(-0.35, 0.65, ndl + (crag - 0.5) * 0.42);

	// Base coastal mountain rock color with steep cliff rock exposure & crevice AO
	vec3 base_rock = mix(shadow_indigo.rgb, cliff_slate.rgb, 0.35 + 0.65 * lit_slope);
	base_rock = mix(base_rock, rock_ochre.rgb, steepness * (0.30 + 0.55 * strata) * (0.45 + 0.55 * lit_slope));
	// Deepen rock crevices & ridge gullies so ridges read razor-sharp, never smooth
	float crevice_ao = smoothstep(0.18, 0.72, crag * 0.68 + fine_rock * 0.32);
	base_rock *= (0.62 + 0.52 * crevice_ao);

	// Warm golden-peach sunrise rim lighting strictly hugging sun-facing east rock facets & ridge edges!
	float sun_side = smoothstep(0.18, 0.82, dot(wn, normalize(vec3(0.78, 0.35, 0.35))));
	float crest_mask = smoothstep(0.42, 0.94, h_t) * sun_side;
	float rim_edge = smoothstep(0.55, 0.96, h_t) * smoothstep(0.42, 0.90, crag) * sun_side;
	vec3 col = mix(base_rock, sunrise_rim_gold.rgb * 0.84, clamp(crest_mask * 0.42 + rim_edge * 0.22, 0.0, 0.56));

	// Subtle coastal morning atmospheric perspective: hazy valleys, dark dramatic indigo peaks!
	float dist_z = max(0.0, -v_world_pos.z);
	float dist_fog = smoothstep(260.0, 420.0, dist_z) * 0.32;
	float valley_mist = (1.0 - smoothstep(0.0, 62.0, elev)) * 0.56;
	float mist_f = clamp(dist_fog + valley_mist * 0.62, 0.12, 0.54);
	vec3 mist_col = mix(mist_low_col.rgb, mist_high_col.rgb, smoothstep(14.0, 105.0, elev));
	col = mix(col, mist_col, mist_f);

	ALBEDO = col;
	EMISSION = mist_col * mist_f * 0.03 + sunrise_rim_gold.rgb * rim_edge * 0.05;
	ROUGHNESS = 0.94;
	METALLIC = 0.02;
	SPECULAR = 0.14;
	NORMAL_MAP = rock_nrm * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.85 * (1.0 - mist_f * 0.5);
}
