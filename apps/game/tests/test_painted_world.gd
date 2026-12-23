extends SceneTree

## The painted ground and kit of every place: each piece lies inside its atlas, stands on its own
## picture and blocks no more than it shows, and the three grounds repeat without a seam.
##
##     pnpm godot:isolated --script res://tests/test_painted_world.gd

const ROOM_SCENE: PackedScene = preload("res://scenes/gameplay/room.tscn")

const ROOM_IDS: Array[String] = ["forest", "field", "camp", "frost", "marsh", "ruins"]
const FLOOR_TILE: int = 512

var _failed: int = 0
var _checked: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_global_filter()
	_test_rooms()
	_test_floor_repeats()
	_finish()


## Legacy course content keeps sampling texels; only the painted nodes smooth.
func _test_global_filter() -> void:
	_expect_equal(
		ProjectSettings.get_setting(
			"rendering/textures/canvas_textures/default_texture_filter"),
		0,
		"global canvas filter stays Nearest")
	var room: Room = ROOM_SCENE.instantiate() as Room
	root.add_child(room)
	var ground: Sprite2D = room.get_node("Ground") as Sprite2D
	_expect_equal(
		ground.texture_filter,
		CanvasItem.TEXTURE_FILTER_LINEAR,
		"room Ground smooth filter")
	room.queue_free()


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


func _readable(texture: Texture2D) -> Image:
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	return image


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


func _expect_true(actual: bool, label: String) -> void:
	_expect_equal(actual, true, label)


func _expect_false(actual: bool, label: String) -> void:
	_expect_equal(actual, false, label)
