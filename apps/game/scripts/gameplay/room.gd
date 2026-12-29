class_name Room
extends Node2D

## One room. Bake the place from a seed.
##
## A place is described by two things: a `RoomKit` (its painted pieces and its three
## grounds) and a `RoomPlan` (where its roads, water and clearings run). This script
## puts the first on the second. **The same seed always yields the same room.**
##
## Building goes from what matters most in a fight to what matters least:
##
##   1. the plan, and from it the painted floor;
##   2. solid pieces: landmarks beside the clearings, then groves in the open ground;
##   3. everything you can walk through: road edges, shores, litter, plants;
##   4. shadows and light, once every foot is known.

const GROUND_SHADER: Shader = preload("res://shaders/storybook_ground.gdshader")
## One material for pieces that sway and one for pieces that do not, for all places.
const GROW_MATERIAL: Material = preload("res://resources/fx/storybook_grow.tres")
const STILL_MATERIAL: Material = preload("res://resources/fx/storybook_still.tres")

## Roles whose leaves move in the wind.
const GROWING: PackedStringArray = ["tree", "bush", "plant"]

## Full map size. **Much larger than the screen (808×360).**
##
## One room as one screen is gone. The camera follows and also moves vertically.
## Not fitting on screen is the point — not knowing what emerges from the dark builds tension.
const MAP: Vector2 = Vector2(1900, 1180)

## Base internal viewport size and world-camera zoom. Real world visible area is
## `VIEW / WORLD_CAMERA_ZOOM`; Arena and density tests share this single value.
const VIEW: Vector2 = Vector2(808, 360)
const WORLD_CAMERA_ZOOM: float = 1.125

## Walkable interior. Outside this is the tree belt.
##
## Old `DEFAULT_BOUNDS` was Rect2(96, 150, 616, 172) — a 172px-tall strip.
## Drawing a perspective forest ate the top with trees. A room is a clearing
## walled on all sides, so the top can open further. Area grows about 1.3×.
const PLAY: Rect2 = Rect2(90, 90, 1720, 1000)

## The painted floor runs this far past the map on every side.
const FLOOR_MARGIN: float = 100.0
## World pixels per pixel of the road and water masks.
const MASK_STEP: float = 3.0
## How softly a road or a shore fades out, in world pixels.
const MASK_FADE: float = 16.0

const OBSTACLE_GAP: float = 34.0
const MOTION_STEP: float = 4.0
## Every part of the map holds at least this many solid pieces, so no screen is a lawn.
const VIEW_COLUMNS: int = 3
const VIEW_ROWS: int = 3
const SOLIDS_PER_VIEW: int = 2

## A tall piece turns see-through while someone stands behind it.
const VEIL_ALPHA: float = 0.42
const VEIL_SPEED: float = 5.0
const VEIL_EVERY: int = 4
## Pieces lower than this hide nothing.
const HIDING_HEIGHT: float = 60.0

## Map start, four doors, and eight normal spawns stay clear regardless of seed.
##
## Beacons are rechecked by the arena each time, but start and doors are fixed
## coordinates. Reserve these zones at placement so the first frame in a new room
## never stands inside a structure. Door radius 120 covers the edge door and the
## 42px inward entrance together.
const RESERVED_POINTS: Array[Vector2] = [
	Vector2(950, 590),
	Vector2(124, 590), Vector2(1776, 590),
	Vector2(950, 124), Vector2(950, 1056),
	Vector2(160, 160), Vector2(950, 130), Vector2(1740, 160),
	Vector2(130, 590), Vector2(1770, 590),
	Vector2(160, 1020), Vector2(950, 1050), Vector2(1740, 1020),
]
const RESERVED_RADII: Array[float] = [
	140.0,
	120.0, 120.0, 120.0, 120.0,
	58.0, 58.0, 58.0, 58.0, 58.0, 58.0, 58.0, 58.0,
]

@onready var _ground: Sprite2D = $Ground
@onready var _tone: RoomTone = $Tone
@onready var _flats: Node2D = $Flats
@onready var _shadows: RoomShadows = $Shadows
@onready var _atmosphere: RoomAtmosphere = $Atmosphere
@onready var _lights: RoomLights = $Lights
@onready var _structures: Node2D = $Structures
@onready var _decor: Node2D = $Decor

var kind: RoomKind = null
var plan: RoomPlan = null
## Someone who must never be hidden. The arena sets the player; spirits are found by group.
var watched: Node2D = null

## `{at: Vector2, radius: float, variant: int, piece: String}`. No dozens of engine
## physics nodes: the player and every spirit slide on the same small circle list.
var _obstacles: Array[Dictionary] = []
## The same circles, packed: everyone who walks asks about them in every tick.
var _centres: PackedVector2Array = PackedVector2Array()
var _radii: PackedFloat32Array = PackedFloat32Array()
## Pieces that lie on the floor or float: `{region, at, turned, shade}`. Nobody walks behind
## them, so one node draws them all.
var _lying: Array[Dictionary] = []
## Every piece that stands: `{piece, at, turned, shade}`. The 3D view builds from this.
var standing: Array[Dictionary] = []
## Tall solid pieces: `{sprite, cover: Rect2, foot: float, alpha: float}`.
var _veils: Array[Dictionary] = []
var _pools: Array[Dictionary] = []
var _glows: Array[Dictionary] = []
var _veil_turn: int = 0

## Soft round stamps for the masks, by radius in mask pixels.
static var _stamps: Dictionary = {}
static var _grain: NoiseTexture2D = null


