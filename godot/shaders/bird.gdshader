// Geese in a V and gulls behind the plough: two wings that beat, dark against the evening sky.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/look.gdshaderinc"

void vertex() {
	float t = TIME * 6.5 + INSTANCE_CUSTOM.x * 6.28;
	VERTEX.y += abs(VERTEX.x) * (0.55 * sin(t) + 0.1) * step(0.2, abs(VERTEX.x));
}

void fragment() {
	ALBEDO = to_space(mix(vec3(0.03, 0.028, 0.03), env_horizon.rgb, 0.12));
}
