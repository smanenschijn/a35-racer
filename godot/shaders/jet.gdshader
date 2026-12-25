shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
// Nitro out of the exhaust: a blue jet with bright shock diamonds that flickers and licks at the end.
#include "res://shaders/look.gdshaderinc"
void vertex() {
	VERTEX.xz *= 1.0 + 0.18 * sin(TIME * 61.0 + VERTEX.y * 9.0);
}

void fragment() {
	float t = UV.y * 2.0;              // 0 at the pipe .. 1 at the tip (a cylinder's side uses half the texture)
	float facing = 0.4 + 0.6 * abs(dot(NORMAL, VIEW));    // the camera mostly looks along the jet
	float n = texture(noise_tex, vec2(UV.x, t * 0.45 - TIME * 2.7)).r;
	float body = pow(facing, 1.6) * smoothstep(1.0, 0.25, t + (0.5 - n) * 0.7);
	float diamonds = pow(0.5 + 0.5 * cos(t * 30.0 - 1.0), 5.0) * smoothstep(0.75, 0.05, t) * pow(facing, 4.0);
	vec3 col = mix(vec3(0.02, 0.22, 1.0), vec3(0.4, 0.05, 1.0), t) * body * 2.2 + vec3(0.3, 0.7, 1.0) * diamonds * 1.6;
	col += vec3(0.7, 0.9, 1.0) * smoothstep(0.14, 0.0, t) * facing;
	ALBEDO = to_space(col * 1.4);
}
