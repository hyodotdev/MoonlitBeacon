class_name BeaconCompass
extends Control

## Guide that points at where to go now.
##
## The map is 1900×1180 and the screen is 808×360. **The target is usually
## off-screen, so there is no way to know where to go.** People actually asked
## twice — "after opening three beacons, where do I go," and "after lighting
## all three, where do I go."
##
## The second one matters. At first it pointed at **unlit beacons only.** Light
## all three and there was nothing to point at, so the arrow vanished, while
## the guardian had spawned off-screen. **The target is "what to do now," not
## "a beacon."**
##
## A minimap was considered, but the screen is tight. Direction and distance
## are all you need.

## What it points at. Color and grain change.
enum Mark { NONE, BEACON, EXIT, GUARDIAN, FIND }

## Radius the arrow occupies, and inset from the edge.
##
## First pass inset 18px and **glow and tail were clipped off-screen.**
## The drawing extends about 34px front and back, so leave more than that.
##
## It also once orbited 116px from center, right beside the player, and
## blocked the view. The guide must be visible, but must not cover the game.
const ARROW_REACH: float = 34.0
const EDGE_INSET: float = ARROW_REACH + 12.0
## At the top, health/weapon panel and boss name/gauge come down to 112px.
## Leave the edge intersection as-is and an upward target's arrow and text
## hide fully behind the HUD.
const TOP_HUD_SAFE_Y: float = 126.0
## With a guardian its traits and the gauge that breaks it hang under its health as well.
const GUARDIAN_HUD_SAFE_Y: float = 156.0
## Down the left side the chips, the build lines and the ember gauge reach lower than that.
const LEFT_HUD_SAFE := Vector2(230.0, 172.0)
## The voice strip lies along the bottom, and the finisher and the dash fill the lower right corner.
## A pointer needs room below it for its word as well.
const BOTTOM_HUD_SAFE_Y: float = 80.0
const BUTTONS_SAFE := Vector2(124.0, 176.0)
## The small map hangs under the panel on the right.
const MAP_SAFE := Vector2(156.0, 170.0)
## One step of the hero, in map pixels: the word below counts them down.
const STEP: float = 16.0
## Two pointers closer than this would write their words over each other.
const APART: float = 46.0

## Hide threshold and show threshold differ (hysteresis).
##
## Overlap the screen at all and it hides; it must leave **fully** by this
## margin before it shows again. One threshold and the arrow blinks whenever
## the target shimmers on the edge — in a guardian fight people actually said
## "I'm already in front of the boss and the arrow pops in and out." Visible
## plus an arrow is noisy.
const SHOW_MARGIN: float = 48.0

## Must stay off-screen this many seconds in a row before showing. A guardian
## charge that overshoots the edge for a half-beat then comes back would also
## be noise if the arrow popped.
const SHOW_DELAY_SECONDS: float = 0.3

## How far a body has to come out from behind the small map before the arrow goes.
const COVER_SLACK: float = 10.0

## Beacons are gold, the exit teal, the guardian blood-red. Pair color with
## a short word and a mark so meaning survives color vision and a small screen.
const BEACON_COLOR: Color = Color(1.0, 0.84, 0.48, 1)
const EXIT_COLOR: Color = Color(0.38, 0.94, 1.0, 1)
const GUARDIAN_COLOR: Color = Color(1.0, 0.44, 0.42, 1)
const LABEL_FONT: Font = preload(
	"res://assets/third_party/fonts/Galmuri11-Bold-Multilingual.tres"
)

## A drop that points, then the signs it carries: a flame, a gate, a crown, a star.
const SHEET: Texture2D = preload("res://assets/custom/ui/compass.png")
const CELL: float = 96.0
const SIGNS: Dictionary = {Mark.BEACON: 1, Mark.EXIT: 2, Mark.GUARDIAN: 3, Mark.FIND: 4}

## The pointer that was here first. This one makes way for it.
var first: BeaconCompass = null
## The paper of the small map on the screen. What stands behind it is not in sight.
var cover := Rect2()

