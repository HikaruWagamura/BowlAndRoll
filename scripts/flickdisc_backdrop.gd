extends TextureRect

## The live green, full screen, graded so type reads on it.
## Each screen asks for its own grade and the picture eases across to it.

const SHADER := preload("res://shaders/menu_backdrop.gdshader")

var _mat: ShaderMaterial
var _now := {"soft": 0.0, "shade": 1.0, "shade_top": 0.4, "shade_low": 0.9, "low_from": 0.5}
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material = _mat
	set_anchors_preset(Control.PRESET_FULL_RECT)


func grade(want: Dictionary, secs: float = 0.45) -> void:
	if _tween != null:
		_tween.kill()
	if secs <= 0.0 or not is_inside_tree():
		_apply(want)
		return
	var from := _now.duplicate()
	_tween = create_tween()
	_tween.tween_method(func(k: float) -> void:
		var mix := {}
		for key in want.keys():
			mix[key] = lerpf(float(from.get(key, 0.0)), float(want[key]), k)
		_apply(mix)
	, 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## A quick blink to black, for a change of rink.
func blink(change: Callable) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void: _apply({"shade": v}), float(_now["shade"]), 1.0, 0.13)
	_tween.tween_callback(change)
	_tween.tween_interval(0.05)
	_tween.tween_method(func(v: float) -> void: _apply({"shade": v}), 1.0, 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _apply(values: Dictionary) -> void:
	for key in values.keys():
		_now[key] = float(values[key])
		_mat.set_shader_parameter(str(key), float(values[key]))
