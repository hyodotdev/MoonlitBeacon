extends SceneTree

## The painted pictures of the six heroes and the weapons they hold.
##
## Heroes: 192 px cells baked from the 3D models, four steps by four directions, five poses. Every figure stands on the
## same line (a passing step rises up to 1.5 px on screen), stays off the cell edges, keeps its size when it turns and has four different steps.
## Weapons: the painted fist and the business end are where `WeaponRig` says they are.
##
##     pnpm godot:isolated --timeout 60 --script res://tests/test_hero_sheets.gd

const HEROES: Array[String] = ["warden", "dancer", "keeper", "knight", "eclipse", "sage"]
const CELL: int = 192
const SOLE_ROW: int = 184
const INK: float = 0.5

var _failed: int = 0
var _checked: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	for hero in HEROES:
		_test_hero(hero)
	for profile in 6:
		_test_weapon(profile as Hero.AttackProfile)
	if _failed > 0:
		printerr("hero-picture test failed — ", _failed, "/", _checked, " case(s)")
		quit(1)
		return
	print("hero-picture test passed — ", _checked, " case(s)")
	quit(0)


func _test_hero(hero: String) -> void:
	var folder: String = "res://assets/custom/actors/heroes/%s/" % hero
	var walk: Image = Image.load_from_file(folder + "walk.png")
	var idle: Image = Image.load_from_file(folder + "idle.png")
	var poses: Image = Image.load_from_file(folder + "poses.png")
	_expect(walk.get_size() == Vector2i(CELL * 4, CELL * 4), hero + " walk sheet is 4 by 4")
	_expect(idle.get_size() == Vector2i(CELL * 4, CELL * 4), hero + " idle sheet is 4 by 4")
	_expect(poses.get_size() == Vector2i(CELL * 5, CELL), hero + " has five poses")
	var front: Rect2i = _box(idle, 0, 0)
	for column in 4:
		var steps: Dictionary = {}
		for row in 4:
			for sheet in [walk, idle]:
				var box: Rect2i = _box(sheet, column, row)
				var tag: String = "%s column %d row %d" % [hero, column, row]
				_expect(box.position.x >= 2 and box.end.x <= CELL - 2 and box.position.y >= 2,
					tag + " stays inside its cell " + str(box))
				_expect(absi(box.end.y - SOLE_ROW) <= 7, tag + " stands on the line " + str(box))
				_expect(absf(box.size.y - front.size.y) <= front.size.y * 0.16,
					tag + " keeps the height of the front " + str(box))
			steps[walk.get_region(
				Rect2i(column * CELL, row * CELL, CELL, CELL)).get_data().hex_encode().md5_text()] = 1
		_expect(steps.size() >= 3, "%s column %d has real steps" % [hero, column])
		# A barrel at the edge once pushed the body a little further with every step.
		var heads := PackedFloat32Array()
		for row in 4:
			heads.append(_crown(walk, column, row))
		var sorted := heads.duplicate()
		sorted.sort()
		_expect(sorted[3] - sorted[0] <= 9.0,
			"%s column %d walks without sliding %s" % [hero, column, heads])
	for pose in 5:
		_expect(_box(poses, pose, 0).size.y > front.size.y * 0.55,
			"%s pose %d is a whole figure" % [hero, pose])


func _test_weapon(profile: Hero.AttackProfile) -> void:
	var id: String = WeaponRig.painted_name(profile)
	var image: Image = Image.load_from_file("res://assets/custom/items/weapons/%s.png" % id)
	var box: Rect2i = image.get_used_rect()
	_expect(box.position.x >= 1 and box.position.y >= 1
		and box.end.x < image.get_width() and box.end.y < image.get_height(),
		id + " weapon is not cut off")
	var grip: Vector2 = WeaponRig.GRIP[id]
	_expect(image.get_pixelv(Vector2i(grip)).a > INK, id + " fist is painted at the grip")
	var tip: Vector2 = WeaponRig.TIP[id]
	_expect(tip.x > grip.x + 30.0, id + " points away from the hand")
	var near: float = INF
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > INK:
				near = minf(near, Vector2(x, y).distance_to(tip))
	_expect(near <= 4.0, "%s ends where the shot starts (%.1f)" % [id, near])
	_expect(box.end.x - tip.x <= 34.0, "%s has nothing long past its end" % id)
	_expect(WeaponRig.reach_of(profile) >= 11.0 and WeaponRig.reach_of(profile) <= 24.0,
		"%s reaches %.1f px" % [id, WeaponRig.reach_of(profile)])


func _box(sheet: Image, column: int, row: int) -> Rect2i:
	var cell: Image = sheet.get_region(Rect2i(column * CELL, row * CELL, CELL, CELL))
	var low := Vector2i(CELL, CELL)
	var high := Vector2i(-1, -1)
	for y in CELL:
		for x in CELL:
			if cell.get_pixel(x, y).a > INK:
				low = low.min(Vector2i(x, y))
				high = high.max(Vector2i(x, y))
	return Rect2i(low, high - low + Vector2i.ONE)


## The middle of the head: what is inked in the upper third of the figure.
func _crown(sheet: Image, column: int, row: int) -> float:
	var box: Rect2i = _box(sheet, column, row)
	var sum: float = 0.0
	var count: int = 0
	for y in range(box.position.y, box.position.y + box.size.y / 3):
		for x in CELL:
			if sheet.get_pixel(column * CELL + x, row * CELL + y).a > INK:
				sum += x
				count += 1
	return sum / maxf(count, 1.0)


func _expect(ok: bool, label: String) -> void:
	_checked += 1
	if not ok:
		_failed += 1
		printerr("  FAIL ", label)
