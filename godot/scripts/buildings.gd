class_name Buildings
extends RefCounted
## The houses, farms, halls and flats along the route, put together with Arch. Every function returns one cached mesh
## with its front to +z; brick colour, lit windows and wear differ per copy in the shader.

static var _cache := {}

const HEDGE := "3a5620"
const DOORS := ["1f3a5f", "6e1f1c", "22452c", "33363a", "8a6a2a"]
const TERRACES := 6
const HOUSES := 6
const FLATS := 6


static func _made(key: String, fn: Callable) -> ArrayMesh:
	if not _cache.has(key):
		var a := Arch.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		fn.call(a, rng)
		_cache[key] = a.commit()
	return _cache[key]


# ------------------------------------------------------------------ houses

## A row of five houses: 0/1 the seventies, 2/3 the thirties, 4/5 a new estate.
static func terrace(i: int) -> ArrayMesh:
	return _made("terrace%d" % i, func(a: Arch, rng: RandomNumberGenerator) -> void:
		var style := i / 2
		var n := 5
		var uw: float = [5.7, 5.9, 5.5][style]
		var d: float = [9.0, 9.4, 10.0][style]
		var eave: float = [5.5, 5.6, 5.9][style]
		var ridge: float = [9.0, 10.6, 10.4][style]
		var brick: String = [["b08a62", "8c5a40"], ["8f3f28", "7a3526"], ["cfc6b6", "6a5a50"]][style][i % 2]
		var roof: String = [["7a3a26", "4a3a34"], ["a8452a", "9a3c22"], ["3a3c40", "2f3134"]][style][i % 2]
		var trim: String = ["e9e6dc", "efe9d8", "2e3236"][style]
		var w := n * uw
		a.walls(w, d, 0, eave, Arch.BRICK, brick)
		a.gable(w, d, eave, ridge, [0.4, 0.75, 0.25][style], Arch.TILES, roof, Arch.BRICK, brick, trim)
		var slope := (ridge - eave) / (d / 2)
		for k in n:
			var flip := 1.0 if k % 2 == 0 else -1.0
			var cx := (k - (n - 1) / 2.0) * uw
			for f in 2: # front, back
				a.side(f * PI, d / 2, cx * (1 if f == 0 else -1))
				var door_x := flip * uw * 0.5 - (1.25 if flip > 0 else -0.25)
				var win_x := -uw / 2 + 0.45 if flip > 0 else -uw / 2 + 1.85
				var win_w := uw - 2.3
				match style:
					0:
						a.window(win_x, 0.55, win_w, 1.85, trim)
						a.quad(Vector3(-uw / 2 + 0.3, 2.62, 0.04), Vector3(uw / 2 - 0.3, 2.62, 0.04), Vector3(uw / 2 - 0.3, 3.3, 0.04), Vector3(-uw / 2 + 0.3, 3.3, 0.04), Arch.PLANKS, ["d9d4c4", "4c5f58", "7a5238"][(k / 2 + i) % 3])
						a.window(-uw / 2 + 0.45, 3.35, 2.2, 1.45, trim, "")
						a.window(uw / 2 - 2.45, 3.35, 2.0, 1.45, trim, "")
						a.door(door_x, 1.0, 2.15, DOORS[(k * 2 + i) % 5], trim)
						a.slab(door_x + 0.5, 2.42, 0.5, 1.7, 0.14, 1.0, Arch.PLAIN, trim)
					1:
						if f == 0:
							# Bay window with its own little roof.
							var bx := win_x + win_w / 2
							a.box(bx, 0, 0.45, win_w, 0.75, 0.9, Arch.BRICK, brick)
							a.box(bx, 0.75, 0.42, win_w - 0.1, 1.75, 0.8, Arch.PLAIN, trim)
							var keep := a.xf
							a.xf = keep * Transform3D(Basis(), Vector3(0, 0, 0.82))
							a.window(win_x + 0.12, 0.8, win_w - 0.24, 1.65, trim, "")
							a.xf = keep
							a.slab(bx, 2.5, 0.5, win_w + 0.3, 0.22, 1.15, Arch.PLAIN, trim)
							# Porch: a dark recess under an arch of light stone.
							a.quad(Vector3(door_x - 0.25, 0, 0.02), Vector3(door_x + 1.25, 0, 0.02), Vector3(door_x + 1.25, 2.6, 0.02), Vector3(door_x - 0.25, 2.6, 0.02), Arch.PLAIN, "d9c9a4")
						else:
							a.window(win_x, 0.5, win_w, 1.95, trim)
						a.door(door_x, 1.0, 2.2, DOORS[(k + i) % 5], trim)
						a.window(win_x + 0.2, 3.3, win_w - 0.4, 1.6, trim)
						a.window(door_x + 0.05, 3.7, 0.9, 1.2, trim)
						a.quad(Vector3(-uw / 2, 2.85, 0.03), Vector3(uw / 2, 2.85, 0.03), Vector3(uw / 2, 3.0, 0.03), Vector3(-uw / 2, 3.0, 0.03), Arch.PLAIN, "d9c9a4")
					2:
						a.window(win_x + 0.1, 0.1, win_w - 0.2, 2.4, trim, "")
						a.window(-uw / 2 + 0.6, 3.2, 1.3, 2.1, trim)
						a.window(uw / 2 - 1.9, 3.2, 1.3, 2.1, trim)
						a.door(door_x, 1.05, 2.35, DOORS[(k + i) % 5], trim)
						a.slab(door_x + 0.5, 2.55, 0.45, 1.5, 0.1, 0.9, Arch.STEEL, "3a3d40")
			# Drainpipe between the houses.
			a.side(0, d / 2)
			a.box(cx + uw / 2 - 0.05, 0, 0.08, 0.1, eave, 0.1, Arch.STEEL, "8f9496")
			# On the roof: dormers, solar panels, chimneys.
			for f in 2:
				a.side(f * PI, 0, cx * (1 if f == 0 else -1))
				var r := rng.randf()
				if r < [0.55, 0.4, 0.15][style]:
					var zf := d / 2 - 0.9
					a.dormer(0, ridge - slope * zf + 0.45, zf, [3.4, 2.4, 3.6][style], 2.6, "e9e6dc")
				elif r < [0.75, 0.55, 0.95][style]:
					var z0 := d / 2 - 0.4
					var z1 := 0.9
					var up := 0.24
					a.quad(Vector3(-2, ridge - slope * z0 + up, z0), Vector3(2, ridge - slope * z0 + up, z0), Vector3(2, ridge - slope * z1 + up, z1), Vector3(-2, ridge - slope * z1 + up, z1), Arch.SOLAR, "101828")
			a.side(0, 0)
			if k % 2 == 1 or style == 1:
				a.chimney(cx - uw / 2, 0.0, ridge - 0.7, ridge + (1.4 if style == 1 else 0.9), brick)
		# Front gardens with hedges and paths, back gardens with sheds and fences.
		a.side(0, 0)
		a.ground(0, d / 2 + 2.6, w, 5.2, Arch.LAWN, "5f7a32")
		a.ground(0, d / 2 + 6.4, w + 6, 2.2, Arch.PAVING, "9a948a", 0.16)
		a.ground(0, -d / 2 - 5.5, w, 11, Arch.LAWN, "61782f")
		for k in n:
			var cx := (k - (n - 1) / 2.0) * uw
			var flip := 1.0 if k % 2 == 0 else -1.0
			a.ground(cx + flip * uw * 0.36, d / 2 + 2.6, 1.3, 5.2, Arch.PAVING, "a8a196", 0.17)
			a.ground(cx, -d / 2 - 1.7, uw - 0.6, 3.2, Arch.PAVING, "b0a898", 0.17)
			a.hedge(cx - uw / 2 + (0.2 if flip > 0 else 2.1), cx + uw / 2 - (2.1 if flip > 0 else 0.2), d / 2 + 5.0, 0.8 + rng.randf() * 0.5, false, HEDGE)
			a.box(cx + uw / 2, 0, -d / 2 - 5.5, 0.08, 1.8, 11, Arch.PLANKS, "6b5136")
			a.box(cx - uw / 2 + 1.5, 0, -d / 2 - 9.6, 2.6, 2.3, 2.6, Arch.PLANKS, "4f3b2a", Arch.PLAIN, "3c3c3e")
		a.box(-w / 2, 0, -d / 2 - 5.5, 0.08, 1.8, 11, Arch.PLANKS, "6b5136")
		a.box(0, 0, -d / 2 - 11, w, 1.8, 0.08, Arch.PLANKS, "6b5136")
	)


