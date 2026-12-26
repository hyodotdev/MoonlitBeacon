extends Node

## The ten-act story: which night opens which act, that every line has a speaker and exists in all
## five languages, that the notebook keeps what it is given and survives a bad file, that the
## road never runs out of tales, and that a night really plays its parts in order in the arena.

const ARENA_SCENE: PackedScene = preload("res://scenes/gameplay/arena.tscn")
const CARD_SCENE: PackedScene = preload("res://scenes/ui/act_card.tscn")
const PANEL_SCENE: PackedScene = preload("res://scenes/ui/chronicle_panel.tscn")
const TEST_PATH: String = "user://test_chronicle.json"
const LOCALES: Array[String] = ["en", "ko", "ja", "zh_CN", "zh_TW"]
const HEROES: Array[String] = ["dancer", "keeper", "knight", "eclipse", "sage"]

var _raw_key: RegEx = RegEx.create_from_string("^[A-Z0-9_]{5,}$")
var _failed: int = 0
var _checked: int = 0


func _ready() -> void:
	# The story UI pauses the tree; the test coroutine has to keep running.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	_run.call_deferred()


func _run() -> void:
	# Held for the whole run: a sheet nobody holds is read from the disk again for every line.
	var sheets: Array[Resource] = []
	for file in ResourceLoader.list_directory("res://assets/custom/ui/faces"):
		sheets.append(load("res://assets/custom/ui/faces/" + file))
	_expect_equal(sheets.size(), 19, "nineteen sheets of faces")
	_test_acts_by_night()
	_test_moon_and_secret_forest()
	_test_every_line_has_a_speaker()
	_test_every_line_has_a_mood()
	_test_questions_close()
	_test_hero_confesses()
	_test_tales_never_end()
	_test_gifts()
	_test_every_key_exists_in_every_locale()
	_test_chronicle_persistence()
	_test_chronicle_survives_a_corrupt_file()
	_test_chronicle_moment_ids()
	_test_hero_voice()
	await _test_act_card_hand_off()
	await _test_chronicle_panel()
	await _test_arena_tells_a_night()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	Chronicle.path = Chronicle.DEFAULT_PATH
	Chronicle.forget_cache()
	if _failed > 0:
		printerr("story structure test failed — ", _failed, "/", _checked, " case(s)")
		get_tree().quit(1)
		return
	print("story structure test passed — ", _checked, " case(s)")
	get_tree().quit(0)


# --- the nights ----------------------------------------------------------------
func _test_acts_by_night() -> void:
	_expect_equal(Acts.COUNT, 10, "ten acts")
	_expect_equal(StoryNights.NIGHTS.size(), StoryNights.WRITTEN_NIGHTS, "ninety written nights")
	for night in range(1, 40):
		var opens: bool = night in [1, 4, 7, 10, 13, 16, 19, 22, 25, 28, 31]
		_expect_equal(not Acts.starting_at(night).is_empty(), opens,
			"night %d opens an act: %s" % [night, opens])
		_expect_equal(int(Acts.of_night(night)["number"]), mini((night - 1) / 3 + 1, 11),
			"night %d sits in its act" % night)
	_expect_equal(int(Acts.of_night(0)["number"]), 1, "night 0 reads as the first act")


func _test_moon_and_secret_forest() -> void:
	_expect_equal(StoryNights.moon(15), 1.0, "full on the fifteenth")
	_expect_equal(StoryNights.moon(30), 0.0, "dark on the thirtieth")
	for night in range(2, 31):
		_expect_equal(StoryNights.moon(night) > StoryNights.moon(night - 1), night <= 15,
			"the moon moves one way on night %d" % night)
	_expect_equal(StoryNights.moon(45), 1.0, "and fills again the month after")
	_expect_true(StoryNights.is_secret_forest(6, 2, 3), "an act's last night ends in the forest")
	_expect_false(StoryNights.is_secret_forest(6, 1, 3), "but not before its last place")
	_expect_false(StoryNights.is_secret_forest(5, 2, 3), "nor on an ordinary night")


