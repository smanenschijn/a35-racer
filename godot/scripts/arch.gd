class_name Arch
extends RefCounted
## Puts buildings together from walls, windows, roofs and boxes into one mesh with one material
## (shaders/building.gdshader), so a whole house is a single draw call. Colours are sRGB hex strings.
## Everything is placed through `xf`; side() turns it so that you draw a facade in its own plane, front = +z.

enum {PLAIN, BRICK, TILES, THATCH, PLANKS, METAL, WINDOW, FLATS, OFFICE, GREEN, GLOW, SOLAR, GLAZING, PAVING, LAWN, STEEL, PANE}

static var _material: ShaderMaterial
static var _linear := {}

var xf := Transform3D()
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _col := PackedColorArray()


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://shaders/building.gdshader")
	return _material


static func _lin(hex: String) -> Color:
	if not _linear.has(hex):
		_linear[hex] = Color(hex).srgb_to_linear()
	return _linear[hex]


func commit() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_TEX_UV2] = _uv2
	arr[Mesh.ARRAY_COLOR] = _col
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, material())
	return mesh


## Work in the plane of a facade: turned `yaw` from the front, `out` metres from the middle, moved `along` it.
func side(yaw: float, out: float, along := 0.0, base := Transform3D()) -> Arch:
	xf = base * Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO) * Transform3D(Basis(), Vector3(along, 0, out))
	return self


func at(x: float, y: float, z: float, yaw := 0.0) -> Arch:
	xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))
	return self


# ------------------------------------------------------------------ shapes

## Corners counter-clockwise seen from outside. shade0/shade1: light at the a-b edge and the c-d edge.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, kind: int, hex: String, shade0 := 1.0, shade1 := 1.0, size := Vector2.ZERO) -> void:
	var n := (b - a).cross(d - a)
	if n.length_squared() < 1e-9:
		n = (c - b).cross(d - b)
	n = n.normalized()
	var u := Vector3.RIGHT if absf(n.y) > 0.98 else Vector3(n.z, 0, -n.x).normalized()
	var v := n.cross(u)
	var wn := (xf.basis * n).normalized()
	var col := _lin(hex)
	var code := Vector2(kind * 100.0 + size.x, size.y)
	# Panes count from their own corner, everything else from the building's, so that courses run on.
	var o := a if kind == WINDOW else Vector3.ZERO
	var ps := [a, b, c, d]
	for k in [0, 2, 1, 0, 3, 2]:
		var p: Vector3 = ps[k]
		_v.append(xf * p)
		_n.append(wn)
		_uv.append(Vector2((p - o).dot(u), (p - o).dot(v)))
		_uv2.append(code)
		_col.append(Color(col.r, col.g, col.b, shade0 if k < 2 else shade1))


func tri(a: Vector3, b: Vector3, c: Vector3, kind: int, hex: String, shade := 1.0) -> void:
	quad(a, b, c, c, kind, hex, shade, shade)


## A block standing on y (centre x, z), without a bottom.
func box(x: float, y: float, z: float, w: float, h: float, d: float, kind: int, hex: String, top_kind := -1, top_hex := "", shade0 := 1.0) -> void:
	var x0 := x - w / 2
	var x1 := x + w / 2
	var z0 := z - d / 2
	var z1 := z + d / 2
	var y1 := y + h
	quad(Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), kind, hex, shade0)
	quad(Vector3(x1, y, z0), Vector3(x0, y, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), kind, hex, shade0)
	quad(Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), kind, hex, shade0)
	quad(Vector3(x0, y, z0), Vector3(x0, y, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), kind, hex, shade0)
	quad(Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), top_kind if top_kind >= 0 else kind, top_hex if top_hex != "" else hex)


## The underside as well, for things that hang in the air.
func slab(x: float, y: float, z: float, w: float, h: float, d: float, kind: int, hex: String) -> void:
	box(x, y, z, w, h, d, kind, hex)
	quad(Vector3(x - w / 2, y, z - d / 2), Vector3(x + w / 2, y, z - d / 2), Vector3(x + w / 2, y, z + d / 2), Vector3(x - w / 2, y, z + d / 2), kind, hex, 0.5, 0.5)


## Facade in the current plane from x0 to x1: darker at the foot and under the eaves.
func wall(x0: float, x1: float, y0: float, y1: float, kind: int, hex: String, eaves := true) -> void:
	var ys := [y0, y0 + minf(0.7, (y1 - y0) * 0.3)] if y0 < 0.1 else [y0]
	var shades := [0.62, 1.0] if y0 < 0.1 else [1.0]
	if eaves:
		ys.append(y1 - minf(0.6, (y1 - y0) * 0.3))
		shades.append(1.0)
	ys.append(y1)
	shades.append(0.55 if eaves else 1.0)
	for i in ys.size() - 1:
		quad(Vector3(x0, ys[i], 0), Vector3(x1, ys[i], 0), Vector3(x1, ys[i + 1], 0), Vector3(x0, ys[i + 1], 0), kind, hex, shades[i], shades[i + 1])


