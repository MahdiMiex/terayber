shader_type sky;

// Multi-Biome Atmospheric Sky Dome:
// Smoothly transitions between Rainy Neon-Noir Twilight, Golden-Hour Sunset Outskirts,
// and Deep Subterranean/Indoor ambient tones via BiomeMoodController.

uniform vec3 horizon_color : source_color = vec3(0.106, 0.204, 0.302);
uniform vec3 mid_color : source_color = vec3(0.063, 0.133, 0.212);
uniform vec3 zenith_color : source_color = vec3(0.031, 0.075, 0.133);
uniform vec3 smog_tint : source_color = vec3(0.133, 0.255, 0.373);
uniform vec3 searchlight_color : source_color = vec3(0.36, 0.65, 0.81);
uniform float searchlight_strength : hint_range(0.0, 1.5) = 0.26;
uniform vec3 sun_glow_color : source_color = vec3(1.0, 0.66, 0.28);
uniform float sun_glow_strength : hint_range(0.0, 2.0) = 0.0;
uniform vec3 sun_direction = vec3(-0.62, 0.16, -0.76);
uniform float sky_energy_multiplier : hint_range(0.05, 2.0) = 0.94;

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

float eval_searchlight(float az, float h, float origin_az, float tilt, float width_scale) {
	if (h < 0.01 || h > 0.42) {
		return 0.0;
	}
	float beam_az = origin_az + h * tilt;
	float d_az = abs(az - beam_az);
	float half_w = 0.012 + h * width_scale;
	float radial = exp(-pow(d_az / half_w, 2.0));
	float v_env = smoothstep(0.02, 0.09, h) * (1.0 - smoothstep(0.16, 0.40, h));
	return radial * v_env;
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
		float t_low = smoothstep(0.0, -0.28, h);
		col = mix(horizon_color, zenith_color, t_low);
	}

	// Layered cloud & horizon haze band
	float az = atan(dir.x, -dir.z);
	float cloud_a = vnoise(vec2(az * 3.6 + TIME * 0.009, h * 9.0));
	float cloud_b = vnoise(vec2(az * 8.8 - TIME * 0.013, h * 18.0));
	float cloud_band = cloud_a * 0.65 + cloud_b * 0.35;
	float smog_mask = exp(-pow((h - 0.055) / 0.16, 2.0));
	col = mix(col, smog_tint, smog_mask * (0.20 + cloud_band * 0.26));

	// Golden-hour sunset solar halo & warm atmospheric rays (blended smoothly in Outskirts)
	if (sun_glow_strength > 0.01) {
		vec3 sdir = normalize(sun_direction);
		float sdot = max(dot(dir, sdir), 0.0);
		float halo = pow(sdot, 7.0) * 0.55 + pow(sdot, 42.0) * 0.90;
		float disk = smoothstep(0.9965, 0.9988, sdot) * 1.15;
		float ray_band = (0.55 + 0.45 * cloud_band) * pow(sdot, 3.0) * exp(-pow((h - 0.10) / 0.22, 2.0));
		col += sun_glow_color * ((halo + disk + ray_band * 0.45) * sun_glow_strength);
	}

	// Subtle distant searchlight beams sweeping slowly across clouds (city night mood)
	if (searchlight_strength > 0.005) {
		float sl1 = eval_searchlight(az, h, -0.58, sin(TIME * 0.24) * 0.48 + 0.12, 0.085);
		float sl2 = eval_searchlight(az, h, 0.14, sin(TIME * 0.18 + 2.1) * 0.52 - 0.10, 0.095);
		float sl3 = eval_searchlight(az, h, 0.68, sin(TIME * 0.21 + 4.4) * 0.44 - 0.18, 0.080);
		float beam_sum = clamp(sl1 + sl2 * 0.85 + sl3 * 0.78, 0.0, 1.0);
		float cloud_bounce = 0.48 + 0.52 * cloud_band;
		col += searchlight_color * (beam_sum * cloud_bounce * searchlight_strength);
	}

	COLOR = col * sky_energy_multiplier;
}
