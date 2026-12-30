class_name LessonCard
extends Control

## One thing explained, the first time it is met. The night stands still and goes dark, what is being
## talked about lies in a pool of light where it is, and a slip of paper beside it says what it does. A tap
## anywhere and everything goes on from the same moment. Nobody reads a line in the middle of a fight.

signal finished
## The player has heard enough of all of them.
signal enough

const FONT: Font = preload("res://assets/third_party/fonts/Galmuri11-Bold-Multilingual.tres")
const LIGHT: Shader = preload("res://shaders/ui/lesson_light.gdshader")
const WIDE: float = 316.0
const PAD: float = 13.0
const TITLE: int = 18
const BODY: int = 14
const LINE_ROOM: float = 2.0
## A thumb is on its way to the stick when this comes up. It must not put the slip away unread.
const ARM_SECONDS: float = 0.55
const EDGE: float = 14.0
## A small screen is low, and the hero stands in the middle of it.
const EDGE_ABOVE: float = 6.0

var key: String = ""
var _title: String = ""
var _lines: PackedStringArray = PackedStringArray()
var _spots: Array[Rect2] = []
## What a tap on the lit thing does besides putting the slip away: the button that is explained is pressed.
var _press: Callable = Callable()
var _guard: String = "sword"
var _tone: Color = Color.WHITE
var _age: float = 0.0
var _leaving: bool = false
var _sheet: Control = null
var _light: ColorRect = null
var _slip: Control = null


func _init() -> void:
	name = "LessonCard"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_LINEAR


