shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Visual Rescue Overhaul 1 — True 3D Reflective Twilight Water & Animated Mist Waterfall Shader.
// Replaces flat bright cyan plastic with deep translucent dark teal-indigo water (#0a2838 -> #195c6e),
// multi-layered animated dual-direction analytical Normal Map ripples, real PBR specular & SSR glints
// reflecting the vermilion bridge, glowing lanterns & golden horizon, subtle shoreline foam & wet-stone
// edge darkening, drifting reflective sakura petals, submerged glowing koi silhouettes, and turbulent
// frothy multi-layered cascading waterfalls!

uniform vec4 shallow_color : source_color = vec4(0.098, 0.361, 0.431, 0.90);   // #195c6e
uniform vec4 deep_color : source_color = vec4(0.039, 0.157, 0.220, 0.97);      // #0a2838
uniform vec4 caustic_color : source_color = vec4(0.32, 0.78, 0.82, 1.0);
uniform vec4 foam_color : source_color = vec4(0.84, 0.92, 0.96, 0.94);
uniform vec4 sky_reflect_tint : source_color = vec4(0.18, 0.34, 0.58, 1.0);
uniform vec4 sun_glint_color : source_color = vec4(1.0, 0.72, 0.38, 1.0);
uniform vec4 lantern_reflect_color : source_color = vec4(1.0, 0.56, 0.24, 1.0);
uniform vec4 petal_color : source_color = vec4(0.96, 0.72, 0.82, 1.0);

uniform vec2 flow_dir = vec2(0.04, 0.36);
uniform float ripple_scale : hint_range(0.2, 6.0) = 1.85;
uniform float ripple_strength : hint_range(0.0, 0.6) = 0.26;
uniform float caustic_intensity : hint_range(0.0, 1.5) = 0.42;
uniform float foam_edge_width : hint_range(0.0, 0.35) = 0.085;
uniform float petal_amount : hint_range(0.0, 1.0) = 0.65;
uniform float koi_amount : hint_range(0.0, 1.0) = 0.75;
uniform float is_waterfall : hint_range(0.0, 1.0) = 0.0;
uniform float mobile_fast_shader : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise_lut : filter_linear_mipmap, repeat_enable;

varying vec3 v_world_pos;

vec2 hash22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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
	for (int i = 0; i < 3; i++) {
		v += a * noise2d(p);
		p = p * 2.06 + vec2(11.4, 5.9);
		a *= 0.5;
	}
	return v;
}

// Multi-layered dual-direction ripple heightfield for analytical tangent-space Normal Map
float sample_wave_height(vec2 p, float t) {
	vec2 dir_a = normalize(flow_dir + vec2(0.18, 0.25));
	vec2 dir_b = normalize(vec2(-dir_a.y, dir_a.x) + flow_dir * 0.4);
	float w1 = noise2d(p * 2.2 + dir_a * t * 1.10);
	float w2 = noise2d(p * 3.9 - dir_b * t * 1.45 + vec2(4.7, 2.3));
	float w3 = noise2d(p * 7.8 + (dir_a + dir_b) * t * 1.95 + vec2(9.1, 6.4));
	return w1 * 0.48 + w2 * 0.34 + w3 * 0.18;
}

float voronoi_caustic(vec2 uv, float t) {
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = hash22(i + g);
			o = 0.5 + 0.42 * sin(t + 6.28318 * o);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	float edge = sqrt(d2) - sqrt(d1);
	return 1.0 - smoothstep(0.015, 0.12, edge);
}

