class_name StoryNights
extends RefCounted

## The story of "Why the Moon Sets", night by night.
##
## A night of the story passes when **one guardian falls**, in any run and at any cycle. How far the
## story has come is saved (`Chronicle.nights_done()`) and never goes back, so the story and the
## difficulty are two different clocks: the cycle says how hard this loop is, the night says what
## happens in it.
##
## | Nights | What |
## | --- | --- |
## | 1–30 | The main story: ten acts of three nights, one moon from new to full to dark |
## | 31–90 | Twelve handwritten tales of the Forgotten Road, five nights each |
## | 91+ | Tales put together from pieces, five nights each, for ever |
##
## This file holds only **who speaks and in what order**. The words are in `localization/moonlit.csv`
## under keys built from the night, the slot and the place in the row: night 6, second closing line, is
## `N06` + `_END_2`. A line spoken by the hero being played may have its own wording, the same
## key with the hero's id at the end; a night where the picked hero owns the secret is then a confession.

const MAIN_NIGHTS: int = 30
const NIGHTS_PER_ACT: int = 3
const TALE_NIGHTS: int = 5
const WRITTEN_TALES: int = 12
const WRITTEN_NIGHTS: int = MAIN_NIGHTS + WRITTEN_TALES * TALE_NIGHTS

const START: String = "start"
const BEACON: String = "beacon"
const GUARDIAN: String = "guardian"
const END: String = "end"

const HEROES: Array[String] = ["warden", "dancer", "keeper", "knight", "eclipse", "sage"]

## Everyone else who speaks: the colour of their name. Their faces are `faces/<id>.webp`.
const FACES: Dictionary = {
	"lumi": Color(1.0, 0.9, 0.6), "nari": Color(1.0, 0.72, 0.68), "nari_maybe": Color(0.78, 0.76, 0.92),
	"geumeum": Color(0.76, 0.72, 0.98), "sol": Color(0.8, 0.92, 0.7), "duri": Color(0.62, 0.9, 0.84),
	"oki": Color(1.0, 0.86, 0.9), "child": Color(1.0, 0.84, 0.62), "boatman": Color(0.66, 0.84, 1.0),
	"ricecake": Color(1.0, 0.82, 0.72), "postman": Color(0.82, 0.86, 1.0), "note": Color(0.94, 0.9, 0.8),
	"letter": Color(1.0, 0.72, 0.68), "paperboat": Color(1.0, 0.72, 0.68),
	"jangseung": Color(0.9, 0.78, 0.6), "lion": Color(1.0, 0.8, 0.6), "imugi": Color(0.6, 0.88, 0.94),
	"haetae": Color(1.0, 0.86, 0.6), "bulgae": Color(0.8, 0.76, 1.0), "names": Color(0.96, 0.92, 1.0),
}

## Things that speak without a face: one picture each.
const THINGS: Dictionary = {
	"note": "res://assets/custom/ui/busts/letter.png",
	"letter": "res://assets/custom/ui/busts/letter.png",
	"paperboat": "res://assets/custom/ui/busts/paperboat.png",
}
## Everybody else has a sheet of faces, one for each word in `StoryMoods.ALL`.
const FACE_SHEET: String = "res://assets/custom/ui/faces/%s.webp"
const FACE_SIZE: int = 300
const FACE_GAP: int = 4
## The guardians who speak have one sheet between them: the cell for each face they make.
const GUARDIAN_FACES: Dictionary = {
	"lion": {"smug": 0}, "imugi": {"angry": 1}, "haetae": {"angry": 2}, "bulgae": {"angry": 3},
	"names": {"cry": 4}, "jangseung": {"angry": 5, "nervous": 6, "laugh": 7},
}

## Nights on which somebody looks different while they talk. The Nari who comes home on the fifteenth
## has her ribbon on the wrong side, two nights before anyone in the story sees it; and Lumi is seen as she
## is on the night she confesses and on the last one.
const OTHER_FACES: Dictionary = {
	15: {"nari": "nari_maybe"}, 24: {"lumi": "lumi_moon"}, 30: {"lumi": "lumi_moon"},
}

## Guardians that belong to a night of the story: their name replaces the usual one.
const STORY_GUARDIANS: Dictionary = {
	9: "jangseung", 15: "lion", 18: "imugi", 24: "haetae", 27: "bulgae", 30: "names",
}

