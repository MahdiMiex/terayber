shader_type sky;

// Port Sector 07 — Physical Coastal Atmospheric Sky & Volumetric-Style Cumulus/Cirrus Shader.
// Rich Rayleigh/Mie coastal sky gradient (deep sapphire zenith -> vivid azure mid-sky -> misty
// sunlit horizon) + sculpted organic billowing cumulus clouds (sunlit cream-white tops, cool
// lavender-slate undersides, silver-lining Mie glow) + high-altitude wispy cirrus streaks.
// ZERO voxel/box clouds! Automatically drives Vulkan Forward+ Sky IBL reflections.

uniform vec3 zenith_color : source_color = vec3(0.062, 0.245, 0.520);   // Deep rich sapphire (#103f85)
uniform vec3 mid_sky_color : source_color = vec3(0.215, 0.495, 0.775);  // Vivid coastal azure (#377ec6)
uniform vec3 horizon_color : source_color = vec3(0.785, 0.878, 0.945);  // Bright misty sunlit horizon (#c8e0f1)
uniform vec3 ocean_bounce_color : source_color = vec3(0.032, 0.145, 0.250); // Deep maritime lower bounce

uniform vec3 sun_disc_color : source_color = vec3(1.0, 0.93, 0.78);
uniform vec3 cloud_lit_color : source_color = vec3(1.0, 0.975, 0.930);
uniform vec3 cloud_shade_color : source_color = vec3(0.46, 0.56, 0.72); // Distinct cool lavender-slate belly

uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.50;
uniform float cloud_speed : hint_range(0.0, 0.2) = 0.010;
uniform float cirrus_strength : hint_range(0.0, 1.0) = 0.40;
uniform float sky_exposure : hint_range(0.5, 2.5) = 1.12;
uniform float mobile_fast_shader : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise_lut : filter_linear_mipmap, repeat_enable;

vec2 _hash22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}

float snoise(vec2 p) {
	const float K1 = 0.366025404;
	const float K2 = 0.211324865;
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

// Smooth organic billowed FBM (soft rounded cumulus puffs — ZERO blocky or sharp polygon edges!)
float fbm_billow(vec2 p, int octaves) {
	float v = 0.0;
	float a = 0.52;
	const mat2 R = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 5; i++) {
		if (i >= octaves) {
			break;
		}
		float n = snoise(p) * 0.5 + 0.5;
		// Gently round puff tops like real cumulus cauliflower billows
		float billow = mix(n, 1.0 - abs(n * 2.0 - 1.0), 0.34);
		v += a * billow;
		p = R * p * 2.05 + vec2(13.7, 7.3);
		a *= 0.48;
	}
	return v;
}

float sample_cumulus(vec2 uv, float t, int octaves) {
	vec2 drift = vec2(t * 1.0, t * 0.24);
	vec2 p = uv + drift;
	vec2 warp = vec2(
		fbm_billow(p * 0.55 + vec2(3.1, 8.7), 3),
		fbm_billow(p * 0.55 + vec2(17.4, 2.9), 3)
	) - vec2(0.5);
	float macro_bank = fbm_billow(p * 0.62 + warp * 0.75, 3);
	float puffs = fbm_billow(p * 1.38 + warp * 1.15, octaves);
	float combined = macro_bank * 0.58 + puffs * 0.42;
	float thresh = 0.94 - cloud_coverage * 0.72;
	return smoothstep(thresh - 0.04, thresh + 0.22, combined);
}

