// The A35 itself: asphalt with real grain, wheel tracks polished by the traffic, seams, cracks and repairs, markings drawn
// at any distance without blur, and after the shower a wet film with puddles in the ruts that mirror the sky and the cars
// (mirror.gd). At dusk the lamps, your own headlights and the tunnel lights lie on it.
// UV.x runs across the asphalt (-PAVED .. PAVED), UV.y = metres along the route / 12.
shader_type spatial;
#include "res://shaders/look.gdshaderinc"

uniform sampler2D asphalt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D refl_tex : source_color, hint_default_black, filter_linear, repeat_disable;
uniform mat4 refl_vp;
uniform float mirror = 0.0;
uniform float kind = 0.0;          // 0 motorway carriageway, 1 two-lane road with a green centre line, 2 side road without markings
uniform vec4 lanes = vec4(-5.5, -1.3, 2.9, 8.0);   // left edge, between the lanes, right edge, half the paved width
uniform vec4 tunnel = vec4(-1.0);   // route metres where the tunnel begins and ends

varying vec3 wp;

const vec3 ASPHALT_AVG = vec3(0.0529, 0.0437, 0.0369);

// 1 inside a line of width w centred at c, antialiased by the size of a pixel.
float stripe(float x, float c, float w, float px) {
	float half_w = max(w, px * 0.9) * 0.5;
	return clamp((half_w - abs(x - c)) / px + 0.5, 0.0, 1.0) * clamp(w / max(px * 0.9, 1e-4), 0.35, 1.0);
}