## Detached: 0 thirties villa, 1 white with a hipped roof, 2 modern barn house, 3 bungalow, 4 thatched villa, 5 seventies.
static func house(i: int) -> ArrayMesh:
	return _made("house%d" % i, func(a: Arch, rng: RandomNumberGenerator) -> void:
		var w: float = [9.5, 11.0, 8.5, 16.0, 13.0, 10.5][i]
		var d: float = [9.0, 9.0, 15.0, 9.5, 9.0, 9.5][i]
		var eave: float = [3.4, 5.6, 3.0, 2.9, 2.8, 3.1][i]
		var ridge: float = [9.6, 8.8, 7.9, 6.0, 8.8, 8.4][i]
		var garage := Vector2(w / 2 + 2.6, -d / 2 + 2.0)
		match i:
			0:
				var brick := "8a4029"
				a.walls(w, d, 0, eave, Arch.BRICK, brick)
				a.gable(w, d, eave, ridge, 0.7, Arch.TILES, "a5472c", Arch.BRICK, brick, "efe9d8")
				# Cross gable over the entrance, with planks in its top.
				a.at(-1.9, 0, d / 2 - 1.4, PI / 2)
				a.gable(4.6, 4.6, eave + 1.6, ridge - 0.9, 0.5, Arch.TILES, "a5472c", Arch.PLANKS, "3c4a3a", "efe9d8")
				a.at(-1.9, 0, d / 2 - 1.4)
				a.walls(4.6, 4.6, 0, eave + 1.6, Arch.BRICK, brick, false)
				a.at(-1.9, 0, d / 2 + 0.9)
				a.window(-1.6, 0.6, 3.2, 1.8)
				a.window(-1.1, 3.2, 2.2, 1.5)
				a.window(-0.4, 5.4, 0.8, 0.9)
				a.at(0, 0, d / 2)
				a.door(1.0, 1.05, 2.2, DOORS[2])
				a.slab(1.5, 2.5, 0.6, 2.0, 0.16, 1.3, Arch.PLAIN, "efe9d8")
				a.window(2.6, 0.8, 1.7, 1.5)
				a.chimney(2.6, 0, ridge - 0.8, ridge + 1.4, brick, 0.9)
			1:
				a.walls(w, d, 0, 0.5, Arch.PLAIN, "57534c", false)
				a.walls(w, d, 0.5, eave, Arch.PLAIN, "e6e0d2")
				a.hip(w, d, eave, ridge, 0.6, 3.6, Arch.TILES, "3a3b3f")
				a.at(0, 0, d / 2)
				for x in [-4.6, 2.6]:
					a.window(x, 0.7, 2.0, 1.7)
				for x in [-4.6, -1.0, 2.6]:
					a.window(x, 3.5, 2.0, 1.45)
				a.door(-0.6, 1.2, 2.3, DOORS[0])
				for x in [-1.3, 1.3]:
					a.box(x, 0, 1.3, 0.25, 2.7, 0.25, Arch.PLAIN, "efece2")
				a.slab(0, 2.7, 0.8, 3.2, 0.25, 1.6, Arch.PLAIN, "efece2")
				a.at(0, 0, 0)
				a.chimney(-3.0, -1.0, ridge - 1.8, ridge + 0.6, "8a4029", 0.9)
			2:
				# Black planks, a big glass gable to the road.
				a.at(0, 0, 0, PI / 2)
				a.gable(d, w, eave, ridge, 0.2, Arch.METAL, "33363a", Arch.PLANKS, "2a2623", "1c1c1d")
				a.at(0, 0, 0)
				a.walls(w, d, 0, eave, Arch.PLANKS, "2a2623")
				a.at(0, 0, d / 2)
				for x in [-3.6, -1.2, 1.2]:
					a.window(x, 0.1, 2.3, 2.75, "1c1c1d", "")
				a.window(-1.7, 3.2, 3.4, 2.4, "1c1c1d", "")
				a.side(PI / 2, w / 2)
				for x in [-5.5, -1.5, 2.8]:
					a.window(x, 0.5, 2.0, 2.0, "1c1c1d", "")
				a.side(-PI / 2, w / 2)
				a.door(-1.0, 1.1, 2.3, "9a6a3a", "1c1c1d")
				a.window(2.0, 0.5, 3.0, 2.0, "1c1c1d", "")
				var slope := (ridge - eave) / (w / 2)
				a.side(PI / 2, 0)
				a.quad(Vector3(-5, ridge - slope * 3.6 + 0.24, 3.6), Vector3(3, ridge - slope * 3.6 + 0.24, 3.6), Vector3(3, ridge - slope * 0.5 + 0.24, 0.5), Vector3(-5, ridge - slope * 0.5 + 0.24, 0.5), Arch.SOLAR, "101828")
			3:
				a.walls(w, d, 0, eave, Arch.BRICK, "b89a76")
				a.hip(w, d, eave, ridge, 0.9, 7.0, Arch.TILES, "4c3a34")
				a.at(0, 0, d / 2)
				a.window(-7.2, 0.3, 4.4, 2.2)
				a.door(-1.9, 1.1, 2.2, DOORS[4])
				a.window(0.0, 0.8, 2.4, 1.6)
				a.box(5.2, 0, 0.02, 4.4, 2.4, 0.08, Arch.METAL, "dcdad2")
				a.at(0, 0, 0)
				a.chimney(-3.0, 0.6, ridge - 0.9, ridge + 0.9, "b89a76", 1.2)
			4:
				a.walls(w, d, 0, eave, Arch.PLAIN, "ece6d6")
				a.hip(w, d, eave, ridge, 0.9, 5.4, Arch.THATCH, "7d6844")
				a.box(0, ridge - 0.12, 0, 5.8, 0.3, 0.7, Arch.TILES, "8a4a30")
				a.at(0, 0, d / 2)
				a.window(-5.6, 0.5, 3.0, 1.9)
				a.window(2.6, 0.5, 3.0, 1.9)
				a.door(-0.6, 1.2, 2.25, DOORS[2])
				a.box(0, 0, 0.7, 3.0, 0.12, 1.4, Arch.PAVING, "8a4a38")
				a.at(0, 0, 0)
				# Rounded eyebrow dormers in the thatch.
				for x in [-2.9, 2.9]:
					a.box(x, 3.9, 3.0, 2.0, 1.8, 2.6, Arch.PLAIN, "ece6d6", Arch.THATCH, "7d6844")
					a.tri(Vector3(x - 1.4, 5.6, 4.7), Vector3(x + 1.4, 5.6, 4.7), Vector3(x, 7.1, 1.4), Arch.THATCH, "7d6844")
					a.at(x, 0, 4.3)
					a.window(-0.8, 4.3, 1.6, 1.1, "eeece4", "")
					a.at(0, 0, 0)
				a.chimney(4.0, 0, ridge - 2.2, ridge + 0.9, "8a4029", 0.9)
			5:
				a.walls(w, d, 0, eave, Arch.BRICK, "7c5a46")
				a.gable(w, d, eave, ridge, 0.6, Arch.TILES, "5a3a2e", Arch.PLANKS, "5c4632", "efece2")
				a.at(0, 0, d / 2)
				a.window(-4.7, 0.4, 4.0, 2.1)
				a.door(0.2, 1.1, 2.2, DOORS[1])
				a.window(2.2, 0.8, 2.4, 1.7)
				a.at(0, 0, 0)
				a.dormer(-0.4, 4.75, d / 2 - 1.3, 5.0, 2.6)
				a.chimney(3.4, -0.5, ridge - 0.9, ridge + 1.0, "7c5a46", 0.9)
		# Windows round the sides and back.
		if i != 2:
			for yaw in [PI / 2, -PI / 2, PI]:
				a.side(yaw, w / 2 if yaw != PI else d / 2)
				a.window(-2.8, 0.8, 1.8, 1.5)
				a.window(1.0, 0.5, 2.2, 1.9)
				if i in [0, 5] and yaw != PI:
					a.window(-0.9, 4.3, 1.8, 1.5)
				if i == 1:
					a.window(-2.8, 3.5, 1.8, 1.4)
					a.window(1.0, 3.5, 1.8, 1.4)
		# Garage, drive, garden.
		a.at(0, 0, 0)
		var gx := garage.x + 0.4
		if i != 3:
			a.box(gx, 0, garage.y, 3.6, 2.7, 6.4, [Arch.BRICK, Arch.PLAIN, Arch.PLANKS, Arch.BRICK, Arch.PLANKS, Arch.BRICK][i], ["8a4029", "e6e0d2", "2a2623", "", "3a332c", "7c5a46"][i], Arch.PLAIN, "4a4a4c", 0.6)
			a.box(gx, 2.6, garage.y, 3.8, 0.22, 6.6, Arch.PLAIN, "e8e6de")
			a.at(gx, 0, garage.y + 3.2)
			a.box(0, 0, 0.02, 2.7, 2.2, 0.08, Arch.METAL, ["22452c", "dcdad2", "3a3d40", "", "22452c", "8a8d88"][i])
			a.at(0, 0, 0)
		else:
			gx = 5.2
		var pw := w + 13.0
		a.ground(1.5, 1, pw, d + 20, Arch.LAWN, "5d7a30")
		a.ground(gx, d / 2 + 5.0, 3.4, 12.5, Arch.PAVING, "a39c90", 0.17)
		a.ground(-1.0, -d / 2 - 2.5, w * 0.7, 4.5, Arch.PAVING, "b0a898", 0.17)
		var x0 := 1.5 - pw / 2
		var x1 := 1.5 + pw / 2
		a.hedge(x0, gx - 2.2, d / 2 + 10.6, 1.0 + rng.randf() * 0.5, false, HEDGE)
		a.hedge(-d / 2 - 9, d / 2 + 10.6, x0, 1.6, true, HEDGE)
		a.hedge(-d / 2 - 9, d / 2 + 10.6, x1, 1.6, true, HEDGE)
	)


