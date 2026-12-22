class_name RoomKind
extends Resource

## Settings for one room. One `.tres` file is one map.
##
## Same idea as `SpiritKind` — **one scene, many settings.**
## Growing the map set needs neither code nor scenes.
##
## There is a reason the room background is not a whole scene file. The title
## forest (`night_forest.tscn`) is 1,294 nodes and 295KB. Do a map set that way
## and the repo gains 30,000 lines, and moving one tree means editing those
## lines. **Bake from a seed.** The same seed always yields the same room.

## Raid formation used on this terrain.
##
## Combat reads only this value to pick terrain rules. It never compares room
## resource paths or display names, so renaming cannot quietly swap the fight
## onto a different rule.
enum Encounter {
	ENCIRCLE,  ## Forest — surround, but leave a gap to flee
	CROSSFIRE, ## Field — crossfire from both sides
	CARAVAN,   ## Camp — ember carriers and escorts arrive together
	SQUALL,    ## Frost Pass — a wall of spirits with a gap in it
	TIDE,      ## Mirewood Marsh — three pods rise round you with wide gaps between
	VIGIL,     ## Moonlit Ruins — a group ahead, then a second one from behind
}

@export var display_name: String = "Forest"

@export var encounter: Encounter = Encounter.ENCIRCLE

## The painted pieces and grounds of this place.
@export var kit: RoomKit = null

## Tint over the whole room. It must differ per map so "we arrived somewhere else" reads.
@export var tint: Color = Color(0.315, 0.35, 0.57, 1)

## Floor color. Multiplied with the tint.
@export var floor_tint: Color = Color(1, 1, 1, 1)

## How many solid pieces stand on the map, landmarks included.
@export_range(0, 40, 1) var obstacle_count: int = 26
## Landmarks beside the clearings, one per clearing at most.
@export_range(0, 4, 1) var landmark_count: int = 2
## How often a solid piece is a tree and not a rock, a crate or a well.
@export_range(0.0, 1.0, 0.05) var tree_share: float = 0.6

## Radius of the open ground in the middle that is paved like the road. Clearings get
## about three quarters of it.
@export_range(0.0, 120.0, 1.0) var plaza: float = 64.0
## How fast the water moves. Ice barely does.
@export_range(0.0, 2.0, 0.05) var water_flow: float = 1.0
@export var foam_color: Color = Color(0.72, 0.95, 0.96, 1)

## Trees in the ring round the map. Empty: every tree of the kit.
@export var border_pieces: PackedStringArray = PackedStringArray()
@export_range(30.0, 160.0, 1.0) var border_step: float = 66.0
## What grows along the water. Empty: every plant and stone.
@export var shore_pieces: PackedStringArray = PackedStringArray()
## Tries per piece of shore. Zero leaves it bare.
@export_range(0, 6, 1) var shore_density: int = 2
## Flat pieces beside the road and beside a landmark. Empty: every flat piece.
@export var road_flats: PackedStringArray = PackedStringArray()
@export var home_flats: PackedStringArray = PackedStringArray()
## World pixels between two lamps along the roads.
@export_range(120.0, 800.0, 5.0) var lamp_spacing: float = 250.0
## How often litter (barrels, pots) and not a plant lies at the foot of a solid piece.
@export_range(0.0, 1.0, 0.05) var litter_share: float = 0.0
## Drifts of flowers and grass on the open ground.
@export_range(0, 120, 1) var drift_count: int = 40

## Light that a lamp throws on the ground.
##
## Additive, so the colour is light added to the floor and not a tint over it.
## Keep it dim: a pool bright enough to wash out a spirit standing in it trades
## atmosphere for a dodge the player cannot read.
@export var light_color: Color = Color(0.5, 0.3, 0.12, 1)

## Soft colour patches over the floor tile, and the colours they are picked from.
## Alpha is the strength: keep it faint, they should tint the ground and not paint it.
@export_range(0, 120, 1) var tone_count: int = 0
@export var tone_colors: PackedColorArray = PackedColorArray()

## Patches of moonlight that filter through the canopy. Additive, and they breathe.
@export_range(0, 60, 1) var dapple_count: int = 0
@export var dapple_color: Color = Color(0.16, 0.3, 0.52, 0.22)

## The air: mist, shafts of light and floating motes. See `RoomAtmosphere`.
##
## Colours carry their own opacity. Keep them faint: a dodge game has to keep
## reading its enemies through all of this.
@export var mist_color: Color = Color(0.62, 0.74, 1.0, 0.2)
@export_range(0, 16, 1) var beam_count: int = 0
@export var beam_color: Color = Color(0.72, 0.83, 1.0, 0.09)
## Motes alive around the camera at once. The system follows the view, so this is the
## number a player sees, not the number on the map.
@export_range(0, 200, 1) var mote_count: int = 0
@export var mote_color: Color = Color(0.62, 0.9, 1.0, 1.0)
