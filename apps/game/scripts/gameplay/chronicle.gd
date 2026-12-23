class_name Chronicle
extends RefCounted

## What the player has met, kept where they can read it again.
##
## The story used to be said once and lost: a first-sight line about a night bat
## crossed the screen in a balloon and was gone, and the cycle dialogue played
## once per run. The chronicle keeps them. Each entry is *unlocked by being
## seen* — the game marks it at the moment it plays — and the title screen's
## Chronicle page lists all of them, the unmet ones as blanks.
##
## **Its own save file, on purpose.** Purchases, shards and hero unlocks live in
## the Vault, whose writes are verified and backed up because losing them costs
## money. A reading log is not worth that risk, and putting it there would mean
## a schema bump on a file with in-app purchases in it. A missing or unreadable
## chronicle is not an error: it just starts empty.
##
## Since 5.0.0 it also keeps how far the story has come (`nights_done()`).
##
## Static, with no autoload: the arena marks, the page reads, and neither needs
## the other to exist.

const DEFAULT_PATH: String = "user://chronicle.json"
const SCHEMA_VERSION: int = 1
## How many tales of the Forgotten Road the page lists: the newest ones.
const TALES_LISTED: int = 24
const NIGHT_MAX: int = 1000000

## Where to read and write. Tests point this at a temp file so they never touch
## a real save.
static var path: String = DEFAULT_PATH

static var _seen: Dictionary = {}
static var _loaded: bool = false
## Nights of the story finished, falls on the current one, which of its lines were heard, and the
## last act whose card was shown. Kept beside `seen`: a file from before 5.0.0 has none of them and
## starts the story at its first night.
static var _night: int = 0
static var _falls: int = 0
static var _heard: int = 0
static var _act_card: int = 0


## The nights the older story was told in. Its words stay readable for whoever heard them.
const OLD_TALE_BEATS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12]


## Reading order. Each entry is `{id, keys}`; `keys` are the translation keys shown once the
## entry is unlocked. A night of the story is `{id, night}` instead: its page is long and has
## speakers, so `StoryNights.page()` writes it.
##
## Nights unlock by being finished (`nights_done()`); `meet_*` entries are the first-sight lines
## (`HeroVoice`); `epitaph_*` are the three ways a run can end.
static func sections() -> Array[Dictionary]:
	_ensure_loaded()
	var out: Array[Dictionary] = []
	for act in range(1, Acts.COUNT + 1):
		var first: int = (act - 1) * StoryNights.NIGHTS_PER_ACT + 1
		var card: Dictionary = Acts.of_night(first)
		out.append(_night_section(
			str(card["title"]), str(card["label"]), first, StoryNights.NIGHTS_PER_ACT))
	# Only the tales already walked into: an endless list of blanks says nothing.
	if _night >= StoryNights.MAIN_NIGHTS:
		var last: int = StoryNights.tale_of(_night + 1)
		for tale in range(maxi(last - TALES_LISTED + 1, 1), last + 1):
			var first: int = StoryNights.MAIN_NIGHTS + (tale - 1) * StoryNights.TALE_NIGHTS + 1
			out.append(_night_section(
				StoryNights.tale_title(first), "CHRONICLE_TALES", first, StoryNights.TALE_NIGHTS))
	out.append(
		{"title": "CHRONICLE_PLACES", "label": "", "entries": [
			_place(0), _place(1), _place(2), _place(3), _place(4), _place(5)]})
	out.append(
		{"title": "CHRONICLE_SPIRITS", "label": "", "entries": [
			_meet("drifter"), _meet("ember"), _meet("caster"), _meet("weaver"),
			_meet("stalker"), _meet("swarm"), _meet("wisp")]})
	out.append(
		{"title": "CHRONICLE_GUARDIANS", "label": "", "entries": [
			_meet("guardian_forest"), _meet("guardian_field"), _meet("guardian_camp"),
			_meet("guardian_forest_thorn"), _meet("guardian_field_storm"),
			_meet("guardian_camp_siege"),
			_meet("guardian_frost"), _meet("guardian_marsh"), _meet("guardian_ruins"),
			_meet("guardian_frost_rime"), _meet("guardian_marsh_glow"),
			_meet("guardian_ruins_halo")]})
	out.append(
		{"title": "CHRONICLE_ENDINGS", "label": "", "entries": [
			_ending("win", "STORY_EPITAPH_WIN"),
			_ending("escape", "STORY_EPITAPH_ESCAPE"),
			_ending("lose", "STORY_EPITAPH_LOSE")]})
	# The story before 5.0.0, for a save that heard it. In the new one it is the tale Lumi made up.
	var old: Array = []
	if _seen.has("story_open"):
		old.append(_entry("story_open", ["STORY_OPEN_A", "STORY_OPEN_B"]))
	for beat in OLD_TALE_BEATS:
		if _seen.has("story_%d" % beat):
			old.append(_story(beat))
	if not old.is_empty():
		out.append({"title": "CHRONICLE_OLD_TALE", "label": "", "entries": old})
	return out


# --- the story's own clock ------------------------------------------------------
## Nights finished so far. One guardian asleep is one night, in any run; it never goes back.
static func nights_done() -> int:
	_ensure_loaded()
	return _night


## The night being walked now, from 1.
static func tonight() -> int:
	return nights_done() + 1


## A guardian fell: tonight is over. Returns the night that just ended.
static func finish_night() -> int:
	_ensure_loaded()
	_night += 1
	_falls = 0
	_heard = 0
	_save()
	return _night


## How often the player has fallen on tonight's road.
static func falls_tonight() -> int:
	_ensure_loaded()
	return _falls


static func fall() -> void:
	_ensure_loaded()
	_falls += 1
	_save()


