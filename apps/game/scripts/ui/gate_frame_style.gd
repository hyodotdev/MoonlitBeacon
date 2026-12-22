class_name GateFrameStyle
extends StyleBox

## The storybook kit for the controls of the gate entry.
##
## The gate builds its cards and buttons in code out of plain Godot controls, so it cannot
## use the `World…` controls of the scenes. This style paints the same pictures through the
## same scale (`WorldChrome.slices`), and a card at the gate looks like a panel in the game.
## `GateEntryStyle` owns the shared instances; panels only ask for a kind and a state.

## What the frame surrounds. Geometry and ornament follow the kind.
enum Kind {
	BUTTON, ## 44px touch control with a steel, gold or coral edge.
	CARD, ## Dialog card with rivets and a crescent moon.
	FIELD, ## Read-only ID well: shallow chamfer, quiet edge.
	BAR_BACK, ## Progress track the fill travels in.
	BAR_FILL, ## Progress fill; the bar clips the rect to the real value.
	ROW, ## Hall rank row: soft chamfer, alternating ink fills.
	FOCUS, ## Keyboard focus ring drawn outside the control rect.
}

## Edge accent. Gold marks the primary action, coral the destructive one,
## mint the progress fill, steel everything else.
enum Accent { STEEL, GOLD, CORAL, MINT }

## Control state. Focus ignores this; it always draws the gold ring.
enum State { NORMAL, HOVER, PRESSED, DISABLED }

const MINT_BUTTON: Dictionary = {
	"src": 32.0, "dst": 8.0,
	"normal": preload("res://assets/custom/ui/world/btn_mint_normal.svg"),
	"hover": preload("res://assets/custom/ui/world/btn_mint_hover.svg"),
	"pressed": preload("res://assets/custom/ui/world/btn_mint_pressed.svg"),
	"disabled": preload("res://assets/custom/ui/world/btn_mint_disabled.svg"),
	"focus": preload("res://assets/custom/ui/world/btn_mint_focus.svg"),
}
const STATE_NAMES: Array[String] = ["normal", "hover", "pressed", "disabled"]
const FILL_TINT: Color = Color(0.45, 0.88, 0.68)
## Every other row of the Hall is a shade deeper, so a long list can be followed.
const ROW_TINTS: Array[Color] = [Color.WHITE, Color(0.86, 0.88, 0.96)]

var _kind: int = Kind.BUTTON
var _accent: int = Accent.STEEL
var _state: int = State.NORMAL


func _init(kind: int = Kind.BUTTON, accent: int = Accent.STEEL,
		state: int = State.NORMAL) -> void:
	_kind = kind
	_accent = accent
	_state = state
	match kind:
		Kind.BUTTON:
			content_margin_left = 12.0
			content_margin_right = 12.0
			content_margin_top = 6.0
			content_margin_bottom = 6.0
		Kind.CARD:
			content_margin_left = 16.0
			content_margin_right = 16.0
			content_margin_top = 12.0
			content_margin_bottom = 12.0
		Kind.FIELD:
			content_margin_left = 8.0
			content_margin_right = 8.0
			content_margin_top = 4.0
			content_margin_bottom = 4.0
		Kind.ROW:
			content_margin_left = 8.0
			content_margin_right = 8.0
			content_margin_top = 6.0
			content_margin_bottom = 6.0
		_:
			content_margin_left = 2.0
			content_margin_right = 2.0
			content_margin_top = 2.0
			content_margin_bottom = 2.0


## Which kind this instance draws. Tests read this, never the pixels.
func kind() -> int:
	return _kind


func accent() -> int:
	return _accent


func state() -> int:
	return _state


func _get_minimum_size() -> Vector2:
	# Content margins only, like the flat boxes before: every gate card is
	# sized by fitted content math, and any extra floor here would clamp a
	# 420px card wider and off-center it.
	return Vector2(
		content_margin_left + content_margin_right,
		content_margin_top + content_margin_bottom)


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	match _kind:
		Kind.BUTTON:
			var button: Dictionary = _button_art()
			_paint(to_canvas_item, rect, button, button[STATE_NAMES[_state]])
		Kind.FOCUS:
			var ring: Dictionary = _button_art()
			_paint(to_canvas_item, rect, ring, ring["focus"])
		Kind.CARD:
			_paint_kind(to_canvas_item, rect, "panel")
		Kind.FIELD, Kind.BAR_BACK:
			_paint_kind(to_canvas_item, rect, "bar_back")
		Kind.BAR_FILL:
			_paint_kind(to_canvas_item, rect, "bar_fill", FILL_TINT)
		Kind.ROW:
			_paint_kind(to_canvas_item, rect, "chip",
				ROW_TINTS[1 if _accent == Accent.GOLD else 0])


func _button_art() -> Dictionary:
	match _accent:
		Accent.GOLD:
			return WorldChrome.BUTTONS["ember"]
		Accent.CORAL:
			return WorldChrome.BUTTONS["coral"]
		Accent.MINT:
			return MINT_BUTTON
	return WorldChrome.BUTTONS["steel"]


func _paint_kind(to: RID, rect: Rect2, art: String, tint: Color = Color.WHITE) -> void:
	var spec: Dictionary = WorldChrome.ART[art]
	_paint(to, rect, spec, spec["tex"], tint)


func _paint(to: RID, rect: Rect2, spec: Dictionary, picture: Texture2D,
		tint: Color = Color.WHITE) -> void:
	for pair: Array in WorldChrome.slices(Vector2i(picture.get_size()), rect.size,
			spec["src"], spec["dst"]):
		var cell: Rect2 = pair[1]
		if cell.has_area():
			picture.draw_rect_region(
				to, Rect2(rect.position + cell.position, cell.size), pair[0], tint)
