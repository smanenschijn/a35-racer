class_name Mirror
extends Node
## The wet road as a planar mirror: a second camera under the asphalt, at reduced size, whose picture the road shader looks
## up. Only runs in stages with a wet road. When the device can't keep up it steps down (main.gd) and the shader falls back
## on a computed reflection of the sky; phone browsers never get the mirror.

const ROAD_LAYER := 1 << 18      # the road itself, left out of its own image
const SMALL_LAYER := 1 << 17     # grass, debris, mist: never missed in a reflection
const SUN_LAYER := 1 << 16       # the mirror's own sun (main.gd)

var camera: Camera3D
var mats: Array = []
var on := false
## 0 every frame, 1 smaller and every other frame, 2 off.
var level := 0

var _vp: SubViewport
var _cam: Camera3D
var _env: Environment
var _src: Environment
var _tick := 0
var _wanted := false


func _init(p_camera: Camera3D, p_env: Environment, p_mats: Array) -> void:
	camera = p_camera
	_src = p_env
	mats = p_mats
	camera.cull_mask = 0xFFFFF & ~SUN_LAYER
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		level = 2
	elif OS.has_feature("mobile") or OS.has_feature("web"):
		level = 1


func use(wet: bool) -> void:
	_wanted = wet
	_apply()


## The device is too slow: one step down. False when there is nothing left to give up.
func step_down() -> bool:
	if not on or level >= 2:
		return false
	level += 1
	_apply()
	return true


func _apply() -> void:
	on = _wanted and level < 2 and DisplayServer.get_name() != "headless"
	if on and _vp == null:
		_build()
	if _vp:
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("mirror", 1.0 if on else 0.0)
		if on:
			m.set_shader_parameter("refl_tex", _vp.get_texture())
	if on:
		_env.background_energy_multiplier = _src.background_energy_multiplier
		_env.ambient_light_energy = _src.ambient_light_energy
		_env.ambient_light_color = _src.ambient_light_color
		_env.fog_light_color = _src.fog_light_color
		_env.fog_depth_begin = _src.fog_depth_begin
		_env.fog_depth_end = _src.fog_depth_end


func _build() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(640, 360)
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.mesh_lod_threshold = 4.0
	_vp.positional_shadow_atlas_size = 0
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.cull_mask = 0xFFFFF & ~(ROAD_LAYER | SMALL_LAYER)
	_cam.rotation_order = EULER_ORDER_YXZ
	_cam.near = 1.0
	_cam.far = 420.0
	_vp.add_child(_cam)
	_env = _src.duplicate()
	_env.glow_enabled = false
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.adjustment_enabled = false
	_cam.environment = _env


## Put the mirror camera where your eye would be under the road. The shader looks the image up with this camera's own
## matrix, so it stays in place when the mirror runs at half the frame rate.
func update(plane_y: float) -> void:
	if not on:
		return
	_tick += 1
	if level == 1 and _tick % 2 == 0:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var px := get_window().size
	var k := 0.5 if level == 0 else 0.34
	var want := Vector2i(clampi(int(px.x * k), 64, 1280), clampi(int(px.y * k), 64, 720))
	if (want - _vp.size).length() > 8:
		_vp.size = want
	var gp := camera.global_position
	var r := camera.global_rotation
	_cam.global_position = Vector3(gp.x, 2.0 * plane_y - gp.y, gp.z)
	_cam.rotation = Vector3(-r.x, r.y, -r.z)
	_cam.fov = minf(camera.fov * 1.08, 120.0)
	var proj := Projection.create_perspective(_cam.fov, float(px.x) / maxf(1.0, px.y), _cam.near, _cam.far)
	var m := proj * Projection(_cam.global_transform.affine_inverse())
	for mat: ShaderMaterial in mats:
		mat.set_shader_parameter("refl_vp", m)
