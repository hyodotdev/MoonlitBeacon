class_name WorldChrome
extends RefCounted

## What every screen is made of: sheets of dyed mulberry paper, laid on each other by hand.
##
## `Paper` cuts and dyes them. This says which kind of sheet a control wears, what colour its
## letters are, and what room it leaves inside. Containers and native text, icons, focus and
## hitboxes stay Godot's own; only the paint is ours, on `WorldPanel`, `WorldFrame`, `WorldButton`
## and `WorldLabel`.
##
## Buttons are slips of paper: `ember` is vermilion and the one to press (buy, retry, continue),
## `steel` is jade and the quiet one (close, cancel), `coral` is bare paper with red letters and
## takes something away, `mint` is ochre. `card` is a talisman you may pick. Chips are list rows;
## `chip_lit` marks what is owned or chosen.
##
## All decor this helper adds is `MOUSE_FILTER_IGNORE` and either absolutely
## positioned or a fixed small row, so it can never eat taps or move the
## layouts the focused suites measure.

## Content margins of the sheets, in the order left, top, right, bottom.
const ART: Dictionary = {
	"panel": {"margins": [10.0, 9.0, 10.0, 9.0]},
	"panel_tight": {"margins": [8.0, 6.0, 8.0, 6.0]},
	"chip": {"margins": [5.0, 3.0, 5.0, 3.0]},
	"chip_lit": {"margins": [5.0, 3.0, 5.0, 3.0]},
	"title": {"margins": [16.0, 8.0, 16.0, 8.0]},
	"card": {"margins": [12.0, 12.0, 12.0, 12.0]},
	"bar_back": {"margins": [4.0, 3.0, 4.0, 3.0]},
	"bar_fill": {"margins": [4.0, 3.0, 4.0, 3.0]},
	# Nothing behind it: letters and icons that stand on the world by their own outline.
	"bare": {"margins": [0.0, 0.0, 0.0, 0.0]},
}

const BUTTONS: Dictionary = {
	"ember": {"margins": [5.0, 5.0, 5.0, 5.0], "dye": Paper.VERMILION, "letter": Paper.PULP},
	"steel": {"margins": [5.0, 5.0, 5.0, 5.0], "dye": Paper.JADE, "letter": Paper.PULP},
	"coral": {"margins": [5.0, 5.0, 5.0, 5.0], "dye": Paper.HANJI, "letter": Color(0.71, 0.16, 0.11)},
	"mint": {"margins": [5.0, 5.0, 5.0, 5.0], "dye": Paper.OCHRE, "letter": Paper.INK},
	"card": {"margins": [12.0, 12.0, 12.0, 12.0], "dye": Paper.HANJI, "letter": Paper.INK},
}

const CRESTS: Dictionary = {
	"moon": preload("res://assets/custom/ui/icons/sharp_moon.png"),
	"beacon": preload("res://assets/custom/ui/menu/beacon_on.png"),
	"relic": preload("res://assets/custom/ui/menu/chest.png"),
	"book": preload("res://assets/custom/ui/menu/book.png"),
	"coin": preload("res://assets/custom/ui/menu/pouch.png"),
	"gate": preload("res://assets/custom/ui/menu/shrine.png"),
	"trophy": preload("res://assets/custom/ui/menu/trophy.png"),
	"cog": preload("res://assets/custom/ui/menu/cog.png"),
	"crown": preload("res://assets/custom/ui/menu/crown.png"),
	"ghost": preload("res://assets/custom/ui/menu/ghost.png"),
	"signpost": preload("res://assets/custom/ui/menu/signpost.png"),
	"cottage": preload("res://assets/custom/ui/menu/cottage.png"),
	"map": preload("res://assets/custom/ui/menu/map.png"),
	"swords": preload("res://assets/custom/ui/menu/swords.png"),
}
const SEAL_WIN: Texture2D = preload("res://assets/custom/ui/paper/seal_win.svg")
const SEAL_LOSE: Texture2D = preload("res://assets/custom/ui/paper/seal_lose.svg")
const DAIS: Texture2D = preload("res://assets/custom/ui/paper/dais.svg")

const LETTER_ASLEEP: Color = Color(0.165, 0.118, 0.149, 0.5)
## Icon in a header row, and the one that sits on a frame's top edge.
const CREST_SIZE: float = 24.0
const TAB_SIZE: float = 34.0
const DECOR_NAME: String = "WorldDecor"
const TAB_NAME: String = "WorldTab"

static var _margin_styles: Dictionary = {}


## Lay the sheet of a kind over the item's full rect.
static func draw_kind(
		item: CanvasItem, kind: String, tint: Color = Color.WHITE) -> void:
	paint(item.get_canvas_item(), Rect2(Vector2.ZERO, item.get("size")), kind, tint)