func _test_every_line_has_a_speaker() -> void:
	var original: String = TranslationServer.get_locale()
	for locale in LOCALES:
		TranslationServer.set_locale(locale)
		for night in range(1, StoryNights.WRITTEN_NIGHTS + 1):
			_expect_said(StoryNights.title(night), "%s night %d title" % [locale, night])
			_expect_said(StoryNights.question(night), "%s night %d question" % [locale, night])
			for slot in [StoryNights.START, StoryNights.END]:
				_expect_false(StoryNights.rows(night, slot).is_empty(),
					"night %d has its %s" % [night, slot])
			for slot in [StoryNights.START, StoryNights.BEACON, StoryNights.GUARDIAN,
					StoryNights.END]:
				for row in StoryNights.rows(night, slot):
					if row.has("card"):
						for key: String in Acts.story_card(str(row["card"])).values():
							_expect_said(tr(key), "%s %s" % [locale, key])
						continue
					_expect_said(str(row["text"]), "%s night %d %s" % [locale, night, slot])
					_expect_said(StoryNights.speaker_name(str(row["speaker"])),
						"%s name of %s" % [locale, row["speaker"]])
					_expect_true(StoryNights.row_face(row) != null,
						"night %d %s has a face" % [night, row["speaker"]])
		for act in range(1, Acts.COUNT + 1):
			_expect_said(StoryNights.dream(act * 3), "%s dream of act %d" % [locale, act])
			_expect_said(tr("STORY_GIFT_%d" % act), "%s gift of act %d" % [locale, act])
	TranslationServer.set_locale(original)


## The words beside the lines are kept by hand, so a line added in one place and not in the other
## would push every face after it one line down.
func _test_every_line_has_a_mood() -> void:
	_expect_equal(StoryMoods.NIGHTS.size(), StoryNights.WRITTEN_NIGHTS, "moods for every night")
	var used: Dictionary = {}
	for night in range(1, StoryNights.WRITTEN_NIGHTS + 1):
		var moods: Dictionary = StoryMoods.NIGHTS[night - 1]
		for slot in [StoryNights.START, StoryNights.BEACON, StoryNights.GUARDIAN, StoryNights.END]:
			var spoken: Array[Dictionary] = []
			for row in StoryNights.rows(night, slot):
				if not row.has("card"):
					spoken.append(row)
			_expect_equal(str(moods.get(slot, "")).split(" ", false).size(), spoken.size(),
				"night %d %s has one mood a line" % [night, slot])
			for row in spoken:
				var who: String = str(row.get("face", row["speaker"]))
				if StoryNights.THINGS.has(who):
					continue
				var mood: String = str(row.get("mood", ""))
				_expect_true(mood in StoryMoods.ALL, "night %d %s: %s is a face" % [night, slot, mood])
				if StoryNights.GUARDIAN_FACES.has(who):
					_expect_true((StoryNights.GUARDIAN_FACES[who] as Dictionary).has(mood),
						"%s has a %s face" % [who, mood])
				else:
					used[mood] = true
	_expect_equal(used.size(), StoryMoods.ALL.size(), "every face is worn in the story")
	var faces: Dictionary = {}
	for mood in StoryMoods.ALL:
		var face: AtlasTexture = StoryNights.speaker_face("lumi", mood) as AtlasTexture
		_expect_true(Rect2(Vector2.ZERO, face.atlas.get_size()).encloses(face.region),
			"the %s face lies on the sheet" % mood)
		faces[face.region.position] = true
	_expect_equal(faces.size(), StoryMoods.ALL.size(), "eight moods are eight pictures")
	# Lines over a fight have their sheets read ahead; what is shown must be the same picture.
	StoryNights.fetch_faces([{"speaker": "oki"}, {"speaker": "letter"}, {"speaker": "nobody"}] as Array[Dictionary])
	_expect_true(StoryNights.speaker_face("oki", "cry") is AtlasTexture, "a fetched face arrives")
	_expect_true(StoryNights.speaker_face("letter") != null, "so does a fetched thing")
	_expect_true(StoryNights.speaker_face("nobody") == null, "and nobody stays nobody")
	for key: String in StoryMoods.OWN:
		_expect_true(str(StoryMoods.OWN[key]) in StoryMoods.ALL, "%s has a face" % key)
		_expect_true(tr(key) != key, "%s is a line of the story" % key)