# ------------------------------------------------------------------ farms

## Twentse "los hoes": low brick walls under a huge roof with a half hip (wolfseind), the big barn doors in the front gable
## under timber planks, a white owl board at the top, half-round stable windows along the sides.
static func farmhouse(thatch: bool) -> ArrayMesh:
	return _made("farm%s" % thatch, func(a: Arch, _rng: RandomNumberGenerator) -> void:
		var brick := "8d4830" if thatch else "7f3d29"
		var roof := Arch.THATCH if thatch else Arch.TILES
		var rhex := "7d6844" if thatch else "a04a30"
		var x := 6.0
		var z := 12.0
		var eave := 2.9
		var ridge := 10.8
		var hipy := 7.4
		var xh := x * (ridge - hipy) / (ridge - eave)
		var o := 0.7
		var slope := (ridge - eave) / x
		var ye := eave - o * slope
		var xo := x + o
		for s in 2:
			a.side(PI / 2 + s * PI, x)
			a.wall(-z, z, 0, eave, Arch.BRICK, brick)
			for k in 4:
				a.window(-10.6 + k * 3.4 if s == 0 else 0.6 + k * 2.9, 1.1, 1.3, 1.0, "f0eee6")
			a.window(6.6 if s == 0 else -10.4, 0.8, 1.9, 1.6, "f0eee6")
			for e in 2:
				var wx: float = (6.6 if s == 0 else -10.4) + (-0.75 if e == 0 else 1.95)
				a.quad(Vector3(wx, 0.75, 0.06), Vector3(wx + 0.7, 0.75, 0.06), Vector3(wx + 0.7, 2.45, 0.06), Vector3(wx, 2.45, 0.06), Arch.PLANKS, "1f5a32")
		for s in 2:
			a.at(0, 0, z * (1 if s == 0 else -1), s * PI)
			a.wall(-x, x, 0, eave, Arch.BRICK, brick, false)
			# The gable: planks above the brick, up to the half hip.
			var wide := x - 0.9 / slope
			a.quad(Vector3(-x, eave, 0), Vector3(x, eave, 0), Vector3(wide, eave + 0.9, 0), Vector3(-wide, eave + 0.9, 0), Arch.BRICK, brick)
			a.quad(Vector3(-wide, eave + 0.9, 0), Vector3(wide, eave + 0.9, 0), Vector3(xh, hipy, 0), Vector3(-xh, hipy, 0), Arch.PLANKS, "33291f", 1.0, 0.6)
			a.quad(Vector3(-wide, eave + 0.82, 0.04), Vector3(wide, eave + 0.82, 0.04), Vector3(wide, eave + 1.0, 0.04), Vector3(-wide, eave + 1.0, 0.04), Arch.PLAIN, "f0eee6")
			if s == 0:
				a.quad(Vector3(-1.95, 0, 0.03), Vector3(1.95, 0, 0.03), Vector3(1.95, 3.6, 0.03), Vector3(-1.95, 3.6, 0.03), Arch.PLAIN, "f0eee6")
				for k in 2:
					a.quad(Vector3(-1.75 + k * 1.8, 0, 0.06), Vector3(-0.05 + k * 1.8, 0, 0.06), Vector3(-0.05 + k * 1.8, 3.4, 0.06), Vector3(-1.75 + k * 1.8, 3.4, 0.06), Arch.PLANKS, "1f5a32")
				for e in [-4.6, 3.3]:
					a.window(e, 1.0, 1.3, 1.2, "f0eee6")
				a.window(-0.6, 5.0, 1.2, 1.1, "f0eee6", "")
			else:
				a.door(-0.5, 1.1, 2.2, "1f5a32")
				for e in [-4.4, 1.9]:
					a.window(e, 0.7, 2.2, 1.7, "f0eee6")
				a.window(-2.0, 4.6, 1.5, 1.4, "f0eee6", "")
				a.window(0.5, 4.6, 1.5, 1.4, "f0eee6", "")
		a.at(0, 0, 0)
		var ze := z + 0.45
		var zr := z - (ridge - hipy) * 0.7
		a.quad(Vector3(xo, ye, ze), Vector3(xo, ye, -ze), Vector3(xh, hipy, -ze), Vector3(xh, hipy, ze), roof, rhex)
		a.quad(Vector3(xh, hipy, ze), Vector3(xh, hipy, -ze), Vector3(0, ridge, -zr), Vector3(0, ridge, zr), roof, rhex)
		a.quad(Vector3(-xo, ye, -ze), Vector3(-xo, ye, ze), Vector3(-xh, hipy, ze), Vector3(-xh, hipy, -ze), roof, rhex)
		a.quad(Vector3(-xh, hipy, -ze), Vector3(-xh, hipy, ze), Vector3(0, ridge, zr), Vector3(0, ridge, -zr), roof, rhex)
		a.tri(Vector3(-xh, hipy, ze), Vector3(xh, hipy, ze), Vector3(0, ridge, zr), roof, rhex)
		a.tri(Vector3(xh, hipy, -ze), Vector3(-xh, hipy, -ze), Vector3(0, ridge, -zr), roof, rhex)
		a.box(0, ridge - 0.1, 0, 0.5, 0.25, 2 * zr, Arch.TILES, "8a4a30")
		for s in 2:
			a.at(0, 0, 0, s * PI)
			# Bargeboards, and the owl board on top.
			a.beam(Vector3(xo, ye, ze), Vector3(xh, hipy, ze), 0.13, Arch.PLAIN, "f0eee6")
			a.beam(Vector3(-xo, ye, ze), Vector3(-xh, hipy, ze), 0.13, Arch.PLAIN, "f0eee6")
			a.box(0, ridge - 0.35, zr + 0.3, 0.55, 0.8, 0.08, Arch.PLAIN, "f0eee6")
		a.at(0, 0, 0)
		a.chimney(0, -7.0, ridge - 0.8, ridge + 1.2, brick, 1.0)
		# Yard: brick paving before the doors, a hedge round the front garden.
		a.ground(0, z + 6, 16, 12, Arch.PAVING, "8a5a48", 0.15)
		a.ground(12, 0, 12, 34, Arch.PAVING, "8a7a68", 0.14)
		a.ground(-2, -z - 6, 20, 12, Arch.LAWN, "5d7a30", 0.15)
		a.hedge(-12, 8, -z - 12, 1.1, false, HEDGE)
		a.hedge(-z - 12, -z, -12, 1.1, true, HEDGE)
	)


