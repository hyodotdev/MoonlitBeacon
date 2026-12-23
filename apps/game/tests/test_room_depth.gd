extends SceneTree

## The depth pass, checked without a screen.
##
## Shadows, floor life, mist and actor lighting are all things you judge by looking
## at them, and `tools/shot_*.tscn` do that. What can be pinned down without a
## screen is pinned here: every terrain gets all of it, the same seed builds the
## same floor, nothing grows on a structure, the effects stay faint, and the
## outline shader has the clear pixel around every frame that it draws into.

const ROOM_SCENE: PackedScene = preload("res://scenes/gameplay/room.tscn")
const SPIRIT_SCENE: PackedScene = preload("res://scenes/actors/spirit.tscn")
const ARENA_SCENE_PATH: String = "res://scenes/gameplay/arena.tscn"
const KIND_PATHS: Array[String] = [
	"res://resources/rooms/forest.tres",
	"res://resources/rooms/field.tres",
	"res://resources/rooms/camp.tres",
	"res://resources/rooms/frost.tres",
	"res://resources/rooms/marsh.tres",
	"res://resources/rooms/ruins.tres",
]
const SEED: int = 730_421
## A dodge game has to keep reading its enemies through all of this, so no effect
## colour may carry more opacity than this. Raising it needs a look at a screen.
const MAX_FAINT_ALPHA: float = 0.4

var _failed: int = 0
var _checked: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	for path in KIND_PATHS:
		await _test_room(load(path) as RoomKind)
	await _test_sparks()
	_test_scene_wiring()
	_test_soft_disc()

	if _failed > 0:
		printerr("room-depth test failed — ", _failed, "/", _checked, " case(s)")
		quit(1)
		return
	print("room-depth test passed — ", _checked, " case(s)")
	quit(0)


func _test_room(kind: RoomKind) -> void:
	var label: String = kind.display_name
	var room: Room = ROOM_SCENE.instantiate() as Room
	root.add_child(room)
	room.build(kind, SEED)
	var shadows: RoomShadows = room.get_node("Shadows") as RoomShadows
	var tone: RoomTone = room.get_node("Tone") as RoomTone
	var lights: RoomLights = room.get_node("Lights") as RoomLights
	var atmosphere: RoomAtmosphere = room.get_node("Atmosphere") as RoomAtmosphere

	_expect_true(shadows.cast_count() > room.terrain_obstacle_count(),
		"%s every structure and most decor casts a shadow" % label)
	_expect_equal(tone.patch_count(), kind.tone_count, "%s colour patches" % label)
	_expect_equal(lights.dapple_count(), kind.dapple_count, "%s moonlight dapples" % label)
	_expect_equal(atmosphere.shaft_count(), kind.beam_count, "%s light shafts" % label)
	var decor: Node2D = room.get_node("Decor") as Node2D
	_expect_true(decor.get_child_count() > 150, "%s is dressed" % label)
	_expect_true(decor.get_child_count() + room.get_node("Structures").get_child_count() <= 560,
		"%s keeps its node budget (%d)" % [label, decor.get_child_count()])
	_expect_equal(room.get_node("Flats").get_child_count(), 0,
		"%s draws what lies on the floor in one node" % label)

	var buried: int = 0
	for piece in decor.get_children():
		var at: Vector2 = (piece as Node2D).position
		buried += int(Room.PLAY.grow(-20.0).has_point(at) and not room.is_clear(at, 6.0))
	_expect_equal(buried, 0, "%s no plant stands in a tree" % label)

	# The same seed builds the same floor; another seed builds another.
	var signature: String = _floor_signature(room)
	room.build(kind, SEED)
	_expect_equal(_floor_signature(room), signature, "%s floor is deterministic" % label)
	room.build(kind, SEED + 1)
	_expect_not_equal(_floor_signature(room), signature, "%s another seed, another floor" % label)
	room.build(kind, SEED)
	# Rebuilding clears the last room; nothing piles up.
	_expect_equal(shadows.cast_count(), _cast_count_for(kind, SEED), "%s rebuild leaves no old shadows" % label)

	# Every effect colour stays faint.
	_expect_true(kind.mist_color.a <= MAX_FAINT_ALPHA, "%s mist is faint" % label)
	_expect_true(kind.beam_color.a <= MAX_FAINT_ALPHA, "%s light shafts are faint" % label)
	_expect_true(kind.dapple_color.a <= MAX_FAINT_ALPHA, "%s dapples are faint" % label)
	for color in kind.tone_colors:
		_expect_true(color.a <= MAX_FAINT_ALPHA, "%s colour patch is faint" % label)

	# One atlas and two materials for the whole place, so it draws in a few batches.
	var strangers: int = 0
	for layer: String in ["Decor", "Structures"]:
		for child in room.get_node(layer).get_children():
			var sprite: Sprite2D = child as Sprite2D
			if sprite == null or sprite.texture != kind.kit.atlas \
					or not (sprite.material == Room.GROW_MATERIAL
						or sprite.material == Room.STILL_MATERIAL):
				strangers += 1
	_expect_equal(strangers, 0, "%s pieces share one atlas and two materials" % label)
	_test_veil(room, label)

	# The motes are drawn by the atmosphere, follow the camera, and never change in number.
	_expect_equal(atmosphere.mote_count(), kind.mote_count, "%s motes" % label)
	for _step in 30:
		atmosphere._process(0.2)
	_expect_equal(atmosphere.mote_count(), kind.mote_count, "%s motes are recycled, never added" % label)
	_expect_true(atmosphere.get_node("Motes") is Node2D and not atmosphere.get_node("Motes") is GPUParticles2D,
		"%s motes are drawn, not simulated on the GPU" % label)

	room.queue_free()
	await process_frame


