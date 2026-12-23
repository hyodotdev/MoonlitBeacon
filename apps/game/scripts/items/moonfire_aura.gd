class_name MoonfireAura
extends Node2D

## Embers that keep the player company while moonfire is awake: blue for the power of the moment,
## more of them and golden once a beacon has locked it in.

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


## Embers that drift round the body, each at its own height and pace. No ring.
func _draw() -> void:
	if not _active:
		return

	var ember_count: int = 6 if _locked else 4
	for i in ember_count:
		var angle: float = _spin * 0.6 + TAU * float(i) / float(ember_count)
		var out: float = lerpf(INNER_RADIUS, OUTER_RADIUS, 0.5 + 0.5 * sin(_pulse * 0.31 + float(i) * 2.1))
		var at := Vector2(cos(angle) * out, sin(angle) * out * 0.62 - 6.0 * sin(_pulse * 0.4 + float(i) * 1.7))
		var frame: int = posmod(roundi(_pulse * 1.5) + i * 2, STAR_FRAMES)
		draw_texture_rect_region(STAR, Rect2(at - STAR_SIZE * 0.5, STAR_SIZE),
			Rect2(float(frame) * 40.0, 0.0, 40.0, 32.0),
			MOON_GOLD.lightened(0.35) if _locked or i % 2 == 1 else MOON_BLUE.lightened(0.35))