## Black-tarred timber barn on a brick foot, with green doors and a tiled roof.
static func barn() -> ArrayMesh:
	return _made("barn", func(a: Arch, _rng: RandomNumberGenerator) -> void:
		a.walls(10, 18, 0, 0.8, Arch.BRICK, "7f3d29", false)
		a.walls(9.9, 17.9, 0.8, 3.8, Arch.PLANKS, "2c2520")
		a.at(0, 0, 0, PI / 2)
		a.gable(18, 9.9, 3.8, 8.2, 0.6, Arch.TILES, "94452c", Arch.PLANKS, "2c2520", "e9e6dc")
		for s in 2:
			a.side(s * PI, 9.0)
			a.quad(Vector3(-2.0, 0, 0.03), Vector3(2.0, 0, 0.03), Vector3(2.0, 3.7, 0.03), Vector3(-2.0, 3.7, 0.03), Arch.PLAIN, "e9e6dc")
			a.quad(Vector3(-1.8, 0, 0.06), Vector3(1.8, 0, 0.06), Vector3(1.8, 3.5, 0.06), Vector3(-1.8, 3.5, 0.06), Arch.PLANKS, "1f5a32")
			a.window(-0.6, 5.2, 1.2, 0.9, "e9e6dc", "")
			a.side(PI / 2 + s * PI, 4.95)
			for k in 3:
				a.window(-6.4 + k * 5.0, 1.6, 1.4, 0.9, "e9e6dc", "")
	)


