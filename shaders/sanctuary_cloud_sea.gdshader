shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

// Billowing sunlit Makoto Shinkai / Studio Ghibli Sea of Clouds shader for
// Cloudhaven Sanctuary (Phase 8B). Flows gently below and behind the sky-city
// with luminous cream-gold sunlit tops, peach midtones, and sky-blue troughs.

uniform vec4 cloud_sun_color : source_color = vec4(1.0, 0.99, 0.96, 1.0);
uniform vec4 cloud_peach_color : source_color = vec4(0.90, 0.94, 0.99, 1.0);
uniform vec4 cloud_shadow_color : source_color = vec4(0.54, 0.70, 0.90, 1.0);
uniform float drift_speed : hint_range(0.0, 1.5) = 0.14;
uniform float cloud_scale : hint_range(0.01, 0.25) = 0.048;
uniform float billow_height : hint_range(0.0, 4.0) = 1.45;
uniform float base_opacity : hint_range(0.1, 1.0) = 0.94;
uniform float edge_softness : hint_range(0.01, 0.45) = 0.14;

varying vec3 v_world_pos;
varying vec2 v_uv;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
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
	for (int i = 0; i < 4; i++) {
		v += a * noise2d(p);
		p = p * 2.04 + vec2(11.3, 6.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 cuv = wp.xz * cloud_scale + vec2(TIME * drift_speed * 0.35, TIME * drift_speed * 0.08);
	float h = fbm(cuv);
	VERTEX.y += (h - 0.5) * billow_height;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_uv = UV;
}

void fragment() {
	vec2 flow1 = v_world_pos.xz * cloud_scale + vec2(TIME * drift_speed * 0.35, TIME * drift_speed * 0.08);
	vec2 flow2 = v_world_pos.xz * (cloud_scale * 2.15) - vec2(TIME * drift_speed * 0.22, -TIME * drift_speed * 0.11);

	float n1 = fbm(flow1);
	float n2 = fbm(flow2);
	float billows = clamp(n1 * 0.68 + n2 * 0.32, 0.0, 1.0);

	// Directional warm sunlight from upper-left sky catches billowing crests
	float sun_catch = fbm(flow1 + vec2(-0.18, -0.10));
	float crest = smoothstep(0.32, 0.78, billows + (billows - sun_catch) * 1.15);

	vec3 col = mix(cloud_shadow_color.rgb, cloud_peach_color.rgb, smoothstep(0.24, 0.64, billows));
	col = mix(col, cloud_sun_color.rgb, smoothstep(0.48, 0.84, crest));

	// Soft golden horizon mist fade toward the far back & edges
	float edge_x = smoothstep(0.0, edge_softness, v_uv.x) * smoothstep(0.0, edge_softness, 1.0 - v_uv.x);
	float edge_y = smoothstep(0.0, edge_softness, v_uv.y) * smoothstep(0.0, edge_softness, 1.0 - v_uv.y);
	float alpha = base_opacity * edge_x * edge_y * smoothstep(0.14, 0.42, billows + 0.16);

	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.98);
}
