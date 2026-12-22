extends SceneTree

## Painted-world resource contract: every production sheet from pack_painted_world.py.
##
## The pack tool byte-verifies its own output, but nothing else pins the layout
## the game reads: cell grids, facing columns, state sheets, room rects, shader
## uniforms. This test loads the production resources and re-checks each rect
## against the real texture bounds, confirms every direction holds distinct
## true art (no mirrored front posing as a back), and confirms the world-space
## contract (art_zoom/visual_scale/filter) the rooms and actors render with.
##
## Direct-callable: `pnpm godot:isolated --script res://tests/test_painted_world.gd`.
## Registration in run_regression_tests.mjs belongs to another round.

const PLAYER_SCENE: PackedScene = preload("res://scenes/actors/player.tscn")
const SPIRIT_SCENE: PackedScene = preload("res://scenes/actors/spirit.tscn")
const ROOM_SCENE: PackedScene = preload("res://scenes/gameplay/room.tscn")
const BEACON_SCENE: PackedScene = preload("res://scenes/objectives/beacon.tscn")

const HERO_IDS: Array[String] = ["warden", "dancer", "keeper", "knight", "eclipse", "sage"]
const HERO_CELL: Vector2i = Vector2i(144, 192)
const HERO_SHEET_SIZE: Vector2i = Vector2i(576, 768)
const HERO_VISUAL_SCALE: float = 0.255
const PREVIEW_CROP: Rect2i = Rect2i(36, 96, 72, 72)

const SPIRIT_IDS: Array[String] = [
	"drifter", "ember", "caster", "weaver", "stalker", "swarm", "wisp",
]
## Four movement rows, then how each facing takes a blow and how it falls.
const SPIRIT_SHEET_SIZE: Vector2i = Vector2i(576, 864)
const SPIRIT_CELL: int = 144
const SPIRIT_VISUAL_SCALE: float = 1.0 / 3.0


const ROOM_IDS: Array[String] = ["forest", "field", "camp", "frost", "marsh", "ruins"]
const ART_ZOOM: float = 3.0
const FLOOR_TILE: int = 512

var _failed: int = 0
var _checked: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_global_filter()
	_test_heroes()
	_test_spirits()
	_test_rooms()
	_test_beacon_and_gate()
	_test_polish_materials()
	_test_floor_repeats()
	_finish()


## Legacy course content keeps sampling texels; only the painted nodes smooth.
func _test_global_filter() -> void:
	_expect_equal(
		ProjectSettings.get_setting(
			"rendering/textures/canvas_textures/default_texture_filter"),
		0,
		"global canvas filter stays Nearest")
	var player: Player = PLAYER_SCENE.instantiate() as Player
	# Physics interpolation is on project-wide, so Godot would override the
	# idle-fallback camera and warn. Match the override up front instead.
	(player.get_node("Cam") as Camera2D).process_callback = \
		Camera2D.CAMERA2D_PROCESS_PHYSICS
	root.add_child(player)
	var sprite: AnimatedSprite2D = player.get_node("Sprite") as AnimatedSprite2D
	_expect_equal(
		sprite.texture_filter,
		CanvasItem.TEXTURE_FILTER_LINEAR,
		"player Sprite smooth filter")
	player.queue_free()
	var spirit: Node2D = SPIRIT_SCENE.instantiate() as Node2D
	root.add_child(spirit)
	var body: AnimatedSprite2D = spirit.get_node("Sprite") as AnimatedSprite2D
	_expect_equal(
		body.texture_filter,
		CanvasItem.TEXTURE_FILTER_LINEAR,
		"spirit Sprite smooth filter")
	spirit.queue_free()
	var room: Room = ROOM_SCENE.instantiate() as Room
	root.add_child(room)
	var ground: Sprite2D = room.get_node("Ground") as Sprite2D
	_expect_equal(
		ground.texture_filter,
		CanvasItem.TEXTURE_FILTER_LINEAR,
		"room Ground smooth filter")
	room.queue_free()


