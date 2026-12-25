extends Node3D
## Boot, world, lights, the fixed-step loop, menus and the showroom camera. Port of src/main.ts +
## src/game/Game.ts.
##
## Testing: Godot --path godot -- --autoshot=/tmp/shot.png [--autoplay] [--stage=4] [--wait=20] [--touch]
## [--damage=150] (batter every racer at the start) [--at=9000] (start somewhere along the route)

const FIXED_DT := 1.0 / 120.0

var track: Track
var race: Race
var hud: Hud
var menu: Menu
var touch: TouchControls
var audio: GameAudio
var music: MusicPlayer
var announcer: Announcer
var cam: ChaseCamera
var landmarks: Landmarks
var input := InputCtl.new()
var events := EventBus.new()
var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var mirror_sun: DirectionalLight3D
var mood: Mood
var mirror: Mirror
var roadside: Roadside
var _accumulator := 0.0
var _time := 0.0
var _preview_id := "rx"
## Running "hele race" campaign: accumulated time of the cleared stages.
var _campaign := {}
var _ready_done := false
var _loading: CanvasLayer
var _fonts: Array[Font] = []
var _auto := {}
# Adaptive resolution: full sharpness whenever the device keeps up, a step down only when it doesn't.
var _scale_max := 1.0
var _dt_avg := 1.0 / 60.0
var _slow_t := 0.0
var _fast_t := 0.0
var _up_wait := 6.0
var _last_drop := -99.0
var _warmup := 3.0
## Testing (tests/look_view.gd): takes over the camera at the end of every frame.
var look_override: Callable


func _ready() -> void:
	# Phones: the 900-high canvas would shrink the UI to less than half size; scale it up so it
	# matches the web version's short-screen layout: one canvas unit per point, like a CSS pixel.
	var pts := DisplayServer.window_get_size().y / maxf(1.0, DisplayServer.screen_get_scale())
	if pts < 600:
		get_tree().root.content_scale_factor = clampf(900.0 / maxf(pts, 300.0), 1.0, 2.4)
	if OS.has_feature("mobile"):
		_scale_max = 1.0
		get_viewport().scaling_3d_scale = 0.8
	# Arrows and controller symbols (→ ↺ ◀ ✕ △): in the browser there are no system fonts to fall back on.
	var symbols: Font = load("res://assets/fonts/DejaVuSans-Bold.ttf")
	for f in ["Bangers-Regular.ttf", "LiberationSans-Bold.ttf", "RussoOne-Regular.ttf"]:
		var font: FontFile = load("res://assets/fonts/" + f)
		font.allow_system_fallback = false # the same glyphs everywhere, so a missing one shows up here too
		font.fallbacks = [symbols]
		_fonts.append(font) # keep it: once freed, the next load() comes without the fallback
	_show_loading()
	# Two frames so the loading screen is on before the heavy lifting.
	await get_tree().process_frame
	await get_tree().process_frame
	Tex.host = self
	CarModel.preload_models()
	track = Track.new(Track.load_route())
	_setup_world()

	audio = GameAudio.new()
	add_child(audio)
	music = MusicPlayer.new()
	add_child(music)
	announcer = Announcer.new()
	hud = Hud.new()
	add_child(hud)
	hud.reset_pressed.connect(func(): input.press("reset"))
	music.track_started.connect(func(t): hud.show_now_playing(t))

	var fx := Effects.new(self)
	cam = ChaseCamera.new()
	add_child(cam.camera)
	cam.camera.current = true
	mirror = Mirror.new(cam.camera, env, [TrackBuilder.land_mat("road"), TrackBuilder.land_mat("road_single"), TrackBuilder.land_mat("road_side")])
	add_child(mirror)
	roadside = Roadside.new(track, OS.has_feature("mobile") or OS.has_feature("web"))
	add_child(roadside)
	race = Race.new({
		"parent": self, "track": track, "events": events, "fx": fx, "hud": hud, "audio": audio, "music": music,
		"announcer": announcer, "cam": cam,
		"rumble": func(s, w, ms): input.rumble(s, w, ms),
		"key_label": func(a): return input.label(a),
	})
	race.screen_fx = ScreenFx.new(OS.has_feature("mobile") or OS.has_feature("web"))
	add_child(race.screen_fx)
	race.on_finished = _on_finished
	race.on_stage = _on_stage
	_on_stage(race.stage_index)

	touch = TouchControls.new()
	touch.input = input
	add_child(touch)
	menu = Menu.new()
	menu.input = input
	menu.stages = track.features.stages
	menu.actions = {
		"start_stage": func(i: int, campaign: bool) -> void:
			_campaign = {"total": 0.0} if campaign else {}
			menu.close()
			race.set_stage(i)
			race.start(),
		"next_stage": func() -> void:
			menu.close()
			race.set_stage(race.stage_index + 1)
			race.start(),
		"restart_race": func() -> void:
			menu.close()
			race.paused = false
			race.start(),
		"resume": func() -> void:
			menu.close()
			race.paused = false,
		"to_menu": func() -> void:
			race.paused = false
			race.to_menu()
			announcer.stop()
			music.play_title()
			menu.open("main"),
		"choose_car": func(id: String): race.set_player_car(id),
		"preview_car": func(id: String): _preview_id = id,
		"sound": func(): _toggle_sound(),
	}
	add_child(menu)
	music.play_title()
	await Tex.flush()
	_loading.queue_free()
	_ready_done = true
	menu.open("title")
	_parse_auto_args()


