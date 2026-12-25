class_name Mood
extends RefCounted
## The light of each stage. You leave Raalte late in the afternoon and reach Enschede in the blue hour: the sun sinks a
## little further every stage. Sets the sky, sun, ambient light, haze and the globals the surface shaders read
## (look.gdshaderinc).

## az: compass direction of the sun in the game's heading (degrees; the road mostly runs between -10 and +40).
const STAGES := [
	{ # 1 Raalte - Nijverdal: the golden hour, low sun over the fields, mist in the meadows
		"name": "Gouden uur", "elev": 13.0, "az": -46.0, "sun": Color("ffcf94"), "energy": 2.1, "fill": 0.32,
		"ambient": 0.9, "amb_color": Color("b9cbe6"), "fog": Color("f0c795"), "fog_begin": 160.0, "fog_end": 2700.0,
		"exposure": 1.0, "night": 0.0, "wet": 0.0, "mist": 0.75, "shafts": 1.0,
		"sky": {"zenith": Color("2f74bd"), "mid": Color("8fbbd8"), "horizon": Color("f0d3a4"), "glow": Color("ffb35c"),
			"cloud_lit": Color("fff0d2"), "cloud_shade": Color("8b93b4"), "ground": Color("6b6242"),
			"sun_power": 1.0, "cover": 0.5, "veil": 0.45, "rainbow": 0.0, "stars": 0.0, "moon": 0.0},
	},
	{ # 2 Nijverdal - Wierden: just after a shower, the sun behind you, a rainbow ahead and a wet road
		"name": "Na de bui", "elev": 9.0, "az": 196.0, "sun": Color("ffd9a0"), "energy": 2.2, "fill": 0.1,
		"ambient": 0.85, "amb_color": Color("a9b9d6"), "fog": Color("8f98a8"), "fog_begin": 120.0, "fog_end": 2300.0,
		"exposure": 1.0, "night": 0.12, "wet": 1.0, "grip": 0.86, "mist": 0.45, "shafts": 0.0,
		"sky": {"zenith": Color("3d4c66"), "mid": Color("5d6a82"), "horizon": Color("8f98a8"), "glow": Color("ffc479"),
			"cloud_lit": Color("d9c9b4"), "cloud_shade": Color("4b556c"), "ground": Color("4a4a40"),
			"sun_power": 1.0, "cover": 0.78, "veil": 0.3, "rainbow": 1.0, "stars": 0.0, "moon": 0.0},
	},
	{ # 3 Wierden - Almelo: a clear orange evening
		"name": "Oranje avond", "elev": 8.0, "az": -48.0, "sun": Color("ffae66"), "energy": 2.2, "fill": 0.36,
		"ambient": 0.85, "amb_color": Color("b0a9d0"), "fog": Color("f3a96c"), "fog_begin": 170.0, "fog_end": 2700.0,
		"exposure": 1.0, "night": 0.1, "wet": 0.0, "mist": 0.4, "shafts": 1.0,
		"sky": {"zenith": Color("2f5796"), "mid": Color("a88fae"), "horizon": Color("f4b07c"), "glow": Color("ff8a3a"),
			"cloud_lit": Color("ffc894"), "cloud_shade": Color("7c6b92"), "ground": Color("5a4636"),
			"sun_power": 1.0, "cover": 0.3, "veil": 1.0, "rainbow": 0.0, "stars": 0.0, "moon": 0.0},
	},
	{ # 4 Almelo - Hengelo: into the sunset, the lamps come on
		"name": "Zonsondergang", "elev": 4.0, "az": -30.0, "sun": Color("ff7f42"), "energy": 1.9, "fill": 0.45,
		"ambient": 0.8, "amb_color": Color("a795d2"), "fog": Color("e27a5c"), "fog_begin": 150.0, "fog_end": 2600.0,
		"exposure": 1.02, "night": 0.45, "wet": 0.0, "mist": 0.5, "shafts": 0.6,
		"sky": {"zenith": Color("2b3a78"), "mid": Color("a45c8e"), "horizon": Color("e8866c"), "glow": Color("ff6a24"),
			"cloud_lit": Color("ff9c72"), "cloud_shade": Color("5a3f6e"), "ground": Color("3f3036"),
			"sun_power": 1.1, "cover": 0.5, "veil": 0.95, "rainbow": 0.0, "stars": 0.1, "moon": 0.0},
	},
	{ # 5 Hengelo - Enschede: the blue hour, city lights on damp asphalt
		"name": "Blauwe uur", "elev": 7.0, "az": -34.0, "sun": Color("b79ad8"), "energy": 0.3, "fill": 0.5,
		"ambient": 1.5, "amb_color": Color("7f90cf"), "fog": Color("8a5f86"), "fog_begin": 140.0, "fog_end": 2500.0,
		"exposure": 1.12, "night": 1.0, "wet": 0.62, "mist": 0.35, "shafts": 0.0,
		"sky": {"zenith": Color("0f1b46"), "mid": Color("36427f"), "horizon": Color("7a5a8c"), "glow": Color("f27b52"),
			"cloud_lit": Color("a56a8e"), "cloud_shade": Color("2c2d58"), "ground": Color("191a2c"),
			"sun_power": 0.0, "cover": 0.42, "veil": 0.6, "rainbow": 0.0, "stars": 0.8, "moon": 1.0},
	},
]

