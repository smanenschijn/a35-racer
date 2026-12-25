extends Node
## Screenshots from fixed viewpoints in one run, to compare light, materials and models without playing.
## Run: godot --path godot --fixed-fps 30 res://tests/look_view.tscn -- --out=/tmp/look --shots="NAME:MODE,...;NAME:MODE,..."
##   chase,STAGE,DS[,nitro|brake|drift|heat|bullet]      behind the player, DS metres past the start, rivals ahead
##   cam,STAGE,S,D,H,S2,D2,H2                 free camera: from (S, D, H) looking at (S2, D2, H2), S from the start line
##   car,STAGE,DS,ID,YAW,DIST[,DAMAGE]        one car on the road (id from Config.CARS), camera at YAW degrees
##   prop,STAGE,FUNC,ARG,YAW,DIST[,HEIGHT]    one building from buildings.gd in a field, e.g. prop,4,house,2,25,28
## --hud keeps the HUD, --touch adds the touch controls. STAGE is 0-based.

var main: Node
var out := "/tmp/look"
var shots := "chase0:chase,0,900;chase4:chase,4,1500"
var hud := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--shots="):
			shots = a.substr(8)
		elif a == "--hud":
			hud = true
	seed(35)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while not main._ready_done:
		await get_tree().process_frame
	main._auto["play"] = true # don't pause when the window loses focus
	main.menu.close()
	if not hud:
		main.hud.offset = Vector2(99999, 0) # the game itself sets its visibility every frame
	for shot in shots.split(";", false):
		var p := shot.split(":")
		await _shoot(p[0], p[1].split(","))
	get_tree().quit()


func _shoot(shot_name: String, a: PackedStringArray) -> void:
	var race: Race = main.race
	var stage := int(a[1])
	seed(35)
	race.set_stage(stage)
	race.start()
	race.state = "racing"
	race._hud.set_help_visible(false)
	for v: Vehicle in race.racers:
		v.frozen = false
	main.look_override = Callable()
	race.auto_override = Callable()
	var start: float = main.track.features.startS
	var frames := 8
	match a[0]:
		"chase":
			race.autopilot = true
			var s := start + float(a[2])
			race._prev_player_s = s
			race.player.place(main.track, s, Config.LANE_CENTERS[1], 52.0)
			var k := 0
			for v: Vehicle in race.racers:
				if v != race.player:
					v.place(main.track, s + [9.0, 16.0, 30.0, 40.0, 58.0, 80.0, 110.0][k], Config.LANE_CENTERS[[0, 1, 0, 1, 1, 0, 1][k]], 52.0)
					k += 1
			race.traffic.reset(s, main.track.features.finishS)
			race._cam.snap()
			var extra := a[3] if a.size() > 3 else ""
			if extra == "heat":
				race.police.add_heat(3)
				frames = 60
			if extra == "nitro" or extra == "heat":
				race.player.nitro = 1.0
				frames = maxi(frames, 40)
			if extra == "bullet":
				frames = 16
			if extra == "brake" or extra == "drift":
				frames = 40
			race.auto_override = func(p: Vehicle) -> void:
				if extra == "nitro" or extra == "heat":
					p.nitro = 1.0
					p.input.nitro = true
				elif extra == "brake":
					p.input.brake = 1.0
				elif extra == "drift":
					p.input.steer = 1.0
					p.input.handbrake = true
			for i in frames:
				if extra == "bullet" and i == 4:
					race._set_bullet(true)
				await get_tree().process_frame
		"cam":
			race.autopilot = true
			var from: Vector3 = main.track.point_at(start + float(a[2]), float(a[3]), float(a[4]))
			var to: Vector3 = main.track.point_at(start + float(a[5]), float(a[6]), float(a[7]))
			race.player.place(main.track, start + float(a[5]), Config.LANE_CENTERS[1], 0.0)
			race.traffic.reset(start + float(a[5]), main.track.features.finishS)
			main.look_override = func(c: Camera3D) -> void:
				c.fov = 60
				c.look_at_from_position(from, to)
			await _wait(frames)
		"prop":
			# prop,STAGE,FUNC,ARG,YAW,DIST[,HEIGHT]: one building from buildings.gd on its own in the field beside the road.
			var made = Callable(Buildings, a[2]).callv([] if a[3] == "" else [str_to_var(a[3])])
			var mi := MeshInstance3D.new()
			mi.mesh = made
			var at: Vector3 = main.track.point_at(start + 4300.0, 900.0)
			at.y = 0.0
			mi.position = at
			main.add_child(mi)
			var size: Vector3 = made.get_aabb().size
			var ya := deg_to_rad(float(a[4]))
			var far := float(a[5])
			var mid := at + Vector3(0, size.y * 0.42, 0)
			race.player.place(main.track, start + 4300.0, Config.LANE_CENTERS[1], 0.0)
			mi.rotation.y = -deg_to_rad(30.0)
			main.look_override = func(c: Camera3D) -> void:
				c.fov = 45
				c.look_at_from_position(mid + Vector3(sin(ya) * far, float(a[6]) if a.size() > 6 else far * 0.12, cos(ya) * far), mid)
			await _wait(8)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot_name])
			mi.queue_free()
			print("[look] ", shot_name)
			return
		"car":
			var v: Vehicle = race.player
			for r: Vehicle in race.racers:
				if r.spec.id == a[3]:
					v = r
			for q: Vehicle in race.vehicles:
				if q != v and a[3] in [q.spec.get("model", ""), q.spec.get("kind", "")]:
					v = q
			race.state = "menu"
			race.showroom = v
			for q: Vehicle in race.vehicles:
				if q != v:
					q.active = q.is_racer
			v.active = true
			v.place(main.track, start + float(a[2]), Config.LANE_CENTERS[1], 0.0)
			if a.size() > 6:
				for k in 6:
					v.add_damage(Vehicle.ZONES[k % 4], float(a[6]) / 6.0, [0.0, 0.0, -0.8, 0.8][k % 4], [1.8, -1.8, 0.4, -0.4][k % 4], null, race.race_time, main.events)
				frames = 20
			var yaw: float = v.heading + deg_to_rad(float(a[4]))
			var dist := float(a[5])
			main.look_override = func(c: Camera3D) -> void:
				c.fov = 40
				c.h_offset = 0.0
				c.look_at_from_position(Vector3(v.x + sin(yaw) * dist, v.y + 0.35 + dist * 0.16, v.z + cos(yaw) * dist), Vector3(v.x, v.y + 0.6, v.z))
			await _wait(frames)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot_name])
	print("[look] ", shot_name)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