## Modern cowshed: a long low roof with a lit ridge, open sides with green curtains, a feed silo and slurry store.
static func cowshed() -> ArrayMesh:
	return _made("cowshed", func(a: Arch, _rng: RandomNumberGenerator) -> void:
		var w := 48.0
		var d := 22.0
		a.walls(w, d, 0, 1.2, Arch.PLAIN, "a29d92", false)
		a.walls(w - 0.4, d - 0.4, 1.2, 3.6, Arch.PLANKS, "4a5a3c")
		a.gable(w, d, 3.6, 8.0, 0.8, Arch.METAL, "7d8386", Arch.METAL, "35563a", "d8d5cb")
		a.box(0, 8.0, 0, w - 6, 0.7, 1.6, Arch.GLAZING, "c8d0cc", Arch.METAL, "8f9496")
		for s in 2:
			a.side(PI / 2 + s * PI, w / 2)
			a.box(0, 0, 0.03, 4.6, 3.6, 0.1, Arch.METAL, "d8d5cb")
			for e in [-8.0, 5.4]:
				a.box(e + 1.3, 0, 0.03, 2.6, 2.8, 0.1, Arch.METAL, "35563a")
		a.at(0, 0, 0)
		for k in 2:
			a.lathe(-28 - k * 4.2, 4, [[0.3, 1.6], [1.5, 3.4], [1.5, 9.4], [0.3, 10.6], [0.0, 10.6]], 12, Arch.STEEL, ["d9d9d4", "2f5a3a"][k], true)
			for e in 4:
				a.box(-28 - k * 4.2 + (1.2 if e % 2 == 0 else -1.2), 0, 4 + (1.2 if e < 2 else -1.2), 0.14, 3.4, 0.14, Arch.STEEL, "8f9496")
		a.lathe(30, -14, [[7, 0], [7, 3.0], [0.1, 6.4]], 20, Arch.PLAIN, "7f8a7c", false)
		a.ground(0, d / 2 + 5, w + 12, 10, Arch.PAVING, "8f8c84")
	)


