shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// Soft volumetric light-cone shader for car headlights & distant searchlights.
// Uses vertex Y coordinate normalized from lamp origin (t=0) to tip (t=1)
// combined with smooth Fresnel edge fade so there are ZERO hard geometric edges.

uniform vec4 beam_color : source_color = vec4(1.0, 0.89, 0.68, 1.0);
uniform float beam_opacity : hint_range(0.0, 1.0) = 0.26;
uniform float beam_intensity : hint_range(0.0, 3.0) = 1.15;
uniform float half_height = 1.5;
uniform float fresnel_power : hint_range(0.5, 4.0) = 1.85;

varying float v_t;

void vertex() {
	// +half_height is narrow top_radius (lamp origin t=0); -half_height is wide tip (t=1)
	v_t = clamp((half_height - VERTEX.y) / max(0.01, 2.0 * half_height), 0.0, 1.0);
}

void fragment() {
	float len_fade = pow(1.0 - smoothstep(0.0, 1.0, v_t), 2.0) * smoothstep(0.0, 0.06, v_t);
	float ndotv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge_fade = pow(ndotv, fresnel_power);
	float a = clamp(beam_opacity * len_fade * edge_fade, 0.0, 1.0);
	ALBEDO = beam_color.rgb * (a * beam_intensity);
	ALPHA = a;
}