func _ready() -> void:
	_flats.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_flats.draw.connect(_draw_flats)


## Bake the room. The arena calls this.
func build(room_kind: RoomKind, seed_value: int) -> void:
	kind = room_kind
	modulate = kind.tint
	for layer: Node in [_decor, _structures]:
		_clear_children(layer)
	_lying.clear()
	standing.clear()
	_obstacles.clear()
	_centres.clear()
	_radii.clear()
	_veils.clear()
	_pools.clear()
	_glows.clear()
	_shadows.clear()
	_tone.clear()

	plan = RoomPlan.draw(int(kind.encounter), seed_value, PLAY, _gates())
	_paint_floor()

	# Solid pieces have their own dice, so changing how many flowers there are never
	# moves the walls of a fight.
	var solid_rng: RandomNumberGenerator = _dice(seed_value, "solids")
	_place_landmarks(solid_rng)
	_place_groves(solid_rng)
	_fill_views(solid_rng)

	var rng: RandomNumberGenerator = _dice(seed_value, "decor")
	_dress_border(rng)
	_dress_roads(rng)
	_dress_shores(rng)
	_dress_solids(rng)
	_dress_meadow(rng)
	_flats.queue_redraw()

	_lights.set_pools(_pools)
	_lights.set_glows(_glows)
	_scatter_light(_dice(seed_value, "floor-light"))
	_shadows.finish()
	_atmosphere.configure(kind, seed_value, PLAY)


## The 3D view draws this place: put the painted one away. What drifts in the air stays. The
## painted pieces are half the nodes of a night, so they go for good; `standing` remembers them.
func put_painting_away() -> void:
	for layer: CanvasItem in [_ground, _tone, _flats, _shadows, _lights, _structures, _decor]:
		layer.visible = false
	_lights.set_process(false)
	_veils.clear()
	for layer: Node in [_decor, _structures]:
		_clear_children(layer)
	set_process(false)


func lying() -> Array[Dictionary]:
	return _lying


func light_pools() -> Array[Dictionary]:
	return _pools + _glows


func floor_paint() -> ShaderMaterial:
	return _ground.material as ShaderMaterial


## Open ground a beacon may stand in, one point per clearing, never behind a tree or a tent.
func beacon_sites() -> Array[Vector2]:
	var result: Array[Vector2] = []
	if plan != null:
		for clearing in plan.clearings:
			result.append(nearest_in_sight(clearing, 42.0, 10.0))
	return result


func _dice(seed_value: int, purpose: String) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([seed_value, purpose, int(kind.encounter)])
	return rng


func _gates() -> Array[Vector2]:
	var middle: Vector2 = PLAY.get_center()
	return [
		Vector2(PLAY.position.x - 20.0, middle.y), Vector2(PLAY.end.x + 20.0, middle.y),
		Vector2(middle.x, PLAY.position.y - 20.0), Vector2(middle.x, PLAY.end.y + 20.0),
	]


func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


# --- floor -------------------------------------------------------------------------


func _paint_floor() -> void:
	var kit: RoomKit = kind.kit
	var size: Vector2 = MAP + Vector2.ONE * FLOOR_MARGIN * 2.0
	_ground.texture = kit.ground
	_ground.region_enabled = false
	_ground.position = Vector2.ONE * -FLOOR_MARGIN
	_ground.scale = size / kit.ground.get_size()
	_ground.modulate = kind.floor_tint

	var roads: Image = _blank_mask(size)
	for road in plan.roads:
		for index in range(0, road.size(), 2):
			_stamp(roads, road[index], RoomPlan.ROAD_WIDTH)
	_stamp(roads, plan.center(), kind.plaza)
	for clearing in plan.clearings:
		_stamp(roads, clearing, kind.plaza * 0.72)
	var water: Image = _blank_mask(size)
	for disc in plan.water:
		_stamp(water, Vector2(disc.x, disc.y), disc.z)

	var paint: ShaderMaterial = _ground.material as ShaderMaterial
	if paint == null:
		paint = ShaderMaterial.new()
		paint.shader = GROUND_SHADER
		_ground.material = paint
	paint.set_shader_parameter("ground_tex", kit.ground)
	paint.set_shader_parameter("road_tex", kit.road)
	paint.set_shader_parameter("water_tex", kit.water)
	paint.set_shader_parameter("road_mask", _mask_texture(roads))
	paint.set_shader_parameter("water_mask", _mask_texture(water))
	paint.set_shader_parameter("grain", _grain_texture())
	paint.set_shader_parameter("map_origin", Vector2.ONE * -FLOOR_MARGIN)
	paint.set_shader_parameter("map_size", size)
	paint.set_shader_parameter("flow", kind.water_flow)
	paint.set_shader_parameter("foam", kind.foam_color)


func _blank_mask(size: Vector2) -> Image:
	var mask: Image = Image.create_empty(
		ceili(size.x / MASK_STEP), ceili(size.y / MASK_STEP), false, Image.FORMAT_RGBA8)
	mask.fill(Color.BLACK)
	return mask


func _mask_texture(mask: Image) -> ImageTexture:
	mask.convert(Image.FORMAT_R8)
	return ImageTexture.create_from_image(mask)


func _stamp(mask: Image, at: Vector2, radius: float) -> void:
	var disc: Image = _soft_disc(radius)
	var half: Vector2 = Vector2(disc.get_size()) * 0.5
	var spot: Vector2 = (at + Vector2.ONE * FLOOR_MARGIN) / MASK_STEP - half
	mask.blend_rect(disc, Rect2i(Vector2i.ZERO, disc.get_size()), Vector2i(spot.round()))


