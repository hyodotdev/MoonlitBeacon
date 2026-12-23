class_name FinisherCut
extends Control

## The face and the shout that come with a finisher: a slanted band that shoots in from the left and
## is gone again before anybody has to look for a bullet under it.

const TALL: float = 58.0
const WIDE: float = 236.0
const STAY: float = 0.62
const INK: Color = Color(0.09, 0.07, 0.2)

var _face: Texture2D = null
var _text: String = ""
var _tone: Color = Color.WHITE
var _font: Font = null
var _slide: float = 0.0
var _tween: Tween = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	size = Vector2(WIDE, TALL)


func play(face: Texture2D, text: String, tone: Color, font: Font) -> void:
	_face = face
	_text = text
	_tone = tone
	_font = font
	visible = true
	modulate.a = 1.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_move, 0.0, 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(STAY)
	_tween.tween_method(_move, 1.0, 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(hide)


func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false


func _move(share: float) -> void:
	_slide = share
	queue_redraw()


func _draw() -> void:
	var left: float = -(1.0 - _slide) * (WIDE + 24.0)
	_band(left, 7.0, 0.0, INK)
	_band(left, 10.0, 3.0, _tone.darkened(0.35))
	_band(left, 10.0, 7.0, _tone.darkened(0.62))
	if _face != null:
		draw_texture_rect(_face, Rect2(left + 4.0, -14.0, TALL + 14.0, TALL + 14.0), false)
	if _font == null:
		return
	var room: float = WIDE - TALL - 42.0
	var height: int = 21
	while height > 12 and _font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, height).x > room:
		height -= 1
	var at := Vector2(left + TALL + 20.0, TALL * 0.5 + float(height) * 0.36)
	draw_string_outline(_font, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, height, 6, INK)
	draw_string(_font, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, height, Color(1.0, 0.97, 0.86))


func _band(left: float, top: float, inset: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(left - 20.0, top + inset), Vector2(left + WIDE - inset, top + inset),
		Vector2(left + WIDE - 22.0 - inset, TALL - inset), Vector2(left - 20.0, TALL - inset)]), color)