## Four walls around the middle.
func walls(w: float, d: float, y0: float, y1: float, kind: int, hex: String, eaves := true) -> void:
	var keep := xf
	for k in 4:
		side(k * PI / 2, (d if k % 2 == 0 else w) / 2, 0.0, keep)
		var half := (w if k % 2 == 0 else d) / 2
		wall(-half, half, y0, y1, kind, hex, eaves)
	xf = keep


## Window with its lower left corner at (x, y) in the current facade; a stone sill and a lintel give it relief.
func window(x: float, y: float, w: float, h: float, frame := "eeece4", sill := "8a857c") -> void:
	quad(Vector3(x, y, 0.03), Vector3(x + w, y, 0.03), Vector3(x + w, y + h, 0.03), Vector3(x, y + h, 0.03), WINDOW, frame, 1, 1, Vector2(w, h))
	if sill != "":
		var a := x - 0.08
		var b := x + w + 0.08
		quad(Vector3(a, y, 0.16), Vector3(b, y, 0.16), Vector3(b, y, 0), Vector3(a, y, 0), PLAIN, sill)
		quad(Vector3(a, y - 0.12, 0.16), Vector3(b, y - 0.12, 0.16), Vector3(b, y, 0.16), Vector3(a, y, 0.16), PLAIN, sill)


func door(x: float, w: float, h: float, hex: String, frame := "eeece4") -> void:
	quad(Vector3(x - 0.09, 0, 0.03), Vector3(x + w + 0.09, 0, 0.03), Vector3(x + w + 0.09, h + 0.09, 0.03), Vector3(x - 0.09, h + 0.09, 0.03), PLAIN, frame)
	quad(Vector3(x, 0, 0.05), Vector3(x + w, 0, 0.05), Vector3(x + w, h, 0.05), Vector3(x, h, 0.05), PLANKS, hex)


## Pitched roof with the ridge along x: thickness, gutters and gable triangles. o: overhang.
func gable(w: float, d: float, ye: float, yr: float, o: float, roof: int, roof_hex: String, wall_kind: int, wall_hex: String, trim := "e8e6de") -> void:
	var hz := d / 2
	var hx := w / 2
	var slope := (yr - ye) / hz
	var zo := hz + o
	var yo := ye - o * slope
	var xo := hx + minf(o, 0.3)
	var keep := xf
	for s in 2:
		if s == 1:
			xf = keep * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		quad(Vector3(-xo, yo + 0.12, zo), Vector3(xo, yo + 0.12, zo), Vector3(xo, yr + 0.12, 0), Vector3(-xo, yr + 0.12, 0), roof, roof_hex)
		quad(Vector3(-xo, yo, 0), Vector3(xo, yo, 0), Vector3(xo, yo, zo), Vector3(-xo, yo, zo), PLAIN, trim, 0.4, 0.4)
		# Gutter along the eaves, bargeboards up the gables.
		box(0, yo - 0.02, zo + 0.05, 2 * xo, 0.15, 0.12, STEEL, "8f9496")
		tri(Vector3(hx, ye, hz) * Vector3(1, 1, 0) + Vector3(0, 0, hz), Vector3(hx, ye, -hz), Vector3(hx, yr, 0), wall_kind, wall_hex, 0.92)
		for e in [1.0, -1.0]:
			var a := Vector3(xo, yo - 0.1, e * zo)
			var b := Vector3(xo, yr - 0.12, 0)
			var up := Vector3(0, 0.28, 0)
			if e > 0:
				quad(a, b, b + up, a + up, PLAIN, trim)
			else:
				quad(b, a, a + up, b + up, PLAIN, trim)
	xf = keep
	box(0, yr + 0.08, 0, 2 * xo, 0.14, 0.26, PLAIN, roof_hex)


## Hipped roof; `ridge` is its length (0 = a pyramid), along x.
func hip(w: float, d: float, ye: float, yr: float, o: float, ridge: float, roof: int, roof_hex: String) -> void:
	var x := w / 2 + o
	var z := d / 2 + o
	var r := ridge / 2
	quad(Vector3(-x, ye, z), Vector3(x, ye, z), Vector3(r, yr, 0), Vector3(-r, yr, 0), roof, roof_hex)
	quad(Vector3(x, ye, -z), Vector3(-x, ye, -z), Vector3(-r, yr, 0), Vector3(r, yr, 0), roof, roof_hex)
	tri(Vector3(x, ye, z), Vector3(x, ye, -z), Vector3(r, yr, 0), roof, roof_hex)
	tri(Vector3(-x, ye, -z), Vector3(-x, ye, z), Vector3(-r, yr, 0), roof, roof_hex)
	quad(Vector3(-x, ye, -z), Vector3(x, ye, -z), Vector3(x, ye, z), Vector3(-x, ye, z), PLAIN, "d8d5cb", 0.4, 0.4)
	for k in 2:
		box(0, ye - 0.06, (z + 0.05) * (1 - 2 * k), 2 * x, 0.15, 0.12, STEEL, "8f9496")
		box((x + 0.05) * (1 - 2 * k), ye - 0.06, 0, 0.12, 0.15, 2 * z, STEEL, "8f9496")


