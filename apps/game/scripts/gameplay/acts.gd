class_name Acts
extends RefCounted

## The title card of each act: ten acts of three nights, then the Forgotten Road.
##
## Acts used to be laid over the cycles of one run, so a run that ended early never saw the later
## ones and every new run opened the first again. They belong to the **nights of the story** now
## (`StoryNights`), which are saved, so each card is shown once, when its act really begins.
##
## Text lives in the translation table as `ACT_<n>_LABEL / _TITLE / _EPIGRAPH`; the stretch after the
## last act uses `BEYOND` for its number.

const COUNT: int = StoryNights.MAIN_NIGHTS / StoryNights.NIGHTS_PER_ACT
const BEYOND: String = "BEYOND"


## The act that **begins** on this night of the story, or an empty dictionary.
static func starting_at(night: int) -> Dictionary:
	return of_night(night) if StoryNights.opens_act(night) else {}


## The act a night belongs to. Night 0 and below read as the first act.
static func of_night(night: int) -> Dictionary:
	return _named(StoryNights.act_of(night))


static func _named(number: int) -> Dictionary:
	var name: String = str(number) if number <= COUNT else BEYOND
	return {
		"number": number,
		"label": "ACT_%s_LABEL" % name,
		"title": "ACT_%s_TITLE" % name,
		"epigraph": "ACT_%s_EPIGRAPH" % name,
	}


## The two cards that are not acts: the homecoming that is too good to be true, and the real end.
static func story_card(id: String) -> Dictionary:
	var name: String = id.trim_prefix("card_").to_upper()
	return {
		"label": "STORY_CARD_%s_LABEL" % name,
		"title": "STORY_CARD_%s_TITLE" % name,
		"epigraph": "STORY_CARD_%s_EPIGRAPH" % name,
	}
