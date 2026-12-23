class_name MoonfireGauge
extends Control

## The pot the embers are gathered in. The fire in it grows with every ember, turns into moonfire
## when it breaks out, and burns gold while a beacon holds it there.

const REDRAW_INTERVAL: float = 1.0 / 8.0
const TALL: float = 17.0

var _ratio: float = 0.0
var _active: bool = false
var _locked: bool = false
var _beat: int = 0
var _redraw_left: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(34.0, 40.0)


func _ready() -> void:
	set_process(_ratio > 0.0 or _active)


## Applies charge plus the current active and locked states in one call.
func set_state(ratio: float, active: bool, locked: bool) -> void:
	var next_ratio: float = clampf(ratio, 0.0, 1.0)
	if is_equal_approx(_ratio, next_ratio) \
			and _active == active and _locked == locked:
		return
	_ratio = next_ratio
	_active = active
	_locked = locked
	set_process(ratio > 0.0 or active)
	queue_redraw()


func _process(delta: float) -> void:
	_redraw_left -= delta
	if _redraw_left <= 0.0:
		_redraw_left = REDRAW_INTERVAL
		_beat += 1
		queue_redraw()


func _draw() -> void:
	var to: RID = get_canvas_item()
	var foot := Vector2(size.x * 0.5, size.y - 1.0)
	var bed: Vector2 = foot + Vector2(0.0, -12.0)
	if _ratio > 0.0 or _active:
		var tall: float = 4.0 + TALL * _ratio + (4.0 if _active else 0.0)
		var wide: float = 8.0 + 9.0 * _ratio
		var out: Color = Cutout.FLAME_OUT
		var inside: Color = Cutout.FLAME_IN
		if _locked:
			out = Paper.OCHRE
			inside = Paper.PULP
		elif _active:
			out = Cutout.MOONFIRE_OUT
			inside = Cutout.MOONFIRE_IN
		if _active or _locked:
			RenderingServer.canvas_item_add_circle(to, bed + Vector2(0.0, -8.0), 17.0, Color(out, 0.2), true)
		Cutout.flame(to, bed, tall + 1.6, wide + 2.4, _beat, Paper.INK, Paper.INK)
		Cutout.flame(to, bed, tall, wide, _beat, out, inside)
	Cutout.pot(to, foot)
