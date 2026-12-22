class_name MoonfireAura
extends Node2D

## Marker that orbits the player while moonfire is awake.
##
## The blue ring is the current power; the gold ring and embers show that a
## beacon has locked that power in. Drawn on integer coordinates with no
## texture so it stays sharp on a small screen.

const INNER_RADIUS: float = 17.0
const OUTER_RADIUS: float = 23.0
const MOON_BLUE: Color = Color(0.35, 0.78, 1.0, 1.0)
const MOON_GOLD: Color = Color(1.0, 0.77, 0.28, 1.0)
const REDRAW_INTERVAL: float = 1.0 / 30.0
const STAR: Texture2D = preload("res://assets/custom/world/beacon/spark.png")
const STAR_FRAMES: int = 7
const STAR_SIZE := Vector2(15.0, 12.0)

var _active: bool = false
var _locked: bool = false
var _spin: float = 0.0
var _pulse: float = 0.0
var _redraw_left: float = 0.0


func _ready() -> void:
	z_index = 2
	texture_filter = TEXTURE_FILTER_LINEAR
	visible = _active
	set_process(_active)


## Updates both the active state and the beacon-locked state.
func set_active(value: bool, locked: bool = false) -> void:
	if _active == value and _locked == locked:
		return
	_active = value
	_locked = locked
	visible = value
	set_process(value)
	queue_redraw()


func _process(delta: float) -> void:
	_spin = fposmod(_spin + delta * (2.4 if _locked else 1.8), TAU)
	_pulse += delta * (7.0 if _locked else 4.8)
	_redraw_left -= delta
	if _redraw_left <= 0.0:
		_redraw_left += REDRAW_INTERVAL
		queue_redraw()


## Two rings flowing opposite ways, plus embers on the orbit.
func _draw() -> void:
	if not _active:
		return

	var beat: float = 0.5 + 0.5 * sin(_pulse)
	MoonLight.curl(self, Vector2.ZERO, INNER_RADIUS, _spin,
		Color(MOON_BLUE, 0.62 + 0.2 * beat))
	MoonLight.curl(self, Vector2.ZERO, OUTER_RADIUS, -_spin,
		Color(MOON_GOLD, (0.78 + 0.22 * beat) if _locked else 0.55), -1.0)
	if _locked:
		MoonLight.ring(self, Vector2.ZERO, OUTER_RADIUS + 3.0,
			Color(MOON_GOLD, 0.2 + 0.14 * beat))

	# Small stars on the outer circle, opening and closing in turn.
	var ember_count: int = 6 if _locked else 4
	for i in ember_count:
		var angle: float = _spin * 0.6 + TAU * float(i) / float(ember_count)
		var at: Vector2 = Vector2.RIGHT.rotated(angle) * (OUTER_RADIUS + (3.0 if i % 2 == 0 else 0.0))
		var frame: int = posmod(roundi(_pulse * 1.5) + i * 2, STAR_FRAMES)
		draw_texture_rect_region(STAR, Rect2(at - STAR_SIZE * 0.5, STAR_SIZE),
			Rect2(float(frame) * 40.0, 0.0, 40.0, 32.0),
			MOON_GOLD.lightened(0.35) if _locked or i % 2 == 1 else MOON_BLUE.lightened(0.35))