var _mark: Mark = Mark.NONE
var _tint: Color = BEACON_COLOR
## 0–1. Farther is closer to 1. The arrow grows and pulses faster.
var _urgency: float = 0.0
var _pulse: float = 0.0
var _showing: bool = false
## Seconds the off-screen test has held. Accumulates delta the arena passes
## every frame. Game time, not wall clock, so pause and headless stay aligned.
## Negative means not waiting.
var _show_wait_seconds: float = -1.0
var _label: Label = null
var _fade_tween: Tween = null
var _fade_generation: int = 0


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	visible = false
	modulate.a = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.custom_minimum_size = Vector2(120, 16)
	_label.size = Vector2(120, 16)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", LABEL_FONT)
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override("font_outline_color", Color(0.09, 0.07, 0.16, 1))
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)


func _process(delta: float) -> void:
	if not _showing:
		return
	# Farther pulses faster. Closer settles — "we're there" reads in the body.
	_pulse += delta * lerpf(2.8, 5.6, _urgency)
	queue_redraw()


## The arena reports this every frame. safe_rect is internal coords excluding
## OS gestures and the notch, so arrow and text do not hide behind system edges.
##
## target_extent is half the width the target is drawn at. Judging origin as a
## point made a guardian "off-screen" when the origin barely left, even with
## half the body visible, so an arrow sat on the boss in front of you.
## The body stands on its origin and reaches up from there (`_body`). Taken for a
## circle round it, a guardian past the top edge counted as seen when it was not.
## delta is the caller's frame time. Used to measure the pre-show wait
## (SHOW_DELAY_SECONDS) in game time.
##
## `exit_tint` and `exit_label` let an EXIT arrow name the place it leads to. A fork has two
## exits at once, and "EXIT" twice would say nothing about which is which.
func point_to(
		mark: Mark, target: Vector2, from: Vector2, safe_rect: Rect2,
		target_extent: float = 0.0, delta: float = 0.0,
		exit_tint: Color = Color(0, 0, 0, 0), exit_label: String = "") -> void:
	if mark == Mark.NONE:
		_show_wait_seconds = -1.0
		_fade(false)
		return

	var offset: Vector2 = target - from
	# At the map edge the camera does not keep the player screen-center. Treat
	# world-delta as screen coords and a gate on the edge still gets an arrow
	# even when it is actually on screen.
	var canvas_transform: Transform2D = get_viewport().get_canvas_transform()
	var target_screen: Vector2 = canvas_transform * target
	# target_extent is the guardian body's world radius; safe_rect is screen
	# coords. Convert to the same space so zooming the camera does not raise
	# the arrow while the body still overlaps. SHOW_MARGIN is already a screen
	# margin, so do not scale it.
	var target_screen_extent: float = target_extent * maxf(
		canvas_transform.x.length(), canvas_transform.y.length())
	# Any body overlap is "visible" — no arrow needed, unless the small map lies over all of it.
	var covered: bool = _is_covered(target_screen, target_screen_extent, safe_rect)
	if not covered and _touches(_body(target_screen, target_screen_extent), safe_rect):
		_show_wait_seconds = -1.0
		_fade(false)
		return
	if not _showing:
		# Ignore the just-left edge band (inside SHOW_MARGIN); it must stay
		# beyond that for SHOW_DELAY_SECONDS in a row before showing.
		if not covered and _touches(
				_body(target_screen, target_screen_extent).grow(SHOW_MARGIN), safe_rect):
			_show_wait_seconds = -1.0
			return
		_show_wait_seconds = maxf(_show_wait_seconds, 0.0) + delta
		if _show_wait_seconds < SHOW_DELAY_SECONDS:
			return
	_show_wait_seconds = -1.0

	_mark = mark
	match mark:
		Mark.GUARDIAN:
			_tint = GUARDIAN_COLOR
			_label.text = tr("COMPASS_GUARDIAN")
		Mark.EXIT, Mark.FIND:
			_tint = exit_tint if exit_tint.a > 0.0 else EXIT_COLOR
			_label.text = exit_label if not exit_label.is_empty() else tr("COMPASS_EXIT")
		_:
			_tint = BEACON_COLOR
			_label.text = tr("COMPASS_BEACON")
	# The one that leads somewhere counts the steps. A find by the way says only what it is.
	if mark != Mark.FIND:
		_label.text = tr("COMPASS_STEPS") % [_label.text, maxi(roundi(offset.length() / STEP), 1)]
	_label.add_theme_color_override("font_color", _tint)
	# One screen of distance is 1. Farther than that does not grow more.
	_urgency = clampf(offset.length() / 900.0, 0.0, 1.0)

	_fade(true)
	var direction: Vector2 = offset.normalized()
	position = _clear_of_first(_edge_point(direction, safe_rect), safe_rect)
	rotation = direction.angle()
	# The parent arrow rotates toward the target; the text always stands upright on screen.
	_label.rotation = -rotation
	# The word stays on the screen when the pointer lies at its edge.
	var half: float = _label.get_minimum_size().x * 0.5 + 6.0
	var middle: float = clampf(position.x, safe_rect.position.x + half, safe_rect.end.x - half)
	_label.position = Vector2(middle - position.x - _label.size.x * 0.5, 20.0).rotated(-rotation)


