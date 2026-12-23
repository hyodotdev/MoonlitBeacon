class_name VoicePanel
extends Control

## Shows one combat line from the hero as a dialogue strip at the bottom.
##
## Successor to the speech bubble (`speech_bubble.gd`). That bubble sat above
## the player's head, and because the camera follows the player they are always
## screen-center — so the bubble **always covered the hero.** It took three
## store screenshots going out that way before it showed. A fixed bottom strip
## never overlaps the character.
##
## Role differs from cycle story dialogue (`dialogue_scene.gd`) — that pauses
## the game and waits for a tap. This **does not pause.** It appears, fades on
## its own, and swaps in place when a new line arrives.

## The strip paints from the shared world classes; see `_ready`.
const PANEL_HEIGHT: float = 34.0
const TWO_LINE_HEIGHT: float = 52.0
## What is left for words beside the face.
const TEXT_WIDTH: float = 372.0
const PORTRAIT: float = 24.0
const MARGIN_X: float = 5.0
const FONT: Font = preload(
	"res://assets/third_party/fonts/Galmuri11-Multilingual.tres")
const FONT_SIZE: int = 13
## Even a short line gets time to be read. Longer lines hold by character count.
const HOLD_BASE: float = 1.9
const HOLD_PER_CHAR: float = 0.045
const FADE: float = 0.14

var _icon: TextureRect = null
var _text: Label = null
var _tween: Tween = null


func _ready() -> void:
	# Centered bottom strip. Control buttons sit left and right, so use about half width.
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -210.0
	offset_right = 210.0
	offset_top = -PANEL_HEIGHT - 6.0
	offset_bottom = -6.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	visible = false

	var panel := WorldFrame.new()
	panel.name = &"Box"
	panel.kind = "chip"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Slightly translucent so the field behind it does not go fully dead, with
	# this strip's own padding.
	panel.face_tint = Color(1, 1, 1, 0.94)
	panel.pad = Vector4(6, 3, 6, 3)
	add_child(panel)

	var row := HBoxContainer.new()
	row.name = &"Row"
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)

	_icon = TextureRect.new()
	_icon.name = &"Portrait"
	_icon.custom_minimum_size = Vector2(PORTRAIT, PORTRAIT)
	# Without this the picture keeps its native minimum and pushes the
	# strip out of the viewport; the cell, not the texture, sets the size.
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# The row is taller than the cell (the 13px line sets its height); hold
	# the portrait at 24x24 centered instead of stretching with the row.
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# The 160×160 portrait lands in a 24 cell; smooth the downscale.
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icon)

	_text = Label.new()
	_text.name = &"Text"
	_text.add_theme_font_override("font", FONT)
	_text.add_theme_font_size_override("font_size", FONT_SIZE)
	_text.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0, 1.0))
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_text)


## Show one line. If already up, swap the sentence and restart the timer.
func say(hero: Hero, line: String) -> void:
	say_as(hero.portrait if hero != null else null, line)


## How long a line stays up.
static func hold_for(line: String) -> float:
	return HOLD_BASE + HOLD_PER_CHAR * float(line.length())


## The same strip with any face beside it: a line of the story is often somebody else's.
func say_as(face: Texture2D, line: String) -> void:
	if line.is_empty():
		return
	if face != null:
		_icon.texture = face
	# A long line takes a second row instead of ending in dots: a clue cut short is no clue.
	var wide: bool = FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x > TEXT_WIDTH
	_text.text = Words.kept(line) if wide else line
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
	# An ellipsis measured before the strip has grown would leave the row empty.
	_text.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if wide \
		else TextServer.OVERRUN_TRIM_ELLIPSIS
	offset_top = -(TWO_LINE_HEIGHT if wide else PANEL_HEIGHT) - 6.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = true
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE)
	_tween.tween_interval(hold_for(line))
	_tween.tween_property(self, "modulate:a", 0.0, FADE * 2.0)
	_tween.tween_callback(func() -> void: visible = false)


## Walk off quietly when the run ends.
func clear() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 0.0
	visible = false
