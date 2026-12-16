shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Fix Pass B — Luminous Studio Ghibli / Makoto Shinkai Stylized Anime Water Shader
// for Cloudhaven Cloud-Canal (under Vermilion Taikobashi Drum Bridge), Spirit Pond & Waterfalls.
// Features glistening turquoise-emerald depth gradients, scrolling crisp sunlit white Voronoi
// cellular caustics, gentle wave ripples, cerulean sky-blue Fresnel sheen, soft shoreline foam,
// and delicate drifting pink sakura petals on the water surface!

uniform vec4 shallow_color : source_color = vec4(0.18, 0.84, 0.78, 0.92);
uniform vec4 deep_color : source_color = vec4(0.05, 0.46, 0.64, 0.96);
uniform vec4 caustic_color : source_color = vec4(0.92, 1.0, 0.98, 1.0);
uniform vec4 foam_color : source_color = vec4(0.96, 0.99, 1.0, 0.96);
uniform vec4 sky_reflect_tint : source_color = vec4(0.56, 0.86, 1.0, 1.0);
uniform vec4 sun_glint_color : source_color = vec4(1.0, 0.97, 0.84, 1.0);
uniform vec4 petal_color : source_color = vec4(1.0, 0.78, 0.88, 1.0);

uniform vec2 flow_dir = vec2(0.06, 0.34);
uniform float ripple_scale : hint_range(0.2, 6.0) = 1.65;
uniform float ripple_strength : hint_range(0.0, 0.4) = 0.085;
uniform float caustic_intensity : hint_range(0.0, 1.5) = 0.78;
uniform float foam_edge_width : hint_range(0.0, 0.35) = 0.095;
uniform float petal_amount : hint_range(0.0, 1.0) = 0.65;
uniform float is_waterfall : hint_range(0.0, 1.0) = 0.0;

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

// Animated Voronoi cellular ridge caustic (crisp anime sunlit water web!)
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
	return 1.0 - smoothstep(0.02, 0.14, edge);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (is_waterfall < 0.5) {
		float wave = sin(wp.x * 1.25 + TIME * 1.65) * 0.016 + cos(wp.z * 1.45 - TIME * 1.25) * 0.012;
		VERTEX.y += wave;
	}
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 flow_uv = v_world_pos.xz * 0.34 * ripple_scale + flow_dir * TIME;
	if (is_waterfall > 0.5) {
		flow_uv = vec2(UV.x * 4.2 * ripple_scale, UV.y * 2.8 * ripple_scale - TIME * 1.85);
	}

	float n1 = noise2d(flow_uv * 2.1);
	float n2 = noise2d(flow_uv * 3.7 - flow_dir * TIME * 1.2 + vec2(3.4, 7.1));
	float ripple = n1 * 0.58 + n2 * 0.42;

	// Shoreline foam mask with organic wavy contour
	float edge_x = min(UV.x, 1.0 - UV.x);
	float edge_y = min(UV.y, 1.0 - UV.y);
	float edge_dist = min(edge_x, edge_y);
	float foam_wobble = (ripple - 0.5) * 0.055;
	float foam_band = 1.0 - smoothstep(0.0, max(0.001, foam_edge_width), edge_dist + foam_wobble);
	// Crisp anime inner foam accent line
	float foam_ring = (1.0 - smoothstep(0.0, 0.024, abs(edge_dist + foam_wobble - foam_edge_width * 1.35))) * 0.48;
	foam_band = clamp(foam_band + foam_ring, 0.0, 1.0);

	// Dual-layer scrolling sunlit cellular caustics
	float c1 = voronoi_caustic(flow_uv * 1.55, TIME * 1.15);
	float c2 = voronoi_caustic(flow_uv * 2.40 - flow_dir * TIME * 0.8 + vec2(5.2, 1.9), TIME * 0.90);
	float caustics = clamp((c1 * 0.68 + c2 * 0.48) * caustic_intensity, 0.0, 1.0);

	if (is_waterfall > 0.5) {
		float streak = noise2d(vec2(UV.x * 13.0, UV.y * 3.8 - TIME * 3.2));
		float fall_foam = smoothstep(0.44, 0.78, streak) * 0.62;
		float lip_foam = smoothstep(0.78, 1.0, UV.y) * 0.88 + (1.0 - smoothstep(0.0, 0.16, UV.y)) * 0.65;
		foam_band = clamp(foam_band * 0.5 + fall_foam + lip_foam, 0.0, 1.0);
		caustics *= 0.45;
	}

	// Luminous turquoise-emerald anime depth color (rich Ghibli saturation — never washes out white!)
	float depth_t = smoothstep(0.02, 0.36, edge_dist);
	vec3 water_col = mix(shallow_color.rgb, deep_color.rgb, depth_t * 0.80);
	// Add sparkling sunlit turquoise-white caustics
	water_col = mix(water_col, caustic_color.rgb, caustics * (0.42 - depth_t * 0.12));

	// Sky-blue anime Fresnel sheen reflecting the Ghibli cerulean sky
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.8);
	water_col = mix(water_col, sky_reflect_tint.rgb, fresnel * 0.34);

	// Crisp animated sunlit diamond sparkles
	float sparkle_n = noise2d(flow_uv * 8.5 + vec2(TIME * 0.7, -TIME * 0.5));
	float sparkle = smoothstep(0.85, 0.96, sparkle_n * (0.65 + 0.55 * c1)) * (1.0 - foam_band);

	// Delicate pink sakura petals floating gently along the water current!
	float petal_mask = 0.0;
	if (is_waterfall < 0.5 && petal_amount > 0.05) {
		vec2 puv = v_world_pos.xz * 0.85 + flow_dir * TIME * 0.45;
		vec2 pi = floor(puv);
		vec2 pf = fract(puv);
		vec2 rnd = hash22(pi);
		if (rnd.x < petal_amount * 0.42) {
			vec2 center = 0.25 + 0.50 * rnd + vec2(sin(TIME * 0.9 + rnd.y * 6.28) * 0.08, cos(TIME * 0.7 + rnd.x * 6.28) * 0.06);
			vec2 d = (pf - center) * vec2(1.0, 1.55);
			petal_mask = (1.0 - smoothstep(0.045, 0.085, length(d))) * (1.0 - foam_band * 0.8);
		}
	}

	vec3 final_col = mix(water_col, foam_color.rgb, clamp(foam_band * 0.80, 0.0, 0.88));
	final_col = mix(final_col, petal_color.rgb, petal_mask * 0.94);

	ALBEDO = final_col;
	ROUGHNESS = mix(0.10, 0.42, clamp(foam_band * 0.8 + petal_mask * 0.6, 0.0, 1.0));
	METALLIC = 0.05 * (1.0 - foam_band) * (1.0 - petal_mask);
	SPECULAR = 0.72;
	EMISSION = caustic_color.rgb * caustics * 0.14
		+ sun_glint_color.rgb * sparkle * 0.45
		+ foam_color.rgb * (foam_band * 0.08 + is_waterfall * 0.08)
		+ petal_color.rgb * petal_mask * 0.08;
	ALPHA = clamp(mix(shallow_color.a, deep_color.a, depth_t) + foam_band * 0.08 + petal_mask * 0.10, 0.84, 0.99);

	float dx = (n1 - 0.5) * 2.0;
	float dz = (n2 - 0.5) * 2.0;
	NORMAL_MAP = normalize(vec3(dx * ripple_strength, dz * ripple_strength, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.65;
}