func _show_loading() -> void:
	_loading = CanvasLayer.new()
	_loading.layer = 10
	var bg := ColorRect.new()
	bg.color = Color("0b0d14")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := RichTextLabel.new()
	title.bbcode_enabled = true
	title.fit_content = true
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.add_theme_font_override("normal_font", load("res://assets/fonts/Bangers-Regular.ttf"))
	title.add_theme_font_size_override("normal_font_size", 64)
	title.text = "[color=#ff8a00]A35[/color] [color=#e8e8f0]RACER[/color]"
	box.add_child(title)
	var sub := Label.new()
	sub.text = "auto's worden getankt…"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", load("res://assets/fonts/RussoOne-Regular.ttf"))
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color("ffd400"))
	box.add_child(sub)
	_loading.add_child(box)
	add_child(_loading)


func _setup_world() -> void:
	env = Environment.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY # static: computed once per stage
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = 1.0
	env.fog_sky_affect = 0.0
	env.fog_depth_curve = 1.0
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.0
	env.glow_intensity = 0.7
	env.glow_bloom = 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 140.0
	sun.shadow_bias = 0.1
	sun.shadow_normal_bias = 2.0
	add_child(sun)
	mood = Mood.new(env, sun, sky_mat)
	mood.apply(4)
	# Soft fill from behind the camera so cars facing away from the low sun keep their colour.
	fill = DirectionalLight3D.new()
	fill.light_color = Color("9fb8ff")
	fill.light_energy = 0.45
	fill.shadow_enabled = false
	add_child(fill)
	# The mirror gets its own sun without shadows: nobody misses them in a puddle, and they cost half the frame.
	sun.layers = Mirror.SMALL_LAYER
	mirror_sun = sun.duplicate()
	mirror_sun.shadow_enabled = false
	mirror_sun.layers = Mirror.SUN_LAYER
	add_child(mirror_sun)

	var builder := TrackBuilder.new(track)
	add_child(builder.build())
	landmarks = Landmarks.new(track, builder)
	add_child(landmarks.root)


## Every stage has its own light.
func _on_stage(i: int) -> void:
	mood.apply(i)
	fill.light_energy = mood.current.fill
	mirror_sun.transform = sun.transform
	mirror_sun.light_color = sun.light_color
	mirror_sun.light_energy = sun.light_energy
	if mirror:
		mirror.use(mood.current.wet > 0.0)
		roadside.set_mood(mood.current)
	if race:
		race.wet = mood.current.wet


func _toggle_sound() -> void:
	audio.set_muted(not audio.muted)
	announcer.muted = audio.muted
	hud.message("GELUID UIT" if audio.muted else "GELUID AAN", "#ffffff", false, 0.8)


func _on_finished(r: Dictionary) -> void:
	var stage_id: int = track.features.stages[r.stage].id
	var unlocked := Progress.record_race(stage_id, r.position, r.qualified, r.takedowns, r.stats)
	var campaign := not _campaign.is_empty()
	if campaign and r.qualified:
		_campaign.total += r.time
	if _auto.has("play"):
		print("[auto] finished position=%d time=%.1f qualified=%s" % [r.position, r.time, r.qualified])
	menu.show_result(r, {"campaign": campaign, "campaignTotal": _campaign.get("total", 0.0), "unlocked": unlocked})
	if campaign and not r.qualified:
		_campaign = {} # failed: campaign over, the stage can be retried


