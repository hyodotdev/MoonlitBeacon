class_name MoonfireGauge
extends Control

## The row of ten moonlight lamps that moon embers fill.
##
## Cell count reads at a glance in combat instead of a number. Active is blue;
## beacon-locked pulses gold so the held reward is obvious.

const CELL_COUNT: int = 10
const CELL_SIZE: Vector2 = Vector2(9, 8)
const CELL_GAP: int = 2
const NATURAL_SIZE: Vector2 = Vector2(116, 16)

const TRACK: Color = Color(0.227, 0.137, 0.125)
const EMPTY: Color = Color(0.2, 0.22, 0.4)
const MOON_BLUE: Color = Color(0.33, 0.76, 1.0, 1.0)
const MOON_GOLD: Color = Color(1.0, 0.75, 0.25, 1.0)
const REDRAW_INTERVAL: float = 1.0 / 15.0

var _ratio: float = 0.0
var _active: bool = false
var _locked: bool = false
var _pulse: float = 0.0
var _redraw_left: float = 0.0
var _brush: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	custom_minimum_size = NATURAL_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(_active or _locked)
	queue_redraw()


## Applies charge plus the current active and locked states in one call.
func set_state(ratio: float, active: bool, locked: bool) -> void:
	var next_ratio: float = clampf(ratio, 0.0, 1.0)
	if is_equal_approx(_ratio, next_ratio) \
			and _active == active and _locked == locked:
		return
	_ratio = next_ratio
	_active = active
	_locked = locked
	set_process(active or locked)
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta * (7.0 if _locked else 5.0)
	_redraw_left -= delta
	if _redraw_left <= 0.0:
		_redraw_left += REDRAW_INTERVAL
		queue_redraw()


func _draw() -> void:
	var total_width: float = (CELL_SIZE.x + CELL_GAP) * CELL_COUNT - CELL_GAP
	var start: Vector2 = Vector2((size.x - total_width) * 0.5, (size.y - CELL_SIZE.y) * 0.5)
	var beat: float = 0.5 + 0.5 * sin(_pulse)
	var tone: Color = MOON_GOLD if _locked else MOON_BLUE
	var frame: Rect2 = Rect2(start, Vector2(total_width, CELL_SIZE.y)).grow(3.0)
	if _active or _locked:
		_pill(frame.grow(2.0), Color(tone, 0.25 + 0.35 * beat))
		tone = tone.lerp(Color.WHITE, 0.35 * beat)
	_pill(frame, TRACK)
	for i in CELL_COUNT:
		var cell := Rect2(start + Vector2(i * (CELL_SIZE.x + CELL_GAP), 0.0), CELL_SIZE)
		var amount: float = clampf(_ratio * float(CELL_COUNT) - float(i), 0.0, 1.0)
		_pill(cell, EMPTY.lerp(tone, amount))
		if amount > 0.0:
			draw_line(cell.position + Vector2(3.0, 2.2), cell.position + Vector2(CELL_SIZE.x - 3.0, 2.2),
				Color(1.0, 1.0, 1.0, 0.7 * amount), 1.2, true)


## A bar with round ends.
func _pill(rect: Rect2, color: Color) -> void:
	_brush.bg_color = color
	_brush.set_corner_radius_all(int(rect.size.y * 0.5))
	draw_style_box(_brush, rect)
