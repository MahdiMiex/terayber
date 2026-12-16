shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Fix Pass D — Sub-Zone 5 Crimson Reactor Core Heavy Obsidian Heat-Shield Armor Shader.
// Samples seamless 512x512 spire_reactor_obsidian_{albedo,normal,rough}.png via triplanar
// projection, with subtle pulsing copper-crimson thermal louver & cooling-seam glow
// contrasted against dark brushed obsidian-titanium bevels (ZERO crushed blacks, ZERO flat red).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 armor_tint : source_color = vec4(1.06, 1.02, 1.10, 1.0);
uniform vec4 seam_glow_color : source_color = vec4(1.0, 0.30, 0.18, 1.0);
uniform vec4 rim_accent_color : source_color = vec4(0.32, 0.92, 1.0, 1.0);
uniform float tex_scale : hint_range(0.1, 4.0) = 0.24;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.30;
uniform float thermal_glow : hint_range(0.0, 2.0) = 0.62;
uniform float pulse_boost : hint_range(0.0, 1.5) = 0.0;
uniform float enable_status_strip : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(191.37, 439.73));
	p += dot(p, p + 29.11);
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

	vec2 uv = tri_uv * tex_scale;
	vec3 tex_alb = texture(albedo_tex, uv).rgb;
	vec3 tex_nrm = texture(normal_tex, uv).rgb;
	float tex_rgh = texture(rough_tex, uv).r;

	float macro = value_noise(tri_uv * 0.15 + vec2(5.4, 2.9));
	vec3 col = tex_alb * armor_tint.rgb * (0.94 + 0.16 * macro);

	// Detect copper-crimson cooling seams & thermal louver recesses directly from the PBR albedo redness
	float heat_mask = smoothstep(0.14, 0.30, tex_alb.r - max(tex_alb.g, tex_alb.b));
	float pulse = 0.80 + 0.20 * sin(TIME * (2.6 + pulse_boost * 4.0) + v_world_pos.x * 0.25 - v_world_pos.y * 0.45);

	// Subtle cool-cyan diagnostic micro-pips on vertical walls (contrasting molten crimson core!)
	float is_wall = 1.0 - step(0.65, wn.y);
	float pip = (1.0 - smoothstep(0.012, 0.026, abs(v_world_pos.y - 2.65))) * step(0.76, fract(horiz * 0.72)) * enable_status_strip * is_wall;

	vec3 thermal_emit = seam_glow_color.rgb * (heat_mask * thermal_glow * (1.0 + pulse_boost * 0.35) * pulse);
	vec3 cyan_emit = rim_accent_color.rgb * (pip * 0.72);

	float rough = clamp(tex_rgh - 0.03, 0.16, 0.88);
	float metal = clamp(0.84 * (1.14 - tex_rgh * 0.80), 0.18, 0.92);

	ALBEDO = mix(col, rim_accent_color.rgb, pip * 0.82);
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = 0.66;
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth;
	EMISSION = thermal_emit + cyan_emit;
}
