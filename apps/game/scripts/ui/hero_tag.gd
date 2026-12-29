class_name HeroTag
extends Control

## The hero in the corner of the screen: a face that lives through the night with the player.
##
## No words and no bars. Lanterns on a string are the lives left, the notches round the face are the
## pieces of the finisher, and the red seal is the level, which fills with colour on the way to the
## next one. The face laughs on a streak, is startled by a hit and frowns while one life is left.

const FONT: Font = preload("res://assets/third_party/fonts/Galmuri11-Bold-Multilingual.tres")
const MIDDLE := Vector2(25.0, 27.0)
const RADIUS: float = 19.0
const NOTCH: float = 24.6
## Where the string of lanterns is tied, and the space one lantern takes.
const STRING := Vector2(51.0, 5.0)
const STEP: float = 17.6
const LANTERN: float = 1.24
const SEAL := Vector2(39.0, 41.0)

var lives: int = 5
var health: int = 5
var pieces: int = 0
var part: float = 0.0
var level: int = 1
var progress: float = 0.0

var _faces: Dictionary = {}
var _mood: String = "calm"
var _mood_left: float = 0.0
var _lost: float = 1.0
var _pop: float = 0.0
var _beat: float = 0.0
var _ticks: int = 0
var _still := StillPicture.new(self, _paint)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	size = Vector2(200.0, 60.0)


## Whose face it is. The moods come from the same sheet the story uses.
func show_hero(id: String) -> void:
	_faces.clear()
	for mood: String in ["calm", "laugh", "shock", "angry", "nervous", "smug"]:
		var face: Texture2D = StoryNights.speaker_face(id, mood)
		if face != null:
			_faces[mood] = face
	queue_redraw()


## Pull a face for a while.
func feel(mood: String, seconds: float) -> void:
	_mood = mood
	_mood_left = seconds
	queue_redraw()


func set_lives(count: int) -> void:
	lives = count
	queue_redraw()


func set_health(value: int) -> void:
	if value < health:
		feel("shock", 0.9)
		_lost = 0.0
	health = value
	queue_redraw()


func set_finisher(count: int, share: float) -> void:
	if count == pieces and absf(share - part) < 0.02:
		return
	if count > pieces:
		_pop = 1.0
	pieces = count
	part = share
	queue_redraw()


func set_level(value: int) -> void:
	level = value
	queue_redraw()


func set_progress(share: float) -> void:
	if absf(share - progress) < 0.03:
		return
	progress = share
	queue_redraw()


func settle() -> void:
	_mood_left = 0.0
	_lost = 1.0
	_pop = 0.0
	queue_redraw()


func mood() -> String:
	if _mood_left > 0.0:
		return _mood
	return "nervous" if health <= 1 and lives > 1 else "calm"


func _process(delta: float) -> void:
	if _mood_left > 0.0:
		_mood_left -= delta
		if _mood_left <= 0.0:
			queue_redraw()
	if _lost < 1.0:
		_lost = minf(_lost + delta * 1.7, 1.0)
		queue_redraw()
	if _pop > 0.0:
		_pop = maxf(_pop - delta * 3.4, 0.0)
		queue_redraw()
	if pieces >= Finisher.READY:
		_beat += delta
		if _beat > 0.12:
			_beat = 0.0
			_ticks += 1
			queue_redraw()


func _draw() -> void:
	_still.lay(self)


func _paint(page: Node2D) -> void:
	var to: RID = page.get_canvas_item()
	_draw_string(to)
	_draw_notches(to)
	Paper.piece(to, Cutout.round_piece(MIDDLE, RADIUS + 2.4, 1), Paper.VERMILION, 2.4)
	Paper.piece(to, Cutout.round_piece(MIDDLE, RADIUS, 2), Paper.HANJI, 0.0)
	_draw_face(to)
	_draw_seal(page)


## The head looks out over the edge of the round; the shoulders are cut off by it.
func _draw_face(to: RID) -> void:
	var face: Texture2D = _faces.get(mood(), _faces.get("calm"))
	if face == null:
		return
	var box := Rect2(MIDDLE + Vector2(-23.0, -26.0), Vector2(46.0, 46.0))
	var shape := PackedVector2Array([Vector2(box.position.x, box.position.y), Vector2(box.end.x, box.position.y)])
	for step in 15:
		var turn: float = -0.12 + (PI + 0.24) * float(step) / 14.0
		shape.append(MIDDLE + Vector2(cos(turn) * (RADIUS + 1.0), sin(turn) * (RADIUS - 0.6)))
	var uvs := PackedVector2Array()
	var atlas: AtlasTexture = face as AtlasTexture
	for point: Vector2 in shape:
		var share: Vector2 = (point - box.position) / box.size
		uvs.append((atlas.region.position + share * atlas.region.size) / atlas.atlas.get_size()
			if atlas != null else share)
	RenderingServer.canvas_item_add_polygon(to, shape, PackedColorArray([Color.WHITE]), uvs,
		(atlas.atlas if atlas != null else face).get_rid())