float sample_cumulus_fast(vec2 uv, float t) {
	vec2 p = uv + vec2(t * 1.0, t * 0.24);
	vec4 w = texture(noise_lut, p * 0.085 + vec2(0.19, 0.43));
	vec2 warp = (w.rg - vec2(0.5)) * 0.12;
	vec4 c = texture(noise_lut, p * 0.145 + warp);
	float combined = mix(0.22, 0.92, c.a * 0.52 + c.g * 0.48);
	float thresh = 0.94 - cloud_coverage * 0.72;
	return smoothstep(thresh - 0.04, thresh + 0.22, combined);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float y = dir.y;
	float sun_dot = max(dot(dir, sun_dir), 0.0);

	// 1. Natural Rayleigh/Mie Coastal Sky Gradient
	float elev = clamp(y, 0.0, 1.0);
	vec3 sky_col = mix(horizon_color, mid_sky_color, pow(elev, 0.40));
	sky_col = mix(sky_col, zenith_color, pow(elev, 1.12));

	// Warm golden-morning Mie solar halo & eastern horizon limb glow
	float mie_wide = pow(sun_dot, 4.5) * 0.28 * (1.0 - elev * 0.50);
	float mie_tight = pow(sun_dot, 40.0) * 0.60;
	float az_sun = max(dot(normalize(vec3(dir.x, 0.0, dir.z)), normalize(vec3(sun_dir.x, 0.0, sun_dir.z))), 0.0);
	float horizon_warm = exp(-abs(y) * 9.0) * (0.16 + 0.40 * pow(az_sun, 2.0));
	sky_col += vec3(1.0, 0.88, 0.68) * (mie_wide + horizon_warm * 0.22);
	sky_col += sun_disc_color * mie_tight;

	// Crisp glowing golden morning sun disc (feeds real HDR reflections into water & glass skyscrapers!)
	float sun_disc = smoothstep(0.9980, 0.9993, sun_dot);
	float sun_corona = pow(sun_dot, 200.0) * 2.5;
	sky_col += sun_disc_color * (sun_disc * 10.0 + sun_corona);

	// 2. Multi-Layered Sculpted Coastal Cumulus & High-Altitude Cirrus Clouds
	if (y > 0.003) {
		int octs = AT_CUBEMAP_PASS ? 3 : 5;
		float t = TIME * cloud_speed;

		// Curved atmospheric shell tuned so lush billowing cumulus banks sit right in camera view (y = 0.04..0.42)!
		float shell_h = y + 0.19;
		vec2 dome_uv = dir.xz / (shell_h * 0.92);

		// High-altitude wispy coastal cirrus streaks across the deep sapphire upper sky
		vec2 cirrus_uv = dome_uv * vec2(0.36, 0.88) + vec2(t * 0.45, -t * 0.14);
		float cirrus_n;
		float dens;
		float self_shadow;
		vec2 cum_uv = dome_uv * 0.56 + vec2(2.35, -1.65);
		vec2 light_step = normalize(sun_dir.xz + vec2(0.0001)) * 0.13;
		if (mobile_fast_shader > 0.5) {
			vec4 cir_lut = texture(noise_lut, cirrus_uv * 0.16 + vec2(0.27, 0.61));
			cirrus_n = mix(0.22, 0.92, cir_lut.g * 0.65 + cir_lut.b * 0.35);
			dens = sample_cumulus_fast(cum_uv, t);
			float dens_s1 = sample_cumulus_fast(cum_uv + light_step * 1.4, t);
			self_shadow = clamp(dens_s1 * 0.88 + dens * 0.20, 0.0, 1.0);
		} else {
			float c_warp = snoise(cirrus_uv * 0.85 + vec2(4.2, 9.1)) * 0.72;
			cirrus_n = fbm_billow(cirrus_uv * 1.35 + vec2(c_warp, -c_warp * 0.55), AT_CUBEMAP_PASS ? 2 : 4);
			dens = sample_cumulus(cum_uv, t, octs);
			float dens_s1 = sample_cumulus(cum_uv + light_step, t, AT_CUBEMAP_PASS ? 2 : 4);
			float dens_s2 = sample_cumulus(cum_uv + light_step * 2.4, t, 3);
			float dens_above = sample_cumulus(cum_uv * 0.94 + vec2(0.0, -0.05), t, 3);
			self_shadow = clamp(dens_s1 * 0.58 + dens_s2 * 0.30 + dens_above * 0.24, 0.0, 1.0);
		}
		float cirrus_mask = smoothstep(0.56, 0.82, cirrus_n) * cirrus_strength;
		float horizon_fade = smoothstep(0.012, 0.11, y);
		vec3 cirrus_col = mix(vec3(0.84, 0.91, 0.98), cloud_lit_color, 0.55 + 0.45 * pow(sun_dot, 2.0));
		sky_col = mix(sky_col, cirrus_col, cirrus_mask * horizon_fade * 0.58);

		float lit_factor = clamp(1.08 - self_shadow * 0.86 + (1.0 - dens) * 0.16, 0.10, 1.0);

		vec3 c_col = mix(cloud_shade_color, cloud_lit_color, smoothstep(0.12, 0.84, lit_factor));
		// Silver lining / warm Mie rim glow on thin cloud edges near the sun
		float silver_lining = pow(sun_dot, 5.0) * (1.0 - dens * 0.50) * dens * 1.15;
		c_col += sun_disc_color * silver_lining;
		// Gentle coastal atmospheric horizon fade for distant cloud banks
		float dist_haze = 1.0 - smoothstep(0.015, 0.18, y);
		c_col = mix(c_col, horizon_color * 1.03, dist_haze * 0.62);

		float cloud_alpha = clamp(dens * horizon_fade * 0.96, 0.0, 0.97);
		sky_col = mix(sky_col, c_col, cloud_alpha);
	} else {
		float down_t = clamp(-y, 0.0, 1.0);
		sky_col = mix(horizon_color * 0.84, ocean_bounce_color, pow(down_t, 0.35));
	}

	COLOR = sky_col * sky_exposure;
}
