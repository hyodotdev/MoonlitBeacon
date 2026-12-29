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
## Embers on their way in: `[from, how far 0..1, gold]`, and how much the last one shook the pot.
var _coming: Array[Array] = []
var _jolt: float = 0.0
const FLIGHT: float = 0.42
const COMING_MOST: int = 8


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
	set_process(ratio > 0.0 or active or not _coming.is_empty())
	queue_redraw()


## An ember picked up in the field flies here, so the eye learns what it is for.
func take_ember(from: Vector2, gold: bool) -> void:
	if _coming.size() >= COMING_MOST:
		_coming.pop_front()
	_coming.append([from, 0.0, gold])
	set_process(true)


func _fly(delta: float) -> void:
	for one: Array in _coming:
		one[1] = float(one[1]) + delta / FLIGHT
		if float(one[1]) >= 1.0:
			_jolt = 1.0
	_coming = _coming.filter(func(one: Array) -> bool: return float(one[1]) < 1.0)
	_jolt = move_toward(_jolt, 0.0, delta * 4.0)
	queue_redraw()


func _process(delta: float) -> void:
	if not _coming.is_empty() or _jolt > 0.0:
		_fly(delta)
	elif _ratio <= 0.0 and not _active:
		set_process(false)
	_redraw_left -= delta
	if _redraw_left <= 0.0:
		_redraw_left = REDRAW_INTERVAL
		_beat += 1
		queue_redraw()


func _draw() -> void:
	var to: RID = get_canvas_item()
	var foot := Vector2(size.x * 0.5, size.y - 1.0 - 3.0 * _jolt)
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
	for one: Array in _coming:
		var part: float = float(one[1])
		var from: Vector2 = one[0]
		# Thrown up in a bow and drawn in at the end.
		var at: Vector2 = from.lerp(bed, part * part) + Vector2(0.0, -46.0 * sin(PI * part))
		var gold: bool = one[2]
		var out: Color = Paper.OCHRE if gold else Cutout.MOONFIRE_OUT
		var tall: float = lerpf(20.0, 11.0, part)
		Cutout.flame(to, at, tall + 3.0, tall * 0.6 + 3.0, _beat, Paper.INK, Paper.INK)
		Cutout.flame(to, at, tall, tall * 0.6, _beat, out, Paper.PULP if gold else Cutout.MOONFIRE_IN)
