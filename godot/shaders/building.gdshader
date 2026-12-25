// Every building in one material: brick, tiles, thatch, planks, cladding, and windows with a room behind them.
// Meshes come from Arch (arch.gd). COLOR = tint (linear), a = shade in corners. UV = metres along (right, up).
// UV2.x = kind * 100 + window width (m), UV2.y = window height (m). Landmarks from Blender carry one kind per material
// instead (`fixed_kind`), and get their metres from their position.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/look.gdshaderinc"

uniform int fixed_kind = -1;
uniform vec4 fixed_tint : source_color = vec4(1.0);
uniform float gloss = 0.0;
uniform float lit_rooms = -1.0;   // share of rooms with the light on; -1: goes with the hour

const int PLAIN = 0;      // render, paint, concrete
const int BRICK = 1;
const int TILES = 2;
const int THATCH = 3;
const int PLANKS = 4;
const int METAL = 5;      // ribbed cladding
const int WINDOW = 6;
const int FLATS = 7;      // a whole facade of windows, 3.2 m by 3 m each
const int OFFICE = 8;     // ribbon windows
const int GREEN = 9;      // hedge, ivy, reed
const int GLOW = 10;      // lamps and lettering
const int SOLAR = 11;
const int GLAZING = 12;   // curtain wall
const int PAVING = 13;
const int LAWN = 14;
const int STEEL = 15;     // smooth painted or bare steel
const int PANE = 16;      // glass without a pattern of its own (landmarks): rooms of 4 m behind it

varying vec3 wp;
varying vec3 wn;
varying vec3 wt;
varying vec2 m;
varying float house;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 side = abs(NORMAL.y) > 0.98 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(NORMAL.z, 0.0, -NORMAL.x));
	wt = normalize((MODEL_MATRIX * vec4(side, 0.0)).xyz);
	m = fixed_kind >= 0 ? vec2(dot(VERTEX, side), dot(VERTEX, cross(NORMAL, side))) : UV;
	house = hash21(floor(MODEL_MATRIX[3].xz * 0.5));
}

float box_mask(vec2 p, vec2 lo, vec2 hi, vec2 px) {
	vec2 a = smoothstep(lo - px, lo + px, p) * (1.0 - smoothstep(hi - px, hi + px, p));
	return a.x * a.y;
}

// The room behind a pane. p: metres from the pane's lower left, size: of the pane, d: view direction (right, up, inwards).
vec3 room(vec2 p, vec2 size, vec3 d, float id, bool lit) {
	vec3 lo = vec3(-0.5, -0.7, 0.0);
	vec3 hi = vec3(size.x + 0.5, size.y + 0.35, 3.6);
	d.z = max(d.z, 0.03);
	d.xy += step(abs(d.xy), vec2(0.0001)) * 0.0002;
	vec3 o = vec3(p, 0.0);
	vec3 far = (mix(lo, hi, step(vec3(0.0), d)) - o) / d;
	float t = min(far.x, min(far.y, far.z));
	vec3 h = o + d * t;
	vec3 wall = mix(vec3(0.62, 0.55, 0.44), mix(vec3(0.5, 0.58, 0.55), vec3(0.6, 0.36, 0.26), step(0.75, id)), step(0.5, id));
	vec3 c = wall;
	if (t == far.y) {
		c = d.y > 0.0 ? vec3(0.75) : vec3(0.28, 0.17, 0.09);
	} else if (t == far.z) {
		// A cupboard, a picture and a doorway against the back wall.
		float u = h.x / size.x;
		c = mix(c, vec3(0.13, 0.08, 0.05), step(h.y, size.y * (0.25 + 0.45 * fract(id * 7.3))) * step(fract(id * 3.7) * 0.6, u) * step(u, fract(id * 3.7) * 0.6 + 0.35));
	}
	float bulb = length((h - vec3(size.x * 0.5, size.y * 0.95, 1.7)) * vec3(0.6, 1.0, 0.6));
	vec3 light = lit ? mix(vec3(1.0, 0.62, 0.28), vec3(1.0, 0.8, 0.55), fract(id * 5.1)) * (0.45 + 1.5 / (1.0 + bulb * bulb * 1.6))
		: mix(env_horizon.rgb, env_zenith.rgb, 0.5) * 0.24 * exp(-h.z * 0.7) + 0.004;
	// Curtains hang beside the pane; some are drawn.
	float open = fract(id * 11.3);
	float edge = min(p.x, size.x - p.x);
	float cloth = open < 0.2 ? 1.0 : step(edge, size.x * 0.17) * step(open, 0.75);
	vec3 fabric = mix(vec3(0.6, 0.55, 0.46), vec3(0.42, 0.2, 0.16), step(0.6, fract(id * 17.0))) * (0.8 + 0.2 * sin(p.x * 34.0));
	vec3 cloth_light = lit ? vec3(1.0, 0.66, 0.34) * 0.6 : env_horizon.rgb * 0.32;
	return mix(c * light, fabric * cloth_light, cloth);
}