## A line that came back as its own key is a missing translation.
func _expect_said(text: String, label: String) -> void:
	_expect_true(not text.is_empty() and _raw_key.search(text) == null,
		"%s is written (%s)" % [label, text])


## Every question of the main story is answered on a later night, and only once that night is over.
func _test_questions_close() -> void:
	for night in range(1, StoryNights.MAIN_NIGHTS + 1):
		var answer: int = int(StoryNights.ANSWERS.get(night, 0))
		_expect_true(answer > night, "night %d is answered later (%d)" % [night, answer])
		_expect_false(StoryNights.is_answered(night, answer - 1), "not before that night is over")
		_expect_true(StoryNights.is_answered(night, answer), "and then it is")


func _test_hero_confesses() -> void:
	var original: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ko")
	var plain: Array[Dictionary] = StoryNights.rows(8, StoryNights.END, "warden")
	var own: Array[Dictionary] = StoryNights.rows(8, StoryNights.END, "sage")
	_expect_equal(str(plain[0]["speaker"]), "sage", "the Sage confesses on the eighth night")
	_expect_equal(str(plain[1]["speaker"]), "warden", "and whoever is played asks")
	_expect_equal(str(own[1]["speaker"]), "lumi", "played as the Sage, Lumi asks instead")
	_expect_true(StoryNights.rows(8, StoryNights.START, "sage")[0]["text"]
		!= StoryNights.rows(8, StoryNights.START, "warden")[0]["text"],
		"the one with the secret opens the night differently")
	_expect_equal(StoryNights.faded("나리", 25), tr("NAME_NARI_FADED"),
		"her name burns on the twenty-sixth night")
	_expect_equal(StoryNights.faded("나리", 26), "나리", "and comes back after it")
	TranslationServer.set_locale(original)


## Past the last written tale the road goes on, the same way every time it is read.
func _test_tales_never_end() -> void:
	var original: String = TranslationServer.get_locale()
	for locale in LOCALES:
		TranslationServer.set_locale(locale)
		var titles: Dictionary = {}
		# Sixty tales in one language, a dozen in each of the others.
		for night in range(91, 391 if locale == "ko" else 151):
			for slot in [StoryNights.START, StoryNights.BEACON, StoryNights.END]:
				var rows: Array[Dictionary] = StoryNights.rows(night, slot, "dancer")
				_expect_false(rows.is_empty(), "night %d has its %s" % [night, slot])
				_expect_equal(rows, StoryNights.rows(night, slot, "dancer"), "and it never changes")
				for row in rows:
					_expect_said(str(row["text"]), "%s night %d %s" % [locale, night, slot])
					_expect_false(str(row["text"]).contains("%"), "night %d has no hole left" % night)
			titles[StoryNights.title(night)] = true
		_expect_true(titles.size() >= (40 if locale == "ko" else 10),
			"the tales are not one tale (%d)" % titles.size())
	_expect_false(StoryNights.rows(1000000, StoryNights.END).is_empty(), "even the millionth night")
	TranslationServer.set_locale(original)


func _test_gifts() -> void:
	_fresh_chronicle()
	_expect_equal(StoryGifts.grace(Boon.Grace.START_HEALTH), 0.0, "nothing is given for nothing")
	for _fall in StoryGifts.HELP_AFTER_FALLS:
		Chronicle.fall()
	_expect_equal(StoryGifts.grace(Boon.Grace.START_HEALTH), 1.0, "three falls bring Lumi")
	Chronicle.finish_night()
	_expect_equal(StoryGifts.grace(Boon.Grace.START_HEALTH), 0.0, "only for that night")
	while Chronicle.nights_done() < 24:
		Chronicle.finish_night()
	_expect_equal(StoryGifts.acts_done(), 8, "twenty-four nights are eight acts")
	_expect_equal(StoryGifts.grace(Boon.Grace.START_HEALTH), 1.0, "the eighth act leaves a heart")
	_expect_equal(StoryGifts.grace(Boon.Grace.START_RELIC), 1.0, "the seventh a relic")
	_expect_false(StoryGifts.has(StoryGifts.GEUMEUM_ACT), "Geumeum is not a friend yet")
	while Chronicle.nights_done() < 200:
		Chronicle.finish_night()
	_expect_equal(StoryGifts.acts_done(), 10, "gifts stop at the tenth act")


