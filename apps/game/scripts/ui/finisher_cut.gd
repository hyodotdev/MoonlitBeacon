class_name FinisherCut
extends Control

## The face and the shout that come with a finisher: a strip of dyed paper that shoots in from the left
## with one pull of the brush over it, and is gone again before anybody has to look for a bullet under it.

const TALL: float = 58.0
const WIDE: float = 236.0
const STAY: float = 0.62

var _face: Texture2D = null
var _text: String = ""
var _tone: Color = Color.WHITE
var _font: Font = null
var _slide: float = 0.0
var _tween: Tween = null
## How grand it is: the `show` of `BladeStorm.STYLES`.
var _rank: int = 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	size = Vector2(WIDE, TALL)


func play(face: Texture2D, text: String, tone: Color, font: Font, rank: int = 0) -> void:
	_rank = rank
	scale = Vector2.ONE * (1.0 + 0.05 * float(rank))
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
	var to: RID = get_canvas_item()
	if _rank >= 3:
		_strip(to, left, 1.0, WIDE + 18.0, Paper.OCHRE, 3.0)
	_strip(to, left, 5.0, WIDE + 9.0, Paper.PULP, 3.0)
	_strip(to, left, 9.0, WIDE, Color.from_hsv(_tone.h, clampf(_tone.s * 1.1, 0.0, 0.72), minf(_tone.v, 0.66)), 0.0)
	Paper.stroke(to, Vector2(left + 52.0, TALL * 0.55), Vector2(left + WIDE - 30.0, TALL * 0.5), TALL * 0.5,
		Color(Paper.INK, 0.8), 3)
	if _face != null:
		draw_texture_rect(_face, Rect2(left + 4.0, -14.0, TALL + 14.0, TALL + 14.0), false)
	# Cut stars for the dearest, one for each step beyond the shield.
	for star in maxi(_rank - 3, 0) * 3:
		var points := PackedVector2Array()
		var at_star := Vector2(left + 96.0 + 24.0 * float(star), 7.0 if star % 2 == 0 else TALL - 5.0)
		for step in 10:
			points.append(at_star + Vector2.from_angle(TAU * float(step) / 10.0 + 0.3 * float(star))
				* ((5.4 if star % 3 == 0 else 4.0) if step % 2 == 0 else 2.0))
		Paper.piece(to, points, Paper.OCHRE, 1.0)
	if _font == null:
		return
	var room: float = WIDE - TALL - 42.0
	var height: int = 24
	while height > 12 and _font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, height).x > room:
		height -= 1
	var at := Vector2(left + TALL + 16.0, TALL * 0.52 + float(height) * 0.36)
	draw_string(_font, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, height, Paper.PULP)


## A long strip, torn off slantwise at its end.
func _strip(to: RID, left: float, top: float, wide: float, dye: Color, lift: float) -> void:
	var shape := PackedVector2Array([Vector2(left - 24.0, top + 1.0), Vector2(left + wide * 0.45, top - 1.4),
		Vector2(left + wide, top + 0.6)])
	var ragged: Array[float] = [3.0, -2.0, 4.0, -1.0, 2.5, -2.5]
	for step in ragged.size():
		var down: float = float(step + 1) / float(ragged.size() + 1)
		shape.append(Vector2(left + wide - 24.0 * down + ragged[step], lerpf(top, TALL - 3.0, down)))
	shape.append_array([Vector2(left + wide - 24.0, TALL - top * 0.5), Vector2(left + wide * 0.4, TALL - top * 0.5 + 1.6),
		Vector2(left - 24.0, TALL - top * 0.5 - 0.6)])
	Paper.piece(to, shape, dye, lift)
