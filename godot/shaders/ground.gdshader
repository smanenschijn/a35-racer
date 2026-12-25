// The land around the road: a patchwork of Twente fields - meadows with mowing stripes, ploughed earth, stubble, heather -
// parted by ditches and hedge banks. On the ribbons beside the road (verge = 1) it is rough grass instead.
shader_type spatial;
#include "res://shaders/look.gdshaderinc"

uniform float verge = 0.0;
uniform bool median = false;            // the strip between the carriageways, under the lamps
uniform bool tint_by_vertex = false;    // the hills of the Heuvelrug bring their own colours

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = wp.xz;
	float dist = length(wp - CAMERA_POSITION_WORLD);
	float near = 1.0 - smoothstep(20.0, 110.0, dist);
	float big = texture(noise_tex, p * 0.0017).r;
	float mid = texture(noise_tex, p * 0.013).g;
	float fine = texture(noise_tex, p * 0.11).g;
	float blades = texture(noise_tex, p * vec2(0.8, 0.53)).a;

	vec3 lush = vec3(0.105, 0.18, 0.034);
	vec3 dry = vec3(0.21, 0.185, 0.06);
	vec3 col = mix(lush, dry, clamp((mid - 0.35) * 0.75 + (big - 0.5) * 0.5, 0.0, 0.75));
	if (tint_by_vertex) {
		col = pow(COLOR.rgb, vec3(2.2)) * (0.65 + 0.7 * mid);
	} else if (verge > 0.5) {
		col = mix(col, vec3(0.16, 0.15, 0.05), 0.25 + 0.3 * smoothstep(0.4, 0.7, fine));
		col *= 0.62 + 0.75 * fine;
	} else {
		// Fields: rows of plots, every row shifted, the whole thing turned a little off the road.
		vec2 q = mat2(vec2(0.921, 0.389), vec2(-0.389, 0.921)) * p;
		q += (vec2(texture(noise_tex, p * 0.0006).r, texture(noise_tex, p * 0.0006 + 0.5).r) - 0.5) * 60.0;
		float row = floor(q.y / 118.0);
		float shift = hash21(vec2(row, 7.0)) * 190.0;
		vec2 size = vec2(130.0 + 120.0 * hash21(vec2(row, 2.0)), 118.0);
		vec2 cell = vec2(floor((q.x + shift) / size.x), row);
		vec2 f = vec2(mod(q.x + shift, size.x), mod(q.y, size.y));
		float h = hash21(cell);
		float h2 = hash21(cell + 31.7);
		vec2 along = h2 < 0.5 ? f : f.yx;       // which way the farmer drove
		float edge = min(min(f.x, size.x - f.x), min(f.y, size.y - f.y));
		float px = max(fwidth(along.x), 0.001);
		vec3 crop = col * mix(0.8, 1.25, h2);
		if (h < 0.42) {               // meadow with mowing stripes
			float st = smoothstep(-0.35, 0.35, sin(along.x * 0.785)) * (1.0 - smoothstep(1.5, 5.0, px));
			crop *= mix(1.0, mix(0.82, 1.18, st), 0.8);
		} else if (h < 0.54) {        // ploughed
			float fu = sin(along.x * 7.0 + fine * 2.0) * (1.0 - smoothstep(0.12, 0.45, px));
			crop = vec3(0.115, 0.075, 0.045) * (0.8 + 0.5 * fine) * (1.0 + 0.4 * fu);
		} else if (h < 0.68) {        // stubble, straw lying in rows
			float ro = sin(along.x * 1.9) * (1.0 - smoothstep(0.5, 1.6, px));
			crop = mix(vec3(0.33, 0.25, 0.10), vec3(0.2, 0.17, 0.06), mid) * (0.85 + 0.25 * ro) * (0.8 + 0.4 * fine);
		} else if (h < 0.76) {        // young maize or beet in rows
			float ro = smoothstep(-0.2, 0.7, sin(along.x * 8.4)) * (1.0 - smoothstep(0.12, 0.4, px)) + 0.55 * smoothstep(0.12, 0.4, px);
			crop = mix(vec3(0.12, 0.085, 0.05), vec3(0.05, 0.13, 0.025), ro);
		} else if (h > 0.93) {        // buttercups
			crop = mix(crop, vec3(0.42, 0.36, 0.03), smoothstep(0.45, 0.75, fine) * 0.6);
		}
		col = mix(col * 0.8, crop, smoothstep(0.8, 3.5, edge + (fine - 0.5) * 3.0));
		col *= mix(0.45, 1.0, smoothstep(0.3, 1.8, edge));       // the ditch in between
	}
	col *= mix(1.0, 0.7 + 0.6 * blades, near);
	col *= 1.0 - 0.25 * wetness;
	vec3 glow_ = col * HEAD * headlight(wp) * lamp_gain() * 6.0;
	if (median && night > 0.0) {
		float ds = mod(UV.y * 8.0 - 20.0 + 27.5, 55.0) - 27.5;
		float r2 = ds * ds / 116.0;
		glow_ += col * LAMP * night * lamp_gain() * 6.0 / ((1.0 + r2) * (1.0 + r2));
	}
	ALBEDO = to_space(col);
	ROUGHNESS = mix(0.95, 0.75, wetness);
	SPECULAR = 0.15;
	// Low light catches the tips of the grass: brighter towards the sun.
	vec3 view_w = normalize(wp - CAMERA_POSITION_WORLD);
	float toward = max(dot(view_w, sun_ray.xyz), 0.0);
	EMISSION = to_glow(glow_ + col * sun_tint.rgb * sun_ray.w * pow(toward, 4.0) * (0.35 + 0.5 * blades * near) * 0.8);
	vec3 n = normalize(wn + vec3(fine - 0.5, 0.0, blades - 0.5) * 0.5 * near);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
