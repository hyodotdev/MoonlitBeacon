class_name StageSmall
extends StageModel
## One small spirit. It behaves like any other figure but has no mesh of its own: its
## `StageCrowd` draws it together with all others of its kind.

var _crowd: StageCrowd = null
var _beat: float = 0.0
var _leaning: Transform3D = Transform3D.IDENTITY


static func one_of(crowd: StageCrowd) -> StageSmall:
	var figure := StageSmall.new()
	figure._crowd = crowd
	figure._beat = randf() * TAU
	figure.girth = crowd.girth
	figure.middle = crowd.middle
	return figure


func settle_lean(roll: float = 0.0) -> void:
	_leaning = Transform3D(leaning(roll), Vector3.ZERO)


func tumble(roll: float) -> void:
	_leaning = _tumbling(roll)


func set_shown(value: float) -> void:
	visible = value > 0.01
	_shown = value


func set_flash(color: Color) -> void:
	_flash = color


func set_tint(color: Color) -> void:
	_tint = color


func draw() -> void:
	if visible:
		_crowd.put(transform * _leaning, _tint, _shown, _flash.a, _beat)
