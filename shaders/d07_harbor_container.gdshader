shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Port Sector 07 — Real ambientCG CorrugatedSteel009 / CorrugatedSteel008C PBR Shipping Container Shader.
// Supports rich maritime color tinting (crimson, oxidized teal, navy, rust-orange, slate-gray, ochre)
// over real corrugated steel NormalGL + Roughness + Metalness + AmbientOcclusion maps, plus subtle
// sea-salt weathering, horizontal stencil stripe bands, and zero stretched UVs!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec4 container_tint : source_color = vec4(0.58, 0.18, 0.20, 1.0);
uniform vec4 stripe_color : source_color = vec4(0.86, 0.84, 0.78, 1.0);
uniform float tex_scale : hint_range(0.15, 2.5) = 0.52;
uniform float rotate_uv_90 : hint_range(0.0, 1.0) = 0.0;
uniform float rust_grime : hint_range(0.0, 1.0) = 0.30;
uniform float enable_stencil_band : hint_range(0.0, 1.0) = 0.75;
uniform float normal_depth : hint_range(0.0, 2.5) = 1.35;

varying vec3 v_world_pos;
varying vec3 v_local_pos;
varying vec3 v_local_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(173.41, 419.27));
	p += dot(p, p + 37.91);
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
	v_local_pos = VERTEX;
	v_local_normal = normalize(NORMAL);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 ln = abs(v_local_normal);
	vec2 proj_uv;
	bool is_side_wall = false;
	bool is_top = false;
	if (ln.y >= ln.x && ln.y >= ln.z) {
		proj_uv = v_world_pos.xz;
		is_top = true;
	} else if (ln.x >= ln.z) {
		proj_uv = vec2(v_world_pos.z, v_world_pos.y);
		is_side_wall = true;
	} else {
		proj_uv = vec2(v_world_pos.x, v_world_pos.y);
		is_side_wall = true;
	}

	vec2 uv = proj_uv * tex_scale;
	if (rotate_uv_90 > 0.5 && is_side_wall) {
		uv = vec2(uv.y, uv.x);
	}
	vec3 tex_alb = texture(albedo_tex, uv).rgb;
	vec3 tex_nrm = texture(normal_tex, uv).rgb;
	if (rotate_uv_90 > 0.5 && is_side_wall) {
		tex_nrm = vec3(tex_nrm.y, 1.0 - tex_nrm.x, tex_nrm.z);
	}
	float tex_rgh = texture(rough_tex, uv).r;
	float tex_met = texture(metal_tex, uv).r;
	float tex_ao = texture(ao_tex, uv).r;

	// Preserve corrugated rib contrast & corrosion texture WITHOUT leaking raw yellow-green albedo!
	float lum = dot(tex_alb, vec3(0.299, 0.587, 0.114));
	float corrosion_mask = clamp((1.0 - tex_ao) * 1.15 + smoothstep(0.55, 0.92, tex_rgh) * 0.45 + max(0.0, tex_alb.r - tex_alb.b) * 0.65, 0.0, 1.0);
	vec3 painted = container_tint.rgb * (0.46 + 0.82 * lum);
	// Grade corrosion pockets into authentic weathered dark iron-oxide rust (NEVER lime-yellow/moldy!)
	vec3 oxide_rust = vec3(0.26, 0.12, 0.07) * (0.58 + 0.52 * lum);
	vec3 col = mix(painted, oxide_rust, clamp(corrosion_mask * rust_grime * 0.85, 0.0, 0.68));

	// Subtle macro sea-spray & vertical rain-grime streaks
	float grime_n = value_noise(vec2(proj_uv.x * 0.85, proj_uv.y * 0.25) + vec2(6.3, 1.9));
	float grime_m = smoothstep(0.50, 0.88, grime_n) * rust_grime;
	col = mix(col, vec3(0.24, 0.14, 0.09) * (0.62 + 0.48 * lum), grime_m * 0.55);

	// Realistic darkened weathered roof grading on container tops (prevents bright/moldy roof blowout!)
	if (is_top) {
		float roof_stain = value_noise(proj_uv * 0.65 + vec2(11.4, 3.2));
		col = mix(col * vec3(0.68, 0.70, 0.72), vec3(0.20, 0.17, 0.15) * (0.65 + 0.45 * lum), smoothstep(0.45, 0.82, roof_stain) * 0.46);
	}

	// Crisp faded horizontal maritime stencil stripe across container mid-band
	if (is_side_wall && enable_stencil_band > 0.05) {
		float band = 1.0 - smoothstep(0.09, 0.13, abs(v_local_pos.y - 0.55));
		float dash_code = step(0.18, fract(v_world_pos.x * 0.42 + 0.12));
		float chip = smoothstep(0.30, 0.62, value_noise(proj_uv * 2.4));
		col = mix(col, stripe_color.rgb * (0.72 + 0.35 * lum), band * dash_code * chip * 0.62 * enable_stencil_band);
	}

	// Darken subtle corner grime at bottom edge of container
	float bot_shade = smoothstep(-1.35, -0.75, v_local_pos.y);
	col *= mix(0.76, 1.0, bot_shade);

	ALBEDO = col;
	AO = mix(0.45, 1.0, tex_ao);
	ROUGHNESS = clamp(tex_rgh * 0.86 + grime_m * 0.20, 0.24, 0.95);
	METALLIC = clamp(mix(tex_met * 0.72, 0.18, grime_m), 0.08, 0.82);
	SPECULAR = 0.52;
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = normal_depth;
}