# --- translations -------------------------------------------------------------
## A raw key on screen is the failure that nothing else catches until someone
## plays that cycle in that language. Check every key the story touches.
func _test_every_key_exists_in_every_locale() -> void:
	_fresh_chronicle()
	var keys: Array[String] = []
	for number in range(1, Acts.COUNT + 2):
		var full: Dictionary = Acts.of_night(number * StoryNights.NIGHTS_PER_ACT)
		for field in ["label", "title", "epigraph"]:
			keys.append(str(full[field]))
	for section in Chronicle.sections():
		keys.append(str(section["title"]))
		if not str(section.get("label", "")).is_empty():
			keys.append(str(section["label"]))
		for entry: Dictionary in section["entries"]:
			for key in entry["keys"]:
				keys.append(str(key))
	for hero in HEROES:
		var moments: Dictionary = HeroVoice.HERO_LINES[hero]
		for moment in moments:
			for key in moments[moment]:
				keys.append(str(key))
	for key in ["ACT_TAP", "CHRONICLE_TITLE", "CHRONICLE_OPEN", "CHRONICLE_PROGRESS",
			"CHRONICLE_HINT", "CHRONICLE_LOCKED", "CHRONICLE_CLOSE", "HUD_WAVE",
			"VOICE_CYCLE_7", "VOICE_CYCLE_8"]:
		keys.append(key)
	# The word on the button that leaves a conversation is a key like any other.
	var scene: Control = (load("res://scenes/ui/dialogue_scene.tscn") as PackedScene).instantiate()
	keys.append((scene.get_node("Skip") as Button).text)
	scene.free()

	var original: String = TranslationServer.get_locale()
	for locale in LOCALES:
		TranslationServer.set_locale(locale)
		for key in keys:
			var text: String = tr(key)
			_expect_true(not text.is_empty() and text != key,
				"%s has a %s translation" % [key, locale])
	TranslationServer.set_locale(original)


# --- chronicle ----------------------------------------------------------------
func _fresh_chronicle() -> void:
	Chronicle.path = TEST_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	Chronicle.forget_cache()


func _test_chronicle_persistence() -> void:
	_fresh_chronicle()
	# Thirty nights, six places, seven spirits, twelve guardians and three endings.
	_expect_equal(Chronicle.total_count(), 58, "fifty-eight entries to find")
	_expect_equal(Chronicle.unlocked_count(), 0, "a new save has found nothing")
	_expect_true(Chronicle.mark("meet_drifter"), "first mark of an entry reports new")
	_expect_false(Chronicle.mark("meet_drifter"), "marking again reports nothing new")
	_expect_true(Chronicle.has("meet_drifter"), "a marked entry is found")
	_expect_false(Chronicle.has("meet_ember"), "an unmarked entry is not found")
	_expect_equal(Chronicle.unlocked_count(), 1, "one entry unlocked")

	# What was written must come back from disk, not from the cache.
	Chronicle.forget_cache()
	_expect_true(Chronicle.has("meet_drifter"), "the entry survives a reload from disk")
	_expect_equal(Chronicle.unlocked_count(), 1, "the count survives a reload")

	_expect_false(Chronicle.mark("story_999"), "an unknown id is refused")
	Chronicle.forget_cache()
	_expect_false(Chronicle.has("story_999"), "a refused id was never written")
	_expect_false(FileAccess.get_file_as_string(TEST_PATH).contains("story_999"),
		"a refused id is not in the file")

	# The story's own clock is in the same file.
	_expect_equal(Chronicle.finish_night(), 1, "a night is over")
	_expect_true(Chronicle.take_act_card(1), "an act's card is owed once")
	_expect_false(Chronicle.hear(2), "a clue is told once")
	Chronicle.forget_cache()
	_expect_equal(Chronicle.nights_done(), 1, "the night survives a reload")
	_expect_true(Chronicle.has("night_1") and not Chronicle.has("night_2"), "and opens its page")
	_expect_false(Chronicle.take_act_card(1), "the card is not owed again")
	_expect_true(Chronicle.hear(2), "nor is the clue")
	Chronicle.finish_night()
	_expect_false(Chronicle.hear(2), "the next night has clues of its own")


