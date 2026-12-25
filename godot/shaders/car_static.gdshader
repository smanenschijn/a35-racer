shader_type spatial;
render_mode cull_disabled;
// Wheels and brake calipers: the batched car material without per-car state.


#define CAR_STATIC
#include "res://shaders/car_common.gdshaderinc"

uniform bool use_tex = false;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;

void vertex() {
	vec4 pbr;
	vec4 emi;
	vec3 rp;
	vec3 rn;
	car_vertex(VERTEX, NORMAL, CUSTOM0, CUSTOM1, pbr, emi, rp, rn);
	v_pbr = pbr;
	v_emi = emi;
	v_obj = rp;
	v_objn = rn;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (use_tex) {
		base *= to_linear(texture(tex, UV).rgb);
	}
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float ao = COLOR.a;
	vec3 emission = v_emi.rgb * car_light_level(v_emi.w) + car_shine(normalize(CAMERA_POSITION_WORLD - v_world), n, base, v_pbr.x, v_pbr.y, v_pbr.z, ao);
	emission += base * LAMP * lamplight(v_world) * 4.0 * ao;
	ALBEDO = to_space(base * mix(0.3, 1.0, ao));
	METALLIC = v_pbr.x * 0.55;
	ROUGHNESS = v_pbr.y;
	EMISSION = to_glow(emission);
	AO = ao;
	AO_LIGHT_AFFECT = 0.2;
	CLEARCOAT = v_pbr.z;
	CLEARCOAT_ROUGHNESS = 0.12;
}
