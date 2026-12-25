shader_type canvas_item;
// What speed and slow motion do to the picture (ScreenFx, screen_fx.gd). Only drawn while something is going on.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float boost = 0.0;      // nitro: blur towards the edges, speed lines, a hot fringe
uniform float slow = 0.0;       // bullet time: cool grade, warm highlights, vignette, grain
uniform float hit = 0.0;        // a hard knock: the colours split for a moment
uniform float wave = -1.0;      // shock ring radius in screen heights, < 0 = off
uniform int taps = 6;

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - vec2(0.5, 0.46);                  // the vanishing point, where the road goes
	vec2 da = vec2(d.x * SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, d.y);
	float r = length(da);
	if (wave >= 0.0) {
		float w = r - wave;
		uv -= normalize(d + vec2(1e-5)) * exp(-w * w * 240.0) * max(0.0, 1.0 - wave / 1.3) * 0.035;
	}
	// Blur along the lines to the vanishing point; the middle, and the car, stay sharp.
	float rim = smoothstep(0.3, 1.0, r);
	float len = 0.085 * boost * rim;
	vec2 split = d * (0.012 * slow + 0.007 * boost * rim + 0.035 * hit);
	vec3 col = vec3(0.0);
	float jitter = rnd(FRAGCOORD.xy);
	for (int i = 0; i < taps; i++) {
		float k = (float(i) + jitter) / float(taps);
		col += textureLod(screen_tex, uv - d * len * k, 0.0).rgb;
	}
	col /= float(taps);
	col.r = mix(col.r, textureLod(screen_tex, uv + split - d * len * 0.5, 0.0).r, 0.75);
	col.b = mix(col.b, textureLod(screen_tex, uv - split - d * len * 0.5, 0.0).b, 0.75);

	float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
	vec3 grade = mix(vec3(l) * vec3(0.86, 0.96, 1.28), col, 0.6);
	grade = mix(grade, grade * vec3(1.2, 1.0, 0.76), smoothstep(0.55, 1.0, l));
	col = mix(col, grade, slow);

	float lane = floor(atan(da.y, da.x) * 42.0);
	float line = step(0.9, rnd(vec2(lane, floor(TIME * 22.0)))) * smoothstep(0.55, 1.0, r);
	col += vec3(0.7, 0.85, 1.0) * line * 0.12 * boost;

	float beat = pow(0.5 + 0.5 * sin(TIME * 7.0), 6.0);
	col *= 1.0 - smoothstep(0.35, 1.05, r) * (slow * (0.42 + 0.1 * beat) + boost * 0.18);
	col += (rnd(uv * (fract(TIME) + 1.0)) - 0.5) * 0.03 * slow;
	COLOR = vec4(col, 1.0);
}
