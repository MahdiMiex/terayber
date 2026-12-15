shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// District 07 Sun-Baked Dusty Cracked Highway Concrete PBR Shader (Phase 11C):
// Dry dusty industrial concrete slabs, Voronoi/fBM fractures, oil stains, faded amber/ochre
// painted highway lane stripes, expansion seams, and exposed rusted rebar patches.
// Intentionally DRY & DUSTY (high roughness 0.74-0.94) to contrast sharply with Sector 04's glossy rain-wet asphalt!

uniform vec4 concrete_light : source_color = vec4(0.35, 0.30, 0.26, 1.0);
uniform vec4 concrete_dark : source_color = vec4(0.22, 0.18, 0.16, 1.0);
uniform vec4 dust_tint : source_color = vec4(0.46, 0.31, 0.21, 1.0);
uniform vec4 lane_paint_color : source_color = vec4(0.76, 0.55, 0.24, 1.0);
uniform vec4 rebar_rust_color : source_color = vec4(0.44, 0.19, 0.10, 1.0);
uniform float slab_scale : hint_range(0.1, 2.0) = 0.22;
uniform float crack_intensity : hint_range(0.0, 1.0) = 0.78;
uniform float enable_lane_stripes : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.3);
	return fract(p.x * p.y);
}

vec2 hash22(vec2 p) {
	float n = hash21(p);
	return vec2(n, hash21(p + vec2(19.7, 43.1)));
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * value_noise(p);
		p = p * 2.03 + vec2(7.3, 15.9);
		a *= 0.5;
	}
	return v;
}

// Voronoi edge distance for authentic jagged concrete stress fractures
float voronoi_crack(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float md1 = 8.0;
	float md2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(n + g);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < md1) {
				md2 = md1;
				md1 = d;
			} else if (d < md2) {
				md2 = d;
			}
		}
	}
	return sqrt(md2) - sqrt(md1);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = abs(v_world_normal);
	vec2 wp = (wn.y > 0.55) ? v_world_pos.xz : ((wn.x > 0.55) ? v_world_pos.zy : v_world_pos.xy);
	bool is_top = wn.y > 0.55;

	// Concrete macro aggregate + sun-baked ochre dust drift
	float macro = fbm(wp * 0.28);
	float aggregate = value_noise(wp * 11.5) * 0.55 + value_noise(wp * 32.0) * 0.45;
	float dust_drift = smoothstep(0.36, 0.78, fbm(wp * 0.16 + vec2(3.1, 8.4)));

	// Highway concrete slab expansion joints
	vec2 slab_uv = fract(wp * vec2(slab_scale, slab_scale * 1.4));
	float ex = min(slab_uv.x, 1.0 - slab_uv.x);
	float ez = min(slab_uv.y, 1.0 - slab_uv.y);
	float joint_mask = 1.0 - smoothstep(0.006, 0.018, min(ex, ez));

	// Jagged stress cracks warped by fBM noise
	vec2 crack_warp = vec2(fbm(wp * 0.9), fbm(wp * 0.9 + vec2(17.2, 5.4))) * 0.42;
	float v_edge = voronoi_crack(wp * 0.52 + crack_warp);
	float crack_zone = smoothstep(0.35, 0.75, fbm(wp * 0.19 + vec2(9.0, 2.3)));
	float crack_mask = (1.0 - smoothstep(0.012, 0.048, v_edge)) * crack_zone * crack_intensity;

	// Exposed rusted rebar pits in severely spalled concrete pockets
	float spall_noise = fbm(wp * 0.42 + vec2(21.5, 11.8));
	float spall_pit = smoothstep(0.75, 0.85, spall_noise) * crack_intensity;
	float rebar_x = 1.0 - smoothstep(0.06, 0.14, abs(fract(wp.x * 3.8) - 0.5));
	float rebar_z = 1.0 - smoothstep(0.06, 0.14, abs(fract(wp.y * 3.8) - 0.5));
	float rebar_grid = max(rebar_x, rebar_z) * spall_pit;

	// Dark motor-oil / soot stains along vehicle travel lane
	float oil_blob = fbm(wp * 0.34 + vec2(31.2, 6.8));
	float lane_focus = is_top ? (1.0 - smoothstep(0.6, 2.4, abs(v_world_pos.z + 0.15))) : 0.35;
	float oil_stain = smoothstep(0.66, 0.84, oil_blob) * lane_focus * 0.72;

	// Base dusty concrete tone
	vec3 col = mix(concrete_dark.rgb, concrete_light.rgb, clamp(macro * 0.72 + aggregate * 0.28, 0.0, 1.0));
	col = mix(col, dust_tint.rgb, dust_drift * 0.38);

	// Faded painted highway lane stripes (strictly on top road surface)
	if (is_top && enable_lane_stripes > 0.05) {
		float center_dash = (1.0 - smoothstep(0.07, 0.11, abs(v_world_pos.z + 0.25))) * step(0.38, fract(v_world_pos.x * 0.14));
		float curb_line = 1.0 - smoothstep(0.05, 0.08, abs(v_world_pos.z + 1.82));
		float front_line = 1.0 - smoothstep(0.05, 0.08, abs(v_world_pos.z - 1.38));
		float stripe_raw = clamp(center_dash + curb_line * 0.85 + front_line * 0.75, 0.0, 1.0);
		float paint_wear = smoothstep(0.28, 0.72, fbm(wp * 1.45)) * (1.0 - spall_pit * 0.9) * (1.0 - crack_mask * 0.75);
		col = mix(col, lane_paint_color.rgb, stripe_raw * paint_wear * 0.78 * enable_lane_stripes);
	}

	// Spalled concrete cavity & exposed rusted rebar mesh
	col = mix(col, concrete_dark.rgb * 0.42, spall_pit * 0.82);
	col = mix(col, rebar_rust_color.rgb, rebar_grid * 0.92);

	// Expansion joints & dark stress fractures
	col = mix(col, vec3(0.08, 0.065, 0.058), clamp(joint_mask * 0.75 + crack_mask * 0.88, 0.0, 0.92));

	// Oil & soot tire stains
	col = mix(col, vec3(0.09, 0.075, 0.068), oil_stain * 0.65);

	// Dry dusty roughness (0.76..0.94), slightly smoother only inside oil stains & exposed rebar
	float rough = 0.86 + (aggregate - 0.5) * 0.12 - oil_stain * 0.28 - rebar_grid * 0.18;
	float metal = rebar_grid * 0.48;

	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.48, 0.96);
	METALLIC = clamp(metal, 0.0, 0.55);
	SPECULAR = 0.28;
}
