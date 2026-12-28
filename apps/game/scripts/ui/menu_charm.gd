class_name MenuCharm
extends WorldButton
## One charm on the cord beside the title: a cut picture strung on it, and a slip of dyed paper with
## the name of the door tied behind. No two slips end alike.
##
## The label, the hit box and the signals stay those of a button; only what lies under the label is
## drawn here. `MenuCord` strings them together and lets them swing.

enum End { SWALLOW, EAVE, PENNANT, ROLL, ROUND }

@export var charm: Texture2D = null
@export var dye: Color = Paper.HANJI
@export var ending: End = End.SWALLOW

const CHARM: float = 38.0
## Where the cord runs through, from the left edge.
const CORD: float = 19.0
const TEXT_FROM: float = 43.0


func _ready() -> void:
	super()
	var box := StyleBoxEmpty.new()
	box.content_margin_left = TEXT_FROM
	box.content_margin_right = 8.0
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, box)
	var ink: Color = Paper.INK if dye.get_luminance() > 0.45 else Paper.PULP
	for state: String in ["font_color", "font_hover_color", "font_pressed_color",
			"font_focus_color", "font_hover_pressed_color"]:
		add_theme_color_override(state, ink)
	pivot_offset = Vector2(CORD, 0.0)


func _summon_face() -> void:
	if get_node_or_null("WorldFace") != null or not is_visible_in_tree():
		return
	var face := CharmFace.new()
	face.watch(self, kind, true)
	add_child(face)
	move_child(face, 0)


## How far the slip is out: it fits its word, so five words make five lengths.
func reach() -> float:
	var word: float = get_theme_font("font").get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1,
		get_theme_font_size("font_size")).x
	return clampf(TEXT_FROM + word + 17.0, 78.0, size.x)


func _slip(right: float) -> PackedVector2Array:
	var top: float = 5.0
	var low: float = size.y - 5.0
	var middle: float = size.y * 0.5
	match ending:
		End.SWALLOW:
			return PackedVector2Array([Vector2(12, top + 0.8), Vector2(right, top - 0.6),
				Vector2(right - 8.0, middle + 0.4), Vector2(right - 0.8, low + 0.7), Vector2(12, low)])
		End.EAVE:
			return PackedVector2Array([Vector2(12, top + 1.0), Vector2(right - 14.0, top + 0.6),
				Vector2(right - 6.0, top - 1.0), Vector2(right + 1.0, top - 4.0), Vector2(right - 3.0, top + 5.0),
				Vector2(right - 6.0, low + 0.4), Vector2(12, low - 0.3)])
		End.PENNANT:
			return PackedVector2Array([Vector2(12, top - 0.4), Vector2(right - 9.0, top + 1.0),
				Vector2(right + 1.0, middle), Vector2(right - 8.0, low - 0.6), Vector2(12, low + 0.6)])
		End.ROLL:
			return PackedVector2Array([Vector2(12, top + 0.6), Vector2(right - 3.0, top),
				Vector2(right - 3.6, low + 0.5), Vector2(12, low - 0.4)])
	return PackedVector2Array([Vector2(12, top + 0.4), Vector2(right - 9.0, top - 0.2),
		Vector2(right - 3.4, top + 2.6), Vector2(right - 0.4, top + 7.0), Vector2(right, middle + 2.0),
		Vector2(right - 2.0, low - 4.6), Vector2(right - 9.4, low), Vector2(12, low + 0.4)])


class CharmFace:
	extends WorldFace

	func _draw() -> void:
		var one := _target as MenuCharm
		var item: RID = get_canvas_item()
		var pressed: bool = one.is_pressed() and not one.disabled
		var lit: bool = one.is_hovered() or one.has_focus()
		var right: float = one.reach()
		var paper: Color = one.dye.lightened(0.09) if lit else one.dye
		if one.disabled:
			paper = Paper.ASH
		var slip: PackedVector2Array = one._slip(right)
		if pressed:
			slip = Transform2D(0.0, Vector2(0.4, 1.2)) * slip
		Paper.piece(item, slip, paper, 0.8 if pressed else 2.4)
		# A thin line of the brush along the lower edge, as on a dyed ribbon.
		var line: Color = Color(paper.darkened(0.34), 0.6)
		draw_line(Vector2(34.0, one.size.y - 8.4), Vector2(right - 13.0, one.size.y - 8.0), line, 0.9, true)
		if one.ending == MenuCharm.End.ROLL:
			Paper.lay(item, Rect2(right - 5.0, 2.6, 5.4, one.size.y - 4.6), Color("93603f"), Paper.Edge.CUT, 5, 1.2)
		var big: float = MenuCharm.CHARM * (0.93 if pressed else 1.06 if lit else 1.0)
		var at := Vector2(MenuCharm.CORD, one.size.y * 0.5)
		var place := Rect2(at - Vector2(big, big) * 0.5, Vector2(big, big))
		draw_texture_rect(one.charm, Rect2(place.position + Vector2(0.8, 2.4), place.size), false,
			Color(0.05, 0.03, 0.1, 0.34))
		draw_texture_rect(one.charm, place, false, Color.WHITE if not one.disabled else Color(0.7, 0.7, 0.72))
