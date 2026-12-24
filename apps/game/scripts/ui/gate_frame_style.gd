class_name GateFrameStyle
extends StyleBox

## The storybook kit for the controls of the gate entry.
##
## The gate builds its cards and buttons in code out of plain Godot controls, so it cannot
## use the `World…` controls of the scenes. This style lays the same sheets of paper
## (`WorldChrome.paint`), and a card at the gate looks like a panel in the game.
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

const STATE_NAMES: Array[String] = ["normal", "hover", "pressed", "disabled"]
const FILL_TINT: Color = Paper.OCHRE
## Every other row of the Hall is a shade deeper, so a long list can be followed.
const ROW_TINTS: Array[Color] = [Color.WHITE, Color(0.95, 0.9, 0.8)]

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
	var seed_value: int = int(rect.size.x) + _accent
	match _kind:
		Kind.BUTTON:
			WorldChrome.paint_button(to_canvas_item, rect, _road(), STATE_NAMES[_state], false, seed_value)
		Kind.FOCUS:
			Paper.brushed_frame(to_canvas_item, rect.grow(-2.6),
				Color(WorldChrome.BUTTONS[_road()]["letter"], 0.8), 1.2, seed_value)
		Kind.CARD:
			WorldChrome.paint(to_canvas_item, rect, "panel")
		Kind.FIELD:
			WorldChrome.paint(to_canvas_item, rect, "chip")
		Kind.BAR_BACK:
			WorldChrome.paint(to_canvas_item, rect, "bar_back")
		Kind.BAR_FILL:
			WorldChrome.paint(to_canvas_item, rect, "bar_fill", FILL_TINT)
		Kind.ROW:
			WorldChrome.paint(to_canvas_item, rect, "chip",
				ROW_TINTS[1 if _accent == Accent.GOLD else 0])


func _road() -> String:
	match _accent:
		Accent.GOLD:
			return "ember"
		Accent.CORAL:
			return "coral"
		Accent.MINT:
			return "mint"
	return "steel"
