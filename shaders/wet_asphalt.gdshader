shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// World-space procedural PBR wet cracked asphalt, localized SSR puddles with rain ripples,
// faded road markings, and raised concrete sidewalk strip (Z < -1.2) with beveled curb edge.

uniform vec4 asphalt_dark : source_color = vec4(0.114, 0.133, 0.169, 1.0);   // #1d222b
uniform vec4 asphalt_light : source_color = vec4(0.157, 0.184, 0.227, 1.0);  // #282f3a
uniform vec4 sidewalk_a : source_color = vec4(0.224, 0.259, 0.310, 1.0);     // #39424f
uniform vec4 sidewalk_b : source_color = vec4(0.176, 0.208, 0.251, 1.0);     // #2d3540
uniform vec4 curb_color : source_color = vec4(0.294, 0.337, 0.396, 1.0);     // #4b5665
uniform vec4 marking_color : source_color = vec4(0.560, 0.455, 0.235, 1.0);  // faded ochre paint

uniform float sidewalk_z : hint_range(-3.0, 0.0) = -1.20;
uniform float enable_sidewalk : hint_range(0.0, 1.0) = 1.0;
uniform float lane_center_z = 0.48;
uniform float puddle_threshold : hint_range(0.35, 0.75) = 0.48;
uniform float puddle_roughness : hint_range(0.01, 0.15) = 0.04;
uniform float rain_speed : hint_range(0.0, 3.0) = 1.25;
uniform float ripple_strength : hint_range(0.0, 1.5) = 0.68;
uniform float bump_strength : hint_range(0.0, 2.0) = 0.38;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = rot * p * 2.03;
		a *= 0.5;
	}
	return v;
}

vec2 rain_ripple_layer(vec2 wp, float cell_scale, float time_val) {
	vec2 p = wp * cell_scale;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 grad = vec2(0.0);

	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 rnd = hash22(cell + g);
			vec2 center = g + 0.22 + 0.56 * rnd;
			vec2 diff = f - center;
			float d = length(diff);
			float phase = fract(time_val + rnd.x * 3.7 + rnd.y * 5.3);
			float radius = phase * 0.48;
			float band = d - radius;
			if (abs(band) < 0.12 && d > 0.002) {
				float env = exp(-abs(band) * 24.0) * (1.0 - phase) * smoothstep(0.0, 0.07, phase);
				float wave = cos(band * 64.0) * env;
				grad += (diff / d) * wave;
			}
		}
	}
	return grad;
}