## A white disc whose edge fades over `MASK_FADE`, half way at `radius`.
static func _soft_disc(radius: float) -> Image:
	var key: int = roundi(radius / MASK_STEP)
	if _stamps.has(key):
		return _stamps[key] as Image
	var solid: float = float(key)
	var fade: float = MASK_FADE / MASK_STEP
	var side: int = ceili((solid + fade) * 2.0)
	var disc: Image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var middle: float = float(side) * 0.5 - 0.5
	for y in side:
		for x in side:
			var distance: float = Vector2(float(x) - middle, float(y) - middle).length()
			var strength: float = 1.0 - smoothstep(solid - fade * 0.5, solid + fade * 0.5, distance)
			disc.set_pixel(x, y, Color(1.0, 1.0, 1.0, strength))
	_stamps[key] = disc
	return disc


## Two channels of soft noise that repeat, shared by every place.
static func _grain_texture() -> Texture2D:
	if _grain == null:
		var noise := FastNoiseLite.new()
		noise.seed = 5
		noise.frequency = 0.022
		noise.fractal_octaves = 3
		_grain = NoiseTexture2D.new()
		_grain.width = 256
		_grain.height = 256
		_grain.seamless = true
		_grain.noise = noise
	return _grain


# --- solid pieces ------------------------------------------------------------------


## Something worth walking to stands beside the clearings: a house, a windmill, a shrine.
func _place_landmarks(rng: RandomNumberGenerator) -> void:
	var names: PackedStringArray = kind.kit.names(["landmark"])
	if names.is_empty():
		return
	var order: Array[int] = [0, 1, 2, 3]
	for index in range(order.size() - 1, 0, -1):
		var other: int = rng.randi_range(0, index)
		var kept: int = order[index]
		order[index] = order[other]
		order[other] = kept
	var placed: int = 0
	for corner in order:
		if placed >= kind.landmark_count:
			break
		var piece: String = names[placed % names.size()]
		var radius: float = kind.kit.radius(piece)
		var clearing: Vector2 = plan.clearings[corner]
		# Behind the clearing first: a tall roof there hides nobody in the open ground. A house
		# that finds no room at its edge looks a little further out.
		for attempt in 120:
			var lean: float = rng.randf_range(-0.5, 0.5) + float(attempt % 40) * 0.16 \
				* (1.0 if attempt % 2 == 0 else -1.0)
			var at: Vector2 = clearing + Vector2.UP.rotated(lean) \
				* (RoomPlan.CLEARING_RADIUS + radius + 6.0 + 30.0 * floorf(attempt / 40.0))
			if _can_stand(at, radius, 4.0):
				_add_solid(piece, at, rng)
				placed += 1
				break


## Trees and rocks stand in groups with ways between them, off the roads and the water.
func _place_groves(rng: RandomNumberGenerator) -> void:
	var trees: PackedStringArray = kind.kit.names(["tree"])
	var blocks: PackedStringArray = kind.kit.names(["block"])
	var tries: int = 0
	while _obstacles.size() < kind.obstacle_count and tries < 260:
		tries += 1
		var heart: Vector2 = _random_spot(rng, 40.0)
		if not _can_stand(heart, 26.0, 8.0):
			continue
		for index in rng.randi_range(1, 3):
			var names: PackedStringArray = trees \
				if rng.randf() < kind.tree_share else blocks
			var piece: String = names[rng.randi_range(0, names.size() - 1)]
			var radius: float = kind.kit.radius(piece)
			var at: Vector2 = heart if index == 0 else heart + Vector2.RIGHT.rotated(
				rng.randf_range(0.0, TAU)) * rng.randf_range(76.0, 132.0)
			if _obstacles.size() < kind.obstacle_count and _can_stand(at, radius, 6.0):
				_add_solid(piece, at, rng)


func _fill_views(rng: RandomNumberGenerator) -> void:
	var names: PackedStringArray = kind.kit.names(["tree", "block"])
	for view in view_samples():
		var inside: Rect2 = view.grow(-24.0)
		var missing: int = SOLIDS_PER_VIEW - _solids_in(view)
		for attempt in 220:
			if missing <= 0:
				break
			var piece: String = names[rng.randi_range(0, names.size() - 1)]
			var at: Vector2 = inside.position + Vector2(rng.randf(), rng.randf()) * inside.size
			# The last tries may stand at the very edge of a road.
			if _can_stand(at, kind.kit.radius(piece), 6.0 if attempt < 50 else -8.0):
				_add_solid(piece, at, rng)
				missing -= 1


## Nine camera views spread over the map, as far apart as the camera can go.
static func view_samples() -> Array[Rect2]:
	var size: Vector2 = VIEW / WORLD_CAMERA_ZOOM
	var result: Array[Rect2] = []
	for row in VIEW_ROWS:
		for column in VIEW_COLUMNS:
			result.append(Rect2(Vector2(
				(MAP.x - size.x) * float(column) / float(VIEW_COLUMNS - 1),
				(MAP.y - size.y) * float(row) / float(VIEW_ROWS - 1)), size))
	return result


func _solids_in(view: Rect2) -> int:
	var count: int = 0
	for obstacle in _obstacles:
		count += int(view.has_point(obstacle["at"]))
	return count


func _random_spot(rng: RandomNumberGenerator, inset: float) -> Vector2:
	return Vector2(
		rng.randf_range(PLAY.position.x + inset, PLAY.end.x - inset),
		rng.randf_range(PLAY.position.y + inset, PLAY.end.y - inset))


