class_name MenuCord
extends Control
## The braided cord the charms of the title hang on: it comes down from above the picture, is knotted
## between one charm and the next, and ends in a tassel. The whole string swings a little, and
## more when a charm is pulled.

const RED: Color = Color(0.79, 0.24, 0.2)
const DEEP: Color = Color(0.55, 0.13, 0.17)
const GOLD: Color = Color(0.96, 0.75, 0.33)
const THREADS: int = 9
const GROUP: StringName = &"menu_cord"  # `store_capture_probe.gd` calls it by name.

## The charms, from the top.
var _charms: Array[MenuCharm] = []
var _clock: float = 0.0
var _swing: float = 0.0
var _pull: float = 0.0
var _still: bool = false
var _held_to: int = -1


func _ready() -> void:
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for one: Node in get_parent().get_children():
		if one is MenuCharm:
			_charms.append(one)
			(one as MenuCharm).button_down.connect(func() -> void: _pull = 1.0)
	_charms.sort_custom(func(a: MenuCharm, b: MenuCharm) -> bool: return a.offset_top < b.offset_top)
	set_still(bool(Settings.reduced_motion))


func set_still(still: bool) -> void:
	_still = still
	if still:
		_clock = 0.0
		_pull = 0.0
	_hang()


## Hangs still for as long as it is asked to in every frame: a store picture is only taken of a
## screen on which nothing moves between two looks at it.
func hold() -> void:
	_held_to = Engine.get_process_frames() + 2
	if not _still:
		set_still(true)


func _process(delta: float) -> void:
	var still: bool = bool(Settings.reduced_motion) or Engine.get_process_frames() <= _held_to
	if still != _still:
		set_still(still)
	if _still or not is_visible_in_tree():
		return
	_clock += delta
	_pull = move_toward(_pull, 0.0, delta * 1.1)
	_hang()


## Every charm turns about the cord, each a little after the one above it.
func _hang() -> void:
	for index in _charms.size():
		var late: float = float(index) * 0.55
		var turn: float = 0.0 if _still else sin(_clock * 1.3 - late) * 0.014 \
			+ sin(_clock * 11.0 - late * 2.0) * 0.05 * _pull * _pull
		# A hand hung them, so none is quite level.
		_charms[index].rotation = turn + [-0.022, 0.018, -0.012, 0.024, -0.016][index % 5]
	_swing = 0.0 if _still else sin(_clock * 1.3 - 3.0) * 3.0 + sin(_clock * 11.0) * 4.0 * _pull * _pull
	queue_redraw()


func _draw() -> void:
	var last: MenuCharm = null
	var before := Vector2.ZERO
	for one: MenuCharm in _charms:
		if not one.visible:
			continue
		var at: Vector2 = one.position + one.pivot_offset + Vector2(0.0, one.size.y * 0.5) - position
		_braid(Vector2(at.x, -30.0) if last == null else before, at)
		if last != null:
			_knot(before.lerp(at, 0.5), 2.6)
		before = at
		last = one
	if last != null:
		_tassel(before + Vector2(0.0, last.size.y * 0.5))


func _braid(from: Vector2, to: Vector2) -> void:
	draw_line(from + Vector2(1.0, 1.4), to + Vector2(1.0, 1.4), Color(0.05, 0.03, 0.1, 0.35), 3.4, true)
	draw_line(from, to, DEEP, 3.2, true)
	var steps: int = maxi(int(from.distance_to(to) / 3.0), 1)
	for step in steps:
		var at: Vector2 = from.lerp(to, (float(step) + 0.5) / float(steps))
		draw_line(at + Vector2(-1.2, 1.0), at + Vector2(1.2, -1.0), RED.lightened(0.12), 1.3, true)


func _knot(at: Vector2, size_of: float) -> void:
	var shape := PackedVector2Array([at + Vector2(0.0, -1.7) * size_of, at + Vector2(1.9, 0.0) * size_of,
		at + Vector2(0.1, 1.7) * size_of, at + Vector2(-1.8, 0.1) * size_of])
	Paper.piece(get_canvas_item(), shape, RED, 1.0)
	draw_line(shape[0].lerp(shape[1], 0.5), shape[2].lerp(shape[3], 0.5), GOLD, 0.9, true)


func _tassel(from: Vector2) -> void:
	_braid(from + Vector2(0.0, -6.0), from + Vector2(0.0, 8.0))
	_knot(from + Vector2(0.0, 7.0), 3.4)
	var top: Vector2 = from + Vector2(0.0, 13.0)
	var low: Vector2 = top + Vector2(_swing, 27.0)
	for index in THREADS:
		var side: float = float(index) / float(THREADS - 1) - 0.5
		var end: Vector2 = low + Vector2(side * 11.0, -absf(side) * 3.0 + 1.5 * sin(float(index) * 2.4))
		var bend: Vector2 = top.lerp(end, 0.4) + Vector2(side * 4.0, 0.0)
		draw_polyline(PackedVector2Array([top + Vector2(side * 5.0, 0.0), bend, end]),
			RED if index % 2 == 0 else DEEP, 1.7, true)
	Paper.lay(get_canvas_item(), Rect2(top + Vector2(-3.6, -2.0), Vector2(7.2, 6.4)), GOLD, Paper.Edge.CUT, 3, 1.0)