## `spots` are the things to light, in this control's own measure; none is fine.
func open(lesson: String, spots: Array[Rect2], guard: String, tone: Color, press: Callable = Callable()) -> void:
	key = lesson
	_guard = guard
	_tone = tone
	_press = press
	for spot: Rect2 in spots:
		if spot.has_area() and _spots.size() < 2:
			_spots.append(spot)
	_title = Lessons.title(lesson, guard)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_light = ColorRect.new()
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paint := ShaderMaterial.new()
	paint.shader = LIGHT
	_light.material = paint
	add_child(_light)
	_sheet = Control.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)
	_slip = Control.new()
	_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip.draw.connect(_draw_slip)
	add_child(_slip)
	_lines = broken(tr(Lessons.text_of(lesson)), WIDE - PAD * 3.0 - LessonArt.CELL)
	var tall: float = 34.0 + float(_lines.size()) * _line_tall() + 25.0
	_sheet.size = Vector2(WIDE, maxf(tall, LessonArt.CELL + PAD * 2.0))
	_sheet.pivot_offset = _sheet.size * 0.5
	_lay_out()
	resized.connect(_lay_out)
	_sheet.scale = Vector2.ONE * 0.88
	_sheet.modulate.a = 0.0
	var rise: Tween = create_tween().set_parallel()
	rise.tween_method(_shine, 0.0, 1.0, 0.22)
	rise.tween_property(_sheet, "modulate:a", 1.0, 0.16)
	rise.tween_property(_sheet, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _line_tall() -> float:
	return FONT.get_height(BODY) + LINE_ROOM


## `text` in lines no wider than `room`. Korean stays whole between two spaces, and a line that was
## written as one of its own begins a new one.
static func broken(text: String, room: float, tall: int = BODY) -> PackedStringArray:
	var lines := PackedStringArray()
	for part: String in text.split("\n"):
		var paragraph := TextParagraph.new()
		paragraph.width = room
		paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND \
			| TextServer.BREAK_TRIM_EDGE_SPACES
		var kept: String = Words.kept(part)
		paragraph.add_string(kept, FONT, tall)
		for index in paragraph.get_line_count():
			var span: Vector2i = paragraph.get_line_range(index)
			lines.append(Words.plain(kept.substr(span.x, span.y - span.x)).strip_edges())
	return lines


func _shine(there: float) -> void:
	(_light.material as ShaderMaterial).set_shader_parameter("there", there)


func _lay_out() -> void:
	var paint: ShaderMaterial = _light.material as ShaderMaterial
	paint.set_shader_parameter("size", size)
	for index in 2:
		var pool := Vector4.ZERO
		if index < _spots.size():
			# An oval through the corners of the thing, and a little air.
			var half: Vector2 = _spots[index].size * 0.62 + Vector2.ONE * 9.0
			var middle: Vector2 = _spots[index].get_center()
			pool = Vector4(middle.x, middle.y, half.x, half.y)
		paint.set_shader_parameter(["pool_a", "pool_b"][index], pool)
	_sheet.position = place_for(_sheet.size, size, _spots)
	var stop: Rect2 = _stop_rect()
	_slip.position = stop.position
	_slip.size = stop.size


## Where the slip lies: beside what it is about and never on it.
static func place_for(sheet: Vector2, screen: Vector2, spots: Array[Rect2]) -> Vector2:
	var free := Rect2(Vector2(EDGE, EDGE_ABOVE), screen - sheet - Vector2(EDGE, EDGE_ABOVE) * 2.0)
	var middle: Vector2 = free.get_center()
	if spots.is_empty():
		return middle.round()
	var first: Rect2 = spots[0].grow(20.0)
	var at: Vector2 = first.get_center() - sheet * 0.5
	var tries: Array[Vector2] = [
		Vector2(at.x, first.position.y - sheet.y), Vector2(at.x, first.end.y),
		Vector2(first.end.x, at.y), Vector2(first.position.x - sheet.x, at.y),
		middle, Vector2(middle.x, free.position.y), Vector2(middle.x, free.end.y),
		free.position, Vector2(free.end.x, free.position.y), free.end, Vector2(free.position.x, free.end.y),
	]
	var best: Vector2 = middle
	var least: float = INF
	for index in tries.size():
		var spot: Vector2 = tries[index].clamp(free.position, free.end)
		var covers: float = 0.0
		for lit: Rect2 in spots:
			# A row of cards fills the screen; there every pixel beside it counts.
			var air: float = 16.0 if lit.size.x < sheet.x else 8.0
			covers += Rect2(spot, sheet).intersection(lit.grow(air)).get_area()
		# Nearer to the middle is easier to read, so of two free places that one.
		var worth: float = covers * 100.0 + spot.distance_to(middle) * 0.5 + spot.distance_to(at) * 0.35
		if worth < least:
			least = worth
			best = spot
	return best.round()


func _process(delta: float) -> void:
	_age += delta
	_sheet.queue_redraw()
	_slip.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.is_pressed():
		accept_event()
		tap(event.position)


func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		put_away()


func tap(at: Vector2) -> void:
	if _leaving or _age < ARM_SECONDS:
		return
	if Rect2(_slip.position, _slip.size).grow(5.0).has_point(at):
		enough.emit()
		put_away()
		return
	var pressed: bool = _press.is_valid() and not _spots.is_empty() and _spots[0].grow(8.0).has_point(at)
	put_away()
	if pressed:
		finished.connect(_press, CONNECT_ONE_SHOT)


## Away with it, and on with the night.
func put_away() -> void:
	if _leaving or _age < ARM_SECONDS:
		return
	_leaving = true
	var away: Tween = create_tween().set_parallel()
	away.tween_method(_shine, 1.0, 0.0, 0.16)
	away.tween_property(_sheet, "modulate:a", 0.0, 0.12)
	away.tween_property(_sheet, "scale", Vector2.ONE * 0.94, 0.16)
	away.chain().tween_callback(func() -> void:
		queue_free()
		finished.emit())


func _stop_rect() -> Rect2:
	var wide: float = FONT.get_string_size(tr("LESSON_ENOUGH"), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12).x + 22.0
	var rect := Rect2(Vector2(EDGE, size.y - 40.0), Vector2(wide, 27.0))
	for lit: Rect2 in _spots + ([Rect2(_sheet.position, _sheet.size)] as Array[Rect2]):
		if lit.intersects(rect):
			rect.position.x = size.x - wide - EDGE
	return rect


func _draw_sheet() -> void:
	var to: RID = _sheet.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(to, Transform2D(-0.014, Vector2(-1.0, 3.0)))
	Paper.lay(to, Rect2(Vector2(-3.0, -1.0), _sheet.size + Vector2(5.0, 3.0)), Paper.OCHRE, Paper.Edge.CUT, 14, 3.0)
	RenderingServer.canvas_item_add_set_transform(to, Transform2D.IDENTITY)
	Paper.lay(to, Rect2(Vector2.ZERO, _sheet.size), Paper.HANJI, Paper.Edge.TORN, 17, 1.6)
	LessonArt.paint(_sheet, key, Vector2(PAD + LessonArt.CELL * 0.5, _sheet.size.y * 0.5 - 2.0), _age, _guard, _tone)
	var left: float = PAD * 2.0 + LessonArt.CELL
	var room: float = _sheet.size.x - left - PAD
	var tall: int = TITLE
	while tall > 12 and FONT.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x > room:
		tall -= 1
	_sheet.draw_string(FONT, Vector2(left, 25.0), _title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall, Paper.VERMILION.darkened(0.12))
	for index in _lines.size():
		_sheet.draw_string(FONT, Vector2(left, 45.0 + float(index) * _line_tall()), _lines[index],
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, BODY, Paper.INK)
	if _age >= ARM_SECONDS and not _leaving:
		var go: String = tr("LESSON_GO_ON")
		var wide: float = FONT.get_string_size(go, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12).x
		_sheet.draw_string(FONT, Vector2(_sheet.size.x - PAD - wide, _sheet.size.y - 9.0), go, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			12, Color(Paper.INK, 0.55 + 0.35 * sin(_age * 4.0)))


## The way out for whoever knows all this already.
func _draw_slip() -> void:
	if _leaving or _age < ARM_SECONDS:
		return
	var to: RID = _slip.get_canvas_item()
	Paper.lay(to, Rect2(Vector2.ZERO, _slip.size), Paper.STRAW, Paper.Edge.CUT, 21, 1.6)
	_slip.draw_string(FONT, Vector2(11.0, 18.0), tr("LESSON_ENOUGH"), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Paper.INK)