## Whether a solid piece may stand here: inside, off roads, water and clearings, clear of
## every point the game needs open, and far enough from its neighbours to walk between.
func _can_stand(at: Vector2, radius: float, off_road: float) -> bool:
	if not PLAY.grow(-(radius + 18.0)).has_point(at):
		return false
	if plan.open_distance(at) < radius + off_road or plan.water_distance(at) < radius + 6.0:
		return false
	for index in RESERVED_POINTS.size():
		var kept: float = radius + RESERVED_RADII[index]
		if at.distance_squared_to(RESERVED_POINTS[index]) < kept * kept:
			return false
	for obstacle in _obstacles:
		var apart: float = radius + float(obstacle["radius"]) + OBSTACLE_GAP
		if at.distance_squared_to(obstacle["at"] as Vector2) < apart * apart:
			return false
	return true


func _add_solid(piece: String, at: Vector2, rng: RandomNumberGenerator) -> void:
	var kit: RoomKit = kind.kit
	var role: String = kit.role(piece)
	var radius: float = kit.radius(piece)
	var sprite: Sprite2D = _add_piece(
		_structures, piece, at, role == "tree" and rng.randf() < 0.5, rng.randf_range(0.95, 1.0))
	_obstacles.append({
		"at": at, "radius": radius,
		"variant": kit.pieces.keys().find(piece), "piece": piece,
	})
	if role != "block":
		var size: Vector2 = kit.size(piece)
		var foot: Vector2 = kit.foot(piece)
		# Leave the trunk out: whoever stands beside it is in plain sight.
		_veils.append({
			"sprite": sprite, "alpha": 1.0, "foot": at.y,
			"cover": Rect2(at.x - size.x * 0.42, at.y - foot.y + 6.0,
				size.x * 0.84, foot.y - 4.0),
		})


# --- pieces you walk through -------------------------------------------------------


## A ring of trees and thickets outside the playable ground. No collision bodies: the
## player is held in by clamping coordinates.
func _dress_border(rng: RandomNumberGenerator) -> void:
	var trees: PackedStringArray = _names_or(["tree"], kind.border_pieces)
	var low: PackedStringArray = kind.kit.names(["bush", "stone"])
	var step: float = kind.border_step * 1.25
	for row in 2:
		var x: float = -20.0 + step * 0.5 * float(row)
		while x < MAP.x + 40.0:
			var sway: float = rng.randf_range(-0.25, 0.25) * step
			_add_decor(rng, trees, Vector2(x + sway, 34.0 + 40.0 * row + rng.randf_range(-8, 8)))
			# Crowns are tall: at the bottom they start further out, so they never cover
			# the ground somebody is fighting on.
			_add_decor(rng, trees, Vector2(
				x - sway, PLAY.end.y + 160.0 + 34.0 * row + rng.randf_range(-6, 6)))
			x += step
	for row in 2:
		var y: float = 110.0 + 30.0 * float(row)
		while y < PLAY.end.y + 70.0:
			for side: float in [0.0, 1.0]:
				var inset: float = 40.0 - 46.0 * float(row) + rng.randf_range(-8.0, 8.0)
				_add_decor(rng, trees, Vector2(lerpf(inset, MAP.x - inset, side), y
					+ rng.randf_range(-10.0, 10.0)))
			y += step * 0.95
	# A low hedge in front ties the trunks to the ground.
	var along: float = 0.0
	while along < MAP.x:
		_add_decor(rng, low, Vector2(along, PLAY.position.y - rng.randf_range(-4.0, 14.0)))
		_add_decor(rng, low, Vector2(along + 20.0, PLAY.end.y + rng.randf_range(18.0, 40.0)))
		along += rng.randf_range(54.0, 92.0)


func _dress_roads(rng: RandomNumberGenerator) -> void:
	var small: PackedStringArray = kind.kit.names(["plant", "stone"])
	var lamps: PackedStringArray = kind.kit.names(["lamp"])
	var flats: PackedStringArray = _names_or(["flat"], kind.road_flats)
	var lit: Array[Vector2] = []
	for road in plan.roads:
		var since: float = rng.randf_range(20.0, 60.0)
		for index in range(1, road.size() - 1):
			since -= RoomPlan.STEP
			if since > 0.0:
				continue
			since = rng.randf_range(30.0, 62.0)
			var side: Vector2 = (road[index + 1] - road[index - 1]).orthogonal().normalized() \
				* (1.0 if rng.randf() < 0.5 else -1.0)
			var at: Vector2 = road[index] + side * (RoomPlan.ROAD_WIDTH + rng.randf_range(7.0, 16.0))
			if not PLAY.has_point(at) or not is_clear(at, 9.0) or plan.water_distance(at) < 8.0 \
					or plan.road_distance(at) < 2.0:
				continue
			if _far_from(lit, at, kind.lamp_spacing) and _far_from(plan.clearings, at, 70.0):
				lit.append(at)
				_add_decor(rng, lamps, at)
			elif not flats.is_empty() and rng.randf() < 0.14:
				_add_flat(flats[rng.randi_range(0, flats.size() - 1)], at, rng)
			else:
				_add_decor(rng, small, at)
	# A signpost where the way to each clearing leaves the bigger road.
	for index in range(4, mini(8, plan.roads.size())):
		var branch: PackedVector2Array = plan.roads[index]
		if branch.size() < 6:
			continue
		var side: Vector2 = (branch[5] - branch[2]).orthogonal().normalized()
		for reach: float in [40.0, -40.0]:
			var at: Vector2 = branch[4] + side * reach
			if is_clear(at, 14.0) and plan.road_distance(at) > 4.0 and plan.water_distance(at) > 8.0 \
					and at.distance_to(plan.center()) > 90.0:
				_add_decor(rng, kind.kit.names(["sign"]), at)
				break


