extends Node

## Everything a newcomer meets is explained once, while the night stands still.
##
## The words exist in every language and fit their slip, the slip never lies on what it is about, only a
## player is taught, nothing is shown twice, two are never shown in a row, and the fight goes on from the same
## moment. The book in the pause has all of them.

const ARENA: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const LOCALES: Array[String] = ["ko", "en", "ja", "zh_CN", "zh_TW"]
const RECORD: String = "user://test_lessons_onboarding.json"
const SCREENS: Array[Vector2] = [Vector2(808, 360), Vector2(640, 360), Vector2(808, 606), Vector2(880, 360)]

var _failed: int = 0
var _checked: int = 0
var _through: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	var path: String = Onboarding.path
	Onboarding.path = RECORD
	_forget()
	_test_words()
	_test_place()
	_test_order()
	_test_who_knows_already()
	await _test_night()
	await _test_book()
	_forget()
	Onboarding.path = path
	Onboarding.forget_cache()
	_expect(_through == 6, "every part ran to its end (%d)" % _through)
	print("lessons: %d checks, %d failed" % [_checked, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _forget() -> void:
	if FileAccess.file_exists(RECORD):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RECORD))
	Onboarding.forget_cache()


func _test_words() -> void:
	var before: String = TranslationServer.get_locale()
	var room: float = LessonCard.WIDE - LessonCard.PAD * 3.0 - LessonArt.CELL
	for locale: String in LOCALES:
		TranslationServer.set_locale(locale)
		for key: String in Lessons.ORDER:
			for name_of: String in [Lessons.title_of(key), Lessons.text_of(key)]:
				_expect(tr(name_of) != name_of and not tr(name_of).is_empty(), "%s: %s is written" % [locale, name_of])
			var lines: PackedStringArray = LessonCard.broken(tr(Lessons.text_of(key)), room)
			_expect(lines.size() in range(1, 7), "%s: %s is short (%d lines)" % [locale, key, lines.size()])
			for line: String in lines:
				_expect(LessonCard.FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, LessonCard.BODY).x
					<= room + 1.0, "%s: %s stays on the paper: %s" % [locale, key, line])
			_expect("".join(lines).replace(" ", "") == tr(Lessons.text_of(key)).replace(" ", ""),
				"%s: %s loses no word" % [locale, key])
		for guard: String in StageShots.GUARDS.values():
			_expect(not Lessons.title("blade", guard).contains("%") and not Lessons.title("blade", guard).contains("GUARD_"),
				"%s: what circles has a name (%s)" % [locale, guard])
	TranslationServer.set_locale(before)
	for key: String in Onboarding.KEYS:
		_expect(key == "opening" or key in Lessons.ORDER, "%s has a lesson" % key)
	for key: String in Lessons.ORDER:
		_expect(key in Onboarding.KEYS or key in Onboarding.MOMENT_KEYS, "%s is remembered" % key)
	_through += 1


## Wherever the thing is, the slip lies whole on the screen and beside it.
func _test_place() -> void:
	var sheet := Vector2(LessonCard.WIDE, 150.0)
	for screen: Vector2 in SCREENS:
		for across in 9:
			for down in 5:
				var lit := Rect2(Vector2(screen.x * (0.06 + 0.11 * float(across)), screen.y * (0.1 + 0.2 * float(down)))
					- Vector2(22, 22), Vector2(44, 44))
				var at: Vector2 = LessonCard.place_for(sheet, screen, [lit] as Array[Rect2])
				_expect(Rect2(Vector2.ZERO, screen).encloses(Rect2(at, sheet)), "%s: whole on the screen" % screen)
				_expect(not Rect2(at, sheet).intersects(lit), "%s: not on what it is about (%s)" % [screen, lit])
	_through += 1


func _test_order() -> void:
	_forget()
	var lessons := Lessons.new()
	add_child(lessons)
	lessons.set("_opening", 0.0)
	var here := func() -> Array[Rect2]: return [Rect2(10, 10, 20, 20)]
	var gone := func() -> Array[Rect2]: return []
	lessons.want("core", here)
	lessons.want("beacon", here)
	_expect(lessons.tick(0.0, false).is_empty(), "nothing while something else has the screen")
	_expect(lessons.tick(0.0, true) == "beacon", "what matters most comes first")
	lessons.want("beacon", here)
	lessons.set("_rest", Lessons.REST)
	_expect(lessons.tick(0.0, true).is_empty(), "never two in a row")
	_expect(lessons.tick(Lessons.gap_of("beacon") + 0.01, true) == "beacon", "the beacon does not wait long")
	(lessons.get("_waiting") as Dictionary).erase("beacon")
	_expect(lessons.tick(1.0, true).is_empty(), "the fireworks do")
	_expect(lessons.tick(Lessons.REST, true) == "core", "and then have their turn")
	lessons.clear()
	lessons.want("ember", gone)
	_expect(lessons.tick(0.0, true).is_empty() and not lessons.is_waiting("ember"), "what is gone is not explained")
	Onboarding.mark_done("ember")
	lessons.want("ember", here)
	_expect(not lessons.is_waiting("ember"), "nothing is told twice")
	lessons.free()
	_through += 1


## An older record: what was met long ago is not explained now, what has changed is.
func _test_who_knows_already() -> void:
	_forget()
	var file: FileAccess = FileAccess.open(RECORD, FileAccess.WRITE)
	file.store_string(JSON.stringify({"schema_version": 1, "done": ["opening", "move", "beacon"]}))
	file.close()
	for key: String in Onboarding.KNOWN_BEFORE:
		_expect(Onboarding.is_done(key), "an old hand knows about %s" % key)
	_expect(not Onboarding.is_done("blade") and not Onboarding.is_done("core"), "but is told what is new")
	_forget()
	Onboarding.mark_done("beacon", true)
	Onboarding.forget_cache()
	_expect(Onboarding.is_done("beacon") and not Onboarding.is_done("gate"), "a newcomer who stops half way goes on learning")
	_forget()
	_through += 1


