extends SceneTree
## The hill of the title: all six heroes stand in the picture on every screen shape, nobody
## stands in the fire or on top of somebody else, and it stays light enough for a phone.

const VIEWS: Array[Vector2i] = [
	Vector2i(808, 360), Vector2i(840, 360), Vector2i(780, 360),
	Vector2i(808, 455), Vector2i(808, 538), Vector2i(808, 606)]
## Seconds of the evening looked at; the heroes stroll, so one moment proves little.
const EVENING: float = 24.0

var _checked: int = 0
var _failed: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var stage := TitleStage.new()
	root.add_child(stage)
	await process_frame
	for view: Vector2i in VIEWS:
		root.size = view
		await process_frame
		await process_frame
		var screen: Rect2 = root.get_visible_rect()
		for id: String in TitleStage.HERO_IDS:
			var seen: Rect2 = stage.seen_rect(id)
			_expect(screen.encloses(seen), "%s on %s stands inside, %s" % [id, view, seen])
			_expect(seen.size.y > 24.0, "%s on %s is big enough to know" % [id, view])
		var proof: Dictionary = stage.evidence()
		_expect(bool(proof["stage_ready"]), "%s is ready to be photographed %s" % [view, proof])
	root.size = VIEWS[0]
	var step: float = 0.1
	var lost: Dictionary = {}
	for tick: int in int(EVENING / step):
		stage._process(step)
		var screen: Rect2 = root.get_visible_rect()
		for id: String in TitleStage.HERO_IDS:
			if not screen.encloses(stage.seen_rect(id)):
				lost[id] = tick * step
	_expect(lost.is_empty(), "nobody strolls out of the picture %s" % lost)
	_test_rabbits(stage, step)
	stage.flare()
	stage._process(step)
	stage.set_still(true)
	_expect(stage.is_still(), "reduced motion stills the hill")
	var held: Dictionary = {}
	for id: String in TitleStage.HERO_IDS:
		held[id] = stage.seen_rect(id)
	for tick: int in 20:
		stage._process(step)
	var moved: Array = Array(TitleStage.HERO_IDS).filter(func(id: String) -> bool:
		return not stage.seen_rect(id).is_equal_approx(held[id]))
	_expect(moved.is_empty(), "nobody moves while the hill is still %s" % [moved])
	var nodes: int = stage.find_children("*", "Node", true, false).size()
	_expect(nodes < 420, "the hill stays light: %d nodes" % nodes)
	stage.queue_free()
	await process_frame
	if _failed > 0:
		printerr("title-view test failed — ", _failed, "/", _checked, " case(s)")
		quit(1)
		return
	print("title-view test passed — ", _checked, " case(s)")
	quit(0)


## The rabbits in the moon: the pestle lies in the mortar at the blow, is all the way up before the
## next one, never leaps from one to the other, and rests while the hill is still.
func _test_rabbits(stage: TitleStage, step: float) -> void:
	_expect(MoonRabbits.lift(0.0) == 0.0 and MoonRabbits.lift(1.0) == 0.0,
		"the pestle is down at the blow")
	_expect(is_equal_approx(MoonRabbits.lift(0.68), 1.0) and MoonRabbits.lift(0.8) == 1.0,
		"the pestle is up before the next blow")
	var worst: float = 0.0
	for index: int in 200:
		var here: float = MoonRabbits.lift(index / 200.0)
		_quiet(here >= 0.0 and here <= 1.0, "the pestle stays between the mortar and the top")
		worst = maxf(worst, absf(MoonRabbits.lift((index + 1) / 200.0) - here))
	_expect(worst < 0.09, "the pestle never jumps (%.3f)" % worst)
	var rabbits: MoonRabbits = stage._moon
	var before: float = rabbits._clock
	stage._process(step)
	_expect(rabbits._clock > before, "the rabbits pound while the world turns")
	stage.set_still(true)
	before = rabbits._clock
	for tick: int in 5:
		stage._process(step)
	_expect(rabbits._clock == before, "the rabbits rest while the hill is still")
	stage.set_still(false)
	stage._process(step)
	_expect(rabbits._clock > before, "and pound on afterwards")


## For checks inside a loop: counts only what goes wrong.
func _quiet(condition: bool, label: String) -> void:
	if not condition:
		_expect(false, label)


func _expect(condition: bool, label: String) -> void:
	_checked += 1
	if condition:
		return
	_failed += 1
	printerr("  FAIL ", label)
