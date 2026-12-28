class_name Finisher
extends RefCounted

## The gauge of a hero's finisher.
##
## Fighting forges what circles the hero, one piece after another. From the sixth on the player may
## throw all of it at the night at once (`BladeStorm`), or go on gathering: up to twelve circle, and
## the more there are the harder the blow. What goes round is not a decoration but a blow that is
## being saved up. On the way there single pieces go out at whoever comes near (`MoonRing.Dart`), and
## each of those is one less. Once all are thrown it starts again from nothing.

const PIECES: int = 12
## With this many it can be thrown.
const READY: int = 6
## What fills it, in kills.
const KILL: float = 1.0
const ELITE: float = 3.0
const GRAZE: float = 0.4
## Taking a guardian all the way down is worth this much.
const GUARDIAN: float = 80.0
## A full gauge on the first night, and at most: the packs grow, so the gauge does too.
const FULL_FIRST: float = 32.0
const FULL_MORE: float = 6.0
const FULL_MOST: float = 80.0

var filled: float = 0.0
## How many have gone off tonight, for the play bot and the tests.
var spent: int = 0
## How many single pieces have gone out.
var sent: int = 0


static func full_at(cycle: int) -> float:
	return minf(FULL_FIRST + FULL_MORE * float(maxi(cycle, 1) - 1), FULL_MOST)


## Returns whether another piece has been forged by it.
func gain(worth: float, cycle: int) -> bool:
	var before: int = pieces()
	filled = minf(filled + maxf(worth, 0.0) / full_at(cycle), 1.0)
	return pieces() > before


func pieces() -> int:
	return int(floor(filled * float(PIECES) + 0.001))


func is_ready() -> bool:
	return pieces() >= READY


func is_full() -> bool:
	return filled >= 0.999


## How far the piece after the finished ones has come.
func part() -> float:
	return 0.0 if is_full() else fposmod(filled * float(PIECES), 1.0)


## One piece has left the circle by itself.
func send_one() -> void:
	filled = maxf(filled - 1.0 / float(PIECES), 0.0)
	sent += 1


## It found nobody and is back.
func take_back() -> void:
	filled = minf(filled + 1.0 / float(PIECES), 1.0)
	sent -= 1


func spend() -> void:
	filled = 0.0
	spent += 1