func _dress_shores(rng: RandomNumberGenerator) -> void:
	var shore: PackedStringArray = _names_or(["plant", "stone"], kind.shore_pieces)
	var floats: PackedStringArray = kind.kit.names(["float"])
	var used: Array[Vector2] = []
	for disc in plan.water:
		for attempt in kind.shore_density:
			var turn: Vector2 = Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU))
			var middle: Vector2 = Vector2(disc.x, disc.y)
			var at: Vector2 = middle + turn * (disc.z + rng.randf_range(5.0, 12.0))
			if PLAY.has_point(at) and plan.water_distance(at) > 3.0 and plan.road_distance(at) > 5.0 \
					and is_clear(at, 9.0) and _far_from(used, at, 27.0):
				used.append(at)
				_add_decor(rng, shore, at)
			var wet: Vector2 = middle + turn * disc.z * rng.randf_range(0.0, 0.7)
			if not floats.is_empty() and rng.randf() < 0.3 and PLAY.has_point(wet) \
					and plan.water_distance(wet) < -13.0 and plan.road_distance(wet) > 15.0 \
					and _far_from(used, wet, 40.0):
				used.append(wet)
				_add_flat(floats[rng.randi_range(0, floats.size() - 1)], wet, rng)


## Plants gather at the foot of a tree; barrels and rugs gather round a home.
func _dress_solids(rng: RandomNumberGenerator) -> void:
	var plants: PackedStringArray = kind.kit.names(["bush", "plant"])
	var things: PackedStringArray = kind.kit.names(["thing"])
	var flats: PackedStringArray = _names_or(["flat"], kind.home_flats)
	var taken: Array[Vector2] = []
	for obstacle in _obstacles.duplicate():
		var home: bool = kind.kit.role(str(obstacle["piece"])) == "landmark"
		var center: Vector2 = obstacle["at"]
		var radius: float = float(obstacle["radius"])
		_shadows.add_shade(center + Vector2(4.0, 3.0), Vector2(radius * 2.1, radius * 0.95), 0.18)
		for index in rng.randi_range(4, 6) if home else rng.randi_range(1, 3):
			var at: Vector2 = center + Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) \
				* (radius + rng.randf_range(12.0, 40.0 if home else 24.0))
			if not PLAY.has_point(at) or not is_clear(at, 9.0) or plan.water_distance(at) < 8.0 \
					or plan.road_distance(at) < 4.0 or not _far_from(taken, at, 20.0):
				continue
			taken.append(at)
			if home and rng.randf() < 0.3 and not flats.is_empty():
				_add_flat(flats[rng.randi_range(0, flats.size() - 1)], at, rng)
			else:
				_add_decor(rng, things if home or rng.randf() < kind.litter_share else plants, at)


## Drifts of flowers and grass in what is left: a few kinds together, not one of each.
func _dress_meadow(rng: RandomNumberGenerator) -> void:
	var plants: PackedStringArray = kind.kit.names(["plant"])
	var bushes: PackedStringArray = kind.kit.names(["bush", "stone"])
	for drift in kind.drift_count:
		var heart: Vector2 = _random_spot(rng, 20.0)
		if plan.road_distance(heart) < 10.0 or plan.water_distance(heart) < 14.0:
			continue
		var plant: String = plants[rng.randi_range(0, plants.size() - 1)]
		for index in rng.randi_range(2, 4):
			var at: Vector2 = heart + Vector2(rng.randf_range(-40, 40), rng.randf_range(-24, 24))
			if not PLAY.has_point(at) or not is_clear(at, 9.0) or plan.road_distance(at) < 5.0 \
					or plan.water_distance(at) < 8.0:
				continue
			if index == 0 and rng.randf() < 0.45 and plan.open_distance(at) > 0.0:
				_add_decor(rng, bushes, at)
			else:
				_add_decor(rng, PackedStringArray([plant]), at)


func _names_or(roles: PackedStringArray, chosen: PackedStringArray) -> PackedStringArray:
	return chosen if not chosen.is_empty() else kind.kit.names(roles)


func _far_from(points: Array[Vector2], at: Vector2, distance: float) -> bool:
	for point in points:
		if at.distance_squared_to(point) < distance * distance:
			return false
	return true


func _add_decor(rng: RandomNumberGenerator, names: PackedStringArray, at: Vector2) -> void:
	if names.is_empty():
		return
	var piece: String = names[rng.randi_range(0, names.size() - 1)]
	var turned: bool = kind.kit.role(piece) != "sign" and rng.randf() < 0.5
	_add_piece(_decor, piece, at, turned, rng.randf_range(0.9, 1.0))


func _add_flat(piece: String, at: Vector2, rng: RandomNumberGenerator) -> void:
	_lying.append({
		"region": kind.kit.pieces[piece]["region"], "at": at,
		"turned": rng.randf() < 0.5, "shade": rng.randf_range(0.9, 1.0),
	})


