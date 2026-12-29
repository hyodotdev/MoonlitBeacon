class_name MapGuide
extends Control

## The small map held up large, once, before the first walk: here you are, there is the fire, this is
## the way. It is the map itself and not a picture of one, so what blinks here blinks in the corner,
## and when it is put away it goes to that corner before the eyes of the player.

signal finished

const BIG: float = 2.2
const PAD: float = 15.0
const HEAD: float = 34.0
const FOOT: float = 40.0
const DIM: Color = Color(0.05, 0.04, 0.1, 0.62)
const FONT: Font = preload("res://assets/third_party/fonts/Galmuri11-Bold-Multilingual.tres")
## The thumb that walked in here is still on the glass. It must not put the map away unread.
const ARM_SECONDS: float = 0.7
const PUT_AWAY: float = 0.45

var _sheet: Control = null
var _corner := Rect2()
var _age: float = 0.0
var _leaving: bool = false
var _dim: float = 0.0:
	set(value):
		_dim = value
		queue_redraw()


func _init() -> void:
	name = "MapGuide"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_LINEAR


## Hold up what `small` shows of `room`. `corner` is where it lies on the screen.
func open(small: Minimap, room: Room, corner: Rect2) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_corner = corner
	get_tree().paused = true
	_sheet = Control.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.size = Vector2(Minimap.WIDE * BIG + PAD * 2.0, HEAD + Minimap.TALL * BIG + FOOT)
	_sheet.pivot_offset = _sheet.size * 0.5
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)
	var map := Minimap.new()
	_sheet.add_child(map)
	map.position = Vector2(PAD, HEAD)
	map.scale = Vector2.ONE * BIG
	map.show_room(room)
	map.hero_name = tr("MAP_ME")
	for mark: Dictionary in small.marks:
		var one: Dictionary = mark.duplicate()
		if one.get("wanted", false):
			one["name"] = tr("MAP_BEACON")
			map.marks.append(one)
	map.follow(small.hero, small.view)
	_place()
	resized.connect(_place)
	_sheet.scale = Vector2.ONE * 0.86
	_sheet.modulate.a = 0.0
	var rise: Tween = create_tween().set_parallel()
	rise.tween_property(self, "_dim", 1.0, 0.25)
	rise.tween_property(_sheet, "modulate:a", 1.0, 0.18)
	rise.tween_property(_sheet, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _place() -> void:
	if not _leaving:
		_sheet.position = ((size - _sheet.size) * 0.5 - Vector2(0.0, 10.0)).round()


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.is_pressed():
		accept_event()
		put_away()


func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		put_away()


## To its corner, and on with the night.
func put_away() -> void:
	if _leaving or _age < ARM_SECONDS:
		return
	_leaving = true
	var away: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	away.tween_property(self, "_dim", 0.0, PUT_AWAY)
	away.tween_property(_sheet, "scale", Vector2.ONE * (_corner.size.x / _sheet.size.x), PUT_AWAY)
	away.tween_property(_sheet, "position", _corner.get_center() - _sheet.size * 0.5, PUT_AWAY)
	away.chain().tween_property(_sheet, "modulate:a", 0.0, 0.12)
	away.chain().tween_callback(func() -> void:
		finished.emit()
		queue_free())


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(DIM, DIM.a * _dim))
	if _age < ARM_SECONDS or _leaving:
		return
	var beat: float = 0.72 + 0.28 * sin(_age * 4.0)
	_write(self, tr("MAP_GUIDE_TAP"), Vector2(size.x * 0.5, _sheet.position.y + _sheet.size.y + 21.0), 15,
		size.x - 40.0, Color(1.0, 0.94, 0.76, beat))


func _draw_sheet() -> void:
	var to: RID = _sheet.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(to, Transform2D(0.018, Vector2(2.0, -3.0)))
	Paper.lay(to, Rect2(Vector2(-3.0, 0.0), _sheet.size + Vector2(4.0, 3.0)), Paper.OCHRE, Paper.Edge.CUT, 12, 3.0)
	RenderingServer.canvas_item_add_set_transform(to, Transform2D.IDENTITY)
	Paper.lay(to, Rect2(Vector2.ZERO, _sheet.size), Paper.HANJI, Paper.Edge.TORN, 9, 1.6)
	var middle: float = _sheet.size.x * 0.5
	var room: float = _sheet.size.x - PAD * 2.0
	_write(_sheet, tr("MAP_GUIDE_TITLE"), Vector2(middle, 23.0), 18, room, Paper.INK)
	_write(_sheet, tr("MAP_GUIDE_LINE"), Vector2(middle, _sheet.size.y - 15.0), 13, room, Paper.INK)


## One line round `at`, as large as it fits.
func _write(on: Control, text: String, at: Vector2, tall: int, room: float, ink: Color) -> void:
	while tall > 9 and FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x > room:
		tall -= 1
	var wide: float = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x
	on.draw_string(FONT, at - Vector2(wide * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall, ink)
