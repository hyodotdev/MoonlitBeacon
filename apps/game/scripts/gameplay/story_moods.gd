class_name StoryMoods
extends RefCounted
## Which face goes with which line of the story.
##
## One word for every line of a night, in the order the lines are said. `-` is a line nobody
## says with a face: a letter, a paper boat. A hero with words of their own for a line may need
## a face of their own as well; those stand in `OWN` under the key of the line.

## The faces everybody has, in the order they stand on a face sheet: four across, two down.
const ALL: Array[String] = ["calm", "laugh", "shock", "cry", "angry", "nervous", "smug", "think"]
const PLAIN: String = "calm"

const NIGHTS: Array[Dictionary] = [
	{"start": "think -", "beacon": "nervous think", "guardian": "angry", "end": "laugh nervous shock"},
	{"start": "think", "beacon": "think shock", "guardian": "calm", "end": "think shock nervous"},
	{"start": "smug", "beacon": "shock think", "guardian": "angry", "end": "think nervous shock"},
	{"start": "think", "beacon": "think nervous", "guardian": "angry", "end": "smug laugh nervous"},
	{"start": "calm", "beacon": "shock think", "guardian": "angry", "end": "nervous cry nervous think"},
	{"start": "think", "beacon": "think smug", "guardian": "angry", "end": "calm think nervous think"},
	{"start": "think", "beacon": "shock nervous", "guardian": "think", "end": "laugh think nervous"},
	{"start": "think", "beacon": "think shock", "guardian": "calm", "end": "think shock nervous"},
	{"start": "think", "beacon": "think shock", "guardian": "angry", "end": "shock - angry"},
	{"start": "calm", "beacon": "shock think", "guardian": "think", "end": "nervous think cry"},
	{"start": "think", "beacon": "nervous calm", "guardian": "angry", "end": "think nervous shock"},
	{"start": "think", "beacon": "think shock", "guardian": "angry", "end": "nervous angry cry"},
	{"start": "think", "beacon": "think cry", "guardian": "calm", "end": "smug shock think"},
	{"start": "calm", "beacon": "smug calm", "guardian": "shock", "end": "shock think smug"},
	{"start": "calm", "beacon": "shock think", "guardian": "smug", "end": "laugh cry laugh think calm shock"},
	{"start": "think", "beacon": "nervous think", "guardian": "nervous", "end": "calm think nervous"},
	{"start": "think", "beacon": "think shock", "guardian": "nervous", "end": "think nervous think shock"},
	{"start": "smug", "beacon": "think shock", "guardian": "angry", "end": "angry cry nervous think shock"},
	{"start": "calm", "beacon": "laugh think", "guardian": "think", "end": "nervous - think"},
	{"start": "smug", "beacon": "think laugh", "guardian": "think", "end": "angry shock cry"},
	{"start": "think", "beacon": "shock think", "guardian": "angry", "end": "calm shock think nervous calm cry"},
	{"start": "calm", "beacon": "calm think", "guardian": "nervous", "end": "nervous cry think calm"},
	{"start": "nervous", "beacon": "shock think", "guardian": "think", "end": "nervous cry cry think"},
	{"start": "think", "beacon": "calm shock", "guardian": "angry", "end": "think shock calm cry"},
	{"start": "nervous", "beacon": "calm cry", "guardian": "think", "end": "calm nervous laugh laugh"},
	{"start": "nervous", "beacon": "shock think", "guardian": "angry", "end": "nervous cry think"},
	{"start": "think", "beacon": "shock think", "guardian": "angry", "end": "laugh calm nervous nervous cry smug"},
	{"start": "think", "beacon": "calm laugh", "guardian": "smug", "end": "laugh think calm"},
	{"start": "calm", "beacon": "laugh smug", "guardian": "angry", "end": "cry laugh nervous think nervous"},
	{"start": "calm", "beacon": "laugh laugh", "guardian": "cry",
		"end": "shock cry calm nervous laugh calm smug think shock"},
	{"start": "shock", "beacon": "think", "end": "nervous shock nervous"},
	{"start": "think", "beacon": "shock", "end": "think nervous"},
	{"start": "calm", "beacon": "calm", "end": "think smug"},
	{"start": "think", "beacon": "shock", "end": "laugh think shock"},
	{"start": "calm", "beacon": "cry", "end": "laugh smug"},
	{"start": "shock", "beacon": "think", "end": "smug shock"},
	{"start": "think", "beacon": "think", "end": "smug shock"},
	{"start": "think", "beacon": "shock", "end": "angry calm"},
	{"start": "calm", "beacon": "shock", "end": "nervous smug"},
	{"start": "calm", "beacon": "think", "end": "calm laugh smug"},
	{"start": "shock", "beacon": "think", "end": "nervous smug"},
	{"start": "think", "beacon": "shock", "end": "smug think"},
	{"start": "think", "beacon": "think", "end": "nervous cry"},
	{"start": "smug", "beacon": "laugh", "end": "nervous laugh"},
	{"start": "calm", "beacon": "shock", "end": "smug laugh calm"},
	{"start": "think", "beacon": "shock", "end": "calm think"},
	{"start": "think", "beacon": "think", "end": "calm shock"},
	{"start": "think", "beacon": "shock", "end": "calm think laugh"},
	{"start": "calm", "beacon": "cry", "end": "think cry"},
	{"start": "calm", "beacon": "smug", "end": "shock laugh calm"},
	{"start": "calm", "beacon": "think", "end": "nervous shock"},
	{"start": "think", "beacon": "shock", "end": "think think"},
	{"start": "think", "beacon": "calm", "end": "think smug angry"},
	{"start": "nervous", "beacon": "think", "end": "cry nervous"},
	{"start": "laugh", "beacon": "smug", "end": "shock think cry"},
	{"start": "think", "beacon": "shock", "end": "nervous think"},
	{"start": "shock", "beacon": "think", "end": "think nervous"},
	{"start": "think", "beacon": "shock", "end": "think calm"},
	{"start": "think", "beacon": "shock", "end": "angry nervous calm"},
	{"start": "nervous", "beacon": "angry", "end": "shock laugh calm"},
	{"start": "shock", "beacon": "think", "end": "smug think"},
	{"start": "think", "beacon": "shock", "end": "smug shock"},
	{"start": "think", "beacon": "calm", "end": "think shock"},
	{"start": "think", "beacon": "laugh", "end": "nervous smug cry"},
	{"start": "calm", "beacon": "smug", "end": "nervous laugh calm"},
	{"start": "shock", "beacon": "think", "end": "shock think"},
	{"start": "think", "beacon": "calm", "end": "think shock"},
	{"start": "shock", "beacon": "laugh", "end": "nervous smug"},
	{"start": "laugh", "beacon": "think", "end": "calm smug"},
	{"start": "smug", "beacon": "calm", "end": "laugh laugh smug"},
	{"start": "shock", "beacon": "think", "end": "angry smug"},
	{"start": "think", "beacon": "shock", "end": "laugh nervous"},
	{"start": "think", "beacon": "calm", "end": "think nervous"},
	{"start": "think", "beacon": "nervous", "end": "cry calm"},
	{"start": "calm", "beacon": "laugh", "end": "shock calm laugh"},
	{"start": "think", "beacon": "nervous", "end": "laugh think"},
	{"start": "calm", "beacon": "shock", "end": "shock think"},
	{"start": "think", "beacon": "think", "end": "calm shock"},
	{"start": "smug", "beacon": "shock", "end": "cry shock"},
	{"start": "calm", "beacon": "smug", "end": "laugh laugh calm"},
	{"start": "nervous", "beacon": "think", "end": "angry nervous"},
	{"start": "think", "beacon": "shock", "end": "smug angry"},
	{"start": "calm", "beacon": "shock", "end": "laugh shock"},
	{"start": "calm", "beacon": "shock", "end": "think calm"},
	{"start": "calm", "beacon": "laugh", "end": "shock smug calm"},
	{"start": "shock", "beacon": "nervous", "end": "nervous shock"},
	{"start": "think", "beacon": "think", "end": "smug think"},
	{"start": "think", "beacon": "think", "end": "nervous cry"},
	{"start": "smug", "beacon": "shock", "end": "angry cry calm"},
	{"start": "laugh", "beacon": "laugh", "end": "shock smug calm"},
]

