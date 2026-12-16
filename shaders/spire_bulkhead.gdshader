shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Fix Pass D — Syndicate Spire High-Tech PBR Bulkhead & Bio-Lab Wall Shader.
// Samples seamless 512x512 Albedo + Normal + Roughness PNG maps (spire_titanium_bulkhead_*
// or spire_biolab_tile_*) via crisp world-aligned triplanar projection with subtle
// architectural dado/frieze framing, low-bloom recessed status LED channels, and clean
// two-tone clinical steel / pearl-ivory contrast.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 primary_color : source_color = vec4(0.86, 0.91, 0.96, 1.0);
uniform vec4 rib_color : source_color = vec4(0.11, 0.16, 0.22, 1.0);
uniform vec4 strip_color : source_color = vec4(0.32, 0.94, 1.0, 1.0);
uniform vec4 alert_color : source_color = vec4(1.0, 0.24, 0.34, 1.0);
uniform float tex_scale : hint_range(0.1, 4.0) = 0.28;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.15;
uniform float metallic_base : hint_range(0.0, 1.0) = 0.72;
uniform float roughness_bias : hint_range(-0.3, 0.3) = 0.0;
uniform float dado_darken : hint_range(0.0, 0.6) = 0.22;
uniform float strip_energy : hint_range(0.0, 2.5) = 0.78;
uniform float alert_mix : hint_range(0.0, 1.0) = 0.0;
uniform float strip_height_y : hint_range(0.0, 10.0) = 2.65;
uniform float enable_status_strip : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(217.31, 513.79));
	p += dot(p, p + 31.17);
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
	vec2 tri_uv;
	float horiz;
	if (wn.y >= wn.x && wn.y >= wn.z) {
		tri_uv = v_world_pos.xz;
		horiz = v_world_pos.x;
	} else if (wn.x >= wn.z) {
		tri_uv = vec2(v_world_pos.z, -v_world_pos.y);
		horiz = v_world_pos.z;
	} else {
		tri_uv = vec2(v_world_pos.x, -v_world_pos.y);
		horiz = v_world_pos.x;
	}
	float vert = v_world_pos.y;

	vec2 uv = tri_uv * tex_scale;
	vec3 tex_alb = texture(albedo_tex, uv).rgb;
	vec3 tex_nrm = texture(normal_tex, uv).rgb;
	float tex_rgh = texture(rough_tex, uv).r;

	// Subtle macro tonal variation so long 80m walls never look repetitively tiled
	float macro = value_noise(tri_uv * 0.14 + vec2(4.1, 7.3));
	vec3 plate_col = tex_alb * primary_color.rgb * (0.93 + 0.14 * macro);

	// Architectural dado base (Y < 1.32) & upper header frieze (Y > 5.55) framing
	float is_wall = 1.0 - step(0.65, wn.y);
	float lower_dado = (1.0 - smoothstep(1.26, 1.36, vert)) * is_wall;
	float upper_frieze = smoothstep(5.50, 5.64, vert) * is_wall;
	float dado_seam = (1.0 - smoothstep(0.015, 0.036, abs(vert - 1.32))) * is_wall;
	float frieze_seam = (1.0 - smoothstep(0.015, 0.036, abs(vert - 5.56))) * is_wall;

	plate_col = mix(plate_col, plate_col * (1.0 - dado_darken) + rib_color.rgb * 0.12, clamp(lower_dado + upper_frieze * 0.75, 0.0, 1.0));
	plate_col = mix(plate_col, rib_color.rgb * 0.42, clamp(dado_seam + frieze_seam, 0.0, 1.0) * 0.90);

	// Crisp recessed waist LED status channel + upper telemetry pips (strictly low-bloom)
	float strip_dist = abs(vert - strip_height_y);
	float led_dash = step(0.16, fract(horiz * 0.92));
	float strip_core = (1.0 - smoothstep(0.016, 0.034, strip_dist)) * led_dash * enable_status_strip * is_wall;
	float strip_channel = (1.0 - smoothstep(0.034, 0.095, strip_dist)) * (1.0 - strip_core) * enable_status_strip * is_wall;

	float hi_dist = abs(vert - 5.38);
	float hi_pip = (1.0 - smoothstep(0.012, 0.025, hi_dist)) * step(0.68, fract(horiz * 0.65)) * enable_status_strip * is_wall;
	float hi_channel = (1.0 - smoothstep(0.025, 0.062, hi_dist)) * (1.0 - hi_pip) * enable_status_strip * is_wall;

	plate_col = mix(plate_col, rib_color.rgb * 0.25, clamp(strip_channel + hi_channel, 0.0, 1.0) * 0.92);

	vec3 active_strip_col = mix(strip_color.rgb, alert_color.rgb, alert_mix);
	float pulse = 0.88 + 0.12 * sin(TIME * (2.0 + alert_mix * 4.2) + horiz * 0.28);
	float led_mask = clamp(strip_core + hi_pip * 0.68, 0.0, 1.0);

	// Seam & groove pixels automatically have higher roughness and lower metallic
	float rough = clamp(tex_rgh + roughness_bias + (dado_seam + frieze_seam) * 0.35 + (strip_channel + hi_channel) * 0.28, 0.14, 0.92);
	float metal = clamp(metallic_base * (1.18 - tex_rgh * 0.85) - (dado_seam + frieze_seam) * 0.45, 0.06, 0.92);

	ALBEDO = mix(plate_col, active_strip_col, led_mask * 0.92);
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = 0.62;
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth;
	EMISSION = active_strip_col * (led_mask * strip_energy * pulse);
}
