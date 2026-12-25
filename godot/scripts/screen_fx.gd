class_name ScreenFx
extends CanvasLayer
## The picture itself reacts: nitro pulls it towards the edges, slow motion cools it down and starts with a shock ring, a
## hard knock splits the colours. Sits under the HUD and is switched off entirely while nothing happens.

var _mat := ShaderMaterial.new()
var _rect := ColorRect.new()
var _boost := 0.0
var _slow := 0.0
var _hit := 0.0
var _wave := -1.0
var _was_slow := false


func _init(phone: bool) -> void:
	layer = 1
	_mat.shader = load("res://shaders/screen_fx.gdshader")
	_mat.set_shader_parameter("taps", 5 if phone else 9)
	_rect.material = _mat
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.visible = false
	add_child(_rect)


## 0..1: how hard the player was hit.
func knock(strength: float) -> void:
	_hit = maxf(_hit, clampf(strength, 0.0, 1.0))


func ring() -> void:
	_wave = 0.0


func update(dt: float, nitro: bool, slow: bool) -> void:
	_boost = move_toward(_boost, 1.0 if nitro else 0.0, dt * (4.0 if nitro else 2.5))
	_slow = move_toward(_slow, 1.0 if slow else 0.0, dt * 5.0)
	_hit *= exp(-dt * 7.0)
	if slow and not _was_slow:
		ring()
	_was_slow = slow
	if _wave >= 0.0:
		_wave += dt * 2.2
		if _wave > 1.4:
			_wave = -1.0
	_rect.visible = _boost > 0.01 or _slow > 0.01 or _hit > 0.03 or _wave >= 0.0
	if _rect.visible:
		_mat.set_shader_parameter("boost", _boost)
		_mat.set_shader_parameter("slow", _slow)
		_mat.set_shader_parameter("hit", _hit)
		_mat.set_shader_parameter("wave", _wave)
