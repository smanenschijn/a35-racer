class_name Roadside
extends Node3D
## What grows and hangs along the road, only around the player: tufts of grass, reeds and flowers on the verges, mist over
## the meadows, halos round the lamps, sun shafts, a V of geese. Instances live in windows that roll along with the player:
## slot k always stands at the same place on the route, so nothing jumps, and 31 km of road costs no more than 150 m.

## One rolling window: `per` slots per `step` metres, from `behind` to `ahead` of the player.
class Rolling:
	var mm := MultiMesh.new()
	var node := MultiMeshInstance3D.new()
	var step := 1.0
	var behind := 0.0
	var count := 0
	var per := 1
	var place: Callable
	var first := -999999

	func _init(mesh: Mesh, mat: Material, p_step: float, p_per: int, p_behind: float, ahead: float, fn: Callable) -> void:
		step = p_step
		per = p_per
		behind = p_behind
		count = ceili((ahead + behind) / step)
		place = fn
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = count * per
		node.multimesh = mm
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.layers = Mirror.SMALL_LAYER
		node.custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))

	func update(s: float) -> void:
		var f := floori((s - behind) / step)
		if f == first:
			return
		var from := f
		var to := f + count
		if absi(f - first) < count: # only what came into view
			if f > first:
				from = first + count
			else:
				to = first
		first = f
		for k in range(from, to):
			for j in per:
				var i := posmod(k, count) * per + j
				var r: Array = place.call(k * step, k * per + j)
				mm.set_instance_transform(i, r[0])
				mm.set_instance_custom_data(i, r[1])


const NOWHERE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -500, 0))

var track: Track
var _windows: Array = []
var _air: ShaderMaterial
var _geese: MultiMeshInstance3D
var _geese_t := 0.0
var _fr := Track.Frame.new()
var _rng := RandomNumberGenerator.new()


func _init(t: Track, light: bool) -> void:
	track = t
	name = "Roadside"
	var tuft_mat := ShaderMaterial.new()
	tuft_mat.shader = load("res://shaders/tuft.gdshader")
	tuft_mat.set_shader_parameter("tuft_tex", load("res://assets/textures/verge.png"))
	_window(_cross(), tuft_mat, 1.0, 6 if light else 13, 6.0, 110.0 if light else 125.0, _tuft)
	_air = ShaderMaterial.new()
	_air.shader = load("res://shaders/air.gdshader")
	var quad := QuadMesh.new()
	_window(quad, _air, 55.0, 2, 60.0, 440.0, _halo)
	_window(quad, _air, 45.0, 1 if light else 2, 0.0, 780.0, _mist)
	if not light:
		_window(quad, _air, 14.0, 1, 0.0, 200.0, _shaft)
	_make_geese()


func _window(mesh: Mesh, mat: Material, step: float, per: int, behind: float, ahead: float, fn: Callable) -> void:
	var w := Rolling.new(mesh, mat, step, per, behind, ahead, fn)
	_windows.append(w)
	add_child(w.node)


func set_mood(m: Dictionary) -> void:
	_air.set_shader_parameter("mist", (m.fog as Color).lerp(Color.WHITE, 0.12))
	_air.set_shader_parameter("mist_amount", m.mist)
	_air.set_shader_parameter("shafts", m.shafts)


func update(dt: float, s: float, eye: Vector3) -> void:
	for w: Rolling in _windows:
		w.update(s)
	# The geese cross the sky ahead of you, again and again.
	_geese_t -= dt
	if _geese_t <= 0.0:
		_geese_t = 55.0
		var fr := track.frame(clampf(s + 380.0, 0.0, track.length), _fr)
		var side := 1.0 if randf() < 0.5 else -1.0
		var dir := (Vector3(fr.rx, 0, fr.rz) * side + Vector3(fr.fx, 0, fr.fz) * 0.9).normalized()
		_geese.global_transform = Transform3D(Basis.looking_at(-dir), Vector3(fr.x, 62.0 + randf() * 20.0, fr.z) - dir * 330.0)
		_geese.visible = true
	_geese.position += _geese.basis.z * 17.0 * dt
	if _geese.position.distance_to(eye) > 1500.0:
		_geese.visible = false


# ------------------------------------------------------------------ what stands in a slot

func _cross() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in [0.0, PI * 0.5]:
		var x := Vector3(cos(a), 0, sin(a)) * 0.5
		for q in [[-1, 1, 0, 0], [1, 1, 1, 0], [1, 0, 1, 1], [-1, 1, 0, 0], [1, 0, 1, 1], [-1, 0, 0, 1]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(q[2], q[3]))
			st.add_vertex(x * q[0] + Vector3(0, q[1], 0))
	return st.commit()


