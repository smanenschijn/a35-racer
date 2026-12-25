// Shared by the surface shaders: the colour space of both renderers, the mood of the stage (Mood, mood.gd), weathering,
// the lamps and headlights at dusk, and a cheap environment to mirror in car paint and glass.

global uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;   // r soft clouds, g billows, b net of cells, a grain
global uniform vec4 sun_ray;       // xyz: towards the sun, w: how much direct sun there is (0..1)
global uniform vec4 sun_tint;      // rgb: colour of the sunlight (linear)
global uniform vec4 env_zenith;    // rgb: the sky overhead (linear)
global uniform vec4 env_horizon;   // rgb: the sky low down (linear)
global uniform float night;        // 0 by day .. 1 when the lamps are on
global uniform float wetness;      // 0 dry .. 1 just after the shower
global uniform vec4 head_pos;      // the player's headlights: xyz between the lamps, w: strength
global uniform vec4 head_dir;      // xyz: where they point, w: the player's speed (0..1)

global uniform vec4 lamp_ref;      // a street lamp near the player: xyz its foot, w: how bright the row is here
global uniform vec4 lamp_dir;      // xyz: along the road

// The Compatibility renderer (web) lights in sRGB, the Mobile renderer in linear colour. Shaders here work in linear
// colour and convert on the way out.
vec3 to_space(vec3 linear_col) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return pow(max(linear_col, vec3(0.0)), vec3(1.0 / 2.2));
#else
	return linear_col;
#endif
}

vec3 to_linear(vec3 shader_col) {   // for source_color textures and uniforms, which arrive in the renderer's own space
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return pow(max(shader_col, vec3(0.0)), vec3(2.2));
#else
	return shader_col;
#endif
}

// Light added on top (EMISSION): sums in sRGB pile up faster than in linear colour, so the web version gets less.
vec3 to_glow(vec3 linear_col) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return pow(max(linear_col, vec3(0.0)), vec3(0.62)) * 0.62;
#else
	return linear_col;
#endif
}

// Lamp light on dark asphalt and grass: to_glow squeezes it on the web, so it starts out brighter there.
float lamp_gain() {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return 2.6;
#else
	return 1.0;
#endif
}

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

const vec3 LAMP = vec3(1.0, 0.62, 0.28);        // street lamps (linear)
const vec3 HEAD = vec3(1.0, 0.9, 0.72);         // halogen headlights

// Light of the player's two dipped beams on a point.
float headlight(vec3 p) {
	if (head_pos.w <= 0.0) {
		return 0.0;
	}
	vec3 v = p - head_pos.xyz;
	float along = dot(v, head_dir.xyz);
	float side = dot(v, vec3(-head_dir.z, 0.0, head_dir.x));
	float w = 1.0 + max(along, 0.0) * 0.17;
	float two = exp(-pow((side - 0.6) / w, 2.0)) + exp(-pow((side + 0.6) / w, 2.0));
	float cut = smoothstep(1.4 + along * 0.02, 0.2, v.y);      // dipped: not above the bonnet
	return head_pos.w * two * smoothstep(0.5, 7.0, along) * exp(-max(along, 0.0) / 26.0) * cut;
}

// What a shiny surface sees: the sky from horizon to zenith, the sun, a dark treeline and the road. The treeline slides
// along with the place on the route, so the reflections run over the bodywork when you drive.
vec3 env_at(vec3 r, vec3 p) {
	float up = r.y;
	vec3 sky = mix(env_horizon.rgb, env_zenith.rgb, pow(clamp(up, 0.0, 1.0), 0.5));
	float toward = max(dot(r, sun_ray.xyz), 0.0);
	sky += sun_tint.rgb * sun_ray.w * (pow(toward, 6.0) * 0.16 + pow(toward, 90.0) * 1.1 + pow(toward, 900.0) * 9.0);
	vec2 q = p.xz * 0.013 + r.xz * 0.32;
	float trees = 0.02 + 0.2 * texture(noise_tex, vec2(q.x + q.y * 0.7, 0.21)).g;
	float cloud = texture(noise_tex, r.xz / (0.35 + max(up, 0.0)) * 0.16 + p.xz * 0.0006).g;
	sky *= 0.72 + 0.62 * smoothstep(0.35, 0.75, cloud);
	vec3 dark = mix(env_horizon.rgb * vec3(0.10, 0.12, 0.07), vec3(0.03), 0.25);
	vec3 road = env_horizon.rgb * 0.10 + env_zenith.rgb * 0.05;
	vec3 c = mix(dark, sky, smoothstep(trees - 0.02, trees + 0.05, up));
	return mix(road, c, smoothstep(-0.10, 0.0, up));
}

// Light of the row of street lamps (every 55 m) on whatever drives under them.
float lamplight(vec3 p) {
	if (lamp_ref.w <= 0.0) {
		return 0.0;
	}
	vec3 v = p - lamp_ref.xyz;
	float ds = mod(dot(v, lamp_dir.xyz) + 27.5, 55.0) - 27.5;
	float side = dot(v, vec3(-lamp_dir.z, 0.0, lamp_dir.x));
	float r2 = (ds * ds + side * side * 0.35) / 116.0;
	return lamp_ref.w / ((1.0 + r2) * (1.0 + r2));
}
