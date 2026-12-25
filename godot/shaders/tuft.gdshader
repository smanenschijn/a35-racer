// Tufts of grass, seed heads, reeds and flowers along the road (roadside.gd): crossed cards that wave in the wind and are
// blown flat for a moment by the player roaring past.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/look.gdshaderinc"

uniform sampler2D tuft_tex : source_color, filter_linear_mipmap, repeat_disable;

varying vec3 wp;
varying flat vec2 look;      // x: cell of the texture, y: own number

void vertex() {
	look = INSTANCE_CUSTOM.xy;
	vec3 base = MODEL_MATRIX[3].xyz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = 1.0 - UV.y;
	float gust = sin(TIME * 2.1 + dot(base.xz, vec2(0.21, 0.17))) + 0.5 * sin(TIME * 5.3 + look.y * 6.28);
	vec3 push = vec3(0.10, 0.0, 0.06) * gust;
	vec3 away = base - head_pos.xyz;
	float d = length(away.xz);
	push += normalize(vec3(away.x, 0.0, away.z) + 1e-4) * 0.9 * smoothstep(7.0, 1.5, d) * head_dir.w;
	wp += push * h * h;
	// Grow out of the ground at the far end of the window instead of popping up.
	float grow = 1.0 - smoothstep(95.0, 125.0, distance(base, CAMERA_POSITION_WORLD));
	wp.y = mix(base.y, wp.y, grow);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 t = texture(tuft_tex, vec2((clamp(UV.x, 0.01, 0.99) + look.x) * 0.25, UV.y));
	if (t.a < 0.4) {
		discard;
	}
	float h = 1.0 - UV.y;
	vec3 col = to_linear(t.rgb) * (0.35 + 0.85 * h) * (0.8 + 0.45 * look.y);
	ALBEDO = to_space(col);
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float toward = max(dot(normalize(wp - CAMERA_POSITION_WORLD), sun_ray.xyz), 0.0);
	EMISSION = to_glow(col * sun_tint.rgb * sun_ray.w * (0.15 + 1.6 * pow(toward, 3.0)) * h + col * HEAD * headlight(wp) * 12.0);
}