## A reading log must never be able to break the game: a truncated or garbage
## file starts the chronicle empty instead of raising.
func _test_chronicle_survives_a_corrupt_file() -> void:
	Chronicle.path = TEST_PATH
	var handle: FileAccess = FileAccess.open(TEST_PATH, FileAccess.WRITE)
	handle.store_string("{\"schema_version\": 1, \"seen\": [\"story_1\"")
	handle.close()
	Chronicle.forget_cache()
	_expect_equal(Chronicle.unlocked_count(), 0, "a corrupt file reads as empty")
	_expect_true(Chronicle.mark("meet_ember"), "a corrupt file can be written over")
	Chronicle.forget_cache()
	_expect_true(Chronicle.has("meet_ember"), "the rewritten file is readable")


func _test_chronicle_moment_ids() -> void:
	_expect_equal(Chronicle.id_for_moment("meet_drifter"), "meet_drifter",
		"a first-sight moment maps to its entry")
	_expect_equal(Chronicle.id_for_moment("meet_guardian_camp_siege"),
		"meet_guardian_camp_siege", "a guardian first-sight maps to its entry")
	_expect_equal(Chronicle.id_for_moment("beacon_first"), "",
		"an ordinary moment is not an entry")
	_expect_equal(Chronicle.id_for_moment("meet_nothing"), "",
		"an unknown first-sight is not an entry")


# --- hero voice ---------------------------------------------------------------
func _test_hero_voice() -> void:
	var original: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	for hero in HEROES:
		var voice: HeroVoice = HeroVoice.new()
		var own: String = tr("HVOICE_%s_BEACON_FIRST" % hero.to_upper())
		_expect_equal(voice.take("beacon_first", hero), own,
			"%s says their own line first" % hero)
		var second: String = voice.take("beacon_first", hero)
		_expect_true(second != own and not second.is_empty(),
			"%s falls back to the shared pool after their own line" % hero)

	# The Warden and unknown ids are the shared voice.
	var shared: HeroVoice = HeroVoice.new()
	var line: String = shared.take("beacon_first", "warden")
	_expect_true(line == tr("VOICE_BEACON_FIRST_1") or line == tr("VOICE_BEACON_FIRST_2"),
		"the Warden speaks the shared lines")

	# The never-twice rule still holds with a hero override in play.
	var once: HeroVoice = HeroVoice.new()
	var heard: Dictionary = {}
	for _i in 6:
		var spoken: String = once.take("beacon_first", "dancer")
		if spoken.is_empty():
			continue
		_expect_false(heard.has(spoken), "no line is repeated inside one run")
		heard[spoken] = true
	_expect_equal(heard.size(), 3, "a hero's line plus the two shared lines, then quiet")
	TranslationServer.set_locale(original)


