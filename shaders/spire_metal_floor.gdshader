shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Fix Pass D — Syndicate Spire High-Tech PBR Circuit Deck & Bio-Lab Floor Shader.
// Samples seamless 512x512 Albedo + Normal + Roughness PNG maps (spire_circuit_floor_*
// or spire_biolab_tile_*) via crisp world-aligned triplanar projection, layered with
// a sleek reflective center optical circuit spine and crisp cyan lane-guide channels.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 titanium_color : source_color = vec4(0.86, 0.92, 0.98, 1.0);
uniform vec4 glass_panel_color : source_color = vec4(0.05, 0.095, 0.145, 1.0);
uniform vec4 seam_color : source_color = vec4(0.025, 0.036, 0.052, 1.0);
uniform vec4 accent_strip_color : source_color = vec4(0.32, 0.94, 1.0, 1.0);
uniform vec4 alert_strip_color : source_color = vec4(1.0, 0.24, 0.34, 1.0);
uniform float accent_energy : hint_range(0.0, 2.5) = 0.72;
uniform float panel_scale : hint_range(0.1, 4.0) = 0.34;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.12;
uniform float glass_roughness : hint_range(0.04, 0.40) = 0.08;
uniform float metallic_base : hint_range(0.1, 1.0) = 0.80;
uniform float alert_mix : hint_range(0.0, 1.0) = 0.0;
uniform float keep_cyan_rim : hint_range(0.0, 1.0) = 0.0;
uniform float enable_lane_inlay : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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
	if (wn.y >= wn.x && wn.y >= wn.z) {
		tri_uv = v_world_pos.xz;
	} else if (wn.x >= wn.z) {
		tri_uv = vec2(v_world_pos.z, -v_world_pos.y);
	} else {
		tri_uv = vec2(v_world_pos.x, -v_world_pos.y);
	}

	vec2 uv = tri_uv * panel_scale;
	vec3 tex_alb = texture(albedo_tex, uv).rgb;
	vec3 tex_nrm = texture(normal_tex, uv).rgb;
	float tex_rgh = texture(rough_tex, uv).r;

	float macro = value_noise(tri_uv * 0.16 + vec2(2.7, 9.1));
	vec3 base_col = tex_alb * titanium_color.rgb * (0.93 + 0.14 * macro);

	// Corridor Z-zone layering on top horizontal deck surfaces (walk lane centered at Z = -0.28)
	float is_top = step(0.65, wn.y) * enable_lane_inlay;
	vec2 wp = v_world_pos.xz;
	float dist_center = abs(wp.y + 0.28);

	// 1) Central smoked-glass & traveling optical circuit inlay spine (Z in -0.78 .. +0.22)
	float center_inlay_zone = (1.0 - smoothstep(0.46, 0.54, dist_center)) * is_top;
	float cross_rib_open = smoothstep(0.085, 0.145, abs(fract(wp.x * 0.172) - 0.5));
	float glass_mask = center_inlay_zone * cross_rib_open;

	// Crisp optical circuit traces glowing subtly beneath the center smoked glass
	float trace_lane1 = 1.0 - smoothstep(0.012, 0.026, abs(wp.y + 0.46));
	float trace_lane2 = 1.0 - smoothstep(0.012, 0.026, abs(wp.y + 0.10));
	float trace_cross = (1.0 - smoothstep(0.014, 0.030, abs(fract(wp.x * 0.344) - 0.5))) * step(abs(wp.y + 0.28), 0.19);
	float circuit_mask = clamp((trace_lane1 + trace_lane2) * 0.65 + trace_cross * 0.80, 0.0, 1.0) * glass_mask;
	float data_wave = 0.42 + 0.58 * pow(0.5 + 0.5 * sin(wp.x * 0.85 - TIME * 2.6), 3.0);

	// Blend smoked glass panel subtly over the PBR texture so panel structure still reads underneath
	vec3 glass_col = mix(base_col * 0.42, glass_panel_color.rgb, 0.72);
	base_col = mix(base_col, glass_col, glass_mask * 0.88);

	// 2) Crisp recessed lane guide LED rails flanking the walkway (Z = -1.32 and Z = +0.76)
	float rail_back = 1.0 - smoothstep(0.016, 0.034, abs(wp.y + 1.32));
	float rail_front = 1.0 - smoothstep(0.016, 0.034, abs(wp.y - 0.76));
	float rail_dash = step(0.16, fract(wp.x * 0.38));
	float strip_mask = clamp((rail_back + rail_front) * rail_dash, 0.0, 1.0) * is_top;

	float rail_groove = clamp(
		(1.0 - smoothstep(0.034, 0.064, abs(wp.y + 1.32))) +
		(1.0 - smoothstep(0.034, 0.064, abs(wp.y - 0.76))),
		0.0, 1.0
	) * (1.0 - strip_mask) * is_top;
	base_col = mix(base_col, seam_color.rgb * 0.75, rail_groove * 0.86);

	// Color routing: in Sub-Zone 5 Reactor Core (keep_cyan_rim=1.0), center circuit pulses molten crimson-amber
	// while the outer floor-circuit rim rails stay razor-sharp cool cyan for cinematic two-tone contrast!
	vec3 center_col = mix(accent_strip_color.rgb, alert_strip_color.rgb, alert_mix);
	vec3 rim_col = mix(center_col, accent_strip_color.rgb, keep_cyan_rim);
	float pulse = 0.88 + 0.12 * sin(TIME * (1.9 + alert_mix * 3.8) + wp.x * 0.24);

	float circuit_emit = circuit_mask * 0.56 * data_wave;
	vec3 emit_col = (rim_col * strip_mask + center_col * circuit_emit) * (accent_energy * pulse);

	float mat_rough = mix(clamp(tex_rgh, 0.14, 0.88), glass_roughness, glass_mask * 0.86);
	mat_rough = clamp(mat_rough + rail_groove * 0.26, 0.06, 0.90);

	float mat_metal = mix(clamp(metallic_base * (1.16 - tex_rgh * 0.82), 0.12, 0.92), 0.92, glass_mask * 0.72);
	mat_metal *= (1.0 - rail_groove * 0.55);

	ALBEDO = mix(base_col, rim_col, strip_mask * 0.88);
	ALBEDO = mix(ALBEDO, center_col, circuit_mask * 0.42);
	METALLIC = clamp(mat_metal, 0.10, 0.94);
	ROUGHNESS = mat_rough;
	SPECULAR = mix(0.68, 0.94, glass_mask);
	NORMAL_MAP = mix(tex_nrm, vec3(0.5, 0.5, 1.0), glass_mask * 0.72);
	NORMAL_MAP_DEPTH = normal_depth;
	EMISSION = emit_col;
}