## Whether a line of tonight was already spoken, on this run or an earlier try. Marks it spoken.
static func hear(slot_bit: int) -> bool:
	_ensure_loaded()
	if _heard & slot_bit:
		return true
	_heard |= slot_bit
	_save()
	return false


## Whether the title card of this act still has to be shown. Marks it shown.
static func take_act_card(act: int) -> bool:
	_ensure_loaded()
	if act <= _act_card:
		return false
	_act_card = act
	_save()
	return true


## Record that something was seen. Returns true only the first time.
##
## Unknown ids are refused, so a typo at a call site cannot silently write junk
## into a save file that will outlive the code that wrote it.
static func mark(id: String) -> bool:
	_ensure_loaded()
	if has(id) or not _known().has(id):
		return false
	_seen[id] = true
	_save()
	return true


static func has(id: String) -> bool:
	_ensure_loaded()
	var night: int = night_of(id)
	return _night >= night if night > 0 else _seen.has(id)


## The night an entry id names (`night_12`), or 0 for every other entry.
static func night_of(id: String) -> int:
	return id.trim_prefix("night_").to_int() if id.begins_with("night_") else 0


## Entries the player has unlocked.
static func unlocked_count() -> int:
	_ensure_loaded()
	var count: int = 0
	for id in _known():
		if has(id):
			count += 1
	return count


## Every entry there is to find.
static func total_count() -> int:
	return _known().size()


## Forget the in-memory copy, so the next read comes from `path`. For tests.
##
## Not called `reload`: a class name resolves to its `GDScript` resource, and
## `Script.reload()` is a built-in that re-parses the file and **resets every
## static variable** — `path` and the cache with it. A function of that name is
## called by the engine's version, not this one, and silently undoes the very
## state the caller just set.
static func forget_cache() -> void:
	_forget_all()
	_loaded = false


static func _forget_all() -> void:
	_seen = {}
	_night = 0
	_falls = 0
	_heard = 0
	_act_card = 0


## Entry id for a first-sight moment, e.g. `meet_drifter`, or a place-memory
## moment, e.g. `place_forest`; `""` for a moment that is not a chronicle
## entry.
static func id_for_moment(moment: String) -> String:
	if not _known().has(moment):
		return ""
	if moment.begins_with("meet_") or moment.begins_with("place_"):
		return moment
	return ""


# --- internals ----------------------------------------------------------------
static func _night_section(title: String, label: String, first: int, many: int) -> Dictionary:
	var entries: Array = []
	for night in range(first, first + many):
		entries.append({"id": "night_%d" % night, "night": night, "keys": []})
	return {"title": title, "label": label, "entries": entries}


static func _entry(id: String, keys: Array) -> Dictionary:
	return {"id": id, "keys": keys}


static func _story(cycle: int) -> Dictionary:
	return _entry("story_%d" % cycle, [
		"STORY_CYCLE_%d_A" % cycle, "STORY_CYCLE_%d_B" % cycle])


static func _meet(kind: String) -> Dictionary:
	return _entry("meet_" + kind, ["VOICE_MEET_%s_1" % kind.to_upper()])


## A restored place: its motif name first, then the discovery line.
static func _place(terrain: int) -> Dictionary:
	return {"id": PlaceMemory.chronicle_id(terrain), "keys": [
		PlaceMemory.name_key(terrain), PlaceMemory.memory_key(terrain)]}


## An ending shows its short name first, then the line the run closed on.
static func _ending(kind: String, key: String) -> Dictionary:
	return _entry("epitaph_" + kind, ["CHRONICLE_ENDING_" + kind.to_upper(), key])


static func _known() -> Dictionary:
	var ids: Dictionary = {}
	for section in sections():
		for entry: Dictionary in section["entries"]:
			ids[str(entry["id"])] = true
	return ids


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_forget_all()
	if not FileAccess.file_exists(path):
		return
	# JSON, parsed through the instance API. Both `ConfigFile.load` and the static
	# `JSON.parse_string` print an engine ERROR on a truncated file, while
	# `JSON.new().parse()` just returns an error code. A half-written reading log
	# is an ordinary event (the app was killed mid-save), not something to report.
	var parser: JSON = JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return
	var data: Variant = parser.data
	if not data is Dictionary:
		return
	_night = _count(data, "night", NIGHT_MAX)
	_falls = _count(data, "falls", NIGHT_MAX)
	_heard = _count(data, "heard", 0xFFFF)
	_act_card = _count(data, "act_card", Acts.COUNT + 1)
	var seen: Variant = (data as Dictionary).get("seen", [])
	if not seen is Array:
		return
	for id in seen as Array:
		if id is String:
			_seen[id] = true


static func _count(data: Dictionary, field: String, most: int) -> int:
	var value: Variant = data.get(field, 0)
	return clampi(int(value), 0, most) if value is float or value is int else 0


static func _save() -> void:
	var ids: Array = _seen.keys()
	ids.sort()
	var text: String = JSON.stringify({
		"schema_version": SCHEMA_VERSION, "seen": ids, "night": _night, "falls": _falls,
		"heard": _heard, "act_card": _act_card})
	# Write beside, then swap in, so a kill mid-write leaves the old file whole.
	var temp: String = path + ".tmp"
	var handle: FileAccess = FileAccess.open(temp, FileAccess.WRITE)
	if handle == null:
		push_warning("Chronicle: could not write %s" % temp)
		return
	handle.store_string(text)
	handle.close()
	var moved: Error = DirAccess.rename_absolute(
		ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path))
	if moved != OK:
		# Some platforms will not rename over an existing file. The log is tiny,
		# so a direct write is an acceptable fallback.
		var direct: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if direct != null:
			direct.store_string(text)
			direct.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
