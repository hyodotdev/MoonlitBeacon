class_name StageSpace
## Where the flat rules and the 3D view meet.
##
## The fight is worked out on a flat map in pixels. The camera of the 3D view looks down at
## `PITCH` without perspective, and the ground is stretched by exactly what that angle takes
## away. So a point of the map and its point on the 3D ground land on the same screen pixel, and
## rings, numbers and bullets drawn flat stay where they belong.

const PITCH: float = deg_to_rad(44.0)
## Map pixels in one unit of the 3D world. A hero is a little under two units tall.
const PIXELS: float = 28.125
const CAMERA_DISTANCE: float = 40.0


## A point of the map, `up` map pixels above the ground as seen on the screen.
static func place(at: Vector2, up: float = 0.0) -> Vector3:
	return Vector3(at.x / PIXELS, rise(up), at.y / (PIXELS * sin(PITCH)))


## The other way round: the point of the map that a point of the 3D world covers on the screen.
static func seen(at: Vector3) -> Vector2:
	return Vector2(at.x * PIXELS, (at.z * sin(PITCH) - at.y * cos(PITCH)) * PIXELS)


## How high a thing must stand to look `pixels` higher.
static func rise(pixels: float) -> float:
	return pixels / (PIXELS * cos(PITCH))


## The turn that makes a model, which looks along +z, look along `direction` on the screen.
static func turn(direction: Vector2) -> float:
	return atan2(direction.x, direction.y / sin(PITCH))