func _draw_flats() -> void:
	for flat in _lying:
		var region: Rect2 = flat["region"]
		var size: Vector2 = region.size / RoomKit.TEXELS
		var shade: float = flat["shade"]
		var spot := Rect2((flat["at"] as Vector2) - size * 0.5, size)
		if flat["turned"]:
			spot.size.x = -size.x
		_flats.draw_texture_rect_region(
			kind.kit.atlas, spot, region, Color(shade, shade, shade))


## One picture with its foot on `at`, its shadow and its light.
func _add_piece(
		parent: Node2D, piece: String, at: Vector2, turned: bool, shade: float) -> Sprite2D:
	var kit: RoomKit = kind.kit
	var region: Rect2 = kit.pieces[piece]["region"]
	var foot: Vector2 = kit.foot(piece)
	var role: String = kit.role(piece)
	standing.append({"piece": piece, "at": at, "turned": turned, "shade": shade})
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = kit.atlas
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.centered = false
	sprite.flip_h = turned
	var shown: float = kit.grow(piece) / RoomKit.TEXELS
	sprite.scale = Vector2.ONE * shown
	if turned:
		foot.x = kit.size(piece).x - foot.x
	sprite.offset = -foot / shown
	sprite.position = at
	sprite.modulate = Color(shade, shade, shade)
	parent.add_child(sprite)
	sprite.material = GROW_MATERIAL if role in GROWING else STILL_MATERIAL

	var size: Vector2 = kit.size(piece)
	var base: float = kit.radius(piece) * 0.9
	if base <= 0.0:
		base = size.x * (0.12 if role == "lamp" or role == "sign" else 0.34)
	_shadows.add_cast(at, base, minf(size.y, 84.0) * 0.8, 0.34)

	var light: Vector3 = kit.light(piece)
	if light.z > 0.0:
		var lamp: Vector2 = at + Vector2(-light.x if turned else light.x, -light.y * 0.12)
		if role == "plant":
			_glows.append({
				"at": lamp, "radius": light.z, "lag": at.x * 0.13,
				"color": Color(0.16, 0.5, 0.52, 0.5),
			})
		else:
			_pools.append({"at": lamp, "radius": light.z, "color": kind.light_color})
	return sprite


## Colour patches and moonlight over the floor.
func _scatter_light(rng: RandomNumberGenerator) -> void:
	if not kind.tone_colors.is_empty():
		for i in kind.tone_count:
			var width: float = rng.randf_range(90.0, 210.0)
			_tone.add_patch(
				Vector2(rng.randf_range(0.0, MAP.x), rng.randf_range(0.0, MAP.y)),
				Vector2(width, width * rng.randf_range(0.42, 0.6)),
				kind.tone_colors[rng.randi_range(0, kind.tone_colors.size() - 1)])
	_tone.finish()

	var dapples: Array[Dictionary] = []
	for i in kind.dapple_count:
		var width: float = rng.randf_range(46.0, 110.0)
		dapples.append({
			"at": _random_spot(rng, 0.0),
			"size": Vector2(width, width * 0.55),
			"color": kind.dapple_color,
			"lag": rng.randf_range(0.0, TAU),
		})
	_lights.set_dapples(dapples)


# --- seeing past tall pieces -------------------------------------------------------


func _process(delta: float) -> void:
	_veil_turn = (_veil_turn + 1) % VEIL_EVERY
	var look: bool = _veil_turn == 0
	var hidden: Array[Vector2] = []
	if look:
		hidden = _people()
	for veil in _veils:
		if look:
			var cover: Rect2 = veil["cover"]
			veil["alpha"] = 1.0
			for at in hidden:
				if cover.has_point(at) and at.y < float(veil["foot"]):
					veil["alpha"] = VEIL_ALPHA
					break
		var sprite: Sprite2D = veil["sprite"]
		var target: float = float(veil["alpha"])
		if not is_equal_approx(sprite.modulate.a, target):
			sprite.modulate.a = move_toward(sprite.modulate.a, target, VEIL_SPEED * delta)


## Feet of everyone who must stay visible.
func _people() -> Array[Vector2]:
	var result: Array[Vector2] = []
	if watched != null and is_instance_valid(watched):
		result.append(watched.global_position)
	for spirit in get_tree().get_nodes_in_group("spirits"):
		result.append((spirit as Node2D).global_position)
	return result


# --- terrain the game asks about ---------------------------------------------------


## Can an object of radius `radius` sit at `at` without hitting structures or bounds.
##
## Beacons, spawns, player, and spirits all share this test. Add `margin` only when
## art and interact range must stay clear too, as with beacons.
func is_clear(at: Vector2, radius: float = 0.0, margin: float = 0.0) -> bool:
	var clearance: float = maxf(radius + margin, 0.0)
	var inset: Rect2 = PLAY.grow(-clearance)
	if not inset.has_point(at):
		return false
	for obstacle in _obstacles:
		var center: Vector2 = obstacle["at"]
		var distance: float = float(obstacle["radius"]) + clearance
		if at.distance_squared_to(center) < distance * distance:
			return false
	return true


