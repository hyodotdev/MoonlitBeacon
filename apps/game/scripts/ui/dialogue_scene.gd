extends Control

## Visual-novel style dialogue. Bust on the left, nameplate and box below.
##
## Role differs from a combat one-liner (`voice_panel.gd`). That is a muttered
## aside **during play**, so it does not freeze the screen. This scene opens
## only where **the story advances**, and it pauses the game while open — do
## not make people read while their hands are busy.
##
## It opens when a cycle rolls over. That moment is already paused for the
## loot panel, so nothing extra is cut.

signal finished

## Typewriter speed (characters per second). Tap before it finishes and it completes at once.
const TYPE_SPEED: float = 42.0
## Blip every this many characters. One per letter is 42 times a second and hurts.
const BLIP_EVERY: int = 3
## Jitter pitch by this much. The same sound on repeat sounds like a machine talking.
const BLIP_PITCH_SPREAD: float = 0.14
## What the shoulders do when a face changes: `[scale, turn, seconds]` one after another, ending
## where they began.
const GESTURES: Dictionary = {
	"calm": [[Vector2(1.02, 0.98), 0.0, 0.07], [Vector2.ONE, 0.0, 0.1]],
	"laugh": [[Vector2(1.05, 0.93), 0.0, 0.07], [Vector2(0.98, 1.05), 0.0, 0.08],
		[Vector2(1.04, 0.95), 0.0, 0.07], [Vector2(0.99, 1.03), 0.0, 0.08], [Vector2.ONE, 0.0, 0.08]],
	"shock": [[Vector2(1.1, 0.82), 0.0, 0.05], [Vector2(0.9, 1.16), 0.0, 0.08],
		[Vector2(1.03, 0.97), 0.0, 0.08], [Vector2.ONE, 0.0, 0.1]],
	"cry": [[Vector2(1.03, 0.94), -0.03, 0.12], [Vector2(1.0, 0.98), 0.03, 0.12],
		[Vector2(1.02, 0.95), -0.02, 0.12], [Vector2.ONE, 0.0, 0.12]],
	"angry": [[Vector2(1.08, 1.04), -0.04, 0.05], [Vector2(1.08, 1.04), 0.04, 0.05],
		[Vector2(1.06, 1.03), -0.03, 0.05], [Vector2(1.04, 1.02), 0.03, 0.05], [Vector2.ONE, 0.0, 0.08]],
	"nervous": [[Vector2(0.96, 1.0), -0.02, 0.04], [Vector2(0.96, 1.0), 0.02, 0.04],
		[Vector2(0.97, 1.0), -0.02, 0.04], [Vector2(0.98, 1.0), 0.02, 0.04], [Vector2.ONE, 0.0, 0.08]],
	"smug": [[Vector2(1.03, 1.02), 0.06, 0.14], [Vector2(1.03, 1.02), 0.06, 0.12], [Vector2.ONE, 0.0, 0.14]],
	"think": [[Vector2(1.0, 1.02), -0.05, 0.16], [Vector2(1.0, 1.02), -0.05, 0.1], [Vector2.ONE, 0.0, 0.16]],
}

@onready var _dim: ColorRect = $Dim
@onready var _box: Panel = $Box
@onready var _bust: TextureRect = $Bust
@onready var _name_plate: Panel = $Box/NamePlate
@onready var _name_label: Label = $Box/NamePlate/Name
@onready var _text: Label = $Box/Text
@onready var _hint: Label = $Box/Hint
@onready var _skip: Button = $Skip
@onready var _blip: AudioStreamPlayer = $Blip

## What is being said: `{speaker, mood, text}` in order. A plain line has no speaker and keeps
## whoever `play()` was given.
var _lines: Array[Dictionary] = []
## Leave the game paused when the last line closes, because another full screen follows at once.
var _hold_pause: bool = false
var _index: int = 0
var _typed: float = 0.0
var _typing: bool = false
var _blipped: int = 0
var _open: bool = false
## The faces of this conversation, loaded before its first line so no line waits for a picture.
var _faces: Array[Texture2D] = []
## Who is on the left now, and with which face.
var _shown: String = ""
var _gesture: Tween = null


func _ready() -> void:
	add_to_group("moonlit_dialogue")
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	_skip.pressed.connect(_close)


## Show several lines in order. The hero's bust and name come with them.
func play(hero: Hero, lines: Array[String]) -> void:
	var rows: Array[Dictionary] = []
	for line in lines:
		rows.append({"text": line})
	if hero != null and not rows.is_empty():
		rows[0]["speaker"] = hero.resource_path.get_file().get_basename()
	play_rows(rows)


