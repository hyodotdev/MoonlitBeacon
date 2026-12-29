class_name FinisherButton
extends Control

## The finisher's button, over the dash.
##
## It shows what the hero saves up (a sword, a fan, a lantern...) and how many of it there are: one
## notch round the rim each. Grey while there are too few, red and beating from the sixth on, and
## golden with all twelve. A press throws everything that circles the hero.

signal pressed

const FONT: Font = preload("res://assets/third_party/fonts/Galmuri11-Bold-Multilingual.tres")
const RADIUS: float = 22.5
## A finger is heard as a touch and again as the mouse it stands for.
const DEAF_MSEC: int = 160

var pieces: int = 0
var part: float = 0.0
## Which piece is drawn: a name of `StageShots.GUARDS`.
var guard: String = "sword"
var tone: Color = Color(0.5, 0.86, 1.0)

var _pop: float = 0.0
var _no: float = 0.0
var _beat: float = 0.0
var _heard: int = -DEAF_MSEC
var _still := StillPicture.new(self, _paint)


func show_hero(piece: String, colour: Color) -> void:
	guard = piece
	tone = colour
	queue_redraw()


func show_gauge(count: int, share: float) -> void:
	if count == pieces and absf(share - part) < 0.04:
		return
	if count > pieces:
		_pop = 1.0
	pieces = count
	part = share
	queue_redraw()


func is_ready() -> bool:
	return pieces >= Finisher.READY


## Pressed too early, or with nobody in reach.
func refuse() -> void:
	_no = 1.0


func _process(delta: float) -> void:
	if _pop > 0.0:
		_pop = maxf(_pop - delta * 4.0, 0.0)
	_beat = fmod(_beat + delta, 1.0) if is_ready() else 0.0
	var big: float = 1.0 + 0.14 * _pop + (0.05 * sin(_beat * TAU) if is_ready() else 0.0)
	scale = Vector2.ONE * big
	if _no > 0.0:
		_no = maxf(_no - delta * 3.5, 0.0)
	rotation = 0.22 * sin(_no * 18.0) * _no


func _draw() -> void:
	_still.lay(self)


func _paint(page: Node2D) -> void:
	var to: RID = page.get_canvas_item()
	var middle: Vector2 = size * 0.5
	var full: bool = pieces >= Finisher.PIECES
	if is_ready():
		RenderingServer.canvas_item_add_circle(to, middle, RADIUS + 11.0,
			Color(1.0, 0.8, 0.35, 0.3 if full else 0.18), true)
	Paper.piece(to, Cutout.round_piece(middle, RADIUS + 7.0, 6), Paper.INK, 2.2)
	var turn: float = TAU / float(Finisher.PIECES)
	for index in Finisher.PIECES:
		var share: float = 1.0 if index < pieces else (part if index == pieces else 0.0)
		var from: float = -PI * 0.5 + turn * float(index) + 0.06
		_wedge(to, middle, from, turn - 0.12, Color(0.36, 0.31, 0.4))
		if share > 0.04:
			_wedge(to, middle, from, (turn - 0.12) * share,
				Paper.OCHRE if index < pieces else Paper.OCHRE.darkened(0.35))
	var paper: Color = Paper.NIGHT.lightened(0.16)
	if is_ready():
		paper = Paper.OCHRE if full else Paper.VERMILION
	Paper.piece(to, Cutout.round_piece(middle, RADIUS, 9), paper, 0.0)
	var lit: Color = tone.lerp(Color.WHITE, 0.25) if is_ready() else Paper.ASH.darkened(0.12)
	Cutout.charm(to, guard, middle, 1.0, lit, is_ready())
	if pieces > 0:
		_draw_count(page, middle + Vector2(17.0, 18.0))


func _draw_count(page: Node2D, at: Vector2) -> void:
	var text: String = str(pieces)
	Paper.piece(page.get_canvas_item(), Cutout.round_piece(at, 9.0, 4), Paper.PULP, 1.4)
	var wide: float = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12).x
	page.draw_string(FONT, at + Vector2(-wide * 0.5, 4.4), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Paper.INK)


func _wedge(to: RID, middle: Vector2, from: float, span: float, colour: Color) -> void:
	var shape := PackedVector2Array()
	for step in 5:
		shape.append(middle + Vector2.from_angle(from + span * float(step) / 4.0) * (RADIUS + 5.4))
	for step in range(4, -1, -1):
		shape.append(middle + Vector2.from_angle(from + span * float(step) / 4.0) * (RADIUS + 1.4))
	RenderingServer.canvas_item_add_polygon(to, shape, PackedColorArray([colour]))


## The press is taken here and not by the stick that covers the screen (see `dash_button.gd`).
func _gui_input(event: InputEvent) -> void:
	var began: bool = false
	if event is InputEventScreenTouch:
		began = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		began = (event as InputEventMouseButton).pressed
	if not began:
		return
	accept_event()
	var now: int = Time.get_ticks_msec()
	if now - _heard < DEAF_MSEC:
		return
	_heard = now
	pressed.emit()