## In the menus the camera slowly circles the car you're looking at on the grid.
func _showroom_camera() -> void:
	var v: Vehicle = race.player
	for r: Vehicle in race.racers:
		if r.spec.id == _preview_id:
			v = r
	race.showroom = v
	var c := cam.camera
	var a := _time * 0.25
	var r := 4.2 + v.half_l * 1.25
	c.look_at_from_position(Vector3(v.x + sin(a) * r, v.y + 1.7, v.z + cos(a) * r), Vector3(v.x, v.y + 0.7, v.z))
	c.fov = 50
	# Shift the picture so the car sits right of the menu panel (wide screens only).
	var vp := get_viewport().get_visible_rect().size
	c.h_offset = -r * 0.42 if vp.x / vp.y > 1.2 and not menu.compact else 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _ready_done and race.state in ["racing", "countdown"] and not race.paused and not _auto.has("play"):
		race.paused = true
		menu.open("pause")


func _input(e: InputEvent) -> void:
	input.handle_event(e)
	if e is InputEventKey and e.pressed and not e.echo and _ready_done and not menu.is_open:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _ready_done:
		return
	var real_dt := minf(0.1, delta)
	_time += real_dt
	_adapt_resolution(real_dt)
	input.vehicle_speed = race.player.speed
	var c := input.poll(real_dt)
	if c.mute:
		_toggle_sound()
	if menu.is_open:
		menu.set_gamepad(input.using_gamepad)
		menu.handle(c)
		music.set_muffled(menu.screen == "pause")
	elif c.pause and race.state in ["racing", "countdown"]:
		race.paused = true
		menu.open("pause")
	else:
		race.handle_input(c, real_dt)
	var in_menu := race.state == "menu"
	hud.set_visible_hud(not in_menu)
	touch.set_shown(not menu.is_open and not in_menu)

	# Fixed-step physics, scaled by slow-mo.
	var t0 := Time.get_ticks_usec()
	if not race.paused:
		_accumulator += real_dt * race.time_scale
		var steps := 0
		while _accumulator >= FIXED_DT and steps < 24:
			race.step(FIXED_DT)
			_accumulator -= FIXED_DT
			steps += 1
		if steps >= 24:
			_accumulator = 0.0

	var t1 := Time.get_ticks_usec()
	race.render(real_dt, _time)
	if _auto.has("shot"):
		_auto.phys_us = _auto.get("phys_us", 0) + t1 - t0
		_auto.render_us = _auto.get("render_us", 0) + Time.get_ticks_usec() - t1
	if in_menu and not look_override.is_valid():
		_showroom_camera()
	else:
		cam.camera.h_offset = 0.0
	if look_override.is_valid():
		look_override.call(cam.camera)
	landmarks.update(0.0 if race.paused else real_dt)

	# Fill light shines from behind the camera onto the player.
	var p := race.player
	var to_car := Vector3(p.x, p.y, p.z) - cam.camera.global_position
	if to_car.length() > 0.5:
		fill.global_transform = Transform3D(Basis.looking_at(to_car.normalized() + Vector3(0, -0.4, 0), Vector3.UP), Vector3.ZERO)
	roadside.update(0.0 if race.paused else real_dt * race.time_scale, p.s, cam.camera.global_position)
	mirror.update(track.height_at(track.project(cam.camera.global_position.x, cam.camera.global_position.z, roundi(p.s / track.spacing)).s))
	mood.lamps(track, p.s)
	mood.headlights(Vector3(p.x, p.y + 0.6, p.z), Vector3(sin(p.heading), 0, cos(p.heading)), not p.wrecked, p.speed)
	_auto_step(real_dt)


## Below ~52 fps for two seconds: render a step less sharp. Smooth again for a while: step back up.
## If stepping up made it slow again, wait longer before the next try.
func _adapt_resolution(real_dt: float) -> void:
	var vp := get_viewport()
	if race.state == "menu" or race.paused or _auto.has("shot"):
		_slow_t = 0.0
		_fast_t = 0.0
		return
	if _warmup > 0:
		_warmup -= real_dt # shaders compiling, models uploading
		return
	_dt_avg += (real_dt - _dt_avg) * 0.05
	if _dt_avg > 1.0 / 52:
		_slow_t += real_dt
		_fast_t = 0.0
	elif _dt_avg < 1.0 / 58 and vp.scaling_3d_scale < _scale_max:
		_fast_t += real_dt
		_slow_t = 0.0
	else:
		_slow_t = 0.0
		_fast_t = 0.0
	if _slow_t > 2 and mirror.step_down():
		_slow_t = 0.0
		_warmup = 0.5
	elif _slow_t > 2 and vp.scaling_3d_scale > 0.55:
		if _time - _last_drop < _up_wait + 4:
			_up_wait = minf(60.0, _up_wait * 2)
		vp.scaling_3d_scale = maxf(0.5, vp.scaling_3d_scale - 0.125)
		_last_drop = _time
		_slow_t = 0.0
		_warmup = 0.5
	elif _fast_t > _up_wait:
		vp.scaling_3d_scale = minf(_scale_max, vp.scaling_3d_scale + 0.125)
		_fast_t = 0.0
		_warmup = 0.5