func _test_night() -> void:
	var arena := ARENA.instantiate() as Node2D
	# This test goes on while the tree is paused; the night must not.
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena)
	await _frames(4)
	arena.call("debug_shield")
	arena.set("_spawn_timer", 9999.0)
	arena.set("_raid_left", 9999.0)
	arena.set("_survived", 5.0)
	var lessons := arena.get("_lessons") as Lessons
	var stick := arena.get("_stick") as Control
	await _frames(3)
	_expect(lessons.card == null and not get_tree().paused, "nobody but a player is taught")
	Journey.armed = true
	await _frames(1)
	_expect(not lessons.is_open(), "the night opens first")
	lessons.set("_opening", 0.0)
	await _frames(3)
	_expect(lessons.card != null and lessons.card.key == "move", "first of all, how to walk")
	_expect(get_tree().paused, "and the night stands still for it")
	if lessons.card == null:
		return
	lessons.card.tap(Vector2(400, 180))
	_expect(lessons.is_open(), "a thumb that was already there does not put it away")
	for known: String in ["map", "auto", "dash", "ember", "core"]:
		Onboarding.mark_done(known)
	var clock: float = arena.get("_survived")
	await _put_away(lessons)
	_expect(not get_tree().paused and not lessons.is_open(), "a tap and the night goes on")
	_expect(float(arena.get("_survived")) - clock < 0.5, "from the same moment")
	_expect(float(arena.get("_invulnerable")) > 0.5, "and nobody is hit while the thumb goes back")
	_expect(stick.mouse_filter == Control.MOUSE_FILTER_STOP, "the stick listens again")
	# The rest of the basics, each when its time has come.
	arena.call("_charge_finisher", Finisher.full_at(1) * 0.1)
	lessons.set("_rest", 0.0)
	await _frames(3)
	_expect(lessons.card != null and lessons.card.key == "blade", "the first piece that circles is explained")
	await _put_away(lessons)
	arena.call("_charge_finisher", Finisher.full_at(1) * 0.5)
	lessons.set("_rest", 0.0)
	await _frames(3)
	_expect(lessons.card != null and lessons.card.key == "unleash", "so is the finisher when it is ready")
	await _put_away(lessons)
	arena.call("_teach", "graze")
	_expect(not lessons.is_waiting("graze"), "the finer points wait for the first beacon")
	arena.set("_lit_count", 1)
	arena.call("_teach", "graze")
	_expect(lessons.is_waiting("graze"), "and come after it")
	lessons.clear()
	arena.set("_cycle", 9)
	arena.call("_teach", "heart")
	_expect(not lessons.is_waiting("heart"), "deep in a journey the basics are known")
	arena.call("_teach", "nova")
	_expect(lessons.is_waiting("nova"), "what is met there for the first time is not")
	arena.set("_cycle", 1)
	lessons.clear()
	# Gifts come up over a night that already stands still, and it has to stay so.
	var relic := arena.get("_relic") as Control
	(relic as Control).call("open")
	get_tree().paused = true
	arena.call("_teach", "gift", func() -> Array[Rect2]: return [relic.call("cards_seen")])
	arena.call("_open_lesson", "gift")
	_expect(lessons.card != null, "a gift is explained over the cards")
	await _put_away(lessons)
	_expect(get_tree().paused and relic.visible, "and then it is chosen")
	relic.visible = false
	get_tree().paused = false
	# Enough of it.
	lessons.set("_rest", 0.0)
	arena.call("_teach", "heart")
	await _frames(3)
	_expect(lessons.card != null and lessons.card.key == "heart", "a lost heart is explained")
	if lessons.card != null:
		await get_tree().create_timer(LessonCard.ARM_SECONDS + 0.1, true).timeout
		var slip := lessons.card.get("_slip") as Control
		lessons.card.tap(slip.position + slip.size * 0.5)
		await get_tree().create_timer(0.4, true).timeout
	_expect(Onboarding.all_tips_done() and Onboarding.is_done("nova"), "whoever has heard enough is left alone")
	_expect(not get_tree().paused, "and plays on")
	Journey.armed = false
	arena.queue_free()
	await _frames(2)
	_through += 1


func _test_book() -> void:
	var seen: int = 0
	var book := LessonBook.new()
	add_child(book)
	for page in LessonBook.pages():
		_expect(book.page == page, "page %d opens" % page)
		await _frames(2)
		seen += mini(6, LessonBook.LESSONS.size() - page * 6)
		book.turn(1)
	_expect(seen == LessonBook.LESSONS.size() and book.page == LessonBook.pages() - 1, "the book has every lesson")
	var shut: Array[bool] = [false]
	book.closed.connect(func() -> void: shut[0] = true)
	book.close()
	_expect(shut[0], "and can be closed")
	await _frames(2)
	_through += 1


func _put_away(lessons: Lessons) -> void:
	if lessons.card == null:
		return
	await get_tree().create_timer(LessonCard.ARM_SECONDS + 0.1, true).timeout
	lessons.card.tap(Vector2(404, 4))
	await get_tree().create_timer(0.35, true).timeout


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _expect(passed: bool, what: String) -> void:
	_checked += 1
	if passed:
		return
	_failed += 1
	push_error("lessons: " + what)