// Subtle submerged luminous koi fish gliding gracefully beneath the translucent dark water!
vec3 sample_submerged_koi(vec2 wp, float t) {
	vec3 acc = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		vec2 cell_uv = wp * (0.24 + fi * 0.08) + vec2(t * (0.12 - fi * 0.05) * (i == 0 ? 1.0 : -0.8), sin(t * 0.35 + fi * 2.1) * 0.18);
		vec2 ci = floor(cell_uv);
		vec2 cf = fract(cell_uv) - 0.5;
		vec2 rnd = hash22(ci + vec2(fi * 17.3, 3.1));
		if (rnd.x < 0.46) {
			float swim_phase = t * 3.8 + rnd.y * 6.28;
			vec2 p = cf - (rnd - 0.5) * 0.32;
			float wiggle = sin(p.x * 16.0 - swim_phase) * 0.025;
			p.y += wiggle;
			// Elongated koi body + tapered ribbon tail
			float body = 1.0 - smoothstep(0.035, 0.085, length(vec2(p.x * 0.52, p.y * 1.85)));
			float tail = (1.0 - smoothstep(0.02, 0.07, length(vec2((p.x + 0.11) * 0.75, p.y * 1.15)))) * 0.55;
			float koi_m = clamp(body + tail, 0.0, 1.0);
			vec3 koi_col = mix(vec3(1.0, 0.42, 0.14), vec3(1.0, 0.86, 0.55), smoothstep(0.35, 0.85, rnd.y));
			acc += koi_col * koi_m * 0.65;
		}
	}
	return acc;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (is_waterfall < 0.5) {
		float wave = sin(wp.x * 1.35 + TIME * 1.75) * 0.022 + cos(wp.z * 1.65 - TIME * 1.45) * 0.016;
		VERTEX.y += wave;
	} else {
		// Gentle physical billowing ripple along falling water curtain
		float curtain = sin(UV.y * 14.0 - TIME * 6.5 + wp.x * 1.2) * 0.055;
		VERTEX.z += curtain * sin(UV.y * 3.14159);
	}
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 flow_uv = v_world_pos.xz * 0.36 * ripple_scale + flow_dir * TIME * 0.65;
	if (is_waterfall > 0.5) {
		flow_uv = vec2(UV.x * 3.8 * ripple_scale, UV.y * 2.4 * ripple_scale - TIME * 2.45);
	}

	float h_c;
	float gx;
	float gy;
	float caustics;
	float lantern_band;
	float sparkle_n;
	float fall_alpha = 0.96;

	// Shoreline & wet-stone border metrics
	float edge_x = min(UV.x, 1.0 - UV.x);
	float edge_y = min(UV.y, 1.0 - UV.y);
	float edge_dist = min(edge_x, edge_y);

	float foam_band;
	float bank_ao = 1.0 - smoothstep(0.0, 0.16, edge_dist);

	if (mobile_fast_shader > 0.5) {
		// Mobile fast path: 3 seamless Noise LUT lookups replace 9x noise2d + 2x 3x3 Voronoi + waterfall FBM
		vec2 dir_a = normalize(flow_dir + vec2(0.18, 0.25));
		vec2 dir_b = normalize(vec2(-dir_a.y, dir_a.x) + flow_dir * 0.4);
		vec4 lut_a = texture(noise_lut, flow_uv * 0.28 + dir_a * TIME * 0.14);
		vec4 lut_b = texture(noise_lut, flow_uv * 0.48 - dir_b * TIME * 0.18 + vec2(0.37, 0.19));
		h_c = lut_a.r * 0.56 + lut_b.g * 0.44;
		gx = (lut_a.r - lut_b.r) * 3.2 + (lut_a.b - 0.5) * 1.4;
		gy = (lut_b.g - lut_a.g) * 3.2 + (lut_b.b - 0.5) * 1.4;

		float foam_wobble = (h_c - 0.5) * 0.048;
		foam_band = (1.0 - smoothstep(0.0, max(0.001, foam_edge_width), edge_dist + foam_wobble)) * 0.72;
		float foam_ring = (1.0 - smoothstep(0.0, 0.018, abs(edge_dist + foam_wobble - foam_edge_width * 1.38))) * 0.38;
		foam_band = clamp(foam_band + foam_ring, 0.0, 1.0);

		// Crisp Voronoi-like caustic web from interference ridges between scrolling LUT channels
		float c_web1 = 1.0 - smoothstep(0.02, 0.16, abs(lut_a.b - lut_b.b));
		float c_web2 = 1.0 - smoothstep(0.02, 0.18, abs(lut_a.r - (1.0 - lut_b.g)));
		caustics = clamp((c_web1 * 0.62 + c_web2 * 0.42) * caustic_intensity, 0.0, 1.0);

		if (is_waterfall > 0.5) {
			vec4 lut_wf = texture(noise_lut, vec2(UV.x * 1.45, UV.y * 0.42 - TIME * 0.52));
			float stream_fast = mix(0.18, 0.86, lut_wf.g);
			float stream_slow = mix(0.20, 0.84, lut_wf.r);
			float rib = smoothstep(0.42, 0.76, stream_fast * 0.65 + stream_slow * 0.35);
			float crest_foam = smoothstep(0.60, 0.88, stream_fast) * 0.72;
			float top_lip = (1.0 - smoothstep(0.0, 0.055, UV.y)) * 0.38;
			float splash_base = smoothstep(0.80, 1.0, UV.y) * (0.68 + 0.25 * stream_fast);
			float side_fade = smoothstep(0.0, 0.14, UV.x) * smoothstep(0.0, 0.14, 1.0 - UV.x);
			foam_band = clamp(crest_foam + top_lip + splash_base + rib * 0.26, 0.0, 1.0);
			caustics *= 0.28;
			fall_alpha = clamp((0.56 + 0.38 * clamp(rib + foam_band, 0.0, 1.0)) * side_fade, 0.0, 0.92);
		}

		lantern_band = smoothstep(0.36, 0.82, lut_a.a);
		sparkle_n = clamp(lut_a.b * 0.55 + lut_b.b * 0.45, 0.0, 1.0);
	} else {
		// Desktop PC exact original procedural path (100% parity)
		float eps = 0.065;
		h_c = sample_wave_height(flow_uv, TIME);
		float h_x = sample_wave_height(flow_uv + vec2(eps, 0.0), TIME);
		float h_y = sample_wave_height(flow_uv + vec2(0.0, eps), TIME);
		gx = (h_x - h_c) / eps;
		gy = (h_y - h_c) / eps;

		float foam_wobble = (h_c - 0.5) * 0.048;
		foam_band = (1.0 - smoothstep(0.0, max(0.001, foam_edge_width), edge_dist + foam_wobble)) * 0.72;
		float foam_ring = (1.0 - smoothstep(0.0, 0.018, abs(edge_dist + foam_wobble - foam_edge_width * 1.38))) * 0.38;
		foam_band = clamp(foam_band + foam_ring, 0.0, 1.0);

		float c1 = voronoi_caustic(flow_uv * 1.65, TIME * 1.15);
		float c2 = voronoi_caustic(flow_uv * 2.55 - flow_dir * TIME * 0.75 + vec2(5.2, 1.9), TIME * 0.85);
		caustics = clamp((c1 * 0.62 + c2 * 0.42) * caustic_intensity, 0.0, 1.0);

		if (is_waterfall > 0.5) {
			float stream_fast = fbm(vec2(UV.x * 11.5, UV.y * 3.4 - TIME * 4.2));
			float stream_slow = fbm(vec2(UV.x * 6.0 + 2.3, UV.y * 2.1 - TIME * 2.3));
			float rib = smoothstep(0.42, 0.76, stream_fast * 0.65 + stream_slow * 0.35);
			float crest_foam = smoothstep(0.60, 0.88, stream_fast) * 0.72;
			float top_lip = (1.0 - smoothstep(0.0, 0.055, UV.y)) * 0.38;
			float splash_base = smoothstep(0.80, 1.0, UV.y) * (0.68 + 0.25 * stream_fast);
			float side_fade = smoothstep(0.0, 0.14, UV.x) * smoothstep(0.0, 0.14, 1.0 - UV.x);
			foam_band = clamp(crest_foam + top_lip + splash_base + rib * 0.26, 0.0, 1.0);
			caustics *= 0.28;
			fall_alpha = clamp((0.56 + 0.38 * clamp(rib + foam_band, 0.0, 1.0)) * side_fade, 0.0, 0.92);
		}

		lantern_band = smoothstep(0.42, 0.88, noise2d(vec2(v_world_pos.x * 0.30, v_world_pos.z * 0.20 + TIME * 0.32)));
		sparkle_n = noise2d(flow_uv * 9.5 + vec2(TIME * 0.85, -TIME * 0.65));
	}

	// Deep twilight teal-indigo water depth gradient (#195c6e shallow -> #0a2838 deep core)
	float depth_t = smoothstep(0.02, 0.34, edge_dist);
	vec3 water_col = mix(shallow_color.rgb, deep_color.rgb, depth_t * 0.88);
	water_col *= (1.0 - bank_ao * 0.42 * (1.0 - is_waterfall));
	water_col += caustic_color.rgb * caustics * (0.16 - depth_t * 0.07);

	// Submerged luminous koi drifting gently beneath the dark teal canal & pond!
	vec3 koi_glow = vec3(0.0);
	if (is_waterfall < 0.5 && koi_amount > 0.05) {
		vec3 raw_koi = sample_submerged_koi(v_world_pos.xz, TIME) * koi_amount * (1.0 - foam_band) * smoothstep(0.04, 0.16, edge_dist);
		water_col = mix(water_col, raw_koi * 0.85, clamp(length(raw_koi) * 0.55, 0.0, 0.65));
		koi_glow = raw_koi * 0.32;
	}

	// Controlled twilight Fresnel reflection preserving deep dark-teal core while reflecting red bridge & lanterns!
	vec3 perturbed_n = normalize(NORMAL + vec3(gx, 0.0, gy) * (ripple_strength * 0.42));
	float ndv = clamp(dot(perturbed_n, normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.6);

	float ripple_slope = clamp(abs(gx) * 0.42 + abs(gy) * 0.50, 0.0, 1.0);
	float warm_glint = pow(clamp(ripple_slope * 1.05, 0.0, 1.0), 3.2) * (0.35 + 0.65 * lantern_band) * (1.0 - foam_band);
	float crisp_sparkle = smoothstep(0.87, 0.97, sparkle_n * (0.58 + 0.52 * ripple_slope)) * (1.0 - foam_band);

	vec3 refl_col = mix(sky_reflect_tint.rgb, lantern_reflect_color.rgb * 0.72, clamp(lantern_band * 0.40 + warm_glint * 0.35, 0.0, 0.68));
	water_col = mix(water_col, refl_col, fresnel * 0.32);

	// Delicate reflective sakura petals drifting on the dark twilight water
	float petal_mask = 0.0;
	if (is_waterfall < 0.5 && petal_amount > 0.05) {
		vec2 puv = v_world_pos.xz * 0.82 + flow_dir * TIME * 0.40;
		vec2 pi = floor(puv);
		vec2 pf = fract(puv);
		vec2 rnd = hash22(pi);
		if (rnd.x < petal_amount * 0.44) {
			vec2 center = 0.25 + 0.50 * rnd + vec2(sin(TIME * 0.9 + rnd.y * 6.28) * 0.08, cos(TIME * 0.7 + rnd.x * 6.28) * 0.06);
			vec2 d = (pf - center) * vec2(1.0, 1.55);
			petal_mask = (1.0 - smoothstep(0.042, 0.082, length(d))) * (1.0 - foam_band * 0.75);
		}
	}

	vec3 final_col = mix(water_col, foam_color.rgb, clamp(foam_band * 0.70, 0.0, 0.82));
	final_col = mix(final_col, petal_color.rgb, petal_mask * 0.85);

	ALBEDO = final_col;
	ROUGHNESS = mix(0.14, 0.48, clamp(foam_band * 0.82 + petal_mask * 0.65 + is_waterfall * 0.28, 0.0, 1.0));
	METALLIC = mix(0.06, 0.0, clamp(foam_band + petal_mask + is_waterfall * 0.8, 0.0, 1.0));
	SPECULAR = mix(0.66, 0.32, clamp(foam_band * 0.75, 0.0, 1.0));

	// Restrained twilight emission: crisp warm glints, subtle waterfall mist & submerged koi (ZERO white blowout!)
	EMISSION = sun_glint_color.rgb * crisp_sparkle * 0.36
		+ lantern_reflect_color.rgb * warm_glint * (0.14 + fresnel * 0.16)
		+ koi_glow
		+ foam_color.rgb * (foam_band * (0.04 + is_waterfall * 0.14))
		+ petal_color.rgb * petal_mask * 0.06;

	float surface_alpha = clamp(mix(shallow_color.a, deep_color.a, depth_t) + foam_band * 0.08 + petal_mask * 0.08, 0.84, 0.98);
	ALPHA = mix(surface_alpha, fall_alpha, is_waterfall);

	float n_str = ripple_strength * (is_waterfall > 0.5 ? 1.35 : 1.0);
	NORMAL_MAP = normalize(vec3(-gx * n_str, -gy * n_str, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = is_waterfall > 0.5 ? 1.15 : 1.25;
}