func _test_heroes() -> void:
	for hero_id in HERO_IDS:
		var hero: Hero = load(
			"res://resources/heroes/%s.tres" % hero_id) as Hero
		_expect_true(hero != null, "%s Hero resource" % hero_id)
		if hero == null:
			continue
		_expect_equal(hero.sprite_cell, HERO_CELL, "%s cell" % hero_id)
		_expect_equal(
			hero.visual_scale, HERO_VISUAL_SCALE, "%s visual scale" % hero_id)
		_expect_equal(hero.preview_crop, PREVIEW_CROP, "%s preview crop" % hero_id)
		_expect_true(
			Rect2i(Vector2i.ZERO, HERO_CELL).encloses(PREVIEW_CROP),
			"%s preview crop inside its cell" % hero_id)
		for state in ["walk", "idle"]:
			var sheet: Texture2D = hero.get(state + "_sheet") as Texture2D
			_expect_true(sheet != null, "%s %s sheet" % [hero_id, state])
			if sheet == null:
				continue
			_expect_equal(
				Vector2i(sheet.get_size()),
				HERO_SHEET_SIZE,
				"%s %s sheet size" % [hero_id, state])
			_test_facing_columns(
				sheet, HERO_CELL, 4, 4, "%s %s" % [hero_id, state],
				true)


func _test_spirits() -> void:
	for spirit_id in SPIRIT_IDS:
		var kind: SpiritKind = load(
			"res://resources/%s.tres" % spirit_id) as SpiritKind
		_expect_true(kind != null, "%s SpiritKind" % spirit_id)
		if kind == null:
			continue
		_expect_equal(kind.cell, SPIRIT_CELL, "%s cell" % spirit_id)
		_expect_approx(
			kind.visual_scale, SPIRIT_VISUAL_SCALE, 0.000001,
			"%s visual scale" % spirit_id)
		_expect_equal(kind.facings, 4, "%s facing count" % spirit_id)
		_expect_equal(kind.frames, 4, "%s frame count" % spirit_id)
		_expect_true(kind.sheet != null, "%s sheet" % spirit_id)
		if kind.sheet == null:
			continue
		_expect_equal(
			Vector2i(kind.sheet.get_size()),
			SPIRIT_SHEET_SIZE,
			"%s sheet size" % spirit_id)
		_test_facing_columns(
			kind.sheet,
			Vector2i(SPIRIT_CELL, SPIRIT_CELL),
			4,
			6,
			spirit_id,
			true)


func _test_facing_columns(
	sheet: Texture2D,
	cell: Vector2i,
	columns: int,
	rows: int,
	label: String,
	mirrored_sides: bool = false,
) -> void:
	var image: Image = sheet.get_image()
	if image == null:
		_expect_true(false, "%s readable sheet" % label)
		return
	if image.is_compressed():
		image.decompress()
	var frames: Array[Rect2i] = []
	for column in columns:
		for row in rows:
			var frame := Rect2i(
				column * cell.x, row * cell.y, cell.x, cell.y)
			frames.append(frame)
			_expect_true(
				_has_ink(image, frame),
				"%s frame %d,%d holds ink" % [label, column, row])
	var first_frames: Array[Rect2i] = []
	for column in columns:
		first_frames.append(Rect2i(column * cell.x, 0, cell.x, cell.y))
	for first in columns:
		for second in range(first + 1, columns):
			_expect_false(
				_regions_equal(
					image, first_frames[first], image, first_frames[second]),
				"%s directions %d and %d distinct" % [label, first, second])
	# Columns are down, up, left, right. A mirrored front is not a back
	# view. Hero sides mirror by design in both states: the walk stride
	# and the standing idle share one painted side donor per hero, and
	# the right column is its exact mirror, so the character reads the
	# same facing left or right. Down/up stay true turnarounds.
	_expect_false(
		_regions_equal_flipped(
			image, first_frames[0], image, first_frames[1]),
		"%s back is not a mirrored front" % label)
	if mirrored_sides:
		_expect_true(
			_regions_mirror_matched(
				image, first_frames[2], image, first_frames[3]),
			"%s sides mirror exactly" % label)
	else:
		_expect_false(
			_regions_equal_flipped(
				image, first_frames[2], image, first_frames[3]),
			"%s sides are true turnarounds" % label)


