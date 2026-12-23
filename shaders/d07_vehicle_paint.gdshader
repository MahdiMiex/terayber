shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Polished Modern Automotive PBR Shader for Kenney Car Kit .glb Vehicles.
// Maps Kenney Car Kit's 8x4 UV palette directly to physically-based realistic vehicle surfaces:
//  - Body paint: muted modern metallic automotive finish (metallic 0.50, roughness 0.24)
//  - Windows/windshield: glossy dark-tinted reflective glass (roughness 0.08, metallic 0.25)
//  - Tires/undercarriage: matte dark vulcanized rubber (roughness 0.88, metallic 0.04)
//  - Wheel rims/chrome: bright brushed alloy (roughness 0.22, metallic 0.78)
//  - Headlights & taillights: crisp subtle emissive dots!

uniform vec3 paint_color : source_color = vec3(0.62, 0.66, 0.71);
uniform vec3 trim_color : source_color = vec3(0.15, 0.18, 0.22);
uniform vec3 glass_color : source_color = vec3(0.05, 0.11, 0.17);
uniform float mist_strength : hint_range(0.0, 0.5) = 0.08;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float u = UV.x;
	float v = UV.y;

	vec3 col = paint_color;
	float rough = 0.24;
	float metal = 0.50;
	float spec = 0.74;
	vec3 emit = vec3(0.0);

	if (v < 0.50) {
		// Row 0-1: Primary Automotive Body Paint (metallic modern clearcoat look)
		col = paint_color;
		rough = 0.24;
		metal = 0.50;
		spec = 0.78;
	} else if (v >= 0.74) {
		// Row 3: Windows (u ~ 0.09), Headlights (u ~ 0.22), Taillights (u ~ 0.34), Roof Accents (u ~ 0.47)
		if (u < 0.16) {
			// Dark-tinted reflective automotive windshield & side glass
			col = glass_color;
			rough = 0.08;
			metal = 0.25;
			spec = 0.96;
		} else if (u < 0.28) {
			// Crisp warm-white headlights
			col = vec3(0.98, 0.96, 0.90);
			rough = 0.14;
			metal = 0.15;
			emit = vec3(1.0, 0.94, 0.76) * 1.45;
		} else if (u < 0.42) {
			// Crisp crimson taillights
			col = vec3(0.86, 0.16, 0.14);
			rough = 0.18;
			metal = 0.12;
			emit = vec3(0.96, 0.18, 0.14) * 1.55;
		} else {
			// Subtle roof beacon / badge trim
			col = vec3(0.24, 0.36, 0.52);
			rough = 0.22;
			metal = 0.35;
		}
	} else {
		// Row 2 (0.50 .. 0.74): Tires, Bumpers, Grilles, Alloy Rims & Lower Trim
		if (u >= 0.28 && u < 0.41) {
			// Rubber tires & dark wheel arches
			col = vec3(0.085, 0.095, 0.115);
			rough = 0.88;
			metal = 0.04;
			spec = 0.22;
		} else if (u >= 0.65 && u < 0.78) {
			// Brushed alloy wheel rims & chrome hubs
			col = vec3(0.74, 0.78, 0.84);
			rough = 0.22;
			metal = 0.78;
			spec = 0.88;
		} else if (u >= 0.78) {
			// Light metallic body trim / rocker accent
			col = mix(paint_color, vec3(0.78, 0.82, 0.86), 0.32);
			rough = 0.30;
			metal = 0.52;
			spec = 0.72;
		} else {
			// Satin dark bumpers, grille & lower cladding
			col = trim_color;
			rough = 0.48;
			metal = 0.34;
			spec = 0.52;
		}
	}

	// Subtle aerial haze when cruising across the distant cable-stayed bridge
	float dist_z = max(0.0, -v_world_pos.z);
	float mf = smoothstep(95.0, 240.0, dist_z) * mist_strength;
	col = mix(col, vec3(0.68, 0.84, 0.96), mf);

	ALBEDO = col;
	ROUGHNESS = clamp(mix(rough, 0.55, mf * 0.5), 0.06, 0.92);
	METALLIC = clamp(metal * (1.0 - mf * 0.35), 0.02, 0.84);
	SPECULAR = spec;
	EMISSION = emit * (1.0 - mf * 0.3);
}