# ------------------------------------------------------------------ business

## Business-park hall, front = +z: ribbed cladding, a glass office in the corner, loading docks, plant on the roof.
## big: a distribution centre, with a long row of docks. The name is a surface of its own.
static func hall(company: String, band: Color, big := false) -> ArrayMesh:
	var key := "hall|%s|%s" % [company, big]
	if _cache.has(key):
		return _cache[key]
	var a := Arch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(company)
	var w := 100.0 if big else 46.0
	var d := 60.0 if big else 30.0
	var h := 13.5 if big else 9.5
	var bhex := band.to_html(false)
	var clad: String = ["c9cdd0", "e4e4e0", "5a6066", "8d959b"][rng.randi() % 4]
	a.walls(w, d, 0, 1.0, Arch.PLAIN, "77746e", false)
	a.walls(w, d, 1.0, h, Arch.METAL, clad, false)
	a.ground(0, 0, w, d, Arch.PLAIN, "6d6f70", h - 0.35)
	for k in 4:
		a.side(k * PI / 2, (d if k % 2 == 0 else w) / 2)
		var half := (w if k % 2 == 0 else d) / 2
		a.quad(Vector3(-half, h - 1.0, 0.04), Vector3(half, h - 1.0, 0.04), Vector3(half, h + 0.2, 0.04), Vector3(-half, h + 0.2, 0.04), Arch.STEEL, bhex)
		a.quad(Vector3(half, h - 0.4, -0.25), Vector3(-half, h - 0.4, -0.25), Vector3(-half, h + 0.2, -0.25), Vector3(half, h + 0.2, -0.25), Arch.STEEL, "9a9ea0")
	# The office: glass, with a canopy over the door.
	a.at(0, 0, 0)
	var ow := 18.0 if big else 13.0
	var ox := -w / 2 + ow / 2 - 0.6
	var oh := 7.0
	a.box(ox, 0, d / 2 - 2.0, ow, oh, 9.0, Arch.GLAZING, "6f8a92", Arch.PLAIN, "6d6f70")
	a.box(ox, oh, d / 2 - 2.0, ow + 0.5, 0.55, 9.5, Arch.STEEL, bhex)
	a.slab(ox + 1, 2.9, d / 2 + 3.7, 5, 0.25, 2.6, Arch.STEEL, "3a3d40")
	for e in [-1.0, 3.0]:
		a.box(ox + e, 0, d / 2 + 4.7, 0.16, 2.9, 0.16, Arch.STEEL, "3a3d40")
	# Docks: dark doors with rubber cushions and a lamp each.
	a.at(0, 0, d / 2)
	var docks := 14 if big else 4
	for k in docks:
		var x := -w / 2 + ow + 3.5 + k * (5.2 if big else 6.6)
		a.box(x, 0.9, 0.1, 3.7, 3.7, 0.5, Arch.PLAIN, "1b1c1e")
		a.box(x, 1.1, 0.2, 2.7, 2.9, 0.4, Arch.METAL, "d8dadb" if k % 3 != 1 else bhex)
		a.box(x + 1.9, 5.3, 0.3, 0.5, 0.22, 0.5, Arch.GLOW, "ffe0a8")
		if big and k % 3 != 2:
			# A trailer backed up to it.
			a.box(x, 1.1, 7.4, 2.5, 2.8, 13.0, Arch.STEEL, ["e4e4e2", bhex, "e4e4e2", "3a6ea0"][k % 4])
			for z in [2.6, 4.0]:
				a.box(x, 0.12, z, 2.4, 1.0, 1.0, Arch.PLAIN, "17181a")
			a.box(x, 0.12, 12.2, 1.8, 1.0, 0.3, Arch.PLAIN, "3a3d40")
	# High windows along the side, skylights and air handling on the roof.
	for s in [PI / 2, -PI / 2]:
		a.side(s, w / 2)
		for k in int(d / 6) - 1:
			a.window(-d / 2 + 4 + k * 6, h - 3.6, 3.6, 1.2, "3a3d40", "")
		a.door(-1.0, 1.1, 2.3, bhex, "3a3d40")
	a.at(0, 0, 0)
	for k in (10 if big else 5):
		a.box(-w / 2 + (k + 0.8) * w / (10 if big else 5), h - 0.35, -4, 1.6, 0.9, d * 0.5, Arch.GLAZING, "b8c8cc", Arch.PLAIN, "c9d0d0")
	for k in 3:
		a.box(w * (0.1 + 0.13 * k), h - 0.35, d * 0.34, 2.6, 1.7, 2.0, Arch.METAL, "a5abae")
		a.lathe(w * (0.1 + 0.13 * k), d * 0.34, [[0.7, h + 1.3], [0.7, h + 1.6], [0.0, h + 1.6]], 8, Arch.STEEL, "4a4d50")
	a.ground(0, d / 2 + 12, w + 8, 24, Arch.PAVING, "6f6e6a", 0.13)
	a.hedge(-w / 2 - 4, w / 2 - 8, d / 2 + 24, 0.9, false, HEDGE)
	for k in 5:
		# Staff cars along the hedge.
		var x := -w / 2 + 2 + k * 2.9
		a.box(x, 0.35, d / 2 + 20.5, 1.75, 0.6, 4.1, Arch.STEEL, ["a02020", "c8ccd0", "1e2a44", "33363a", "e0e0dc"][(k + docks) % 5])
		a.box(x, 0.95, d / 2 + 20.2, 1.5, 0.5, 2.2, Arch.GLAZING, "20262a", Arch.STEEL, ["a02020", "c8ccd0", "1e2a44", "33363a", "e0e0dc"][(k + docks) % 5])
	var mesh := a.commit()
	var sw := minf(w * 0.5, 30.0)
	var sx := w / 2 - sw / 2 - 2.0
	var q := QuadMesh.new()
	q.size = Vector2(sw, sw / 8.0)
	q.center_offset = Vector3(sx, h - 1.3 - sw / 16.0, d / 2 + 0.12)
	var tex := Tex.text(company, band, Color.WHITE, 1024, 128, 84)
	var m := TrackBuilder.mat(Color.WHITE, 0.5, 0.0, tex)
	m.emission_enabled = true
	m.emission = Color.WHITE
	m.emission_texture = tex
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_energy_multiplier = 0.35
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q.get_mesh_arrays())
	mesh.surface_set_material(1, m)
	_cache[key] = mesh
	return mesh