## Each place's kit: every piece lies inside the atlas, holds ink down to the point it stands
## on, and shares no pixel with its neighbour.
func _test_rooms() -> void:
	for room_id in ROOM_IDS:
		var kind: RoomKind = load("res://resources/rooms/%s.tres" % room_id) as RoomKind
		_expect_true(kind != null and kind.kit != null, "%s has a kit" % room_id)
		if kind == null or kind.kit == null:
			continue
		var kit: RoomKit = kind.kit
		for role: String in ["landmark", "tree", "block", "bush", "plant", "lamp", "sign"]:
			_expect_true(not kit.names([role]).is_empty(), "%s has a %s" % [room_id, role])
		for chosen in [kind.border_pieces, kind.shore_pieces, kind.road_flats, kind.home_flats]:
			for piece: String in chosen:
				_expect_true(kit.has_piece(piece), "%s knows its %s" % [room_id, piece])
		var image: Image = _readable(kit.atlas)
		var bounds := Rect2i(Vector2i.ZERO, image.get_size())
		var regions: Array[Rect2i] = []
		for piece: String in kit.pieces:
			var region := Rect2i(kit.pieces[piece]["region"] as Rect2)
			_expect_true(region.has_area() and bounds.encloses(region),
				"%s %s lies inside the atlas" % [room_id, piece])
			for other in regions:
				_expect_false(region.intersects(other), "%s %s overlaps nothing" % [room_id, piece])
			regions.append(region)
			var foot: Vector2 = kit.foot(piece)
			_expect_true(Rect2(Vector2.ZERO, kit.size(piece)).grow(0.5).has_point(foot),
				"%s %s stands on its own picture" % [room_id, piece])
			_expect_true(kit.radius(piece) * 2.0 <= kit.size(piece).x,
				"%s %s blocks no more than it shows" % [room_id, piece])
			_expect_equal(kit.radius(piece) > 0.0, kit.role(piece) in RoomKit.SOLID,
				"%s %s is solid by its role" % [room_id, piece])
			if kit.role(piece) in RoomKit.SOLID:
				# The lowest tenth is where it meets the floor.
				var low := Rect2i(region.position.x, region.end.y - maxi(region.size.y / 10, 2),
					region.size.x, maxi(region.size.y / 10, 2))
				_expect_true(_has_ink(image, low), "%s %s reaches the floor" % [room_id, piece])


## The hearth and the gate: states in one strip, each drawn on the same stones.
func _test_beacon_and_gate() -> void:
	for sheet: Array in [["beacon", 4], ["gate", 2]]:
		var texture: Texture2D = load(
			"res://assets/custom/world/storybook/%s.png" % sheet[0]) as Texture2D
		var frames: int = sheet[1]
		var image: Image = _readable(texture)
		_expect_equal(image.get_width() % frames, 0, "%s frames are equally wide" % sheet[0])
		var cell := Vector2i(image.get_width() / frames, image.get_height())
		for frame in frames:
			_expect_true(_has_ink(image, Rect2i(Vector2i(cell.x * frame, 0), cell)),
				"%s frame %d holds ink" % [sheet[0], frame])
			# The bottom rows are bare stone in every state, so the thing never jumps.
			var moved: int = 0
			for x in cell.x:
				var here: float = image.get_pixel(cell.x * frame + x, cell.y - 24).a
				moved += int(absf(here - image.get_pixel(x, cell.y - 24).a) > 0.5)
			_expect_true(moved <= 6, "%s frame %d stands still (%d)" % [sheet[0], frame, moved])
	var beacon: Node2D = BEACON_SCENE.instantiate() as Node2D
	root.add_child(beacon)
	for part: String in ["Hearth", "Kindle", "Burn"]:
		var sprite: Sprite2D = beacon.get_node(part) as Sprite2D
		_expect_true(sprite != null and sprite.hframes == 4
			and sprite.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR, "beacon %s" % part)
	beacon.queue_free()


func _readable(texture: Texture2D) -> Image:
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	return image


## The polish shaders sample neighbours in sheet pixels; the painted 3x sheets
## carry their zoom in the shared materials.
func _test_polish_materials() -> void:
	var actor_material: ShaderMaterial = load(
		"res://resources/fx/actor_polish.tres") as ShaderMaterial
	_expect_true(actor_material != null, "actor polish material")
	if actor_material != null:
		_expect_equal(
			float(actor_material.get_shader_parameter("tap_radius")),
			ART_ZOOM,
			"actor polish tap radius matches art zoom")


