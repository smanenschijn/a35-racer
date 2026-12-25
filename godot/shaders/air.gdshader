// Soft cards in the air (roadside.gd): banks of mist over the meadows, halos round the lamps, sun shafts between the trees.
// INSTANCE_CUSTOM = (kind 0 mist / 1 halo / 2 shaft, own number, width, height or length).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/look.gdshaderinc"

uniform vec3 mist : source_color = vec3(0.8);
uniform float mist_amount = 0.6;
uniform float shafts = 1.0;

varying float strength;
varying flat vec4 look;

void vertex() {
	look = INSTANCE_CUSTOM;
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 to = at - CAMERA_POSITION_WORLD;
	float d = length(to);
	vec3 axis = look.x > 1.5 ? sun_ray.xyz : vec3(0.0, 1.0, 0.0);
	vec3 side = normalize(cross(axis, to) + vec3(1e-5, 0.0, 0.0));
	if (look.x > 0.5 && look.x < 1.5) {      // halo: straight at you
		vec3 up = normalize(cross(side, to));
		VERTEX = (side * (UV.x - 0.5) + up * (UV.y - 0.5)) * look.z;
		strength = night * smoothstep(420.0, 200.0, d);
	} else {
		VERTEX = side * (UV.x - 0.5) * look.z + axis * (1.0 - UV.y) * look.w;
		if (look.x > 1.5) {
			float toward = max(dot(to / d, sun_ray.xyz), 0.0);
			strength = shafts * (0.15 + 0.85 * toward * toward) * smoothstep(8.0, 25.0, d) * (1.0 - smoothstep(120.0, 190.0, d));
		} else {
			strength = mist_amount * smoothstep(40.0, 110.0, d) * (1.0 - smoothstep(620.0, 760.0, d));
		}
	}
}

void fragment() {
	float a;
	vec3 c;
	if (look.x < 0.5) {
		float across = sin(clamp(UV.x, 0.0, 1.0) * PI);
		float n = texture(noise_tex, vec2(UV.x * look.z * 0.0035 + look.y * 7.0 + TIME * 0.002, UV.y * 0.16 + look.y)).r;
		a = across * smoothstep(1.0, 0.8, UV.y) * smoothstep(0.0, 0.75, UV.y) * smoothstep(0.25, 0.7, n) * 0.75;
		c = to_linear(mist) * 1.05;
	} else if (look.x < 1.5) {
		float r = length(UV - 0.5) * 2.0;
		a = pow(max(1.0 - r, 0.0), 2.4) * 0.55 + smoothstep(0.14, 0.02, r) * 0.6;
		c = LAMP * 1.7;
	} else {
		float across = sin(clamp(UV.x, 0.0, 1.0) * PI);
		float n = texture(noise_tex, vec2(UV.x * 0.4 + look.y * 7.0, UV.y * 0.05 + look.y)).r;
		a = across * across * smoothstep(0.0, 0.4, UV.y) * smoothstep(1.0, 0.85, UV.y) * (0.4 + 0.9 * n) * 0.2;
		c = sun_tint.rgb * 1.3;
	}
	ALBEDO = to_space(c);
	ALPHA = clamp(a * strength, 0.0, 1.0);
}
