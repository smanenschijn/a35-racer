class_name Skids
extends RefCounted
## Black tyre marks: a ring buffer of short strips on the road. The oldest one goes when the buffer is full.

const MAX := 700
const STEP := 0.9 # metres per strip

var _mm := MultiMesh.new()
var _next := 0
var _last := {} # wheel key -> [position, time]


func _init(parent: Node3D) -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = quad
	_mm.instance_count = MAX
	_mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/skid.gdshader")
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))
	parent.add_child(node)


func clear() -> void:
	_next = 0
	_last.clear()
	_mm.visible_instance_count = 0


## Call every frame that a tyre slides; `at` is where it touches the road.
func mark(key: String, at: Vector3, strength: float, time: float) -> void:
	var prev: Array = _last.get(key, [])
	if prev.is_empty() or time - float(prev[1]) > 0.15:
		_last[key] = [at, time]
		return
	var from: Vector3 = prev[0]
	var dir := at - from
	var len := dir.length()
	if len < STEP:
		prev[1] = time
		return
	_last[key] = [at, time]
	if len > 6.0: # put back on the road, or a very slow frame
		return
	var fwd := dir / len
	var side := Vector3.UP.cross(fwd).normalized()
	_mm.set_instance_transform(_next, Transform3D(Basis(side * 0.21, fwd.cross(side), fwd * len), (at + from) * 0.5 + Vector3(0, 0.025, 0)))
	_mm.set_instance_custom_data(_next, Color(strength, 0, 0, 0))
	_mm.visible_instance_count = maxi(_mm.visible_instance_count, _next + 1)
	_next = (_next + 1) % MAX
