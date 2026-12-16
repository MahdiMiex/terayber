shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Fix Pass C — District 07 Sun-Baked Cracked Viaduct Concrete & Brutalist Pier PBR Shader.
// Samples seamless 512x512 Albedo + Normal + Roughness PNG maps (d07_cracked_viaduct_* for
// roadway/sidewalk slabs, d07_concrete_pillar_* for monumental ribbed piers/walls) via crisp
// world-aligned triplanar projection + optional weathered painted highway lane stripes.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 concrete_light : source_color = vec4(0.86, 0.83, 0.79, 1.0);
uniform vec4 concrete_dark : source_color = vec4(0.56, 0.53, 0.50, 1.0);
uniform vec4 dust_tint : source_color = vec4(0.68, 0.48, 0.33, 1.0);
uniform vec4 lane_paint_color : source_color = vec4(0.84, 0.62, 0.24, 1.0);
uniform vec4 rebar_rust_color : source_color = vec4(0.50, 0.24, 0.14, 1.0);
uniform float slab_scale : hint_range(0.08, 2.5) = 0.24;
uniform float crack_intensity : hint_range(0.0, 1.0) = 0.78;
uniform float enable_lane_stripes : hint_range(0.0, 1.0) = 1.0;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.05;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.3);
	return fract(p.x * p.y);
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

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = abs(v_world_normal);
	bool is_top = (wn.y >= wn.x && wn.y >= wn.z);
	vec2 wp;
	if (is_top) {
		wp = v_world_pos.xz;
	} else if (wn.x >= wn.z) {
		wp = vec2(v_world_pos.z, -v_world_pos.y);
	} else {
		wp = vec2(v_world_pos.x, -v_world_pos.y);
	}

	vec2 uv = wp * slab_scale;
	vec3 tex_albedo = texture(albedo_tex, uv).rgb;
	vec3 tex_normal = texture(normal_tex, uv).rgb;
	float tex_rough = texture(rough_tex, uv).r;

	// Macro dust & slab modulation to keep 400m viaduct rich and non-repetitive
	float macro_n = value_noise(wp * 0.14 + vec2(4.2, 7.9));
	float dust_drift = smoothstep(0.42, 0.84, value_noise(wp * 0.11 + vec2(13.1, 2.3)));

	vec3 tint_mix = mix(concrete_dark.rgb, concrete_light.rgb, 0.65 + 0.35 * macro_n);
	vec3 col = tex_albedo * clamp(tint_mix * 1.48 + vec3(0.24), vec3(0.62), vec3(1.30));

	// Subtle warm sun-baked dust drift on top decks (kept restrained to preserve contrast!)
	float dust_w = dust_drift * (is_top ? 0.22 : 0.10);
	col = mix(col, dust_tint.rgb * (0.72 + 0.40 * tex_albedo.r), dust_w);

	// Faded painted highway lane stripes strictly on top road deck
	if (is_top && enable_lane_stripes > 0.05) {
		float center_dash = (1.0 - smoothstep(0.07, 0.11, abs(v_world_pos.z + 0.25))) * step(0.38, fract(v_world_pos.x * 0.14));
		float curb_line = 1.0 - smoothstep(0.05, 0.08, abs(v_world_pos.z + 1.82));
		float front_line = 1.0 - smoothstep(0.05, 0.08, abs(v_world_pos.z - 1.38));
		float stripe_raw = clamp(center_dash + curb_line * 0.85 + front_line * 0.72, 0.0, 1.0);
		float wear_n = value_noise(wp * 1.65) * 0.65 + value_noise(wp * 5.2) * 0.35;
		float paint_wear = smoothstep(0.24, 0.66, wear_n) * smoothstep(0.16, 0.30, tex_albedo.r);
		col = mix(col, lane_paint_color.rgb, stripe_raw * paint_wear * 0.80 * enable_lane_stripes);
	}

	// Dry dusty concrete roughness with smooth oil stains preserved directly from rough_tex
	float rough = clamp(tex_rough + dust_w * 0.10, 0.36, 0.96);
	// Slight metallic sheen on exposed rebar/bolts detected by warm-rust hue & lower roughness
	float rebar_hint = smoothstep(0.14, 0.26, tex_albedo.r - tex_albedo.b) * (1.0 - smoothstep(0.45, 0.72, tex_rough));

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = clamp(rebar_hint * 0.45, 0.0, 0.48);
	SPECULAR = 0.34;
	NORMAL_MAP = tex_normal;
	NORMAL_MAP_DEPTH = normal_depth * (0.70 + 0.30 * crack_intensity);
}
