shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley;

// Port Sector 07 — Sea-Breeze Fluttering Fabric Shader for Harbor Windsocks & Maritime Warning Flags.
// Pinned at UV.x = 0.0 (pole/hoop attachment) with organic multi-harmonic wind flutter toward UV.x = 1.0!

uniform vec4 color_a : source_color = vec4(0.94, 0.36, 0.14, 1.0);
uniform vec4 color_b : source_color = vec4(0.95, 0.94, 0.90, 1.0);
uniform float stripe_count : hint_range(0.0, 8.0) = 5.0; // > 0.5 = striped windsock, 0 = solid weathered flag
uniform float wind_speed : hint_range(0.5, 10.0) = 4.2;
uniform float wind_amp : hint_range(0.02, 0.45) = 0.16;
uniform float phase_offset = 0.0;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	float pin = clamp(UV.x, 0.0, 1.0);
	float flex = pin * pin;
	float t = TIME * wind_speed + phase_offset;
	float w1 = sin(pin * 6.8 - t) * wind_amp;
	float w2 = sin(pin * 13.5 - t * 1.65 + UV.y * 2.4) * (wind_amp * 0.38);
	float droop = -flex * 0.08 * (0.6 + 0.4 * sin(t * 0.65));
	VERTEX.z += (w1 + w2) * flex;
	VERTEX.y += droop + sin(pin * 5.2 - t * 0.85) * (wind_amp * 0.25) * flex;
}

void fragment() {
	vec3 col = color_a.rgb;
	if (stripe_count > 0.5) {
		float band = floor(v_uv.x * stripe_count);
		float is_b = mod(band, 2.0);
		col = mix(color_a.rgb, color_b.rgb, is_b);
	} else {
		// Weathered maritime warning flag with crisp border band & slight fabric wear
		float border = step(0.84, v_uv.y) + step(v_uv.y, 0.16);
		col = mix(color_a.rgb, color_b.rgb, clamp(border, 0.0, 1.0) * 0.85);
	}
	// Subtle woven cloth sheen + coastal weathering near trailing tip
	float wear = smoothstep(0.65, 1.0, v_uv.x) * 0.16;
	float weave = 0.95 + 0.05 * sin(v_uv.x * 90.0) * sin(v_uv.y * 90.0);
	col = col * weave * (1.0 - wear);

	ALBEDO = col;
	ROUGHNESS = 0.84;
	METALLIC = 0.0;
	// Subtle sunrise backlit cloth glow so flags & windsocks pop naturally against the harbor sky!
	EMISSION = col * 0.14;
}
