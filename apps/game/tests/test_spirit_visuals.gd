extends SceneTree

## Every spirit and guardian has a 3D figure of its own, and the pose the flat rules give it stands
## where its feet are, flashes from a blow and can be hit where it is seen.

## One spirit's ground, world pixels: 48 px drawn 1.22 times as large.
const CELL_WORLD: float = 48.0 * 1.22
const SPIRIT_SCENE: PackedScene = preload("res://scenes/actors/spirit.tscn")
const ENEMY_CASES: Array[Dictionary] = [
	{"id": "wisp", "resource": "res://resources/wisp.tres"},
	{"id": "stalker", "resource": "res://resources/stalker.tres"},
	{"id": "swarm", "resource": "res://resources/swarm.tres"},
	{"id": "ember", "resource": "res://resources/ember.tres"},
	{"id": "drifter", "resource": "res://resources/drifter.tres"},
	{"id": "weaver", "resource": "res://resources/weaver.tres"},
	{"id": "caster", "resource": "res://resources/caster.tres"},
]

const GUARDIANS: PackedStringArray = [
	"forest", "forest_thorn", "field", "field_storm", "camp", "camp_siege",
	"frost", "frost_rime", "marsh", "marsh_glow", "ruins", "ruins_halo",
]

var _failed: int = 0
var _checked: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_scene_fallback()
	_test_enemies()
	_test_guardians()
	_test_legacy_guardian_resource()
	_finish()


## A spirit without a kind is a wisp, never an empty spot that hurts.
func _test_scene_fallback() -> void:
	var spirit: Node2D = SPIRIT_SCENE.instantiate() as Node2D
	_expect_true(spirit != null, "Spirit scene instance")
	if spirit == null:
		return
	spirit.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(spirit)
	var kind: SpiritKind = spirit.get("kind") as SpiritKind
	_expect_true(kind != null and kind.model == "wisp", "a spirit without a kind is a wisp")
	spirit.free()


func _test_enemies() -> void:
	var bodies: Dictionary = {}
	for enemy_case in ENEMY_CASES:
		var enemy_id: String = str(enemy_case["id"])
		var kind: SpiritKind = load(str(enemy_case["resource"])) as SpiritKind
		_expect_true(kind != null, "%s SpiritKind loaded" % enemy_id)
		if kind == null:
			continue
		_expect_equal(kind.model, enemy_id, "%s has its own figure" % enemy_id)
		_expect_true(StageCast.SPIRITS.has(kind.model), "%s is in the cast" % enemy_id)
		_expect_equal(kind.tint, Color.WHITE, "%s keeps its own colours" % enemy_id)
		if StageCast.SPIRITS.has(kind.model):
			var model: String = StageCast.SPIRITS[kind.model][0]
			_expect_false(bodies.has(model), "%s shares its body with nobody" % enemy_id)
			bodies[model] = true
			_test_model(enemy_id, model)
		_test_runtime(enemy_id, kind)
	_expect_equal(bodies.size(), ENEMY_CASES.size(), "7 regular-enemy bodies")


func _test_guardians() -> void:
	var looks: Dictionary = {}
	var bodies: Dictionary = {}
	for id in GUARDIANS:
		var kind: SpiritKind = load("res://resources/guardian_%s.tres" % id) as SpiritKind
		_expect_true(kind != null, "%s guardian loaded" % id)
		if kind == null:
			continue
		_expect_equal(kind.model, id, "%s has its own figure" % id)
		_expect_true(StageCast.GUARDIANS.has(id), "%s is in the cast" % id)
		_expect_equal(kind.tint, Color.WHITE, "%s keeps its own colours" % id)
		if StageCast.GUARDIANS.has(id):
			var entry: Array = StageCast.GUARDIANS[id]
			bodies[entry[0]] = true
			looks["%s %s" % [entry[0], entry[3]]] = true
			_test_model(id, str(entry[0]))
			# The stronger form of a place is the same animal: larger, and of another colour.
			var calm: String = id.get_slice("_", 0)
			if calm != id:
				_expect_equal(entry[0], StageCast.GUARDIANS[calm][0], "%s is the same animal" % id)
				_expect_true(float(entry[1]) > float(StageCast.GUARDIANS[calm][1]),
					"%s is larger than %s" % [id, calm])
		var spirit: Node2D = _test_runtime(id, kind)
		# Shots go for its middle, where it is seen, and stop at its bulk; an ordinary spirit keeps
		# its small target.
		var seen: Vector2 = Impact.body_centre(spirit) - Vector2(0.0, Flight.HEIGHT) \
			- spirit.global_position
		var reach: Vector2 = Impact.body_reach(spirit)
		_expect_true(seen.y < -20.0 and absf(seen.y + reach.y) < reach.y * 0.3,
			"%s is met at its middle (%s, %s)" % [id, seen, reach])
		_expect_true(reach.x > 18.0, "%s is as wide as it looks" % id)
		spirit.free()
	_expect_equal(bodies.size(), 6, "an animal for every place")
	_expect_equal(looks.size(), GUARDIANS.size(), "a look for every guardian")


func _test_model(actor_id: String, model: String) -> void:
	for ending: String in [".glb", ".jpg"]:
		_expect_true(ResourceLoader.exists(StageModel.FOLDER + model + ending),
			"%s has %s%s" % [actor_id, model, ending])


## The pose starts at rest with its feet on the shadow, and glows from a blow.
func _test_runtime(actor_id: String, kind: SpiritKind) -> Node2D:
	var spirit: Node2D = SPIRIT_SCENE.instantiate() as Node2D
	spirit.set("kind", kind)
	spirit.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(spirit)
	var pose: Node2D = spirit.get_node("Pose") as Node2D
	_expect_true(pose != null, "%s has a pose" % actor_id)
	_expect_approx(pose.scale.x, pose.scale.y, 0.001, "%s is not stretched" % actor_id)
	_expect_equal(pose.rotation, 0.0, "%s stands upright" % actor_id)
	var guardian: bool = kind.behavior == SpiritKind.Behavior.GUARDIAN
	var box: Rect2 = spirit.call("body_box")
	_expect_true(box.has_area() and box.position.y < 0.0, "%s has a body (%s)" % [actor_id, box])
	if guardian:
		_expect_approx(pose.position.y, float(spirit.call("_guardian_foot")), 0.01,
			"%s has its feet on the ground" % actor_id)
	else:
		_expect_approx(pose.scale.x * float(kind.cell), CELL_WORLD, 0.01,
			"%s covers its ground" % actor_id)
	var hit_flash: Color = spirit.call("_white_flash_modulate")
	_expect_true(hit_flash.r >= 1.64 and hit_flash.g >= 1.64 and hit_flash.b >= 1.64,
		"%s glows from a blow" % actor_id)
	if not guardian:
		spirit.free()
		return null
	return spirit


## No longer used in the arena, but the course and the editor can still open it.
func _test_legacy_guardian_resource() -> void:
	var kind: SpiritKind = load("res://resources/guardian.tres") as SpiritKind
	_expect_true(kind != null, "compat guardian resource")
	if kind != null:
		_expect_true(StageCast.GUARDIANS.has(kind.model), "compat guardian has a figure")


func _finish() -> void:
	if _failed > 0:
		printerr("spirit/guardian visuals test failed — ", _failed, "/", _checked, " case(s)")
		quit(1)
		return
	print("spirit/guardian visuals test passed — ", _checked, " case(s)")
	quit(0)


func _expect_false(actual: bool, label: String) -> void:
	_expect_equal(actual, false, label)


func _expect_true(actual: bool, label: String) -> void:
	_expect_equal(actual, true, label)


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