# --- act card -----------------------------------------------------------------
func _test_act_card_hand_off() -> void:
	var card: Control = CARD_SCENE.instantiate() as Control
	add_child(card)
	await get_tree().process_frame
	var finished: Array[int] = [0]
	card.finished.connect(func() -> void: finished[0] += 1)

	# `play()` calls `grab_focus()`, which warns on every act card if the control cannot
	# take focus. The warning is printed by the engine, so it has to be prevented here.
	_expect_equal(card.focus_mode, Control.FOCUS_ALL, "the card can take focus")
	card.call("play", Acts.of_night(4))
	_expect_true(bool(card.call("is_open")), "the card opens")
	_expect_true(get_tree().paused, "the card pauses the game while it is up")

	# A tap on the very frame the card opens is the tap that summoned it.
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	card.call("_try_dismiss", tap)
	_expect_true(bool(card.call("is_open")), "a tap before the card is armed does not dismiss it")

	await get_tree().create_timer(1.4).timeout
	card.call("_try_dismiss", tap)
	# Still paused during the fade-out, so nothing moves before the next screen.
	_expect_true(get_tree().paused, "the game stays paused through the fade-out")
	_expect_equal(finished[0], 0, "finished waits for the fade")
	await get_tree().create_timer(0.5).timeout
	_expect_equal(finished[0], 1, "finished fires once the card is gone")
	_expect_false(get_tree().paused, "the card releases the pause when it finishes")
	card.queue_free()
	await get_tree().process_frame


# --- chronicle page -----------------------------------------------------------
func _test_chronicle_panel() -> void:
	_fresh_chronicle()
	Chronicle.finish_night()
	Chronicle.mark("meet_wisp")
	var panel: Control = PANEL_SCENE.instantiate() as Control
	add_child(panel)
	await get_tree().process_frame
	var closed: Array[int] = [0]
	panel.closed.connect(func() -> void: closed[0] += 1)

	var original: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	panel.call("open")
	await get_tree().process_frame
	var list: VBoxContainer = panel.get_node(
		"Frame/Margin/Rows/Book/IndexScroll/IndexList") as VBoxContainer
	# Ten acts and four other headings plus one row per entry: nothing is hidden, so the
	# player can see how much is left.
	_expect_equal(list.get_child_count(), 14 + Chronicle.total_count(),
		"the index lists every section and every entry")
	var progress: Label = panel.get_node("Frame/Margin/Rows/Header/Progress") as Label
	_expect_equal(progress.text, "Recorded 2/58", "the page shows how many are recorded")

	# A heading that collapses to a sliver wraps one character per line (this
	# happened when the act label stopped expanding but kept autowrap on).
	await get_tree().process_frame
	var heading_row: Control = list.get_child(0).get_child(0) as Control
	var heading_title: Label = heading_row.get_child(heading_row.get_child_count() - 1) as Label
	_expect_true(heading_title.size.x >= 40.0 and heading_title.size.y <= 30.0,
		"a section heading lays out on one line")

	# The open page beside the index shows the selected memory at reading
	# size: first the first found entry, then whatever row is tapped.
	var page_title: Label = panel.get_node(
		"Frame/Margin/Rows/Book/Page/PageMargin/PageRows/PageTitle") as Label
	var page_body: VBoxContainer = panel.get_node(
		"Frame/Margin/Rows/Book/Page/PageMargin/PageRows/PageScroll/PageBody") \
		as VBoxContainer
	var page_state: Label = panel.get_node(
		"Frame/Margin/Rows/Book/Page/PageMargin/PageRows/PageState") as Label
	_expect_true(page_title != null and not page_title.text.is_empty()
		and page_title.text != "?",
		"the page opens on a found memory")
	_expect_true(page_body != null and page_body.get_child_count() >= 1,
		"the page carries the memory's lines")
	_expect_true(page_state != null and page_state.text.contains("/"),
		"the page numbers itself among all memories")
	var locked_row: Control = null
	var found_row: Control = null
	for child in list.get_children():
		if child is WorldFrame:
			if (child as WorldFrame).kind == "chip":
				locked_row = child
			else:
				found_row = child
	_expect_true(locked_row != null and found_row != null,
		"the index keeps found and undiscovered rows apart")
	if locked_row != null:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = true
		locked_row.emit_signal(&"gui_input", tap)
		_expect_equal(page_title.text, "?",
			"a locked row opens a locked page")
	if found_row != null:
		found_row.grab_focus()
		_expect_true(page_title.text != "?",
			"keyboard focus opens the focused memory")

	panel.call("close")
	_expect_equal(closed[0], 1, "closing the page reports it")
	TranslationServer.set_locale(original)
	panel.queue_free()
	await get_tree().process_frame