## What a body that stands at `at` takes up on the screen: little below its feet, most above them.
static func _body(at: Vector2, extent: float) -> Rect2:
	return Rect2(at.x - extent, at.y - extent * 1.6, extent * 2.0, extent * 1.8)


## Like `intersects`, but a point counts as well.
static func _touches(body: Rect2, screen: Rect2) -> bool:
	return body.position.x < screen.end.x and body.end.x >= screen.position.x \
		and body.position.y < screen.end.y and body.end.y >= screen.position.y


## Whether the small map hides all that would be on the screen of a body, or the spot at the edge
## where it would come in. Once the arrow is up the body has to come out a little further.
func _is_covered(at: Vector2, extent: float, safe_rect: Rect2) -> bool:
	var paper: Rect2 = cover if first == null or not is_instance_valid(first) else first.cover
	if not paper.has_area():
		return false
	var body: Rect2 = _body(at, extent)
	var low: Vector2 = body.position.clamp(safe_rect.position, safe_rect.end)
	var high: Vector2 = body.end.clamp(safe_rect.position, safe_rect.end)
	# The paper is pinned to the corner: what lies above it or to its right is off the screen.
	paper = paper.expand(Vector2(safe_rect.end.x, safe_rect.position.y))
	return paper.grow(COVER_SLACK if _showing else 0.0).encloses(Rect2(low, high - low))


## Where a ray from screen center along `direction` meets the screen edge.
##
## Orbit a fixed radius and it floats near center and blocks the view.
## Pin it to the edge and **the arrow is always at the screen end, center empty.**
##
## Aspect can widen to 4:1 (`stretch aspect=expand`), so the intersection is
## with a **rectangle**, not a circle. A circle leaves leftover on the sides
## of a wide screen.
func _edge_point(direction: Vector2, safe_rect: Rect2) -> Vector2:
	var half: Vector2 = safe_rect.size * 0.5 \
		- Vector2(EDGE_INSET, EDGE_INSET)
	half.x = maxf(half.x, 1.0)
	half.y = maxf(half.y, 1.0)
	# Which hits first, horizontal or vertical. The smaller one is first.
	var tx: float = INF if absf(direction.x) < 0.0001 else half.x / absf(direction.x)
	var ty: float = INF if absf(direction.y) < 0.0001 else half.y / absf(direction.y)
	var edge: Vector2 = safe_rect.get_center() + direction * minf(tx, ty)
	# Drop it to the first empty row under the top HUD, or lift it over what lies below. Rotation
	# still aims at the real target, so a slight shift does not change which way to go.
	var top: float = GUARDIAN_HUD_SAFE_Y if _mark == Mark.GUARDIAN else TOP_HUD_SAFE_Y
	if edge.x < safe_rect.position.x + LEFT_HUD_SAFE.x:
		top = LEFT_HUD_SAFE.y
	elif edge.x > safe_rect.end.x - MAP_SAFE.x:
		top = MAP_SAFE.y
	edge.y = clampf(edge.y, safe_rect.position.y + top, _lowest(edge.x, safe_rect))
	return edge