## The same on any canvas item, for a style box.
static func paint(to: RID, rect: Rect2, kind: String, tint: Color = Color.WHITE) -> void:
	match kind:
		"panel", "panel_tight":
			# A dyed sheet looks out from under the one that is written on.
			var turn: float = 0.011 if int(rect.size.x) % 2 == 0 else -0.009
			var under := Rect2(rect.position + Vector2(rect.size.y, -rect.size.x) * turn * 0.5
				+ Vector2(-1.5, 2.0), rect.size + Vector2(3.0, 1.0))
			RenderingServer.canvas_item_add_set_transform(to, Transform2D(turn, Vector2.ZERO))
			Paper.lay(to, under, Paper.OCHRE, Paper.Edge.CUT, 3, 3.0)
			RenderingServer.canvas_item_add_set_transform(to, Transform2D.IDENTITY)
			Paper.lay(to, rect, Paper.HANJI * tint, Paper.Edge.TORN, 1, 1.6)
		"chip":
			Paper.lay(to, rect, Color(Paper.PULP, 0.96) * tint, Paper.Edge.CUT, 5, 1.0)
		"chip_lit":
			Paper.lay(to, rect, Paper.OCHRE.lerp(Paper.PULP, 0.5) * tint, Paper.Edge.CUT, 6, 1.4)
		"title":
			Paper.lay(to, rect, Paper.VERMILION * tint, Paper.Edge.CUT, 8, 2.0)
		"card":
			_paint_card(to, rect, Paper.HANJI * tint)
		"bar_back":
			Paper.lay(to, rect, Paper.NIGHT, Paper.Edge.CUT, 4, 1.0)
		"bar_fill":
			Paper.stroke(to, rect.position + Vector2(2.0, rect.size.y * 0.5),
				rect.position + Vector2(maxf(rect.size.x - rect.size.y * 0.6, 3.0), rect.size.y * 0.5),
				rect.size.y * 0.72, tint, 2)


## A talisman: a tall slip with a frame brushed round it.
static func _paint_card(to: RID, rect: Rect2, dye: Color) -> void:
	Paper.lay(to, rect, dye, Paper.Edge.TORN, 2, 2.6)
	Paper.brushed_frame(to, rect.grow(-6.0), Color(Paper.VERMILION, 0.75), 1.5, 2)


## Paint a button kind in its current state on any item, with the brush line round it when it is
## held. The item is the WorldFace backing layer, never the button itself: button `_draw` runs
## after native paint and would bury the label.
static func draw_button_on(
		item: CanvasItem, kind: String, button: Button) -> void:
	paint_button(item.get_canvas_item(), Rect2(Vector2.ZERO, button.size), kind,
		button_face_state(button), button.has_focus(), button.get_index())


## The same on any canvas item. `seed_value` keeps the slips of one row from being cut alike.
static func paint_button(to: RID, rect: Rect2, kind: String, state: String, held: bool,
		seed_value: int = 0) -> void:
	var spec: Dictionary = BUTTONS.get(kind, BUTTONS["steel"])
	var dye: Color = spec["dye"]
	var lift: float = 2.2
	match state:
		"hover":
			dye = dye.lightened(0.12)
		"pressed":
			# Pushed flat against what is under it.
			dye = dye.darkened(0.12)
			rect.position.y += 1.6
			lift = 0.4
		"disabled":
			# A slip nobody wrote yet: bare paper with a faint line round it.
			Paper.lay(to, rect, Color(Paper.HANJI.darkened(0.04), 0.55), Paper.Edge.CUT, seed_value, 0.0)
			Paper.brushed_frame(to, rect.grow(-1.6), Color(Paper.INK, 0.22), 0.8, seed_value)
			return
	if kind == "card":
		if held or state == "hover":
			Paper.lay(to, rect.grow(2.5), Paper.OCHRE, Paper.Edge.CUT, seed_value + 11, 3.0)
			lift = 0.0
		_paint_card(to, rect, dye)
		return
	Paper.lay(to, rect, dye, Paper.Edge.CUT, seed_value, lift)
	if held:
		var letter: Color = spec["letter"]
		Paper.brushed_frame(to, rect.grow(-2.6), Color(letter, 0.8), 1.2, seed_value)


## The face a button wears right now: disabled, pressed, hover or normal.
static func button_face_state(button: Button) -> String:
	if button.disabled:
		return "disabled"
	if button.is_pressed():
		return "pressed"
	if button.is_hovered():
		return "hover"
	return "normal"


## An invisible style carrying content margins. Native Button, Label and
## PanelContainer measure and pad from their theme style, so custom-drawn
## controls keep one of these to hold the exact margins the old kit had.
static func margin_style(margins: Array) -> StyleBoxFlat:
	var key: String = "%s,%s,%s,%s" % margins
	if not _margin_styles.has(key):
		var box := StyleBoxFlat.new()
		box.draw_center = false
		box.bg_color = Color(0, 0, 0, 0)
		box.set_border_width_all(0)
		box.shadow_size = 0
		box.content_margin_left = margins[0]
		box.content_margin_top = margins[1]
		box.content_margin_right = margins[2]
		box.content_margin_bottom = margins[3]
		_margin_styles[key] = box
	return _margin_styles[key]


