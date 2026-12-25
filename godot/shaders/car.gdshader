shader_type spatial;
render_mode cull_disabled;
// Batched car material: base colour, metalness, roughness, clearcoat and emission come from vertex
// attributes, so a car with twenty materials draws in a handful of calls. On the paint: the livery
// (stickers), metallic flake, scratches where it got hit, and road grime low on the body.

#include "res://shaders/car_common.gdshaderinc"

uniform bool use_tex = false;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform bool use_livery = false;
// Three rows: right side, left side (mirrored along the car so the text reads), and seen from above.
uniform sampler2D livery : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 livery_box = vec4(-2.0, 2.0, 0.2, 1.3); // z min, z max, y min, y max of the painted body
uniform float livery_half_w = 0.9;
uniform float dirt = 0.15; // 0 clean .. 1 filthy
uniform float flake = 0.6; // metallic flake in the paint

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

vec4 livery_at(vec3 p, vec3 n) {
	// Rows of 1/3: the car's left side (u rear → front), its right side (u front → rear), the top.
	float u_side = (p.z - livery_box.x) / (livery_box.y - livery_box.x);
	float v_side = (livery_box.w - p.y) / (livery_box.w - livery_box.z);
	// Seen from the car's left (+x) the nose is on the viewer's left: that side uses the mirrored row.
	bool mirrored = n.x > 0.0;
	vec2 uv_s = vec2(mirrored ? 1.0 - u_side : u_side, (clamp(v_side, 0.0, 1.0) + (mirrored ? 1.0 : 0.0)) / 3.0);
	vec4 side = texture(livery, uv_s);
	float u_top = (p.z - livery_box.x) / (livery_box.y - livery_box.x);
	float v_top = (livery_half_w - p.x) / (2.0 * livery_half_w);
	vec4 top = texture(livery, vec2(u_top, (2.0 + clamp(v_top, 0.0, 1.0)) / 3.0));
	float ws = smoothstep(0.45, 0.75, abs(n.x));
	float wt = smoothstep(0.5, 0.8, n.y);
	side.a *= step(0.0, v_side) * step(v_side, 1.0) * step(0.0, u_side) * step(u_side, 1.0);
	return side * ws + top * wt * (1.0 - ws);
}

void fragment() {
	vec3 base = mix(COLOR.rgb, to_linear(paint.rgb), v_pbr.z);      // all of this is in linear colour
	if (use_tex) {
		base *= to_linear(texture(tex, UV).rgb);
	}
	float metal = v_pbr.x;
	float rough = v_pbr.y;
	float coat = v_pbr.z;
	float ao = COLOR.a;
	vec3 emission = v_emi.rgb * car_light_level(v_emi.w);
	if (v_pbr.z > 0.5) {
		// Metallic flake: tiny facets that catch the light at different angles.
		float fl = car_hash(floor(v_obj * 220.0));
		base *= 1.0 + (fl - 0.5) * 0.12 * flake;
		metal = max(metal, 0.35 * flake);
		if (use_livery) {
			vec4 l = livery_at(v_obj, normalize(v_objn));
			base = mix(base, to_linear(l.rgb), l.a);
			metal = mix(metal, 0.05, l.a);
			rough = mix(rough, 0.32, l.a);
		}
		float sc = car_scratch(v_obj);
		// Bare steel in the deep scratches, grey primer around them.
		vec3 bare = mix(vec3(0.42, 0.42, 0.44), vec3(0.68, 0.68, 0.7), smoothstep(0.6, 0.95, sc));
		base = mix(base, bare, sc);
		metal = mix(metal, 0.85, sc * sc);
		rough = mix(rough, 0.5, sc);
		coat *= 1.0 - sc;
	}
	// Road grime: thrown up by the wheels, so heavier low down and behind the wheel arches.
	if (dirt > 0.0 && v_pbr.y < 0.95) {
		float low = 1.0 - smoothstep(livery_box.z, livery_box.z + 0.45, v_obj.y);
		float n = car_noise(v_obj * vec3(5.0, 14.0, 3.0));
		float g = clamp(dirt * (low * 0.9 + 0.15) * (0.55 + n * 0.7), 0.0, 0.85);
		base = mix(base, vec3(0.16, 0.13, 0.1), g * 0.75);
		rough = mix(rough, 0.95, g);
		coat *= 1.0 - g;
	}
	// White paint still needs room for light; the web adds light in sRGB, where it runs out sooner.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	base = min(base, vec3(0.36));
#else
	base = min(base, vec3(0.5));
#endif
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Raindrops: small lenses that each catch a bit of sky.
	if (wetness > 0.0 && coat > 0.2 && n.y > -0.3) {
		vec2 q = (abs(n.y) > 0.7 ? v_obj.xz : v_obj.zy) * 34.0;
		vec2 id = floor(q);
		vec2 o = fract(q) - 0.5 - (vec2(hash21(id), hash21(id + 9.1)) - 0.5) * 0.6;
		float drop = smoothstep(0.24, 0.12, length(o)) * step(0.45, hash21(id + 4.7)) * wetness;
		float fade = 1.0 - smoothstep(6.0, 16.0, length(v_world - CAMERA_POSITION_WORLD));
		n = normalize(n + vec3(o.x, 0.0, o.y) * drop * fade * 2.2);
	}
	float open = mix(0.25, 1.0, ao);
	emission += car_shine(normalize(CAMERA_POSITION_WORLD - v_world), n, base, metal, rough, coat, ao);
	emission += base * (1.0 - metal * 0.6) * LAMP * lamplight(v_world) * max(0.25, n.y) * 6.0 * ao;
	emission += base * HEAD * headlight(v_world) * max(0.0, -dot(n, head_dir.xyz)) * 5.0 * ao;
	ALBEDO = to_space(base * open);
	METALLIC = metal * 0.55;       // the shine above does the mirroring; keep some colour in the shade
	ROUGHNESS = rough;
	EMISSION = to_glow(emission);
	AO = ao;
	AO_LIGHT_AFFECT = 0.15;
	CLEARCOAT = coat * 0.8;
	CLEARCOAT_ROUGHNESS = 0.08;
}
