// Trees and other vegetation: colour from the vertices (times the instance tint), crowns sway in the wind. Vertex alpha is
// the sway weight (0 at the trunk, 1 at the top of the crown). Where UV.x >= 0 the surface is a card of leaves.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/look.gdshaderinc"

uniform float wind = 1.0;
uniform sampler2D leaf_tex : filter_linear_mipmap, repeat_disable;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	float phase = dot(wp.xz, vec2(0.13, 0.09));
	float gust = 0.6 + 0.8 * sin(TIME * 0.35 + wp.x * 0.011 + wp.z * 0.017);
	float w = COLOR.a * wind * gust;
	VERTEX.x += sin(TIME * 1.3 + phase) * 0.2 * w;
	VERTEX.z += cos(TIME * 1.1 + phase * 1.3) * 0.14 * w;
	VERTEX.y += sin(TIME * 2.7 + phase * 3.0 + VERTEX.x) * 0.05 * w;
	if (UV.x >= 0.0) {
		VERTEX += vec3(sin(TIME * 4.1 + VERTEX.y * 3.0), 0.0, cos(TIME * 3.7 + VERTEX.x * 3.0)) * 0.035 * w;
	}
}

void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(2.2));      // written down as sRGB, in both renderers
	vec3 view_w = normalize(wp - CAMERA_POSITION_WORLD);
	float leaf = COLOR.a;
	if (UV.x >= 0.0) {
		vec4 t = texture(leaf_tex, UV);
		// Mipmaps thin the leaves out: keep the crown full in the distance.
		float lod = max(0.0, log2(max(fwidth(UV.x), fwidth(UV.y)) * 512.0));
		if (t.a * (1.0 + lod * 0.28) < 0.45) {
			discard;
		}
		col *= 0.45 + 1.15 * t.r;
	}
	float n = texture(noise_tex, wp.xz * 0.05 + wp.y * 0.03).g;
	col *= 0.8 + 0.45 * n;
	// Autumn is not far off: a warm patch in the crown here and there.
	col = mix(col, col.g * vec3(1.35, 0.95, 0.3), smoothstep(0.55, 0.8, n) * 0.35 * step(0.05, leaf));
	ALBEDO = to_space(col);
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	// The low sun shines through the leaves, most of all when you look towards it.
	float toward = max(dot(view_w, sun_ray.xyz), 0.0);
	float through = (0.25 + 1.5 * pow(toward, 4.0)) * clamp(0.6 - dot(wn, sun_ray.xyz) * 0.5, 0.0, 1.0) * clamp(leaf, 0.0, 1.0);
	EMISSION = to_glow(col * vec3(1.25, 1.1, 0.5) * sun_tint.rgb * sun_ray.w * through * 1.1 + col * HEAD * headlight(wp) * 8.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);     // the same shading on both sides of a card
}