## A hero's own words for a line, where the feeling is not the same as anybody else's.
const OWN: Dictionary = {
	"N04_START_1_KNIGHT": "nervous",
	"N05_BEACON_1_KEEPER": "nervous", "N05_BEACON_2_KEEPER": "calm",
	"N08_START_1_SAGE": "nervous", "N11_START_1_DANCER": "nervous",
	"N13_START_1_ECLIPSE": "nervous", "N13_GUARDIAN_1_ECLIPSE": "cry",
	"N17_START_1_DANCER": "calm", "N26_END_1_SAGE": "shock",
}

## The same for the tales nobody wrote by hand, by the night of the tale.
const PIECED: Array[Dictionary] = [
	{"start": "shock", "beacon": "think", "end": "nervous smug"},
	{"start": "think", "beacon": "shock", "end": "nervous think"},
	{"start": "think", "beacon": "nervous", "end": "nervous calm"},
	{"start": "shock", "beacon": "calm", "end": "nervous laugh"},
	{"start": "calm", "beacon": "smug", "end": "cry laugh"},
]
## How each reason for taking something is given, in the order of `TALE_REASON_n`.
const REASONS: Array[String] = ["nervous", "cry", "cry", "smug", "shock", "cry", "laugh", "think"]


## The face for the `line`-th line of a written night, counted from one.
static func of_line(night: int, slot: String, line: int, key: String = "") -> String:
	if OWN.has(key):
		return str(OWN[key])
	return "" if night < 1 or night > NIGHTS.size() else _word(NIGHTS[night - 1], slot, line)


static func of_piece(part: int, slot: String, line: int) -> String:
	return _word(PIECED[clampi(part, 1, PIECED.size()) - 1], slot, line)


static func _word(row: Dictionary, slot: String, line: int) -> String:
	var words: PackedStringArray = str(row.get(slot, "")).split(" ", false)
	return words[line - 1] if line >= 1 and line <= words.size() else ""