void fragment() {
	int kind = fixed_kind;
	vec2 pane = vec2(3.2, 3.0);
	vec3 tint = COLOR.rgb;
	float shade = COLOR.a;
	if (kind >= 0) {
		tint = to_linear(fixed_tint.rgb);
		shade = mix(1.0, mix(0.62, 1.0, smoothstep(0.0, 1.2, wp.y)), 1.0 - abs(wn.y));
	} else {
		float code = UV2.x + 0.01;
		kind = int(floor(code / 100.0));
		pane = vec2(mod(code, 100.0) - 0.01, UV2.y);
	}
	vec3 n = normalize(wn);
	vec3 to_eye = CAMERA_POSITION_WORLD - wp;
	float dist = length(to_eye);
	vec3 v = to_eye / dist;
	if (dot(n, v) < 0.0) {
		n = -n;
	}
	vec3 t = normalize(wt);
	vec3 b = cross(n, t);
	b *= sign(b.y + 0.0001);
	vec2 px = max(fwidth(m), vec2(0.0001));
	float blur = max(px.x, px.y);
	vec2 q = m + house * 37.0;
	float cloud = texture(noise_tex, q * 0.035).r;
	float grit = texture(noise_tex, q * 0.31).g;
	float grain = texture(noise_tex, q * 1.7).a;

	vec3 col = tint;
	float rough = 0.92;
	float mirror = 0.0;          // how much of the surroundings it reflects
	vec2 bump = vec2(0.0);
	vec3 glow_ = vec3(0.0);
	float weather = 1.0;         // streaks and damp
	float glass = 0.0;           // how much of this pixel is pane
	vec2 gp = vec2(0.0);
	vec2 gs = vec2(1.0);
	float gid = 0.0;
	float chance = mix(0.05, 0.6, smoothstep(0.0, 0.5, night));

	if (fixed_kind >= 0 && lit_rooms >= 0.0) {
		chance = lit_rooms;
	}
	tint *= kind == WINDOW || kind == GLOW ? 1.0 : 0.8;
	col = tint;

	if (kind == BRICK) {
		col *= 0.86 + 0.28 * house;
		vec2 c = m / vec2(0.22, 0.075);
		c.x += 0.5 * mod(floor(c.y), 2.0);
		float near = 1.0 - smoothstep(0.02, 0.06, blur);
		float mid = 1.0 - smoothstep(0.05, 0.2, blur);
		vec2 f = fract(c);
		float joint = 1.0 - step(0.05, f.x) * step(0.14, f.y);
		float each = hash21(floor(c));
		col *= 1.0 + (each - 0.5) * 0.5 * mid;
		col = mix(col, vec3(0.36, 0.33, 0.28), joint * 0.7 * near + 0.1 * (1.0 - near));
	} else if (kind == TILES) {
		vec2 c = m / vec2(0.3, 0.36);
		float near = 1.0 - smoothstep(0.1, 0.34, blur);
		vec2 f = fract(c);
		float each = hash21(floor(c));
		col *= 1.0 + (each - 0.5) * 0.45 * (0.3 + 0.7 * near);
		col *= mix(0.82, (0.55 + 0.45 * smoothstep(0.0, 0.22, f.y)) * (0.72 + 0.4 * sin(f.x * 3.1416)), near);
		bump = vec2(cos(f.x * 3.1416) * 0.5, -0.12) * near;
		col = mix(col, vec3(0.13, 0.15, 0.05), smoothstep(0.52, 0.8, cloud * 0.6 + grit * 0.5) * 0.55);
		rough = 0.72;
		mirror = 0.05 + 0.12 * wetness;
	} else if (kind == THATCH) {
		float straw = texture(noise_tex, m * vec2(1.4, 0.16)).a;
		float layer = 0.5 + 0.5 * sin(m.y * 7.0 + grit * 3.0);
		col *= 0.55 + 0.6 * straw + 0.18 * layer * (1.0 - smoothstep(0.1, 0.4, blur));
		col = mix(col, vec3(0.10, 0.13, 0.04), smoothstep(0.55, 0.85, cloud * 0.5 + grit * 0.6) * 0.35);
		bump = vec2(straw - 0.5, layer - 0.5) * 0.3;
	} else if (kind == PLANKS) {
		float c = m.x / 0.18;
		float near = 1.0 - smoothstep(0.06, 0.2, blur);
		col *= 1.0 + (hash21(vec2(floor(c), 3.0)) - 0.5) * 0.7 * near;
		col *= mix(1.0, 0.35 + 0.65 * smoothstep(0.0, 0.14, fract(c)), near);
		col *= 0.8 + 0.4 * texture(noise_tex, m * vec2(1.1, 0.07)).a;
	} else if (kind == METAL) {
		float near = 1.0 - smoothstep(0.08, 0.3, blur);
		float w = m.x / 0.33 * 6.2832;
		bump = vec2(cos(w) * 0.55, 0.0) * near;
		col *= 1.0 + 0.1 * sin(w) * near;
		float panel = min(abs(fract(m.x / 6.0) - 0.5), abs(fract(m.y / 4.0) - 0.5));
		col *= 1.0 - 0.12 * smoothstep(0.49, 0.5, 1.0 - panel);
		rough = 0.45;
		mirror = 0.16;
	} else if (kind == STEEL) {
		rough = 0.4;
		mirror = 0.16;
		weather = 0.4;
	} else if (kind == PLAIN) {
		col *= 0.9 + 0.2 * grit;
		mirror = gloss * 0.3;
	} else if (kind == GREEN || kind == LAWN) {
		float leaf = texture(noise_tex, wp.xz * 0.6 + wp.y * vec2(0.7, 0.4)).a;
		col = mix(col, vec3(0.105, 0.15, 0.036), kind == LAWN ? 0.7 : 0.0);
		col *= kind == GREEN ? 0.35 + 1.1 * leaf * (0.5 + grit) : 0.62 + 0.3 * leaf + 0.4 * grit;
		bump = vec2(leaf - 0.5, grit - 0.5) * (kind == GREEN ? 1.2 : 0.4);
		weather = 0.0;
	} else if (kind == PAVING) {
		vec2 c = m / vec2(0.6, 0.6);
		float near = 1.0 - smoothstep(0.1, 0.4, blur);
		vec2 f = fract(c);
		col *= (0.75 + 0.5 * grit) * mix(1.0, (0.9 + 0.25 * hash21(floor(c))) * mix(0.6, 1.0, step(0.06, f.x) * step(0.06, f.y)), near);
		mirror = 0.25 * wetness * smoothstep(0.4, 0.6, cloud);
		weather = 0.0;
	} else if (kind == SOLAR) {
		vec2 f = fract(m / vec2(1.0, 1.65));
		float line = 1.0 - box_mask(f, vec2(0.03), vec2(0.97), px);
		vec2 cell = abs(fract(m * vec2(6.0, 6.06)) - 0.5);
		col = mix(vec3(0.008, 0.014, 0.035), vec3(0.35), line * 0.7 + 0.06 * step(0.46, max(cell.x, cell.y)) * (1.0 - smoothstep(0.02, 0.06, blur)));
		mirror = 0.4;
		rough = 0.12;
		weather = 0.0;
	} else if (kind == GLOW) {
		glow_ = tint * mix(0.5, 1.7, night);
		weather = 0.0;
	} else if (kind == WINDOW) {
		// White (or tinted) frame, split into casements about a metre wide with a top light on the tall ones.
		float bars = max(1.0, floor(pane.x / 1.15 + 0.4));
		float cw = pane.x / bars;
		vec2 f = vec2(mod(m.x, cw), m.y);
		float fr = 0.07;
		float in_pane = box_mask(f, vec2(fr), vec2(cw - fr, pane.y - fr), px);
		if (pane.y > 1.55) {
			in_pane *= smoothstep(fr * 0.4 - px.y, fr * 0.4 + px.y, abs(m.y - pane.y * 0.74));
		}
		glass = in_pane;
		gp = m;
		gs = pane;
		gid = hash21(floor(wp.xz * 0.35 + 0.17) + floor(wp.y / 2.6) * 7.0 + house * 91.0);
		shade *= mix(1.0, 0.55, smoothstep(pane.y - 0.28, pane.y - 0.05, m.y) * in_pane);
		rough = 0.5;
		weather = 0.0;
	} else if (kind == PANE) {
		glass = 1.0;
		gs = vec2(4.0, 3.2);
		vec2 id = floor(m / gs);
		gp = m - id * gs;
		gid = hash21(id + floor(wn.xz * 3.0) * 11.0);
	} else if (kind == FLATS || kind == OFFICE || kind == GLAZING) {
		vec2 bay = kind == FLATS ? vec2(3.2, 3.0) : (kind == OFFICE ? vec2(1.8, 3.4) : vec2(1.6, 3.4));
		vec2 id = floor(m / bay);
		vec2 f = m - id * bay;
		vec2 lo = kind == FLATS ? vec2(0.55, 0.85) : (kind == OFFICE ? vec2(0.05, 1.0) : vec2(0.05, 0.12));
		vec2 hi = kind == FLATS ? vec2(2.65, 2.5) : (kind == OFFICE ? vec2(1.75, 2.75) : vec2(1.55, 3.3));
		float frame = 1.0 - box_mask(f, lo - 0.09, hi + 0.09, px);
		float in_pane = box_mask(f, lo, hi, px);
		if (kind == FLATS) {
			in_pane *= smoothstep(0.035 - px.x, 0.035 + px.x, abs(f.x - 1.9));
		}
		glass = in_pane;
		gp = f - lo;
		gs = hi - lo;
		gid = hash21(id + house * 57.0 + floor(wn.xz * 3.0) * 11.0);
		// The wall itself: a fine brick or concrete grain, a darker band under every row of windows.
		vec3 wall = tint * (0.82 + 0.3 * grit);
		wall *= 1.0 - 0.25 * box_mask(f, vec2(lo.x - 0.1, lo.y - 0.75), vec2(hi.x + 0.1, lo.y - 0.12), px + 0.12);
		vec3 trim = kind == FLATS ? vec3(0.62, 0.61, 0.57) : vec3(0.07, 0.075, 0.085);
		col = mix(trim, wall, kind == GLAZING ? 0.0 : frame);
		shade *= mix(1.0, 0.5, smoothstep(hi.y - 0.4, hi.y - 0.05, f.y) * in_pane);
	}

	if (glass > 0.02) {
		vec3 d = vec3(-dot(v, t), -dot(v, b), dot(v, n));
		bool lit = fract(gid * 23.7) < chance;
		vec3 inside = room(gp, gs, d, gid, lit);
		float fres = mix(0.32, 0.2, night) + 0.68 * pow(1.0 - max(dot(n, v), 0.0), 4.0);
		if (kind == GLAZING || kind == PANE) {
			fres = max(fres, lit ? 0.22 : 0.34);
			inside *= mix(vec3(1.0), tint * 2.5, 0.5);
		}
		// Old panes are never quite flat: every one mirrors a slightly different bit of sky.
		vec3 wobble = (vec3(gid, fract(gid * 9.0), fract(gid * 31.0)) - 0.5) * 0.05;
		vec3 r = reflect(-v, normalize(n + wobble));
		vec3 sky = env_at(normalize(r + vec3(0.0, 0.22, 0.0)), wp);     // seen over the rooftops opposite
		vec3 pane_light = mix(inside * (lit ? 0.5 + 2.4 * night : 1.0), sky, fres);
		glow_ = pane_light * glass * shade;
		col *= 1.0 - glass;
		rough = 0.25;
		weather = 0.0;
	}
	if (weather > 0.0) {
		// Rain streaks down the wall, and green damp just above the ground.
		float streak = texture(noise_tex, vec2(q.x * 0.55, q.y * 0.035)).g;
		col *= 1.0 - weather * 0.16 * smoothstep(0.45, 0.8, streak) * (1.0 - abs(n.y));
		col *= 1.0 + weather * (cloud - 0.5) * 0.35;
		float damp = (1.0 - smoothstep(0.1, 1.1, wp.y + grit * 0.5)) * (1.0 - abs(n.y)) * weather;
		col = mix(col, col * vec3(0.42, 0.47, 0.34), damp * 0.8);
	}
	col *= 1.0 - 0.22 * wetness * float(kind != GLOW);
	n = normalize(n + (t * bump.x + b * bump.y) * 0.6);
	col = min(col, vec3(0.5));

	if (mirror > 0.0) {
		float f = mirror * (0.35 + 0.65 * pow(1.0 - max(dot(n, v), 0.0), 3.0)) * 1.5;
		glow_ += env_at(reflect(-v, n), wp) * f * shade * mix(vec3(1.0), tint * 1.5, 0.4);
	}
	// Street light, headlights, and at dusk the glow of the town on its own walls.
	glow_ += col * LAMP * lamplight(wp) * 4.0 * shade;
	glow_ += col * HEAD * headlight(wp) * 5.0;
	glow_ += col * LAMP * night * 0.5 * exp(-max(wp.y, 0.0) * 0.28) * smoothstep(0.35, 0.75, texture(noise_tex, wp.xz * 0.021).g) * (1.0 - abs(n.y)) * float(kind != LAWN && kind != PAVING);

	ALBEDO = to_space(col * shade);
	ROUGHNESS = mix(rough, rough * 0.7, wetness);
	SPECULAR = 0.3;
	AO = shade;
	EMISSION = to_glow(glow_);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
