class_name HostilePace
extends RefCounted

## How fast the night moves, apart from the player. 1 is normal.
##
## A moonstep slows what is hunting you and not you. `Engine.time_scale` would slow
## both, so spirits, their bullets and the marks on the floor multiply their own
## `delta` by this instead. The arena owns it and always puts it back.

static var value: float = 1.0