func _tuft(s: float, k: int) -> Array:
	var none := [NOWHERE, Color(0, 0, 0, 0)]
	if s < 1.0 or s > track.length - 1.0 or track.in_tunnel(s, 6.0):
		return none
	_rng.seed = k * 7919 + 13
	var at := s + _rng.randf()
	var h := track.height_at(at)
	var single := track.is_single(at)
	var r := _rng.randf()
	var side := 1.0 if _rng.randf() < 0.6 else -1.0
	var d := 0.0
	var y := h - 0.07
	var size := _rng.randf_range(0.28, 0.6)
	var cell := 0
	if not track.rail_drawn(at, side) or not track.rail_drawn(at + 5.0, side) or not track.rail_drawn(at - 5.0, side):
		return none # junctions and slip roads
	var edge := Config.VERGE_OUT if side > 0 else -(Config.LEFT_EDGE_SINGLE if single else Config.LEFT_EDGE_DUAL)
	if side < 0 and not single and r < 0.5:
		d = -_rng.randf_range(Config.PAVED + 0.25, -Config.OPP_IN - 0.2) # the median
		size *= 0.8
	elif r < 0.5:
		d = side * (_rng.randf_range(Config.PAVED + 0.25, edge) if side > 0 or single else _rng.randf_range(-Config.OPP_OUT + 0.3, edge))
		cell = 1 if _rng.randf() < 0.25 else (3 if _rng.randf() < 0.22 else 0)
	else:
		# Down the slope, reeds along the ditch, the edge of the meadow behind it.
		var foot := 2.5 + h * 1.8
		if h > 1.6 and r < 0.72:
			var f := _rng.randf()
			d = side * (edge + f * foot)
			y = (h - 0.06) * (1.0 - f) - 0.05
			cell = 1 if _rng.randf() < 0.45 else (3 if _rng.randf() < 0.35 else 0)
			size *= 1.3
		elif r < 0.86:
			d = side * (edge + foot + (_rng.randf_range(0.3, 1.0) if _rng.randf() < 0.5 else _rng.randf_range(3.1, 3.8)))
			y = -0.03
			cell = 2 if sin(at * 0.05) + _rng.randf() > 0.5 else 1
			size = _rng.randf_range(0.8, 1.7) if cell == 2 else size * 1.4
		else:
			d = side * (edge + foot + 4.0 + _rng.randf() * 14.0)
			y = -0.03
			cell = 3 if _rng.randf() < 0.3 else (1 if _rng.randf() < 0.3 else 0)
		for b: Dictionary in track.features.bridges:
			if absf(at - (b.s0 + b.s1) * 0.5) < maxf(26.0, (b.s1 - b.s0) * 0.5 + 6.0):
				return none
	var p := track.point_at(at, d)
	p.y = y
	var wide := size * _rng.randf_range(1.3, 2.1)
	var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(wide, size, wide))
	return [Transform3D(b, p), Color(cell, _rng.randf(), 0, 0)]


func _halo(s: float, k: int) -> Array:
	var at := s + 20.0
	if at > track.length or at < 0.0 or track.is_single(at) or track.in_tunnel(at, 15):
		return [NOWHERE, Color(1, 0, 0, 0)]
	var p := track.point_at(at, Config.MEDIAN_C + (2.5 if posmod(k, 2) == 0 else -2.5), 10.7)
	return [Transform3D(Basis(), p), Color(1, 0, 7.0, 0)]


func _mist(s: float, k: int) -> Array:
	_rng.seed = k * 104729 + 5
	if s < 0.0 or s > track.length or _rng.randf() < 0.25:
		return [NOWHERE, Color(0, 0, 0, 0)]
	var side := 1.0 if posmod(k, 2) == 0 else -1.0
	var p := track.point_at(s, side * (70.0 + _rng.randf() * 190.0) - (12.0 if side < 0 else 0.0))
	p.y = -0.4
	return [Transform3D(Basis(), p), Color(0, _rng.randf(), 110.0 + _rng.randf() * 130.0, 5.0 + _rng.randf() * 8.0)]


func _shaft(s: float, k: int) -> Array:
	_rng.seed = k * 15485863 + 11
	if s < 0.0 or s > track.length or _rng.randf() < 0.45 or track.in_tunnel(s, 30):
		return [NOWHERE, Color(2, 0, 0, 0)]
	var p := track.point_at(s, Config.VERGE_OUT + 6.0 + _rng.randf() * 26.0)
	p.y = 0.0
	return [Transform3D(Basis(), p), Color(2, _rng.randf(), 2.5 + _rng.randf() * 5.0, 26.0 + _rng.randf() * 18.0)]


func _make_geese() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		for p in [a, b, c]:
			st.add_vertex(p)
	# Body with a long neck (+Z is forward), and a wing to each side.
	tri.call(Vector3(-0.14, 0, -0.6), Vector3(0.14, 0, -0.6), Vector3(0, 0, 1.1))
	tri.call(Vector3(0, -0.13, -0.3), Vector3(0, 0.1, -0.4), Vector3(0, 0, 1.1))
	for x in [-1.0, 1.0]:
		tri.call(Vector3(x * 0.1, 0, 0.3), Vector3(x * 0.1, 0, -0.35), Vector3(x * 0.8, 0, 0.1))
		tri.call(Vector3(x * 0.8, 0, 0.12), Vector3(x * 0.7, 0, -0.25), Vector3(x * 1.5, 0, -0.25))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/bird.gdshader")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = 17
	for i in 17:
		var row := (i + 1) / 2
		var x := row * 3.1 * (1.0 if i % 2 == 0 else -1.0)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 1.5), Vector3(x, sin(i * 1.7) * 0.5, -row * 2.9 + cos(i * 2.3) * 0.5)))
		mm.set_instance_custom_data(i, Color(fmod(row * 0.13 + i * 0.05, 1.0), 0, 0, 0))
	_geese = MultiMeshInstance3D.new()
	_geese.multimesh = mm
	_geese.material_override = mat
	_geese.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_geese.visible = false
	add_child(_geese)