## Town blocks: 0 gallery flat, 1 residential tower, 2 glass office, 3 converted cotton mill, 4 new apartments, 5 thirties block.
static func flats(i: int) -> ArrayMesh:
	return _made("flats%d" % i, func(a: Arch, _rng: RandomNumberGenerator) -> void:
		match i:
			0:
				var w := 60.8
				var h := 27.0
				a.walls(w, 11, 0, h, Arch.FLATS, "a89c88", false)
				a.box(0, h, 0, w + 0.4, 0.7, 11.4, Arch.PLAIN, "c8c4b8", Arch.PLAIN, "5a5a5a")
				for f in range(1, 9):
					# Balconies in front, the gallery behind.
					a.slab(0, f * 3.0 - 0.15, 6.3, w, 0.18, 1.6, Arch.PLAIN, "c8c4b8")
					a.slab(0, f * 3.0 - 0.15, -6.2, w, 0.18, 1.4, Arch.PLAIN, "c8c4b8")
					a.box(0, f * 3.0, 7.05, w, 1.0, 0.06, Arch.PLAIN, ["4f7f86", "b8b4a8"][f % 2])
					a.box(0, f * 3.0, -6.85, w, 1.0, 0.06, Arch.PLAIN, "b8b4a8")
				for k in 10:
					a.box(-w / 2 + k * w / 9.0, 0, 6.3, 0.2, h, 1.5, Arch.PLAIN, "b0aa9c")
				a.box(w / 2 + 2.4, 0, -2, 4.8, h + 3.5, 6, Arch.BRICK, "7a5444", Arch.PLAIN, "5a5a5a")
				a.side(PI / 2, w / 2 + 4.8, 2)
				a.window(-1.0, 2.6, 2.0, h - 4, "3a3d40", "")
			1:
				var w := 19.2
				var h := 45.0
				a.walls(w, 16, 0, h, Arch.FLATS, "8a5a46", false)
				for sx in [-1.0, 1.0]:
					for sz in [-1.0, 1.0]:
						a.box(sx * w / 2, 0, sz * 8, 1.4, h + 1.2, 1.4, Arch.PLAIN, "d0ccc0")
						for f in range(1, 15):
							a.slab(sx * (w / 2 - 3.0), f * 3.0 - 0.15, sz * 8.8, 4.4, 0.18, 1.7, Arch.PLAIN, "d0ccc0")
							a.box(sx * (w / 2 - 3.0), f * 3.0, sz * 9.6, 4.4, 1.0, 0.06, Arch.GLAZING, "8aa0a4")
				a.box(0, h, 0, w + 0.6, 1.0, 16.6, Arch.PLAIN, "d0ccc0", Arch.PLAIN, "5a5a5a")
				a.box(0, h + 1, 0, 8, 3, 6, Arch.METAL, "7d8386")
				a.beam(Vector3(2, h + 4, 0), Vector3(2, h + 10, 0), 0.08, Arch.STEEL, "b0b0b0")
				a.box(2, h + 10, 0, 0.4, 0.4, 0.4, Arch.GLOW, "ff2010")
			2:
				a.walls(36, 18, 0, 20.4, Arch.GLAZING, "5f8088", false)
				a.box(0, 20.4, 0, 36.6, 1.0, 18.6, Arch.STEEL, "3a4146", Arch.PLAIN, "5a5a5a")
				for f in range(1, 6):
					a.box(0, f * 3.4 - 0.15, 0, 36.5, 0.3, 18.5, Arch.STEEL, "aab2b6")
				a.box(-15, 0, 0, 7.2, 27.2, 19.6, Arch.OFFICE, "7a4a38", Arch.PLAIN, "5a5a5a")
				a.box(6, 21.4, 0, 12, 2.4, 8, Arch.METAL, "8d959b")
				a.slab(4, 3.4, 11.5, 9, 0.35, 5, Arch.STEEL, "3a4146")
				for x in [0.2, 7.8]:
					a.box(x, 0, 13.6, 0.3, 3.4, 0.3, Arch.STEEL, "3a4146")
			3:
				# Old brick mill with piers, big windows and saw-tooth sheds behind.
				var h := 16.4
				a.walls(48, 16, 0, h, Arch.BRICK, "7d3a28")
				for s in 4:
					var len := 48.0 if s % 2 == 0 else 16.0
					a.side(s * PI / 2, 8.0 if s % 2 == 0 else 24.0)
					var n := int(len / 4.0)
					for k in n:
						var x := -len / 2 + k * 4.0
						for f in 4:
							a.window(x + 0.75, 0.9 + f * 3.9, 2.5, 2.7, "33413c", "b8a888")
						a.box(x, 0, 0.1, 0.7, h, 0.4, Arch.BRICK, "7d3a28")
					a.box(len / 2, 0, 0.1, 0.7, h, 0.4, Arch.BRICK, "7d3a28")
				a.at(0, 0, 0)
				a.box(0, h, 0, 48.8, 1.0, 16.8, Arch.PLAIN, "c8b890", Arch.PLAIN, "5a5a5a")
				a.box(-19, h, 0, 8, 7.0, 8, Arch.BRICK, "7d3a28")
				a.at(-19, 0, 0)
				a.hip(8, 8, h + 7, h + 11, 0.4, 0.0, Arch.TILES, "3a3b3f")
				a.at(0, 0, 0)
			4:
				var tones := ["d8d2c4", "6a5046", "d8d2c4"]
				for k in 3:
					var h: float = [15.0, 21.0, 12.0][k]
					var x := (k - 1) * 17.0
					a.at(x, 0, (k % 2) * 2.0)
					a.walls(16, 14, 0, h, Arch.FLATS, tones[k], false)
					a.box(0, h, 0, 16.4, 0.6, 14.4, Arch.PLAIN, "3a3d40", Arch.LAWN, "6a7a3a")
					a.box(0, h + 0.6, -1.5, 11, 3.0, 8.5, Arch.GLAZING, "7a9298", Arch.PLAIN, "4a4a4c")
					a.slab(0, h + 3.6, -1.0, 12.4, 0.3, 10, Arch.STEEL, "3a3d40")
					for f in range(1, int(h / 3)):
						for e in [-4.8, 4.8]:
							a.slab(e, f * 3.0 - 0.1, 7.9, 4.6, 0.2, 1.8, Arch.PLAIN, "3a3d40")
							a.box(e, f * 3.0 + 0.1, 8.75, 4.6, 1.0, 0.06, Arch.GLAZING, "a8bcc0")
			5:
				var h := 12.0
				a.walls(41.6, 11, 0, h, Arch.FLATS, "8c4a32", false)
				a.gable(41.6, 11, h, h + 4.4, 0.8, Arch.TILES, "94402a", Arch.BRICK, "8c4a32", "efe9d8")
				for k in 5:
					a.at(-16.6 + k * 8.3, 0, 5.5)
					a.box(0, 0, 0.5, 3.0, h + 1.2, 1.4, Arch.BRICK, "7a3c28", Arch.PLAIN, "d9c9a4")
					a.at(-16.6 + k * 8.3, 0, 6.7)
					a.door(-0.6, 1.2, 2.4, DOORS[k], "d9c9a4")
					a.window(-0.7, 3.6, 1.4, 7.4, "efe9d8")
				a.at(0, 0, 0)
				for k in 6:
					a.chimney(-18 + k * 7.2, 0, h + 3.8, h + 5.9, "7a3c28", 1.0)
		a.at(0, 0, 0)
		var size: Vector2 = [Vector2(78, 30), Vector2(40, 36), Vector2(54, 44), Vector2(58, 34), Vector2(64, 36), Vector2(50, 28)][i]
		a.ground(0, 0, size.x, size.y, Arch.LAWN, "5a7430")
		a.ground(0, size.y / 2 - 3, size.x, 6, Arch.PAVING, "7c7a75", 0.17)
	)
