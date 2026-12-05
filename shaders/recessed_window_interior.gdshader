shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Recessed architectural interior window shader:
// Warm tungsten/amber or cool TV-lit inhabited rooms with curtains, horizontal venetian blinds,
// shelf/desk/plant silhouettes, and soft glass depth — never flat solid squares and never dead black.

uniform vec4 dark_room_color : source_color = vec4(0.048, 0.082, 0.125, 1.0);
uniform vec4 warm_glow_color : source_color = vec4(1.000, 0.745, 0.420, 1.0); // #ffbe6b
uniform float is_lit : hint_range(0.0, 1.0) = 1.0;
uniform float blind_amount : hint_range(0.0, 1.0) = 0.42;
uniform float curtain_amount : hint_range(0.0, 1.0) = 0.35;
uniform float room_seed = 0.0;
uniform float glow_energy : hint_range(0.0, 2.0) = 0.82;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 uv = UV;
	float s1 = hash11(room_seed + 1.3);
	float s2 = hash11(room_seed * 1.7 + 5.9);

	// 1. Upper venetian blinds / horizontal shade slats
	float blind_drop = 0.30 + 0.30 * s1;
	float blind_zone = 1.0 - smoothstep(blind_drop - 0.05, blind_drop + 0.04, uv.y);
	float slat = step(0.38, fract(uv.y * 15.0));
	float blind_shadow = mix(1.0, mix(0.34, 0.84, slat), blind_zone * blind_amount);

	// 2. Side curtains / drapes framing window reveal
	float curtain_w = 0.14 + 0.10 * s2;
	float fold_l = 0.78 + 0.22 * sin(uv.x * 52.0);
	float fold_r = 0.78 + 0.22 * sin((1.0 - uv.x) * 52.0);
	float in_curtain = (1.0 - smoothstep(curtain_w - 0.04, curtain_w, uv.x)) * fold_l
		+ (1.0 - smoothstep(curtain_w - 0.04, curtain_w, 1.0 - uv.x)) * fold_r;
	in_curtain = clamp(in_curtain * curtain_amount, 0.0, 1.0);

	// 3. Interior silhouettes: shelves / hanging bottles / desk / plant / stool shapes
	float furn_sil = 0.0;
	// Lower counter/desk sill band
	float desk_h = 0.74 + 0.08 * s1;
	furn_sil = max(furn_sil, step(desk_h, uv.y) * step(0.18, fract(uv.x * 1.7 + room_seed * 0.4)));
	// Potted plant / lamp / bottle silhouettes sitting on counter or shelf
	float obj_x = 0.24 + 0.52 * s2;
	float obj_w = 0.075;
	float plant_or_bottle = step(abs(uv.x - obj_x), obj_w) * step(desk_h - 0.18, uv.y) * step(uv.y, desk_h);
	// Back wall shelving bar + hanging stock items
	float shelf_line = step(abs(uv.y - 0.44), 0.025) * step(0.22, uv.x) * step(uv.x, 0.78);
	float bottles = step(0.55, fract(uv.x * 11.0 + s1 * 3.0)) * step(0.33, uv.y) * step(uv.y, 0.43) * step(0.24, uv.x) * step(uv.x, 0.76);
	furn_sil = clamp(max(furn_sil, max(plant_or_bottle, max(shelf_line, bottles * 0.85))), 0.0, 1.0);

	float ceiling_shadow = smoothstep(0.04, 0.42, uv.y);
	float edge_vignette = smoothstep(0.0, 0.12, uv.x) * smoothstep(1.0, 0.88, uv.x);

	// Soft dark-teal twilight glass baseline so unlit rooms never turn #000000 void
	vec3 col = dark_room_color.rgb * (0.85 + 0.35 * ceiling_shadow) * (1.0 - in_curtain * 0.45);
	vec3 emit = col * 0.28;

	if (is_lit > 0.05) {
		float lamp_x = 0.28 + 0.44 * fract(room_seed * 0.618);
		float lamp_y = 0.46 + 0.16 * s1;
		vec2 d = (uv - vec2(lamp_x, lamp_y)) * vec2(0.85, 1.15);
		float core_falloff = exp(-dot(d, d) * 1.75);
		float ambient_fill = 0.38 * (0.55 + 0.45 * ceiling_shadow);
		float light_mask = clamp(core_falloff * 0.85 + ambient_fill, 0.0, 1.0);
		light_mask *= blind_shadow * (1.0 - in_curtain * 0.72) * (0.45 + 0.55 * edge_vignette) * (1.0 - furn_sil * 0.74);

		vec3 warm = warm_glow_color.rgb * light_mask;
		col = mix(col, warm * 0.92, clamp(light_mask * 1.15, 0.0, 1.0));
		emit = warm * glow_energy * is_lit + dark_room_color.rgb * 0.15;
	} else {
		// Faint moonlight / ambient dusk reflection inside darkened rooms
		float moon_band = smoothstep(0.10, 0.60, 1.0 - uv.y) * blind_shadow * (1.0 - furn_sil * 0.65);
		vec3 cool_bounce = vec3(0.09, 0.17, 0.26) * moon_band;
		col += cool_bounce * 0.45;
		emit += cool_bounce * 0.22;
	}

	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = 0.22;
	SPECULAR = 0.72;
	METALLIC = 0.06;
}