## Push a blocked point to the nearest clear spot.
##
## Structures sit far enough apart that one or two pushes usually finish. Even the
## worst multi-circle overlap tries twelve pushes, then a fixed-angle ring search.
func nearest_clear(at: Vector2, radius: float = 0.0, margin: float = 0.0) -> Vector2:
	var clearance: float = maxf(radius + margin, 0.0)
	var result: Vector2 = _clamp_with_clearance(at, clearance)
	for pass_index in 12:
		var moved: bool = false
		for obstacle_index in _obstacles.size():
			var obstacle: Dictionary = _obstacles[obstacle_index]
			var center: Vector2 = obstacle["at"]
			var distance: float = float(obstacle["radius"]) + clearance
			var offset: Vector2 = result - center
			if offset.length_squared() >= distance * distance:
				continue
			if offset.length_squared() < 0.0001:
				offset = Vector2.RIGHT.rotated(float(obstacle_index) * 0.73)
			result = center + offset.normalized() * distance
			result = _clamp_with_clearance(result, clearance)
			moved = true
		if not moved and is_clear(result, radius, margin):
			return result
		# Consume the loop index for real so intent stays without a GDScript warning.
		if pass_index == 11:
			break

	var origin: Vector2 = _clamp_with_clearance(at, clearance)
	for ring in range(1, 25):
		var reach: float = float(ring) * 10.0
		for spoke in 16:
			var candidate: Vector2 = origin + Vector2.RIGHT.rotated(
				TAU * float(spoke) / 16.0) * reach
			candidate = _clamp_with_clearance(candidate, clearance)
			if is_clear(candidate, radius, margin):
				return candidate
	return result


## Whether a tall piece standing in front hides what stands at `at`.
func is_behind(at: Vector2) -> bool:
	for one in standing:
		var foot: Vector2 = one["at"]
		if at.y >= foot.y:
			continue
		var size: Vector2 = kind.kit.size(one["piece"])
		if size.y > HIDING_HEIGHT and absf(at.x - foot.x) < size.x * 0.46 \
				and at.y > foot.y - size.y:
			return true
	return false


## `nearest_clear()` for something the player has to find: also out from behind tall pieces.
## Falls back to the clear spot when everything around is covered.
func nearest_in_sight(at: Vector2, radius: float = 0.0, margin: float = 0.0) -> Vector2:
	var clear: Vector2 = nearest_clear(at, radius, margin)
	if not is_behind(clear):
		return clear
	for ring in range(1, 13):
		for spoke in 16:
			var candidate: Vector2 = clear + Vector2.DOWN.rotated(
				TAU * float(spoke) / 16.0) * float(ring) * 10.0
			if is_clear(candidate, radius, margin) and not is_behind(candidate):
				return candidate
	return clear


## Split one physics tick of motion into small steps and slide along circle structures.
##
## Player and spirits call the same path, so neither alone cheats through walls.
## `steer_around` is only for AI that keeps re-aiming. Head-on into a circle center
## makes ordinary tangent projection zero and sticks forever on the same rim point,
## so each structure steps aside a fixed way to break the deadlock. Player motion and
## locked-direction charges do not rewrite the input path.
func resolve_terrain_motion(
		at: Vector2,
		motion: Vector2,
		radius: float = 4.0,
		steer_around: bool = false,
	) -> Vector2:
	if _is_open_ground(at, radius + motion.length() + 0.01):
		return at + motion
	var result: Vector2 = nearest_clear(at, radius)
	if motion.length_squared() < 0.0001:
		return result
	var steps: int = maxi(ceili(motion.length() / MOTION_STEP), 1)
	var step: Vector2 = motion / float(steps)
	for index in steps:
		var wanted: Vector2 = _clamp_with_clearance(result + step, radius)
		var blocker_index: int = _blocking_obstacle_index(wanted, radius)
		if steer_around and blocker_index >= 0:
			var tangent: Vector2 = _avoidance_tangent(
				result, step, blocker_index)
			var slid: bool = false
			for direction in [tangent, -tangent]:
				var slide: Vector2 = _clamp_with_clearance(
					result + direction * step.length(), radius)
				slide = _push_from_obstacles(slide, radius, index)
				if is_clear(slide, radius) \
						and slide.distance_squared_to(result) > 0.0001:
					result = slide
					slid = true
					break
			if not slid:
				var blocked: Vector2 = _push_from_obstacles(
					wanted, radius, index)
				if is_clear(blocked, radius):
					result = blocked
			continue

		var candidate: Vector2 = wanted
		candidate = _push_from_obstacles(candidate, radius, index)
		if is_clear(candidate, radius):
			result = candidate
	return result


## First structure a circular body meets traveling from `from` to `to`.
##
## Result is `{at, normal, obstacle_index, fraction}`, or empty if none.
## Solves the whole segment against an expanded hit circle, not just endpoints, so
## large-delta projectiles do not tunnel through thin structures.
func first_terrain_intersection(
		from: Vector2,
		to: Vector2,
		radius: float = 0.0,
	) -> Dictionary:
	var motion: Vector2 = to - from
	var motion_squared: float = motion.length_squared()
	var best_fraction: float = INF
	var best_index: int = -1
	var sweep_radius: float = maxf(radius, 0.0)
	var low_x: float = minf(from.x, to.x)
	var high_x: float = maxf(from.x, to.x)
	var low_y: float = minf(from.y, to.y)
	var high_y: float = maxf(from.y, to.y)

	for obstacle_index in _obstacles.size():
		var obstacle: Dictionary = _obstacles[obstacle_index]
		var center: Vector2 = obstacle["at"]
		var expanded: float = float(obstacle["radius"]) + sweep_radius
		# Hostile bolts (24-cap) call this every physics tick. Compare the segment AABB
		# to the circle bounds first so distant ones never reach a square-root.
		if center.x + expanded < low_x or center.x - expanded > high_x \
				or center.y + expanded < low_y or center.y - expanded > high_y:
			continue
		var relative: Vector2 = from - center
		var c: float = relative.length_squared() - expanded * expanded
		var fraction: float = INF
		if c <= 0.0:
			fraction = 0.0
		elif motion_squared > 0.000001:
			var b: float = 2.0 * relative.dot(motion)
			var discriminant: float = b * b - 4.0 * motion_squared * c
			if discriminant >= 0.0:
				var root: float = (-b - sqrt(discriminant)) \
					/ (2.0 * motion_squared)
				if root >= 0.0 and root <= 1.0:
					fraction = root
		if fraction < best_fraction:
			best_fraction = fraction
			best_index = obstacle_index

	if best_index < 0:
		return {}
	var hit_at: Vector2 = from + motion * best_fraction
	var hit_center: Vector2 = _obstacles[best_index]["at"]
	var normal: Vector2 = hit_at - hit_center
	if normal.length_squared() <= 0.000001:
		normal = -motion.normalized() if motion_squared > 0.000001 else Vector2.RIGHT
	else:
		normal = normal.normalized()
	return {
		"at": hit_at,
		"normal": normal,
		"obstacle_index": best_index,
		"fraction": best_fraction,
	}