## Which night answers the question a night ends on. The notebook stamps it once that night is done.
const ANSWERS: Dictionary = {
	1: 5, 2: 21, 3: 21, 4: 5, 5: 14, 6: 14, 7: 26, 8: 22, 9: 12, 10: 23, 11: 18, 12: 23, 13: 23, 14: 21,
	15: 18, 16: 18, 17: 24, 18: 21, 19: 27, 20: 22, 21: 28, 22: 24, 23: 24, 24: 30, 25: 30, 26: 28,
	27: 28, 28: 29, 29: 30, 30: 35,
}

## The night Nari's name is burning: it is written with a letter missing until that night is over.
const FADED_NIGHT: int = 26

## Closing lines that change hands when the picked hero is the one confessing, so nobody
## questions themselves: line key suffix, hero, who asks instead.
const HANDED_OVER: Dictionary = {
	"8_END_2": {"sage": "lumi"},
}

## Who can call for help and who can be suspected in a tale put together from pieces.
const TALE_CAST: Array[String] = [
	"sol", "duri", "oki", "child", "boatman", "ricecake", "postman", "geumeum",
	"keeper", "knight", "dancer", "sage",
]
const TALE_LOST: int = 10
const TALE_REASONS: int = 8

## Who speaks, night by night. `card_home` and `card_end` are the two full-screen cards.
const NIGHTS: Array[Dictionary] = [
	# 1
	{"start": ["me", "note"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["lumi", "me", "lumi"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["me", "lumi", "lumi"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["me", "lumi", "me"]},
	{"start": ["me"], "beacon": ["me", "lumi"], "guardian": ["me"], "end": ["knight", "dancer", "knight"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["keeper", "keeper", "knight", "me"]},
	# 6
	{"start": ["me"], "beacon": ["me", "duri"], "guardian": ["me"], "end": ["duri", "me", "duri", "duri"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["lumi", "sage", "lumi"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["sage", "me", "sage"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["jangseung"], "end": ["me", "letter", "lumi"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["me", "keeper", "lumi"]},
	# 11
	{"start": ["me"], "beacon": ["dancer", "dancer"], "guardian": ["me"], "end": ["dancer", "dancer", "me"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["warden", "me", "me"]},
	{"start": ["me"], "beacon": ["eclipse", "eclipse"], "guardian": ["me"], "end": ["eclipse", "me", "eclipse"]},
	{"start": ["me"], "beacon": ["duri", "duri"], "guardian": ["me"], "end": ["me", "knight", "me"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["lion"],
		"end": ["nari", "me", "keeper", "card_home", "me", "me", "me"]},
	# 16
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["nari_maybe", "me", "nari_maybe"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["dancer", "me", "me", "me"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["imugi"],
		"end": ["me", "nari_maybe", "nari_maybe", "me", "me"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["me", "paperboat", "me"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["oki", "me", "oki"]},
	# 21
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"],
		"end": ["nari", "me", "nari", "me", "nari", "nari"]},
	{"start": ["me"], "beacon": ["sol", "sol"], "guardian": ["me"], "end": ["sol", "sol", "me", "sol"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["lumi", "lumi", "lumi", "me"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["haetae"], "end": ["lumi", "lumi", "me", "lumi"]},
	{"start": ["me"], "beacon": ["nari_maybe", "nari_maybe"], "guardian": ["me"],
		"end": ["me", "nari_maybe", "me", "geumeum"]},
	# 26
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["sage", "keeper", "me"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["bulgae"],
		"end": ["nari", "me", "nari", "geumeum", "lumi", "me"]},
	{"start": ["me"], "beacon": ["me", "me"], "guardian": ["me"], "end": ["nari", "me", "nari"]},
	{"start": ["me"], "beacon": ["keeper", "duri"], "guardian": ["me"], "end": ["sol", "oki", "me", "me", "geumeum"]},
	{"start": ["me"], "beacon": ["me", "geumeum"], "guardian": ["names"],
		"end": ["nari", "lumi", "me", "geumeum", "me", "sol", "nari", "card_end", "me", "nari"]},
	# 31
	{"start": ["me"], "beacon": ["me"], "end": ["nari", "lumi", "geumeum"]},
	{"start": ["me"], "beacon": ["me"], "end": ["me", "nari"]},
	{"start": ["me"], "beacon": ["nari"], "end": ["me", "nari"]},
	{"start": ["me"], "beacon": ["me"], "end": ["nari", "me", "nari"]},
	{"start": ["me"], "beacon": ["nari"], "end": ["me", "nari"]},
	# 36
	{"start": ["me"], "beacon": ["me"], "end": ["ricecake", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["duri", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["child", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["ricecake", "ricecake"]},
	{"start": ["me"], "beacon": ["child"], "end": ["ricecake", "child", "me"]},
	# 41
	{"start": ["me"], "beacon": ["me"], "end": ["boatman", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["nari", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["me", "boatman"]},
	{"start": ["me"], "beacon": ["boatman"], "end": ["me", "lumi"]},
	{"start": ["me"], "beacon": ["me"], "end": ["boatman", "child", "me"]},
	# 46
	{"start": ["me"], "beacon": ["me"], "end": ["sol", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["dancer", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["geumeum", "me", "geumeum"]},
	{"start": ["me"], "beacon": ["me"], "end": ["me", "lumi"]},
	{"start": ["me"], "beacon": ["me"], "end": ["me", "sol", "keeper"]},
	# 51
	{"start": ["me"], "beacon": ["me"], "end": ["postman", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["warden", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["me", "nari", "lumi"]},
	{"start": ["me"], "beacon": ["me"], "end": ["postman", "postman"]},
	{"start": ["me"], "beacon": ["me"], "end": ["postman", "me", "postman"]},
	# 56
	{"start": ["me"], "beacon": ["me"], "end": ["duri", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["sage", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["sol", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["lumi", "me", "lumi"]},
	{"start": ["me"], "beacon": ["lumi"], "end": ["me", "geumeum", "me"]},
	# 61
	{"start": ["me"], "beacon": ["me"], "end": ["oki", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["sage", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["nari", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["duri", "me", "duri"]},
	{"start": ["me"], "beacon": ["duri"], "end": ["me", "duri", "me"]},
	# 66
	{"start": ["me"], "beacon": ["me"], "end": ["knight", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["nari", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["jangseung", "me"]},
	{"start": ["me"], "beacon": ["knight"], "end": ["me", "knight"]},
	{"start": ["me"], "beacon": ["me"], "end": ["jangseung", "lumi", "me"]},
	# 71
	{"start": ["me"], "beacon": ["me"], "end": ["knight", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["dancer", "knight"]},
	{"start": ["me"], "beacon": ["knight"], "end": ["me", "nari"]},
	{"start": ["me"], "beacon": ["me"], "end": ["knight", "me"]},
	{"start": ["me"], "beacon": ["nari"], "end": ["me", "knight", "me"]},
	# 76
	{"start": ["me"], "beacon": ["me"], "end": ["keeper", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["keeper", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["postman", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["child", "me"]},
	{"start": ["me"], "beacon": ["keeper"], "end": ["me", "ricecake", "me"]},
	# 81
	{"start": ["me"], "beacon": ["me"], "end": ["sage", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["eclipse", "sage"]},
	{"start": ["me"], "beacon": ["me"], "end": ["oki", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["me", "sage"]},
	{"start": ["me"], "beacon": ["me"], "end": ["me", "sage", "me"]},
	# 86
	{"start": ["me"], "beacon": ["me"], "end": ["oki", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["duri", "me"]},
	{"start": ["me"], "beacon": ["me"], "end": ["lumi", "lumi"]},
	{"start": ["me"], "beacon": ["oki"], "end": ["oki", "oki", "me"]},
	{"start": ["me"], "beacon": ["geumeum"], "end": ["ricecake", "oki", "me"]},]


## The act a night belongs to, 1 to 10, or 11 for the Forgotten Road.
static func act_of(night: int) -> int:
	if night > MAIN_NIGHTS:
		return MAIN_NIGHTS / NIGHTS_PER_ACT + 1
	return (maxi(night, 1) - 1) / NIGHTS_PER_ACT + 1


static func opens_act(night: int) -> bool:
	return night == MAIN_NIGHTS + 1 or (night <= MAIN_NIGHTS and (night - 1) % NIGHTS_PER_ACT == 0)


static func closes_act(night: int) -> bool:
	return night >= 1 and night <= MAIN_NIGHTS and night % NIGHTS_PER_ACT == 0


## The last place of an act's third night is the Secret Forest, whichever road led there.
static func is_secret_forest(night: int, zone: int, zones: int) -> bool:
	return closes_act(night) and zone == zones - 1


## How full the moon is: 0 is dark, 1 is full. Full on the fifteenth night of the story, dark on the
## thirtieth, and the same again every month after.
static func moon(night: int) -> float:
	var day: int = (maxi(night, 1) - 1) % MAIN_NIGHTS + 1
	return float(day) / 15.0 if day <= 15 else float(MAIN_NIGHTS - day) / 15.0


static func is_waning(night: int) -> bool:
	return (maxi(night, 1) - 1) % MAIN_NIGHTS + 1 > 15


## Which tale of the Forgotten Road a night belongs to, from 1. 0 during the main story.
static func tale_of(night: int) -> int:
	return 0 if night <= MAIN_NIGHTS else (night - MAIN_NIGHTS - 1) / TALE_NIGHTS + 1


static func night_of_tale(night: int) -> int:
	return (night - MAIN_NIGHTS - 1) % TALE_NIGHTS + 1


## The rows of one slot, in order: `{speaker, text}` (and `face` when it is not the usual one), or `{card}` for a full-screen card.
static func rows(night: int, slot: String, hero_id: String = "warden") -> Array[Dictionary]:
	if night > WRITTEN_NIGHTS:
		return _pieced_rows(night, slot, hero_id)
	var out: Array[Dictionary] = []
	if night < 1:
		return out
	var count: int = 0
	for speaker: String in NIGHTS[night - 1].get(slot, []):
		if speaker.begins_with("card_"):
			out.append({"card": speaker})
			continue
		count += 1
		var key: String = "N%02d_%s_%d" % [night, slot.to_upper(), count]
		var who: String = hero_id if speaker == "me" else speaker
		if who == hero_id:
			var own: String = key + "_" + hero_id.to_upper()
			if TranslationServer.translate(own) != own:
				key = own
				who = str((HANDED_OVER.get("%d_%s_%d" % [night, slot.to_upper(), count], {})
					as Dictionary).get(hero_id, who))
		var row: Dictionary = _row(who, tr_key(key), StoryMoods.of_line(night, slot, count, key))
		if OTHER_FACES.has(night):
			row["face"] = (OTHER_FACES[night] as Dictionary).get(who, who)
		out.append(row)
	return out


static func title(night: int) -> String:
	if night > WRITTEN_NIGHTS:
		var pieces: Dictionary = _pieces(night)
		return tr_key("TALE_GEN_TITLE") % [speaker_name(str(pieces["caller"])), str(pieces["lost"])]
	return tr_key("N%02d_TITLE" % maxi(night, 1))


## The name of the tale a night belongs to. Empty during the main story.
static func tale_title(night: int) -> String:
	var tale: int = tale_of(night)
	if tale <= 0:
		return ""
	return tr_key("TALE_%02d_TITLE" % tale) if tale <= WRITTEN_TALES else title(night)


## The question a night leaves open. Tales leave theirs open by their title instead.
static func question(night: int) -> String:
	if night < 1:
		return ""
	return tr_key("N%02d_ASK" % night) if night <= MAIN_NIGHTS else tale_title(night)


## The question that is open now, once `done` nights have passed.
static func open_question(done: int) -> String:
	return faded(question(clampi(done, 0, MAIN_NIGHTS)) if done <= MAIN_NIGHTS else tale_title(done + 1), done)


static func is_answered(night: int, done: int) -> bool:
	return ANSWERS.has(night) and done >= int(ANSWERS[night])


## What Nari says in a dream to someone who fell on this night. Empty once the story is over.
static func dream(night: int) -> String:
	return "" if night > MAIN_NIGHTS else tr_key("STORY_DREAM_%d" % act_of(night))


## While the twenty-sixth night burns names, Nari's is one of them.
static func faded(text: String, done: int) -> String:
	if done != FADED_NIGHT - 1:
		return text
	return text.replace(tr_key("NAME_NARI"), tr_key("NAME_NARI_FADED"))


static func speaker_name(speaker: String) -> String:
	if HEROES.has(speaker):
		return tr_key((load("res://resources/heroes/%s.tres" % speaker) as Hero).display_name)
	return tr_key("SPEAKER_" + speaker.to_upper())


static func speaker_color(speaker: String) -> Color:
	if HEROES.has(speaker):
		return (load("res://resources/heroes/%s.tres" % speaker) as Hero).accent.lerp(Color.WHITE, 0.35)
	return FACES.get(speaker, Color.WHITE)


## The talking picture of whoever says a row, with the face that goes with the words.
static func row_face(row: Dictionary) -> Texture2D:
	return speaker_face(str(row.get("face", row.get("speaker", ""))), str(row.get("mood", "")))


static func speaker_face(speaker: String, mood: String = StoryMoods.PLAIN) -> Texture2D:
	var path: String = _face_path(speaker)
	if path.is_empty():
		return null
	# A sheet somebody asked for with `fetch_faces` is collected; any other is read now.
	var sheet: Texture2D = (load(path)
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		else ResourceLoader.load_threaded_get(path)) as Texture2D
	if THINGS.has(speaker):
		return sheet
	var guardian: Dictionary = GUARDIAN_FACES.get(speaker, {})
	var at: int = maxi(StoryMoods.ALL.find(mood), 0)
	if not guardian.is_empty():
		at = int(guardian.get(mood, guardian.values()[0]))
	var face := AtlasTexture.new()
	face.atlas = sheet
	# The shoulders of the row above end right at this cell; stay a little away from them.
	face.region = Rect2(Vector2(at % 4, floori(at / 4.0)) * FACE_SIZE + Vector2(0, FACE_GAP),
		Vector2(FACE_SIZE, FACE_SIZE - FACE_GAP))
	face.filter_clip = true
	return face


## Read the faces of these rows in the background, for lines that are spoken over the fight: a sheet
## read at the moment it is shown would hold up the frame.
static func fetch_faces(spoken: Array[Dictionary]) -> void:
	for row in spoken:
		var path: String = _face_path(str(row.get("face", row.get("speaker", ""))))
		if not path.is_empty() and not ResourceLoader.has_cached(path):
			ResourceLoader.load_threaded_request(path)


static func _face_path(speaker: String) -> String:
	if THINGS.has(speaker):
		return str(THINGS[speaker])
	var path: String = FACE_SHEET % ("guardians" if GUARDIAN_FACES.has(speaker) else speaker)
	return path if ResourceLoader.exists(path) else ""


## A finished night as the notebook shows it, line by line.
static func page(night: int, hero_id: String, done: int) -> Array[String]:
	var out: Array[String] = []
	for slot in [START, BEACON, GUARDIAN, END]:
		for row in rows(night, slot, hero_id):
			if not row.has("card"):
				out.append(faded("%s: %s" % [speaker_name(str(row["speaker"])), str(row["text"])], done))
	return out


static func tr_key(key: String) -> String:
	return str(TranslationServer.translate(key))


# --- internals ----------------------------------------------------------------
static func _row(speaker: String, text: String, mood: String) -> Dictionary:
	return {"speaker": speaker, "text": text, "mood": mood}


## The pieces of a tale nobody wrote by hand. Drawn from the tale's number alone, so the
## same tale reads the same in every run and on every phone and nothing has to be saved.
static func _pieces(night: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("tale %d" % tale_of(night))
	var caller: String = TALE_CAST[rng.randi_range(0, TALE_CAST.size() - 1)]
	var suspect: String = caller
	while suspect == caller:
		suspect = TALE_CAST[rng.randi_range(0, TALE_CAST.size() - 1)]
	var lost: int = rng.randi_range(1, TALE_LOST)
	var reason: int = rng.randi_range(1, TALE_REASONS)
	return {
		"caller": caller, "suspect": suspect, "lost": tr_key("TALE_LOST_%d" % lost),
		"reason": tr_key("TALE_REASON_%d" % reason), "mood": StoryMoods.REASONS[reason - 1],
		"place": tr_key(str(Expedition.TERRAINS[rng.randi_range(0, Expedition.TERRAINS.size() - 1)]["name"])),
	}


static func _pieced_rows(night: int, slot: String, hero_id: String) -> Array[Dictionary]:
	var pieces: Dictionary = _pieces(night)
	var part: int = night_of_tale(night)
	var caller: String = str(pieces["caller"])
	var suspect: String = str(pieces["suspect"])
	var key: String = "TALE_GEN_%d_%s" % [part, slot.to_upper()]
	match slot:
		START:
			var named: String = [speaker_name(caller), str(pieces["place"]), speaker_name(suspect),
				speaker_name(suspect), speaker_name(suspect)][part - 1]
			return [_row(hero_id, tr_key(key) % named, StoryMoods.of_piece(part, slot, 1))]
		BEACON:
			var line: String = tr_key(key)
			return [_row(hero_id, line % str(pieces["lost"]) if line.contains("%s") else line,
				StoryMoods.of_piece(part, slot, 1))]
		END:
			var first: String = str(pieces["reason"]) if part == 4 else tr_key(key + "_1")
			var answers: String = "lumi" if part == 3 else hero_id
			var how: String = str(pieces["mood"]) if part == 4 else StoryMoods.of_piece(part, slot, 1)
			return [
				_row(caller if part == 1 or part == 5 else suspect, first, how),
				_row(answers, tr_key(key + "_2"), StoryMoods.of_piece(part, slot, 2))]
	return []