## Show a conversation: each row names who speaks (`StoryNights`). With `hold_pause` the game is
## still paused when `finished` fires, and whoever listens must release it.
func play_rows(rows: Array[Dictionary], hold_pause: bool = false) -> void:
	if rows.is_empty():
		finished.emit()
		return
	_lines = rows
	_faces.clear()
	for row in rows:
		_faces.append(StoryNights.row_face(row))
	_shown = ""
	_hold_pause = hold_pause
	_index = 0
	_open = true
	visible = true
	grab_focus()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)
	get_tree().paused = true
	_start_line()


## Turn to whoever says this line. A row without a speaker keeps the one before it.
func _show_speaker(row: Dictionary) -> void:
	var speaker: String = str(row.get("speaker", ""))
	if speaker.is_empty():
		return
	var named: String = str(row.get("name", ""))
	_name_label.text = named if not named.is_empty() else StoryNights.speaker_name(speaker)
	_name_label.add_theme_color_override("font_color", StoryNights.speaker_color(speaker).lerp(Paper.PULP, 0.7))
	var face: Texture2D = _faces[_index]
	_bust.visible = face != null
	var mood: String = str(row.get("mood", StoryMoods.PLAIN))
	var shown: String = "%s %s" % [row.get("face", speaker), mood]
	if face == null or shown == _shown:
		return
	var same_person: bool = _shown.get_slice(" ", 0) == shown.get_slice(" ", 0)
	_shown = shown
	_bust.texture = face
	_act_out(mood, not same_person)


## A new face arrives with a small move of its own, from the shoulders up. Whoever takes over
## the talk also fades in, so a change of speaker is seen before it is read.
func _act_out(mood: String, arrives: bool) -> void:
	if _gesture != null and _gesture.is_valid():
		_gesture.kill()
	_bust.pivot_offset = Vector2(_bust.size.x * 0.5, _bust.size.y)
	_bust.scale = Vector2.ONE
	_bust.rotation = 0.0
	_bust.modulate.a = 0.0 if arrives else 1.0
	_gesture = create_tween()
	_gesture.tween_property(_bust, "modulate:a", 1.0, 0.12)
	if not CombatFeel.effects:
		return
	for step: Array in GESTURES.get(mood, GESTURES[StoryMoods.PLAIN]):
		_gesture.tween_property(_bust, "scale", step[0], step[2]).set_trans(Tween.TRANS_SINE)
		_gesture.parallel().tween_property(_bust, "rotation", step[1], step[2]).set_trans(Tween.TRANS_SINE)


func is_open() -> bool:
	return _open


func _start_line() -> void:
	_show_speaker(_lines[_index])
	_text.text = Words.kept(str(_lines[_index]["text"]))
	_text.visible_ratio = 0.0
	_typed = 0.0
	_typing = true
	_blipped = 0
	_hint.visible = false
	set_process(true)


func _process(delta: float) -> void:
	if not _typing:
		return
	_typed += delta * TYPE_SPEED
	var total: float = float(_text.text.length())
	_text.visible_ratio = clampf(_typed / maxf(total, 1.0), 0.0, 1.0)
	var shown: int = int(_typed)
	if shown >= _blipped + BLIP_EVERY:
		_blipped = shown
		_play_blip()
	if _text.visible_ratio >= 1.0:
		_typing = false
		_hint.visible = true
		set_process(false)


## One character blip. Pitch shifts a little each time.
func _play_blip() -> void:
	_blip.pitch_scale = 1.0 + randf_range(-BLIP_PITCH_SPREAD, BLIP_PITCH_SPREAD)
	_blip.play()


## Tap anywhere to advance. If typing is unfinished, complete it first.
func _gui_input(event: InputEvent) -> void:
	_try_advance_input(event)


## Some platforms deliver pad input as unhandled before the focused Control's
## GUI path. Both funnel into the same function; the GUI path calls
## accept_event so a line does not advance twice.
func _unhandled_input(event: InputEvent) -> void:
	_try_advance_input(event)


func _try_advance_input(event: InputEvent) -> void:
	if not _open:
		return
	var pressed: bool = false
	if event is InputEventScreenTouch:
		pressed = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		pressed = (event as InputEventMouseButton).pressed
	elif event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		pressed = key.pressed and not key.echo
	elif event is InputEventJoypadButton:
		pressed = (event as InputEventJoypadButton).pressed
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	_advance()


func _advance() -> void:
	if _typing:
		# Do not make someone who already read it wait.
		_typing = false
		_blip.stop()
		_text.visible_ratio = 1.0
		_hint.visible = true
		set_process(false)
		return
	_index += 1
	if _index >= _lines.size():
		_close()
		return
	_start_line()


func _close() -> void:
	if not _open:
		return
	_open = false
	release_focus()
	set_process(false)
	_blip.stop()
	if not _hold_pause:
		get_tree().paused = false
	var fade: Tween = create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.16)
	fade.tween_callback(func() -> void:
		visible = false
		_faces.clear()
		_bust.texture = null
		finished.emit())
