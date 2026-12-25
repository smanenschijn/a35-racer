class_name Atmosphere
extends RefCounted
## Light and weather per stage: the race runs from the afternoon into the night. Stage 1 golden hour,
## 2 a summer afternoon, 3 rain, 4 the blue hour, 5 night with the headlights on. Sets the sky, sun,
## fog and exposure, wets the road in the rain (and makes it slippery), and drives the rain and the
## player's headlights.

const LOOKS := [
	{ # Raalte → Nijverdal: golden hour
		"top": "2c5f78", "horizon": "e2a674", "ground": "e8a070", "sun_el": 3.5, "sun_az": -75.0, "sun_col": "ffc48a",
		"sun_e": 1.7, "fill": 0.45, "fog_col": "e8a070", "fog0": 250.0, "fog1": 2600.0, "amb": 0.8, "exp": 0.95,
		"rain": false, "lights": false},
	{ # Nijverdal → Wierden: summer afternoon
		"top": "3f7fb8", "horizon": "c9dbe6", "ground": "b9c4b0", "sun_el": 28.0, "sun_az": -40.0, "sun_col": "fff1dc",
		"sun_e": 1.5, "fill": 0.35, "fog_col": "c9d6de", "fog0": 400.0, "fog1": 3000.0, "amb": 0.9, "exp": 0.9,
		"rain": false, "lights": false},
	{ # Wierden → Almelo: rain
		"top": "5a6470", "horizon": "8c949c", "ground": "6a6e70", "sun_el": 20.0, "sun_az": -60.0, "sun_col": "c8d0d8",
		"sun_e": 0.55, "fill": 0.35, "fog_col": "8a9198", "fog0": 60.0, "fog1": 1100.0, "amb": 1.0, "exp": 1.1,
		"rain": true, "lights": true},
	{ # Almelo → Hengelo: blue hour
		"top": "141c3a", "horizon": "5c4a78", "ground": "3a3348", "sun_el": -2.0, "sun_az": -80.0, "sun_col": "8a90c8",
		"sun_e": 0.45, "fill": 0.3, "fog_col": "4a4466", "fog0": 200.0, "fog1": 2200.0, "amb": 0.55, "exp": 1.25,
		"rain": false, "lights": true},
	{ # Hengelo → Enschede: night
		"top": "05070f", "horizon": "1c2238", "ground": "101320", "sun_el": 35.0, "sun_az": 150.0, "sun_col": "7f8fc0",
		"sun_e": 0.22, "fill": 0.18, "fog_col": "141a2c", "fog0": 150.0, "fog1": 1900.0, "amb": 0.35, "exp": 1.45,
		"rain": false, "lights": true},
]

var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var sky_mat: ProceduralSkyMaterial
var road_mats: Array = []
var rain: CPUParticles3D
var headlight: SpotLight3D
var current := -1
var lights_on := false
var raining := false


func _init(parent: Node3D, e: Environment, s: DirectionalLight3D, f: DirectionalLight3D, sky: ProceduralSkyMaterial, roads: Array) -> void:
	env = e
	sun = s
	fill = f
	sky_mat = sky
	road_mats = roads
	# Rain: streaks falling around the camera.
	rain = CPUParticles3D.new()
	rain.amount = 1600 if not OS.has_feature("web") else 900
	rain.lifetime = 0.7
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(28, 2, 28)
	rain.direction = Vector3(0.1, -1, 0.05)
	rain.spread = 3.0
	rain.gravity = Vector3(0, -30, 0)
	rain.initial_velocity_min = 22.0
	rain.initial_velocity_max = 28.0
	var q := QuadMesh.new()
	q.size = Vector2(0.025, 0.7)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.8, 0.85, 0.95, 0.35)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	rain.mesh = q
	rain.emitting = false
	rain.visible = false
	parent.add_child(rain)
	headlight = SpotLight3D.new()
	headlight.light_color = Color("fff2d6")
	headlight.spot_range = 70.0
	headlight.spot_angle = 32.0
	headlight.spot_attenuation = 0.8
	headlight.light_energy = 0.0
	headlight.shadow_enabled = false
	headlight.visible = false
	parent.add_child(headlight)


func apply(stage: int) -> void:
	stage = clampi(stage, 0, LOOKS.size() - 1)
	if stage == current:
		return
	current = stage
	var l: Dictionary = LOOKS[stage]
	sky_mat.sky_top_color = Color(l.top)
	sky_mat.sky_horizon_color = Color(l.horizon)
	sky_mat.ground_horizon_color = Color(l.horizon)
	sky_mat.ground_bottom_color = Color(l.ground)
	var el := deg_to_rad(l.sun_el)
	var az := deg_to_rad(l.sun_az)
	var dir := Vector3(cos(el) * sin(az), sin(el), cos(el) * cos(az))
	sun.transform = Transform3D(Basis.looking_at(-dir, Vector3.UP), Vector3.ZERO)
	sun.light_color = Color(l.sun_col)
	sun.light_energy = l.sun_e
	fill.light_energy = l.fill
	env.fog_light_color = Color(l.fog_col)
	env.fog_depth_begin = l.fog0
	env.fog_depth_end = l.fog1
	env.ambient_light_energy = l.amb
	env.ambient_light_color = Color(l.sun_col).lerp(Color("ffd2a8"), 0.5)
	env.tonemap_exposure = l.exp
	sky_mat.sun_angle_max = 8.0 if l.sun_el > 0 and l.sun_el < 20 else 0.0
	raining = l.rain
	lights_on = l.lights
	rain.emitting = raining
	rain.visible = raining
	headlight.visible = lights_on
	headlight.light_energy = 6.0 if lights_on else 0.0
	# A wet road: darker and shiny; and a little less grip for everybody.
	for m: StandardMaterial3D in road_mats:
		m.roughness = 0.28 if raining else 0.82
		m.metallic = 0.25 if raining else 0.05
		m.albedo_color = Color(0.72, 0.72, 0.75) if raining else Color.WHITE
	Vehicle.weather_grip = 0.86 if raining else 1.0


## Keep the rain around the camera and the headlights on the player's car.
func follow(cam: Camera3D, v: Vehicle) -> void:
	if raining:
		rain.global_position = cam.global_position + Vector3(0, 12, 0) - cam.global_transform.basis.z * 12.0
	if lights_on:
		var fwd := Vector3(sin(v.heading), 0, cos(v.heading))
		var pos := Vector3(v.x, v.y + 0.8, v.z) + fwd * (v.half_l - 0.2)
		headlight.global_transform = Transform3D(Basis.looking_at(fwd + Vector3(0, -0.08, 0), Vector3.UP), pos)