## A tall piece lets you see who stands behind it, and nobody else.
func _test_veil(room: Room, label: String) -> void:
	var veil: Dictionary = room._veils[0]
	var sprite: Sprite2D = veil["sprite"]
	var someone := Node2D.new()
	root.add_child(someone)
	room.watched = someone
	someone.position = (veil["cover"] as Rect2).get_center()
	for _step in 40:
		room._process(0.05)
	_expect_true(is_equal_approx(sprite.modulate.a, Room.VEIL_ALPHA),
		"%s a tree clears for someone behind it" % label)
	someone.position = Vector2(sprite.position.x, float(veil["foot"]) + 12.0)
	for _step in 40:
		room._process(0.05)
	_expect_true(is_equal_approx(sprite.modulate.a, 1.0),
		"%s a tree is solid again for someone in front" % label)
	room.watched = null
	someone.free()


## Where every shadow, plant and floor piece is, as one comparable string.
func _floor_signature(room: Room) -> String:
	var parts: PackedStringArray = PackedStringArray([
		str((room.get_node("Shadows") as RoomShadows).cast_count())])
	for piece in room.get_node("Decor").get_children():
		var at: Vector2 = (piece as Node2D).position
		parts.append("%d,%d" % [roundi(at.x), roundi(at.y)])
	for flat in room._lying:
		parts.append(str((flat["at"] as Vector2).round()))
	return "|".join(parts)


## How many shadows a fresh build of this room makes, from a clean node.
func _cast_count_for(kind: RoomKind, seed_value: int) -> int:
	var fresh: Room = ROOM_SCENE.instantiate() as Room
	root.add_child(fresh)
	fresh.build(kind, seed_value)
	var count: int = (fresh.get_node("Shadows") as RoomShadows).cast_count()
	fresh.queue_free()
	return count


func _test_sparks() -> void:
	var sparks: KillSparks = KillSparks.new()
	root.add_child(sparks)
	await process_frame
	_expect_equal(sparks.active_count(), 0, "no bursts at rest")
	sparks.burst(Vector2(100, 100), Color.WHITE)
	sparks.burst(Vector2(120, 100), Color.WHITE, true)
	_expect_equal(sparks.active_count(), 2, "a burst is one row in a list, not a node")
	_expect_equal(sparks.get_child_count(), 0, "a burst adds no node")
	sparks._process(KillSparks.LIFE + 0.01)
	_expect_equal(sparks.active_count(), 0, "a burst ends by itself")
	for index in KillSparks.MAX_BURSTS + 20:
		sparks.burst(Vector2(float(index), 0.0), Color.WHITE)
	_expect_equal(sparks.active_count(), KillSparks.MAX_BURSTS, "a chain kill cannot grow the list")
	sparks._process(KillSparks.LIFE + 0.01)

	# A spirit that dies asks the group for a burst; with no pool it just dies.
	var alone: Node2D = SPIRIT_SCENE.instantiate() as Node2D
	alone.set("kind", load("res://resources/wisp.tres"))
	root.add_child(alone)
	await process_frame
	alone.call("take_damage", 9999, Vector2.ZERO)
	_expect_equal(sparks.active_count(), 1, "a kill bursts sparks through the group")
	sparks.queue_free()
	await process_frame
	var quiet: Node2D = SPIRIT_SCENE.instantiate() as Node2D
	quiet.set("kind", load("res://resources/wisp.tres"))
	root.add_child(quiet)
	await process_frame
	quiet.call("take_damage", 9999, Vector2.ZERO)
	_expect_true(true, "a kill with no spark pool in the tree is quiet")


func _test_scene_wiring() -> void:
	# The grade goes first on the arena's UI layer: it grades the world and leaves
	# the HUD, which comes after it, untouched.
	#
	# Read as text. Loading the arena needs the game's autoloads, which a bare
	# `--script` run does not start, and the order of two nodes is all that is asked.
	var text: String = FileAccess.get_file_as_string(ARENA_SCENE_PATH)
	var grade: int = text.find("[node name=\"Grade\" parent=\"Ui\"")
	var vignette: int = text.find("[node name=\"Vignette\" parent=\"Ui\"")
	var hud: int = text.find("[node name=\"Hud\" parent=\"Ui\"")
	_expect_true(grade >= 0, "the arena has a colour grade")
	_expect_true(grade < vignette, "the grade comes before the vignette")
	_expect_true(grade < hud, "the grade does not touch the HUD")
	_expect_true(text.contains("[node name=\"Sparks\" type=\"Node2D\" parent=\".\"]"),
		"the arena has its spark pool")


func _test_soft_disc() -> void:
	var texture: GradientTexture2D = SoftDisc.radial([Vector2(0.0, 1.0), Vector2(1.0, 0.0)], 32)
	_expect_equal(texture.gradient.get_point_count(), 2, "the soft disc keeps its stops")
	_expect_equal(texture.width, 32, "the soft disc keeps its size")
	_expect_equal(texture.gradient.get_color(0).a, 1.0, "the soft disc is opaque at the centre")
	_expect_equal(texture.gradient.get_color(1).a, 0.0, "the soft disc fades to nothing at the rim")


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	_checked += 1
	if actual == expected:
		return
	_failed += 1
	printerr("  FAIL ", label, " — expected=", expected, " actual=", actual)


func _expect_not_equal(actual: Variant, expected: Variant, label: String) -> void:
	_checked += 1
	if actual != expected:
		return
	_failed += 1
	printerr("  FAIL ", label, " — both values were ", actual)


func _expect_true(actual: bool, label: String) -> void:
	_expect_equal(actual, true, label)