float asphalt_height(vec2 wp, out float out_crack, out float out_grain) {
	float warp = fbm(wp * 0.38) * 1.45;
	float ridge_a = abs(vnoise(wp * 0.95 + vec2(warp, -warp * 0.7)) - 0.5);
	float ridge_b = abs(vnoise(wp * 2.85 + vec2(-warp * 0.6, warp * 0.9)) - 0.5);
	float crack_a = 1.0 - smoothstep(0.0, 0.022, ridge_a);
	float crack_b = 1.0 - smoothstep(0.0, 0.026, ridge_b);
	out_crack = clamp(crack_a * 0.9 + crack_b * 0.45, 0.0, 1.0);

	float g1 = vnoise(wp * 5.2);
	float g2 = vnoise(wp * 10.4);
	out_grain = g1 * 0.65 + g2 * 0.35;
	return out_grain * 0.14 - out_crack * 0.65;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float top_mask = smoothstep(0.45, 0.85, v_world_normal.y);

	// 1. Smooth damp asphalt aggregate & micro-cracks (zero harsh white-noise static)
	float crack = 0.0;
	float grain = 0.0;
	float h0 = asphalt_height(wp, crack, grain);
	float tmp_c = 0.0;
	float tmp_g = 0.0;
	float eps = 0.036;
	float hx = asphalt_height(wp + vec2(eps, 0.0), tmp_c, tmp_g);
	float hz = asphalt_height(wp + vec2(0.0, eps), tmp_c, tmp_g);
	vec2 asphalt_grad = vec2(hx - h0, hz - h0) / eps;

	float macro_wear = fbm(wp * 0.26);
	vec3 road_col = mix(asphalt_dark.rgb, asphalt_light.rgb, clamp(macro_wear * 0.7 + grain * 0.35, 0.0, 1.0));
	road_col = mix(road_col, road_col * 0.45, crack * 0.85);

	// Tire track wear bands along the street
	float track_a = exp(-pow((wp.y + 0.35) / 0.55, 2.0));
	float track_b = exp(-pow((wp.y - 1.15) / 0.55, 2.0));
	float tracks = clamp(track_a + track_b * 0.85, 0.0, 1.0);
	road_col = mix(road_col, road_col * 0.84, tracks * 0.45);

	// 2. Faded weathered road markings (center lane dashes around Z = lane_center_z)
	float dash_cycle = fract(wp.x / 4.2);
	float dash_shape = smoothstep(0.02, 0.06, dash_cycle) * (1.0 - smoothstep(0.44, 0.48, dash_cycle));
	float dash_z = 1.0 - smoothstep(0.055, 0.075, abs(wp.y - lane_center_z));
	float paint_wear = smoothstep(0.28, 0.68, fbm(wp * 2.4 + vec2(4.1, 2.3))) * (0.65 + 0.35 * grain);
	float marking_mask = dash_shape * dash_z * paint_wear * top_mask;
	road_col = mix(road_col, marking_color.rgb, marking_mask * 0.62);

	// 3. Raised concrete sidewalk strip (Z < sidewalk_z) + beveled curb stone edge (optional for background avenue)
	float sw_mask = (1.0 - smoothstep(sidewalk_z - 0.04, sidewalk_z + 0.02, wp.y)) * top_mask * enable_sidewalk;
	float curb_gutter = exp(-pow((wp.y - (sidewalk_z + 0.10)) / 0.075, 2.0)) * top_mask * enable_sidewalk;
	float curb_face = (1.0 - smoothstep(0.0, 0.075, abs(wp.y - (sidewalk_z + 0.02)))) * top_mask * enable_sidewalk;

	// Curb expansion joints every 1.4m
	float joint_x = 1.0 - smoothstep(0.0, 0.022, abs(fract(wp.x / 1.4) - 0.5) * 1.4);
	float sw_joint_z = 1.0 - smoothstep(0.0, 0.022, abs(fract(wp.y / 1.1) - 0.5) * 1.1);
	float sw_joints = clamp(joint_x + sw_joint_z * sw_mask, 0.0, 1.0);

	float slab_id = hash12(floor(vec2(wp.x / 1.4, wp.y / 1.1)));
	vec3 sw_col = mix(sidewalk_a.rgb, sidewalk_b.rgb, clamp(slab_id * 0.55 + macro_wear * 0.45, 0.0, 1.0));
	sw_col *= (1.0 - grain * 0.12);
	sw_col = mix(sw_col, sw_col * 0.52, sw_joints * 0.78);
	// Subtle damp splash near wall base (Z < -2.1) and gutter shadow
	float wall_damp = smoothstep(-1.9, -2.55, wp.y) * sw_mask;
	sw_col = mix(sw_col, sw_col * 0.68, wall_damp * 0.65);

	// Bevel highlight & gutter ambient shadow on curb stone
	float curb_top_hl = exp(-pow((wp.y - (sidewalk_z - 0.04)) / 0.032, 2.0)) * top_mask;
	vec3 curb_stone = mix(curb_color.rgb, curb_color.rgb * 1.25, curb_top_hl * 0.55);
	curb_stone = mix(curb_stone, curb_stone * 0.48, joint_x * 0.80);

	// Front curb strip along Z > 3.12 (disabled on background street where enable_sidewalk = 0.0)
	float front_curb = smoothstep(3.12, 3.22, wp.y) * top_mask * enable_sidewalk;

	vec3 base_albedo = road_col;
	base_albedo = mix(base_albedo, curb_stone, clamp(curb_face * 0.92, 0.0, 1.0));
	base_albedo = mix(base_albedo, sw_col, sw_mask);
	base_albedo = mix(base_albedo, sw_col * 0.75, front_curb * 0.85);
	base_albedo *= (1.0 - curb_gutter * 0.42);

	// 4. Localized puddle mask (non-repeating world-space noise, restricted to road surface)
	float p_macro = fbm(wp * 0.21 + vec2(3.7, 1.9));
	float p_detail = fbm(wp * 0.82 - vec2(1.4, 5.2));
	float puddle_signal = p_macro * 0.72 + p_detail * 0.28 + tracks * 0.14;
	float road_zone_fg = smoothstep(sidewalk_z + 0.08, sidewalk_z + 0.34, wp.y) * (1.0 - smoothstep(2.85, 3.12, wp.y));
	float road_zone = mix(1.0, road_zone_fg, enable_sidewalk);
	float puddle = smoothstep(puddle_threshold, puddle_threshold + 0.12, puddle_signal) * road_zone * top_mask;

	// Tiny occasional damp dips on sidewalk
	float sw_puddle = smoothstep(0.68, 0.78, p_macro * 0.7 + p_detail * 0.3) * sw_mask * 0.55;
	float total_wet_pool = clamp(puddle + sw_puddle, 0.0, 1.0);

	// Darken asphalt inside puddles gently so warm reflections shine without pitch-black voids
	vec3 wet_pool_col = base_albedo * 0.66;
	vec3 final_albedo = mix(base_albedo, wet_pool_col, total_wet_pool * 0.72);

	// 5. Roughness: puddles = 0.04 (smooth SSR), damp asphalt = 0.56..0.72, sidewalk = 0.68..0.82
	float damp_asphalt_rough = mix(0.56, 0.72, clamp(grain * 0.50 + (1.0 - macro_wear) * 0.50, 0.0, 1.0));
	float sw_rough = mix(0.68, 0.82, grain);
	float surface_rough = mix(damp_asphalt_rough, sw_rough, clamp(sw_mask + curb_face + front_curb, 0.0, 1.0));
	float final_rough = mix(surface_rough, puddle_roughness, total_wet_pool);

	// 6. Normal map: subtle damp tarmac relief + curb bevel + smooth rain ripples in puddles
	vec2 curb_grad = vec2(0.0, -curb_face * 1.15 + curb_gutter * 0.65);
	vec2 ripple_grad = vec2(0.0);
	if (total_wet_pool > 0.05) {
		ripple_grad += rain_ripple_layer(wp, 1.35, TIME * rain_speed);
		ripple_grad += rain_ripple_layer(wp + vec2(4.7, 2.3), 2.15, TIME * rain_speed * 1.18) * 0.72;
		ripple_grad += rain_ripple_layer(wp + vec2(1.9, 6.1), 2.95, TIME * rain_speed * 1.35) * 0.48;
	}

	vec2 dry_grad = asphalt_grad * bump_strength * (1.0 - sw_mask * 0.55) + curb_grad;
	vec2 combined_grad = mix(dry_grad, ripple_grad * ripple_strength, total_wet_pool);
	vec3 world_grad = vec3(combined_grad.x, 0.0, combined_grad.y);
	vec3 view_grad = (VIEW_MATRIX * vec4(world_grad, 0.0)).xyz;
	float nx = dot(view_grad, normalize(TANGENT + vec3(1e-5, 0.0, 0.0)));
	float ny = dot(view_grad, normalize(BINORMAL + vec3(0.0, 1e-5, 0.0)));

	ALBEDO = final_albedo;
	ROUGHNESS = final_rough;
	METALLIC = mix(0.05, 0.16, total_wet_pool);
	SPECULAR = mix(0.46, 0.94, total_wet_pool);
	NORMAL_MAP = vec3(clamp(-nx * 0.25 + 0.5, 0.10, 0.90), clamp(-ny * 0.25 + 0.5, 0.10, 0.90), 1.0);
	NORMAL_MAP_DEPTH = 1.0;
}
