shader_type sky;

// Lively deep twilight-indigo neo-noir city-haze horizon sky shader.
// Silhouettes 3D buildings clearly without collapsing to #000000 or washing out white.

uniform vec3 horizon_color : source_color = vec3(0.114, 0.208, 0.310); // #1d354f
uniform vec3 mid_color : source_color = vec3(0.067, 0.125, 0.212);     // #112036
uniform vec3 zenith_color : source_color = vec3(0.031, 0.059, 0.114);  // #080f1d
uniform vec3 smog_tint : source_color = vec3(0.165, 0.282, 0.408);
uniform float sky_energy_multiplier : hint_range(0.1, 2.0) = 0.85;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = dir.y;

	vec3 col = horizon_color;
	if (h >= 0.0) {
		float t_mid = smoothstep(0.0, 0.22, h);
		float t_zen = smoothstep(0.18, 0.68, h);
		col = mix(horizon_color, mid_color, t_mid);
		col = mix(col, zenith_color, t_zen);
	} else {
		float t_low = smoothstep(0.0, -0.30, h);
		col = mix(horizon_color, zenith_color, t_low);
	}

	// Subtle layered rain-cloud & distant city-smog glow band near horizon
	float az = atan(dir.x, -dir.z);
	float cloud_band = vnoise(vec2(az * 3.8 + TIME * 0.008, h * 9.0)) * 0.65
		+ vnoise(vec2(az * 8.5 - TIME * 0.012, h * 18.0)) * 0.35;
	float smog_mask = exp(-pow((h - 0.05) / 0.14, 2.0));
	col = mix(col, smog_tint, smog_mask * (0.18 + cloud_band * 0.22));

	// Keep sky cleanly immune to whiteout while framing skyscraper silhouettes
	COLOR = col * sky_energy_multiplier;
}