float dash(float s, float on, float period, float px) {
	float t = mod(s, period);
	return clamp(min(t, on - t) / px + 0.5, 0.0, 1.0);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	bool side_road = kind > 1.5;
	float d = side_road ? wp.x : (UV.x * 2.0 - 1.0) * lanes.w;
	float s = side_road ? wp.z : UV.y * 12.0;
	float dist = length(wp - CAMERA_POSITION_WORLD);
	vec3 view_w = normalize(CAMERA_POSITION_WORLD - wp);

	// Grain, washed out by distance, on top of slow stains and strips from the paver.
	vec2 uv = vec2(d, s) / 2.6;
	vec3 rel = to_linear(texture(asphalt_tex, uv).rgb) / ASPHALT_AVG;
	rel = mix(vec3(dot(rel, vec3(0.3333))), rel, 0.35);
	float grain = texture(noise_tex, vec2(d, s) * 0.9).a;
	float macro = texture(noise_tex, vec2(d * 0.021, s * 0.0043)).r;
	float blot = texture(noise_tex, vec2(d, s) * 0.047 + 0.2).g;
	float lum = mix(0.62, 1.3, macro) * mix(0.84, 1.16, blot);

	float shoulder = 0.0;
	float track = 0.0;
	float seam = 0.0;
	float mark = 0.0;
	float green = 0.0;
	if (!side_road) {
		float pxd = max(fwidth(d), 1e-4);
		float pxs = max(fwidth(s), 1e-4);
		shoulder = max(smoothstep(lanes.z + 0.1, lanes.z + 0.16, d), smoothstep(lanes.x - 0.1, lanes.x - 0.16, d));
		float c1 = 0.5 * (lanes.x + lanes.y);
		float c2 = 0.5 * (lanes.y + lanes.z);
		float wander = (texture(noise_tex, vec2(0.7, s * 0.004)).r - 0.5) * 0.5;
		float x1 = abs(d + wander - (d < lanes.y ? c1 : c2));
		track = exp(-pow((x1 - 0.82) / 0.36, 2.0)) * (1.0 - shoulder);
		// Paving seams, tar over the cracks.
		seam = max(stripe(d, lanes.y + 0.32, 0.05, pxd), stripe(d, lanes.z + 0.42, 0.06, pxd)) * 0.7;
		seam = max(seam, stripe(mod(s, 96.0), 48.0, 0.09, pxs) * 0.8);
		float net = texture(noise_tex, vec2(d * 0.055, s * 0.031)).b;
		float cr = smoothstep(0.80, 0.90, net) * smoothstep(0.52, 0.72, texture(noise_tex, vec2(d, s) * 0.011 + 0.6).r);
		seam = max(seam, cr * (0.35 + 0.65 * shoulder) * (1.0 - smoothstep(30.0, 70.0, dist)));
		// Repairs: a strip of younger, blacker asphalt in one lane every so often.
		float cell = floor(s / 47.0);
		float h = hash21(vec2(cell, 3.0));
		float in_s = smoothstep(0.0, 0.05, mod(s, 47.0) - 6.0) * smoothstep(0.0, 0.05, 14.0 + 22.0 * h - mod(s, 47.0));
		float lane = h < 0.5 ? step(d, lanes.y - 0.2) * step(lanes.x + 0.2, d) : step(lanes.y + 0.2, d) * step(d, lanes.z - 0.2);
		float patch_ = step(0.72, hash21(vec2(cell, 9.0))) * in_s * lane;
		lum *= 1.0 - 0.34 * patch_;

		// Markings
		float edge_l;
		float edge_r;
		if (kind > 0.5) {
			mark = max(stripe(d, lanes.y - 0.25, 0.12, pxd), stripe(d, lanes.y + 0.25, 0.12, pxd));
			green = stripe(d, lanes.y, 0.4, pxd);
			float dd = dash(s, 2.25, 3.0, pxs);
			mark = max(mark, max(stripe(d, lanes.x, 0.15, pxd), stripe(d, lanes.z, 0.15, pxd)) * mix(dd, 0.75, smoothstep(0.5, 2.0, pxs)));
		} else {
			mark = max(stripe(d, lanes.x, 0.15, pxd), stripe(d, lanes.z, 0.2, pxd));
			mark = max(mark, stripe(d, lanes.y, 0.15, pxd) * mix(dash(s, 3.0, 12.0, pxs), 0.25, smoothstep(2.0, 6.0, pxs)));
			mark = max(mark, stripe(d, lanes.z + 0.34, 0.3, pxd) * dash(s, 0.75, 1.5, pxs) * 0.45 * (1.0 - smoothstep(0.3, 1.0, pxs)));
		}
		// Worn where the tyres cross it, and thin where the stones stick out.
		float wear = smoothstep(0.28, 0.72, texture(noise_tex, vec2(d * 0.6, s * 0.09)).r + grain * 0.35);
		mark *= mix(1.0, 0.62, wear * 0.7);
		green *= mix(1.0, 0.5, wear * 0.8);
	}

	vec3 col = vec3(0.066, 0.064, 0.063) * mix(vec3(1.0), rel, 0.65) * lum;
	col = mix(col, vec3(0.088, 0.083, 0.075) * mix(vec3(1.0), rel, 0.7) * lum, shoulder * 0.8);
	col *= 1.0 - 0.3 * track;
	col = mix(col, vec3(0.012), seam * 0.75);
	float edge_dirt = side_road ? 0.0 : smoothstep(lanes.w - 1.1, lanes.w, abs(d) + (blot - 0.5) * 1.2);
	col = mix(col, vec3(0.085, 0.07, 0.045) * (0.7 + 0.6 * grain), edge_dirt * 0.6);
	col = mix(col, vec3(0.045, 0.17, 0.05), green * 0.85);
	col = mix(col, vec3(0.74, 0.73, 0.68) * (0.75 + 0.25 * lum), mark * 0.92);
	float rough = mix(0.86, 0.6, track);
	rough = mix(rough, 0.42, seam);
	rough = mix(rough, 0.6, max(mark, green) * 0.7);

	// After the rain: a dark film everywhere, water standing in the ruts and along the edge.
	bool under = s > tunnel.x && s < tunnel.y && !side_road;
	float wet = under ? 0.0 : wetness;
	float pud = 0.0;
	if (wet > 0.0) {
		float pn = texture(noise_tex, vec2(d * 0.06, s * 0.024) + 0.4).r * 0.62 + texture(noise_tex, vec2(d, s) * 0.11).g * 0.38;
		pud = smoothstep(0.0, 0.07, pn + track * 0.09 + edge_dirt * 0.16 - mix(0.92, 0.56, wet));
		col *= mix(1.0, 0.5, max(wet * 0.9, pud));
		rough = mix(rough, 0.3, wet * 0.85);
		rough = mix(rough, 0.06, pud);
	}

	vec3 nrm = texture(asphalt_n, uv).xyz * 2.0 - 1.0;
	float bump = (1.0 - pud) * (1.0 - smoothstep(12.0, 60.0, dist));
	NORMAL_MAP = texture(asphalt_n, uv).rgb;
	NORMAL_MAP_DEPTH = mix(0.28, 0.6, smoothstep(0.05, 0.3, sun_ray.y)) * bump;
	SPECULAR = mix(0.42, 0.5, wet);

	vec3 emit = vec3(0.0);
	float lamp = 0.0;
	if (night > 0.0 && kind < 0.5 && !under) {     // lamps every 55 m over the median, one arm to each side
		float ds = mod(s - 20.0 + 27.5, 55.0) - 27.5;
		float r2 = (ds * ds + (d + 7.2) * (d + 7.2)) / 116.0;
		lamp = night / ((1.0 + r2) * (1.0 + r2));
	}
	vec3 light = LAMP * lamp * lamp_gain() * 11.0 + HEAD * headlight(wp) * lamp_gain() * 10.0;
	if (under) {
		float ds = mod(s - tunnel.x, 8.0) - 4.0;
		light += vec3(1.0, 0.86, 0.62) * (0.9 + 1.6 * exp(-ds * ds / 5.0));
		col *= 0.8;
	}
	emit += col * light;

	if (wet > 0.0) {
		float fres = 0.04 + 0.96 * pow(1.0 - clamp(view_w.y, 0.0, 1.0), 4.0);
		vec3 rc;
		if (mirror > 0.0) {
			vec4 c = refl_vp * vec4(wp, 1.0);
			vec2 q = c.xy / c.w * 0.5 + 0.5;
			q = vec2(q.x, 1.0 - q.y) + nrm.xy * (1.0 - pud) * vec2(0.012, 0.05) * smoothstep(80.0, 6.0, dist);
			float blur = mix(0.03, 0.002, pud);      // the rough film smears lights into long streaks
			rc = texture(refl_tex, q).rgb * 0.3;
			rc += texture(refl_tex, q + vec2(0.001, blur)).rgb * 0.22;
			rc += texture(refl_tex, q - vec2(0.001, blur)).rgb * 0.22;
			rc += texture(refl_tex, q + vec2(-0.0015, blur * 2.3)).rgb * 0.13;
			rc += texture(refl_tex, q - vec2(-0.0015, blur * 2.3)).rgb * 0.13;
			rc = to_linear(rc);
			rc *= 1.0 + 1.6 * smoothstep(0.5, 1.0, max(rc.r, max(rc.g, rc.b)));
		} else {
			vec3 r = reflect(-view_w, normalize(vec3(nrm.x * (1.0 - pud) * 0.12, 1.0, nrm.y * (1.0 - pud) * 0.12)));
			rc = env_at(r, wp) * vec3(0.85);
		}
		float amount = fres * mix(wet * 0.55, 0.96, pud) * (1.0 - mark * 0.35);
		// The lamps drag long glows over the wet film towards you.
		emit = emit * (1.0 - amount * 0.5) + rc * amount;
		col *= 1.0 - amount * 0.85;
		SPECULAR = 0.3;
	}
	ALBEDO = to_space(col);
	ROUGHNESS = rough;
	EMISSION = to_glow(emit);
	if (under) {
		AO = 0.25;
	}
}
