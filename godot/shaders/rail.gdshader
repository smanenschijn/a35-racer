// Guard rail: a flat ribbon lit as if it had the W-profile of pressed steel. Galvanised, weathered, dented here and there,
// a little orange where it was hit; reflectors light up in your headlights. UV.x runs up the rail, UV.y = metres / 4.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/look.gdshaderinc"

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float h = UV.x;
	float s = UV.y * 4.0;
	vec3 view_w = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = wn;
	if (dot(n, view_w) < 0.0) {
		n = -n;
	}
	// Two waves with a groove in between.
	float ph = h * 6.2831853 * 2.0;
	float slope = -sin(ph) * -0.95;
	float depth = 0.5 - 0.5 * cos(ph);
	float dent = texture(noise_tex, vec2(s * 0.021, h * 0.1)).g - 0.5;
	n = normalize(n + vec3(0.0, slope, 0.0) + vec3(dent, 0.0, -dent) * 0.35);
	float stain = texture(noise_tex, vec2(s * 0.05, h * 0.5)).r;
	float drip = texture(noise_tex, vec2(s * 1.1, h * 0.12)).a;
	vec3 col = mix(vec3(0.36, 0.38, 0.40), vec3(0.24, 0.25, 0.26), smoothstep(0.35, 0.75, stain));
	col *= mix(0.4, 1.0, depth) * (0.85 + 0.3 * drip);
	float rust = smoothstep(0.66, 0.8, stain * 0.75 + drip * 0.3);
	col = mix(col, vec3(0.19, 0.085, 0.035), rust * 0.7);
	float joint = smoothstep(0.06, 0.03, abs(mod(s, 4.0) - 2.0));      // where two lengths are bolted together
	col *= 1.0 - joint * 0.55;
	vec3 r = reflect(-view_w, n);
	float fres = 0.25 + 0.6 * pow(1.0 - clamp(dot(view_w, n), 0.0, 1.0), 4.0);
	vec3 emit = env_at(r, wp) * col * fres * 1.1 * (1.0 - rust);
	emit += col * HEAD * headlight(wp) * 8.0;
	// Reflector in the groove every 12 m.
	float refl = step(abs(mod(s, 12.0) - 6.0), 0.06) * step(abs(h - 0.5), 0.13);
	col = mix(col, vec3(0.8, 0.35, 0.03), refl);
	emit += vec3(1.0, 0.55, 0.12) * refl * (night * 0.8 + headlight(wp) * 6.0);
	ALBEDO = to_space(col);
	METALLIC = 0.35;
	ROUGHNESS = mix(0.42, 0.9, rust);
	EMISSION = to_glow(emit);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
