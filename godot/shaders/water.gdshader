// Ditches and canals: dark still water that mirrors the evening sky, a few slow ripples and duckweed along the banks.
shader_type spatial;
#include "res://shaders/look.gdshaderinc"

uniform float weed = 0.6;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 view_w = normalize(CAMERA_POSITION_WORLD - wp);
	vec2 a = texture(noise_tex, wp.xz * 0.09 + vec2(TIME * 0.012, 0.0)).rg - 0.5;
	vec2 b = texture(noise_tex, wp.xz * 0.23 - vec2(0.0, TIME * 0.017)).rg - 0.5;
	vec3 n = normalize(vec3((a.x + b.x) * 0.09, 1.0, (a.y + b.y) * 0.09));
	float fres = 0.05 + 0.95 * pow(1.0 - clamp(dot(view_w, n), 0.0, 1.0), 4.0);
	vec3 r = reflect(-view_w, n);
	r.y = abs(r.y);
	vec3 col = vec3(0.012, 0.022, 0.018);
	float duck = smoothstep(0.52, 0.6, texture(noise_tex, wp.xz * 0.05).g * 0.7 + texture(noise_tex, wp.xz * 0.31).g * 0.3) * weed;
	vec3 mirror_ = env_at(r, wp * 0.2) * fres * (1.0 - duck);
	ALBEDO = to_space(mix(col, vec3(0.09, 0.16, 0.03), duck));
	EMISSION = to_glow(mirror_ * 0.9);
	ROUGHNESS = mix(0.12, 0.9, duck);
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