## Notches round the face, one for every piece that circles the hero.
func _draw_notches(to: RID) -> void:
	var turn: float = TAU / float(Finisher.PIECES)
	var full: bool = pieces >= Finisher.READY
	Paper.piece(to, Cutout.round_piece(MIDDLE, NOTCH + 3.4, 8), Paper.INK, 2.2)
	for index in Finisher.PIECES:
		var from: float = -PI * 0.5 + turn * float(index) + 0.05
		var share: float = 1.0 if index < pieces else (part if index == pieces else 0.0)
		_wedge(to, from, turn - 0.1, 0.0, Color(0.36, 0.31, 0.4))
		if share > 0.02:
			var grow: float = _pop * 2.4 if index == pieces - 1 else 0.0
			var tone: Color = Paper.OCHRE if index < pieces else Paper.OCHRE.darkened(0.3)
			if full and index < pieces:
				tone = Paper.OCHRE.lerp(Paper.PULP, 0.45 + 0.35 * sin(float(index) * 1.9 + float(_ticks)))
			_wedge(to, from, (turn - 0.1) * share, grow, tone)


func _wedge(to: RID, from: float, span: float, grow: float, tone: Color) -> void:
	var shape := PackedVector2Array()
	for step in 5:
		shape.append(MIDDLE + Vector2.from_angle(from + span * float(step) / 4.0) * (NOTCH + 1.7 + grow))
	for step in range(4, -1, -1):
		shape.append(MIDDLE + Vector2.from_angle(from + span * float(step) / 4.0) * (NOTCH - 2.6))
	RenderingServer.canvas_item_add_polygon(to, shape, PackedColorArray([tone]))


## A cord from the face to a nail, sagging, and a lantern for every life.
func _draw_string(to: RID) -> void:
	var end := STRING + Vector2(STEP * float(lives) + 3.0, -3.0)
	var cord := PackedVector2Array()
	for step in 13:
		cord.append(_on_cord(STRING + Vector2(-8.0, 2.0), end, float(step) / 12.0))
	RenderingServer.canvas_item_add_polyline(to, cord, PackedColorArray([Paper.INK]), 1.5, true)
	RenderingServer.canvas_item_add_circle(to, end, 1.9, Paper.INK, true)
	for index in lives:
		var share: float = (STEP * (float(index) + 0.5) + 8.0) / (end.x - STRING.x + 8.0)
		var at: Vector2 = _on_cord(STRING + Vector2(-8.0, 2.0), end, share)
		var lean: float = 0.05 * sin(float(index) * 2.3)
		Cutout.lantern(to, at, index < health, lean, 1.0, LANTERN)
		if index == health and _lost < 1.0:
			# The one that went out drops off its string.
			Cutout.lantern(to, at + Vector2(3.0 * _lost, 34.0 * _lost * _lost), true, lean + 1.2 * _lost, 1.0 - _lost, LANTERN)


func _on_cord(from: Vector2, end: Vector2, share: float) -> Vector2:
	return from.lerp(end, share) + Vector2(0.0, 4.0 * share * (1.0 - share) * minf(2.0 + 0.6 * float(lives), 6.0))


## The level, stamped: the seal inks itself from the foot up on the way to the next one.
func _draw_seal(page: Node2D) -> void:
	var to: RID = page.get_canvas_item()
	var text: String = str(level)
	var wide: float = 15.0 if text.length() < 3 else 20.0
	RenderingServer.canvas_item_add_set_transform(to, Transform2D(-0.1, SEAL))
	var box := Rect2(-wide * 0.5, -7.5, wide, 15.0)
	Paper.lay(to, box.grow(1.4), Paper.PULP, Paper.Edge.CUT, 21, 1.4)
	Paper.lay(to, box, Paper.VERMILION.darkened(0.42), Paper.Edge.CUT, 22, 0.0)
	if progress > 0.03:
		var tall: float = box.size.y * progress
		RenderingServer.canvas_item_add_rect(to, Rect2(box.position.x + 0.8, box.end.y - tall, box.size.x - 1.6,
			tall - 0.8), Paper.VERMILION)
	var tall_letter: int = 13 if text.length() < 3 else 11
	var width: float = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall_letter).x
	RenderingServer.canvas_item_add_set_transform(to, Transform2D.IDENTITY)
	page.draw_set_transform(SEAL, -0.1)
	page.draw_string(FONT, Vector2(-width * 0.5, float(tall_letter) * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
		tall_letter, Paper.PULP)
	page.draw_set_transform(Vector2.ZERO)
