shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_opaque;
// Car windows: same vertex layout and per-car dents as car.gdshader, but see-through.

#include "res://shaders/car_common.gdshaderinc"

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
	// Hit hard enough nearby: crazed, milky safety glass.
	float sc = car_scratch(v_obj);
	float web = smoothstep(0.62, 0.66, car_noise(v_obj * 30.0)) + smoothstep(0.7, 0.72, car_noise(v_obj * 11.0 + 3.0));
	float crack = clamp(sc * (0.45 + web), 0.0, 1.0);
	// Tinted, but you can see who drives. At a glancing angle the glass mirrors the sky instead.
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 view_w = normalize(CAMERA_POSITION_WORLD - v_world);
	float f = pow(1.0 - clamp(abs(dot(n, view_w)), 0.0, 1.0), 4.0);
	vec3 shine = env_at(reflect(-view_w, n), v_world) * (0.07 + 0.75 * f) * (1.0 - crack);
	ALBEDO = to_space(mix(COLOR.rgb, vec3(0.6, 0.63, 0.66), crack * 0.8));
	ALPHA = mix(clamp(0.42 + 0.5 * f, 0.0, 1.0), 0.92, crack * 0.85);
	EMISSION = to_glow(shine);
	METALLIC = 0.0;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