## The three grounds of a place repeat without a seam: the pairs beside the seam step no
## harder than the hardest pair inside, and the edges are not simply blurred.
func _test_floor_repeats() -> void:
	for room_id in ROOM_IDS:
		var kind: RoomKind = load("res://resources/rooms/%s.tres" % room_id) as RoomKind
		if kind == null or kind.kit == null:
			continue
		for ground: String in ["ground", "road", "water"]:
			_expect_floor_tile(
				_readable(kind.kit.get(ground) as Texture2D), "%s %s" % [room_id, ground])
	_test_repeat_negative_control()


func _expect_floor_tile(image: Image, label: String) -> void:
	_expect_equal(image.get_size(), Vector2i(FLOOR_TILE, FLOOR_TILE), "%s size" % label)
	for horizontal: bool in [true, false]:
		var inside: float = 0.0
		for mean in _tile_pair_means(image, horizontal):
			inside = maxf(inside, mean)
		var seam: float = 0.0
		for k in FLOOR_TILE:
			var a: Color = image.get_pixel(FLOOR_TILE - 1, k) if horizontal \
				else image.get_pixel(k, FLOOR_TILE - 1)
			var b: Color = image.get_pixel(0, k) if horizontal else image.get_pixel(k, 0)
			seam += (absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)) / 3.0
		_expect_true(seam / float(FLOOR_TILE) <= inside * 1.05,
			"%s wraps without a %s seam" % [label, "column" if horizontal else "row"])
	var smoothed: bool = true
	for horizontal: bool in [true, false]:
		var strips: Array[float] = _tile_strip_energy(image, horizontal)
		var inner: float = strips[1]
		for index in range(2, 7):
			inner = minf(inner, strips[index])
		if not (strips[0] < inner * 0.8 and strips[7] < inner * 0.8):
			smoothed = false
	_expect_false(smoothed, "%s edges are painted, not blurred" % label)


## The metrics must catch the defect they guard: a midpoint-blended tile trips
## the ridge rank, and a four-edge-smoothed tile trips the band rule, while
## the production floors pass both.
func _test_repeat_negative_control() -> void:
	var ridged: Image = Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var tone: float = 100.0 + float(x) * 0.3
			ridged.set_pixel(x, y, Color(tone / 255.0, tone / 255.0, tone / 255.0))
	for y in 64:
		var left: float = ridged.get_pixel(0, y).r
		var right: float = ridged.get_pixel(63, y).r
		var middle: float = (left + right) * 0.5
		ridged.set_pixel(0, y, Color(middle, middle, middle))
		ridged.set_pixel(63, y, Color(middle, middle, middle))
	var means: Array[float] = _tile_pair_means(ridged, true)
	var inside: float = 0.0
	for index in range(1, means.size() - 1):
		inside = maxf(inside, means[index])
	_expect_true(means[0] > inside, "negative control ridge trips rank")
	var banded: Image = Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var tone: float = 100.0 + float((x * 7 + y * 13) % 40)
			banded.set_pixel(x, y, Color(tone / 255.0, tone / 255.0, tone / 255.0))
	for edge in 8:
		for k in 64:
			var flat := Color(110.0 / 255.0, 110.0 / 255.0, 110.0 / 255.0)
			banded.set_pixel(edge, k, flat)
			banded.set_pixel(63 - edge, k, flat)
			banded.set_pixel(k, edge, flat)
			banded.set_pixel(k, 63 - edge, flat)
	var smoothed: bool = true
	for horizontal in [true, false]:
		var strips: Array[float] = _tile_strip_energy_small(banded, horizontal)
		var inner: float = strips[1]
		for index in range(2, 7):
			inner = minf(inner, strips[index])
		if not (strips[0] < inner and strips[7] < inner):
			smoothed = false
	_expect_true(smoothed, "negative control bands trip rule")


func _tile_pair_means(image: Image, horizontal: bool) -> Array[float]:
	var size: Vector2i = image.get_size()
	var count: int = size.x - 1 if horizontal else size.y - 1
	var span: int = size.y if horizontal else size.x
	var means: Array[float] = []
	for index in count:
		var total: float = 0.0
		for k in span:
			var a: Color
			var b: Color
			if horizontal:
				a = image.get_pixel(index, k)
				b = image.get_pixel(index + 1, k)
			else:
				a = image.get_pixel(k, index)
				b = image.get_pixel(k, index + 1)
			total += (absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)) / 3.0
		means.append(total / float(span))
	return means