var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var current: Dictionary = STAGES[0]
var sun_dir := Vector3.UP


func _init(p_env: Environment, p_sun: DirectionalLight3D, p_sky: ShaderMaterial) -> void:
	env = p_env
	sun = p_sun
	sky_mat = p_sky


static func _lin(c: Color, k := 1.0) -> Vector4:
	var l := c.srgb_to_linear()
	return Vector4(l.r * k, l.g * k, l.b * k, 1.0)


func apply(stage: int) -> void:
	var m: Dictionary = STAGES[clampi(stage, 0, STAGES.size() - 1)]
	current = m
	Vehicle.weather_grip = m.get("grip", 1.0)     # slippery after the shower
	var e := deg_to_rad(m.elev)
	var a := deg_to_rad(m.az)
	sun_dir = Vector3(cos(e) * sin(a), sin(e), cos(e) * cos(a))
	sun.light_color = m.sun
	sun.light_energy = m.energy
	sun.transform = Transform3D(Basis.looking_at(-sun_dir, Vector3.UP), Vector3.ZERO)
	for k in m.sky:
		sky_mat.set_shader_parameter(k, m.sky[k])
	# In the blue hour the light comes from the glow above the horizon; the sun itself is already under it.
	sky_mat.set_shader_parameter("sun_dir", sun_dir if m.sky.sun_power > 0.0 else Vector3(sin(a), 0.02, cos(a)))
	env.ambient_light_color = m.amb_color
	env.ambient_light_energy = m.ambient
	env.fog_light_color = m.fog
	env.fog_depth_begin = m.fog_begin
	env.fog_depth_end = m.fog_end
	env.tonemap_exposure = m.exposure
	var g := RenderingServer
	g.global_shader_parameter_set("sun_ray", Vector4(sun_dir.x, sun_dir.y, sun_dir.z, minf(1.0, m.energy / 2.0)))
	g.global_shader_parameter_set("sun_tint", _lin(m.sun))
	g.global_shader_parameter_set("env_zenith", _lin((m.sky.zenith as Color).lerp(m.sky.mid, 0.35)))
	g.global_shader_parameter_set("env_horizon", _lin((m.sky.horizon as Color).lerp(m.sky.glow, 0.25)))
	g.global_shader_parameter_set("night", m.night)
	g.global_shader_parameter_set("wetness", m.wet)


## The player's headlights, every frame. (The speed tells the grass how hard to bend.)
func headlights(at: Vector3, dir: Vector3, on: bool, speed: float) -> void:
	var k: float = clampf(current.night * 1.1, 0.0, 1.0) if on else 0.0
	RenderingServer.global_shader_parameter_set("head_pos", Vector4(at.x, at.y, at.z, k))
	RenderingServer.global_shader_parameter_set("head_dir", Vector4(dir.x, dir.y, dir.z, clampf(speed / 60.0, 0.0, 1.0)))


## The street lamp nearest to the player, so that cars light up as they pass under the row.
func lamps(track: Track, s: float) -> void:
	var k := roundf((s - 20.0) / 55.0) * 55.0 + 20.0
	var on := not track.is_single(s) and not track.in_tunnel(s, 5)
	var fr := track.frame(clampf(k, 0.0, track.length))
	RenderingServer.global_shader_parameter_set("lamp_ref", Vector4(fr.x + fr.rx * Config.MEDIAN_C, fr.y, fr.z + fr.rz * Config.MEDIAN_C, current.night if on else 0.0))
	RenderingServer.global_shader_parameter_set("lamp_dir", Vector4(fr.fx, 0, fr.fz, 0))
