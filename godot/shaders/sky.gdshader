// The evening sky over Twente, one mood per stage (mood.gd): banks of cumulus on the horizon with lit rims, high veils of
// cirrus, the sun with its halo, and where the mood asks for it a rainbow, stars and the moon.
// Static (no TIME), so the radiance map for ambient light and reflections is only computed when the mood changes.
shader_type sky;

global uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

uniform vec3 zenith : source_color = vec3(0.17, 0.37, 0.62);
uniform vec3 mid : source_color = vec3(0.5, 0.62, 0.74);
uniform vec3 horizon : source_color = vec3(0.92, 0.72, 0.5);       // away from the sun
uniform vec3 glow : source_color = vec3(1.0, 0.62, 0.3);           // on the sun's side
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.9, 0.76);
uniform vec3 cloud_shade : source_color = vec3(0.5, 0.5, 0.62);
uniform vec3 ground : source_color = vec3(0.3, 0.27, 0.2);
uniform vec3 sun_dir = vec3(0.0, 0.2, 1.0);
uniform float sun_power = 1.0;
uniform float cover = 0.5;      // cumulus banks
uniform float veil = 0.4;       // cirrus
uniform float rainbow = 0.0;
uniform float stars = 0.0;
uniform float moon = 0.0;
uniform vec3 moon_dir = vec3(0.4, 0.35, 0.8);

float bank(vec2 q) {      // whole multiples only: the angle round the horizon wraps at 1
	float n = textureLod(noise_tex, q, 1.0).g * 0.66 + textureLod(noise_tex, q * 3.0 + 0.31, 1.0).g * 0.25;
	return n + textureLod(noise_tex, q * 8.0 + 0.13, 1.0).r * 0.09;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 s = normalize(sun_dir);
	float h = max(d.y, 0.0);
	float mu = dot(d, s);
	float toward = clamp(mu * 0.5 + 0.5, 0.0, 1.0);
	vec2 flat_d = normalize(d.xz + vec2(1e-5));
	float side = clamp(dot(flat_d, normalize(s.xz)) * 0.5 + 0.5, 0.0, 1.0);

	vec3 low = mix(horizon, glow, pow(side, 2.2));
	vec3 col = mix(low, mid, smoothstep(0.0, 0.22, h));
	col = mix(col, zenith, smoothstep(0.1, 0.75, h));
	col += glow * (pow(toward, 9.0) * 0.32 + pow(toward, 60.0) * 0.6) * sun_power;

	if (stars > 0.0 && d.y > 0.0) {
		vec3 g = d * 170.0;
		vec3 id = floor(g);
		float r = fract(sin(dot(id, vec3(127.1, 311.7, 74.7))) * 43758.5453);
		float dot_ = step(0.9955, r) * (1.0 - smoothstep(0.05, 0.36, length(fract(g) - 0.5)));
		col += vec3(0.8, 0.88, 1.0) * dot_ * stars * smoothstep(0.1, 0.4, h) * (0.4 + 2.0 * fract(r * 977.0));
	}

	// Cirrus: long streaks, fanned out from the horizon.
	vec2 cq = d.xz / (h + 0.22);
	float ci = texture(noise_tex, vec2(cq.x * 0.05 + cq.y * 0.028, cq.y * 0.21 - cq.x * 0.1)).r;
	ci = smoothstep(0.46, 0.82, ci * 0.75 + texture(noise_tex, cq * vec2(0.31, 0.62)).r * 0.3);
	vec3 ci_col = mix(cloud_lit, glow * 1.25, pow(toward, 3.0) * 0.75);
	col = mix(col, ci_col, ci * veil * smoothstep(0.05, 0.3, h) * 0.8);

	// Cumulus: two banks standing on the horizon, the near one bigger. Angle round the horizon and height are the axes, so
	// they tower where you look while driving. (atan has a seam: hidden behind you by turning it with the sun.)
	float az = atan(dot(flat_d, vec2(-s.z, s.x)), dot(flat_d, s.xz)) / 6.2831853;
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		vec2 q = vec2(az * (4.0 - 2.0 * fi) + fi * 0.37, h * (1.9 - 0.8 * fi) + fi * 0.41);
		float n = bank(q);
		float top = 0.12 + 0.24 * fi;                       // how high this bank reaches
		float shape = n + cover * 0.62 - 0.72 - 0.42 * smoothstep(0.0, top * 2.2, h) - 0.1 * fi;
		float a = smoothstep(0.0, 0.11 + 0.05 * fi, shape) * smoothstep(0.0, 0.03, h);
		vec2 ls = vec2(-sin(az * 6.2831853) * 0.03, 0.034 + s.y * 0.05);      // a step towards the sun
		float lit = clamp(0.5 + (n - bank(q + ls)) * 3.6 + (h / top - 0.5) * 0.22, 0.0, 1.0);
		vec3 c = mix(cloud_shade, cloud_lit, smoothstep(0.18, 0.85, lit));
		float rim = (1.0 - smoothstep(0.0, 0.14, shape)) * pow(toward, 5.0);
		c += glow * rim * 1.5 * sun_power;
		c = mix(c, low, (0.55 - 0.25 * fi) * (1.0 - smoothstep(0.0, 0.16, h)));     // haze
		col = mix(col, c, a * (0.8 + 0.15 * fi));
	}

	if (rainbow > 0.0) {        // 42 degrees round the point opposite the sun, the faint second one mirrored at 51
		float deg = degrees(acos(clamp(-mu, -1.0, 1.0)));
		float t = (deg - 40.2) / 2.6;
		vec3 bow = clamp(vec3(1.5 - abs(t - 0.95) * 3.2, 1.35 - abs(t - 0.55) * 3.4, 1.5 - abs(t - 0.12) * 3.6), 0.0, 1.0);
		float t2 = (deg - 50.0) / 4.0;
		vec3 bow2 = clamp(vec3(1.4 - abs(t2 - 0.1) * 3.2, 1.3 - abs(t2 - 0.5) * 3.4, 1.4 - abs(t2 - 0.9) * 3.6), 0.0, 1.0);
		col += (bow * 0.3 + bow2 * 0.05) * rainbow * smoothstep(0.0, 0.05, d.y);
		col *= 1.0 + 0.10 * rainbow * (1.0 - smoothstep(38.0, 40.5, deg));     // brighter inside the bow
	}

	if (sun_power > 0.0) {
		float disc = smoothstep(0.99965, 0.9998, mu);
		col += vec3(1.0, 0.82, 0.55) * disc * 7.0 * sun_power;
	}
	if (moon > 0.0) {
		vec3 m = normalize(moon_dir);
		float mm = dot(d, m);
		float face = smoothstep(0.99985, 0.99990, mm);
		vec3 off = normalize(m + vec3(0.012, 0.008, 0.0));
		float dark = smoothstep(0.99982, 0.9999, dot(d, off));
		col += vec3(1.0, 0.95, 0.84) * (face * (1.0 - dark * 0.93) * 1.6 + pow(max(mm, 0.0), 900.0) * 0.12) * moon;
	}
	if (d.y < 0.0) {
		col = mix(low, ground, clamp(-d.y * 5.0, 0.0, 1.0));
	}
	COLOR = col;
}
