shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
// Smoke, steam, dust and road spray: painted puffs (assets/textures/spray.png, four different ones) that catch the light
// of the stage. Size in INSTANCE_CUSTOM.x, colour (as on screen, sRGB) in COLOR times INSTANCE_CUSTOM.z.
#include "res://shaders/look.gdshaderinc"
uniform sampler2D puff : filter_linear_mipmap, repeat_disable;

varying float v_alpha;
varying vec3 v_light;
varying float v_seed;
varying vec3 v_sun;

void vertex() {
	float size = INSTANCE_CUSTOM.x;
	vec3 at = MODEL_MATRIX[3].xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= size * 1.7;     // the puff fills about 60 % of its cell
	VERTEX.y += max(0.0, size * 0.55 - 0.15);     // it billows up from the road instead of being cut off by it
	v_alpha = INSTANCE_CUSTOM.y;
	v_seed = INSTANCE_CUSTOM.w;
	v_sun = (VIEW_MATRIX * vec4(sun_ray.xyz, 0.0)).xyz;
	// Against the sun, smoke and spray light up.
	float through = pow(max(dot(normalize(at - CAMERA_POSITION_WORLD), sun_ray.xyz), 0.0), 6.0);
	v_light = mix(env_zenith.rgb, env_horizon.rgb, 0.5) * 0.75 + 0.05 + sun_tint.rgb * sun_ray.w * through * 1.2;
	v_light += LAMP * lamplight(at) * 1.5 + HEAD * headlight(at) * 1.5;
	v_light *= pow(COLOR.rgb * INSTANCE_CUSTOM.z, vec3(2.2)) * 1.5;
}

void fragment() {
	float turn = v_seed * 6.283 + TIME * (v_seed - 0.5) * 0.9;
	vec2 q = (UV - 0.5) * 0.98;
	vec2 r = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * q;
	vec2 cell = vec2(floor(fract(v_seed * 7.3) * 2.0), floor(fract(v_seed * 13.7) * 2.0));
	vec4 t = texture(puff, (clamp(r + 0.5, 0.01, 0.99) + cell) * 0.5);
	float a = t.a * v_alpha;
	if (a < 0.004) discard;
	float lit = 0.75 + dot(vec2(q.x, -q.y), v_sun.xy) * 0.9 * sun_ray.w;     // the sun side is brighter
	vec3 col = v_light * (0.55 + 0.75 * t.r) * lit;
	ALBEDO = to_space(col);
	ALPHA = clamp(a, 0.0, 1.0);
}
