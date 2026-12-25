// The glass on top of a noise barrier: a green edge, a mirror of the sky and the bird stickers.
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/look.gdshaderinc"

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 m = vec2(UV.y, UV.x * 1.6);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	n *= sign(dot(n, v) + 0.0001);
	float px = max(fwidth(m.y), 0.001);
	float edge = smoothstep(1.52 - px, 1.55, m.y);
	// A falcon silhouette on every second pane: wings and a tail.
	vec2 b = vec2(mod(m.x, 8.0) - 2.0, m.y - 0.85) * 2.4;
	float wing = 1.0 - smoothstep(0.0, 0.05, abs(b.y - 0.35 + abs(b.x) * 0.55 - 0.18 * sin(abs(b.x) * 4.0)) - 0.12 * (1.0 - abs(b.x)));
	float bird = wing * step(abs(b.x), 0.95) + (1.0 - smoothstep(0.05, 0.09, abs(b.x))) * step(abs(b.y), 0.4);
	float fres = 0.12 + 0.6 * pow(1.0 - max(dot(n, v), 0.0), 3.0);
	vec3 sky = env_at(reflect(-v, n), wp);
	float solid = clamp(max(edge, bird), 0.0, 1.0);
	ALBEDO = to_space(mix(vec3(0.05, 0.12, 0.10), mix(vec3(0.015), vec3(0.35), edge), solid));
	EMISSION = to_glow((sky * fres + LAMP * lamplight(wp) * 0.03) * (1.0 - solid));
	ALPHA = max(mix(0.2, 0.75, fres), solid * 0.9);
	ROUGHNESS = 0.1;
}
