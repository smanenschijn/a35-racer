shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// Rubber on the road: two worn tracks per tyre, thinning out as it gets old. INSTANCE_CUSTOM.x = strength.
#include "res://shaders/look.gdshaderinc"
varying float v_a;
varying vec3 v_p;

void vertex() {
	v_a = INSTANCE_CUSTOM.x;
	v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float edge = smoothstep(1.0, 0.75, across) * (0.65 + 0.35 * smoothstep(0.0, 0.45, across));
	float grain = texture(noise_tex, v_p.xz * vec2(0.9)).a * 0.6 + 0.55;
	ALBEDO = to_space(vec3(0.012));
	ALPHA = clamp(v_a * edge * grain * 0.75, 0.0, 1.0);
}
