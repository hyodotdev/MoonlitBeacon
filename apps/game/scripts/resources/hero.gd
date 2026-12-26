class_name Hero
extends Resource

## One character to pick.
##
## **Each run starts differently.** Relics are random, so runs converge; a
## character is different from the first second. Which weapon you hold going
## in sets the run's direction.
##
## Same pattern as `SpiritKind`, `Relic`, and `Boon` — one `.tres` is one
## character, and adding one does not grow the code. This repo uses that shape
## for the fourth time.
##
## Power is **kept close in total.** If one is clearly stronger the rest become
## decoration and picking stops being fun. What differs is not strength, it is
## **texture.**

## Ranged-attack motion and hit VFX. Damage, shot count, and hit radius are
## not changed by this. A paid hero's price gap should be felt only as richer
## shape and afterglow; if a higher price means higher DPS, character pick
## becomes a payment.
##
## These six are the ranged slot's grammar only: the primary weapon for
## Sage, Keeper, and Knight, and the backup shot for Warden, Dancer, and
## Eclipse. Their melee primaries — sword, twin blades, orbiting scythe —
## live in `HeroWeapons`, not here.
enum AttackProfile {
	WARDEN,  ## A blue round moon wheel turns wide and rewinds.
	DANCER,  ## Twin periwinkle arcs coil into each other as they go.
	KEEPER,  ## A green-gold lantern core travels heavy and leaves a hit ripple.
	KNIGHT,  ## Silver-white crescent fans and star shards.
	ECLIPSE, ## Red-black eclipse ring and embers.
	SAGE,    ## Teal-gold constellation chains and a nebula burst.
}

## Stable lowercase id matching the resource file name (`warden`, `dancer`,
## ...). Keys the attack rig bake and per-hero seats.
@export var id: String = "warden"

@export var display_name: String = "Name"

## One-line intro. Say what is different **in numbers.**
@export var description: String = ""

## Shard cost to unlock. 0 means available from the start.
##
## Unlocking a character with shards is a different kind of goal from a boon.
## A boon nudges a number; a character **changes the whole run**, which is a
## reason to save for a long time.
@export var unlock_cost: int = 0

## Starting heart cells.
@export var health: int = 5
## Walk-speed multiplier.
@export var speed_scale: float = 1.0
## Starting damage multiplier. Applies to melee and ranged.
@export var damage_scale: float = 1.0
## Dash-cooldown multiplier. Lower means more often.
@export var dash_scale: float = 1.0

## Relics held when the run opens. `.tres` paths.
##
## This is what splits characters the most. Same map, same spirits, but starting
## with orbiting orbs versus a spreading ripple is a different game.
@export var opening: Array[String] = []

@export var accent: Color = Color(0.86, 0.92, 1, 1)

@export_group("Combat Profile")
@export var attack_profile: AttackProfile = AttackProfile.WARDEN
## 0–5 follows price order but only changes decoration density. Projectile
## regression tests lock the contract that combat math never reads this.
@export_range(0, 5, 1) var vfx_tier: int = 0
@export var projectile_primary: Color = Color(0.42, 0.72, 1.0, 1.0)
@export var projectile_secondary: Color = Color(0.88, 0.96, 1.0, 1.0)

## The hero itself is a 3D figure (`assets/custom/models/heroes/`, by `id`). Here is only the one picture that
## stands in for it where a figure would be too small: shrine and shop cards, the voice.
## It is cut from the calm face of the story (`tools/pack_faces.py`).
@export_group("Visuals")
@export var portrait: Texture2D = null