func chimney(x: float, z: float, y0: float, y1: float, hex: String, w := 0.7) -> void:
	box(x, y0, z, w, y1 - y0, w * 0.8, BRICK, hex)
	box(x, y1, z, w + 0.16, 0.12, w * 0.8 + 0.16, PLAIN, "9a958a")
	for k in [-0.18, 0.18]:
		box(x + k * w / 0.7, y1 + 0.12, z, 0.2, 0.3, 0.2, PLAIN, "9a4f30")


## Flat-roofed dormer (dakkapel) on a slope that faces +z. y0: sill, zf: its front; it runs back into the roof.
func dormer(x: float, y0: float, zf: float, w: float, depth: float, frame := "eeece4") -> void:
	var h := 1.5
	box(x, y0 - 0.35, zf - depth / 2, w, h + 0.35, depth, PLANKS, "d4d1c6")
	slab(x, y0 + h, zf - depth / 2 + 0.12, w + 0.4, 0.2, depth + 0.3, PLAIN, frame)
	var keep := xf
	xf = keep * Transform3D(Basis(), Vector3(x, 0, zf))
	window(-w / 2 + 0.12, y0, w - 0.24, h - 0.12, frame, "")
	xf = keep


## Round body from a profile of [radius, height] pairs, bottom to top.
func lathe(x: float, z: float, profile: Array, seg: int, kind: int, hex: String, smooth := false, turn := 0.0) -> void:
	for i in profile.size() - 1:
		var p: Array = profile[i]
		var q: Array = profile[i + 1]
		var slope: float = (p[0] - q[0]) / maxf(0.001, absf(q[1] - p[1])) * signf(q[1] - p[1] + 0.0001)
		var hex_i: String = p[2] if p.size() > 2 else hex
		var kind_i: int = p[3] if p.size() > 3 else kind
		for k in seg:
			var a0 := (k + turn) * TAU / seg
			var a1 := (k + 1 + turn) * TAU / seg
			var d0 := Vector3(sin(a0), 0, cos(a0))
			var d1 := Vector3(sin(a1), 0, cos(a1))
			var c := Vector3(x, 0, z)
			var first := _v.size()
			quad(c + d0 * p[0] + Vector3.UP * p[1], c + d1 * p[0] + Vector3.UP * p[1], c + d1 * q[0] + Vector3.UP * q[1], c + d0 * q[0] + Vector3.UP * q[1], kind_i, hex_i)
			var r := maxf(p[0], q[0])
			var j := 0
			for id in [0, 2, 1, 0, 3, 2]:
				var right: bool = id == 1 or id == 2
				_uv[first + j] = Vector2((k + (1 if right else 0)) * TAU / seg * r, p[1] if id < 2 else q[1] + (absf(p[0] - q[0]) if absf(q[1] - p[1]) < 0.5 else 0.0))
				if smooth:
					_n[first + j] = (xf.basis * ((d1 if right else d0) + Vector3.UP * slope)).normalized()
				j += 1


## A beam between two points.
func beam(a: Vector3, b: Vector3, r: float, kind: int, hex: String) -> void:
	var dir := (b - a).normalized()
	var s := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized() * r
	var u := s.cross(dir).normalized() * r
	var c := [s + u, -s + u, -s - u, s - u]
	for k in 4:
		quad(a + c[k], b + c[k], b + c[(k + 1) % 4], a + c[(k + 1) % 4], kind, hex)


## Hedge around a plot, open at the front for the path when gap > 0.
func hedge(x0: float, x1: float, z: float, h := 1.1, along_z := false, hex := "35501c") -> void:
	if along_z:
		box(z, 0, (x0 + x1) / 2, 0.8, h, x1 - x0, GREEN, hex, -1, "", 0.5)
	else:
		box((x0 + x1) / 2, 0, z, x1 - x0, h, 0.8, GREEN, hex, -1, "", 0.5)


func ground(x: float, z: float, w: float, d: float, kind: int, hex: String, y := 0.12) -> void:
	quad(Vector3(x - w / 2, y, z + d / 2), Vector3(x + w / 2, y, z + d / 2), Vector3(x + w / 2, y, z - d / 2), Vector3(x - w / 2, y, z - d / 2), kind, hex)
