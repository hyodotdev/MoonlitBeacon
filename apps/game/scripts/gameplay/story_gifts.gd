class_name StoryGifts
extends RefCounted

## What the lantern learns. Each finished act of the story leaves one small thing with every run after it.
##
## They ride on the same graces the shrine sells (`Boon.Grace`), so there is no second set of rules, and
## each is about one shrine rank: enough to notice, never enough to skip a night. The first act gives the
## notebook and the tenth opens the Forgotten Road, so those two have no number here.

const DEW_LUCK: float = 0.10       ## act 2
const WALK_SPEED: float = 3.0      ## act 3
const DAMAGE: float = 0.05         ## act 4
const MOONFIRE_SECONDS: float = 1.0   ## act 5
const HIDE_SECONDS: float = 0.1    ## act 6, longer unhittable after a hit
const RELICS: int = 1              ## act 7
const HEARTS: int = 1              ## act 8
const GEUMEUM_ACT: int = 9         ## stands in for you once a run
## Falling this often on one night brings Lumi with a spare heart until that night is over.
const HELP_AFTER_FALLS: int = 3


static func acts_done() -> int:
	return mini(Chronicle.nights_done(), StoryNights.MAIN_NIGHTS) / StoryNights.NIGHTS_PER_ACT


static func has(act: int) -> bool:
	return acts_done() >= act


## Added on top of what the shrine gives.
static func grace(kind: Boon.Grace) -> float:
	match kind:
		Boon.Grace.DEW_LUCK:
			return DEW_LUCK if has(2) else 0.0
		Boon.Grace.START_SPEED:
			return WALK_SPEED if has(3) else 0.0
		Boon.Grace.START_DAMAGE:
			return DAMAGE if has(4) else 0.0
		Boon.Grace.START_RELIC:
			return float(RELICS) if has(7) else 0.0
		Boon.Grace.START_HEALTH:
			return float(HEARTS if has(8) else 0) + (1.0 if lumi_helps() else 0.0)
	return 0.0


static func moonfire_seconds() -> float:
	return MOONFIRE_SECONDS if has(5) else 0.0


static func hide_seconds() -> float:
	return HIDE_SECONDS if has(6) else 0.0


static func lumi_helps() -> bool:
	return Chronicle.falls_tonight() >= HELP_AFTER_FALLS