## Neutralize the native background styles of a custom-drawn button or label.
## Text, icons, focus behavior and hitboxes stay native; only paint moves.
static func neutralize(button: Control, kind: String) -> void:
	var spec: Dictionary = BUTTONS.get(kind, BUTTONS["steel"])
	var box: StyleBoxFlat = margin_style(spec["margins"])
	if button is Button:
		button.add_theme_stylebox_override("normal", box)
		button.add_theme_stylebox_override("hover", box)
		button.add_theme_stylebox_override("pressed", box)
		button.add_theme_stylebox_override("disabled", box)
		button.add_theme_stylebox_override("focus", box)
		if kind != "card":
			for state in ["font_color", "font_hover_color", "font_pressed_color",
					"font_focus_color", "font_hover_pressed_color"]:
				button.add_theme_color_override(state, spec["letter"])
			button.add_theme_color_override("font_disabled_color", LETTER_ASLEEP)
			button.add_theme_constant_override("outline_size", 0)
	elif button is Label:
		button.add_theme_stylebox_override("normal", box)


## The bars beside a long list, as a line of thin ink instead of the engine's grey slab. Their size
## stays as it was, so no list is measured anew.
static func ink_scrollbars() -> void:
	var theme: Theme = ThemeDB.get_default_theme()
	for bar: String in ["HScrollBar", "VScrollBar"]:
		for part: Array in [["scroll", 0.1], ["scroll_focus", 0.1], ["grabber", 0.45],
				["grabber_highlight", 0.6], ["grabber_pressed", 0.75]]:
			var box: StyleBoxFlat = theme.get_stylebox(part[0], bar) as StyleBoxFlat
			if box != null:
				box.bg_color = Color(Paper.INK, part[1])


## A painted header icon. `motif` is a key of `CRESTS`.
static func crest(motif: String) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = &"WorldCrest"
	rect.texture = CRESTS.get(motif, CRESTS["moon"])
	rect.custom_minimum_size = Vector2.ONE * CREST_SIZE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## The seal at the end of a night: red when it was held, pale and dry when it was not.
static func seal(won: bool) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = &"WorldSeal"
	rect.texture = SEAL_WIN if won else SEAL_LOSE
	rect.custom_minimum_size = Vector2(64, 64)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## The 96x24 straw mat under a full-body portrait.
static func dais() -> TextureRect:
	var rect := TextureRect.new()
	rect.name = &"WorldDais"
	rect.texture = DAIS
	rect.custom_minimum_size = Vector2(96, 24)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## A line across an in-flow list, drawn in one pull of the brush.
static func divider() -> Control:
	var line := Control.new()
	line.name = &"WorldDivider"
	line.custom_minimum_size = Vector2(60.0, 7.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.resized.connect(line.queue_redraw)
	line.draw.connect(func() -> void:
		Paper.stroke(line.get_canvas_item(), Vector2(line.size.x * 0.06, 3.6),
			Vector2(line.size.x * 0.92, 3.2), 2.6, Paper.INK_SOFT, int(line.size.x)))
	return line


## A crest tab straddling the frame's top edge: each screen's role glyph.
##
## Container-safe: under a Container the tab lives on one full-rect decor
## child behind the content, so the frame keeps its content child and the
## layout never sees the decor. `name` lookups take a String path here;
## `get_node_or_null` wants a NodePath, not a StringName.
static func tab(frame: Control, motif: String) -> void:
	var host: Control = frame
	if frame is Container:
		var decor := Control.new()
		decor.name = DECOR_NAME
		decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(decor)
		frame.move_child(decor, 0)
		host = decor
	var mark := crest(motif)
	mark.name = TAB_NAME
	mark.anchor_left = 0.5
	mark.anchor_top = 0.0
	mark.anchor_right = 0.5
	mark.anchor_bottom = 0.0
	mark.offset_left = -TAB_SIZE * 0.5
	mark.offset_top = -TAB_SIZE * 0.62
	mark.offset_right = TAB_SIZE * 0.5
	mark.offset_bottom = TAB_SIZE * 0.38
	host.add_child(mark)


## Add the crest tab on first open, never in `_ready`: the arena holds every
## panel closed, and decor on hidden panels would spend the late-game node
## budget for pixels nobody sees. Safe to call on every open.
static func ensure_tab(frame: Control, motif: String) -> void:
	if frame is Container:
		var decor := frame.get_node_or_null("WorldDecor") as Control
		if decor != null and decor.get_node_or_null("WorldTab") != null:
			return
	elif frame.get_node_or_null("WorldTab") != null:
		return
	tab(frame, motif)
