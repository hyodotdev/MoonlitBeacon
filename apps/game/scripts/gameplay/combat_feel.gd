class_name CombatFeel
extends RefCounted

## What the player asked combat to feel like, where combat code can read it. `Settings` owns and
## saves these; it copies them here whenever one changes, so a spirit or a pooled effect needs no
## autoload to know.

## Shake, stops and slow breaths. Off also when calm motion is asked for.
static var effects: bool = true
static var numbers: bool = true
static var vibration: bool = true
