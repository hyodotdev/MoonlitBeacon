class_name LessonBook
extends Control

## "How to play", opened from the pause: every lesson (`Lessons.ORDER`) once more, six to a page, for
## whoever tapped one away too soon or waved them all off.

signal closed

const FONT: Font = preload("res://assets/third_party/fonts/Galmuri11-Bold-Multilingual.tres")
## A guardian that sits down is told with the guardian, and whoever opens this has walked: three full pages.
static var LESSONS: Array[String] = Lessons.ORDER.filter(func(key: String) -> bool: return key not in ["move", "break"])
const COLUMNS: int = 2
const ROWS: int = 3
const SHEET: Vector2 = Vector2(748.0, 332.0)
const HEAD: float = 40.0
const FOOT: float = 38.0

var guard: String = "sword"
var tone: Color = Color(0.5, 0.86, 1.0)
var page: int = 0
var _sheet: Control = null
var _back: Button = null
var _on: Button = null
var _close: Button = null
var _clock: float = 0.0


static func pages() -> int:
	return ceili(float(LESSONS.size()) / float(COLUMNS * ROWS))


func _init() -> void:
	name = "LessonBook"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_LINEAR


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet = Control.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.size = SHEET
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)
	_back = _button("<", "steel", 44.0, func() -> void: turn(-1))
	_close = _button(tr("LESSON_BOOK_CLOSE"), "ember", 120.0, close)
	_on = _button(">", "steel", 44.0, func() -> void: turn(1))
	resized.connect(_place)
	_place()
	turn(0)


func _button(text: String, kind: String, wide: float, call: Callable) -> Button:
	var button := WorldButton.new()
	button.kind = kind
	button.text = text
	button.size = Vector2(wide, 27.0)
	button.custom_minimum_size = button.size
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(call)
	add_child(button)
	return button


func _place() -> void:
	_sheet.position = ((size - SHEET) * 0.5).round()
	var line: float = _sheet.position.y + SHEET.y - 33.0
	_close.position = Vector2(size.x * 0.5 - _close.size.x * 0.5, line)
	_back.position = Vector2(_close.position.x - 60.0, line)
	_on.position = Vector2(_close.position.x + _close.size.x + 16.0, line)
	queue_redraw()


func turn(by: int) -> void:
	page = clampi(page + by, 0, pages() - 1)
	_back.disabled = page == 0
	_on.disabled = page == pages() - 1


func close() -> void:
	closed.emit()
	queue_free()


func _process(delta: float) -> void:
	_clock += delta
	_sheet.queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.1, 0.72))


func _draw_sheet() -> void:
	var to: RID = _sheet.get_canvas_item()
	Paper.lay(to, Rect2(Vector2(-4.0, -2.0), SHEET + Vector2(7.0, 5.0)), Paper.OCHRE, Paper.Edge.CUT, 31, 3.0)
	Paper.lay(to, Rect2(Vector2.ZERO, SHEET), Paper.HANJI, Paper.Edge.TORN, 33, 1.6)
	_sheet.draw_string(FONT, Vector2(22.0, 28.0), tr("LESSON_BOOK"), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 19, Paper.INK)
	var at: String = "%d / %d" % [page + 1, pages()]
	var wide: float = FONT.get_string_size(at, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13).x
	_sheet.draw_string(FONT, Vector2(SHEET.x - 24.0 - wide, 26.0), at, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Paper.INK_SOFT)
	var cell := Vector2((SHEET.x - 32.0) / float(COLUMNS), (SHEET.y - HEAD - FOOT) / float(ROWS))
	for index in COLUMNS * ROWS:
		var number: int = page * COLUMNS * ROWS + index
		if number >= LESSONS.size():
			return
		_draw_lesson(LESSONS[number], Rect2(Vector2(16.0, HEAD) + cell * Vector2(index % COLUMNS, index / COLUMNS), cell))


func _draw_lesson(key: String, cell: Rect2) -> void:
	_sheet.draw_set_transform(Vector2.ZERO)
	LessonArt.paint(_sheet, key, cell.position + Vector2(37.0, cell.size.y * 0.5), _clock, guard, tone)
	var left: float = cell.position.x + 74.0
	var room: float = cell.size.x - 74.0 - 10.0
	_fit(Lessons.title(key, guard), Vector2(left, cell.position.y + 18.0), 15, room, Paper.VERMILION.darkened(0.12))
	var tall: int = 12
	var lines: PackedStringArray = LessonCard.broken(tr(Lessons.text_of(key)), room, tall)
	while tall > 9 and float(lines.size()) * (FONT.get_height(tall) + 1.0) > cell.size.y - 24.0:
		tall -= 1
		lines = LessonCard.broken(tr(Lessons.text_of(key)), room, tall)
	for index in lines.size():
		_sheet.draw_string(FONT, Vector2(left, cell.position.y + 34.0 + float(index) * (FONT.get_height(tall) + 1.0)),
			lines[index], HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall, Paper.INK)


func _fit(text: String, at: Vector2, tall: int, room: float, ink: Color) -> void:
	while tall > 10 and FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x > room:
		tall -= 1
	_sheet.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall, ink)