## How low a pointer may stand at `x`.
func _lowest(x: float, safe_rect: Rect2) -> float:
	return safe_rect.end.y - (BUTTONS_SAFE.y if x > safe_rect.end.x - BUTTONS_SAFE.x
		else BOTTOM_HUD_SAFE_Y)


func _clear_of_first(at: Vector2, safe_rect: Rect2) -> Vector2:
	if first == null or not is_instance_valid(first) or not first._showing \
			or absf(at.x - first.position.x) > APART * 2.0 \
			or absf(at.y - first.position.y) >= APART:
		return at
	# Below if there is room for it and its word, otherwise above.
	var below: float = first.position.y + APART
	var fits: bool = below <= _lowest(at.x, safe_rect)
	return Vector2(at.x, below if fits else first.position.y - APART)


func _fade(on: bool) -> void:
	if on == _showing:
		return
	_showing = on
	set_process(on)
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_generation += 1
	var generation: int = _fade_generation
	if on:
		visible = true
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 1.0 if on else 0.0, 0.2)
	_fade_tween.finished.connect(_finish_fade.bind(on, generation))


func _finish_fade(on: bool, generation: int) -> void:
	if generation != _fade_generation:
		return
	if not on:
		visible = false


## The control itself is turned to the target, so the pointer lies along it.
func _draw() -> void:
	var beat: float = 0.5 + 0.5 * sin(_pulse)
	draw_pointer(self, Vector2.ZERO, 0.0, _mark, _tint, beat * (0.5 + 0.5 * _urgency), -rotation)


## A bright drop whose tip leads the way at `angle`, and on it a sign of what waits there.
##
## The drop turns; the sign does not, so a crown is always a crown. `upright` is the angle that
## stands straight on the screen for whoever draws. `beat` 0..1 pushes it towards the target.
static func draw_pointer(
	canvas: CanvasItem, at: Vector2, angle: float, mark: Mark, tint: Color, beat: float,
	upright: float = 0.0
) -> void:
	var way: Vector2 = Vector2.from_angle(angle)
	var middle: Vector2 = at + way * 3.0 * beat
	MoonLight.glow(canvas, middle, 32.0 + 3.0 * beat, Color(tint, 0.55))
	for step in 3:
		MoonLight.glow(canvas, at + way * (1.5 * beat - 17.0 - 6.0 * float(step)),
			4.6 - 1.1 * float(step), Color(tint.lightened(0.3), 0.8 - 0.22 * float(step)))
	_stamp(canvas, 0, middle, 40.0, angle, tint.lightened(0.12))
	_stamp(canvas, int(SIGNS.get(mark, 1)), middle - way * 2.4, 16.5, upright, Color.WHITE)


## Only the sign of a mark, for the small map.
static func stamp_sign(canvas: CanvasItem, mark: Mark, at: Vector2, wide: float) -> void:
	_stamp(canvas, int(SIGNS.get(mark, 1)), at, wide, 0.0, Color.WHITE)


static func _stamp(
	canvas: CanvasItem, cell: int, at: Vector2, width: float, angle: float, tint: Color
) -> void:
	canvas.draw_set_transform(at, angle)
	canvas.draw_texture_rect_region(SHEET, Rect2(-width * 0.5, -width * 0.5, width, width),
		Rect2(float(cell) * CELL, 0.0, CELL, CELL), tint)
	canvas.draw_set_transform(Vector2.ZERO)
