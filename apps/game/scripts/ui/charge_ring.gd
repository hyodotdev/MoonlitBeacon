extends Node2D

## Light ring that fills round the player's feet.
##
## It fills while standing by a beacon, and the beacon lights when it is full.
## Leave and it drains back — not a punishment, a signal to stay here.
##
## Drawn, not a picture: an ellipse lying on the ground, closing from the front to both sides
## so the last gap shuts behind the hero.

const RADIUS: Vector2 = Vector2(25.0, 13.0)
const POINTS: int = 40
const OUTLINE: Color = Color(0.05, 0.04, 0.1, 0.55)
const NORMAL_FILL: Color = Color(1.0, 0.78, 0.36)
const OVERCHARGE_FILL: Color = Color(0.86, 0.66, 1.0)

var _overcharge: bool = false
var _progress: float = 0.0


func _ready() -> void:
	# The hero carries the tint of the night; fire does not.
	self_modulate = WeaponRig.PAINT_TINT
	set_progress(0.0)


## 0 ~ 1.
func set_progress(value: float) -> void:
	var share: float = clampf(value, 0.0, 1.0)
	visible = share > 0.001
	if is_equal_approx(share, _progress):
		return
	_progress = share
	queue_redraw()


## Same ring for normal beacon charge and overcharge defense; color tells them apart.
func set_overcharge(value: bool) -> void:
	if _overcharge == value:
		return
	_overcharge = value
	queue_redraw()


func _draw() -> void:
	var tone: Color = OVERCHARGE_FILL if _overcharge else NORMAL_FILL
	var whole: PackedVector2Array = _arc(1.0)
	draw_polyline(whole, OUTLINE, 5.4, true)
	draw_polyline(whole, Color(tone, 0.28), 3.0, true)
	if _progress <= 0.001:
		return
	var lit: PackedVector2Array = _arc(_progress)
	draw_polyline(lit, tone, 3.2, true)
	draw_polyline(lit, Color(1.0, 0.98, 0.88, 0.85), 1.2, true)
	for tip in [lit[0], lit[lit.size() - 1]]:
		draw_circle(tip, 2.6, Color(1.0, 0.98, 0.88), true, -1.0, true)


func _arc(share: float) -> PackedVector2Array:
	var line: PackedVector2Array = PackedVector2Array()
	for index in POINTS + 1:
		var angle: float = PI * 0.5 + PI * share * (2.0 * float(index) / float(POINTS) - 1.0)
		line.append(Vector2(cos(angle), sin(angle)) * RADIUS)
	return line
