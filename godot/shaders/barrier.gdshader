// Noise barrier along the towns: ribbed panels between steel posts with ivy climbing up, and a pane of glass on top.
// UV.x = 0..1 from the foot to the top, UV.y = metres along the road.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/look.gdshaderinc"

uniform float height = 2.7;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 m = vec2(UV.y, UV.x * height);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	n *= sign(dot(n, v) + 0.0001);
	float blur = max(fwidth(m.x), fwidth(m.y));
	float cloud = texture(noise_tex, m * vec2(0.021, 0.06)).r;
	float grit = texture(noise_tex, m * 0.27).g;
	float leaf = texture(noise_tex, m * 0.9).a;

	float panel = floor(m.x / 4.0);
	float rib = sin(m.y * 6.2832 / 0.3);
	float near = 1.0 - smoothstep(0.08, 0.25, blur);
	vec3 col = mix(vec3(0.13, 0.15, 0.13), vec3(0.2, 0.17, 0.12), step(0.5, hash21(vec2(floor(panel / 6.0), 4.0))));
	col *= 0.85 + 0.3 * hash21(vec2(panel, 1.0));
	col *= (0.75 + 0.4 * grit) * (1.0 + 0.22 * rib * near);
	col *= 1.0 - 0.35 * smoothstep(0.5, 0.8, texture(noise_tex, vec2(m.x * 0.5, m.y * 0.04)).g);
	n = normalize(n + vec3(0.0, cos(m.y * 6.2832 / 0.3) * 0.45 * near, 0.0));
	// Capping rail and concrete foot.
	col = mix(col, vec3(0.32), smoothstep(height - 0.14, height - 0.1, m.y));
	col = mix(col, vec3(0.3, 0.29, 0.27) * (0.7 + 0.5 * grit), 1.0 - smoothstep(0.42, 0.45, m.y));
	// Ivy: grows from the ground in patches.
	float reach = (smoothstep(0.42, 0.72, cloud) * 1.5 - 0.15) * height + (grit - 0.5) * 1.6;
	float ivy = smoothstep(-0.08, 0.08, reach - m.y);
	vec3 green = mix(vec3(0.03, 0.075, 0.015), vec3(0.12, 0.2, 0.04), leaf * 0.6 + grit * 0.5) * (0.4 + 1.1 * leaf);
	col = mix(col, green, ivy);
	n = normalize(mix(n, n + vec3(leaf - 0.5, grit - 0.3, leaf - 0.5), ivy * 0.8));
	float shade = mix(0.5, 1.0, smoothstep(0.0, 0.6, m.y));
	col *= 1.0 - 0.25 * wetness;
	ALBEDO = to_space(col * shade);
	ROUGHNESS = mix(0.8, 0.5, wetness);
	SPECULAR = 0.25;
	EMISSION = to_glow((col * LAMP * lamplight(wp) * lamp_gain() * 4.0 + col * HEAD * headlight(wp) * lamp_gain() * 6.0) * shade);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
