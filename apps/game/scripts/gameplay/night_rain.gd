class_name NightRain
extends RefCounted

## The night rain: marked circles that fall on the floor past the official win.
##
## Everything else that makes a night harder has to stop somewhere. More spirits cost frames, faster
## bullets stop being readable, and hit points alone make a fight longer, never more dangerous. Rain
## has no such ceiling: each circle is as fair as the first (the mark says where, the filling disc says
## when), and only **how many fall and how wide they are** grows with depth, for as long as the run lasts.
##
## It also answers standing still. The longer one place holds you, the harder it rains there, so a
## deep run is a race and not a farm. A new place starts dry again.

## The mark is on the floor this long before it bursts. Never shortened: the rain gets thicker, not unfair.
const FUSE: float = 1.15
const COLOR: Color = Color(0.98, 0.62, 0.55, 1.0)
## The first circle in a new place waits this long, so an entrance is never a surprise.
const GRACE: float = 4.0
## A catch-up frame drops at most this many circles.
const DROPS_PER_TICK: int = 2

var _wait: float = GRACE
var _place: int = -1
var _here: float = 0.0
## Every other circle is aimed at where you stand; the ones between fall around you.
var _aimed: bool = false


## Where circles should fall this frame. The arena marks them; this only keeps the clock.
func tick(delta: float, cycle: int, place: int, player_at: Vector2) -> Array[Vector2]:
	var drops: Array[Vector2] = []
	if place != _place:
		_place = place
		_here = 0.0
		_wait = GRACE
	if Expedition.depth(cycle) <= 0:
		return drops
	_here += delta
	_wait -= delta
	while _wait <= 0.0 and drops.size() < DROPS_PER_TICK:
		_wait += Expedition.rain_interval(cycle, _here)
		_aimed = not _aimed
		drops.append(player_at if _aimed else player_at \
			+ Vector2.RIGHT.rotated(randf() * TAU) * randf_range(30.0, 110.0))
	_wait = maxf(_wait, 0.0)
	return drops


## How long this place has held the player.
func seconds_here() -> float:
	return _here
