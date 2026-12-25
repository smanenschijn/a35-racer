class_name Props
## Procedural scenery models, built once and instanced all along the route: trees of the Twente and
## Salland landscape (oak, birch, poplar, Scots pine, spruce, pollard willow), Twentse farmhouses with a
## half-hipped roof, black barns, terraced and detached houses, business-park halls, and the farmland
## bits (Holstein cows, wrapped bales, maize). Trees carry their colours in the vertices (foliage shader);
## buildings live in buildings.gd.

static var _cache := {}
static var _foliage: ShaderMaterial
static var _noise: FastNoiseLite


static func foliage_material() -> ShaderMaterial:
	if _foliage == null:
		_foliage = ShaderMaterial.new()
		_foliage.shader = load("res://shaders/foliage.gdshader")
		_foliage.set_shader_parameter("leaf_tex", load("res://assets/textures/leaves.png"))
	return _foliage


static func _n3(p: Vector3) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.frequency = 0.9
	return _noise.get_noise_3dv(p)


# ------------------------------------------------------------------ geometry helpers

## Unit icosphere, subdivided once (42 vertices, 80 triangles), as [verts, tris].
static func _icosphere(subdiv: int) -> Array:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v: Array = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	for i in v.size():
		v[i] = (v[i] as Vector3).normalized()
	var f: Array = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
		[10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11],
		[6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for k in subdiv:
		var mids := {}
		var nf := []
		var mid := func(a: int, b: int) -> int:
			var key := Vector2i(mini(a, b), maxi(a, b))
			if mids.has(key):
				return mids[key]
			v.append(((v[a] as Vector3) + (v[b] as Vector3)).normalized())
			mids[key] = v.size() - 1
			return v.size() - 1
		for tri in f:
			var a: int = mid.call(tri[0], tri[1])
			var b: int = mid.call(tri[1], tri[2])
			var c: int = mid.call(tri[2], tri[0])
			nf.append_array([[tri[0], a, c], [tri[1], b, a], [tri[2], c, b], [a, b, c]])
		f = nf
	return [v, f]


## One leafy cluster: a small dark lumpy core with cards full of leaves standing out of it on all sides (cell 0..3 of
## leaves.png: broad leaves, birch, needles, willow). Normals point away from the crown centre, so the whole crown shades
## as one soft shape; darker towards the inside and the bottom.
static func _blob(st: SurfaceTool, c: Vector3, r: Vector3, crown: Vector3, crown_r: float, top: Color, bottom: Color, sway: float, seed_v: float, cell := 0, cards := 13) -> void:
	var shade := func(p: Vector3, own: Vector3, k: float) -> void:
		var out := p - crown
		var hgt := clampf((p.y - (crown.y - crown_r)) / (2.0 * crown_r), 0.0, 1.0)
		var inner := clampf(out.length() / crown_r, 0.0, 1.0)
		var col := bottom.lerp(top, hgt) * (0.5 + 0.5 * inner) * k
		col.a = sway * clampf(p.y / (crown.y + crown_r), 0.2, 1.0)
		st.set_color(col)
		st.set_normal((out.normalized() * 0.7 + own * 0.3).normalized())
	var ico := _icosphere(0 if cards > 0 else 1)
	var verts: Array = ico[0]
	var pts := []
	for p: Vector3 in verts:
		var lump := 1.0 + 0.28 * _n3(p * 2.2 + Vector3(seed_v, seed_v * 1.7, -seed_v))
		pts.append(c + p * r * lump * (0.74 if cards > 0 else 1.0))
	for tri in ico[1]:
		for k in [0, 2, 1]:
			shade.call(pts[tri[k]], verts[tri[k]], 0.72 if cards > 0 else 1.0)
			st.set_uv(Vector2(-1, -1))
			st.add_vertex(pts[tri[k]])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_v)
	var corner := Vector2(cell % 2, cell / 2) * 0.5
	for i in cards:
		# Spread evenly over the ball (golden angle), leaning outwards, each turned at random.
		var y := 1.0 - 2.0 * (i + 0.5) / cards
		var ring := sqrt(1.0 - y * y)
		var dir := Vector3(cos(i * 2.39996 + seed_v) * ring, y, sin(i * 2.39996 + seed_v) * ring)
		var at := c + dir * r * rng.randf_range(0.55, 0.9)
		var face := (dir + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.5, 0.5), rng.randf_range(-0.8, 0.8))).normalized()
		var side := face.cross(Vector3.UP if absf(face.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(face).normalized()
		var turn := rng.randf_range(-0.6, 0.6) if cell >= 2 else rng.randf() * TAU
		var u := side * cos(turn) + up * sin(turn)
		var w := up * cos(turn) - side * sin(turn)
		var half := (r.x + r.y + r.z) / 3.0 * rng.randf_range(0.62, 0.86)
		var tone := rng.randf_range(0.85, 1.2)
		for q in [[-1, 1, 0, 0], [1, 1, 1, 0], [1, -1, 1, 1], [-1, 1, 0, 0], [1, -1, 1, 1], [-1, -1, 0, 1]]:
			var p: Vector3 = at + (u * q[0] + w * q[1]) * half
			shade.call(p, dir, tone)
			st.set_uv(corner + Vector2(0.004 + q[2] * 0.492, 0.004 + q[3] * 0.492))
			st.add_vertex(p)


## Tapered cylinder from a to b (trunks and branches).
static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, col: Color, sides := 6, col_b := Color(-1, 0, 0)) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var up := side.cross(axis)
	var cb := col if col_b.r < 0 else col_b
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := side * cos(a0) + up * sin(a0)
		var d1 := side * cos(a1) + up * sin(a1)
		var quad := [[a + d0 * r0, d0, col], [b + d0 * r1, d0, cb], [b + d1 * r1, d1, cb], [a + d1 * r0, d1, col]]
		for k in [0, 1, 2, 0, 2, 3]:
			var c: Color = quad[k][2]
			c.a = 0.0
			st.set_color(c)
			st.set_normal(quad[k][1])
			st.set_uv(Vector2(-1, -1))
			st.add_vertex(quad[k][0])


static func _finish(st: SurfaceTool) -> ArrayMesh:
	st.index()
	return st.commit()


# ------------------------------------------------------------------ trees

const TREE_KINDS := ["eik", "berk", "populier", "den", "spar", "wilg"]


## A tree model (local origin at the foot of the trunk). Variant 0..2 changes the shape a little.
static func tree(kind: String, variant := 0) -> ArrayMesh:
	var key := "tree|%s|%d" % [kind, variant]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color("4a3a2c")
	match kind:
		"eik":
			# Oak: short, stout trunk, a broad irregular crown of many clusters.
			var crown := Vector3(0, 7.0, 0)
			_limb(st, Vector3.ZERO, Vector3(0, 4.2, 0), 0.42, 0.3, bark)
			for k in 4:
				var a := rng.randf() * TAU
				_limb(st, Vector3(0, 3.6, 0), crown + Vector3(cos(a) * 2.4, rng.randf_range(-0.5, 1.2), sin(a) * 2.4), 0.22, 0.08, bark)
			for k in 9:
				var a := rng.randf() * TAU
				var rr := rng.randf_range(0.5, 3.4)
				var c := crown + Vector3(cos(a) * rr, rng.randf_range(-1.2, 1.8), sin(a) * rr)
				_blob(st, c, Vector3.ONE * rng.randf_range(1.7, 2.5), crown, 4.6, Color("5b7a2a"), Color("24390f"), 1.0, rng.randf() * 10, 0, 14)
		"berk":
			# Birch: slender white trunk with black marks, light airy crown.
			var crown := Vector3(0, 8.5, 0)
			for k in 7:
				var y0 := k * 1.3
				var col := Color("e8e6dd") if k % 3 != 1 else Color("2a2a28")
				_limb(st, Vector3(0, y0, 0), Vector3(0, y0 + 1.3, 0), 0.2 - k * 0.015, 0.2 - (k + 1) * 0.015, col)
			for k in 7:
				var a := rng.randf() * TAU
				var c := crown + Vector3(cos(a) * rng.randf_range(0.3, 1.7), rng.randf_range(-2.5, 2.6), sin(a) * rng.randf_range(0.3, 1.7))
				_blob(st, c, Vector3(1.3, 1.8, 1.3) * rng.randf_range(0.8, 1.15), crown, 3.6, Color("8a9c38"), Color("3f5a1c"), 1.0, rng.randf() * 10, 1, 12)
		"populier":
			# Poplar: tall and columnar, in rows along farm lanes.
			var crown := Vector3(0, 12.0, 0)
			_limb(st, Vector3.ZERO, Vector3(0, 6, 0), 0.35, 0.22, Color("6b6658"))
			for k in 8:
				var c := Vector3(rng.randf_range(-0.5, 0.5), 5.5 + k * 1.7, rng.randf_range(-0.5, 0.5))
				var r := 1.9 * (1.0 - absf(k - 3.5) / 6.0)
				_blob(st, c, Vector3(r, 1.6, r), crown, 7.5, Color("6c8a30"), Color("2a4414"), 1.0, rng.randf() * 10, 1, 12)
		"den":
			# Scots pine (Sallandse Heuvelrug): tall bare red-brown trunk, flat dark clusters on top.
			var crown := Vector3(0, 12.5, 0)
			_limb(st, Vector3.ZERO, Vector3(0.3, 11.5, 0), 0.32, 0.16, Color("8a5236"), 6, Color("b86b3e"))
			for k in 5:
				var a := rng.randf() * TAU
				var c := crown + Vector3(cos(a) * rng.randf_range(0.5, 2.6), rng.randf_range(-1.2, 1.0), sin(a) * rng.randf_range(0.5, 2.6))
				_limb(st, Vector3(0.2, 10.5, 0), c, 0.1, 0.05, Color("7a4a32"))
				_blob(st, c, Vector3(1.9, 0.95, 1.9) * rng.randf_range(0.8, 1.2), crown, 3.4, Color("4a6a34"), Color("1f361a"), 0.6, rng.randf() * 10, 2, 13)
		"spar":
			# Spruce: stacked dark cones.
			_limb(st, Vector3.ZERO, Vector3(0, 2.5, 0), 0.25, 0.2, bark)
			var tiers := 6
			for k in tiers:
				var y := 2.0 + k * 1.9
				var r := 3.0 * (1.0 - float(k) / tiers) + 0.5
				var col_top := Color("2f4a26")
				var col_bot := Color("16281a")
				var seg := 9
				for i in seg:
					var a0 := TAU * i / seg
					var a1 := TAU * (i + 1) / seg
					var p0 := Vector3(cos(a0) * r, y, sin(a0) * r)
					var p1 := Vector3(cos(a1) * r, y, sin(a1) * r)
					var tip := Vector3(0, y + 3.2, 0)
					for e in [[p0, col_bot], [tip, col_top], [p1, col_bot]]:
						var p: Vector3 = e[0]
						var c: Color = e[1]
						c.a = clampf(p.y / 14.0, 0.0, 1.0) * 0.5
						st.set_color(c)
						st.set_normal((Vector3(p.x, 0.6 * r, p.z)).normalized())
						st.set_uv(Vector2(-1, -1))
						st.add_vertex(p)
				for i in 9:       # branches hanging over the edge of each tier
					var a := TAU * (i + 0.5 * (k % 2)) / 9.0
					var dir := Vector3(cos(a), 0, sin(a))
					var side := Vector3(-dir.z, 0, dir.x)
					var hang := dir * 0.75 + Vector3.DOWN * 0.45
					var at := Vector3(0, y + 1.5, 0) + dir * r * 0.4
					var ln := r * 0.75 + 0.45
					for q in [[-1, 0, 0, 0], [1, 0, 1, 0], [1, 1, 1, 1], [-1, 0, 0, 0], [1, 1, 1, 1], [-1, 1, 0, 1]]:
						var p: Vector3 = at + side * q[0] * (0.5 + r * 0.32) + hang * q[1] * ln
						var c := col_bot.lerp(col_top, 0.35 + 0.65 * q[1]) * 1.15
						c.a = clampf(p.y / 14.0, 0.0, 1.0) * 0.5
						st.set_color(c)
						st.set_normal((dir + Vector3.UP * 0.5).normalized())
						st.set_uv(Vector2(0.004 + q[2] * 0.492, 0.504 + q[3] * 0.492))
						st.add_vertex(p)
		"wilg":
			# Pollard willow along ditches: a fat gnarled stump with a ball of thin shoots.
			var crown := Vector3(0, 3.8, 0)
			_limb(st, Vector3.ZERO, Vector3(0.15, 2.6, 0), 0.5, 0.42, Color("5b5143"), 7)
			for k in 5:
				var c := crown + Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(-0.4, 1.0), rng.randf_range(-1.2, 1.2))
				_blob(st, c, Vector3(1.3, 1.5, 1.3) * rng.randf_range(0.8, 1.2), crown, 2.4, Color("8d9f6c"), Color("475433"), 1.0, rng.randf() * 10, 3, 14)
	var mesh := _finish(st)
	_cache[key] = mesh
	return mesh