## Light bool API over the terrain sweep. Callers that need no hit position —
## hostile projectiles, line-of-sight — need not carry a dictionary result outward.
func segment_hits_terrain(
		from: Vector2,
		to: Vector2,
		radius: float = 0.0,
	) -> bool:
	return not first_terrain_intersection(from, to, radius).is_empty()


## Nothing within `reach`: no step can touch a structure or the edge of the map.
func _is_open_ground(at: Vector2, reach: float) -> bool:
	if not PLAY.grow(-reach).has_point(at):
		return false
	if _centres.size() != _obstacles.size():
		_pack_obstacles()
	for index in _centres.size():
		var distance: float = _radii[index] + reach
		if at.distance_squared_to(_centres[index]) < distance * distance:
			return false
	return true


func _pack_obstacles() -> void:
	_centres.clear()
	_radii.clear()
	for obstacle in _obstacles:
		_centres.append(obstacle["at"])
		_radii.append(float(obstacle["radius"]))


func _blocking_obstacle_index(at: Vector2, radius: float) -> int:
	for obstacle_index in _obstacles.size():
		var obstacle: Dictionary = _obstacles[obstacle_index]
		var center: Vector2 = obstacle["at"]
		var distance: float = float(obstacle["radius"]) + radius
		if at.distance_squared_to(center) < distance * distance:
			return obstacle_index
	return -1


## Follow the current motion's tangent; on a dead-on hit pick turn side from the
## structure index. After the first step the new tangent keeps choosing the same
## side so motion does not jitter left/right.
func _avoidance_tangent(
		at: Vector2,
		step: Vector2,
		obstacle_index: int,
	) -> Vector2:
	var center: Vector2 = _obstacles[obstacle_index]["at"]
	var normal: Vector2 = at - center
	if normal.length_squared() < 0.0001:
		normal = -step.normalized()
	else:
		normal = normal.normalized()

	var tangent: Vector2 = step - normal * step.dot(normal)
	if tangent.length_squared() <= step.length_squared() * 0.0001:
		var turn: float = 1.0 if obstacle_index % 2 == 0 else -1.0
		return normal.rotated(turn * PI * 0.5)
	return tangent.normalized()


func _push_from_obstacles(at: Vector2, radius: float, step_index: int) -> Vector2:
	var result: Vector2 = at
	for pass_index in 4:
		var moved: bool = false
		for obstacle_index in _obstacles.size():
			var obstacle: Dictionary = _obstacles[obstacle_index]
			var center: Vector2 = obstacle["at"]
			var distance: float = float(obstacle["radius"]) + radius
			var offset: Vector2 = result - center
			if offset.length_squared() >= distance * distance:
				continue
			if offset.length_squared() < 0.0001:
				offset = Vector2.RIGHT.rotated(
					float(step_index + obstacle_index + pass_index) * 0.61)
			result = center + offset.normalized() * distance
			result = _clamp_with_clearance(result, radius)
			moved = true
		if not moved:
			break
	return result


func _clamp_with_clearance(at: Vector2, clearance: float) -> Vector2:
	return Vector2(
		clampf(at.x, PLAY.position.x + clearance, PLAY.end.x - clearance),
		clampf(at.y, PLAY.position.y + clearance, PLAY.end.y - clearance))


## Narrow API so deterministic / safe-placement regression tests do not depend on engine node order.
func terrain_obstacle_count() -> int:
	return _obstacles.size()


func terrain_obstacle_signature() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for obstacle in _obstacles:
		var at: Vector2 = obstacle["at"]
		parts.append("%d,%d,%d" % [
			roundi(at.x), roundi(at.y), int(obstacle["variant"])])
	return "|".join(parts)


func terrain_obstacle_snapshot() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for obstacle in _obstacles:
		result.append(obstacle.duplicate())
	return result


## Pull into the playable area.
##
## Raids place spirits on a ring around the player; at the map edge
## **half that ring sits outside the wall.** Spirits spawned outside never walk
## in, so the raid count is wrong. Pull inward so the count matches.
func clamp_to_play(at: Vector2) -> Vector2:
	return Vector2(
		clampf(at.x, PLAY.position.x, PLAY.end.x),
		clampf(at.y, PLAY.position.y, PLAY.end.y))


## Freeze this room's firelight for a store capture. See `RoomLights`.
func debug_settle_lights() -> void:
	if _lights != null:
		_lights.debug_settle_lights()
	if _atmosphere != null:
		_atmosphere.debug_settle()