# --- the arena ----------------------------------------------------------------
## One whole night, the way a player meets it: the line that opens it over live combat, the
## clue at the first beacon, the paused conversation after the reward, then the next act's card.
func _test_arena_tells_a_night() -> void:
	_fresh_chronicle()
	Chronicle.finish_night()
	Chronicle.finish_night()
	Chronicle.take_act_card(1)
	var arena: Node2D = ARENA_SCENE.instantiate() as Node2D
	add_child(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	arena.set_process(false)
	arena.set_physics_process(false)
	var dialogue: Control = arena.get_node("Ui/Dialogue") as Control
	_expect_equal(int(arena.get("_story_night")), 0, "a scene nobody plays tells no story")

	arena.call("_open_night")
	await get_tree().process_frame
	_expect_equal(int(arena.get("_story_night")), 3, "tonight comes from the notebook")
	# The third night of an act ends among trees, whichever road was taken, and stays dark.
	arena.set("_zone_index", 2)
	arena.set("_lit_count", 2)
	var road_end: int = int(arena.call("_terrain_at", 2))
	var forest: Room = arena.call("_make_room") as Room
	_expect_equal(forest.kind.resource_path, str(Expedition.TERRAINS[0]["room"]),
		"the Secret Forest is a forest")
	_expect_true(road_end != 0, "and the road itself led somewhere else")
	_expect_equal(str(arena.call("_place_name", road_end, 2)), "WORLD_SECRET", "it has its own name")
	forest.queue_free()
	arena.set("_zone_index", 0)
	arena.set("_lit_count", 0)
	_expect_false(arena.has_node("Ui/ActCard"), "the act's last night opens no card")
	_expect_false(get_tree().paused, "the first line does not stop the game")
	var strip: Label = (arena.get("_voice_panel") as Control).get("_text") as Label
	var opening: String = str(StoryNights.rows(3, StoryNights.START, "warden")[0]["text"])
	# A discovery already on the strip is let finish first.
	for _wait in 80:
		if Words.plain(strip.text) == Words.plain(opening):
			break
		await get_tree().create_timer(0.1).timeout
	_expect_equal(Words.plain(strip.text), Words.plain(opening), "and it is on the strip")

	arena.set("_lit_count", 1)
	_expect_true(bool(arena.call("_tell_beacon")), "the first beacon holds a clue")
	_expect_false(bool(arena.call("_tell_beacon")), "which is told once")

	arena.call("_finish_story_night")
	_expect_equal(Chronicle.nights_done(), 3, "the night is saved the moment the guardian falls")
	arena.set("_cycle_decision_queued", true)
	arena.call("_try_open_cycle_decision")
	await get_tree().process_frame
	_expect_true(bool(dialogue.call("is_open")), "the conversation comes before the choice")
	_expect_false(bool((arena.get("_run_choice") as Control).visible), "the choice waits")
	_expect_true(get_tree().paused, "the game is paused for it")
	var lines: int = (dialogue.get("_lines") as Array).size()
	_expect_equal(lines, StoryNights.rows(3, StoryNights.END).size() + 2,
		"the act's gift and the open question close the night")
	for _tap in lines * 2:
		dialogue.call("_advance")
	await get_tree().create_timer(0.5).timeout
	_expect_false(bool(dialogue.call("is_open")), "the conversation ends")
	_expect_true(bool((arena.get("_run_choice") as Control).visible), "and the choice follows")

	(arena.get("_run_choice") as Control).call("close_without_choice")
	arena.set("_cycle_decision_queued", false)
	get_tree().paused = false
	arena.call("_flush_night_start")
	await get_tree().process_frame
	_expect_true(arena.has_node("Ui/ActCard"), "the fourth night opens the second act")
	get_tree().paused = false
	arena.queue_free()
	await get_tree().process_frame


# --- expectations -------------------------------------------------------------
func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	_checked += 1
	if actual == expected:
		return
	_failed += 1
	printerr("  failed: ", label, " — expected ", expected, ", got ", actual)


func _expect_true(value: bool, label: String) -> void:
	_expect_equal(value, true, label)


func _expect_false(value: bool, label: String) -> void:
	_expect_equal(value, false, label)