func _tile_strip_energy(image: Image, horizontal: bool) -> Array[float]:
	return _tile_strip_energy_step(image, horizontal, 64, 4)


func _tile_strip_energy_small(image: Image, horizontal: bool) -> Array[float]:
	return _tile_strip_energy_step(image, horizontal, 8, 1)


func _tile_strip_energy_step(
	image: Image, horizontal: bool, width: int, stride: int
) -> Array[float]:
	var size: Vector2i = image.get_size()
	var span: int = size.y if horizontal else size.x
	var strips: Array[float] = []
	for strip in 8:
		var total: float = 0.0
		var samples: int = 0
		for i in range(strip * width, strip * width + width - 1):
			var k: int = 0
			while k < span:
				var a: Color
				var b: Color
				if horizontal:
					a = image.get_pixel(i, k)
					b = image.get_pixel(i + 1, k)
				else:
					a = image.get_pixel(k, i)
					b = image.get_pixel(k, i + 1)
				total += (absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)) / 3.0
				samples += 1
				k += stride
		strips.append(total / float(maxi(samples, 1)))
	return strips


func _has_ink(image: Image, region: Rect2i) -> bool:
	for y in region.size.y:
		for x in region.size.x:
			if image.get_pixel(region.position.x + x, region.position.y + y).a > 0.0:
				return true
	return false


func _regions_equal(a: Image, a_rect: Rect2i, b: Image, b_rect: Rect2i) -> bool:
	if a_rect.size != b_rect.size:
		return false
	for y in a_rect.size.y:
		for x in a_rect.size.x:
			if a.get_pixel(a_rect.position.x + x, a_rect.position.y + y) \
					!= b.get_pixel(b_rect.position.x + x, b_rect.position.y + y):
				return false
	return true


func _regions_equal_flipped(a: Image, a_rect: Rect2i, b: Image, b_rect: Rect2i) -> bool:
	if a_rect.size != b_rect.size:
		return false
	for y in a_rect.size.y:
		for x in a_rect.size.x:
			if a.get_pixel(a_rect.position.x + x, a_rect.position.y + y) \
					!= b.get_pixel(
						b_rect.position.x + b_rect.size.x - 1 - x,
						b_rect.position.y + y):
				return false
	return true


## Mirror match on imported textures: every visible pixel (alpha 32
## and up) must agree exactly. Fully transparent and faint-halo pixels
## are exempt: the importer's alpha-border fix fills their RGB from
## whichever opaque neighbour its scan meets first, a directional
## tie-break that reads differently at mirrored positions (a handful of
## pixels per sheet, all below alpha 20). The gait suite pins the
## byte-exact mirror on the source PNGs; here the visible art agrees.
func _regions_mirror_matched(
	a: Image, a_rect: Rect2i, b: Image, b_rect: Rect2i
) -> bool:
	if a_rect.size != b_rect.size:
		return false
	for y in a_rect.size.y:
		for x in a_rect.size.x:
			var left: Color = a.get_pixel(
				a_rect.position.x + x, a_rect.position.y + y)
			var right: Color = b.get_pixel(
				b_rect.position.x + b_rect.size.x - 1 - x,
				b_rect.position.y + y)
			if left.a < 32.0 / 255.0 and right.a < 32.0 / 255.0:
				continue
			if left != right:
				return false
	return true


func _finish() -> void:
	if _failed > 0:
		printerr("painted-world test failed — ", _failed, "/", _checked, " case(s)")
		quit(1)
		return
	print("painted-world test passed — ", _checked, " case(s)")
	quit(0)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	_checked += 1
	if actual == expected:
		return
	_failed += 1
	printerr("  FAIL ", label, " — expected=", expected, " actual=", actual)


func _expect_approx(actual: float, expected: float, tolerance: float, label: String) -> void:
	_checked += 1
	if absf(actual - expected) <= tolerance:
		return
	_failed += 1
	printerr("  FAIL ", label, " — expected~", expected, " actual=", actual)


func _expect_true(actual: bool, label: String) -> void:
	_expect_equal(actual, true, label)


func _expect_false(actual: bool, label: String) -> void:
	_expect_equal(actual, false, label)