# ------------------------------------------------------------------ automation (screenshots / smoke tests)

func _parse_auto_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autoshot="):
			_auto.shot = a.substr(11)
		elif a == "--autoplay":
			_auto.play = true
		elif a.begins_with("--wait="):
			_auto.wait = float(a.substr(7))
		elif a.begins_with("--stage="):
			_auto.stage = int(a.substr(8))
		elif a == "--showroom":
			# Screenshots: the showroom camera without a menu in front of it.
			menu.close()
			_auto.menu = "showroom"
		elif a.begins_with("--car="):
			_preview_id = a.substr(6)
		elif a.begins_with("--damage="):
			_auto.damage = float(a.substr(9))
		elif a.begins_with("--heat="):
			_auto.heat = float(a.substr(7))
		elif a.begins_with("--at="):
			_auto.at = float(a.substr(5))
		elif a.begins_with("--menu="):
			_auto.menu = a.substr(7)
		elif a == "--autopilot":
			race.autopilot = true
	if _auto.has("shot"):
		_auto.t = 0.0
		_auto.wait = _auto.get("wait", 6.0)
		_auto.frames = 0
		_auto.steps_ms = 0.0
		race.profile = true
	if _auto.has("play"):
		menu.close()
		race.autopilot = true
		race.set_stage(_auto.get("stage", 4))
		if _auto.has("at"):
			# Screenshots: put the grid somewhere along the route.
			track.features.startS = _auto.at
		race.start()
	elif _auto.has("menu") and _auto.menu != "showroom":
		menu.open(_auto.menu)


func _auto_step(dt: float) -> void:
	if not _auto.has("shot"):
		return
	_auto.t += dt
	_auto.frames += 1
	if _auto.has("heat") and race.state == "racing":
		# Screenshots: start with a wanted level and a full nitro tank.
		race.police.add_heat(_auto.heat)
		race.player.nitro = 1.0
		race.player.input.nitro = true
		_auto.erase("heat")
	if _auto.has("damage") and ((race.state == "racing" and race.race_time > 1.5) or (_auto.has("menu") and _auto.t > 0.5)):
		# Screenshots: batter every racer so the damage model shows.
		for v: Vehicle in race.racers:
			for k in 6:
				var zn: String = Vehicle.ZONES[k % 4]
				var lx: float = [0.0, 0.0, -0.8, 0.8][k % 4]
				var lz: float = [1.8, -1.8, 0.4, -0.4][k % 4]
				v.add_damage(zn, _auto.damage / 6.0, lx, lz, null, race.race_time, events)
		_auto.erase("damage")
	if _auto.t >= _auto.wait:
		if DisplayServer.get_name() != "headless":
			get_viewport().get_texture().get_image().save_png(_auto.shot)
		if race.profile:
			var n: float = race.prof.get("steps", 1)
			print("[auto] per step (µs): ai %.0f, traffic %.0f, vehicles %.0f, collisions %.0f, rest %.0f" % [
				race.prof.get("ai", 0) / n, race.prof.get("traffic", 0) / n, race.prof.get("vehicles", 0) / n,
				race.prof.get("collisions", 0) / n, race.prof.get("rest", 0) / n])
		print("[auto] per frame: physics %.2f ms, visuals %.2f ms (sim %.1f s)" % [_auto.get("phys_us", 0) / 1000.0 / _auto.frames,
			_auto.get("render_us", 0) / 1000.0 / _auto.frames, race.race_time])
		var p := race.player
		print("[auto] draw calls %d, triangles %dk" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
		print("[auto] stats %s" % str(race.stats))
		print("[auto] screenshot %s  t=%.1fs frames=%d state=%s pos=%d/8 s=%.0f speed=%d km/u dmg=%d stars=%d timeLeft=%.0f" % [
			_auto.shot, _auto.t, _auto.frames, race.state, race.ranking().find(p) + 1, p.s - track.features.startS,
			roundi(p.speed * 3.6), roundi(p.wreck_level), race.police.stars, race.time_left])
		get_tree().quit()