# ------------------------------------------------------------------ farmland

## Holstein cow (black and white, or the odd red one), ~2.4 m long, facing +z. Vertex colours.
static func cow(variant: int) -> ArrayMesh:
	var key := "cow|%d" % variant
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + variant
	var dark := Color("161616") if variant != 2 else Color("6b2f1c")
	var light := Color("eeeae2")
	var patch := func(p: Vector3) -> Color:
		var n := _n3(p * 1.6 + Vector3(variant * 7.0, 0, 0))
		return dark if n > (0.05 if variant == 1 else 0.25) else light
	var box := func(c: Vector3, s: Vector3, colf) -> void:
		var bx := BoxMesh.new()
		bx.size = s
		bx.subdivide_width = 2
		bx.subdivide_depth = 3
		bx.subdivide_height = 1
		var arr := bx.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ids: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in ids:
			var p: Vector3 = vs[i] + c
			var col: Color = colf.call(p) if colf is Callable else colf
			col.a = 0.0
			st.set_color(col)
			st.set_normal(ns[i])
			st.add_vertex(p)
	box.call(Vector3(0, 1.05, 0), Vector3(0.75, 0.75, 1.75), patch)
	box.call(Vector3(0, 1.25, 1.05), Vector3(0.4, 0.45, 0.6), patch)
	box.call(Vector3(0, 1.08, 1.38), Vector3(0.3, 0.25, 0.12), Color("d8a8a0"))
	for lx in [-0.25, 0.25]:
		for lz in [-0.65, 0.65]:
			box.call(Vector3(lx, 0.36, lz), Vector3(0.16, 0.72, 0.16), patch)
	box.call(Vector3(0, 0.72, -0.4), Vector3(0.3, 0.12, 0.3), Color("e6b0a8"))
	var mesh := _finish(st)
	_cache[key] = mesh
	return mesh


## Wrapped silage bale ("boerenkaviaar"): white, sometimes black or green. Lies on its side.
static func bale(hex: String) -> ArrayMesh:
	var key := "bale|" + hex
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col := Color(hex)
	_limb(st, Vector3(-0.6, 0.62, 0), Vector3(0.6, 0.62, 0), 0.62, 0.62, col, 12)
	# Flat round ends.
	for s in [-1.0, 1.0]:
		for i in 12:
			var a0 := TAU * i / 12
			var a1 := TAU * (i + 1) / 12
			var c0 := Vector3(s * 0.6, 0.62, 0)
			var p0 := c0 + Vector3(0, cos(a0), sin(a0)) * 0.62
			var p1 := c0 + Vector3(0, cos(a1), sin(a1)) * 0.62
			var tri := [c0, p0, p1] if s > 0 else [c0, p1, p0]
			for p in tri:
				var cc := col.darkened(0.08)
				cc.a = 0.0
				st.set_color(cc)
				st.set_normal(Vector3(s, 0, 0))
				st.add_vertex(p)
	var mesh := _finish(st)
	_cache[key] = mesh
	return mesh
