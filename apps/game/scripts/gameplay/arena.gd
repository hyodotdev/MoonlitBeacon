extends Node2D

## Moonlit Beacon arena.
##
## Three beacons → guardian → the next cycle is one loop. Closing a cycle also
## advances terrain and time of day. Long fights stay on one loop without the screen freezing into a single still.

## The chapter card shown when an act begins. Built on demand (see
## `_play_story_card`), so it costs no nodes between acts.

## Time to brighten. Kept longer than the catch time (`Beacon.IGNITE_SECONDS`, 0.45s) so
## the beacon flames first and the forest brightens after.
const BRIGHTEN_SECONDS: float = 1.1

## How long the hit flash lasts.
const HIT_FLASH_SECONDS: float = 0.42

## Zoom the world alone by 4/3. HUD and touch stay on the CanvasLayer's 808×360 coords;
## on a Pixel 10 one internal pixel becomes exactly 4 screen px instead of 3.
## Characters, enemies, projectiles, and terrain scale together so hitboxes and art keep the same relative size.
const WORLD_CAMERA_ZOOM: float = Room.WORLD_CAMERA_ZOOM

## Health.
##
## Through Lesson 17 this was 3. Once spirits could be cut, diving in became the play,
## but three hearts meant one bad dive ended the run, so players stopped trying.
## Raised to 5 together with the heal pickup (moon dew).
const MAX_HEALTH: int = 5
## Hero, permanent grace, and in-run relics all stop here. When hearts near two rows,
## one hit stops mattering and the time to the result screen gets too long.
const MAX_HEALTH_LIMIT: int = 8
## After a guardian falls, do not wipe combat damage — heal only one heart.
const CYCLE_HEAL: int = 1

## After a hit, stay immune for this long.
##
## Each spirit has its own cooldown (`Spirit.HIT_COOLDOWN`), and up to three can stick at once.
## Without i-frames, three overlapping contacts **drain three hearts in one frame.**
const HIT_INVULNERABLE: float = 0.8
## Bullets this near a hero who has been hit go out.
const HIT_CLEARS: float = 100.0

## Spirit spawn points. They ring the inside of the large map's rim.
## They walk in from off-screen, so "coming out of the dark" is literal.
const SPAWN_POINTS: Array[Vector2] = [
	Vector2(160, 160), Vector2(950, 130), Vector2(1740, 160),
	Vector2(130, 590), Vector2(1770, 590),
	Vector2(160, 1020), Vector2(950, 1050), Vector2(1740, 1020),
]

## How often a pack is released. **It never ends.**
##
## Over 80 seconds it tightens from 2.4s to 1.0s, then keeps edging faster until
## it floors at 0.34s. The longer you last, the fuller the forest gets with spirits — that is this
## game's pressure. 6.0s·2min → 4.6s·100s → pulled twice so far. The last
## feedback was "still no rhythm; mobs arrive one or two at a time," and shortening only
## the interval just makes one spirit arrive a bit more often, so `_spawn_burst()` below also
## adds **pack units.**
const SPAWN_INTERVAL_START: float = 2.4
const SPAWN_INTERVAL_END: float = 1.0

## Never keep more than this alive at once. The map is 1900×1180, so twenty-four is not dense.
## The 4/3 camera's visible world (~606×270) shows only some of them — the rest are
## still approaching from the dark.
## As cycles rise, `spirit_cap()` grows past this value.
const MAX_SPIRITS: int = 24

## Gap between raids, and how many to call at once.
##
## 32s is just before "again?" shows up. At 20s raids became the baseline and the
## contrast vanished; at 50s they arrived only after you had forgotten them.
const RAID_EVERY: float = 32.0
const RAID_BASE: int = 7
## Raid formation baseline distance. The 4/3 camera's world radius is ~303px wide · 135px tall, so
## vertical packs enter from the rim and horizontal lines can already be on screen. Prefer ambush,
## crossfire, and escort entry shapes over a pure off-screen spawn.
const RAID_RING: float = 210.0
## Quiet after a raid.
const RAID_LULL: float = 4.5
## Ruins: seconds between the first group of a vigil and the one behind you.
const VIGIL_SECOND_BEAT: float = 3.2
## Spawning a whole raid pack in one frame stacks every spirit's SpriteFrames build.
## Stagger them at a short step (about two visible at a time) to avoid mobile hitching.
const RAID_SPAWN_STEP: float = 0.08

## New kinds unlock with time survived.
##
## Unlock everything at once and players see it all in 30s and get bored. **New faces as you last**
## is why they keep going. Earlier kinds still spawn; later ones mix in.
##
## Each entry is [unlock time (seconds), resource path].
## When the spawn ramp was pulled to 80s, this table moved with it (~×0.8). The gap between
## new faces *is* the rhythm — raise density alone and open kinds late, and the run is only
## the same spirit flooding in.
const SPIRIT_UNLOCKS: Array = [
	[0.0,   "res://resources/wisp.tres"],      # Wandering spirit — chases, and lets fall a slow ring now and then
	[16.0,  "res://resources/drifter.tres"],   # Hooded moon sprite — chases
	[26.0,  "res://resources/weaver.tres"],    # Orbiting soul — circles you, throwing as it goes
	[60.0,  "res://resources/caster.tres"],    # Moonlight caster — keeps distance and throws a fan
	[62.0,  "res://resources/ember.tres"],     # Flame imp — almost as fast as a walking hero
	[86.0,  "res://resources/stalker.tres"],   # Night stalker — locks on and lunges
	[144.0, "res://resources/swarm.tres"],     # Bat — weak and very fast
]

const MISSILE_CORE_TEXTURE_PATH: String = \
	"res://assets/custom/items/pickups/power_gem.png"
const MISSILE_CORE_TEXTURE: Texture2D = preload(
	"res://assets/custom/items/pickups/power_gem.png")

## Sandbox handshake used only when a store device capture explicitly asks the debug APK.
## Release builds have no debug tools, and the paths below also refuse under OS.is_debug_build(),
## so normal play banners and save data are untouched.
const DEBUG_MISSILE_CAPTURE_REQUEST_PATH: String = \
	"user://store_capture_missile_core.request"
const DEBUG_MISSILE_CAPTURE_STATE_PATH: String = \
	"user://store_capture_state.json"
const DEBUG_MISSILE_CAPTURE_TEMP_PATH: String = \
	"user://store_capture_state.tmp"
const TEST_HERO_REQUEST: Script = preload("res://scripts/dev/test_hero_request.gd")
const STORE_CAPTURE_PROBE: Script = preload(
	"res://scripts/dev/store_capture_probe.gd")

## Real runtime groups counted as loot in the hero-direction matrix. Pending spawn counts are proven
## in a separate field so a one-frame gap around queue_free is not mistaken for clean.
const HERO_DIRECTION_PICKUP_GROUPS: Array[StringName] = [
	&"moon_embers", &"power_orbs", &"missile_cores", &"moon_dews",
]


## Moon arrow — the second weapon.
##
## Slash alone makes the screen dull. Survivor fun comes from **several weapons firing on their own
## and visibly getting stronger.** Start with it equipped and grow it through relics.
const ARROW_COOLDOWN: float = 1.15
## Arrow reach. Much farther than slash (34) — you can chip before they close in.
const ARROW_RANGE: float = 240.0
## The debug late-game preset must rebuild the same worst-case load every run so before/after numbers
## compare. Order: max meteor fire · 8-shot volley plus ring · ripple · full-moon slash together.
## Not used by the live card-offer rules.
const TEST_STRESS_RELICS: Array[String] = [
	"res://resources/relics/twin_arrow.tres",
	"res://resources/relics/quick_arrow.tres",
	"res://resources/relics/pierce_arrow.tres",
	"res://resources/relics/quick_arrow.tres",
	"res://resources/relics/quick_arrow.tres",
	"res://resources/relics/quick_arrow.tres",
	"res://resources/relics/twin_arrow.tres",
	"res://resources/relics/twin_arrow.tres",
	"res://resources/relics/twin_arrow.tres",
	"res://resources/relics/twin_arrow.tres",
	"res://resources/relics/heavy_arrow.tres",
	"res://resources/relics/moon_ring.tres",
	"res://resources/relics/moon_ripple.tres",
	"res://resources/relics/moon_ring.tres",
	"res://resources/relics/moon_ripple.tres",
	"res://resources/relics/wide_arc.tres",
	"res://resources/relics/long_blade.tres",
	"res://resources/relics/swift_hand.tres",
	"res://resources/relics/shadow_veil.tres",
]
## Auto weapons do not replace the choice to step in and slash.
##
## Blade, moon wheel, ring, and ripple once all started at damage 10, so two early cards
## melted spirits before the player touched them. Auto attacks open a path; the blade finishes.
const ARROW_BASE_HIT: int = 5
const AUX_BASE_HIT: int = 5
## What circles a hero without the relic for it is lighter.
const FORGED_SHARE: float = 0.6
## A saved piece that somebody runs into, in the measure of a skill: enough for a spirit of the first nights.
const BUMP_DAMAGE: float = 12.0
## Whoever stands this near to the one that ran into it is thrown back too.
const BUMP_REACH: float = 40.0

## Every place a run can visit. The table lives in `Expedition`; the index is the terrain id.
##
## Small props are passable; unique structures actually block. Every terrain shares
## `Room.PLAY` and reserves entrances/spawns, so combat coords stay safe when the room changes.
const WORLD_STEPS: Array[Dictionary] = Expedition.TERRAINS
## Real frame sources allowed for the field guardian in store shot 04. Reading the expected sheet back
## from the current `kind` misses the case where a wrong sheet is stuck on both kind and Sprite.
##
## Keep both the base and storm variants. The capture setup is cycle 3, so the evolved storm form
## is what actually appears; what we block is a guardian from **another world** landing in the field
## cut — not the stronger form of the same field guardian.
## Field-guardian bodies allowed for shot 04. Two variants for the same reason as the model list.
const FIELD_GUARDIAN_CAPTURE_KINDS: Array[String] = [
	"res://resources/guardian_field.tres",
	"res://resources/guardian_field_storm.tres",
]
const FIELD_GUARDIAN_CAPTURE_MODELS: Array[String] = ["field", "field_storm"]
## `SpiritKind.duplicate()` does not keep the original `resource_path`. Pin the source path used for
## summon onto the guardian node itself so capture neither treats an empty path as a real field
## guardian nor fails a valid boss proof.
const GUARDIAN_NEAREST: float = 420.0
## A guardian that can be seen is shot at: from its body to the edge of the picture is about this far.
## Each weapon keeps its own reach for everything else, and a spray still loses most of itself on the way.
const GUARDIAN_SIGHT: float = 320.0
## A living spirit within this distance is company. It is a little more than the way to the side
## edge of the picture, so a pack that is just walking in counts.
const COMPANY_REACH: float = 440.0
const GUARDIAN_KIND_SOURCE_PATH_META: StringName = \
	&"moonlit_guardian_kind_source_path"
## Do not accept a guardian with only a 1px edge on screen as a "visible boss" for an ad shot.
## Frame animation keeps the same size, so requiring 12px on one edge and 35% of total area at once
## still leaves normal placements plenty of room while the body stays readable.
const GUARDIAN_CAPTURE_MIN_VISIBLE_EDGE: float = 12.0
const GUARDIAN_CAPTURE_MIN_VISIBLE_FRACTION: float = 0.35
## Shot 04's guardian must not merely clip the screen edge. Keep the full live frame inside the
## central 56% × 64% zone and separate it from the player so the silhouette reads.
const GUARDIAN_CAPTURE_FOCUS_POSITION: Vector2 = Vector2(0.22, 0.24)
const GUARDIAN_CAPTURE_FOCUS_SIZE: Vector2 = Vector2(0.56, 0.64)
const GUARDIAN_CAPTURE_TARGET_LEFT_X: float = 0.38
const GUARDIAN_CAPTURE_TARGET_RIGHT_X: float = 0.62
const GUARDIAN_CAPTURE_TARGET_Y: float = 0.82
const GUARDIAN_CAPTURE_MIN_PLAYER_SEPARATION: float = 72.0
## Normal spirits use a 24px frame. If any axis is under 2px or the intersection area is under
## 16px², it is only a 1px rim line or a tiny scale — not an enemy that reads in an ad.
const ENEMY_CAPTURE_MIN_VISIBLE_EDGE: float = 2.0
const ENEMY_CAPTURE_MIN_VISIBLE_AREA: float = 16.0

## The stretch after lighting one beacon when you run for the next terrain.
##
## If terrain only changes after the boss, you sit in one room until the first boss and barely feel
## that three maps exist. The first two beacons open a far-rim gate; you must break through the chase
## to that gate to move to the next terrain.
const ZONE_FADE_SECONDS: float = 0.38
const ESCAPE_WAVE_INTERVAL: float = 3.0
const ESCAPE_WAVE_COUNT: int = 3
const ESCAPE_WAVE_MAX: int = 3
const GATE_EDGE_INSET: float = 34.0
## Where the memory motif stands relative to its beacon, one offset per
## terrain in `Expedition.TERRAINS` order. Beside the clearing, never under the
## beacon's feet and never out in a movement corridor.
const MOTIF_OFFSETS: Array[Vector2] = [
	Vector2(58, 30), Vector2(-58, 30), Vector2(58, -34),
	Vector2(-58, -34), Vector2(40, 52), Vector2(-40, -52),
]
## Real collision radius used to push permanent/recoverable loot clear of new structures on terrain change.
const POWER_ORB_TERRAIN_RADIUS: float = 12.0
const MISSILE_CORE_TERRAIN_RADIUS: float = 10.0

## Four times of day as beacons push the night back.
##
## Do not use a global `CanvasModulate`. It would tint the player, spirits, and beacon flames too,
## and combat readability drops. Tint only the background container so characters and projectiles stay
## sharp, and both night and day show inside the first cycle.
const TIME_STEPS: Array[Dictionary] = [
	{"name": "TIME_NIGHT", "tone": Color(0.90, 0.93, 1.04, 1)},
	{"name": "TIME_BLUE_DAWN", "tone": Color(0.99, 0.98, 1.06, 1)},
	{"name": "TIME_SUNRISE", "tone": Color(1.14, 1.02, 0.94, 1)},
	{"name": "TIME_DAY", "tone": Color(1.18, 1.15, 1.08, 1)},
]

## Chance moon dew drops when a spirit scatters.
##
## Baseline tuned through late game where kill counts climb hard. Live dew caps at three and
## despawns after 18s, so the whole map does not become a heal warehouse.
const DEW_CHANCE: float = 0.08
## When one heart is left. Only rises near death.
const DEW_CHANCE_LOW: float = 0.20
const DEW_LIMIT: int = 3
## Even when late-game kill rate climbs, heal throughput must not scale forever with kills.
## Elite rescue dew alone skips this limit.
const DEW_DROP_COOLDOWN: float = 12.0
## Score given instead when health is full so dew is not dropped.
const DEW_FULL_HEALTH_SCORE: int = 150
## The tune of each place, in the order of `RoomKind.Encounter`, and the one of the road between
## them. Baked by `tools/build_combat_audio.py`.
const PLACE_THEMES: Array[AudioStream] = [
	preload("res://assets/custom/audio/music/arena_forest.wav"),
	preload("res://assets/custom/audio/music/arena_field.wav"),
	preload("res://assets/custom/audio/music/arena_camp.wav"),
	preload("res://assets/custom/audio/music/arena_frost.wav"),
	preload("res://assets/custom/audio/music/arena_marsh.wav"),
	preload("res://assets/custom/audio/music/arena_ruins.wav"),
]
const ROAD_THEME: AudioStream = preload("res://assets/custom/audio/music/arena_road.wav")

const VOICE_PANEL: Script = preload("res://scripts/ui/voice_panel.gd")

## BGM tempo. The loop is already cut driving, so the base rate stays near 1.0.
## Pitch still rises a little each cycle so late-game squeeze is heard as well as seen.
const BGM_PITCH_BASE: float = 1.0
const BGM_PITCH_PER_CYCLE: float = 0.03
const BGM_PITCH_MAX: float = 1.18
## Guardian fights push harder than the road. Their tunes are already in the fastest metres
## (hwimori, a running eotmori), so the pitch only leans in.
const GUARDIAN_PITCH_BONUS: float = 0.04
const GUARDIAN_THEMES: Array[AudioStream] = [
	preload("res://assets/custom/audio/music/guardian_assault.wav"),
	preload("res://assets/custom/audio/music/guardian_hunt.wav"),
	preload("res://assets/custom/audio/music/guardian_storm.wav"),
]
## A tune goes round twice before the next one: once to be heard, once to be known.
const MUSIC_ROUNDS: int = 2
const BGM_DB: float = -11.0
## Behind the result, so that the last bars are heard.
const BGM_AWAY_DB: float = -30.0
## A looped track wraps its playback position by its whole length (25 s and more); only
## a drop this deep counts as a round, so clock jitter can never cut a phrase.
const BGM_WRAP_MARGIN: float = 2.0

## Original combat cues, baked by `tools/build_combat_audio.py`.
const SFX_SWORD: AudioStream = preload("res://assets/custom/audio/sfx/weapon_sword.wav")
const SFX_TWIN: AudioStream = preload("res://assets/custom/audio/sfx/weapon_twin.wav")
const SFX_RIFLE: AudioStream = preload("res://assets/custom/audio/sfx/weapon_rifle.wav")
const SFX_SHOTGUN: AudioStream = preload("res://assets/custom/audio/sfx/weapon_shotgun.wav")
const SFX_CANNON: AudioStream = preload("res://assets/custom/audio/sfx/weapon_cannon.wav")
const SFX_SCYTHE: AudioStream = preload("res://assets/custom/audio/sfx/weapon_scythe.wav")
const SFX_IMPACT: AudioStream = preload("res://assets/custom/audio/sfx/impact_hit.wav")
const SFX_KILL: AudioStream = preload("res://assets/custom/audio/sfx/kill_pop.wav")
const SFX_LEVEL: AudioStream = preload("res://assets/custom/audio/sfx/level_up.wav")
const SFX_CORE: AudioStream = preload("res://assets/custom/audio/sfx/core_pickup.wav")
const SFX_OVERCHARGE: AudioStream = preload("res://assets/custom/audio/sfx/overcharge_win.wav")
const SFX_HURT: AudioStream = preload("res://assets/custom/audio/sfx/hero_hurt.wav")
const SFX_DASH: AudioStream = preload("res://assets/custom/audio/sfx/hero_dash.wav")
const SFX_MOONSTEP: AudioStream = preload("res://assets/custom/audio/sfx/moonstep.wav")
const SFX_HEAL: AudioStream = preload("res://assets/custom/audio/sfx/hero_heal.wav")
const SFX_BREATH: AudioStream = preload("res://assets/custom/audio/sfx/guardian_breath.wav")
const SFX_SLAM: AudioStream = preload("res://assets/custom/audio/sfx/guardian_slam.wav")
const SFX_DOWN: AudioStream = preload("res://assets/custom/audio/sfx/guardian_down.wav")
const SFX_CHEST: AudioStream = preload("res://assets/custom/audio/sfx/chest_open.wav")
const SFX_SQUEAK: AudioStream = preload("res://assets/custom/audio/sfx/rabbit_squeak.wav")
const SFX_GATE: AudioStream = preload("res://assets/custom/audio/sfx/gate_open.wav")
const SFX_GRAZE: AudioStream = preload("res://assets/custom/audio/sfx/graze.wav")
const SFX_CUT: AudioStream = preload("res://assets/custom/audio/sfx/bullet_cut.wav")
const SFX_LOB: AudioStream = preload("res://assets/custom/audio/sfx/lob_whistle.wav")
const SFX_READY: AudioStream = preload("res://assets/custom/audio/sfx/finisher_ready.wav")
const SFX_FINISHER: AudioStream = preload("res://assets/custom/audio/sfx/finisher.wav")
const SFX_CONFIRM: AudioStream = preload("res://assets/custom/audio/sfx/ui_confirm.wav")
const SFX_WON: AudioStream = preload("res://assets/custom/audio/sfx/night_won.wav")
const SFX_LOST: AudioStream = preload("res://assets/custom/audio/sfx/night_lost.wav")

## Projectiles call `combat_impact` on this group. No audio nodes on shots.
const COMBAT_SFX_GROUP: StringName = &"moonlit_combat_sfx"
const WEAPON_SFX_GAP: float = 0.07
const IMPACT_SFX_GAP: float = 0.09
const KILL_SFX_GAP: float = 0.12
const LOB_SFX_GAP: float = 0.5
const LAND_SFX_GAP: float = 0.14
## Semitones above the first kill of a streak.
const KILL_SCALE: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16]
const WEAPON_DB: float = -9.0
const IMPACT_DB: float = -12.0
## Reward-pop resting gain, matching the RewardSfx node. The growth voice shares it.
const REWARD_DB: float = -8.0
## Sidearm attacks speak through the weapon voice at this lower gain.
const SIDEARM_DB: float = -15.0
const DUCK_DB: float = -22.0

## Moon embers enemies leave, and moonfire awakening.
##
## If kills only bump a level number, the field has no loot left on it.
## Every spirit drops one ember; gather ten and every weapon briefly heats up.
## Elites drop a ×4 ember so "kill that big one first" has a reason.
const MOONFIRE_MAX: float = 10.0
const MOONFIRE_SECONDS: float = 6.5
const MOONFIRE_DAMAGE: float = 1.22
const MOONFIRE_HASTE: float = 0.86
const EMBER_CHARGE: float = 1.0
const ELITE_EMBER_CHARGE: float = 4.0
## Cap on live ember nodes. Overflow goes straight into the gauge to save frames.
const EMBER_LIMIT: int = 36
## With more than this many lying about, a new one falls into its neighbour. Late in a run they covered
## the ground, and the bullets were hard to see between them.
const EMBER_CROWD: int = 8
const EMBER_NEIGHBOUR: float = 90.0
## Fill from one beacon. Three fill an empty gauge.
const BEACON_CHARGE: float = MOONFIRE_MAX / 3.0
## Lighting a beacon during awakening extends by this much instead of filling the gauge.
## Kept distinct from a small ember extension so the banner can show the exact value.
const BEACON_MOONFIRE_EXTENSION: float = 0.5

## Beacon defense chosen instead of stable lighting. Long enough to read one dash and two raids,
## without stretching into a guardian fight.
const OVERCHARGE_SECONDS: float = 6.5
const OVERCHARGE_RADIUS: float = 88.0
const OVERCHARGE_ABANDON_RADIUS: float = 148.0
const OVERCHARGE_ABANDON_GRACE: float = 0.8
const OVERCHARGE_DECAY_SCALE: float = 0.5
const OVERCHARGE_WAVE_AT: float = 0.48
const OVERCHARGE_BASE_WAVE: int = 5

## Kill streak (heat).
##
## **Pushing a pack must pay on its own.** Until now kills only fed level, and level rises slowly,
## so kiting and diving felt the same in the hand.
## Dive and get stronger on the spot, or there is no reason to dive.
##
## Landing the next kill inside this window continues the streak. Too short and it cannot hold;
## too long and you are always heated, so it means nothing.
const COMBO_WINDOW: float = 3.2
## A streak pays out in one large burst at these counts, then every `NOVA_EVERY` kills. What
## the burst itself kills does not count toward the next.
const NOVA_AT: Array[int] = [15, 35, 60]
const NOVA_EVERY: int = 40
## A turn for the better: a step through danger, a guardian brought to its knees.
const MOON_MINT: Color = Color(0.6, 1.0, 0.8, 1.0)
const NOVA_RADIUS: float = 118.0
const NOVA_DAMAGE: float = 6.0
## Pieces for the finisher in a small chest, and what is called out over it.
const TREASURE_BLADES: int = 3
const TREASURE_WORDS: Dictionary = {
	Treasures.Inside.HEART: "TREASURE_HEART", Treasures.Inside.FIREWORK: "TREASURE_FIREWORK",
	Treasures.Inside.BLADES: "TREASURE_BLADES", Treasures.Inside.GOLD: "TREASURE_GOLD",
	Treasures.Inside.BURST: "TREASURE_BURST",
}

## A dash is a moonstep when the attack would have landed this soon after it began.
const MOONSTEP_WINDOW: float = 0.16
const MOONSTEP_SLOW_SECONDS: float = 0.6
const MOONSTEP_PACE: float = 0.45
const MOONSTEP_REFUND: float = 0.4
const MOONSTEP_BOOST: float = 1.5
## Long enough to come out on the far side of what was dodged.
const MOONSTEP_GRACE: float = 0.3
## The next dash never comes back before the grace has run out and this much more: at the
## shortest cooldown, one moonstep could otherwise be danced into the next with no gap at all.
const MOONSTEP_REST: float = 0.1

## A new journey opens with the night close by: until this time in the first cycle, spirits
## step out of the dark a short walk away instead of at the far edge of the map.
const OPENING_SECONDS: float = 45.0
const OPENING_NEAR: float = 205.0
const OPENING_FAR: float = 265.0
const SpiritBody := preload("res://scripts/actors/spirit.gd")
## The loot waits until the fallen guardian has gone home, so it is never carried along.
const GUARDIAN_FALL_SECONDS: float = SpiritBody.GUARDIAN_GONE_SECONDS + 0.06
## Kills per tier step.
const COMBO_STEP: int = 5
## Max tier. Unlimited climb breaks late game.
const COMBO_MAX_TIER: int = 4
## Attack interval shortens by this much per tier. Cap is 24%, so even stacked with awakening and
## relics the early attack animation does not vanish entirely.
const COMBO_HASTE: float = 0.06

## Kills until the first gift. In here a gift is still counted as `_level`, as it is in every saved
## journey; the level a player sees is the hero's own and lasts (`Vault.level`).
##
## A card after the first three leaves no room to learn basic slash and a single moon wheel.
## Six kills is about 10–15s — first change comes soon, but the starting weapon's feel lands first.
const LEVEL_FIRST: int = 6
## Each gift makes the next one farther.
##
## 1.20 collapses late game. Level 20 needed 686 cumulative kills; level 40 needed 28,509 —
## at roughly two kills per second, level 40 is **four hours.**
## Growth you cannot reach is growth that does not exist.
##
## So the threshold itself is **capped.** Multiply-only curves, however gentle, are still exponential
## and hit the same wall.
##
## Up to 5.2.0 it went 1.14 a level with a cap of 28, a gift every fourteen seconds, and the player
## said the choosing came too often. Now it is about a fifth fewer.
const LEVEL_GROWTH: float = 1.17
## Ceiling on kills required per level.
const LEVEL_CAP: int = 38

## Where back goes while paused. Since 4.0.0 the production moon gate is
## the main entry; it honors the same open-shrine/store metas as the old
## title, which stays for its own suites and capture boards.
const TITLE_SCENE: String = "res://scenes/menus/production_entry.tscn"
## One-shot flag passed to the title when the result screen picks the shrine.
const OPEN_SHRINE_META: StringName = &"moonlit_open_shrine"
## Flag asking the title to open the real-money shop.
## Shrine (shards) and shop (cash) are different screens — coins sell only in the shop.
const OPEN_STORE_META: StringName = &"moonlit_open_store"

enum ResultAction {
	NONE,
	RESTART,
	SHRINE,
	GO_ON,
}

## The scenes a night puts out. They hang on arena.tscn and are not preloaded here: a script that
## preloads a scene while a worker thread compiles it can lock up for good, because the engine hands
## that scene to a second worker and waits for it, and the second one waits for the compiler.
@export var act_card_scene: PackedScene
@export var ripple_scene: PackedScene
@export var missile_scene: PackedScene
@export var missile_core_scene: PackedScene
@export var ember_scene: PackedScene
@export var spirit_scene: PackedScene
@export var dew_scene: PackedScene
@export var room_scene: PackedScene
@export var moon_gate_scene: PackedScene
@export var arrow_scene: PackedScene

@onready var _rooms_root: Node2D = $Rooms
@onready var _beacons: Array[Node2D] = [$BeaconWest, $BeaconEast, $BeaconNorth]
@onready var _player: Player = $Player
@onready var _camera: Camera2D = $Player/Cam
## Move stick. **Covers the full screen.**
##
## Used to split left/right halves — move left, dash right (Brawl Stars style).
## Survivor standard is one move stick + auto attack; the half-split caused
## **"I pressed the middle and it slid"** confusion. The boundary was screen center with
## no mark at all.
@onready var _stick: Control = $Ui/MoveStick
@onready var _dash_button: Control = $Ui/Dash
@onready var _finisher_button: FinisherButton = $Ui/Finisher
@onready var _spirit: Node2D = $Spirit
@onready var _hit_flash: ColorRect = $Ui/HitFlash
@onready var _gate: Node2D = $MoonGate
@onready var _result: Control = $Ui/Result
@onready var _hud: Control = $Ui/Hud
@onready var _bgm: AudioStreamPlayer = $Bgm
@onready var _pause: Control = $Ui/Pause
@onready var _settings: Control = $Ui/Settings
@onready var _credits: Control = $Ui/Credits
@onready var _relic: Control = $Ui/Relic
@onready var _ladder: Control = $Ui/Ladder
@onready var _dialogue: Control = $Ui/Dialogue
@onready var _run_choice: RunChoicePanel = $Ui/RunChoice
@onready var _event_sfx: AudioStreamPlayer = $EventSfx
@onready var _pickup_sfx: AudioStreamPlayer = $PickupSfx
@onready var _weapon_sfx: AudioStreamPlayer = $WeaponSfx
@onready var _sidearm_sfx: AudioStreamPlayer = $SidearmSfx
@onready var _impact_sfx: AudioStreamPlayer = $ImpactSfx
@onready var _reward_sfx: AudioStreamPlayer = $RewardSfx
@onready var _growth_sfx: AudioStreamPlayer = $GrowthSfx
@onready var _hero_sfx: AudioStreamPlayer = $HeroSfx
@onready var _world_sfx: AudioStreamPlayer = $WorldSfx
@onready var _zone_wipe: ColorRect = $Ui/ZoneWipe
@onready var _zone_wipe_label: Label = $Ui/ZoneWipe/Label

var _lit_count: int = 0
var _brighten: Tween = null
var _flash: Tween = null
var _health: int = MAX_HEALTH
var _over: bool = false
## Debug invulnerability. Only on when chaining several cycles to inspect.
## The only path that sets this is `scripts/dev/arena_tools.gd`, and that vanishes in release.
var _shielded: bool = false
## Values to ask the ladder after the result screen is dismissed.
var _board_score: int = 0
var _board_rank: String = "D"
var _board_cycles: int = 0
## Hero this run started with. Refunds or shrine re-picks apply from the next run.
##
## Re-reading Vault mid-fight after a refund can leave look and opening relics as Keeper while stats and
## ladder name flip to Warden — a half switch. Pin resource and path as a pair so recompute and
## result submission keep the same hero.
var _run_hero: Hero = null
var _run_hero_path: String = ""
## Whose run a saved journey is while that hero is not open on this phone: a new phone hears of a purchase
## later than of the save. The Warden steps in, and the save keeps the name.
var _away_hero_path: String = ""
## Remember the next action chosen on the result screen even while name entry runs.
var _pending_result_action: ResultAction = ResultAction.NONE
var _spawn_timer: float = SPAWN_INTERVAL_START
var _spirits: Array[Node2D] = []
var _guardian: Node2D = null
## How many times this run has met each terrain's guardian (terrain id to count), for its numeral.
var _guardian_meetings: Dictionary = {}
var _guardian_title: String = ""
var _guardian_detail: String = ""
## While a coordinate-free device-capture request is live, lock the real field guardian's framing.
## In release, debug_prepare_store_capture() returns immediately, so combat is untouched.
var _debug_guardian_capture_active: bool = false
## Debug-only quiet board that shoots Pixel 10's 6 heroes × 4 directions in real move poses.
## In release, debug_prepare_store_capture()'s guard cannot be passed.
var _debug_hero_direction_capture_active: bool = false
var _debug_hero_direction_clean_frames: int = 0
var _debug_hero_direction_last_process_frame: int = -1
var _debug_hero_direction_request_signature: String = ""
## Which cycle. Three beacons → guardian → kill it → three beacons again.
##
## **This gives endless survival a goal.** Early redesign lit three beacons, spawned a guardian,
## and after the kill nothing happened — spawns froze forever and you were **alone on an empty map.**
## Cycles keep "where's the next beacon" coming.
## Hero voice lines. Reset each run so the same line is not heard twice.
var _voice: HeroVoice = HeroVoice.new()
## First-sight moments already said this run, by HeroVoice moment key.
## Balloons have no queue, so each kind speaks once and never steals
## the strip again. See notes/plans/world-story-pass.md.
var _seen_spirits: Dictionary = {}
var _seen_guardians: Dictionary = {}
var _guardian_called: bool = false
var _voice_panel: VoicePanel = null

var _cycle: int = 1
## Terrain index inside one cycle. Advances 0→1→2 per beacon.
var _zone_index: int = 0
## Terrain id of each zone of this cycle; `-1` until a fork chooses it. See `_terrain_at()`.
var _route: Array[int] = [-1, -1, -1]
## Real runs from the title offer forks from cycle 2. A test that builds the arena by hand keeps the
## single classic gate unless it turns this on.
var _forks_enabled: bool = false
## The two places an open fork leads to, the direction each gate sits in, and the second gate.
## Omens of the current zone (`Expedition.Omen`) and their combined effect. Empty before Depth 1.
## Built the first time a skill card is taken; a run without skills carries no extra node.
var _skills: PlayerSkills = null
var _omens: Array[int] = []
var _omen_effects: Dictionary = Expedition.omen_effects([])
var _fork_options: Array[int] = []
var _fork_directions: Array[Vector2] = []
var _gate_b: Node2D = null
## The memory motif standing by this zone's beacon, and the terrain ids whose
## discovery line already played this run. The motif is one reused node; the
## set keeps a repeated terrain from spamming its line twice in one run.
var _motif: PlaceMotif = null
## The 3D view of the place and of everyone in it.
var _stage: StageView = null
var _detour: Detour = null
## The small chests that turn up while the night goes on.
var _treasures: Treasures = null
## The firework a hit knocked away and that is gone soonest.
var _dropped_core: Node2D = null
const DROPPED_CORE_TINT: Color = Color(1.0, 0.56, 0.2)
## How long the first night has to stand still for the map to be shown.
const MAP_GUIDE_WAIT: float = 0.8
var _map_guide_wait: float = MAP_GUIDE_WAIT
var _map_guide: MapGuide = null
## Kinds of detour this run has already been told about.
var _detours_met: Dictionary = {}
var _places_seen_run: Dictionary = {}
## Seconds a fresh place discovery owns the voice strip. The fork and guardian
## lines that fire on the same beacon are spoken after this, not instead.
const PLACE_GUARD_SECONDS: float = 3.0
## Real-time clock (msec) until which the discovery owns the strip.
var _place_guard_until_msec: int = 0
## Terrains whose discovery was suppressed by a modal, a transition or capture,
## oldest first. Their chronicle entry is already recorded at restore time; the
## line itself plays when the screen is quiet again.
var _places_pending: Array[int] = []
## A taken voice line waiting out the discovery guard. Last one wins, the way
## the strip itself swaps in place; its chronicle entry (a guardian first meet)
## is already marked, so dropping it loses flavor, never a record.
var _say_deferred_line: String = ""
var _strip_flush_running: bool = false
## Bumped when the run ends so a delayed strip callback never speaks past it.
var _run_generation: int = 0
## On only while running for the gate after the first two beacons.
var _escape_active: bool = false
var _escape_wave_left: float = 0.0
var _escape_waves_spawned: int = 0
## Outward direction of the current gate. On the next terrain the same vector is the inward run direction.
var _gate_direction: Vector2 = Vector2.RIGHT
var _transitioning: bool = false
## Increments on every terrain cross. A deferred callback from the old terrain must not banner the new room.
var _zone_serial: int = 0
## Time to the next raid. First raid arrives within 15s — at 1.4× (45s) the first minute was a stroll,
## and 0.9× (29s) still felt loose.
## Learning time comes from the quiet between raids (RAID_LULL).
var _raid_left: float = RAID_EVERY * 0.45
## Spirits queued for this terrain's raid. Counted toward the cap with actives.
var _raid_queue: Array[Dictionary] = []
var _raid_spawn_left: float = 0.0
var _invulnerable: float = 0.0
## Lesson 17. Kill count goes to the HUD; kill score goes to the result screen.
var _kills: int = 0
var _kill_score: int = 0

## Values relics change. Constants cannot rise mid-run.
var _max_health: int = MAX_HEALTH
var _invulnerable_time: float = HIT_INVULNERABLE + StoryGifts.hide_seconds()
var _dew_multiplier: float = 1.0
## Dew only reserved from a physics callback still counts toward the cap.
var _pending_dews: int = 0
## Normal dew shares one clock across the whole field.
var _dew_drop_cooldown: float = 0.0
## Attack-interval multiplier relics stacked. Kept apart from heat so they do not overwrite each other.
## Mounted weapons. Stacking a relic grows this reference instead of making a new one.
## In pickup order. Hits keep relics; only missile power ejects one rank.
## Damage multiplier. **Multiply, do not add.**
##
## Used to be `attack_damage += 1`. First stack is +100% (1→2) but the tenth is only
## +9% (11→12). Spirit HP grows ×1.35 per cycle — exponential.
## Different dimensions, so the gap only widened — kills/sec fell from 3.5 at 2 minutes to
## 0.35 at 15 minutes. The screen looked loud while spirits would not die.
##
## Multiply and the player grows exponentially too. Same dimension to compete in.
var _damage_mult: float = 1.0
var _arrow_mult: float = 1.0
## **Raw** interval multiplier from relics, before the floor.
## `_settle_rates()` derives the effective interval and overflow from this.
var _arrow_haste: float = 1.0
## Relics still owed, and when a card was last shown.
var _owed: int = 0
var _last_offer: float = -99.0
## Kill signals arrive inside a physics tick. Opening the card panel and pausing the tree there
## bills UI setup to physics time, so queue once on the idle boundary.
var _relic_offer_queued: bool = false
var _taken: Array[Relic] = []
var _ring: MoonRing = null
var _ripple: MoonRipple = null
var _focus_family: Relic.Family = Relic.Family.NONE
var _full_moon_swings: int = 0
var _full_moon_primed: bool = false
var _starfall_primed: bool = false

var _relic_haste: float = 1.0

## Current moon-arrow stats. Relics grow these.
var _arrow_cooldown: float = ARROW_COOLDOWN
var _arrow_count: int = 1
var _arrow_pierce: int = 1
var _arrow_damage: int = ARROW_BASE_HIT
var _arrow_timer: float = 0.6
## Park the leftover shot of an even-count volley on alternating sides. Center shot always stays.
var _arrow_fan_side: float = 1.0
## This run's weapon bases from `HeroWeapons`. Set in `_base_stats()` so `_recompute()`
## restores them after a hit exactly like speed and damage.
var _melee_base_cd: float = Player.DEFAULT_ATTACK_COOLDOWN
var _melee_spec_mult: float = 1.0
var _ranged_base_cd: float = ARROW_COOLDOWN
var _ranged_spec_mult: float = 1.0
var _ranged_range: float = ARROW_RANGE
var _ranged_lanes: int = 1
var _ranged_fan: float = 27.0
var _ranged_speed: float = 210.0
var _ranged_blast: float = 0.0
## Dancer alternates twin cuts left/right around the aim each swing.
var _twin_side: float = 1.0
## Combat-voice rate limits. Five bounded voices (primary, sidearm, impact,
## kill, growth) plus these floors keep rapid hits and pickups from stacking
## into a wall. Each weapon voice keeps its own gap, so a sidearm backup can
## never arm the gate the signature primary cue needs in the same tick.
var _weapon_sfx_left: float = 0.0
var _sidearm_sfx_left: float = 0.0
var _impact_sfx_left: float = 0.0
var _kill_sfx_left: float = 0.0
var _ducked: bool = false
## Music-only RNG for the track bag. Gameplay keeps the global `randf` stream, so
## a track draw can never shift a spawn roll and no bot seed depends on music.
var _music_rng := RandomNumberGenerator.new()
var _guardian_bag: Array[int] = []
var _guardian_track: int = -1
## Which pool the current BGM came from: the end-of-track roll draws the same
## pool back. A mode switch always re-seeds it, so a pending wrap can never
## continue the pool that just ended.
var _music_arena_pool: bool = true
## How often the tune has gone round, and whether the road has its turn.
var _music_rounds: int = 0
var _on_the_road: bool = false
## Last-seen BGM playback position. A looped track wraps this to zero at its
## end; the wrap is the roll signal, read off the audio clock.
var _bgm_last_pos: float = 0.0
## Missile power from kill cores. Separate from relic cards so the first upgrade timing is fixed.
var _missile_power: int = 0
var _missile_progress: int = 0
## Store capture has pinned HUD numbers. Only on the debug capture path.
var _capture_progress_frozen: bool = false
## Spawning the first core on the floor is not the same as collecting it. Miss it and the first
## 2-kill threshold is reused; only after pickup does the next-rank curve begin.
var _first_missile_core_collected: bool = false
var _regular_cores_outstanding: int = 0
## Progress actually deducted when spawning a floor regular core. Outstanding ejected cores can change
## the live threshold, so result/continue restore the exact escrow instead of recomputing.
var _regular_core_progress_escrow: int = 0
var _ejected_cores_outstanding: int = 0
## True only while debug store-capture state is live together with a real ejected core.
## Collect/expire signals immediately discard the proof file and the pinned banner together.
var _debug_missile_capture_active: bool = false
## If the next core quota fills while a floor core sits ignored, place it at this last kill spot.
var _missile_last_kill_at: Vector2 = Room.MAP * 0.5
## Hearts filled only at the first beacon each cycle. Picking `Warm Beacon` sets this to 1.
var _beacon_heal: int = 0
var _beacon_healed_cycle: int = 0

var _room: Room = null
## Ordinary spirits throw nothing for this long after you arrive somewhere.
const BULLET_QUIET_ON_ARRIVAL: float = 4.0
## Every small enemy bullet, in one node. Built in `_ready`.
var _bullets: BulletField = null
## Near misses and what they earn.
var _weave: Weave = Weave.new()
var _graze_sfx_left: float = 0.0
var _lob_sfx_left: float = 0.0
var _land_sfx_left: float = 0.0
## Seconds until the next spirit plays its solo.
var _solo_left: float = SpiritSolo.FIRST_AT
var _solos_silenced: int = 0

## Time survived. **Counts up, never down.**
##
## A 90s countdown was this game's biggest chain. Put an end clock on an endlessly growing run
## and the run ends before growth starts.
var _survived: float = 0.0

## Level and kills left to the next one.
##
## Dropped "relics only after three beacons." Three picks and stop is not endless growth.
## **Kills bring gifts, and each gift is one relic.** No end.
var _level: int = 1
var _to_next: int = LEVEL_FIRST
var _level_progress: int = 0

## Kill streak and time left on it.
var _combo: int = 0
var _combo_left: float = 0.0
var _combo_tier: int = 0
## Embers picked up on the field, and awakening time left.
var _moonfire_charge: float = 0.0
var _moonfire_left: float = 0.0
var _moonfire_on: bool = false
## After the third beacon lights, stays on until the guardian falls.
var _moonfire_locked: bool = false
## Embers to attach after leaving the physics callback. Multi-kills in one frame still count to the node cap.
var _pending_embers: int = 0
## Do not instance dozens of Ember scenes from one physics tick's AoE kills — queue positions and
## attach four per render frame.
var _ember_positions: Array[Vector2] = []
var _ember_elites: Array[bool] = []
## The chest each of them comes out of, or `Vector2.INF`.
var _ember_sources: Array[Vector2] = []
## Flag to show the next-cycle guide after the guardian loot pick.
var _cycle_reward_pending: bool = false
var _cycle_reward_queued: bool = false
var _cycle_reward_grant_count: int = 1
var _cycle_decision_queued: bool = false
var _completed_cycle: int = 0
var _completed_cycle_overcharges: int = 0
## A beacon waiting for the post-charge choice is not the same as one under defense after the pick.
## The first is a paused modal; the second is a live world state with combat flowing.
var _pending_beacon_choice: Node2D = null
var _overcharge_beacon: Node2D = null
var _overcharge_progress: float = 0.0
var _overcharge_abandon_left: float = 0.0
var _overcharge_second_wave_sent: bool = false
var _overcharge_successes: int = 0
## Analytics uses a per-run temp ID only. Without consent or a configured key every call is an
## immediate no-op and never waits on combat.
var _analytics_run_id: String = ""
var _analytics_run_eligible: bool = false
var _analytics_guardian_started_ms: int = 0
var _analytics_overcharge_started_ms: int = 0
var _analytics_total_beacons: int = 0
var _analytics_guardians: int = 0
var _analytics_continues: int = 0
var _analytics_start_night: int = 0
var _analytics_tutorial_steps: Dictionary = {}
var _analytics_run_end_reason: String = ""
var _analytics_run_end_tracked: bool = false
## Shards already paid on the defeat screen. When continue re-settles the same cumulative score,
## grant only the delta to the target shard total so one run's score is not rewarded twice.
var _run_shards_awarded: int = 0
## Journey persistence. `_journey_action` is the title's pending action consumed in
## `_ready`; `_journey_snapshot` is the last checkpoint this run restored or wrote.
## Earned shards settle as Vault receipts keyed by (`_journey_id`, checkpoint);
## the ledger is the grant authority and `_run_shards_awarded` merely echoes
## it, so a redelivered receipt pays 0 instead of farming. See `Journey`.
var _journey_action: int = Journey.Pending.NONE
var _journey_snapshot: Dictionary = {}
var _journey_id: Variant = ""
var _journey_checkpoint_id: int = 0
var _journey_settled_score: int = 0
## A receipt whose Vault save failed stays pending (sealed unsettled); any
## later successful receipt supersedes it.
## A defeat whose terminal seal failed to write stays pending too: the run
## cannot be left until the marker lands, or the older alive file behind it
## would offer a free continuation.
var _journey_defeat_pending: bool = false
## Part of a second that was learned and is not a whole one yet (`_learn`).
var _lesson: float = 0.0
## The frame the place was last written in, so one press of Home does not write it twice.
var _journey_kept_frame: int = -1
var _journey_receipt_pending: bool = false
var _journey_receipt_pending_cid: int = 0
var _journey_receipt_pending_score: int = 0
var _journey_resuming: bool = false
var _journey_resume_failed: bool = false
## A stranded paid continue whose seal cannot land. The run never opens:
## booting fresh would abandon the journaled revive, so `_ready` leaves
## for the title and the next entry retries the materialize.
var _journey_recovery_failed: bool = false
var _journey_opening_played: bool = false
## If result save fails briefly, retry before leaving the run. The side that saved drops out of
## pending, so a stuck other side cannot duplicate shards or a new record.
var _run_settlement_pending: bool = false
var _pending_run_settlement_score: int = 0
var _record_submission_pending: bool = false
var _pending_record_score: int = 0
var _pending_record_rank: String = "D"
## Ignore input for the one frame Android back opens the title.
var _leaving_for_title: bool = false
## Run seed. Room layout comes from this. The forest changes every run.
var _run_seed: int = 0
## Teach only the first run's three actions briefly. Do not block start behind a separate how-to screen.
var _tutorial_step: int = 0
var _tutorial_origin: Vector2 = Vector2.ZERO
## Holds on to notes that belong to a journey and not to a fight, long enough to be read.
const ONBOARD_HOLD: float = 3.6
const STORE_CAPTURE_BOOT: Script = preload(
	"res://scripts/dev/store_capture_boot.gd")
const BEACON_HINT_RADIUS: float = 128.0
## What is met for the first time is explained on the spot (`Lessons`).
var _lessons: Lessons = null
## Whether the night already stood still when a lesson came up, as it does while a gift is chosen.
var _lesson_was_paused: bool = false
var _lesson_book: LessonBook = null
## Single screen-shake state so stacked kills do not each spawn a Tween.
var _shake_power: float = 0.0
var _shake_left: float = 0.0
var _shake_span: float = 0.165
var _shake_clock: float = 0.0
## Which way the blow threw the picture. Zero is a shudder with no side to it.
var _shake_push: Vector2 = Vector2.ZERO
@onready var _defeats: DefeatField = $Defeats
@onready var _numbers: DamageNumbers = $Numbers
@onready var _sparks: KillSparks = $Sparks
## The short stop of a heavy blow.
var _hit_stop: HitStop = HitStop.new()
## A guardian's fall plays out this much longer before the loot and the next place come.
var _fall_left: float = 0.0
## Crescents in flight. See `BladeWave`.
var _waves: Array[BladeWave] = []
## Moonstep: a dash through an attack that was about to land.
var _moonstep_spent: bool = false
var _moonstep_primed: bool = false
var _slow_left: float = 0.0
## Streak nova: how many have gone off in this streak, and whether one is going off now.
var _novas_in_streak: int = 0
var _nova_bursting: bool = false
## What circles the hero is saved up for one blow (`Finisher`, `BladeStorm`).
var _finisher: Finisher = Finisher.new()
var _storm: BladeStorm = null
## Seconds until the pieces a relic gives come back after they were thrown.
var _ring_back: float = 0.0
var _guardian_seen: float = 1.0
## Counters for the play bot and the tests.
var _moonsteps: int = 0
var _novas: int = 0
var _guardian_breaks: int = 0
var _combat_hud_queued: bool = false


func _ready() -> void:
	# A crash may have stranded a paid continue: debit journaled, seal not
	# yet written. Settle it before reading, so the paid revive — not a
	# fresh fallback — greets the relaunch.
	var recovery: String = Vault.recover_paid_continue()
	# The title's journey action is consumed first so the restored hero, seed,
	# cycle and route are in place before the room, art and boons build below.
	_journey_action = Journey.consume_pending()
	if _journey_action == Journey.Pending.RESUME:
		_journey_snapshot = Journey.read_checkpoint()
		if _journey_snapshot.is_empty() \
				or Journey.is_ended(_journey_snapshot):
			if recovery == "failed":
				# The paid seal cannot land (its write keeps failing) and
				# the files still hold the defeat. Booting a fresh run
				# here would abandon — and clear — the paid revive, so
				# leave for the title instead; the journal stays and the
				# next entry retries it.
				_journey_recovery_failed = true
			else:
				# Resume asked for a journey that is gone, refused, or already
				# sealed its defeat. Fall back to a fresh run, visibly: the
				# banner says so below.
				_journey_snapshot = {}
				_journey_action = Journey.Pending.FRESH
				_journey_resume_failed = true
		else:
			_journey_resuming = true
	_camera.zoom = Vector2.ONE * WORLD_CAMERA_ZOOM
	get_viewport().size_changed.connect(_recenter)
	_recenter()

	_music_rng.randomize()
	# Projectiles report hits here instead of carrying audio nodes of their own.
	add_to_group(COMBAT_SFX_GROUP)
	# Ducking must also work while paused, when `_process` never runs. Panels and
	# the pause notification drive it directly; the per-frame tick only covers the
	# unpaused dialogue and voice-line cases.
	_relic.visibility_changed.connect(_update_duck)
	_run_choice.visibility_changed.connect(_update_duck)
	_result.visibility_changed.connect(_update_duck)
	# String-based: the attached dialogue script owns `finished`, not `Control`.
	_dialogue.connect(&"finished", _update_duck)

	# Hero lines appear as a dialogue-style strip at the bottom. The old balloon floated over the
	# player's head, and because the camera follows the player it **always covered the hero** —
	# all three store screenshots went out that way. Built in code, not a scene file, so it also
	# follows the reduced arenas capture and tests use.
	_voice.reset()
	_seen_spirits.clear()
	_seen_guardians.clear()
	_guardian_called = false
	_voice_panel = VOICE_PANEL.new()
	var ui_layer: CanvasLayer = get_node_or_null("Ui") as CanvasLayer
	if ui_layer != null:
		ui_layer.add_child(_voice_panel)
		ui_layer.move_child(_voice_panel, _dialogue.get_index())
		_voice_panel.visibility_changed.connect(_update_duck)

	_capture_run_hero()
	# A resume overrides the Vault pick with the saved hero, seed, cycle and
	# route before art, room and analytics build from them below.
	if _journey_resuming:
		_journey_apply_early(_journey_snapshot)
	# Art comes from the same chosen Hero as the stats. Build eight animations from each of the six
	# heroes' dedicated 48x64 sheets; a bad resource leaves Player's custom Warden.
	_player.apply_hero_visual(_hero_for_run())

	# The forest changes every run. Until now there was not a single seed line, so
	# every run was literally identical.
	if not _journey_resuming:
		_run_seed = randi()
	Thrift.fighting = true
	PickupMagnet.scale = 1.0
	# The small bullets you weave through: one node for all of them, above the actors.
	_bullets = BulletField.new()
	_bullets.name = "Bullets"
	add_child(_bullets)
	_bullets.set_target(_player)
	_bullets.struck.connect(_on_player_hit)
	_bullets.grazed.connect(_on_graze)
	_bullets.went_off.connect(_on_missile_went_off)
	_bullets.set_crowd(_spirits)
	_forks_enabled = RunEntry.from_title
	_rooms_root.modulate = Color.WHITE
	_change_world(false)
	# Bgm autoplays the forest, but this runs before the first mix, so the swap is silent.
	_select_arena_theme()
	_player.set_bounds(Room.PLAY)
	# Start at map center. Stay far from all three beacons so none light on their own.
	_player.position = Room.MAP * 0.5
	_player.reset_physics_interpolation()

	for beacon in _beacons:
		# Debug buttons find these. Cycle checks need all three beacons lit immediately.
		beacon.add_to_group("beacons")
		beacon.lit_changed.connect(_on_beacon_lit_changed)
		beacon.charge_changed.connect(_on_beacon_charge_changed)
		beacon.charge_completed.connect(_on_beacon_charge_completed)
	# One memory motif for the whole run, reused across zones. It sits ahead of
	# the player in the tree so it draws under the hero, above the room.
	_motif = PlaceMotif.new()
	_motif.name = &"PlaceMotif"
	add_child(_motif)
	move_child(_motif, _player.get_index())
	_detour = Detour.new()
	_detour.noticed.connect(_on_detour_noticed)
	_detour.resolved.connect(_on_detour_resolved)
	_detour.spilled.connect(_drop_moon_ember.bind(false))
	_detour.escaped.connect(_on_detour_escaped)
	add_child(_detour)
	move_child(_detour, _player.get_index())
	_treasures = Treasures.new()
	_treasures.name = &"Treasures"
	_treasures.start(_run_seed)
	_treasures.turned_up.connect(_on_treasure_turned_up)
	_treasures.opened.connect(_on_treasure_opened)
	add_child(_treasures)
	move_child(_treasures, _player.get_index())
	_place_beacons()
	_open_stage()
	_gate.entered.connect(_on_gate_entered)

	# If the first fight waits 20s, the first upgrade is late too. The first three spirits start just
	# inside the screen rim, then spawning moves to the large map's edges.
	_spirit.position = _room.nearest_clear(
		_room.clamp_to_play(_player.position + Vector2(244, -78)), 10.0)
	_spirit.reset_physics_interpolation()
	_register_spirit(_spirit)
	_summon(_room.nearest_clear(
		_room.clamp_to_play(_player.position + Vector2(178, -18)), 10.0),
		"res://resources/wisp.tres", 0.5)
	_summon(_room.nearest_clear(
		_room.clamp_to_play(_player.position + Vector2(218, 72)), 10.0),
		"res://resources/wisp.tres", 0.5)
	_gate.close()
	_result.restart_requested.connect(_on_result_dismissed.bind(ResultAction.RESTART))
	_result.go_on_requested.connect(_on_result_dismissed.bind(ResultAction.GO_ON))
	_result.shrine_requested.connect(_on_result_dismissed.bind(ResultAction.SHRINE))
	_result.continue_requested.connect(_on_continue_requested)
	_result.continue_purchase_requested.connect(_on_continue_purchase_requested)
	_result.record_requested.connect(_on_result_record)
	_bind_analytics_consent_lifecycle()
	_ladder.closed.connect(_on_ladder_closed)
	_pause.restart_requested.connect(_restart)
	_pause.settings_requested.connect(_open_settings)
	_pause.lessons_requested.connect(_open_lesson_book)
	_pause.title_requested.connect(_return_to_title)
	_pause.pause_changed.connect(_hud.set_banner_suppressed)
	_pause.pause_changed.connect(_on_pause_changed)
	_settings.credits_requested.connect(_open_credits)
	_settings.closed.connect(_on_settings_closed)
	_credits.closed.connect(_settings.open)
	_dash_button.pressed.connect(_on_dash_pressed)
	_finisher_button.pressed.connect(_on_finisher_pressed)
	_relic.picked.connect(_on_relic_picked)
	_relic.banner_cleared.connect(_hud.clear_banner)
	_run_choice.chosen.connect(_on_run_choice_made)

	# Build heart cells first, then fill them. Reverse the order and nothing draws — there are no cells.
	_hud.set_max_health(_max_health)
	_hud.set_health(_health)
	_hud.set_beacons(0, _beacons.size())
	_hud.set_survived(_survived)
	if Journey.armed:
		Vault.remember_nights(Chronicle.nights_done())
	_show_level()
	_hud.set_moonfire(0.0, false, false)
	_hud.set_evolution(Relic.Family.NONE, 0, 0)
	_refresh_missile_hud()

	Analytics.activate()
	_analytics_begin_run()
	_apply_boons()
	_apply_test_boost()
	_refresh_evolution_hud()
	if _journey_recovery_failed:
		Journey.disarm()
		# Only the scene root swaps scenes: an embedded arena (tests, the
		# review harness) idles unopened instead of redirecting its host.
		if get_tree().current_scene == self:
			get_tree().call_deferred("change_scene_to_file", TITLE_SCENE)
		return
	_journey_open_run()
	# The first picture is drawn before the camera has had its turn.
	_camera.reset_smoothing()
	_camera.force_update_scroll()
	_stage.refresh()
	_tutorial_origin = _player.position
	_lessons = Lessons.new()
	_lessons.name = "Lessons"
	_lessons.closed.connect(_on_lesson_closed)
	add_child(_lessons)
	_begin_tutorial.call_deferred()
	if _journey_resuming:
		_journey_go_on.call_deferred()


## Lay the 3D view under the rules. From here on the painted place and actors are only followed.
func _open_stage() -> void:
	_stage = StageView.new()
	add_child(_stage)
	var hero: Hero = _hero_for_run()
	_stage.open(_player, hero.id, hero, get_node_or_null("Defeats") as DefeatField, _rooms_root)
	_hud.set_hero(hero.id)
	var charm: String = StageShots.GUARDS[hero.attack_profile]
	_finisher_button.show_hero(charm, StageShots.GUARD_TONES.get(charm, hero.projectile_primary))
	_stage.set_room(_room)
	_hud.minimap.show_room(_room)
	for beacon in _beacons:
		_stage.props().add_beacon(beacon)
	_stage.props().add_gate(_gate)
	_stage.props().add_find(_detour)
	_stage.props().add_motif(_motif)


## Read the current Vault pick only when opening the run. Later refunds, unlocks, and re-picks
## update meta progress immediately but do not change rules or records of a fight already started.
func _capture_run_hero() -> void:
	# Debug device runs compare all six heroes' combat signatures immediately without touching the
	# purchase ledger or Vault save. Release builds neither read nor delete the request file, so they
	# cannot bypass real purchase entitlement.
	var test_path: String = TEST_HERO_REQUEST.take(OS.is_debug_build())
	var test_hero: Hero = load(test_path) as Hero if not test_path.is_empty() else null
	if test_hero != null:
		_run_hero_path = test_path
		_run_hero = test_hero
		return
	_run_hero_path = Vault.hero_path()
	_run_hero = Vault.hero()
	# If Vault fell back to the default hero from a corrupt save or missing resource, align the ladder
	# path with the resource actually used.
	if _run_hero != null and _run_hero.resource_path in Vault.HEROES:
		_run_hero_path = _run_hero.resource_path


func _hero_for_run() -> Hero:
	if _run_hero == null:
		_capture_run_hero()
	return _run_hero


## File name of this run's hero (`warden`, `dancer`, ...), which is what
## `HeroVoice` keys its per-hero lines by. Empty when there is no hero yet.
func _hero_id() -> String:
	var hero: Hero = _hero_for_run()
	if hero == null or hero.resource_path.is_empty():
		return ""
	return hero.resource_path.get_file().get_basename()


func _hero_path_for_run() -> String:
	if _run_hero_path.is_empty():
		_capture_run_hero()
	return _run_hero_path


## Open the run's journey state. A resume rebuilds the saved segment; a fresh
## human start clears any old save and writes the run-start checkpoint, which
## settles nothing so starting alone never pays.
func _journey_open_run() -> void:
	if _journey_resuming:
		_journey_restore_segment()
		_hud.announce(
			tr("JOURNEY_RESUMED") % _cycle, Color(0.72, 0.94, 1.0, 1),
			ONBOARD_HOLD)
		return
	if _journey_action != Journey.Pending.FRESH or not Journey.armed:
		return
	if _journey_resume_failed:
		_hud.announce(
			tr("JOURNEY_RESUME_FAILED"), Color(1.0, 0.72, 0.62, 1),
			ONBOARD_HOLD)
	Journey.clear()
	# The Vault issues the journey's receipt identity durably, so retries
	# dedup even across a crash between the Vault save and the journey write.
	_journey_id = Vault.begin_journey()
	_journey_checkpoint_id = 0
	_journey_settled_score = 0
	_run_shards_awarded = 0
	_journey_receipt_pending = false
	_journey_checkpoint(false)


## Restore the checkpoint's plain values before the room, art and analytics
## build from them. Called in `_ready` right after the Vault pick for a run
## that is still alive; a sealed defeat never reaches here.
func _journey_apply_early(snapshot: Dictionary) -> void:
	_run_seed = int(snapshot["run_seed"])
	_cycle = int(snapshot["cycle"])
	_zone_index = int(snapshot["zone_index"])
	var saved_route: Array = snapshot["route"]
	# Assign in place: replacing the typed array with an untyped one fails.
	_route[0] = int(saved_route[0])
	_route[1] = int(saved_route[1])
	_route[2] = int(saved_route[2])
	var hero_path: String = str(snapshot["hero_path"])
	# A refund after the save can lock the saved hero, and so can a purchase that this phone has not
	# heard of yet. Fall back to the default rather than refusing the whole journey.
	if not Vault.hero_open(hero_path):
		_away_hero_path = hero_path
		hero_path = Vault.HEROES[0]
	_run_hero_path = hero_path
	_run_hero = load(hero_path) as Hero
	_level = int(snapshot["level"])
	_to_next = int(snapshot["to_next"])
	_level_progress = int(snapshot["level_progress"])
	_missile_power = int(snapshot["missile_power"])
	_missile_progress = int(snapshot["missile_progress"])
	_first_missile_core_collected = bool(snapshot["first_core_collected"])
	_kills = int(snapshot["kills"])
	_kill_score = int(snapshot["kill_score"])
	_survived = float(snapshot["survived"])
	_lit_count = int(snapshot["lit_count"])
	_overcharge_successes = int(snapshot["overcharge_successes"])
	_guardian_meetings.clear()
	var meetings: Dictionary = snapshot["guardian_meetings"]
	for key: String in meetings:
		_guardian_meetings[int(key)] = int(meetings[key])
	_places_seen_run.clear()
	for terrain_id: String in snapshot["places_seen"]:
		_places_seen_run[terrain_id] = true
	_run_shards_awarded = int(snapshot["shards_awarded"])
	_journey_settled_score = int(snapshot["settled_score"])
	# Normalize the identity the Vault ledger compares: int sequences come
	# back from JSON as integral floats.
	var saved_journey: Variant = snapshot.get("journey_id", "")
	if saved_journey is float and saved_journey == floorf(saved_journey):
		_journey_id = int(saved_journey)
	elif saved_journey is int:
		_journey_id = saved_journey
	else:
		_journey_id = str(saved_journey)
	_journey_checkpoint_id = int(snapshot["checkpoint_id"])
	var direction: Array = snapshot["gate_direction"]
	_gate_direction = Vector2(float(direction[0]), float(direction[1]))
	_regular_cores_outstanding = 0
	_regular_core_progress_escrow = 0
	_ejected_cores_outstanding = 0
	_night_rain = NightRain.new()
	_journey_opening_played = bool(snapshot.get("opening_played", true))
	_tutorial_step = 4


## Rebuild the saved segment through production methods: reset growth to base,
## feed saved relic stacks through the real pick path, rebuild the
## deterministic world, quietly relight completed beacons, and reset transient
## combat state. Runs once at resume, after `_ready` already built the room
## from the restored values.
func _journey_restore_segment() -> void:
	# A resumed segment starts clean: banking carried-over embers here would
	# pay for progress the checkpoint never sealed.
	_ember_positions.clear()
	_ember_elites.clear()
	_ember_sources.clear()
	_pending_embers = 0
	_taken.clear()
	_relic.sync_owned(_taken)
	_recompute()
	var stacks: Dictionary = _journey_snapshot.get("relic_stacks", {})
	for relic_path: String in stacks:
		for i in int(stacks[relic_path]):
			var item: Relic = _relic.take_named(relic_path)
			if item != null:
				_on_relic_picked(item, false, "opening")
	_settle_rates()
	_refresh_aux_weapons()
	var here: Dictionary = _journey_snapshot.get("here", {})
	# The hearts you left with. A save from before 5.3.0 did not write them down, so it heals.
	_set_health(clampi(int(here.get("health", _max_health)), 1, _max_health))
	_moonfire_charge = 0.0
	_end_moonfire()
	# Reset quietly: `reset()` emits `lit_changed(false)` for a lit beacon,
	# which would uncount the restored beacons below.
	for beacon in _beacons:
		beacon.set_block_signals(true)
		beacon.reset()
		beacon.set_block_signals(false)
	for index in _zone_index:
		_beacons[index].restore_lit()
	_lit_count = int(_journey_snapshot.get("lit_count", 0))
	# The hero first: the beacon and the find beside the road are placed by where the hero stands.
	_player.position = _room.nearest_clear(_zone_entry_position(), 4.0)
	_place_current_beacon()
	_refresh_beacon_visibility()
	_hud.set_beacons(_lit_count, _beacons.size())
	_hud.set_cycle(_cycle)
	_hud.set_survived(_survived)
	_hud.set_relics(_taken)
	_refresh_missile_hud()
	_apply_time_tone(false)
	_journey_stand_here(here)
	_player.velocity = Vector2.ZERO
	_player.reset_physics_interpolation()
	var camera: Camera2D = _player.get_node("Cam") as Camera2D
	if camera != null:
		camera.reset_smoothing()
	_player.set_charge(0.0)
	_player.set_charge_overcharge(false)
	_player.set_move_input(Vector2.ZERO)
	_player.set_moonfire(false, false)
	_escape_active = false
	_transitioning = false
	_close_fork_gates()
	_gate.close()
	_completed_cycle = 0
	_completed_cycle_overcharges = 0
	_cycle_reward_pending = false
	_cycle_reward_queued = false
	_cycle_decision_queued = false
	_pending_beacon_choice = null
	_overcharge_beacon = null
	_overcharge_progress = 0.0
	_overcharge_abandon_left = 0.0
	_overcharge_second_wave_sent = false
	# The first beacon of a cycle heals once, not once for every time the game is opened.
	_beacon_healed_cycle = _cycle if _lit_count > 0 else 0
	_owed = int(here.get("owed", 0))
	_last_offer = -99.0
	_relic_offer_queued = false
	_combo = 0
	_combo_left = 0.0
	_combo_tier = 0
	_pending_dews = 0
	_dew_drop_cooldown = 0.0
	_seen_spirits.clear()
	_seen_guardians.clear()
	_guardian_called = false
	_voice.reset()
	_say_deferred_line = ""
	_places_pending.clear()
	_spawn_timer = 1.2
	_raid_left = 8.0
	_invulnerable = CONTINUE_GRACE


# --- keeping the place ----------------------------------------------------------
# Until 5.3.0 only a moon gate was saved: leaving between two gates, or a phone that closed the
# game, took back every level, card and heart since the last one, and a guardian that had just
# fallen stood again. Now the place itself is written down whenever something was won and whenever
# the game is left. What moves is not: spirits, shots and what lies on the ground are met anew.

## What a place still asks for.
enum Here { FIGHT, GATE, GUARDIAN, REWARD }


## The place as it stands, for the checkpoint. Everything else of a run is already in there.
func _journey_here() -> Dictionary:
	var stage: Here = Here.FIGHT
	if _cycle_reward_queued or _cycle_reward_pending or _cycle_decision_queued:
		stage = Here.REWARD
	elif _lit_count >= _beacons.size():
		stage = Here.GUARDIAN
	elif _lit_count > _zone_index:
		stage = Here.GATE
	var offered: bool = _relic.visible and not _cycle_reward_pending
	var here: Dictionary = {
		"stage": stage,
		# A paid revive is sealed before the hero is on their feet again, and it stands up whole.
		"health": _health if _health > 0 else _max_health,
		# A card on the table that nobody took yet is still owed.
		"owed": _owed + (1 if offered else 0),
		"moonfire": _moonfire_charge,
		"moonfire_left": _moonfire_left if _moonfire_on and not _moonfire_locked else 0.0,
	}
	if stage == Here.REWARD:
		here["reward_due"] = _cycle_reward_queued or _cycle_reward_pending
		here["reward_grants"] = _cycle_reward_grant_count
		here["done_cycle"] = _completed_cycle
		here["done_overcharges"] = _completed_cycle_overcharges
		here["story_end"] = _story_end_due
		return here
	var beacon: Node2D = _beacons[clampi(_zone_index, 0, _beacons.size() - 1)]
	here["at"] = [_player.position.x, _player.position.y]
	here["beacon"] = [beacon.position.x, beacon.position.y]
	here["find_taken"] = _detour.stage == Detour.Stage.SPENT
	var chests: Dictionary = _treasures.kept()
	here["chests"] = chests["at"]
	here["chest_wait"] = chests["left"]
	return here


## Write the place down. Quietly: this happens many times in a run. Only while a person plays a
## saved journey, and never in the middle of a crossing, whose end is a checkpoint of its own.
##
## `quietly` leaves the cloud alone. The places in between only matter on this phone; the cloud hears
## of the gates, and of a run that is paused or left.
func _journey_keep_place(quietly: bool = false) -> void:
	if not Journey.armed or _over or _transitioning or _leaving_for_title \
			or _capture_progress_frozen or _journey_snapshot.is_empty() \
			or _journey_kept_frame == Engine.get_process_frames():
		return
	_journey_kept_frame = Engine.get_process_frames()
	Vault.keep_lessons()
	# Shards are paid at the gates and on the way out, so what was paid is not moved here.
	var paid_score: int = _journey_settled_score
	var snapshot: Dictionary = _journey_snapshot_now(paid_score)
	if Journey.write_checkpoint(snapshot, quietly) != OK:
		_journey_checkpoint_id -= 1
		_hud.announce(tr("JOURNEY_SAVE_FAILED"), Color(1.0, 0.62, 0.55, 1), ONBOARD_HOLD)
		return
	_journey_snapshot = snapshot


## Leaving a run that is still alive: keep the place and pay what it has earned so far. The ledger
## counts the whole journey, so the next gate pays only what comes on top.
func _journey_leave() -> void:
	if not Journey.armed or _over or _journey_snapshot.is_empty():
		return
	var total: int = _journey_score_total()
	if _settle_journey_receipt(_journey_checkpoint_id, total):
		_journey_settled_score = total
	_journey_kept_frame = -1
	_journey_keep_place()


## Put the hero, the beacon and the find back where they were.
func _journey_stand_here(here: Dictionary) -> void:
	if here.has("beacon"):
		var beacon: Node2D = _beacons[clampi(_zone_index, 0, _beacons.size() - 1)]
		beacon.position = _room.nearest_clear(_point_in(here["beacon"]), 42.0, 10.0)
		beacon.reset_physics_interpolation()
		_place_motif(beacon.position)
		_place_detour(beacon.position)
	if bool(here.get("find_taken", false)):
		_detour.clear_away()
	for spot: Array in here.get("chests", []):
		_show_treasure(_treasures.put(_room.nearest_clear(_point_in(spot), 20.0), _player))
	_treasures.left = float(here.get("chest_wait", _treasures.left))
	if here.has("at"):
		_player.position = _room.nearest_clear(_room.clamp_to_play(_point_in(here["at"])), 4.0)


func _point_in(pair: Array) -> Vector2:
	return Vector2(float(pair[0]), float(pair[1]))


## Go on with what the place was asking for: a lit beacon has its gate open again, a guardian comes
## again whole, and a reward that nobody took lies there still. After the story has been set up,
## because all three of them speak.
func _journey_go_on() -> void:
	var here: Dictionary = _journey_snapshot.get("here", {})
	if here.is_empty() or _over:
		return
	var burning: float = float(here.get("moonfire_left", 0.0))
	if burning > 0.0:
		_activate_moonfire(false, false)
		_moonfire_left = burning
	else:
		_moonfire_charge = float(here.get("moonfire", 0.0))
		_hud.set_moonfire(_moonfire_charge / MOONFIRE_MAX, false, false)
	match int(here["stage"]):
		Here.GATE:
			_journey_relight()
			_open_escape()
		Here.GUARDIAN:
			_journey_relight()
			_activate_moonfire(true, false)
			_summon_guardian()
		Here.REWARD:
			_completed_cycle = int(here.get("done_cycle", maxi(_cycle - 1, 1)))
			_completed_cycle_overcharges = int(here.get("done_overcharges", 0))
			_cycle_reward_grant_count = int(here.get("reward_grants", 1))
			if bool(here.get("reward_due", false)):
				_cycle_reward_queued = true
			else:
				_cycle_decision_queued = true


## The beacon of this place burns, without paying for it a second time.
func _journey_relight() -> void:
	_beacons[clampi(_zone_index, 0, _beacons.size() - 1)].restore_lit()
	if _motif != null and is_instance_valid(_motif):
		_motif.set_lit(true)
	_apply_time_tone(false)


## Write the current segment entry as the journey checkpoint. `settle`
## commits the segment's receipt in the Vault first. Only while armed; a
## failure is announced and never advertised as successful.
##
## Receipt first, checkpoint second: when the Vault save commits but the
## checkpoint write fails, the redelivered receipt reads `DUPLICATE` and
## pays 0, so the same progress can never bank twice.
func _journey_checkpoint(settle: bool) -> bool:
	if not Journey.armed:
		return false
	var total: int = _journey_score_total()
	if settle:
		# A failed receipt seals the checkpoint unsettled (old echo); the
		# next seal's cumulative target carries the value.
		_settle_journey_receipt(_journey_checkpoint_id + 1, total)
	var snapshot: Dictionary = _journey_snapshot_now(total)
	if Journey.write_checkpoint(snapshot) != OK:
		_hud.announce(
			tr("JOURNEY_SAVE_FAILED"), Color(1.0, 0.62, 0.55, 1),
			ONBOARD_HOLD)
		return false
	_journey_snapshot = snapshot
	return true


## Settle one journey receipt in the Vault's durable ledger and echo the
## cumulative granted total into `_run_shards_awarded`. Duplicates and
## retired receipts pay 0. On Vault save failure the receipt stays pending
## (nothing is echoed) and false returns; any later successful receipt
## supersedes it.
func _settle_journey_receipt(checkpoint_id: int, total_score: int) -> bool:
	var outcome: Dictionary = _vault_settle_journey_receipt(
		_journey_id, checkpoint_id,
		Vault.shard_target_for_score(total_score))
	var status: int = int(outcome.get(
		"status", Vault.JourneyReceipt.SAVE_FAILED))
	if status == Vault.JourneyReceipt.SAVE_FAILED:
		if not _journey_receipt_pending \
				or checkpoint_id >= _journey_receipt_pending_cid:
			_journey_receipt_pending_cid = checkpoint_id
			_journey_receipt_pending_score = total_score
		_journey_receipt_pending = true
		return false
	_run_shards_awarded = maxi(
		_run_shards_awarded, int(outcome.get("settled_target", 0)))
	_journey_receipt_pending = false
	_journey_receipt_pending_cid = 0
	_journey_receipt_pending_score = 0
	return true


## Small boundary where receipt-settlement regression tests inject failure.
func _vault_settle_journey_receipt(
	journey: Variant, checkpoint_id: int, target: int
) -> Dictionary:
	return Vault.settle_journey_receipt(journey, checkpoint_id, target)


## Seal the current live state as a checkpoint dict. Gate and cycle seals
## tick the checkpoint id; the defeat seal passes `false` so the terminal
## marker keeps the last alive seal's id and the coin revive seals the next.
func _journey_snapshot_now(total: int, bump_checkpoint: bool = true) -> Dictionary:
	# Fresh starts and resumes always set the id first; this is last resort.
	if str(_journey_id).is_empty():
		_journey_id = "r%x" % abs(randi())
		_journey_checkpoint_id = 0
	if bump_checkpoint:
		_journey_checkpoint_id += 1
	_journey_settled_score = total
	var stacks: Dictionary = {}
	for item in _taken:
		if item == null:
			continue
		var relic_path: String = str(item.get_meta("path", ""))
		if relic_path.is_empty():
			relic_path = (item as Relic).resource_path
		stacks[relic_path] = int(stacks.get(relic_path, 0)) + 1
	var here: Dictionary = _journey_here()
	var meetings: Dictionary = {}
	for terrain: int in _guardian_meetings:
		meetings[str(terrain)] = int(_guardian_meetings[terrain])
	if int(here["stage"]) == Here.GUARDIAN and _guardian != null:
		# This meeting is not over. It is counted when the guardian comes again.
		var terrain_now: String = str(_terrain_at(_zone_index))
		if int(meetings.get(terrain_now, 0)) > 1:
			meetings[terrain_now] = int(meetings[terrain_now]) - 1
		else:
			meetings.erase(terrain_now)
	var seen: Array[String] = []
	for terrain_id: String in _places_seen_run:
		seen.append(terrain_id)
	seen.sort()
	return {
		"schema_version": Journey.SCHEMA_VERSION,
		"journey_id": _journey_id,
		"checkpoint_id": _journey_checkpoint_id,
		"cycle": _cycle,
		"zone_index": _zone_index,
		"route": [_route[0], _route[1], _route[2]],
		"run_seed": _run_seed,
		"hero_path": _hero_path_for_run() if _away_hero_path.is_empty() else _away_hero_path,
		"relic_stacks": stacks,
		"level": _level,
		"to_next": _to_next,
		"level_progress": _level_progress,
		"missile_power": _missile_power,
		# A core nobody picked up yet goes back into what it was made of, and falls again.
		"missile_progress": _missile_progress \
			+ (_regular_core_progress_escrow if _regular_cores_outstanding > 0 else 0),
		"first_core_collected": _first_missile_core_collected,
		"kills": _kills,
		"kill_score": _kill_score,
		"survived": _survived,
		"lit_count": _lit_count,
		"overcharge_successes": _overcharge_successes,
		"guardian_meetings": meetings,
		"places_seen": seen,
		"shards_awarded": _run_shards_awarded,
		"settled_score": _journey_settled_score,
		"gate_direction": [_gate_direction.x, _gate_direction.y],
		"opening_played": _journey_opening_played,
		"here": here,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
	}


## The score of the current live state, as the result screen would count it.
func _journey_score_total() -> int:
	var score := Score.new()
	score.cycles = maxi(_cycle - 1, 0)
	score.beacons = _lit_count
	score.survived = _survived
	score.level = _level
	score.kills = _kill_score
	return score.total()


## Seal the defeat durably: the journey file carries the final counters with
## the terminal marker, so the title, a relaunch, a backup or a cloud restore
## can never resume this run for free. The previous alive seal rotates into
## the backup behind it. When the write fails the marker stays pending and
## the run cannot be left until the seal lands (see
## `_retry_pending_result_persistence`); wallets and records are untouched.
func _seal_defeat() -> void:
	var tombstone: Dictionary = _journey_snapshot_now(
		_journey_score_total(), false)
	tombstone["ended"] = true
	_journey_snapshot = tombstone
	_journey_defeat_pending = Journey.write_checkpoint(tombstone) != OK


## Fresh human journey, first seconds: the opening plays as a nonmodal voice
## strip while combat stays live, instead of the ActCard→Dialogue pause chain
## that made moving combat read as stuttering. The notebook keeps the full
## text once the night is over.
func _open_fresh_opening() -> void:
	_journey_opening_played = true
	_journey_tip_learned("opening")
	_open_night()


## A guidance tip shows unless a human run already learned it. Tests and
## capture always see the old behavior and never write the record.
func _journey_should_teach(key: String) -> bool:
	return not Journey.armed or not Onboarding.is_done(key)


func _journey_tip_learned(key: String) -> void:
	if Journey.armed:
		Onboarding.mark_done(key)


func _analytics_begin_run() -> void:
	var analytics_enabled: bool = Analytics.enabled()
	_analytics_run_eligible = false
	_analytics_run_id = Analytics.new_run_id()
	if not analytics_enabled:
		return
	var boon_tier: int = 0
	for value in Vault.ranks.values():
		boon_tier += maxi(int(value), 0)
	# Collect follow-up events only for runs whose start actually landed in the atomic queue.
	# Keeping a failed start produces orphan events with no run_started — gone from the funnel while
	# still occupying the queue.
	var started: Dictionary = {
		"hero": _analytics_resource_id(_hero_path_for_run()),
		"boon_tier": mini(boon_tier, 100),
	}
	# The story opens later in `_ready()`, so read which night it will tell.
	_analytics_start_night = Chronicle.tonight() if Journey.armed else 0
	_analytics_add_night(started, _analytics_start_night)
	_analytics_run_eligible = Analytics.track("run_started", started, _analytics_run_id)


## Nights past the story's end count as one, 31.
func _analytics_add_night(properties: Dictionary, night: int) -> void:
	if night > 0:
		properties["night"] = mini(night, StoryNights.MAIN_NIGHTS + 1)


func _bind_analytics_consent_lifecycle() -> void:
	var callback: Callable = Callable(self, "_on_analytics_settings_changed")
	if not Settings.changed.is_connected(callback):
		Settings.changed.connect(callback)


func _on_analytics_settings_changed() -> void:
	if Settings.analytics_consent == Settings.AnalyticsConsent.GRANTED:
		return
	# Revoke does not stop at clearing the Analytics queue. Permanently close this Arena run too so
	# re-consent cannot revive follow-up events under the old run_id.
	_analytics_run_eligible = false
	_analytics_run_id = ""


func _analytics_resource_id(path: String) -> String:
	return path.get_file().get_basename().to_lower()


func _analytics_family_id(family: Relic.Family) -> String:
	match family:
		Relic.Family.STARFALL:
			return "starfall"
		Relic.Family.FULL_MOON:
			return "full_moon"
		Relic.Family.MOON_DANCE:
			return "moon_dance"
		_:
			return "support"


func _analytics_terrain_id() -> String:
	match _encounter_kind():
		RoomKind.Encounter.CROSSFIRE:
			return "field"
		RoomKind.Encounter.CARAVAN:
			return "camp"
		RoomKind.Encounter.SQUALL:
			return "frost"
		RoomKind.Encounter.TIDE:
			return "marsh"
		RoomKind.Encounter.VIGIL:
			return "ruins"
		_:
			return "forest"


func _analytics_elapsed_ms() -> int:
	return clampi(roundi(_survived * 1000.0), 0, 7 * 24 * 60 * 60 * 1000)


func _analytics_track(event_name: String, properties: Dictionary = {}) -> void:
	if _analytics_run_eligible:
		Analytics.track(event_name, properties, _analytics_run_id)


func _analytics_track_overcharge_resolution(
		outcome: String, reward: String = "none") -> void:
	_analytics_track("overcharge_resolved", {
		"outcome": outcome,
		"terrain": _analytics_terrain_id(),
		"cycle": _cycle,
		"duration_ms": maxi(
			_analytics_elapsed_ms() - _analytics_overcharge_started_ms, 0),
		"reward": reward,
	})


func _analytics_tutorial_step(step: String) -> void:
	if _analytics_tutorial_steps.get(step, false):
		return
	_analytics_tutorial_steps[step] = true
	if not _analytics_run_eligible:
		return
	_analytics_track("tutorial_step_completed", {
		"step": step,
		"elapsed_ms": _analytics_elapsed_ms(),
	})


func _analytics_track_run_end(reason: String, score_total: int = -1) -> bool:
	if _analytics_run_end_tracked:
		return false
	if not _analytics_run_eligible:
		return false
	var total: int = score_total
	if total < 0:
		var score: Score = Score.new()
		score.cycles = maxi(_cycle - 1, 0)
		score.beacons = _lit_count
		score.survived = _survived
		score.level = _level
		score.kills = _kill_score
		total = score.total()
	var ended: Dictionary = {
		"reason": reason,
		"cycle": maxi(_cycle - 1, 0),
		"duration_ms": _analytics_elapsed_ms(),
		"score": maxi(total, 0),
		"kills": _kills,
		"beacons": _analytics_total_beacons,
		"guardians": _analytics_guardians,
		"relics": _taken.size(),
		"continues": _analytics_continues,
	}
	_analytics_add_night(ended, maxi(_story_night, _analytics_start_night))
	if not Analytics.track("run_ended", ended, _analytics_run_id):
		return false
	# Close only after the atomic queue save succeeds. On failure, `_exit_tree()` after restart/title
	# can retry with the same run_id and deterministic queue id.
	_analytics_run_end_tracked = true
	return true


## Apply permanent upgrades stored in the vault at run start.
##
## **Something must survive death or players will not come back.** Until now only a high score
## remained, so a good 30-minute run still opened the next one bare at level 1.
##
## Grace only nudges the starting line forward. Each grace has a tier ceiling so long-time players
## are not invincible from the opening — that would make the game **vanish for that player
## alone.**
## **Base values** from character and grace. The starting line before relics.
##
## Called by **both** `_apply_boons()` and `_recompute()`. Splitting them caused a serious bug —
## `_recompute()` reset stats to `Player.DEFAULT_*` and re-applied only relics. Character multipliers
## and grace vanished on the spot.
##
## So **on the first hit, Keeper became Warden.** A character unlocked for 140 shards snapped back
## to the default the moment one relic dropped. Nothing on screen showed it.
##
## Hearts and opening relics are not here. Those happen **once** when the run opens; doing them
## again in recompute would heal and duplicate relics.
func _grace(kind: Boon.Grace) -> float:
	return Vault.grace(kind) + StoryGifts.grace(kind)


func _base_stats() -> void:
	var hero: Hero = _hero_for_run()
	_player.speed = Player.DEFAULT_SPEED * hero.speed_scale \
		+ _grace(Boon.Grace.START_SPEED)
	_player.dash_cooldown_time = Player.DEFAULT_DASH_COOLDOWN * hero.dash_scale
	# This run's weapon bases. Price and vfx_tier never enter: only the profile row.
	var melee: Dictionary = HeroWeapons.melee_spec(hero.attack_profile)
	var ranged: Dictionary = HeroWeapons.ranged_spec(hero.attack_profile)
	_player.attack_range = float(melee["reach"])
	_player.attack_arc = float(melee["arc"])
	_melee_base_cd = float(melee["cooldown"])
	_melee_spec_mult = float(melee["damage"])
	_ranged_base_cd = float(ranged["cooldown"])
	_ranged_spec_mult = float(ranged["damage"])
	_ranged_range = float(ranged["range"])
	_ranged_lanes = maxi(int(ranged["lanes"]), 1)
	_ranged_fan = float(ranged["fan"])
	_ranged_speed = float(ranged["speed"])
	_ranged_blast = float(ranged["blast"])
	_arrow_pierce = 1 + maxi(int(ranged["pierce"]), 0)
	var edge: float = 1.0 + Vault.level_edge(_hero_path_for_run())
	_damage_mult *= hero.damage_scale * edge * (1.0 + _grace(Boon.Grace.START_DAMAGE))
	_arrow_mult *= hero.damage_scale * edge * (1.0 + _grace(Boon.Grace.START_DAMAGE))
	_dew_multiplier *= 1.0 + _grace(Boon.Grace.DEW_LUCK)


func _apply_boons() -> void:
	# Character first; grace stacks on top —
	# reverse the order and the multipliers overwrite each other, wiping Keeper's damage bonus.
	var hero: Hero = _hero_for_run()
	_max_health = mini(
		hero.health + int(_grace(Boon.Grace.START_HEALTH)),
		MAX_HEALTH_LIMIT)
	_hud.set_max_health(_max_health)
	_health = _max_health

	_base_stats()
	_settle_rates()

	# A resumed journey feeds its saved stacks instead (see `_journey_restore_segment`),
	# which already include opening and grace relics. Granting here too would double them.
	if _journey_resuming:
		return
	# Start holding the character's fixed relics. **This splits characters the most** —
	# same map, same spirits, but opening with orbiting orbs versus a spreading ripple is a
	# different game.
	for path in hero.opening:
		_on_relic_picked(_relic.take_named(path), false, "opening")

	# Grace picks are random among survival/move relics. Handing out up to two attack relics
	# lets long-played saves skip early weapon-growth steps.
	for i in int(_grace(Boon.Grace.START_RELIC)):
		_on_relic_picked(_relic.take_random_support(), false, "opening")


## If entered via a test button, build that state. Debug builds only.
##
## **Late game cannot be fixed if it cannot be opened.** Auto input cannot dodge and dies in
## about a minute; a human playing 20 minutes means 20 minutes per number change.
## Pre-grant relics here and the level-40 screen appears in one second.
func _apply_test_boost() -> void:
	var boost: Array = TestLauncher.take_boost(get_tree())
	if boost.size() < 2:
		return

	_cycle = maxi(int(boost[1]), 1)
	_hud.set_cycle(_cycle)
	# The test cycle is applied after the room is built, so terrain must be realigned too.
	# Without this line, the `cycle 3` button still leaves the first cycle's night forest.
	_change_world(false)
	# Beacon candidates must be checked against the new structure list after the room changes.
	_place_beacons()

	# Push survived time too. **Skip this and the test lies** —
	# spawn interval and spirit kinds are all driven by `_survived`, so entering cycle 5 at 0
	# gives early density where enemies walk in one by one.
	# We almost judged that state as late game and decided "DPS is weak."
	_survived = 60.0 * float(_cycle)
	_hud.set_survived(_survived)

	# Feed the same stress build for the level. Random means one run is a light survival kit and
	# the next is max meteor fire — before/after numbers cannot compare.
	var want: int = maxi(int(boost[0]), 1)
	for i in want - 1:
		var path: String = TEST_STRESS_RELICS[i % TEST_STRESS_RELICS.size()]
		_on_relic_picked(_relic.take_named(path), false)
	_level = want
	# Change only the level number and leave the threshold at 3, and the first three kills open the
	# Lv21 panel and freeze the late-game perf dashboard. That value made us mistake a test peak for a
	# game bottleneck. Grow the threshold the same number of times as reaching the target level.
	_to_next = LEVEL_FIRST
	for i in want - 1:
		_to_next = mini(int(ceil(float(_to_next) * LEVEL_GROWTH)), LEVEL_CAP)
	_level_progress = 0
	_missile_power = MissileProgression.MAX_POWER
	_missile_progress = 0
	_first_missile_core_collected = true
	_refresh_missile_hud()

	# Fill enemies too.
	#
	# **Skip this and there is nothing to measure DPS on.** Spirits walk in from the map rim, so a
	# fresh run's screen is empty. Holding forty relics with nothing to hit was misread as
	# "missiles are not firing." Almost judged that way once.
	#
	# Spawning three packs in one frame stacks SpriteFrames builds for 31 spirits and causes a CPU
	# stall normal play never sees. Keep the combat density, but let them enter with breathing room
	# like a real raid so the numbers represent the game.
	_test_raid()
	for i in range(1, 3):
		get_tree().create_timer(0.8 * float(i), false).timeout.connect(_test_raid)


## Queued test raid. Do not spawn new spirits after the result screen or a scene change.
func _test_raid() -> void:
	if _over or _transitioning or _escape_active or not is_inside_tree():
		return
	_raid()



## Next action chosen on the result screen. Run it immediately.
##
## Even for a ladder-worthy score, **do not ask for a name first.** Pressing retry and hitting
## name entry first turns recording into a toll, not a reward. Open recording only from the
## result screen's dedicated button (RESULT_RECORD).
func _on_result_dismissed(action: ResultAction) -> void:
	_pending_result_action = action
	_finish_result_action()


## Result screen's record button. Opens the ladder panel; closing it returns to results.
## A verified named player records under the account's handle with no
## re-ask; everyone else gets the classic typed name.
func _on_result_record() -> void:
	if not _retry_pending_result_persistence():
		_result.reopen_after_failed_continue()
		return
	# **Always hide the result screen.** The ladder panel's dim is 0.82, so the score breakdown and
	# name field stack on one screen behind it. That is how it actually captured.
	_result.visible = false
	var handle: String = str(Vault.verified_name_for_account(
		Journey.active_account).get("display", ""))
	if handle.is_empty():
		_ladder.ask(
			_board_score,
			_board_rank,
			_board_cycles,
			_hero_path_for_run(),
			_board_run_id(),
		)
		return
	_ladder.ask_named(
		handle,
		_board_score,
		_board_rank,
		_board_cycles,
		_hero_path_for_run(),
		_board_run_id(),
	)


## Ladder recording accepts the same final score from the same run only once. Even with analytics
## off, `_analytics_begin_run()` still makes a temp run ID first; reinforce the same boundary here
## for callers that never hit that init, like flow tests that never enter the tree.
func _board_run_id() -> String:
	if _analytics_run_id.is_empty():
		_analytics_run_id = Analytics.new_run_id()
	return _analytics_run_id


## Ladder panel closed. If it was opened from the result record button, return to results and
## take the choice again. (Retry/shrine used to route through recording and resume a pending
## action here — now that path is the record button only.)
func _on_ladder_closed() -> void:
	if _pending_result_action != ResultAction.NONE:
		_finish_result_action()
		return
	_result.reopen_after_failed_continue()


## Closing the ladder does not change the earlier "retry" or "shrine" pick.
func _finish_result_action() -> void:
	if not _retry_pending_result_persistence():
		# Leaving a failed button queued for auto-run means picking record next still jumps to the old
		# destination the moment the ladder closes. Only re-offer the choice.
		_pending_result_action = ResultAction.NONE
		_result.reopen_after_failed_continue()
		return
	var action: ResultAction = _pending_result_action
	_pending_result_action = ResultAction.NONE
	match action:
		ResultAction.SHRINE:
			_return_to_title(true)
		ResultAction.GO_ON:
			_go_on()
		_:
			# Retry starts over: the sealed defeat stays sealed and the
			# reloaded scene begins a new journey. The button says so on screen.
			_restart()


## Handle both persistent results of a finished run at the same boundary. If either fails, keep the
## successful side committed and leave only the failed side pending.
func _persist_finished_result(total_score: int, rank: String) -> bool:
	var record_result: int = _submit_run_record(total_score, rank)
	# Journey runs settle through the receipt ledger (exactly once per
	# checkpoint); every other run keeps the legacy caller-base settlement.
	if Journey.armed:
		_settle_journey_receipt(_journey_finish_receipt_cid(), total_score)
	else:
		_settle_run_reward(total_score)
	return record_result == Records.SubmitResult.SAVED


## The receipt a terminal settlement submits: the sealed checkpoint's id, or
## the live counter when no checkpoint write has succeeded yet.
func _journey_finish_receipt_cid() -> int:
	if not _journey_snapshot.is_empty():
		return int(_journey_snapshot.get("checkpoint_id", 0))
	return _journey_checkpoint_id


func _settle_run_reward(total_score: int) -> bool:
	var result: Dictionary = _vault_settle_run_score(
		total_score, _run_shards_awarded)
	var status: int = int(result.get(
		"status", Vault.RunSettlementStatus.SAVE_FAILED))
	if status == Vault.RunSettlementStatus.APPLIED:
		var awarded: int = int(result.get("awarded", 0))
		if awarded <= 0:
			_mark_run_settlement_pending(total_score)
			return false
		_run_shards_awarded += awarded
	elif status != Vault.RunSettlementStatus.NO_CHANGE:
		_mark_run_settlement_pending(total_score)
		return false
	_run_settlement_pending = false
	_pending_run_settlement_score = 0
	return true


func _mark_run_settlement_pending(total_score: int) -> void:
	_pending_run_settlement_score = maxi(
		_pending_run_settlement_score, total_score) \
		if _run_settlement_pending else total_score
	_run_settlement_pending = true


func _submit_run_record(total_score: int, rank: String) -> int:
	var result: int = _records_submit_result(total_score, rank)
	if result == Records.SubmitResult.SAVE_FAILED:
		if not _record_submission_pending or total_score >= _pending_record_score:
			_pending_record_score = total_score
			_pending_record_rank = rank
		_record_submission_pending = true
		return result
	_record_submission_pending = false
	_pending_record_score = 0
	_pending_record_rank = "D"
	return result


## Shared retry door for result buttons, recording, continue, and shop travel.
## Attempt both saves so one failure cannot block the other side's recovery.
## A defeat whose terminal seal failed lands last, after a recovered
## settlement refreshes its echo: leaving with the older alive file still in
## place would offer a free continuation.
func _retry_pending_result_persistence() -> bool:
	var awarded_before: int = _run_shards_awarded
	var settlement_ok: bool = true
	if _run_settlement_pending:
		settlement_ok = _settle_run_reward(_pending_run_settlement_score)
	if _journey_receipt_pending:
		var receipt_ok: bool = _settle_journey_receipt(
			_journey_receipt_pending_cid, _journey_receipt_pending_score)
		settlement_ok = settlement_ok and receipt_ok

	var record_ok: bool = true
	var record_saved: bool = false
	if _record_submission_pending:
		var record_result: int = _submit_run_record(
			_pending_record_score, _pending_record_rank)
		record_ok = record_result != Records.SubmitResult.SAVE_FAILED
		record_saved = record_result == Records.SubmitResult.SAVED

	var defeat_ok: bool = true
	if _journey_defeat_pending:
		if Journey.armed and not _journey_snapshot.is_empty():
			_journey_snapshot["shards_awarded"] = _run_shards_awarded
			_journey_snapshot["settled_score"] = maxi(
				int(_journey_snapshot.get("settled_score", 0)),
				_journey_score_total())
			if Journey.write_checkpoint(_journey_snapshot) == OK:
				_journey_defeat_pending = false
		else:
			_journey_defeat_pending = false
		defeat_ok = not _journey_defeat_pending

	if _result != null and _result.visible \
			and (record_saved or awarded_before != _run_shards_awarded):
		# Do not replay an already-revealed result; only correct the stored values.
		_result.refresh_persistence(record_saved, _run_shards_awarded)
	return settlement_ok and record_ok and defeat_ok


## Small boundary where result-persistence regression tests inject save failure and recovery.
func _vault_settle_run_score(total_score: int, already_awarded: int) -> Dictionary:
	return Vault.settle_run_score(total_score, already_awarded)


func _records_submit_result(total_score: int, rank: String) -> int:
	return Records.submit_result(total_score, rank)


## Called by debug tools. Dying mid-check means starting over, so this is needed.
func debug_heal() -> void:
	_set_health(_max_health)


## Multiply damage by ten. **Called by debug-build-only tools.**
func debug_boost_damage() -> void:
	_damage_mult *= 10.0
	_arrow_mult *= 10.0
	_settle_rates()


## Toggle invulnerability and return the new state. **Called by debug-build-only tools.**
func debug_shield() -> bool:
	_shielded = not _shielded
	return _shielded


## Instantly act as if ten moon embers were picked up. Check the new combat loop's VFX and numbers.
func debug_awaken() -> void:
	_moonfire_charge = MOONFIRE_MAX
	_activate_moonfire(false)


## Walk hit → missile-power eject → recover without waiting on the live path.
func debug_take_hit() -> void:
	var capture_requested: bool = _consume_debug_missile_capture_request()
	var missile_power_before: int = _missile_power
	_invulnerable = 0.0
	_on_player_hit(_player.position + Vector2.RIGHT * 24.0)
	if capture_requested:
		# **No further hits after this one.** Capture requires "exactly one ejected core," but after
		# pack-unit spawning the short i-frames ended and a second hit landed, making two cores. iPad's
		# slower round-trip hits this especially often. Hold i-frames longer only for the
		# capture window.
		_invulnerable = 600.0
		# Publish state only after _spawn_missile_core() has deferred the real node attach. The file's
		# presence then proves an orange core is also on screen.
		_publish_debug_missile_capture.call_deferred(missile_power_before)


func _consume_debug_missile_capture_request() -> bool:
	if not OS.is_debug_build() \
			or not FileAccess.file_exists(DEBUG_MISSILE_CAPTURE_REQUEST_PATH):
		return false
	# CoreDevice appDataContainer supports overwrite but has no delete API.
	# Do not consume a host `{}` disarm trace as a real hit request.
	if FileAccess.get_file_as_string(
			DEBUG_MISSILE_CAPTURE_REQUEST_PATH).strip_edges() == "{}":
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(
		DEBUG_MISSILE_CAPTURE_REQUEST_PATH)) == OK


## Shot 03 proves "a core is present" with a real Sprite, not a counter.
## Tests also mutate this snapshot directly to reject hidden, transparent, off-screen, or wrong textures.
func _debug_missile_core_capture_visual_state() -> Dictionary:
	if not OS.is_debug_build() or not is_inside_tree():
		return {}
	var ejected_cores: Array[Node] = []
	for candidate in get_tree().get_nodes_in_group("missile_cores"):
		if is_instance_valid(candidate) \
				and not candidate.is_queued_for_deletion() \
				and bool(candidate.get("ejected")):
			ejected_cores.append(candidate)
	var state: Dictionary = {
		"ejected_core_count": ejected_cores.size(),
		"core_visible_in_tree": false,
		"core_effective_alpha": 0.0,
		"core_opaque": false,
		"core_onscreen": false,
		"core_texture_path": "",
		"core_texture_matches": false,
		"core_visible_draw_rect_positive": false,
		"ready": false,
	}
	if ejected_cores.size() != 1:
		return state
	var core: CanvasItem = ejected_cores[0] as CanvasItem
	var sprite: Sprite2D = ejected_cores[0].get_node_or_null("Sprite") as Sprite2D
	if core == null or sprite == null:
		return state
	var viewport_rect: Rect2 = get_viewport().get_visible_rect()
	var core_visible_in_tree: bool = core.is_visible_in_tree() \
		and sprite.is_visible_in_tree()
	var core_effective_alpha: float = _debug_effective_canvas_alpha(sprite)
	var core_opaque: bool = core_effective_alpha >= 0.99
	var core_onscreen: bool = viewport_rect.has_point(
		core.get_global_transform_with_canvas().origin)
	var core_texture_path: String = str(sprite.texture.resource_path) \
		if sprite.texture != null else ""
	var core_texture_matches: bool = sprite.texture == MISSILE_CORE_TEXTURE \
		and core_texture_path == MISSILE_CORE_TEXTURE_PATH
	var sprite_rect: Rect2 = sprite.get_rect()
	var visible_draw_rect_positive: bool = sprite.texture != null \
		and sprite_rect.has_area() \
		and _debug_canvas_rect(sprite, sprite_rect).intersection(
			viewport_rect).has_area()
	state.merge({
		"core_visible_in_tree": core_visible_in_tree,
		"core_effective_alpha": core_effective_alpha,
		"core_opaque": core_opaque,
		"core_onscreen": core_onscreen,
		"core_texture_path": core_texture_path,
		"core_texture_matches": core_texture_matches,
		"core_visible_draw_rect_positive": visible_draw_rect_positive,
		"ready": core_visible_in_tree and core_opaque and core_onscreen \
			and core_texture_matches and visible_draw_rect_positive,
	}, true)
	return state


func _debug_effective_canvas_alpha(item: CanvasItem) -> float:
	var alpha: float = 1.0
	var current: CanvasItem = item
	var own_item: bool = true
	while current != null:
		alpha *= current.modulate.a
		if own_item:
			alpha *= current.self_modulate.a
		own_item = false
		current = current.get_parent() as CanvasItem
	return alpha


func _debug_canvas_rect(item: CanvasItem, local_rect: Rect2) -> Rect2:
	var canvas_transform: Transform2D = item.get_global_transform_with_canvas()
	var top_left: Vector2 = canvas_transform * local_rect.position
	var top_right: Vector2 = canvas_transform * Vector2(
		local_rect.end.x, local_rect.position.y)
	var bottom_left: Vector2 = canvas_transform * Vector2(
		local_rect.position.x, local_rect.end.y)
	var bottom_right: Vector2 = canvas_transform * local_rect.end
	var minimum := Vector2(
		minf(minf(top_left.x, top_right.x), minf(bottom_left.x, bottom_right.x)),
		minf(minf(top_left.y, top_right.y), minf(bottom_left.y, bottom_right.y)))
	var maximum := Vector2(
		maxf(maxf(top_left.x, top_right.x), maxf(bottom_left.x, bottom_right.x)),
		maxf(maxf(top_left.y, top_right.y), maxf(bottom_left.y, bottom_right.y)))
	return Rect2(minimum, maximum - minimum)


func _publish_debug_missile_capture(missile_power_before: int) -> void:
	if not OS.is_debug_build() \
			or _over \
			or not is_inside_tree() \
			or _missile_power != missile_power_before - 1 \
			or _ejected_cores_outstanding != 1:
		return
	var core_visual_before_pause: Dictionary = \
		_debug_missile_core_capture_visual_state()
	if not bool(core_visual_before_pause.get("ready", false)):
		return
	var terrain_path: String = str(_room.kind.resource_path) \
		if is_instance_valid(_room) and _room.kind != null else ""
	var world_key: String = str(_world_step().get("name", ""))
	var time_step: Dictionary = _time_step()
	var time_key: String = str(time_step.get("name", ""))
	var expected_tone: Color = time_step.get("tone", Color.TRANSPARENT) * _cycle_shade()
	var applied_tone: Color = _rooms_root.modulate
	var time_tone_applied: bool = applied_tone.is_equal_approx(expected_tone)
	# 03 is an ad shot of the night forest at Lv10 · cycle 1. Pin real Arena state too so the same
	# banner and core on another preset or terrain cannot pass.
	if _level != 10 or _cycle != 1 or _zone_index != 0 \
			or terrain_path != "res://resources/rooms/forest.tres" \
			or world_key != "WORLD_FOREST" or _lit_count != 0 \
			or time_key != "TIME_NIGHT" or not time_tone_applied \
			or _transitioning or _escape_active:
		return

	var expected_text: String = tr("MISSILE_DROPPED") % [
		missile_power_before, _missile_power]
	_hud.debug_lock_capture_banner(
		expected_text, Color(1.0, 0.58, 0.42, 1))
	var banner: Dictionary = _hud.debug_capture_banner_snapshot()
	# Publishing the state file first lets the host read JSON before cores are paused.
	# Write core_capture_paused=true only after every real ejected core is paused.
	for core in get_tree().get_nodes_in_group("missile_cores"):
		if is_instance_valid(core) \
				and not core.is_queued_for_deletion() \
				and bool(core.get("ejected")) \
			and core.has_method("set_transition_paused"):
			core.set_transition_paused(true)
	# Even if pause regresses into hiding nodes or changing transforms, do not publish the previous
	# snapshot. Stop every motion source, then re-read the live sprites.
	var core_visual: Dictionary = _debug_missile_core_capture_visual_state()
	if not bool(core_visual.get("ready", false)):
		for core in get_tree().get_nodes_in_group("missile_cores"):
			if is_instance_valid(core) \
					and not core.is_queued_for_deletion() \
					and bool(core.get("ejected")) \
					and core.has_method("set_transition_paused"):
				core.set_transition_paused(false)
		_hud.debug_unlock_capture_banner()
		return
	var published: bool = _write_debug_missile_capture_state({
		"schema": 1,
		"kind": "missile_core_recovery",
		"scene": "arena",
		"over": _over,
		"game_locale": TranslationServer.get_locale(),
		"level": _level,
		"cycle": _cycle,
		"zone_index": _zone_index,
		"terrain_path": terrain_path,
		"world_key": world_key,
		"lit_beacons": _lit_count,
		"transitioning": _transitioning,
		"escape_active": _escape_active,
		"time_key": time_key,
		"time_tone": _debug_color_array(expected_tone),
		"applied_time_tone": _debug_color_array(applied_tone),
		"time_tone_applied": time_tone_applied,
		"banner_key": "MISSILE_DROPPED",
		"expected_banner_text": expected_text,
		"actual_banner_text": str(banner.get("text", "")),
		"banner_visible": bool(banner.get("visible", false)),
		"banner_locked": bool(banner.get("locked", false)),
		"missile_power_before": missile_power_before,
		"missile_power_after": _missile_power,
		"ejected_cores_outstanding": _ejected_cores_outstanding,
		"ejected_core_count": int(core_visual.get("ejected_core_count", 0)),
		"core_visible_in_tree": bool(core_visual.get(
			"core_visible_in_tree", false)),
		"core_effective_alpha": float(core_visual.get(
			"core_effective_alpha", 0.0)),
		"core_opaque": bool(core_visual.get("core_opaque", false)),
		"core_onscreen": bool(core_visual.get("core_onscreen", false)),
		"core_texture_path": str(core_visual.get("core_texture_path", "")),
		"core_texture_matches": bool(core_visual.get(
			"core_texture_matches", false)),
		"core_visible_draw_rect_positive": bool(core_visual.get(
			"core_visible_draw_rect_positive", false)),
		"core_capture_paused": true,
	})
	_debug_missile_capture_active = published
	if not published:
		for core in get_tree().get_nodes_in_group("missile_cores"):
			if is_instance_valid(core) \
					and not core.is_queued_for_deletion() \
					and bool(core.get("ejected")) \
					and core.has_method("set_transition_paused"):
				core.set_transition_paused(false)
		_hud.debug_unlock_capture_banner()


func _write_debug_missile_capture_state(state: Dictionary) -> bool:
	var encoded: String = JSON.stringify(state)
	var output: FileAccess = FileAccess.open(
		DEBUG_MISSILE_CAPTURE_TEMP_PATH, FileAccess.WRITE)
	if output == null or not output.store_string(encoded):
		if output != null:
			output.close()
		return false
	output.flush()
	var write_error: Error = output.get_error()
	output.close()
	if write_error != OK \
			or FileAccess.get_file_as_string(DEBUG_MISSILE_CAPTURE_TEMP_PATH) != encoded:
		return false
	if FileAccess.file_exists(DEBUG_MISSILE_CAPTURE_STATE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(
			DEBUG_MISSILE_CAPTURE_STATE_PATH))
	return DirAccess.rename_absolute(
		ProjectSettings.globalize_path(DEBUG_MISSILE_CAPTURE_TEMP_PATH),
		ProjectSettings.globalize_path(DEBUG_MISSILE_CAPTURE_STATE_PATH)) == OK


func _invalidate_debug_missile_capture() -> void:
	if not _debug_missile_capture_active:
		return
	_debug_missile_capture_active = false
	for path in [DEBUG_MISSILE_CAPTURE_STATE_PATH, DEBUG_MISSILE_CAPTURE_TEMP_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if is_instance_valid(_hud):
		_hud.debug_unlock_capture_banner()


## Do not leave proof of a previous live core when the scene changes without ending the run.
func _exit_tree() -> void:
	Thrift.fighting = false
	PickupMagnet.scale = 1.0
	_hit_stop.release()
	HostilePace.value = 1.0
	_invalidate_debug_missile_capture()
	if _overcharge_beacon != null:
		# Close unfinished defense so app exit or scene swap also drops out of the choice denominator.
		_analytics_track_overcharge_resolution("abandoned")
		_overcharge_beacon = null
	if not _analytics_run_end_tracked:
		_analytics_track_run_end(
			_analytics_run_end_reason if not _analytics_run_end_reason.is_empty() else "quit")


## Raise the moon wheel one rank. Compare base → afterglow → meteor shower without waiting.
func debug_upgrade_disc() -> void:
	_on_relic_picked(_relic.take_next_disc())


func debug_upgrade_full_moon() -> void:
	_on_relic_picked(_relic.take_next_family(Relic.Family.FULL_MOON))


func debug_upgrade_moon_dance() -> void:
	_on_relic_picked(_relic.take_next_family(Relic.Family.MOON_DANCE))


## Light only this terrain's beacons. Lighting a hidden next-terrain beacon directly breaks travel state.
func debug_light_next_beacon() -> void:
	if _over or _transitioning or _lit_count >= _beacons.size():
		return
	var beacon: Node2D = _beacons[clampi(_zone_index, 0, _beacons.size() - 1)]
	if not beacon.lit:
		beacon.ignite()


## Walk beacon→gate→next terrain three times on the real state machine to reach the guardian.
func debug_complete_route() -> void:
	if _over or _transitioning:
		return
	while _lit_count < _beacons.size() and not _over:
		debug_light_next_beacon()
		await get_tree().create_timer(0.08, false).timeout
		if _escape_active:
			_on_gate_entered()
			while _transitioning and is_inside_tree():
				await get_tree().process_frame


## For device review, keep the summoned guardian's body and pattern on screen.
##
## Live play's `_summon_guardian()` must always use the farthest point. Only this debug entry
## moves position; terrain guardian resources, HP, and behavior stay untouched.
func debug_stage_guardian() -> void:
	if not OS.is_debug_build() or _guardian == null \
			or not is_instance_valid(_guardian) or not is_instance_valid(_room) \
			or _over:
		return
	var radius: float = float(_guardian.terrain_radius()) \
		if _guardian.has_method("terrain_radius") else 14.0
	var staged: Vector2 = _debug_guardian_capture_target()
	_guardian.position = _room.nearest_clear(staged, radius)
	_guardian.set("velocity", Vector2.ZERO)
	_guardian.reset_physics_interpolation()


func _debug_guardian_capture_target() -> Vector2:
	var viewport_rect: Rect2 = get_viewport().get_visible_rect()
	var player_canvas: Vector2 = _player.get_global_transform_with_canvas().origin
	var target_x_fraction: float = GUARDIAN_CAPTURE_TARGET_RIGHT_X \
		if player_canvas.x <= viewport_rect.get_center().x \
		else GUARDIAN_CAPTURE_TARGET_LEFT_X
	var target_canvas: Vector2 = viewport_rect.position + Vector2(
		viewport_rect.size.x * target_x_fraction,
		viewport_rect.size.y * GUARDIAN_CAPTURE_TARGET_Y)
	var target_global: Vector2 = get_viewport().get_canvas_transform().affine_inverse() \
		* target_canvas
	return to_local(target_global)


func _debug_hold_guardian_capture() -> void:
	if not OS.is_debug_build() or not _debug_guardian_capture_active:
		return
	debug_stage_guardian()
	# Do not export ready while prior-frame arrows/meteors linger or a new volley covers the guardian.
	# While active, `_process()` below also creates no new auto attacks.
	_clear_friendly_projectiles()


func _debug_queue_free_group(group: StringName) -> void:
	if not OS.is_debug_build():
		return
	for node in get_tree().get_nodes_in_group(group):
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			node.queue_free()


func _debug_live_group_count(group: StringName) -> int:
	if not OS.is_debug_build():
		return 0
	var count: int = 0
	for node in get_tree().get_nodes_in_group(group):
		# Nodes stay in the real draw tree even after queue_free is reserved. Do not open clean proof
		# until the next frame makes is_inside_tree() false.
		if is_instance_valid(node) and node.is_inside_tree():
			count += 1
	return count


func _debug_hero_direction_pickup_count() -> int:
	var seen: Dictionary = {}
	for group in HERO_DIRECTION_PICKUP_GROUPS:
		for node in get_tree().get_nodes_in_group(group):
			if is_instance_valid(node) and node.is_inside_tree():
				seen[node.get_instance_id()] = true
	return seen.size()


## Keep a real gameplay scene with no enemies. Do not disable input, Player physics, or Camera2D.
func _debug_hold_hero_direction_capture() -> void:
	if not OS.is_debug_build() or not _debug_hero_direction_capture_active:
		return
	get_tree().paused = false
	_tutorial_step = 4
	_capture_progress_frozen = true
	_shielded = true
	_invulnerable = 2_000_000_000.0
	_raid_queue.clear()
	_raid_spawn_left = 0.0
	_pending_dews = 0
	_pending_embers = 0
	_ember_positions.clear()
	_ember_elites.clear()
	_ember_sources.clear()
	_cycle_reward_pending = false
	_cycle_reward_queued = false
	_relic_offer_queued = false
	_owed = 0
	_combo = 0
	_combo_left = 0.0
	_combo_tier = 0
	_moonfire_charge = 0.0
	_moonfire_left = 0.0
	_moonfire_on = false
	_moonfire_locked = false
	_combat_hud_queued = false
	_escape_active = false
	_escape_waves_spawned = 0
	_gate.close()
	for beacon in _beacons:
		if beacon.lit or beacon.get_charge() > 0.0:
			beacon.reset()
		beacon.freeze()
	_lit_count = 0
	_hud.set_combo(0, 0)
	_hud.set_beacons(0, _beacons.size())
	_hud.set_moonfire(0.0, false, false)
	_hud.clear_missile_recovery()
	_apply_time_tone(false)

	_debug_queue_free_group(&"spirits")
	_debug_queue_free_group(&"hostile_projectiles")
	_debug_queue_free_group(&"friendly_projectiles")
	for group in HERO_DIRECTION_PICKUP_GROUPS:
		_debug_queue_free_group(group)
	_spirits.clear()
	_guardian = null
	_debug_guardian_capture_active = false
	_hud.set_boss(false)

	if _ring != null and is_instance_valid(_ring):
		_ring.set_physics_process(false)
		if not _ring.is_queued_for_deletion():
			_ring.queue_free()
	elif _ring != null:
		_ring = null
	if _ripple != null and is_instance_valid(_ripple):
		_ripple.set_physics_process(false)
		if not _ripple.is_queued_for_deletion():
			_ripple.queue_free()
	elif _ripple != null:
		_ripple = null
	_player.debug_set_direction_capture_vfx_suppressed(true)

	_hud.debug_unlock_capture_banner()
	_hud.set_banner_suppressed(true)
	_pause.set_overlay_visible(false)
	_result.visible = false
	_relic.visible = false
	_settings.visible = false
	_credits.visible = false
	_ladder.visible = false
	_zone_wipe.visible = false
	if _flash != null and _flash.is_valid():
		_flash.kill()
	_flash = null
	_hit_flash.modulate.a = 0.0
	_stop_shake()


func _debug_hero_direction_visual_state() -> Dictionary:
	var state: Dictionary = {
		"hero_resource_path": _hero_path_for_run(),
		"hero_resource_loaded": false,
		"hero_body_present": false,
		"hero_body_visible_in_tree": false,
		"hero_body_effective_alpha": 0.0,
		"hero_body_opaque": false,
		"hero_facing": "",
		"hero_motion": "",
		"hero_body_rect": [0.0, 0.0, 0.0, 0.0],
		"hero_body_fully_inside_viewport": false,
		"hero_visual_ready": false,
	}
	if not OS.is_debug_build() or not is_instance_valid(_player):
		return state
	var hero: Hero = _hero_for_run()
	var hero_path: String = _hero_path_for_run()
	var pose: Node2D = _player.get_node_or_null("Pose") as Node2D
	if hero == null or pose == null:
		return state
	_player.force_update_transform()
	pose.force_update_transform()
	var walking: bool = bool(_player.get("_walking"))
	var facing_name: String = str(Player.FACING_NAMES[
		clampi(int(_player.facing), 0, Player.FACING_NAMES.size() - 1)])
	var canvas_rect: Rect2 = _debug_canvas_rect(pose, Player.BODY_BOX)
	var inside_viewport: bool = canvas_rect.has_area() and _debug_rect_fully_inside(
		canvas_rect, get_viewport().get_visible_rect())
	var effective_alpha: float = _debug_effective_canvas_alpha(pose)
	var resource_loaded: bool = not hero_path.is_empty() \
		and hero.resource_path == hero_path
	state.merge({
		"hero_resource_path": hero_path,
		"hero_resource_loaded": resource_loaded,
		"hero_body_present": true,
		"hero_body_visible_in_tree": pose.is_visible_in_tree(),
		"hero_body_effective_alpha": effective_alpha,
		"hero_body_opaque": effective_alpha >= 0.99,
		"hero_facing": facing_name,
		"hero_motion": ("walk_" if walking else "idle_") + facing_name,
		"hero_body_rect": _debug_rect_values(canvas_rect),
		"hero_body_fully_inside_viewport": inside_viewport,
		"hero_visual_ready": resource_loaded and pose.is_visible_in_tree() \
			and effective_alpha >= 0.99 and inside_viewport,
	}, true)
	return state


func _debug_friendly_projectile_count() -> int:
	var count: int = 0
	for projectile in get_tree().get_nodes_in_group("friendly_projectiles"):
		# Even on the same frame queue_free() is reserved, the node can still sit in the tree and draw
		# list. Do not open proof until the next frame actually removes it.
		if is_instance_valid(projectile):
			count += 1
	return count


func _debug_guardian_capture_focus_rect(viewport_rect: Rect2) -> Rect2:
	return Rect2(
		viewport_rect.position + viewport_rect.size * GUARDIAN_CAPTURE_FOCUS_POSITION,
		viewport_rect.size * GUARDIAN_CAPTURE_FOCUS_SIZE)


func debug_prepare_store_capture(request: Dictionary) -> void:
	if not OS.is_debug_build():
		return
	var kind: String = str(request.get("kind", ""))
	if kind == "hero_direction":
		var request_signature: String = "%s|%s|%s" % [
			str(request.get("nonce", "")),
			str(request.get("hero_resource_path", "")),
			str(request.get("direction", "")),
		]
		if request_signature != _debug_hero_direction_request_signature:
			_debug_hero_direction_request_signature = request_signature
			_debug_hero_direction_clean_frames = 0
			_debug_hero_direction_last_process_frame = -1
		_debug_hero_direction_capture_active = true
		# Do not fake existing progress to 0. Hold stops the later combat clock, the callback guard rejects
		# only new progress, and ready verifies the real Lv/kills/HP below as
		# they are.
		_capture_progress_frozen = true
		_debug_hold_hero_direction_capture()
	elif kind == "moonlight_barrage":
		# This preset really builds missile power 8 but does not turn on moonfire awakening.
		# So do not invent awakening copy — pin the volley-complete line that appears when the real max
		# core is collected. On slow tablets, do not mistake a mid pop-Tween frame for the
		# review master.
		if _missile_power == MissileProgression.MAX_POWER:
			_hud.debug_lock_capture_banner(tr("MISSILE_COMPLETE") % [
				_missile_power, MissileProgression.MAX_POWER],
				Color(1.0, 0.84, 0.42, 1))
	elif kind == "field_guardian":
		# On slow devices the automator's first place request can arrive before the three-beacon terrain
		# transition finishes. Re-place from the frame the guardian actually exists to remove the race
		# where summon succeeds but the body stays off-screen.
		_debug_guardian_capture_active = true
		_debug_hold_guardian_capture()
		if _guardian != null and is_instance_valid(_guardian) \
				and _guardian.get("kind") is SpiritKind:
			var guardian_kind: SpiritKind = _guardian.kind as SpiritKind
			_hud.debug_lock_capture_banner(tr("GUARDIAN_INTRO") % [
				tr(guardian_kind.display_name), tr(guardian_kind.guardian_rule)],
				guardian_kind.boss_accent)


## Shot 04's boss needs more than a `_guardian` reference — the currently drawn
## AnimatedSprite2D frame must exist too. Read the live node's alpha and transformed draw rect so
## hidden, tiny-scale, or off-screen states cannot pass on JSON alone.
func _debug_guardian_capture_visual_state() -> Dictionary:
	var state: Dictionary = {
		"guardian_body_present": false,
		"guardian_root_visible_in_tree": false,
		"guardian_body_visible_in_tree": false,
		"guardian_root_effective_alpha": 0.0,
		"guardian_body_effective_alpha": 0.0,
		"guardian_root_opaque": false,
		"guardian_body_opaque": false,
		"guardian_model": "",
		"guardian_model_matches_field": false,
		"guardian_draw_rect_positive": false,
		"guardian_draw_rect_intersects_viewport": false,
		"guardian_draw_rect": [0.0, 0.0, 0.0, 0.0],
		"guardian_focus_rect": [0.0, 0.0, 0.0, 0.0],
		"guardian_draw_rect_fully_inside_viewport": false,
		"guardian_draw_rect_inside_focus": false,
		"guardian_draw_center_inside_focus": false,
		"guardian_player_canvas_distance": 0.0,
		"guardian_separated_from_player": false,
		"guardian_central_composition": false,
		"guardian_visual_ready": false,
	}
	if not OS.is_debug_build() or _guardian == null \
			or not is_instance_valid(_guardian) or not _guardian.is_inside_tree():
		return state
	var root: CanvasItem = _guardian as CanvasItem
	var pose: Node2D = _guardian.get_node_or_null("Pose") as Node2D
	if root == null or pose == null:
		return state
	# debug_stage_guardian() and negative tests can change position/scale in the same frame.
	# If the CanvasItem cache returns old values until the next frame, screen and judgment diverge.
	root.force_update_transform()
	pose.force_update_transform()
	var root_visible: bool = root.is_visible_in_tree()
	var body_visible: bool = pose.is_visible_in_tree()
	var root_alpha: float = _debug_effective_canvas_alpha(root)
	var body_alpha: float = _debug_effective_canvas_alpha(pose)
	var model: String = str(_guardian.kind.model) if _guardian.kind != null else ""
	var model_matches_field: bool = model in FIELD_GUARDIAN_CAPTURE_MODELS
	var local_draw_rect: Rect2 = _guardian.body_box()
	var canvas_draw_rect: Rect2 = _debug_canvas_rect(pose, local_draw_rect)
	var draw_rect_positive: bool = local_draw_rect.has_area() and canvas_draw_rect.has_area() \
		and canvas_draw_rect.size.x >= 1.0 and canvas_draw_rect.size.y >= 1.0
	var viewport_rect: Rect2 = get_viewport().get_visible_rect()
	var visible_draw_rect: Rect2 = canvas_draw_rect.intersection(
		viewport_rect) if draw_rect_positive else Rect2()
	var visible_fraction: float = visible_draw_rect.get_area() \
		/ canvas_draw_rect.get_area() if draw_rect_positive else 0.0
	var draw_rect_intersects_viewport: bool = draw_rect_positive \
		and visible_draw_rect.size.x >= GUARDIAN_CAPTURE_MIN_VISIBLE_EDGE \
		and visible_draw_rect.size.y >= GUARDIAN_CAPTURE_MIN_VISIBLE_EDGE \
		and visible_fraction >= GUARDIAN_CAPTURE_MIN_VISIBLE_FRACTION
	var focus_rect: Rect2 = _debug_guardian_capture_focus_rect(viewport_rect)
	var draw_rect_fully_inside_viewport: bool = draw_rect_positive \
		and _debug_rect_fully_inside(canvas_draw_rect, viewport_rect)
	var draw_rect_inside_focus: bool = draw_rect_positive \
		and _debug_rect_fully_inside(canvas_draw_rect, focus_rect)
	var draw_center_inside_focus: bool = draw_rect_positive \
		and focus_rect.has_point(canvas_draw_rect.get_center())
	var player_canvas_position: Vector2 = _player.get_global_transform_with_canvas().origin
	var player_distance: float = canvas_draw_rect.get_center().distance_to(
		player_canvas_position) if draw_rect_positive else 0.0
	var separated_from_player: bool = player_distance \
		>= GUARDIAN_CAPTURE_MIN_PLAYER_SEPARATION
	var central_composition: bool = draw_rect_fully_inside_viewport \
		and draw_rect_inside_focus and draw_center_inside_focus \
		and separated_from_player
	var visual_ready: bool = root_visible and body_visible \
		and root_alpha >= 0.99 and body_alpha >= 0.99 \
		and model_matches_field \
		and draw_rect_positive and draw_rect_intersects_viewport \
		and central_composition
	state.merge({
		"guardian_body_present": true,
		"guardian_root_visible_in_tree": root_visible,
		"guardian_body_visible_in_tree": body_visible,
		"guardian_root_effective_alpha": root_alpha,
		"guardian_body_effective_alpha": body_alpha,
		"guardian_root_opaque": root_alpha >= 0.99,
		"guardian_body_opaque": body_alpha >= 0.99,
		"guardian_model": model,
		"guardian_model_matches_field": model_matches_field,
		"guardian_draw_rect_positive": draw_rect_positive,
		"guardian_draw_rect_intersects_viewport": draw_rect_intersects_viewport,
		"guardian_draw_rect": _debug_rect_values(canvas_draw_rect),
		"guardian_focus_rect": _debug_rect_values(focus_rect),
		"guardian_draw_rect_fully_inside_viewport": \
			draw_rect_fully_inside_viewport,
		"guardian_draw_rect_inside_focus": draw_rect_inside_focus,
		"guardian_draw_center_inside_focus": draw_center_inside_focus,
		"guardian_player_canvas_distance": player_distance,
		"guardian_separated_from_player": separated_from_player,
		"guardian_central_composition": central_composition,
		"guardian_visual_ready": visual_ready,
	}, true)
	return state


func _debug_guardian_kind_source_path() -> String:
	if not OS.is_debug_build() or _guardian == null \
			or not is_instance_valid(_guardian):
		return ""
	return str(_guardian.get_meta(GUARDIAN_KIND_SOURCE_PATH_META, ""))


## Shot 01's enemy pack is counted from the room each body really takes on screen,
## not the Spirit root origin. Tests mutate the same function for each failure boundary so capture
## state and fixture judgment cannot split.
func debug_enemy_capture_state(
		spirit: Node2D, viewport_rect: Rect2) -> Dictionary:
	var state: Dictionary = {
		"enemy_body_visible_in_tree": false,
		"enemy_body_effective_alpha": 0.0,
		"enemy_body_opaque": false,
		"enemy_body_draw_rect_positive": false,
		"enemy_body_visible_width": 0.0,
		"enemy_body_visible_height": 0.0,
		"enemy_body_visible_area": 0.0,
		"enemy_body_meaningful_intersection": false,
		"ready": false,
	}
	if not OS.is_debug_build() or spirit == null \
			or not is_instance_valid(spirit) or not spirit.is_inside_tree():
		return state
	var pose: Node2D = spirit.get_node_or_null("Pose") as Node2D
	if pose == null or not spirit.has_method("body_box"):
		return state
	spirit.force_update_transform()
	pose.force_update_transform()
	var body_visible: bool = pose.is_visible_in_tree()
	var effective_alpha: float = _debug_effective_canvas_alpha(pose)
	var local_draw_rect: Rect2 = spirit.body_box()
	var canvas_draw_rect: Rect2 = _debug_canvas_rect(pose, local_draw_rect)
	var draw_rect_positive: bool = local_draw_rect.has_area() and canvas_draw_rect.has_area()
	var visible_draw_rect: Rect2 = canvas_draw_rect.intersection(viewport_rect) \
		if draw_rect_positive else Rect2()
	var meaningful_intersection: bool = visible_draw_rect.has_area() \
		and visible_draw_rect.size.x >= ENEMY_CAPTURE_MIN_VISIBLE_EDGE \
		and visible_draw_rect.size.y >= ENEMY_CAPTURE_MIN_VISIBLE_EDGE \
		and visible_draw_rect.get_area() >= ENEMY_CAPTURE_MIN_VISIBLE_AREA
	var ready: bool = body_visible and effective_alpha >= 0.99 \
		and draw_rect_positive and meaningful_intersection
	state.merge({
		"enemy_body_visible_in_tree": body_visible,
		"enemy_body_effective_alpha": effective_alpha,
		"enemy_body_opaque": effective_alpha >= 0.99,
		"enemy_body_draw_rect_positive": draw_rect_positive,
		"enemy_body_visible_width": visible_draw_rect.size.x,
		"enemy_body_visible_height": visible_draw_rect.size.y,
		"enemy_body_visible_area": visible_draw_rect.get_area(),
		"enemy_body_meaningful_intersection": meaningful_intersection,
		"ready": ready,
	}, true)
	return state


func debug_visible_enemy_count(
		spirits: Array[Node2D], viewport_rect: Rect2) -> int:
	if not OS.is_debug_build():
		return 0
	var visible_count: int = 0
	for spirit in spirits:
		if not is_instance_valid(spirit) or not spirit.is_inside_tree() \
				or not spirit.has_method("is_attackable") \
				or not bool(spirit.is_attackable()):
			continue
		var visual: Dictionary = debug_enemy_capture_state(
			spirit, viewport_rect)
		if bool(visual.get("ready", false)):
			visible_count += 1
	return visible_count


func _debug_safe_ui_state() -> Dictionary:
	var viewport_rect: Rect2 = get_viewport().get_visible_rect()
	var safe_rect: Rect2 = Screen.viewport_safe_rect(get_viewport())
	var left_panel: Control = _hud.get_node_or_null("LeftPanel") as Control
	var right_panel: Control = _hud.get_node_or_null("RightPanel") as Control
	var boss: Control = _hud.get_node_or_null("Boss") as Control
	var banner: Control = _hud.get_node_or_null("Banner") as Control
	var pause_button: Control = _pause.get_node_or_null("Button") as Control
	var required: Array[Control] = [
		left_panel, right_panel, pause_button, _dash_button, _finisher_button, _stick,
	]
	var required_inside: bool = true
	for control in required:
		required_inside = required_inside and control != null \
			and _debug_rect_fully_inside(control.get_global_rect(), safe_rect)
	var boss_inside: bool = boss != null and (
		not boss.is_visible_in_tree() \
		or _debug_rect_fully_inside(boss.get_global_rect(), safe_rect))
	var banner_inside: bool = banner != null and (
		not banner.is_visible_in_tree() \
		or _debug_rect_fully_inside(banner.get_global_rect(), safe_rect))
	var safe_inside_viewport: bool = _debug_rect_fully_inside(
		safe_rect, viewport_rect)
	return {
		"viewport_rect": _debug_rect_values(viewport_rect),
		"safe_rect": _debug_rect_values(safe_rect),
		"safe_area_inside_viewport": safe_inside_viewport,
		"hud_left_rect": _debug_control_rect_values(left_panel),
		"hud_left_inside_safe_area": left_panel != null \
			and _debug_rect_fully_inside(left_panel.get_global_rect(), safe_rect),
		"hud_right_rect": _debug_control_rect_values(right_panel),
		"hud_right_inside_safe_area": right_panel != null \
			and _debug_rect_fully_inside(right_panel.get_global_rect(), safe_rect),
		"pause_button_rect": _debug_control_rect_values(pause_button),
		"pause_button_inside_safe_area": pause_button != null \
			and _debug_rect_fully_inside(pause_button.get_global_rect(), safe_rect),
		"dash_rect": _debug_control_rect_values(_dash_button),
		"dash_inside_safe_area": _debug_rect_fully_inside(
			_dash_button.get_global_rect(), safe_rect),
		"move_stick_rect": _debug_control_rect_values(_stick),
		"move_stick_inside_safe_area": _debug_rect_fully_inside(
			_stick.get_global_rect(), safe_rect),
		"boss_rect": _debug_control_rect_values(boss),
		"boss_inside_safe_area": boss_inside,
		"banner_rect": _debug_control_rect_values(banner),
		"banner_inside_safe_area": banner_inside,
		"safe_ui_ready": safe_inside_viewport and required_inside \
			and boss_inside and banner_inside,
	}


func debug_store_capture_state(request: Dictionary) -> Dictionary:
	if not OS.is_debug_build():
		return {}
	var kind: String = str(request.get("kind", ""))
	if kind == "hero_direction" and _debug_hero_direction_capture_active:
		_debug_hold_hero_direction_capture()
	if kind == "field_guardian" and _debug_guardian_capture_active:
		# The probe does not call prepare again after the first ready. State observation itself must keep
		# the real guardian framing and a projectile-free screen so post-screencap matches.
		_debug_hold_guardian_capture()
	var safe_ui_state: Dictionary = _debug_safe_ui_state()
	var arena_ready: bool = is_inside_tree() and get_tree().current_scene == self \
		and not _over and is_instance_valid(_player) and is_instance_valid(_hud) \
		and bool(safe_ui_state.get("safe_ui_ready", false))
	if kind == "arena_ready":
		var ready_state: Dictionary = {
			"scene": "arena",
			"over": _over,
			"ready": arena_ready,
		}
		ready_state.merge(safe_ui_state, true)
		return ready_state
	if kind == "hero_direction":
		var requested_nonce: String = str(request.get("nonce", ""))
		var requested_hero_path: String = str(request.get("hero_resource_path", ""))
		var requested_direction: String = str(request.get("direction", ""))
		var request_signature: String = "%s|%s|%s" % [
			requested_nonce, requested_hero_path, requested_direction]
		var requested_nonce_valid: bool = STORE_CAPTURE_PROBE.valid_nonce(
			requested_nonce)
		var request_signature_matches: bool = requested_nonce_valid \
			and request_signature == _debug_hero_direction_request_signature
		var enemy_count: int = _debug_live_group_count(&"spirits")
		var guardian_count: int = 0
		for spirit in get_tree().get_nodes_in_group(&"spirits"):
			if is_instance_valid(spirit) and spirit.is_inside_tree() \
					and (spirit == _guardian \
						or spirit.has_meta(GUARDIAN_KIND_SOURCE_PATH_META)):
				guardian_count += 1
		var hostile_projectile_count: int = _debug_live_group_count(
			&"hostile_projectiles")
		var friendly_projectile_count: int = _debug_live_group_count(
			&"friendly_projectiles")
		var pickup_count: int = _debug_hero_direction_pickup_count()
		var afterimage_count: int = _debug_live_group_count(&"player_afterimages")
		var arena_aux_vfx_count: int = 0
		for effect in [_ring, _ripple]:
			if effect != null and is_instance_valid(effect) and effect.is_inside_tree():
				arena_aux_vfx_count += 1
		var banner: Dictionary = _hud.debug_capture_banner_snapshot()
		var banner_control: CanvasItem = _hud.get_node_or_null("Banner") as CanvasItem
		var banner_visible_in_tree: bool = banner_control != null \
			and banner_control.is_visible_in_tree()
		var banner_effective_alpha: float = _debug_effective_canvas_alpha(
			banner_control) if banner_control != null else 0.0
		var pause_overlay: CanvasItem = _pause.get_node_or_null("Overlay") as CanvasItem
		var combo_control: CanvasItem = _hud.get_node_or_null("Combo") as CanvasItem
		var combo_hidden: bool = combo_control == null \
			or not combo_control.is_visible_in_tree()
		var missile_recovery_control: CanvasItem = _hud.get_node_or_null(
			"LeftPanel/Stack/MissileRecovery") as CanvasItem
		var missile_recovery_hidden: bool = missile_recovery_control == null \
			or not missile_recovery_control.is_visible_in_tree()
		var lit_beacon_count: int = 0
		var beacons_frozen_count: int = 0
		var beacon_monitoring_count: int = 0
		var beacon_max_charge: float = 0.0
		for beacon in _beacons:
			if beacon.lit:
				lit_beacon_count += 1
			if not beacon.is_processing():
				beacons_frozen_count += 1
			beacon_max_charge = maxf(beacon_max_charge, float(beacon.get_charge()))
			var reach: Area2D = beacon.get_node_or_null("Reach") as Area2D
			if reach != null and reach.monitoring:
				beacon_monitoring_count += 1
		var modal_hidden: bool = not _result.is_visible_in_tree() \
			and not _relic.is_visible_in_tree() \
			and not _run_choice.is_visible_in_tree() \
			and (pause_overlay == null or not pause_overlay.is_visible_in_tree()) \
			and not _settings.is_visible_in_tree() \
			and not _credits.is_visible_in_tree() \
			and not _ladder.is_visible_in_tree() \
			and not _zone_wipe.is_visible_in_tree()
		var player_vfx_hidden: bool = bool(
			_player.debug_direction_capture_vfx_hidden())
		var player_physics_active: bool = _player.is_physics_processing()
		var camera_current: bool = _camera != null and is_instance_valid(_camera) \
			and _camera.enabled and get_viewport().get_camera_2d() == _camera
		var visual: Dictionary = _debug_hero_direction_visual_state()
		var hero_matches_request: bool = not requested_hero_path.is_empty() \
			and str(visual.get("hero_resource_path", "")) == requested_hero_path
		var direction_matches_request: bool = requested_direction == "any" \
			or (requested_direction in ["down", "up", "left", "right"] \
				and str(visual.get("hero_facing", "")) \
					== requested_direction)
		# Still 24 cells also reject a walk frame of the same direction. Only walk/dash videos use
		# direction=any so real idle/walk transitions are all allowed.
		var animation_matches_request: bool = requested_direction == "any" \
			or (direction_matches_request \
				and str(visual.get("hero_motion", "")) \
					== "idle_" + requested_direction)
		var clean: bool = arena_ready and _debug_hero_direction_capture_active \
			and not get_tree().paused and not _over and not _transitioning \
			and enemy_count == 0 and guardian_count == 0 \
			and hostile_projectile_count == 0 and friendly_projectile_count == 0 \
			and pickup_count == 0 and afterimage_count == 0 \
			and arena_aux_vfx_count == 0 and _raid_queue.is_empty() \
			and _pending_dews == 0 and _pending_embers == 0 \
			and _ember_positions.is_empty() and _ember_elites.is_empty() \
			and _tutorial_step >= 4 and not banner_visible_in_tree \
			and combo_hidden and missile_recovery_hidden and modal_hidden \
			and player_vfx_hidden and player_physics_active \
			and camera_current and _capture_progress_frozen \
			and _level == 1 and _kills == 0 and _kill_score == 0 \
			and _health == _max_health and _health > 0 \
			and _cycle == 1 and _zone_index == 0 and _lit_count == 0 \
			and lit_beacon_count == 0 and beacon_max_charge <= 0.0 \
			and beacons_frozen_count == _beacons.size() \
			and beacon_monitoring_count == 0 and not _escape_active \
			and request_signature_matches \
			and hero_matches_request and direction_matches_request \
			and animation_matches_request \
			and bool(visual.get("hero_visual_ready", false))
		var process_frame: int = Engine.get_process_frames()
		if not clean:
			_debug_hero_direction_clean_frames = 0
		elif process_frame != _debug_hero_direction_last_process_frame:
			_debug_hero_direction_clean_frames += 1
		_debug_hero_direction_last_process_frame = process_frame
		var state: Dictionary = {
			"scene": "arena",
			"over": _over,
			"capture_active": _debug_hero_direction_capture_active,
			"tree_paused": get_tree().paused,
			"transitioning": _transitioning,
			"level": _level,
			"kills": _kills,
			"kill_score": _kill_score,
			"health": _health,
			"max_health": _max_health,
			"health_full": _health == _max_health and _health > 0,
			"shielded": _shielded,
			"cycle": _cycle,
			"zone_index": _zone_index,
			"lit_beacons": _lit_count,
			"actual_lit_beacon_count": lit_beacon_count,
			"beacon_max_charge": beacon_max_charge,
			"beacons_frozen_count": beacons_frozen_count,
			"beacon_monitoring_count": beacon_monitoring_count,
			"escape_active": _escape_active,
			"enemy_count": enemy_count,
			"guardian_count": guardian_count,
			"hostile_projectile_count": hostile_projectile_count,
			"friendly_projectile_count": friendly_projectile_count,
			"projectile_count": hostile_projectile_count \
				+ friendly_projectile_count,
			"pickup_count": pickup_count,
			"player_afterimage_count": afterimage_count,
			"arena_aux_vfx_count": arena_aux_vfx_count,
			"raid_queue_count": _raid_queue.size(),
			"pending_dew_count": _pending_dews,
			"pending_ember_count": _pending_embers,
			"banner_visible": banner_visible_in_tree,
			"banner_effective_alpha": banner_effective_alpha,
			"banner_locked": bool(banner.get("locked", true)),
			"combo_visible": not combo_hidden,
			"missile_recovery_visible": not missile_recovery_hidden,
			"tutorial_suppressed": _tutorial_step >= 4,
			"result_modal_hidden": not _result.is_visible_in_tree(),
			"relic_modal_hidden": not _relic.is_visible_in_tree(),
			"pause_modal_hidden": pause_overlay == null \
				or not pause_overlay.is_visible_in_tree(),
			"all_modals_hidden": modal_hidden,
			"player_capture_vfx_hidden": player_vfx_hidden,
			"player_physics_active": player_physics_active,
			"camera_current": camera_current,
			"combat_progress_frozen": _capture_progress_frozen,
			"requested_hero_resource_path": requested_hero_path,
			"requested_nonce_valid": requested_nonce_valid,
			"hero_resource_matches_request": hero_matches_request,
			"requested_direction": requested_direction,
			"hero_direction_matches_request": direction_matches_request,
			"hero_animation_matches_request": animation_matches_request,
			"request_signature_matches_capture": request_signature_matches,
			"clean_frame_streak": _debug_hero_direction_clean_frames,
		}
		state.merge(safe_ui_state, true)
		state.merge(visual, true)
		state["ready"] = clean and _debug_hero_direction_clean_frames >= 2
		return state
	if kind == "moonlight_barrage":
		var viewport_rect: Rect2 = get_viewport().get_visible_rect()
		var visible_enemy_count: int = \
			debug_visible_enemy_count(_spirits, viewport_rect)
		var live_missile_lanes: int = 0
		var visible_missile_lanes: int = 0
		var missile_visual_probe_count: int = 0
		var missile_visible_in_tree: bool = true
		var missile_effective_alpha: float = 1.0
		var missile_opaque: bool = true
		var missile_draw_after_launch: bool = true
		var missile_head_geometry_ready: bool = true
		var missile_trail_geometry_ready: bool = true
		for projectile in get_tree().get_nodes_in_group("friendly_projectiles"):
			if not is_instance_valid(projectile) \
					or not projectile.has_method("debug_store_capture_lanes"):
				continue
			var lane_state: Dictionary = projectile.debug_store_capture_lanes()
			var projectile_live_lanes: int = int(lane_state.get("live_lanes", 0))
			live_missile_lanes += projectile_live_lanes
			visible_missile_lanes += int(lane_state.get("visible_lanes", 0))
			if projectile_live_lanes <= 0:
				continue
			missile_visual_probe_count += 1
			missile_visible_in_tree = missile_visible_in_tree \
				and bool(lane_state.get("missile_visible_in_tree", false))
			missile_effective_alpha = minf(
				missile_effective_alpha,
				float(lane_state.get("effective_alpha", 0.0)))
			missile_opaque = missile_opaque \
				and bool(lane_state.get("missile_opaque", false))
			missile_draw_after_launch = missile_draw_after_launch \
				and bool(lane_state.get("draw_after_launch", false))
			missile_head_geometry_ready = missile_head_geometry_ready \
				and bool(lane_state.get("head_geometry_ready", false))
			missile_trail_geometry_ready = missile_trail_geometry_ready \
				and bool(lane_state.get("trail_geometry_ready", false))
		if missile_visual_probe_count == 0:
			missile_visible_in_tree = false
			missile_effective_alpha = 0.0
			missile_opaque = false
			missile_draw_after_launch = false
			missile_head_geometry_ready = false
			missile_trail_geometry_ready = false
		var terrain_path: String = str(_room.kind.resource_path) \
			if is_instance_valid(_room) and _room.kind != null else ""
		var world_key: String = str(_world_step().get("name", ""))
		var time_step: Dictionary = _time_step()
		var time_key: String = str(time_step.get("name", ""))
		var expected_tone: Color = time_step.get("tone", Color.TRANSPARENT) * _cycle_shade()
		var applied_tone: Color = _rooms_root.modulate
		var expected_barrage_banner: String = tr("MISSILE_COMPLETE") % [
			_missile_power, MissileProgression.MAX_POWER]
		var barrage_banner: Dictionary = _hud.debug_capture_banner_snapshot()
		var barrage_state: Dictionary = {
			"scene": "arena",
			"over": _over,
			"level": _level,
			"cycle": _cycle,
			"zone_index": _zone_index,
			"terrain_path": terrain_path,
			"world_key": world_key,
			"lit_beacons": _lit_count,
			"transitioning": _transitioning,
			"escape_active": _escape_active,
			"time_key": time_key,
			"time_tone": _debug_color_array(expected_tone),
			"applied_time_tone": _debug_color_array(applied_tone),
			"time_tone_applied": applied_tone.is_equal_approx(expected_tone),
			"missile_power": _missile_power,
			"missile_max": MissileProgression.MAX_POWER,
			"missile_volley": _missile_volley(),
			"homing_active": _starfall_evolved(),
			"moonfire_active": _moonfire_on,
			"banner_key": "MISSILE_COMPLETE",
			"expected_banner_text": expected_barrage_banner,
			"actual_banner_text": str(barrage_banner.get("text", "")),
			"banner_visible": bool(barrage_banner.get("visible", false)),
			"banner_locked": bool(barrage_banner.get("locked", false)),
			"missile_visual_probe_count": missile_visual_probe_count,
			"missile_visible_in_tree": missile_visible_in_tree,
			"missile_effective_alpha": missile_effective_alpha,
			"missile_opaque": missile_opaque,
			"missile_draw_after_launch": missile_draw_after_launch,
			"missile_head_geometry_ready": missile_head_geometry_ready,
			"missile_trail_geometry_ready": missile_trail_geometry_ready,
			"visible_enemy_count": visible_enemy_count,
			"enemy_formation_visible": visible_enemy_count >= 3,
			"max_volley_live": live_missile_lanes >= 8,
			"barrage_visible": visible_missile_lanes >= 3,
		}
		barrage_state.merge(safe_ui_state, true)
		barrage_state["ready"] = arena_ready and not _transitioning \
			and _guardian == null and _level == 20 and _cycle == 3 \
			and _zone_index == 0 \
			and terrain_path == "res://resources/rooms/camp.tres" \
			and world_key == "WORLD_CAMP" and _lit_count == 0 \
			and not _escape_active and time_key == "TIME_NIGHT" \
			and bool(barrage_state["time_tone_applied"]) \
			and _missile_power == MissileProgression.MAX_POWER \
			and _missile_volley() == 8 and _starfall_evolved() \
			and not _moonfire_on \
			and str(barrage_state["actual_banner_text"]) \
				== expected_barrage_banner \
			and bool(barrage_state["banner_visible"]) \
			and bool(barrage_state["banner_locked"]) \
			and missile_visual_probe_count > 0 \
			and missile_visible_in_tree and missile_opaque \
			and missile_draw_after_launch and missile_head_geometry_ready \
			and missile_trail_geometry_ready \
			and visible_enemy_count >= 3 \
			and bool(barrage_state["enemy_formation_visible"]) \
			and bool(barrage_state["max_volley_live"]) \
			and bool(barrage_state["barrage_visible"])
		return barrage_state
	if kind != "field_guardian":
		return {}
	var guardian_alive: bool = _guardian != null and is_instance_valid(_guardian) \
		and _guardian.is_inside_tree() and not _guardian.is_queued_for_deletion()
	if guardian_alive and _guardian.has_method("is_attackable"):
		guardian_alive = bool(_guardian.is_attackable())
	var guardian_visual: Dictionary = _debug_guardian_capture_visual_state()
	var friendly_projectile_count: int = _debug_friendly_projectile_count()
	var guardian_visible: bool = guardian_alive \
		and bool(guardian_visual.get("guardian_root_visible_in_tree", false)) \
		and bool(guardian_visual.get("guardian_body_visible_in_tree", false))
	var guardian_on_screen: bool = guardian_visible and bool(guardian_visual.get(
		"guardian_draw_rect_intersects_viewport", false))
	var guardian_name: String = ""
	var guardian_kind_path: String = ""
	if guardian_alive and _guardian.get("kind") != null:
		guardian_name = tr(str(_guardian.kind.display_name)).strip_edges()
		guardian_kind_path = _debug_guardian_kind_source_path()
	var terrain_path: String = ""
	var terrain_encounter: int = -1
	if is_instance_valid(_room) and _room.kind != null:
		terrain_path = str(_room.kind.resource_path)
		terrain_encounter = int(_room.kind.encounter)
	var hud_boss_visible: bool = _hud.has_method("debug_boss_visible") \
		and bool(_hud.debug_boss_visible())
	var world_key: String = str(_world_step().get("name", ""))
	var time_step: Dictionary = _time_step()
	var time_key: String = str(time_step.get("name", ""))
	var expected_tone: Color = time_step.get("tone", Color.TRANSPARENT) * _cycle_shade()
	var applied_tone: Color = _rooms_root.modulate
	var guardian_banner: Dictionary = _hud.debug_capture_banner_snapshot()
	var guardian_expected_banner: String = ""
	if guardian_alive and _guardian.get("kind") is SpiritKind:
		var guardian_kind: SpiritKind = _guardian.kind as SpiritKind
		guardian_expected_banner = tr("GUARDIAN_INTRO") % [
			tr(guardian_kind.display_name), tr(guardian_kind.guardian_rule)]
	var state: Dictionary = {
		"scene": "arena",
		"over": _over,
		"level": _level,
		"cycle": _cycle,
		"zone_index": _zone_index,
		"terrain_path": terrain_path,
		"terrain_encounter": terrain_encounter,
		"world_key": world_key,
		"time_key": time_key,
		"time_tone": _debug_color_array(expected_tone),
		"applied_time_tone": _debug_color_array(applied_tone),
		"time_tone_applied": applied_tone.is_equal_approx(expected_tone),
		"lit_beacons": _lit_count,
		"total_beacons": _beacons.size(),
		"transitioning": _transitioning,
		"escape_active": _escape_active,
		"guardian_alive": guardian_alive,
		"guardian_visible": guardian_visible,
		"guardian_on_screen": guardian_on_screen,
		"guardian_name": guardian_name,
		"guardian_kind_path": guardian_kind_path,
		"guardian_capture_active": _debug_guardian_capture_active,
		"friendly_projectile_count": friendly_projectile_count,
		"hud_boss_visible": hud_boss_visible,
		"banner_key": "GUARDIAN_INTRO",
		"expected_banner_text": guardian_expected_banner,
		"actual_banner_text": str(guardian_banner.get("text", "")),
		"banner_visible": bool(guardian_banner.get("visible", false)),
		"banner_locked": bool(guardian_banner.get("locked", false)),
	}
	state.merge(safe_ui_state, true)
	state.merge(guardian_visual, true)
	state["ready"] = arena_ready and _lit_count == _beacons.size() \
		and _beacons.size() == 3 and not _transitioning and not _escape_active \
		and _level == 20 and _cycle == 3 and _zone_index == 2 \
		and terrain_path == "res://resources/rooms/field.tres" \
		and world_key == "WORLD_FIELD" and time_key == "TIME_DAY" \
		and bool(state["time_tone_applied"]) \
		and terrain_encounter == RoomKind.Encounter.CROSSFIRE \
		and guardian_kind_path in FIELD_GUARDIAN_CAPTURE_KINDS \
		and guardian_alive and guardian_visible and guardian_on_screen \
		and _debug_guardian_capture_active and friendly_projectile_count == 0 \
		and bool(state["guardian_central_composition"]) \
		and bool(state["guardian_visual_ready"]) \
		and not guardian_name.is_empty() and hud_boss_visible \
		and not guardian_expected_banner.is_empty() \
		and str(state["actual_banner_text"]) == guardian_expected_banner \
		and bool(state["banner_visible"]) and bool(state["banner_locked"])
	return state


## Pin the Lv20 scene only from the coordinate-free device-capture boot.
## Release strips ArenaTools so there is no caller, and direct calls are ignored unless debug.
## Pin HUD numbers during store capture so they cannot change on their own.
##
## Freezing only level still let **kills land between the two capture state observations** after
## pack-unit spawning, so the left HUD panel's glyph width jittered by 3px
## (`Missile 0/8 · core 1/2` → `core 1/3`). Capture needs matching before/after state, so all five
## locales failed. Progress shown as numbers on screen must be frozen **together**
## here.
func debug_freeze_capture_progress() -> void:
	if not OS.is_debug_build():
		return
	_level_progress = 0
	_to_next = 2_000_000_000
	# Missile-core progress. Raise the next-core requirement out of reach so further kills cannot
	# let `_missile_progress` change on-screen copy.
	_missile_progress = 0
	_capture_progress_frozen = true
	_refresh_missile_hud()
	# Secondary HUD lines pop bright on change and fade back to rest. Settle them
	# now, or a line caught mid-fade makes the before and after capture frames
	# differ and ejects the shot. Firelight breathes for the same reason.
	_hud.debug_settle_quiet_labels()
	if _room != null and is_instance_valid(_room):
		_room.debug_settle_lights()


func _debug_color_array(color: Color) -> Array[float]:
	return [color.r, color.g, color.b, color.a]


func _debug_rect_fully_inside(inner: Rect2, outer: Rect2) -> bool:
	if inner.size.x <= 0.0 or inner.size.y <= 0.0 or not outer.has_area():
		return false
	return inner.position.x >= outer.position.x - 0.5 \
		and inner.position.y >= outer.position.y - 0.5 \
		and inner.end.x <= outer.end.x + 0.5 \
		and inner.end.y <= outer.end.y + 0.5


func _debug_rect_values(rect: Rect2) -> Array[float]:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


func _debug_control_rect_values(control: Control) -> Array[float]:
	return _debug_rect_values(control.get_global_rect()) \
		if control != null else [0.0, 0.0, 0.0, 0.0]


## End a run. Win or lose, everything gathers here.
##
## If spirits keep chasing after the end, the game is still running behind the panel.
func _finish(won: bool) -> void:
	if _over:
		return
	# Discard proof and the pinned banner before the result panel queue_frees cores without a signal.
	# Otherwise JSON can stay live while no core is on screen.
	_invalidate_debug_missile_capture()
	_over = true
	# A strip flush scheduled before the end must not speak over the result.
	_run_generation += 1
	if _overcharge_beacon != null:
		# Defeat during overcharge is the most dangerous choice outcome. Dropping that event inflates
		# success rate, so record the terminal result before clearing beacon state.
		_analytics_track_overcharge_resolution("defeat")
	_pending_beacon_choice = null
	_overcharge_beacon = null
	_overcharge_progress = 0.0
	_overcharge_second_wave_sent = false
	_cycle_decision_queued = false
	if _run_choice.visible:
		_run_choice.close_without_choice()
	_player.set_charge_overcharge(false)
	_player.set_charge(0.0)
	# From Lesson 13 spirits appear and vanish. Do not touch ones already freed.
	_prune_spirits()
	for s in _spirits:
		s.set_target(null)
		# Damage queued on the guardian keeps draining each physics tick regardless of target.
		# If the boss dies behind the result screen, the signal that would close the cycle after continue
		# is gone — stop spirit physics itself and restore it exactly on continue.
		s.set_physics_process(false)
	_player.stop_for_result(won)
	_end_moment()
	if _voice_panel != null and is_instance_valid(_voice_panel):
		_voice_panel.clear()
	_stop_shake()
	set_process(false)                           # Stop reading the stick
	# Not reading is not enough. The stick is a full-screen control, so even unread it still eats
	# touches. The result panel cannot take taps.
	_stick.set_active(false)
	_pause.set_available(false)
	# Beacons run on their own clocks. Die shoved against one and it keeps charging behind the panel.
	for beacon in _beacons:
		beacon.freeze()
	# So does a detour: a chest would open, or a rabbit run off, with nobody there to take it.
	_detour.hold_still(true)
	_treasures.hold_still(true)
	_hud.set_boss(false)
	_prepare_missile_cores_for_result()
	# Loot moves on its own physics tick. Turning off only the arena's `_process()` still lets it chase
	# the player behind the result panel and even play collect SFX.
	for group in [
			&"moon_embers", &"power_orbs", &"missile_cores",
			&"moon_dews", &"hostile_projectiles"]:
		for pickup in get_tree().get_nodes_in_group(group):
			if is_instance_valid(pickup):
				pickup.queue_free()
	_clear_hostile_projectiles.call_deferred()
	# If arrows, meteors, rings, and ripples keep moving behind the result panel, only the picture
	# pretends to be paused. Score is blocked by `_over`, but collision and VFX still cost CPU.
	_clear_friendly_projectiles()
	_clear_friendly_projectiles.call_deferred()
	if _ring != null and is_instance_valid(_ring):
		_ring.set_physics_process(false)
		_ring.queue_free()
	_ring = null
	if _ripple != null and is_instance_valid(_ripple):
		_ripple.set_physics_process(false)
		_ripple.queue_free()
	_ripple = null

	Vault.keep_lessons()
	# The result always counts the final live state. Death is terminal now,
	# so there is no checkpoint to fall back to and no retry to farm: the
	# once-only receipt ledger keeps the single settlement exact.
	var score: Score = Score.new()
	score.cycles = maxi(_cycle - 1, 0)
	score.beacons = _lit_count
	score.survived = _survived
	score.level = _level
	score.kills = _kill_score
	# Both new records and shards confirm a real save. A briefly failed side retries when a result
	# button is pressed, and until then the run cannot be left.
	var is_best: bool = _persist_finished_result(score.total(), score.rank())
	if not won and Journey.armed:
		# The death may have banked the run-start remainder (the first
		# checkpoint settles nothing until now). Seal the defeat with the
		# final bookkeeping so no exit, restore or relaunch grants it again.
		_seal_defeat()
	if not won and _story_night > 0:
		Chronicle.fall()
	# The result line's "this run" is the cumulative shards actually received in this run, not the
	# last settlement delta. Pre-continue grants still show as this run's reward.
	score.shards = _run_shards_awarded
	if won:
		_analytics_run_end_reason = "cashout"
		_analytics_track_run_end("cashout", score.total())
	else:
		# Continue keeps the same run_id. Store only the reason so the terminal event fires when the run
		# is actually left.
		_analytics_run_end_reason = "defeat"

	# Peek whether the score belongs on the ladder. If so, the result screen shows the record button.
	_board_score = score.total()
	_board_rank = score.rank()
	_board_cycles = score.cycles
	# The band goes back and only the last bars are left.
	var away: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	away.tween_property(_bgm, "volume_db", BGM_AWAY_DB, 0.35)
	_play_event_sfx(SFX_WON if won else SFX_LOST)
	_result.show_result(
		won, score, is_best, Ladder.makes_board(_board_score),
		_places_seen_run.size(), _run_hero_path, _story_night,
		won and Journey.armed and Journey.has_valid_checkpoint())


func _on_continue_requested() -> void:
	if continue_run():
		return
	# Balance gone or save failed. Restore the result screen as-is so the player can choose again.
	# A debit that already journaled stays journaled: the panel offers a
	# save retry for it instead of the shop, and the retry never recharges.
	_result.reopen_after_failed_continue()


## No coins. End the current run and send them to the title, where the real-money shop lives.
##
## Not opening the shop inside the arena is intentional — stacking a pay wall on the death screen
## reads as "buy now" pressure and looks bad in review too.
## Clean up the run and let them buy continue coins on the title for the next defeat. Result buttons
## and review copy also state this boundary so we never promise to revive the just-ended run after purchase.
func _on_continue_purchase_requested() -> void:
	if not _retry_pending_result_persistence():
		_result.reopen_after_failed_continue()
		return
	_result.visible = false
	# **Shop, not shrine.** The shrine raises grace with shards; continue coins sell only in the
	# real-money shop. An early build sent players to the shrine and we got
	# "I cannot see coins."
	_mark_title_store_open()
	_pending_result_action = ResultAction.RESTART
	_leaving_for_title = true
	await _release_audio()
	if is_inside_tree():
		get_tree().change_scene_to_file(TITLE_SCENE)


func _mark_title_store_open() -> void:
	get_tree().root.set_meta(OPEN_STORE_META, true)


## I-frames right after continue. Spirits are still standing on the death spot, so standing up
## into another hit just wastes the coin.
const CONTINUE_GRACE: float = 3.0
## Quiet until the next spawn/raid after continue. Gives a breath.
const CONTINUE_CALM: float = 4.0
## Normal spirits inside this radius around the coin spend step aside with no score or loot.
## About the 4/3 camera's vertical radius — clears the screen without wiping distant progress.
const CONTINUE_CLEAR_RADIUS: float = 132.0


## Continue the run in place, arcade-style. Spends one coin.
##
## Undo exactly what `_finish()` turned off. **Score, level, relics, and missile power stay** —
## continue buys a life, not progress, and that is what separates its value from
## "from scratch."
##
## One recoverable protocol, never best-effort rollback across two saves.
## On a sealed journey run the coin debit journals the exact revive seal
## first (`begin_continue_txn`); only then is the alive checkpoint written
## (no receipt settles here; the next gate seal carries new value), and the
## journal clears once the seal lands. A failed debit writes nothing; a
## failed seal keeps the terminal marker with the debit journaled, so a
## retry reuses it without charging again and a relaunch recovers the paid
## revive — instead of stranding an unpaid alive checkpoint — through the
## entry points. Runs without a sealed journey keep the plain spend.
func continue_run() -> bool:
	if not _over:
		return false
	if not _retry_pending_result_persistence():
		return false
	if Journey.armed and Journey.is_ended(_journey_snapshot):
		var revived: Dictionary = _journey_snapshot_now(
			_journey_score_total())
		# A coin paid for this same revive whose save then failed: the hour in it is part of what
		# was paid for, so a later tap must not write a new one, or the coin counts for nothing.
		var paid: Dictionary = Vault.scoped_continue_txn()
		if paid.get("journey_id") == _journey_id \
				and int(paid.get("checkpoint_id", -1)) == int(revived["checkpoint_id"]):
			var seal: Variant = JSON.parse_string(str(paid.get("seal", "")))
			if seal is Dictionary:
				revived["saved_at_unix"] = int((seal as Dictionary).get(
					"saved_at_unix", revived["saved_at_unix"]))
		if not Vault.begin_continue_txn(_journey_id,
				int(revived["checkpoint_id"]), JSON.stringify(revived)):
			_journey_checkpoint_id -= 1
			return false
		if Journey.write_checkpoint(revived) != OK:
			_journey_checkpoint_id -= 1
			return false
		_journey_snapshot = revived
		Vault.ack_continue_txn()
	else:
		if Vault.continue_coins <= 0:
			return false
		if not Vault.spend_continue_coin():
			return false

	_over = false
	_analytics_run_end_reason = ""
	_analytics_continues += 1
	_analytics_track("continue_used", {
		"cycle": maxi(_cycle - 1, 0),
		"elapsed_ms": _analytics_elapsed_ms(),
	})
	_pending_beacon_choice = null
	_overcharge_beacon = null
	_overcharge_progress = 0.0
	_overcharge_second_wave_sent = false
	_pending_result_action = ResultAction.NONE
	_result.visible = false

	create_tween().tween_property(_bgm, "volume_db", BGM_DB, 0.6)
	# Restore the life and danger cleared on death.
	_set_health(_max_health)
	_invulnerable = maxf(_invulnerable, CONTINUE_GRACE)
	_player.resume_after_continue(CONTINUE_CLEAR_RADIUS)
	_player.set_moonfire(_moonfire_on, _moonfire_locked)
	_player.set_move_input(Vector2.ZERO)
	_clear_continue_danger()

	# Restore input and UI.
	set_process(true)
	_stick.set_active(true)
	_pause.set_available(true)
	_player.set_charge_overcharge(false)

	# Beacons run on their own clocks. Restart what `_finish()` stopped.
	for beacon in _beacons:
		beacon.thaw()
	_detour.hold_still(false)
	_treasures.hold_still(false)

	# Side weapons were freed as nodes by `_finish()`. Rebuild them from relics held now.
	_rebuild_aux_weapons()
	# Regular cores cleared for the result screen were restored as progress. Only after continue
	# succeeds, place them again on the new field so the earned upgrade chance is not lost.
	_try_drop_missile_core(_player.global_position)
	_refresh_missile_hud()

	# Clear one beat so standing up is not immediate burial in a pack.
	_spawn_timer = maxf(_spawn_timer, CONTINUE_CALM)
	_raid_left = maxf(_raid_left, CONTINUE_CALM)
	_hud.announce(tr("CONTINUE_RESUMED"), Color(1.0, 0.86, 0.5, 1))
	return true


## Clear the screen once right after continue. Normal spirits step aside rather than die, so no
## free score or loot; the guardian stays because it is the run's spine. Cut already-flying enemy
## shots and queued raids immediately so the same barrage does not resume when the 3s i-frames end.
func _clear_continue_danger() -> void:
	_raid_queue.clear()
	_clear_hostile_projectiles()
	_clear_hostile_projectiles.call_deferred()
	_prune_spirits()
	var clear_radius_squared: float = CONTINUE_CLEAR_RADIUS * CONTINUE_CLEAR_RADIUS
	for index in range(_spirits.size() - 1, -1, -1):
		var spirit: Node2D = _spirits[index]
		if not is_instance_valid(spirit):
			_spirits.remove_at(index)
			continue
		spirit.set_physics_process(true)
		if spirit == _guardian:
			spirit.set_target(_player)
			continue
		if spirit.global_position.distance_squared_to(_player.global_position) \
				<= clear_radius_squared:
			spirit.retreat()
			_spirits.remove_at(index)
			continue
		spirit.set_target(_player)


## Rebuild rings and ripples `_finish()` freed, matching relics held now.
func _rebuild_aux_weapons() -> void:
	for relic in _taken:
		if relic == null:
			continue
		match relic.effect:
			Relic.Effect.MOON_RING:
				_grant_ring()
			Relic.Effect.MOON_RIPPLE:
				_grant_ripple()
	_refresh_aux_weapons()
	# What was saved up for the finisher circles again as well.
	_sync_finisher()


## Hide the pause screen when opening settings. Stacked, the one behind shows through and looks messy.
func _open_settings() -> void:
	_pause.set_overlay_visible(false)
	_settings.open()


func _on_settings_closed() -> void:
	_pause.set_overlay_visible(true)


## Same when opening credits.
func _open_credits() -> void:
	_settings.visible = false
	_credits.open()


func _restart() -> void:
	# A restart is an explicit fresh start: the reloaded scene begins a new
	# journey as a human run, clearing whatever the old one sealed. What it had
	# earned by then is paid first.
	_journey_leave()
	Journey.begin_fresh()
	_open_again()


## Went home with the light and wants on: the saved run opens at the gate it waits at.
func _go_on() -> void:
	Journey.begin_resume()
	_open_again()


func _open_again() -> void:
	RunEntry.mark_from_title()
	_analytics_track_run_end(
		_analytics_run_end_reason if not _analytics_run_end_reason.is_empty() else "restart")
	await _release_audio()
	if not is_inside_tree():
		return
	get_tree().reload_current_scene()


## Mute audio before swapping the scene.
##
## Otherwise `AudioFlush.wait()` lands on the transition frame and the screen freezes.
## Same issue the title hit in Lesson 3. Each voice is released, then stopped
## and dropped outright: a cue that started this same frame has not armed the
## player's flush flag yet, so `release()` alone would let it play on past
## the transition. The three beacons carry their own SFX and release too.
func _release_audio() -> void:
	for voice in [
		_bgm, _event_sfx, _pickup_sfx, _weapon_sfx, _sidearm_sfx,
		_impact_sfx, _reward_sfx, _growth_sfx, _hero_sfx, _world_sfx,
	]:
		if voice == null or not is_instance_valid(voice):
			continue
		(voice as AudioStreamPlayer).release()
		(voice as AudioStreamPlayer).stop()
		(voice as AudioStreamPlayer).stream = null
	for beacon in _beacons:
		beacon.release_audio()
	await get_tree().process_frame


## Android back. Walk back one step at a time.
##
## Playing → pause → title. The app does not quit in one press.
## Pass through the pause screen once so an in-progress run is not wiped by accident.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		# The phone may close a game that is out of sight, and says nothing when it does.
		if is_node_ready():
			_journey_keep_place()
		return
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		_hit_stop.release()
		_update_duck()
		return
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if _transitioning:
		return
	if _leaving_for_title:
		return
	if _ladder.visible:
		# Result record entry is also one modal above. Ignoring it because "we are on results" leaves
		# Android hardware Back unable to close it and traps the touch Close.
		_ladder.close()
	elif _credits.visible:
		_credits.close()
	elif _settings.visible:
		if not _settings.close_nested_overlay():
			_settings.close()
	elif _over:
		return                                   # Do nothing on the result screen
	elif _lessons.is_open():
		_lessons.card.put_away()
	elif _lesson_book != null and is_instance_valid(_lesson_book):
		_lesson_book.close()
	elif _map_guide != null and is_instance_valid(_map_guide):
		_map_guide.put_away()
	elif _run_choice.visible:
		return                                   # Do not discard a required choice with back
	elif _relic.visible:
		return                                   # Do not discard a required choice with back
	elif _dialogue.is_open():
		return                                   # Do not discard run progress with Back during a story beat
	elif get_tree().paused:
		get_tree().paused = false
		_return_to_title()
	else:
		_pause.request_pause()


func _return_to_title(open_shrine: bool = false) -> void:
	# The journey file stays for the title's Continue; writes stop here.
	_journey_leave()
	Journey.disarm()
	_leaving_for_title = true
	_analytics_track_run_end(
		_analytics_run_end_reason if not _analytics_run_end_reason.is_empty() else "title")
	await _release_audio()
	if is_inside_tree():
		if open_shrine:
			get_tree().root.set_meta(OPEN_SHRINE_META, true)
		get_tree().change_scene_to_file(TITLE_SCENE)


## Read the stick and pass it to the player.
##
## The player does not read the stick itself. Lesson 8's enemies have no stick, and
## Lesson 12's dash should also leave the input side alone.
func _process(delta: float) -> void:
	_hit_stop.tick(delta)
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		_debug_hold_hero_direction_capture()
		# Keep real stick→Player physics and dash cooldown. Camera2D is a Player child, so it
		# follows this movement as-is. Only the combat clock and spawners pause.
		_player.set_move_input(_stick.get_value())
		_dash_button.set_ratio(_player.get_dash_ratio())
		return
	_tick_missile_recovery_hud()
	if _debug_guardian_capture_active:
		_debug_hold_guardian_capture()
	if _transitioning:
		# While the screen is briefly covered, pause the combat clock too. Taking a hit or losing
		# awakening time during a load makes terrain travel feel like a penalty.
		_player.set_move_input(Vector2.ZERO)
		_tick_shake(delta)
		return

	_dew_drop_cooldown = maxf(_dew_drop_cooldown - delta, 0.0)
	_player.set_move_input(_stick.get_value())
	_tick_tutorial()
	_tick_lessons(delta)
	_tick_shake(delta)
	_tick_moment(delta)
	_tick_weave(delta)
	_tick_finisher(delta)
	_hud.make_way(_hero_seen(), delta, [_finisher_button, _dash_button] as Array[Control])
	_tick_combat_sfx(delta)
	_tick_music_rotation()
	_tick_overcharge(delta)
	_tick_guardian_call()
	_tick_night_rain(delta)
	_tick_treasures(delta)

	_dash_button.set_ratio(_player.get_dash_ratio())
	_draw_up_map()
	_show_map_guide(delta)

	# Guardian HP bar. Only while alive.
	var boss_alive: bool = _guardian != null and is_instance_valid(_guardian)
	_hud.set_boss(
		boss_alive,
		_guardian.get_health_ratio() if boss_alive else 0.0,
		(_guardian_title if not _guardian_title.is_empty()
			else tr(_guardian.kind.display_name)) if boss_alive else "",
		_guardian.kind.boss_accent if boss_alive else Color.WHITE,
		_guardian_detail if boss_alive else "")
	if boss_alive:
		# A guardian leaves nobody to beat, so its own wounds fill the gauge.
		var left: float = _guardian.get_health_ratio()
		if left < _guardian_seen:
			_charge_finisher((_guardian_seen - left) * Finisher.GUARDIAN)
		_guardian_seen = left
		_hud.set_break(_guardian.get_break_ratio(), _guardian.is_broken())

	# Moon blade. No button. If a spirit is nearby it fires on its own.
	# Scans the list every frame, but with at most six spirits the cost is cheap.
	# Swing again for any backlog.
	#
	# A plain `if` caps at **once per frame**, so after a fast hand stacked eight swings and the
	# interval fell under 1/60s the relic literally did nothing.
	# Drive up to four in one frame — more than that is not visually distinct.
	if not _debug_guardian_capture_active:
		var swings: int = 0
		while _player.can_attack() and swings < 4:
			var target: Node2D = _nearest_spirit()
			if target == null:
				break
			_swing_at(target)
			swings += 1

		_tick_waves(delta)
		_fire_arrows(delta)
	_cool_down(delta)
	_tick_moonfire(delta)
	_tick_raid_queue(delta)
	_invulnerable = maxf(_invulnerable - delta, 0.0)

	if not boss_alive and _fall_left <= 0.0:
		_tick_solo(delta)

	# A guardian fight is a promised one-on-one. Merely delaying the timer by 12s lets trash return
	# in a long fight, so freeze the clock itself while the guardian lives.
	if not boss_alive and not _escape_active and _overcharge_beacon == null \
			and _fall_left <= 0.0:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = _spawn_interval_now()
			_spawn_spirit()

	# During escape, a short chase pack comes from behind the player instead of a normal formation.
	if not boss_alive and _overcharge_beacon == null and _fall_left <= 0.0:
		if _escape_active:
			_tick_escape(delta)
		else:
			_raid_left -= delta
			if _raid_left <= 0.0:
				_raid_left = _raid_interval_now()
				_raid()

	_survived += delta
	_learn(delta)
	_hud.set_survived(_survived)
	_open_beacon_choice()                        # A beacon that filled under another panel
	_try_open_cycle_reward()                     # Reopen a reward that overlapped pause after resume
	_try_open_cycle_decision()
	_offer_relic()                               # If owed relics are waiting, offer them when the time comes
	_flush_ember_drops()


## Terrain settings for the current zone.
func _world_step() -> Dictionary:
	return WORLD_STEPS[_terrain_at(_zone_index)]


## The terrain id of a zone in this cycle.
##
## A zone nobody chose yet (`-1`) walks the classic rotation: the three original terrains, one
## step further each cycle. That keeps cycle 1, every test and every hand-built state exactly as
## they always were; only a real run that reaches a fork writes its own route.
func _terrain_at(zone: int) -> int:
	var slot: int = clampi(zone, 0, _route.size() - 1)
	if _route[slot] >= 0:
		return _route[slot]
	return ((_cycle - 1) + slot) % Expedition.CLASSIC_TERRAINS


# --- The story of tonight ---------------------------------------------------------
#
# A night of the story is one loop: its first line when the loop opens, a clue at the first and
# the last beacon, a line when the guardian comes, and a conversation once it has fallen and
# its reward is taken. Which night it is comes from the notebook, never from the cycle.

## The night this loop is telling, or 0 while the story is off.
##
## Off in anything a person is not playing: regression scenes simulate loops for minutes, and a
## conversation that pauses the tree would stop them all. `Journey.armed` is set only on the way in
## from the title. Never during capture either: a half-screen panel changes the store image.
var _story_night: int = 0
## The night whose closing conversation is owed, 0 for none.
var _story_end_due: int = 0
## Tonight's opening is owed once the choice to walk on is made.
var _story_start_due: bool = false
## A conversation or a card has the screen. Nothing else may open between two of its parts.
var _story_playing: bool = false
## Lines of the story still to be spoken over the fight, `{speaker, text}`, oldest first.
var _clues: Array[Dictionary] = []
var _clue_until_msec: int = 0
var _geumeum_spent: bool = false
var _night_rain: NightRain = NightRain.new()

## The Secret Forest: trees, and a night no beacon pushes back. The road that led there still
## decides which guardian waits and which place left its memory among the trees.
const SECRET_FOREST_GROUND: int = 0
const SECRET_FOREST_TONE: Color = Color(0.74, 0.86, 1.16, 1.0)
## Which lines of tonight were heard, so a second try at the same night does not repeat its clues.
const HEARD_START: int = 1
const HEARD_FIRST_BEACON: int = 2
const HEARD_LAST_BEACON: int = 4
const HEARD_GUARDIAN: int = 8
const GEUMEUM_SECONDS: float = 2.0


func _story_is_on() -> bool:
	return _story_night > 0 and not _over and not _capture_progress_frozen \
		and not (OS.is_debug_build() and _debug_hero_direction_capture_active)


func _in_secret_forest(zone: int) -> bool:
	return _story_is_on() and StoryNights.is_secret_forest(_story_night, zone, _beacons.size())


func _place_name(terrain: int, zone: int) -> String:
	return "WORLD_SECRET" if _in_secret_forest(zone) else str(WORLD_STEPS[terrain]["name"])


## Begin telling tonight: the act's card if this night opens one, then its first line over the
## fight. A second try at a night is met with the question still open instead.
func _open_night() -> void:
	_story_night = Chronicle.tonight()
	if not _story_is_on():
		return
	_apply_time_tone()
	_hud.set_night(_story_night)
	var act: Dictionary = Acts.starting_at(_story_night)
	# The very first card would stop the very first steps, so that act opens with its line alone.
	if not act.is_empty() and Chronicle.take_act_card(int(act["number"])) and _story_night > 1:
		_story_playing = true
		await _play_story_card(act)
		_story_playing = false
		if not is_inside_tree() or _over:
			return
	if StoryGifts.lumi_helps():
		_hud.announce(tr("LUMI_HELP"), Color(1.0, 0.86, 0.5, 1), 2.6)
	if Chronicle.hear(HEARD_START):
		var asked: String = StoryNights.open_question(Chronicle.nights_done())
		if not asked.is_empty():
			_tell([{"speaker": _hero_id(), "text": asked}] as Array[Dictionary])
		return
	_tell(StoryNights.rows(_story_night, StoryNights.START, _hero_id()))


func _play_story_card(card_text: Dictionary, hold_pause: bool = false) -> void:
	# Built when it is needed and freed when it closes. A standing card is nine nodes in every run for
	# a screen shown a dozen times, and the late-game node budget has no room to spare.
	var card: Control = act_card_scene.instantiate() as Control
	card.name = &"ActCard"
	$Ui.add_child(card)
	card.call("play", card_text, hold_pause)
	await card.finished
	card.queue_free()


## Speak lines over the fight, one after another. They go ahead of every routine line.
func _tell(rows: Array[Dictionary]) -> void:
	if rows.is_empty() or not _story_is_on():
		return
	_clues.append_array(rows)
	StoryNights.fetch_faces(rows)
	# Held from this frame on, so nothing slips in before the first of them speaks.
	_clue_until_msec = maxi(_clue_until_msec, Time.get_ticks_msec())
	_schedule_strip_flush()


## A clue of tonight at the first and at the last beacon. True when there was one, and then the
## routine beacon line stays unspent for another time.
func _tell_beacon() -> bool:
	if not _story_is_on():
		return false
	var rows: Array[Dictionary] = StoryNights.rows(_story_night, StoryNights.BEACON, _hero_id())
	var last: bool = _lit_count >= _beacons.size()
	if _lit_count != 1 and not last:
		return false
	var index: int = 1 if last else 0
	if index >= rows.size() or Chronicle.hear(HEARD_LAST_BEACON if last else HEARD_FIRST_BEACON):
		return false
	_tell([rows[index]] as Array[Dictionary])
	return true


func _tell_guardian() -> void:
	if _story_is_on() and not Chronicle.hear(HEARD_GUARDIAN):
		_tell(StoryNights.rows(_story_night, StoryNights.GUARDIAN, _hero_id()))


## A guardian fell, so this night is over whatever happens next. Saved here and not after the
## conversation: closing the app on the reward screen must not take the night back.
func _finish_story_night() -> void:
	if not _story_is_on():
		return
	_clues.clear()
	_story_end_due = Chronicle.finish_night()
	_story_start_due = true
	_story_night = _story_end_due + 1


## The closing conversation, with the game paused from the first line to the last. What an act
## leaves behind and the question it opens come at the end, so they are what you walk away with.
func _play_night_end() -> void:
	var night: int = _story_end_due
	_story_end_due = 0
	_story_playing = true
	var rows: Array[Dictionary] = StoryNights.rows(night, StoryNights.END, _hero_id())
	if StoryNights.closes_act(night):
		rows.append({"speaker": "lumi", "mood": "laugh",
			"text": tr("STORY_GIFT_%d" % StoryNights.act_of(night))})
	if night <= StoryNights.MAIN_NIGHTS:
		rows.append({
			"speaker": _hero_id(), "name": tr("OPEN_QUESTION"), "mood": "think",
			"text": StoryNights.faded(StoryNights.question(night), night)})
	var spoken: Array[Dictionary] = []
	rows.append({})                              # Closes the last stretch of talk.
	for row in rows:
		if row.has("text"):
			spoken.append(row)
			continue
		if not spoken.is_empty():
			_dialogue.play_rows(spoken.duplicate(), true)
			await _dialogue.finished
			spoken.clear()
		if not is_inside_tree():
			return
		if row.has("card"):
			await _play_story_card(Acts.story_card(str(row["card"])), true)
			if not is_inside_tree():
				return
	_story_playing = false
	# Whatever opens next must find the game running, and find it in this same frame.
	get_tree().paused = false
	_try_open_cycle_decision()


## Open the next night once the reward, the conversation and the choice are all behind.
func _flush_night_start() -> void:
	if not _story_start_due or _over or _story_playing or _relic.visible or _result.visible \
			or _run_choice.visible or _cycle_decision_queued:
		return
	_story_start_due = false
	_open_night()


## Hero speaks one line. If none remain, pass quietly.
##
## Does not pause play — the balloon only appears over the player's head and fades.
## Stay silent during capture or after the run ends. Leftover on-screen text shakes the store
## screenshot fingerprint.
func _say(moment: String) -> void:
	if _over or _transitioning:
		return
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		return
	if _voice_panel == null or not is_instance_valid(_voice_panel):
		return
	if _clues_active():
		# The story has the strip. A first sight is still written down; the line itself stays
		# unspent and may be said another time.
		if not Chronicle.id_for_moment(moment).is_empty():
			Chronicle.mark(moment)
		return
	var line: String = _voice.take(moment, _hero_id())
	if line.is_empty():
		return
	# A first-sight line is also a chronicle entry: seeing it once keeps it.
	var lore_id: String = Chronicle.id_for_moment(moment)
	if not lore_id.is_empty():
		Chronicle.mark(lore_id)
	_voice_panel.say(_hero_for_run(), line)
	if moment.begins_with("place_"):
		# A new discovery owns the strip for a readable interval. Fork and
		# guardian lines that fire on the same beacon wait it out instead of
		# replacing the discovery in the same frame.
		_place_guard_until_msec = Time.get_ticks_msec() \
			+ int(PLACE_GUARD_SECONDS * 1000.0)


## Speak a line that must not cut off a fresh place discovery.
##
## The fork voice line, the guardian first-meet line and the moonfire line all
## fire on the same beacon that restores a place. When the discovery guard is
## up the line is taken now — so the run's no-repeat consumption stays exactly
## as if it had spoken — and the strip shows it after the discovery has been
## readable. Only the strip waits: gate labels, the guardian banner and its
## bolts are already on screen. A first meet is recorded at once; the meeting
## happened whether or not its line has spoken yet.
func _say_after_discovery(moment: String) -> void:
	if _over or _transitioning:
		return
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		return
	if not _place_guard_active() and not _clues_active():
		_say(moment)
		return
	var line: String = _voice.take(moment, _hero_id())
	if line.is_empty():
		return
	var lore_id: String = Chronicle.id_for_moment(moment)
	if not lore_id.is_empty():
		Chronicle.mark(lore_id)
	_say_deferred_line = line
	_schedule_strip_flush()


func _clues_active() -> bool:
	return not _clues.is_empty() or Time.get_ticks_msec() < _clue_until_msec


func _place_guard_active() -> bool:
	return Time.get_ticks_msec() < _place_guard_until_msec


func _schedule_strip_flush() -> void:
	if _strip_flush_running:
		return
	_strip_flush_running = true
	_flush_strip.call_deferred(_run_generation)


## Speak what the strip owed: suppressed discoveries first, then the deferred
## line. Never past the run's end, never over a modal, a transition or capture.
## Every queued entry already has its chronicle record, so giving up after a
## long block loses a reading, never a record.
func _flush_strip(generation: int) -> void:
	# Let the screen settle before speaking anything owed: a modal that just
	# closed may be handing off to another one in the same frame.
	await get_tree().create_timer(1.0, false).timeout
	var waits: int = 0
	while waits < 40:
		if generation != _run_generation or _over or not is_inside_tree():
			break
		if _clues.is_empty() and _say_deferred_line.is_empty() and _places_pending.is_empty():
			break
		if _capture_progress_frozen:
			_say_deferred_line = ""
			_clues.clear()
			break
		var remaining: float = float(maxi(_place_guard_until_msec, _clue_until_msec) \
			- Time.get_ticks_msec()) / 1000.0
		if remaining > 0.0:
			await get_tree().create_timer(remaining, false).timeout
			waits += 1
			continue
		if _strip_blocked():
			await get_tree().create_timer(1.0, false).timeout
			waits += 1
			continue
		if not _clues.is_empty():
			var row: Dictionary = _clues.pop_front()
			var words: String = str(row["text"])
			_clue_until_msec = Time.get_ticks_msec() + int(VoicePanel.hold_for(words) * 1000.0)
			if _voice_panel != null and is_instance_valid(_voice_panel):
				_voice_panel.say_as(StoryNights.row_face(row), words)
			waits = 0
			continue
		if not _places_pending.is_empty():
			var terrain: int = _places_pending[0]
			var id: String = PlaceMemory.terrain_id(terrain)
			if _places_seen_run.has(id) or _maybe_show_place_memory(terrain):
				_places_pending.pop_front()
			else:
				# Quiet screen and still refused: do not spin on it.
				_places_pending.pop_front()
			continue
		var line: String = _say_deferred_line
		_say_deferred_line = ""
		if _voice_panel != null and is_instance_valid(_voice_panel):
			_voice_panel.say(_hero_for_run(), line)
	# Giving up after a long block drops the readings; every record was
	# already written, so nothing is lost silently.
	_say_deferred_line = ""
	_places_pending.clear()
	_clues.clear()
	_strip_flush_running = false


## A modal, a loot panel or a wipe is up: the strip stays quiet.
func _strip_blocked() -> bool:
	return _transitioning or _story_playing or _dialogue.is_open() or _relic.visible \
		or _result.visible or _run_choice.visible


## BGM playback rate for the current cycle.
func _arena_bgm_pitch() -> float:
	var extra: float = BGM_PITCH_PER_CYCLE * float(maxi(_cycle - 1, 0))
	return minf(BGM_PITCH_BASE + extra, BGM_PITCH_MAX)


func _guardian_resource_path() -> String:
	return _guardian_path_for(_terrain_at(_zone_index))


## Which of a place's guardians answers the beacons there. The classic three grow with the cycle;
## the places that came later grow with how often you have met theirs, so a first meeting is always
## the younger form and a later one the grown-up.
func _guardian_path_for(terrain: int) -> String:
	var step: Dictionary = WORLD_STEPS[terrain]
	var roster: Variant = step.get("guardians", [])
	if roster is Array and not (roster as Array).is_empty():
		var paths: Array = roster as Array
		var tier: int = _cycle - 1 if terrain < Expedition.CLASSIC_TERRAINS \
			else int(_guardian_meetings.get(terrain, 0))
		return str(paths[clampi(tier, 0, paths.size() - 1)])
	return str(step["guardian"])


## Time of day matching how many beacons are lit.
func _time_step() -> Dictionary:
	return TIME_STEPS[clampi(_lit_count, 0, TIME_STEPS.size() - 1)]


## Later cycles read colder at the same beacons. Capture-state checks
## compare against the shaded tone, so update them together.
func _cycle_shade() -> Color:
	if _cycle >= 7:
		return Color(0.88, 0.92, 1.0, 1.0)
	if _cycle >= 4:
		return Color(0.95, 0.96, 1.0, 1.0)
	return Color.WHITE


## Bake one room.
##
## The seed mixes run, cycle, and terrain. The same cycle of the same run keeps the same layout,
## but the next cycle changes prop placement as well as terrain so it feels like a new place.
func _make_room() -> Room:
	var step: Dictionary = _world_step()
	if _in_secret_forest(_zone_index):
		step = WORLD_STEPS[SECRET_FOREST_GROUND]
	var room_path: String = str(step["room"])
	var room: Room = room_scene.instantiate() as Room
	_rooms_root.add_child(room)
	room.build(load(room_path) as RoomKind,
		hash([_run_seed, _cycle, _zone_index, room_path]))
	return room


## Swap in the terrain for the current cycle.
##
## After a guardian fight trash has cleared and the loot panel is about to cover the screen.
## Swapping immediately in that gap avoids drawing two rooms stacked for long, keeping mobile cost steady.
func _change_world(animated: bool = true, relocate_pickups: bool = true) -> void:
	_refresh_omens()
	var old: Room = _room
	_room = _make_room()
	if old != null and is_instance_valid(old):
		old.queue_free()
	_hud.minimap.show_room(_room)
	if _stage != null:
		_stage.set_room(_room)
	_room.watched = _player
	_player.set_terrain_room(_room)
	if _bullets != null and is_instance_valid(_bullets):
		_bullets.set_terrain_room(_room)
		_bullets.clear()
		_bullets.quiet_for(BULLET_QUIET_ON_ARRIVAL)
	_player.position = _room.nearest_clear(_player.position, 4.0)
	_player.reset_physics_interpolation()
	for spirit in _spirits:
		if is_instance_valid(spirit):
			spirit.set_terrain_room(_room)
			var radius: float = float(spirit.terrain_radius()) \
				if spirit.has_method("terrain_radius") else 10.0
			spirit.position = _room.nearest_clear(spirit.position, radius)
			spirit.reset_physics_interpolation()
	if relocate_pickups:
		_move_transition_pickups(Vector2.ZERO)

	_apply_time_tone(animated)


## Draw this zone's omens and apply them. Each zone of each cycle draws its own, so a route is a
## choice of places and of the rule you take with them. Nothing before Depth 1.
func _refresh_omens() -> void:
	_omens = Expedition.omens_for(_run_seed, _cycle, _zone_index)
	_omen_effects = Expedition.omen_effects(_omens)
	var keys: Array[String] = []
	for omen in _omens:
		keys.append(Expedition.omen_name_key(omen))
	_hud.set_omens(keys)
	for beacon in _beacons:
		beacon.set_charge_scale(float(_omen_effects["beacon"]))


## Open the far gate after the first two beacons. A chase pack sticks from behind while you run for it.
##
## In a real run from cycle 2 the gate is a **fork**: a second gate opens on another rim and each one
## names the place it leads to. The one you run for decides the next terrain, and after the second
## beacon that terrain is where the guardian lives, so the choice is a choice of boss.
func _open_escape(extended_moonfire: bool = false) -> void:
	if (OS.is_debug_build() and _debug_hero_direction_capture_active) \
			or _escape_active or _transitioning or _lit_count >= _beacons.size():
		return

	var middle: Vector2 = Room.MAP * 0.5
	var candidates: Array[Dictionary] = [
		{
			"at": Vector2(Room.PLAY.end.x - GATE_EDGE_INSET, middle.y),
			"direction": Vector2.RIGHT,
		},
		{
			"at": Vector2(Room.PLAY.position.x + GATE_EDGE_INSET, middle.y),
			"direction": Vector2.LEFT,
		},
		{
			"at": Vector2(middle.x, Room.PLAY.position.y + GATE_EDGE_INSET),
			"direction": Vector2.UP,
		},
		{
			"at": Vector2(middle.x, Room.PLAY.end.y - GATE_EDGE_INSET),
			"direction": Vector2.DOWN,
		},
	]
	var picked: Dictionary = _farthest_gate(candidates, [])
	_close_fork_gates()

	_gate_direction = picked["direction"]
	_gate.position = picked["at"]
	_gate.reset_physics_interpolation()
	_gate.close()
	if _forks_enabled and Expedition.forks_open(_cycle):
		_open_fork(picked, _farthest_gate(candidates, [picked]))
	_gate.open()
	if _gate_b != null and is_instance_valid(_gate_b):
		_gate_b.open()
	_play_world_sfx(SFX_GATE, 2.0)
	_escape_active = true
	_escape_wave_left = 0.8
	_escape_waves_spawned = 0
	# Close any queued normal raid before the gate opens so it does not overlap the escape formation.
	_raid_queue.clear()
	var message: String = tr("BEACON_KINDLED_EXTENDED") % _lit_count \
		if extended_moonfire else tr("BEACON_KINDLED") % _lit_count
	_hud.announce(message, Color(0.46, 0.94, 1.0, 1))


## The rim gate farthest from the player that is not one of `skip`.
func _farthest_gate(candidates: Array[Dictionary], skip: Array) -> Dictionary:
	var picked: Dictionary = {}
	var farthest: float = -1.0
	for candidate in candidates:
		if skip.has(candidate):
			continue
		var distance: float = _player.position.distance_squared_to(candidate["at"])
		if distance > farthest:
			farthest = distance
			picked = candidate
	return picked


## Turn the gate into a fork: name both destinations and put a second gate on another rim.
func _open_fork(first: Dictionary, second: Dictionary) -> void:
	if second.is_empty():
		return
	# Write down where we stand, so the options exclude it and the route stays whole.
	_route[clampi(_zone_index, 0, _route.size() - 1)] = _terrain_at(_zone_index)
	var options: Array[int] = Expedition.gate_options(_run_seed, _cycle, _zone_index, _route)
	if options.size() < 2:
		return
	_fork_options = options
	_fork_directions = [first["direction"] as Vector2, second["direction"] as Vector2]
	_gate_b = moon_gate_scene.instantiate() as Node2D
	add_child(_gate_b)
	_gate_b.position = second["at"]
	_gate_b.reset_physics_interpolation()
	_gate_b.close()
	_gate_b.entered.connect(_on_gate_entered.bind(1))
	if _stage != null:
		_stage.props().add_gate(_gate_b)
	_name_gate(_gate, 0)
	_name_gate(_gate_b, 1)
	# The gates already name their places; the voice line waits out a fresh
	# discovery instead of replacing it in the same frame.
	_say_after_discovery("fork")


## Say where a fork gate leads: the terrain, what waits there (the guardian on the way to
## the third zone, the omen on the way to the second), and the memory waiting
## in that place. The clue rides its own line, so the dodge information stays
## exactly where it was.
func _name_gate(gate: Node2D, index: int) -> void:
	var terrain: int = _fork_options[index]
	var step: Dictionary = WORLD_STEPS[terrain]
	var next_zone: int = clampi(_zone_index + 1, 0, _beacons.size() - 1)
	var detail: String = ""
	if next_zone >= _beacons.size() - 1:
		var kind: SpiritKind = load(_guardian_path_for(terrain)) as SpiritKind
		if kind != null:
			detail = tr(kind.display_name)
	else:
		var omens: Array[int] = Expedition.omens_for(_run_seed, _cycle, next_zone)
		var names: PackedStringArray = PackedStringArray()
		for omen in omens:
			names.append(tr(Expedition.omen_name_key(omen)))
		detail = ", ".join(names)
	gate.set_destination(
		tr(_place_name(terrain, next_zone)), detail, step["emblem"] as Color,
		tr(PlaceMemory.clue_key(terrain)))
	# The caption it just named must also clear the hero reading it.
	gate.track_player(_player)


## Close the second gate and forget the fork. Safe to call any time.
func _close_fork_gates() -> void:
	_fork_options.clear()
	_fork_directions.clear()
	if _gate_b != null and is_instance_valid(_gate_b):
		_gate_b.queue_free()
	_gate_b = null


func _tick_escape(delta: float) -> void:
	if _escape_waves_spawned >= ESCAPE_WAVE_MAX:
		return
	_escape_wave_left -= delta
	if _escape_wave_left > 0.0:
		return
	_escape_wave_left += ESCAPE_WAVE_INTERVAL
	_escape_waves_spawned += 1
	_spawn_escape_wave()


## Place a small chase pack behind the running player, opposite the gate.
func _spawn_escape_wave() -> void:
	_prune_spirits()
	var available: int = spirit_cap() - _spirits.size() - _raid_queue.size()
	var count: int = mini(ESCAPE_WAVE_COUNT, maxi(available, 0))
	if count <= 0:
		return
	var toward_gate: Vector2 = (_nearest_gate_position() - _player.position).normalized()
	if toward_gate.length_squared() < 0.01:
		toward_gate = _gate_direction
	var side: Vector2 = Vector2(-toward_gate.y, toward_gate.x)
	var behind: Vector2 = _player.position - toward_gate * 190.0
	for i in count:
		var lane: float = float(i) - float(count - 1) * 0.5
		var at: Vector2 = _room.clamp_to_play(behind + side * lane * 38.0)
		_summon(at, "", 0.78, false)


## The open gate closest to the player. With one gate that is the gate.
func _nearest_gate_position() -> Vector2:
	if _gate_b == null or not is_instance_valid(_gate_b):
		return _gate.position
	if _player.position.distance_squared_to(_gate_b.position) \
			< _player.position.distance_squared_to(_gate.position):
		return _gate_b.position
	return _gate.position


## Cross a moon gate into the real next terrain. `which` is the gate of a fork (0 is the first).
func _on_gate_entered(which: int = 0) -> void:
	if (OS.is_debug_build() and _debug_hero_direction_capture_active) \
			or not _escape_active or _transitioning or _over:
		return
	# The gate you ran for decides where you go and which side of the new room you arrive on.
	var chosen_terrain: int = -1
	if _fork_options.size() == 2:
		var pick: int = clampi(which, 0, 1)
		chosen_terrain = _fork_options[pick]
		_gate_direction = _fork_directions[pick]
	_close_fork_gates()
	_analytics_track("gate_crossed", {
		"cycle": _cycle,
		"terrain": _analytics_terrain_id(),
		"elapsed_ms": _analytics_elapsed_ms(),
	})
	_transitioning = true
	_zone_serial += 1
	_end_moment()
	_escape_active = false
	_detour.hold_still(true)
	_treasures.hold_still(true)
	_gate.close()
	_stick.set_active(false)
	_pause.set_available(false)
	_player.set_move_input(Vector2.ZERO)
	_player.velocity = Vector2.ZERO
	_invulnerable = maxf(_invulnerable, 2.0)

	# Auto rings, ripples, and projectiles keep running while the wipe rises. Clear target lists and
	# queued shots first so kills and level-ups do not happen behind the covered screen.
	_raid_queue.clear()
	_clear_hostile_projectiles()
	_clear_hostile_projectiles.call_deferred()
	_clear_friendly_projectiles()
	_clear_friendly_projectiles.call_deferred()
	for spirit in _spirits:
		if is_instance_valid(spirit):
			spirit.retreat()
	_spirits.clear()
	_bank_transition_embers()
	_set_transition_orbs_paused(true)

	_zone_wipe_label.text = tr("ZONE_TRAVEL")
	_zone_wipe.modulate.a = 0.0
	_zone_wipe.visible = true
	var cover: Tween = create_tween()
	cover.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cover.tween_property(_zone_wipe, "modulate:a", 1.0, ZONE_FADE_SECONDS)
	await cover.finished
	if _over or not is_inside_tree():
		return

	var old_player: Vector2 = _player.position
	_zone_index = clampi(_lit_count, 0, _beacons.size() - 1)
	if chosen_terrain >= 0:
		_route[_zone_index] = chosen_terrain
	# Pickups move below by entrance-relative coords, then resolve against the new terrain collision.
	_change_world(false, false)
	# A new place, its own tune; the screen is still covered.
	_select_arena_theme()
	_player.position = _room.nearest_clear(_zone_entry_position(), 4.0)
	_player.velocity = Vector2.ZERO
	_player.reset_physics_interpolation()
	var camera: Camera2D = _player.get_node("Cam") as Camera2D
	if camera != null:
		camera.reset_smoothing()
	_move_transition_pickups(_player.position - old_player)
	_place_current_beacon()
	_refresh_beacon_visibility()
	_zone_wipe_label.text = tr("ZONE_ENTER") % tr(_place_name(_terrain_at(_zone_index), _zone_index))
	if not _omens.is_empty():
		var names: PackedStringArray = PackedStringArray()
		for omen in _omens:
			names.append(tr(Expedition.omen_name_key(omen)))
		_zone_wipe_label.text += "\n" + ", ".join(names)

	# Give a short beat to read the terrain name, then reopen the field.
	await get_tree().create_timer(0.24, false).timeout
	if not is_inside_tree():
		return
	var reveal: Tween = create_tween()
	reveal.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	reveal.tween_property(_zone_wipe, "modulate:a", 0.0, ZONE_FADE_SECONDS)
	await reveal.finished
	if not is_inside_tree():
		return
	_zone_wipe.visible = false
	_stick.set_active(true)
	_pause.set_available(true)
	_transitioning = false
	_set_transition_orbs_paused(false)
	_spawn_timer = minf(_spawn_timer, 1.2)
	_raid_left = maxf(_raid_left, 8.0)
	_spawn_arrival_pursuers()
	var serial: int = _zone_serial
	get_tree().create_timer(1.1, false).timeout.connect(
		_announce_world_rule_if_current.bind(serial))
	# Safe segment entry: the world, beacons and rewards are all stable, so
	# the gate is sealed and its score delta banked.
	_journey_checkpoint(true)


func _zone_entry_position() -> Vector2:
	var middle: Vector2 = Room.MAP * 0.5
	if _gate_direction.x > 0.5:
		return Vector2(Room.PLAY.position.x + 76.0, middle.y)
	if _gate_direction.x < -0.5:
		return Vector2(Room.PLAY.end.x - 76.0, middle.y)
	if _gate_direction.y > 0.5:
		return Vector2(middle.x, Room.PLAY.position.y + 76.0)
	return Vector2(middle.x, Room.PLAY.end.y - 76.0)


## Only two spirits follow to the new terrain entrance. Clearing all of them breaks tension at the gate.
func _spawn_arrival_pursuers() -> void:
	var side: Vector2 = Vector2(-_gate_direction.y, _gate_direction.x)
	for i in 2:
		var lane: float = -0.5 + float(i)
		var at: Vector2 = _room.clamp_to_play(
			_player.position - _gate_direction * 58.0 + side * lane * 44.0)
		_summon(at, "", 0.68, false)


## Do not leave moon embers on the off-screen previous terrain. Settle them into the gauge on travel.
func _bank_transition_embers() -> void:
	for i in _ember_elites.size():
		_gain_moonfire(_ember_value(_ember_elites[i]))
	_ember_positions.clear()
	_ember_elites.clear()
	_ember_sources.clear()
	_pending_embers = 0
	for ember in get_tree().get_nodes_in_group("moon_embers"):
		if not is_instance_valid(ember):
			continue
		if ember.has_method("drain_for_transition"):
			_gain_moonfire(float(ember.drain_for_transition()))


## Carry dropped weapon cores into the next room; clear heal dew when crossing the gate.
## Letting dew follow turns travel into a mobile warehouse of the previous terrain's heals.
func _move_transition_pickups(offset: Vector2) -> void:
	_move_transition_pickup_group(
		&"power_orbs", offset, POWER_ORB_TERRAIN_RADIUS)
	_move_transition_pickup_group(
		&"missile_cores", offset, MISSILE_CORE_TERRAIN_RADIUS)
	for dew in get_tree().get_nodes_in_group("moon_dews"):
		if is_instance_valid(dew):
			dew.queue_free()


func _move_transition_pickup_group(
		group: StringName,
		offset: Vector2,
		radius: float,
	) -> void:
	for pickup in get_tree().get_nodes_in_group(group):
		if not is_instance_valid(pickup):
			continue
		if pickup.has_method("shift_for_transition"):
			pickup.shift_for_transition(offset, Room.PLAY)
		else:
			pickup.position = _room.clamp_to_play(pickup.position + offset)
		pickup.position = _room.nearest_clear(pickup.position, radius)
		if pickup.has_method("set_terrain_room"):
			pickup.set_terrain_room(_room)
		pickup.reset_physics_interpolation()


func _set_transition_orbs_paused(paused: bool) -> void:
	for group in [&"power_orbs", &"missile_cores"]:
		for orb in get_tree().get_nodes_in_group(group):
			if is_instance_valid(orb):
				if orb.has_method("set_transition_paused"):
					orb.set_transition_paused(paused)
				else:
					orb.set_process(not paused)


func _announce_world_rule_if_current(serial: int) -> void:
	if serial == _zone_serial and not _transitioning:
		_announce_world_rule()
		if not _omens.is_empty():
			_say("omen")


## Show beacon progress as night → blue dawn → sunrise → day.
func _apply_time_tone(animated: bool = true) -> void:
	var secret: bool = _in_secret_forest(_zone_index)
	# Beacons push the night back everywhere but there.
	var time: Dictionary = TIME_STEPS[0] if secret else _time_step()
	var tone: Color = time["tone"] * _cycle_shade()
	if secret:
		tone *= SECRET_FOREST_TONE

	if _brighten != null and _brighten.is_valid():
		_brighten.kill()
	if animated:
		_brighten = create_tween()
		_brighten.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_brighten.tween_property(_rooms_root, "modulate", tone, BRIGHTEN_SECONDS)
	else:
		_rooms_root.modulate = tone

	_hud.set_world(_place_name(_terrain_at(_zone_index), _zone_index), str(time["name"]))












## Screen fit.
##
## The arena root is a `Node2D`, so shifting itself also moves the forest and all three beacons.
## The title root is a `Control`, so forest and beacons must shift separately. Same math lives once
## in `Screen` for both to reuse.
## The camera follows the player.
##
## The arena used to center itself on screen. One stage-sized screen made that fine.
## The map is now 1900×1180 and **does not fit on screen.**
## `Player/Cam` follows and stops at the map edge.
func _recenter() -> void:
	position = Vector2.ZERO
	var viewport_rect: Rect2 = get_viewport().get_visible_rect()
	var safe_rect: Rect2 = Screen.viewport_safe_rect(get_viewport())
	for anchored: Control in [_stick, _dash_button, _finisher_button, _hud]:
		Screen.apply_safe_area(anchored, safe_rect, viewport_rect)
	for modal: Control in [
		_result, _pause, _settings, _credits, _ladder,
		_relic, _run_choice,
	]:
		Screen.apply_safe_content(modal, safe_rect, viewport_rect)


## Register one spirit with the arena. Same for scene-placed and later-spawned ones.
func _register_spirit(spirit: Node2D) -> void:
	# Homing missiles use this to reacquire when they lose a target. The arena's `_spirits`
	# array could be passed in, but a projectile that knows the arena entangles the two.
	spirit.add_to_group("spirits")
	spirit.set_target(_player)
	spirit.set_terrain_room(_room)
	spirit.set_projectile_hit_handler(_on_player_hit)
	spirit.touched_player.connect(_on_player_hit)
	spirit.perished.connect(_on_spirit_perished)
	spirit.silenced.connect(_on_solo_silenced)
	_spirits.append(spirit)


func _clear_hostile_projectiles() -> void:
	if _bullets != null and is_instance_valid(_bullets):
		_bullets.clear()
	for projectile in get_tree().get_nodes_in_group("hostile_projectiles"):
		if is_instance_valid(projectile):
			projectile.set_physics_process(false)
			projectile.queue_free()


func _clear_friendly_projectiles() -> void:
	for projectile in get_tree().get_nodes_in_group("friendly_projectiles"):
		if is_instance_valid(projectile):
			projectile.set_physics_process(false)
			projectile.queue_free()


## Nearest spirit in range. null if none.
##
## **Finding enemies is the arena's job, not the player's.** The enemy list already lives here, and
## this is the third place Lesson 6's "the player does not even read the stick" rule applies.
func _nearest_spirit() -> Node2D:
	var melee: Dictionary = HeroWeapons.melee_spec(_hero_for_run().attack_profile)
	if bool(melee.get("orbit", false)):
		# The scythe only bites its ring: trigger on band presence, not the hole.
		return _nearest_in_band(_player.attack_range
			* HeroWeapons.ORBIT_INNER_FRACTION, _wave_reach(melee))
	return _nearest_in(_wave_reach(melee))


## How far a swing carries: the blade, and for a primary blade the crescent it throws.
func _wave_reach(melee: Dictionary) -> float:
	return _player.attack_range + minf(
		_player.attack_range * float(melee.get("wave", 0.0)), BladeWave.FARTHEST)


## Nearest spirit between two distances. Null if the band is empty.
func _nearest_in_band(inner: float, outer: float) -> Node2D:
	var best: Node2D = null
	var best_far: float = outer
	var shielded: Node2D = null
	for spirit in _spirits:
		if not is_instance_valid(spirit) or not spirit.is_attackable():
			continue
		var far: float = Impact.apart(spirit, _player.global_position)
		# A guardian is too wide to stand in the hole.
		if (far < inner and spirit != _guardian) or far > best_far:
			continue
		if not Impact.can_hurt(spirit):
			shielded = spirit
			continue
		best = spirit
		best_far = far
	return best if best != null else shielded


## Full-circle test for one swing: the full moon, the orbit ring, and any arc
## widened to 360 degrees all reach the antipodal bearing, so they skip the fan
## check. Anything narrower keeps it.
func _swing_full_circle(
	full_moon: bool, orbit: bool, attack_arc_degrees: float
) -> bool:
	return full_moon or orbit or attack_arc_degrees >= 360.0


## One bearing check inside a swing: full-circle swings hit every bearing.
##
## A computed antipodal angle lands within one float ulp of PI, and
## single-precision PI itself sits above the double PI a `> half_arc` comparison
## uses, so that comparison can flip one enemy by platform libm. Full-circle
## swings skip the fan check instead of trusting the boundary; partial fans
## keep it.
func _swing_arc_hits(angle_diff: float, half_arc: float, full_circle: bool) -> bool:
	if full_circle:
		return true
	return absf(angle_diff) <= half_arc


## Swing the moon blade and cut every spirit inside the fan.
##
## One swing **hits everything it reaches.** Hitting only the nearest leaves no way out when
## three spirits stick overlapping. Dancer alternates twin cuts left/right; Eclipse sweeps a
## timed ring with a safe hole at the feet.
func _swing_at(target: Node2D) -> void:
	var direction: Vector2 = (target.global_position - _player.global_position).normalized()
	if direction.length() < 0.01:
		direction = Vector2.DOWN

	var profile: Hero.AttackProfile = _hero_for_run().attack_profile
	var melee: Dictionary = HeroWeapons.melee_spec(profile)
	var full_moon: bool = false
	var full_moon_evolved: bool = Relic.family_evolved(
		_taken, Relic.Family.FULL_MOON)
	var full_moon_resonant: bool = Relic.family_resonant(
		_taken, Relic.Family.FULL_MOON)
	# A swing may start for the crescent alone. What was saved up for one great blow waits
	# until the blade itself reaches.
	var in_reach: bool = Impact.apart(target, _player.global_position) <= _player.attack_range
	if in_reach and (full_moon_evolved or full_moon_resonant):
		if full_moon_evolved:
			_full_moon_swings += 1
		full_moon = _full_moon_primed \
			or (full_moon_evolved and _full_moon_swings % 3 == 0)
		_full_moon_primed = false
	if bool(melee.get("twin", false)) and not full_moon:
		direction = direction.rotated(
			deg_to_rad(HeroWeapons.TWIN_OFFSET_DEGREES) * _twin_side)
		_twin_side *= -1.0
	_player.attack(direction, full_moon)
	_play_weapon_sfx(profile, HeroWeapons.primary_side(profile) != HeroWeapons.Side.MELEE)

	var reach: float = _player.attack_range * (1.15 if full_moon else 1.0)
	var orbit: bool = bool(melee.get("orbit", false)) and not full_moon
	var inner: float = reach * HeroWeapons.ORBIT_INNER_FRACTION if orbit else 0.0
	var full_circle: bool = _swing_full_circle(
		full_moon, orbit, _player.attack_arc)
	var half_arc: float = PI if full_circle \
		else deg_to_rad(_player.attack_arc) * 0.5
	var damage: int = _scaled(_player.attack_damage, 1.10) \
		if full_moon else _player.attack_damage
	# A moonstep's answer rides on the hero's own weapon, whichever hand holds it.
	var primary: bool = HeroWeapons.primary_side(profile) == HeroWeapons.Side.MELEE
	var heavy: bool = full_moon
	if primary and in_reach and _moonstep_primed:
		_moonstep_primed = false
		heavy = true
		damage = _scaled(damage, MOONSTEP_BOOST)
	var blade: Impact.Weight = Impact.Weight.SOLID if primary else Impact.Weight.LIGHT
	_show_cut(direction, half_arc, reach, heavy, primary)
	var wave: BladeWave = _throw_wave(melee, direction, reach, full_circle, damage, heavy)
	var connected: int = 0
	if _bullets != null and is_instance_valid(_bullets) and _bullets.missile_count() > 0:
		var stand: Vector2 = _player.global_position
		connected += _bullets.burst_missiles(func(at: Vector2) -> bool:
			return at.distance_to(stand) <= reach + 8.0 \
				and _swing_arc_hits(direction.angle_to(at - stand), half_arc, full_circle))
	if melee.has("parry"):
		_parry(int(melee["parry"]), direction, half_arc, reach, full_circle)
	for spirit in _spirits:
		if not is_instance_valid(spirit) or not spirit.is_attackable():
			continue
		var to_spirit: Vector2 = spirit.global_position - _player.global_position
		var far: float = Impact.apart(spirit, _player.global_position)
		if far > reach or (far < inner and spirit != _guardian):
			continue
		# Outside the fan is also outside the drawn slash. Visible range and hit range stay the same.
		if not _swing_arc_hits(direction.angle_to(to_spirit), half_arc, full_circle):
			continue
		if wave != null:
			wave.spare(spirit)
		Impact.strike(spirit, damage, _player.global_position,
			Impact.Weight.HEAVY if heavy else blade)
		connected += 1
	if connected > 0:
		combat_impact(_player.global_position, heavy)
		if not heavy:
			_shake(0.7 + 0.25 * float(mini(connected, 4)), direction)


## Small bullets the blade passes through are knocked out of the air.
func _parry(
		most: int, direction: Vector2, half_arc: float, reach: float, full_circle: bool) -> void:
	if _bullets == null or not is_instance_valid(_bullets):
		return
	var stand: Vector2 = _player.global_position
	var cut: PackedVector2Array = _bullets.cut_down(func(at: Vector2) -> bool:
		return at.distance_to(stand) <= reach + 8.0 \
			and _swing_arc_hits(direction.angle_to(at - stand), half_arc, full_circle), most)
	for at: Vector2 in cut:
		_sparks.contact(at - Vector2(0.0, Flight.HEIGHT), at - stand,
			_hero_for_run().projectile_primary, Impact.Weight.SOLID)
	if not cut.is_empty() and _graze_sfx_left <= 0.0:
		_graze_sfx_left = 0.05
		_play_world_sfx(SFX_CUT, 6.0, randf_range(0.94, 1.1))


## Send the crescent on from the tip of a primary blade. Null for a sidearm.
func _throw_wave(
		melee: Dictionary, direction: Vector2, reach: float, full_circle: bool,
		damage: int, heavy: bool) -> BladeWave:
	var share: float = float(melee.get("wave", 0.0))
	if share <= 0.0:
		return null
	var hero: Hero = _hero_for_run()
	var wave: BladeWave = BladeWave.new()
	wave.origin = _player.global_position
	wave.angle = direction.angle()
	wave.full_circle = full_circle
	wave.half = PI if full_circle \
		else minf(deg_to_rad(_player.attack_arc) * 0.5, BladeWave.HALF_ARC)
	wave.start = reach
	wave.radius = reach
	wave.reach = reach + minf(reach * share, BladeWave.FARTHEST)
	wave.damage = maxi(roundi(float(damage)
		* float(melee.get("wave_share", BladeWave.SHARE))), 1)
	wave.weight = Impact.Weight.SOLID if heavy else Impact.Weight.LIGHT
	wave.color = BladeWave.ECLIPSE_COLOR \
		if hero.attack_profile == Hero.AttackProfile.ECLIPSE else hero.projectile_primary
	_waves.append(wave)
	_sparks.wave(wave)
	return wave


func _tick_waves(delta: float) -> void:
	for index in range(_waves.size() - 1, -1, -1):
		var wave: BladeWave = _waves[index]
		if wave.advance(delta, _spirits) > 0:
			combat_impact(_player.global_position, false)
		if wave.is_spent():
			_waves.remove_at(index)


## Raid. Appear all at once around the player.
##
## **A steady stream alone makes endless mode dull.** Spirits walking in one-by-one at a fixed gap
## feel the same at 10 minutes or 30. A good survivor alternates quiet and chaos —
## that drop from a breath to surrounded on all sides is the dynamism.
##
## Surrounding is the point. A one-sided rush is escaped by walking the other way; a ring means
## you **have to break out.** That is also when dash earns its keep.
func _raid() -> void:
	if _over or _transitioning or _escape_active \
			or (_guardian != null and is_instance_valid(_guardian)):
		return
	var many: int = RAID_BASE + 2 * (_cycle - 1)
	if _encounter_kind() == RoomKind.Encounter.CROSSFIRE:
		many += 2                              # Open field formations are a bit wider
	many = mini(many, spirit_cap() - _spirits.size() - _raid_queue.size())
	if many <= 2:
		return                                   # Already full. More would not show

	_shake(3.0)

	# Terrain is not only a recolor — raids ask for different movement.
	var encounter: int = _encounter_kind()
	# A line when the pack closes in. The banner says what is coming; this says why —
	# a balloon, so the screen does not pause.
	_say("swarm")
	match encounter:
		RoomKind.Encounter.CROSSFIRE:
			_hud.announce(tr("RAID_CROSSFIRE"), Color(0.72, 0.88, 1.0, 1))
			_queue_crossfire(many)
		RoomKind.Encounter.CARAVAN:
			_hud.announce(tr("RAID_CARAVAN"), Color(1.0, 0.7, 0.38, 1))
			_queue_caravan(many)
		RoomKind.Encounter.SQUALL:
			_hud.announce(tr("RAID_SQUALL"), Color(0.8, 0.9, 1.0, 1))
			_queue_squall(many)
		RoomKind.Encounter.TIDE:
			_hud.announce(tr("RAID_TIDE"), Color(0.62, 1.0, 0.78, 1))
			_queue_tide(many)
		RoomKind.Encounter.VIGIL:
			_hud.announce(tr("RAID_VIGIL"), Color(1.0, 0.92, 0.66, 1))
			_queue_vigil(many)
		_:
			_hud.announce(tr("RAID_AMBUSH"), Color(0.7, 1.0, 0.72, 1))
			_queue_ambush(many)

	# A short quiet after the raid passes. **Contrast needs silence after it.**
	_spawn_timer = maxf(_spawn_timer, RAID_LULL)


## Forest — encircle with ~54° left open toward a beacon. Flee down the gap or break toward the ember.
func _queue_ambush(many: int) -> void:
	var gap_direction: Vector2 = _nearest_unlit_beacon_direction()
	var gap: float = deg_to_rad(54.0)
	var start: float = gap_direction.angle() + gap * 0.5
	var arc: float = TAU - gap
	for i in many:
		# Place evenly on the remaining arc outside the open fan, with a little jitter.
		var angle: float = start + arc * (float(i) + 0.5) / float(many) \
			+ randf_range(-0.08, 0.08)
		var reach: float = randf_range(RAID_RING, RAID_RING + 40.0)
		_queue_raid_spirit(_safe_raid_point(Vector2.RIGHT.rotated(angle), reach))


## Field — two side lines and two casters behind. Push one side first to make a safe half.
func _queue_crossfire(many: int) -> void:
	var horizontal_room: float = minf(
		_player.position.x - Room.PLAY.position.x,
		Room.PLAY.end.x - _player.position.x)
	var vertical_room: float = minf(
		_player.position.y - Room.PLAY.position.y,
		Room.PLAY.end.y - _player.position.y)
	var axis: Vector2 = Vector2.RIGHT if horizontal_room >= vertical_room else Vector2.DOWN
	var across: Vector2 = Vector2(-axis.y, axis.x)
	var first_side: int = many / 2
	for side_index in 2:
		var side: float = -1.0 if side_index == 0 else 1.0
		var count: int = first_side if side_index == 0 else many - first_side
		for i in count:
			var lane: float = float(i) - float(count - 1) * 0.5
			var direction: Vector2 = (axis * side * 220.0 + across * lane * 32.0).normalized()
			var reach: float = 245.0 if i == 0 else randf_range(205.0, 235.0)
			var forced: String = "res://resources/caster.tres" if i == 0 else ""
			_queue_raid_spirit(_safe_raid_point(direction, reach), forced)


## Camp — elite ember carrier and wedge escort. Ambush the carrier for a large ember.
func _queue_caravan(many: int) -> void:
	var origin: Vector2 = _farthest_spawn()
	var inward: Vector2 = (_player.position - origin).normalized()
	var outward: Vector2 = -inward
	var across: Vector2 = Vector2(-inward.y, inward.x)
	var carrier: Vector2 = _safe_raid_point(outward, RAID_RING + 24.0)
	_queue_raid_spirit(carrier, "res://resources/ember.tres", true)

	for i in many - 1:
		var row: int = i / 3 + 1
		var lane: int = i % 3 - 1
		var offset: Vector2 = outward * float(row) * 24.0 + across * float(lane) * 34.0
		var at: Vector2 = _room.clamp_to_play(carrier + offset)
		_queue_raid_spirit(at)


## Frost — a wall of spirits marching straight in with a two-lane gap in it. It comes from the side
## with more room behind it, so the wall is never squashed against the edge. Slip through the gap
## or dash through it.
func _queue_squall(many: int) -> void:
	var horizontal_room: float = minf(
		_player.position.x - Room.PLAY.position.x,
		Room.PLAY.end.x - _player.position.x)
	var vertical_room: float = minf(
		_player.position.y - Room.PLAY.position.y,
		Room.PLAY.end.y - _player.position.y)
	var axis: Vector2 = Vector2.RIGHT if horizontal_room >= vertical_room else Vector2.DOWN
	if randf() < 0.5:
		axis = -axis
	var across: Vector2 = Vector2(-axis.y, axis.x)
	var columns: int = clampi(many, 4, 9)
	var door: int = randi_range(1, columns - 3)
	var queued: int = 0
	for row in 4:
		for column in columns:
			if queued >= many:
				return
			if column == door or column == door + 1:
				continue
			var lane: float = float(column) - float(columns - 1) * 0.5
			var offset: Vector2 = axis * (225.0 + float(row) * 26.0) + across * lane * 34.0
			_queue_raid_spirit(_lane_point(offset, axis))
			queued += 1


## The nearest open point further out in the same lane. A tree in the way sets one walker
## back a step; pushed sideways instead, it would stand in the door.
func _lane_point(offset: Vector2, axis: Vector2) -> Vector2:
	for step in 8:
		var at: Vector2 = _player.position + offset + axis * float(step) * 14.0
		if _room.is_clear(at, 10.0):
			return at
	return _safe_raid_point(offset.normalized(), offset.length())


## Marsh — three tight pods rise round you at even spacing, so there are three wide gaps to
## slip through instead of one.
func _queue_tide(many: int) -> void:
	var start: float = randf() * TAU
	var per_pod: int = ceili(float(many) / 3.0)
	var queued: int = 0
	for pod in 3:
		var heading: Vector2 = Vector2.RIGHT.rotated(start + TAU * float(pod) / 3.0)
		var across: Vector2 = Vector2(-heading.y, heading.x)
		for index in per_pod:
			if queued >= many:
				return
			var lane: float = float(index % 3) - 1.0
			var depth: float = float(index / 3)
			var offset: Vector2 = heading * (RAID_RING + depth * 24.0) + across * lane * 30.0
			_queue_raid_spirit(_safe_raid_point(offset.normalized(), offset.length()))
			queued += 1


## Ruins — the watchers come in two beats: a group ahead of you now, and a few seconds later a
## second one closes in from behind. Whoever plans the way out of the first has to plan for the second.
func _queue_vigil(many: int) -> void:
	var ahead: Vector2 = _player.velocity
	if ahead.length() < 20.0:
		ahead = _player.facing_vector()
	ahead = ahead.normalized()
	var first: int = ceili(float(many) * 0.55)
	_queue_vigil_arc(ahead, first)
	var zone: int = _zone_serial
	var cycle: int = _cycle
	get_tree().create_timer(VIGIL_SECOND_BEAT, false).timeout.connect(
		_queue_vigil_second.bind(-ahead, many - first, zone, cycle))


func _queue_vigil_second(heading: Vector2, count: int, zone: int, cycle: int) -> void:
	# A raid that outlived its place is dropped, like every queued one.
	if _over or _transitioning or _escape_active or zone != _zone_serial or cycle != _cycle \
			or (_guardian != null and is_instance_valid(_guardian)):
		return
	_shake(2.5)
	_queue_vigil_arc(heading, mini(count, spirit_cap() - _spirits.size() - _raid_queue.size()))


func _queue_vigil_arc(heading: Vector2, count: int) -> void:
	var half: float = deg_to_rad(52.0)
	for index in count:
		var t: float = 0.5 if count == 1 else float(index) / float(count - 1)
		var angle: float = heading.angle() - half + 2.0 * half * t + randf_range(-0.05, 0.05)
		var reach: float = RAID_RING + (24.0 if index % 2 == 1 else 0.0) + randf_range(0.0, 14.0)
		_queue_raid_spirit(_safe_raid_point(Vector2.RIGHT.rotated(angle), reach))


## Nearest unlit beacon. The forest ambush exit points at the next objective.
func _nearest_unlit_beacon_direction() -> Vector2:
	var best: Node2D = null
	var best_distance: float = INF
	for beacon in _beacons:
		if not beacon.visible or beacon.lit:
			continue
		var distance: float = beacon.position.distance_squared_to(_player.position)
		if distance < best_distance:
			best = beacon
			best_distance = distance
	if best == null:
		return Vector2.RIGHT.rotated(randf() * TAU)
	return (best.position - _player.position).normalized()


## Keep a minimum distance so spirits clamped at the map edge do not pile under the player's feet.
func _safe_raid_point(direction: Vector2, reach: float) -> Vector2:
	var at: Vector2 = _room.clamp_to_play(_player.position + direction.normalized() * reach)
	if at.distance_to(_player.position) >= 150.0:
		return _room.nearest_clear(at, 10.0)
	var toward_center: Vector2 = (Room.MAP * 0.5 - _player.position).normalized()
	if toward_center.length() < 0.01:
		toward_center = -direction.normalized()
	return _room.nearest_clear(
		_room.clamp_to_play(
			_player.position + toward_center * maxf(reach, 180.0)),
		10.0)


func _queue_raid_spirit(
		at: Vector2,
		forced_kind: String = "",
		force_elite: bool = false,
		toughness_scale: float = 1.0) -> void:
	_raid_queue.append({
		"at": at,
		"kind": forced_kind,
		"elite": force_elite,
		"toughness": toughness_scale,
		"cycle": _cycle,
		"zone": _zone_serial,
	})


## Attach queued raids in short steps. Drop leftovers if terrain changed or a boss fight started.
func _tick_raid_queue(delta: float) -> void:
	if _raid_queue.is_empty():
		return
	if _guardian != null or _over:
		_raid_queue.clear()
		return
	_raid_spawn_left -= delta
	if _raid_spawn_left > 0.0:
		return
	_raid_spawn_left = RAID_SPAWN_STEP

	# Two per tick. Clearer formation than one every 0.08s, with a lower spawn peak.
	for i in 2:
		if _raid_queue.is_empty():
			break
		var queued: Dictionary = _raid_queue.pop_front()
		if int(queued["cycle"]) != _cycle or int(queued.get("zone", -1)) != _zone_serial \
				or _spirits.size() >= spirit_cap():
			continue
		_summon(
			queued["at"],
			str(queued["kind"]),
			float(queued["toughness"]),
			bool(queued["elite"]))


## A relic was picked. Apply it on the spot.
##
## **The effect must read immediately, but one card must not finish the build.** Show the post-pick
## preview and HUD rank, while combat power rises gradually across several cards.
func _on_relic_picked(
		relic: Relic, feedback: bool = true, analytics_source: String = "") -> void:
	if relic == null:
		return                                   # Nothing left to draw
	var cycle_reward: bool = _cycle_reward_pending
	var family: Relic.Family = Relic.family_of_relic(relic)
	var before: Dictionary = Relic.family_state(_taken, family) \
		if family != Relic.Family.NONE else {}
	var grant_count: int = maxi(int(relic.get_meta("grant_count", 1)), 1)
	var final_stack: int = int(relic.get_meta("stack", grant_count))
	var path: String = str(relic.get_meta("path", ""))
	var analytics_cycle: int = _completed_cycle if cycle_reward else _cycle
	if path.is_empty():
		path = relic.resource_path

	# Guardian loot is one rank today, but normal cards share this grant path so multi-stack offers
	# are supported. Array length and the card's rank number must always match.
	for i in grant_count:
		var item: Relic = relic if i == grant_count - 1 else relic.duplicate()
		item.set_meta("path", path)
		item.set_meta("stack", final_stack - grant_count + i + 1)
		item.set_meta("grant_count", 1)
		_taken.append(item)
		_feed(item)
	_settle_rates()
	_refresh_aux_weapons()
	var after: Dictionary = Relic.family_state(_taken, family) \
		if family != Relic.Family.NONE else {}
	_refresh_evolution_hud(family)
	var source: String = analytics_source if not analytics_source.is_empty() \
		else ("guardian" if cycle_reward else "level")
	_analytics_track("relic_chosen", {
		"relic": _analytics_resource_id(path),
		"family": _analytics_family_id(family),
		"source": source,
		"stack": clampi(final_stack, 1, 999),
		"cycle": analytics_cycle,
		"elapsed_ms": _analytics_elapsed_ms(),
	})
	# Opening gear counts toward resonance state, but does not count as the player personally picking
	# a relic card for tutorial completion.
	if source != "opening":
		_analytics_tutorial_step("relic")
	if family != Relic.Family.NONE \
			and not bool(before.get("evolved", false)) \
			and bool(after.get("evolved", false)):
		_analytics_track("evolution_unlocked", {
			"family": _analytics_family_id(family),
			"cycle": analytics_cycle,
			"elapsed_ms": _analytics_elapsed_ms(),
		})

	if feedback:
		# The chosen path's shape shows on the first frame the card closes. Do not make them wait for a
		# third attack or the next cycle just to see a number change.
		match family:
			Relic.Family.STARFALL:
				_arrow_timer = 0.0
				_player.play_starfall_preview(_missile_volley())
			Relic.Family.FULL_MOON:
				_player.play_full_moon_preview()
			Relic.Family.MOON_DANCE:
				_player.play_moon_dance()
		# Use the prepared pop presentation on the real pick path. A full redraw would reduce the moment
		# a card becomes combat power to one small glyph.
		if grant_count == 1:
			_hud.add_relic(relic)
		else:
			_hud.set_relics(_taken)
		_announce_relic_gain(relic, before, after, cycle_reward)
		_play_event_sfx(SFX_CONFIRM, 1.0 + 0.025 * float(mini(final_stack, 6)))
	else:
		_hud.set_relics(_taken)

	if cycle_reward:
		_cycle_reward_pending = false
		_cycle_decision_queued = true
		if not feedback:
			_hud.announce(
				tr("CYCLE_CLEARED") % _completed_cycle,
				Color(1, 0.88, 0.55, 1))

	# Moon Burst: choosing a card bursts moonlight round you. The opening gear is not a choice made
	# in a fight, so it does not burst.
	if feedback and source != "opening" and _skills != null and not _over:
		_skills.on_card_chosen()

	if feedback and source != "opening":
		_journey_keep_place(true)

	# The cycle is settled only after every owed card is taken, so there the next one follows at once.
	# It goes through the shared pause check: a direct `open.call_deferred()` could stack two modals if
	# the pause menu opened first in the same frame. In a fight `_process()` offers it after the gap.
	if _owed > 0 and _cycle_decision_queued:
		_queue_relic_offer()
		return

	# After guardian rewards are cleared, choose whether to cash this run's gains or stake the next
	# cycle. A normal relic pick just continues any queued story.
	if _cycle_decision_queued:
		_try_open_cycle_decision.call_deferred()
	else:
		_flush_night_start.call_deferred()


## Whether this is one of the four moon-wheel growth effects.
func _is_disc_relic(relic: Relic) -> bool:
	return Relic.family_of_relic(relic) == Relic.Family.STARFALL


func _announce_relic_gain(
		relic: Relic,
		before: Dictionary,
		after: Dictionary,
		cycle_reward: bool) -> void:
	var family: Relic.Family = Relic.family_of_relic(relic)
	var display_name: String = tr(relic.display_name)
	var stack: int = int(relic.get_meta("stack", 1))
	if family == Relic.Family.NONE:
		var gained: String = tr("CYCLE_REWARD_DOUBLE") % [
			display_name, stack, _completed_cycle] \
			if cycle_reward else _relic_gained_line(display_name, stack)
		_hud.announce(gained, relic.accent)
		return

	var family_name: String = tr(Relic.family_name_key(family))
	var was_evolved: bool = bool(before.get("evolved", false))
	var is_evolved: bool = bool(after.get("evolved", false))
	var was_resonant: bool = bool(before.get("resonant", false))
	var is_resonant: bool = bool(after.get("resonant", false))
	var message: String
	if not was_evolved and is_evolved:
		message = tr("CYCLE_REWARD_EVOLUTION") % [family_name, _completed_cycle] \
			if cycle_reward else tr("EVOLUTION_UNLOCKED") % family_name
		if family == Relic.Family.STARFALL:
			_arrow_timer = 0.0
	elif is_evolved:
		message = tr("CYCLE_REWARD_DOUBLE") % [
			family_name, int(after["total"]), _completed_cycle] \
			if cycle_reward else tr("EVOLUTION_UPGRADED") % [
				family_name, int(after["total"])]
	elif not was_resonant and is_resonant:
		message = tr("CYCLE_REWARD_RESONANCE") % [family_name, _completed_cycle] \
			if cycle_reward else tr("RESONANCE_UNLOCKED") % family_name
	else:
		message = tr("CYCLE_REWARD_PROGRESS") % [
				family_name, int(after["progress"]), int(after["evolve_at"]),
				_completed_cycle] \
			if cycle_reward else tr("EVOLUTION_PROGRESS_BANNER") % [
				family_name, int(after["progress"]), int(after["evolve_at"])]
	_hud.announce(message, Relic.family_accent(family))


## The first one is not "another".
func _relic_gained_line(display_name: String, stack: int) -> String:
	if stack <= 1:
		return tr("RELIC_GAINED_FIRST") % display_name
	return tr("RELIC_GAINED") % [display_name, stack]


func _refresh_evolution_hud(preferred: Relic.Family = Relic.Family.NONE) -> void:
	if preferred != Relic.Family.NONE \
			and Relic.family_total(_taken, preferred) > 0:
		_focus_family = preferred
	elif _focus_family == Relic.Family.NONE \
			or Relic.family_total(_taken, _focus_family) <= 0:
		_focus_family = _strongest_family()

	if _focus_family == Relic.Family.NONE:
		_hud.set_evolution(Relic.Family.NONE, 0, 0)
		return
	var state: Dictionary = Relic.family_state(_taken, _focus_family)
	_hud.set_evolution(
		_focus_family,
		int(state["progress"]),
		int(state["tier"]),
		int(state["evolve_at"]))


func _strongest_family() -> Relic.Family:
	var best: Relic.Family = Relic.Family.NONE
	var best_distinct: int = 0
	var best_total: int = 0
	for family in [
		Relic.Family.STARFALL,
		Relic.Family.FULL_MOON,
		Relic.Family.MOON_DANCE,
	]:
		var distinct: int = Relic.family_distinct(_taken, family)
		var total: int = Relic.family_total(_taken, family)
		if distinct > best_distinct or (distinct == best_distinct and total > best_total):
			best = family
			best_distinct = distinct
			best_total = total
	return best


## What to expect of this place, said on the way in. Nobody has attacked yet, so it must not
## sound like the line `_raid()` shouts when somebody does.
func _announce_world_rule() -> void:
	if _over:
		return
	match _encounter_kind():
		RoomKind.Encounter.CROSSFIRE:
			_hud.announce(tr("PLACE_FIELD_HINT"), Color(0.72, 0.88, 1.0, 1), 2.5)
		RoomKind.Encounter.CARAVAN:
			_hud.announce(tr("PLACE_CAMP_HINT"), Color(1.0, 0.7, 0.38, 1), 2.5)
		RoomKind.Encounter.SQUALL:
			_hud.announce(tr("PLACE_FROST_HINT"), Color(0.8, 0.9, 1.0, 1), 2.5)
		RoomKind.Encounter.TIDE:
			_hud.announce(tr("PLACE_MARSH_HINT"), Color(0.62, 1.0, 0.78, 1), 2.5)
		RoomKind.Encounter.VIGIL:
			_hud.announce(tr("PLACE_RUINS_HINT"), Color(1.0, 0.92, 0.66, 1), 2.5)
		_:
			_hud.announce(tr("PLACE_FOREST_HINT"), Color(0.7, 1.0, 0.72, 1), 2.5)


## Actually apply one relic. Shared by `_on_relic_picked` and recompute.
func _feed(relic: Relic, restore_health: bool = true) -> void:
	match relic.effect:
		Relic.Effect.ATTACK_RANGE:
			var want: float = _player.attack_range * relic.amount
			_player.attack_range = minf(want, 96.0)
			if want > 96.0:
				# Instead of slashing past the screen edge, turn leftover length into power.
				_damage_mult *= 1.0 + (want - 96.0) / 192.0
		Relic.Effect.ATTACK_SPEED:
			_relic_haste *= relic.amount
			_apply_haste()
		Relic.Effect.ATTACK_DAMAGE:
			_damage_mult *= relic.amount
			_player.attack_damage = _scaled(
				Player.DEFAULT_ATTACK_DAMAGE, _damage_mult * _melee_spec_mult)
		Relic.Effect.ATTACK_ARC:
			# Stops at 360°. Beyond that double-counts the same space and means nothing.
			#
			# Capping at 300° **killed the card at 3 stacks.** The blurb still said
			# "+50%" while nothing actually happened. At 360°, turn leftover into reach so the
			# card stays alive to the end.
			var want: float = _player.attack_arc * relic.amount
			_player.attack_arc = minf(want, 360.0)
			if want > 360.0:
				# Overflow past 360° turns into **damage.**
				#
				# First it went into reach, and the blade sprite grew until a **long gray bar** was drawn
				# on screen. Not a crescent — a plank.
				# Damage is an invisible axis, so it does not break the art.
				_damage_mult *= 1.0 + (want - 360.0) / 540.0
				_player.attack_damage = _scaled(
					Player.DEFAULT_ATTACK_DAMAGE, _damage_mult * _melee_spec_mult)
		Relic.Effect.MOVE_SPEED:
			_player.speed += relic.amount
		Relic.Effect.MAX_HEALTH:
			var before: int = _max_health
			_max_health = mini(
				_max_health + int(relic.amount), MAX_HEALTH_LIMIT)
			_hud.set_max_health(_max_health)
			if restore_health:
				_set_health(_health + _max_health - before)
		Relic.Effect.DASH_COOLDOWN:
			var want: float = _player.dash_cooldown_time * relic.amount
			_player.dash_cooldown_time = maxf(want, 0.45)
			if want < 0.45:
				# Below 0.45s the control becomes dash-mashing. Overflow haste becomes damage.
				_damage_mult *= 0.45 / maxf(want, 0.05)
		Relic.Effect.INVULNERABLE:
			_invulnerable_time += relic.amount
		Relic.Effect.DEW_CHANCE:
			_dew_multiplier *= relic.amount
		Relic.Effect.BEACON_HEAL:
			_beacon_heal += int(relic.amount)
		Relic.Effect.ARROW_COUNT:
			_arrow_count += int(relic.amount)
		Relic.Effect.ARROW_PIERCE:
			_arrow_pierce += int(relic.amount)
		Relic.Effect.ARROW_SPEED:
			_arrow_haste *= relic.amount
		Relic.Effect.ARROW_DAMAGE:
			_arrow_mult *= relic.amount
		Relic.Effect.MOON_RING:
			_grant_ring()
		Relic.Effect.MOON_RIPPLE:
			_grant_ripple()


## Turn a multiplier into integer damage.
##
## Truncating with `int()` makes two ×1.35 stacks go 1 → 1 → 1 and wipe both stacks entirely.
## Round and guarantee at least 1.
func _scaled(base: int, mult: float) -> int:
	return maxi(int(round(float(base) * mult)), 1)


## Damage multiplier moonfire awakening adds to every weapon.
func _moonfire_damage() -> float:
	return MOONFIRE_DAMAGE if _moonfire_on else 1.0


## Recompute stats from held relics from scratch.
##
## **Do not subtract in reverse.** Undoing one relic at a time means divide for multiply and
## subtract for add, but a clamped value (`attack_arc` at 300°) cannot be undone.
## One wrong division and stats stay quietly wrong for the rest of the run.
##
## Reset to defaults and re-apply what remains — that class of mistake becomes impossible.
## Even forty relics finish in under a millisecond — only called on hit.
func _recompute() -> void:
	var keep_health: int = _health
	var hero: Hero = _hero_for_run()
	_player.attack_range = Player.DEFAULT_ATTACK_RANGE
	_player.attack_arc = Player.DEFAULT_ATTACK_ARC
	_player.attack_damage = Player.DEFAULT_ATTACK_DAMAGE
	_player.speed = Player.DEFAULT_SPEED
	_player.dash_cooldown_time = Player.DEFAULT_DASH_COOLDOWN
	_relic_haste = 1.0
	_invulnerable_time = HIT_INVULNERABLE + StoryGifts.hide_seconds()
	_dew_multiplier = 1.0
	_beacon_heal = 0
	_arrow_haste = 1.0
	_arrow_count = 1
	_arrow_pierce = 1
	_arrow_damage = ARROW_BASE_HIT
	_damage_mult = 1.0
	_arrow_mult = 1.0
	_arrow_haste = 1.0
	_melee_base_cd = Player.DEFAULT_ATTACK_COOLDOWN
	_melee_spec_mult = 1.0
	_ranged_base_cd = ARROW_COOLDOWN
	_ranged_spec_mult = 1.0
	_twin_side = 1.0
	_max_health = mini(
		hero.health + int(_grace(Boon.Grace.START_HEALTH)),
		MAX_HEALTH_LIMIT)

	# **Re-lay character and grace first.** Without this line every hit snaps the character back
	# to defaults. See `_base_stats()` above.
	_base_stats()

	# Mounted weapons are nodes. Free and rebuild them.
	if _ring != null and is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null
	if _ripple != null and is_instance_valid(_ripple):
		_ripple.queue_free()
	_ripple = null

	for relic in _taken:
		# Re-applying a max-HP relic with healing would reward losing another relic by filling HP.
		# Recompute only the max; keep current HP.
		_feed(relic, false)
	_health = mini(keep_health, _max_health)
	_hud.set_max_health(_max_health)
	_hud.set_health(_health)
	_settle_rates()
	_refresh_aux_weapons()
	_sync_finisher()          # What the gauge forged circles on
	_refresh_evolution_hud()
	if not Relic.family_resonant(_taken, Relic.Family.FULL_MOON):
		_full_moon_primed = false
	if not Relic.family_resonant(_taken, Relic.Family.STARFALL):
		_starfall_primed = false


## After the first two kills, drop a moonlight core every 3–6 kill-value as ranks rise.
##
## Elites count as 3 and guardians as 10, but the field keeps only one regular core at a time.
## If the next quota is already full when a missed core is picked up or expires, drop the next one
## immediately at the last kill spot so the HUD does not sit full waiting for another kill.
func _gain_missile_progress(
		at: Vector2, was_elite: bool, was_guardian: bool) -> void:
	_missile_last_kill_at = at
	# During store capture, further kills must not change on-screen numbers.
	# See `debug_freeze_capture_progress()`.
	if _capture_progress_frozen:
		return
	# An ejected core is power not yet recovered. Wiping overcharge rewards or later kill progress
	# just because that core occupies the floor would erase the whole growth share when it expires.
	# Treat as complete only when live power and already-earned regular cores are both at max.
	var committed: int = _missile_power + _regular_cores_outstanding
	if committed >= MissileProgression.MAX_POWER:
		_missile_progress = 0
		_refresh_missile_hud()
		return
	_missile_progress += MissileProgression.kill_value(was_elite, was_guardian)
	_try_drop_missile_core(at)
	_refresh_missile_hud()


func _try_drop_missile_core(at: Vector2) -> void:
	if _regular_cores_outstanding > 0:
		return
	var needed: int = MissileProgression.threshold(_missile_threshold_power())
	if _missile_progress < needed:
		return
	var represented: int = _missile_power \
		+ _regular_cores_outstanding + _ejected_cores_outstanding
	if represented >= MissileProgression.MAX_POWER:
		return
	# One call changes one share. Remaining backlog is rejudged when a new core is collected or
	# expires, keeping a single regular core without recursive spawns.
	_missile_progress -= needed
	_regular_cores_outstanding += 1
	_regular_core_progress_escrow = needed
	_spawn_missile_core(at, false)


func _spawn_missile_core(at: Vector2, ejected: bool, out_of: Vector2 = Vector2.INF) -> void:
	var core: Area2D = missile_core_scene.instantiate() as Area2D
	core.ejected = ejected
	core.target = _player
	core.bounds = Room.PLAY
	core.terrain_room = _room
	core.position = _room.nearest_clear(at, 12.0)
	if out_of.is_finite():
		ChestToss.throw(core, out_of)
	core.collected.connect(_on_missile_core_collected)
	core.expired.connect(_on_missile_core_expired)
	_attach_missile_core.call_deferred(core)


## Clear logical state together before the result panel removes floor cores.
##
## Regular cores are growth already earned by kills, so restore their required progress and place
## them again after continue. Hit-ejected cores lost their recover chance — leave power lowered and
## only clear the counter. Otherwise outstanding stays with no sprite and permanently blocks the next core.
func _prepare_missile_cores_for_result() -> void:
	if _regular_cores_outstanding > 0:
		_missile_progress += _regular_core_progress_escrow
	_regular_cores_outstanding = 0
	_regular_core_progress_escrow = 0
	_ejected_cores_outstanding = 0
	_refresh_missile_hud()


## Hit signals arrive while scanning physics queries, so defer Area2D attach to the next idle.
func _attach_missile_core(core: Area2D) -> void:
	if _over or (OS.is_debug_build() and _debug_hero_direction_capture_active):
		core.queue_free()
		return
	add_child(core)
	if _transitioning and core.has_method("set_transition_paused"):
		core.set_transition_paused(true)


## On hit, eject one visible missile-power rank — not a relic.
func _eject_missile_power() -> void:
	if _missile_power <= 0:
		return
	var before: int = _missile_power
	_missile_power -= 1
	_ejected_cores_outstanding += 1
	_refresh_missile_hud()
	_hud.announce(tr("MISSILE_DROPPED") % [before, _missile_power],
		Color(1.0, 0.58, 0.42, 1))
	_spawn_missile_core(_player.global_position, true)


## Mount one orbiting orb. If one already exists, attach another.
##
## Parent under the player so it **follows.** Syncing position every frame lags one frame and
## looks like it is being dragged behind.
func _grant_ring() -> void:
	if _ring == null or not is_instance_valid(_ring):
		_mount_ring(1)
		_ring.forged = _finisher.pieces()
	else:
		_ring.count += 1


func _mount_ring(many: int) -> void:
	_ring = MoonRing.new()
	_ring.count = many
	_ring.damage = AUX_BASE_HIT
	_ring.set_candidates(_spirits)
	_ring.position = Vector2.ZERO
	_ring.away = _storm_blows()
	_ring.bumped.connect(_on_piece_bumped)
	_player.add_child(_ring)


## Mount a spreading ripple. If one exists, make it wider and more frequent.
func _grant_ripple() -> void:
	if _ripple == null or not is_instance_valid(_ripple):
		_ripple = ripple_scene.instantiate() as MoonRipple
		_ripple.set_candidates(_spirits)
		_ripple.tone = _hero_for_run().projectile_primary
		_player.add_child(_ripple)
		return
	_ripple.rank += 1


## What the skill cards grant, from the held list. Builds the skills node the first time one is held.
func _refresh_skills() -> void:
	var wanted: bool = false
	for item in _taken:
		if item is Relic and (item as Relic).effect >= Relic.Effect.LANTERN_FAMILIAR:
			wanted = true
			break
	if _skills == null:
		if not wanted:
			return
		_skills = PlayerSkills.new()
		_skills.host = self
		add_child(_skills)
	_skills.configure(_taken)


# --- What the skills ask of the arena -----------------------------------------------

func skill_player() -> Node2D:
	return _player


## The spirits a skill may hurt.
func skill_targets() -> Array:
	_prune_spirits()
	return _spirits


## Damage a skill deals for a base multiplier: the same growth every other weapon shares.
func skill_damage(multiplier: float) -> int:
	return _scaled(AUX_BASE_HIT, multiplier * _damage_mult * _frailty() * _moonfire_damage())


func skill_flash(_tint: Color) -> void:
	_shake(1.6)


## Second Light: a hit that would be the last leaves you standing, once a cycle.
func _stand_again() -> bool:
	var hearts: int = _skills.revive() if _skills != null else 0
	if hearts <= 0:
		return _geumeum_stands_in()
	_set_health(mini(hearts, _max_health))
	_invulnerable = maxf(_invulnerable, _skills.invulnerable_after_revive())
	_hud.announce(tr("SKILL_SECOND_LIGHT"), Color(1.0, 0.86, 0.5, 1.0), 2.2)
	_shake(4.0)
	return true


## The ninth act's gift: once a run Geumeum takes the blow that would have ended it.
func _geumeum_stands_in() -> bool:
	if _geumeum_spent or not Journey.armed or not StoryGifts.has(StoryGifts.GEUMEUM_ACT):
		return false
	_geumeum_spent = true
	_set_health(1)
	_invulnerable = maxf(_invulnerable, GEUMEUM_SECONDS)
	_hud.announce(tr("GEUMEUM_HELP"), StoryNights.speaker_color("geumeum"), 2.2)
	_shake(4.0)
	return true


## The two node-mounted weapons also follow awakening start/end immediately.
func _refresh_aux_weapons() -> void:
	_refresh_skills()
	var dance: bool = Relic.family_evolved(_taken, Relic.Family.MOON_DANCE)
	# Raise more than the damage number — stack slash afterimages one layer at a time.
	_player.slash_rank = Relic.family_total(_taken, Relic.Family.FULL_MOON)
	# Apply hero damage, low-HP frailty, and awakening to every weapon by the same rule.
	# If only ranged and side weapons dodge the crisis penalty, a safe build is always the answer.
	var common: float = _damage_mult * _frailty() * _moonfire_damage()
	if _ring != null and is_instance_valid(_ring):
		_ring.evolved = dance
		var overflow: int = _ring.overflow_count()
		_ring.damage = _scaled(AUX_BASE_HIT,
			pow(1.24, float(maxi(_ring.count - 1, 0)))
			* (FORGED_SHARE if _ring.count == 0 else 1.0)
			* (1.0 + 0.16 * float(overflow))
			* (1.22 if dance else 1.0)
			* common)
	if _ripple != null and is_instance_valid(_ripple):
		_ripple.evolved = dance
		_ripple.damage = _scaled(AUX_BASE_HIT,
			pow(1.26, float(_ripple.rank - 1))
			* (1.22 if dance else 1.0)
			* common)


func _on_missile_core_collected(was_ejected: bool) -> void:
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		return
	if was_ejected:
		_invalidate_debug_missile_capture()
		_ejected_cores_outstanding = maxi(_ejected_cores_outstanding - 1, 0)
	else:
		_regular_cores_outstanding = maxi(_regular_cores_outstanding - 1, 0)
		_regular_core_progress_escrow = 0
		_first_missile_core_collected = true
		_analytics_tutorial_step("core")
	if _over:
		return

	if was_ejected:
		# An ejected core returns as 70% of the next-rank progress, not the power itself.
		# Returning a full rank meant picking the core back up restored everything in a second after a hit,
		# so taking damage had no weight. The lost rank must be fought for again.
		var represented: int = _missile_power \
			+ _regular_cores_outstanding + _ejected_cores_outstanding
		if represented < MissileProgression.MAX_POWER:
			var recovered: int = MissileProgression.eject_recovery_progress(
				_missile_power)
			_missile_progress += recovered
			_try_drop_missile_core(_missile_last_kill_at)
			_hud.announce(tr("MISSILE_RESTORED") % recovered,
				Color(0.62, 0.92, 1.0, 1))
		_refresh_missile_hud()
		_pickup_sfx.pitch_scale = 1.0 + 0.04 * float(_missile_power)
		_pickup_sfx.play()
		return

	_missile_power = mini(_missile_power + 1, MissileProgression.MAX_POWER)
	if _missile_power >= MissileProgression.MAX_POWER:
		_missile_progress = 0
	_try_drop_missile_core(_missile_last_kill_at)
	_refresh_missile_hud()
	_arrow_timer = 0.0
	_player.play_starfall_preview(_missile_volley())
	if _missile_power >= MissileProgression.MAX_POWER:
		_hud.announce(tr("MISSILE_COMPLETE") % [
			_missile_power, MissileProgression.MAX_POWER],
			Color(1.0, 0.84, 0.42, 1))
	elif _missile_power == MissileProgression.HOMING_AT:
		_hud.announce(tr("MISSILE_HOMING") % [
			_missile_power, MissileProgression.MAX_POWER],
			Color(0.72, 0.7, 1.0, 1))
	else:
		_hud.announce(tr("MISSILE_POWER_UP") % [
			_missile_power, MissileProgression.MAX_POWER],
			Color(0.58, 0.88, 1.0, 1))
	_pickup_sfx.pitch_scale = 1.0 + 0.04 * float(_missile_power)
	_pickup_sfx.play()
	_play_reward_sfx(SFX_CORE, 1.0 + 0.04 * float(_missile_power))


func _on_missile_core_expired(was_ejected: bool) -> void:
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		return
	if was_ejected:
		_invalidate_debug_missile_capture()
		_ejected_cores_outstanding = maxi(_ejected_cores_outstanding - 1, 0)
	else:
		_regular_cores_outstanding = maxi(_regular_cores_outstanding - 1, 0)
		_regular_core_progress_escrow = 0
	if _over:
		return
	_try_drop_missile_core(_missile_last_kill_at)
	_refresh_missile_hud()
	if was_ejected:
		_hud.announce(tr("MISSILE_LOST") % _missile_power,
			Color(1.0, 0.48, 0.4, 1))


## A spirit scattered. Score and kill count are tallied here.
##
## A spirit only reports its own death.
func _on_spirit_perished(kind: SpiritKind, at: Vector2, was_elite: bool) -> void:
	# Meteors already in flight can still kill after the run ends. If that kill levels up,
	# **a relic card opens over the result/ladder panel** and even pauses the tree.
	if _over or (OS.is_debug_build() and _debug_hero_direction_capture_active):
		return
	_kills += 1
	# A guardian's value is already multiplied by its cycle where it is spawned.
	_kill_score += kind.score_value if kind.behavior == SpiritKind.Behavior.GUARDIAN \
		else roundi(float(kind.score_value) * Expedition.kill_scale(_cycle))
	_queue_combat_hud()
	_drop_moon_ember(at, was_elite)
	_maybe_drop_dew(at, was_elite)
	# Even when a guardian kill overlaps a level threshold, a normal card must not open first.
	# `_on_relic_picked()` continues owed picks after the guardian loot is chosen.
	var was_guardian: bool = _guardian != null \
		and is_instance_valid(_guardian) and kind == _guardian.kind
	if was_guardian:
		_analytics_guardians += 1
		var guardian_path: String = str(_guardian.get_meta(
			GUARDIAN_KIND_SOURCE_PATH_META, "res://resources/guardian.tres"))
		_analytics_track("guardian_defeated", {
			"guardian": _analytics_resource_id(guardian_path),
			"terrain": _analytics_terrain_id(),
			"cycle": _cycle,
			"duration_ms": maxi(
				_analytics_elapsed_ms() - _analytics_guardian_started_ms, 0),
			"elapsed_ms": _analytics_elapsed_ms(),
		})
	_gain_missile_progress(at, was_elite, was_guardian)
	_gain_progress(not was_guardian)
	_heat_up()
	_charge_finisher(Finisher.ELITE if was_elite else Finisher.KILL)
	_play_kill_sfx(was_elite or was_guardian)
	if was_guardian:
		# The fall is a moment of its own, and nothing left on the floor may spoil it.
		_invulnerable = maxf(_invulnerable, GUARDIAN_FALL_SECONDS + 1.0)
		if _effects_full():
			_hit_stop.fall(0.14, 0.6, 0.35)
		_shake(6.0)
		_play_world_sfx(SFX_DOWN)
		Haptics.play(Haptics.FALL, 1.0)
		return
	if was_elite:
		_hold(0.07)
		_shake(3.4)
		Haptics.play(Haptics.THUMP, 0.8)
		return
	if Impact.current == Impact.Weight.HEAVY:
		Haptics.play(Haptics.TAP, 0.4)
	# Pricier heroes get a heavier kill recoil. **Presentation only** —
	# damage, fire rate, and pierce stay sidegrade-equal; only the weight in the hand
	# follows the tier.
	_shake(0.9 + 0.5 * float(_combo_tier) + 0.16 * float(_hero_vfx_tier()))


## Moonfire one ember is worth, with the zone's omen applied.
func _ember_value(was_elite: bool) -> float:
	return (ELITE_EMBER_CHARGE if was_elite else EMBER_CHARGE) * float(_omen_effects["ember"])


## Leave a moon ember at the kill spot.
##
## Level progress still rises immediately as before. Embers are not XP stolen from that progress;
## they are separate loot for a short power burst, so missing them does not block growth.
func _drop_moon_ember(at: Vector2, was_elite: bool, out_of: Vector2 = Vector2.INF) -> void:
	var charge: float = _ember_value(was_elite)
	if get_tree().get_node_count_in_group("moon_embers") + _pending_embers >= EMBER_LIMIT:
		_gain_moonfire(charge)
		return

	_pending_embers += 1
	_ember_positions.append(at)
	_ember_elites.append(was_elite)
	_ember_sources.append(out_of)


## Build chain-kill loot across several render frames. Count, charge, and position stay the same;
## only spawn timing slips by a few frames at most.
func _flush_ember_drops() -> void:
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		_ember_positions.clear()
		_ember_elites.clear()
		_ember_sources.clear()
		_pending_embers = 0
		return
	if _ember_positions.is_empty():
		return
	if _over:
		_ember_positions.clear()
		_ember_elites.clear()
		_ember_sources.clear()
		_pending_embers = 0
		return
	var many: int = mini(_ember_positions.size(), 4)
	for i in many:
		var at: Vector2 = _ember_positions.pop_front()
		var was_elite: bool = _ember_elites.pop_front()
		var out_of: Vector2 = _ember_sources.pop_front()
		_pending_embers = maxi(_pending_embers - 1, 0)
		if _feed_ember(at, _ember_value(was_elite)):
			continue
		var ember: Node2D = ember_scene.instantiate() as Node2D
		ember.charge = _ember_value(was_elite)
		ember.elite = was_elite
		ember.target = _player
		ember.position = at
		ember.collected.connect(_on_ember_collected)
		if out_of.is_finite():
			ChestToss.throw(ember, out_of, randf() * 0.16)
		add_child(ember)


## Give what a kill left to the nearest ember, if the ground is full of them. True when one took it.
func _feed_ember(at: Vector2, worth: float) -> bool:
	var lying: Array[Node] = get_tree().get_nodes_in_group("moon_embers")
	if lying.size() < EMBER_CROWD:
		return false
	var near: MoonEmber = null
	var near_sq: float = EMBER_NEIGHBOUR * EMBER_NEIGHBOUR
	for node in lying:
		var apart: float = (node as Node2D).global_position.distance_squared_to(at)
		if node is MoonEmber and apart < near_sq:
			near_sq = apart
			near = node as MoonEmber
	return near != null and near.feed(worth, _ember_value(true))


func _on_ember_collected(charge: float, at: Vector2) -> void:
	if _over or (OS.is_debug_build() and _debug_hero_direction_capture_active):
		return
	_gain_moonfire(charge)
	if not _capture_progress_frozen:
		var gold: bool = charge >= _ember_value(true)
		_hud.take_ember(get_viewport().get_canvas_transform() * at, gold)
		_sparks.contact(at, Vector2.UP, Color(1.0, 0.82, 0.42) if gold else Color(0.5, 0.86, 1.0),
			Impact.Weight.SOLID)
	_pickup_sfx.pitch_scale = 1.16 if charge > EMBER_CHARGE else 0.96 \
		+ 0.025 * float(int(_moonfire_charge) % 5)
	_pickup_sfx.play()


## Fire a moon arrow. It aims the nearest spirit on its own.
##
## Second weapon on its own clock from slash. Slash needs contact; the arrow reaches far —
## **overlapping ranges create "where should I stand."**
func _fire_arrows(delta: float) -> void:
	_arrow_timer -= delta
	if _arrow_timer > 0.0:
		return

	var target: Node2D = _nearest_in(_ranged_range)
	if target == null:
		target = _guardian_in_sight()
	if target == null:
		return                                   # Save the shot if nobody is in range
	var carry: float = maxf(_ranged_range,
		_player.global_position.distance_to(target.global_position))

	_arrow_timer = _arrow_cooldown

	if _starfall_evolved() or _starfall_primed:
		_starfall_primed = false
		_fire_missiles(target)
		return

	# Gun heroes aim from the hand and fire from the muzzle, so cast, flash
	# and shot read as one motion; melee heroes keep the small candle backup.
	# The second pass re-aims through the side hand on vertical aims, or the
	# muzzle would sit 10px off the aim line and fly parallel past its mark.
	# A shot flies at a height of its own and its way on the floor starts under the gun's mouth.
	var mark: Vector2 = Impact.body_centre(target) - Vector2(0.0, Flight.HEIGHT)
	var base: Vector2 = (mark - _player.shot_anchor()).normalized()
	base = (mark - _player.hand_for_aim(base)).normalized()
	var profile: Hero.AttackProfile = _hero_for_run().attack_profile

	# The first shot always goes to the target's exact center.
	#
	# Two early shots split ±27° and **both missed.** At max range they were 109px apart while the
	# combined hit radius is only 11px, so the first multi-shot upgrade was a downgrade.
	# Pin the center shot and fan extras left/right in turn. An even volley's leftover shot flips
	# sides each fire so it does not bias one way.
	var invest: int = _arrow_invest()
	var volley: int = _missile_volley()
	var total_damage: int = MissileProgression.damage_budget(
		_arrow_damage, _missile_power, maxi(_arrow_count - 1, 0))
	var primary: bool = HeroWeapons.primary_side(profile) == HeroWeapons.Side.RANGED
	var stepped: bool = primary and _moonstep_primed
	if stepped:
		_moonstep_primed = false
		total_damage = _scaled(total_damage, MOONSTEP_BOOST)
	# The shotgun spreads its budget evenly: every pellet matters up close, and no
	# single center shot carries the volley. Every other hero keeps the center-heavy
	# split so a core can never reverse-power single-target damage.
	var lane_damages: PackedInt32Array = MissileProgression.lane_damages(
		total_damage, volley) \
		if profile == Hero.AttackProfile.KEEPER \
		else MissileProgression.straight_lane_damages(total_damage, volley)
	_player.play_moonlight_cast(base, volley)
	_play_weapon_sfx(profile, HeroWeapons.primary_side(profile) == HeroWeapons.Side.MELEE)
	if profile == Hero.AttackProfile.KNIGHT:
		_player.recoil(base)
		_shake(1.6, -base)
	var extra: int = maxi(volley - 1, 0)
	var rings: int = maxi(int(ceil(float(extra) * 0.5)), 1)
	var first_side: float = _arrow_fan_side
	_arrow_fan_side *= -1.0
	for i in volley:
		var angle: float = 0.0
		if i > 0:
			var lane: int = i
			var ring: int = (lane + 1) / 2
			var side: float = first_side if lane % 2 == 1 else -first_side
			angle = deg_to_rad(_ranged_fan) * float(ring) / float(rings) * side
		var arrow: Node2D = arrow_scene.instantiate()
		arrow.pierce = _arrow_pierce
		arrow.damage = lane_damages[i]
		# One bullet is a blow; one of a spray, or the backup weapon's spark, is a tick.
		arrow.weight = Impact.Weight.HEAVY if stepped or _ranged_blast > 0.0 \
			else Impact.Weight.SOLID if primary and volley <= 2 \
			else Impact.Weight.LIGHT
		arrow.speed = _ranged_speed
		arrow.flight_time = carry / maxf(_ranged_speed, 1.0) + 0.12
		arrow.blast_radius = _ranged_blast
		arrow.upgrade_rank = _missile_power + invest
		arrow.awakened = _moonfire_on
		_configure_hero_projectile(arrow, i, volley)
		arrow.set_candidates(_spirits, get_instance_id())
		add_child(arrow)
		var lane_dir: Vector2 = base.rotated(angle)
		arrow.global_position = _player.muzzle_origin(lane_dir) + Vector2(0.0, Flight.HEIGHT)
		arrow.launch(lane_dir)
		arrow.reach_back = _player.global_position.distance_to(arrow.global_position) * 0.7
		arrow.reset_physics_interpolation()


## How much is invested in the meteor-shower card. Drives volley look and card evolution.
func _arrow_invest() -> int:
	return Relic.family_total(_taken, Relic.Family.STARFALL)


func _missile_volley() -> int:
	# A hero's base lanes never shrink under core growth; cores only widen past them.
	return maxi(_ranged_lanes, MissileProgression.volley_for_power(_missile_power))


func _missile_threshold_power() -> int:
	if not _first_missile_core_collected and _missile_power <= 0:
		return 0
	# A rank briefly lost to a hit can be recovered, so do not lower the next-kill requirement either.
	return clampi(
		_missile_power + _ejected_cores_outstanding,
		0,
		MissileProgression.MAX_POWER - 1)


func _refresh_missile_hud() -> void:
	var needed: int = MissileProgression.threshold(_missile_threshold_power())
	_hud.set_missile_power(
		_missile_power,
		MissileProgression.MAX_POWER,
		mini(_missile_progress, needed),
		needed,
		_regular_cores_outstanding + _ejected_cores_outstanding > 0)


## If several ranks ejected at once, the map shows the core that will vanish first.
func _tick_missile_recovery_hud() -> void:
	var urgent: Node2D = null
	var seconds_left: float = INF
	for candidate in get_tree().get_nodes_in_group("missile_cores"):
		if not is_instance_valid(candidate) or not bool(candidate.get("ejected")) \
				or not candidate.has_method("remaining_seconds"):
			continue
		var remaining: float = float(candidate.call("remaining_seconds"))
		if remaining < seconds_left:
			seconds_left = remaining
			urgent = candidate as Node2D
	_dropped_core = urgent
	if urgent == null:
		_hud.clear_missile_recovery()
		return
	_hud.set_missile_recovery(seconds_left)


func _starfall_evolved() -> bool:
	# A build that finished all four meteor effects keeps homing regardless of awakening —
	# the peak reward for a late build that recovered six cards of investment.
	if Relic.family_evolved(_taken, Relic.Family.STARFALL):
		return true
	# Always-on homing needed neither aim nor positioning and drew "too broken" feedback.
	# Normally fire a straight fan that widens with power (like a shmup trail), and only during
	# moonfire awakening does full-volley homing unlock briefly — the short reward feel of an
	# invuln pickup. Shot count and damage curves stay the same in both modes.
	return _moonfire_on and MissileProgression.is_homing(_missile_power)


## Fire one meteor volley.
##
## Unlike arrows, **targets are split.** Eight shots on one body waste the rest and leave one
## stacked blast on screen. Round-robin nearest-first makes missiles scatter, then each
## curves in.
func _fire_missiles(first: Node2D) -> void:
	var invest: int = _arrow_invest()
	var volley: int = _missile_volley()
	# Sized by the same volley that fires below, so no lane falls back to cloning.
	var lane_damages: PackedInt32Array = MissileProgression.guided_lane_damages(
		_arrow_damage, _missile_power, maxi(_arrow_count - 1, 0), _ranged_lanes)
	# A moonstep's answer rides on homing shots as on straight ones.
	var stepped: bool = _moonstep_primed and HeroWeapons.primary_side(
		_hero_for_run().attack_profile) == HeroWeapons.Side.RANGED
	if stepped:
		_moonstep_primed = false
		for lane in lane_damages.size():
			lane_damages[lane] = _scaled(lane_damages[lane], MOONSTEP_BOOST)
	var marks: Array[Node2D] = _nearest_many(_ranged_range * 1.3, volley)
	if marks.is_empty():
		marks.append(first)

	var mark: Vector2 = Impact.body_centre(first) - Vector2(0.0, Flight.HEIGHT)
	var cast_direction: Vector2 = (mark - _player.shot_anchor()).normalized()
	cast_direction = (mark - _player.hand_for_aim(cast_direction)).normalized()
	_player.play_moonlight_cast(cast_direction, volley)
	_play_weapon_sfx(
		_hero_for_run().attack_profile,
		HeroWeapons.primary_side(_hero_for_run().attack_profile) == HeroWeapons.Side.MELEE)
	_shake(0.6 + 0.14 * float(_hero_vfx_tier()))
	var missile: Node2D = missile_scene.instantiate()
	missile.damage = lane_damages[0]
	missile.pierce = _arrow_pierce
	missile.upgrade_rank = _missile_power + invest
	missile.awakened = _moonfire_on
	missile.weight = Impact.Weight.HEAVY if stepped else Impact.Weight.LIGHT
	_configure_hero_projectile(missile)
	# Every live volley shares one computation of spirit positions for this physics tick.
	missile.set_candidates(_spirits, get_instance_id())
	add_child(missile)
	missile.global_position = _player.muzzle_origin(cast_direction) + Vector2(0.0, Flight.HEIGHT)
	missile.launch_volley(marks, volley, lane_damages)
	missile.reset_physics_interpolation()


## A hero's combat grammar reaches only projectile path, color, and hit VFX. Damage, pierce, and
## volley count were already set by the growth curve above — do not multiply again by profile or
## price tier. That boundary stops a paid hero from hitting harder at the same core rank.
func _configure_hero_projectile(
		projectile: Node,
		lane_index: int = 0,
		lane_total: int = 1,
	) -> void:
	if projectile == null or not projectile.has_method("configure_profile"):
		return
	var hero: Hero = _hero_for_run()
	projectile.call(
		"configure_profile",
		hero.attack_profile,
		hero.projectile_primary,
		hero.projectile_secondary,
		hero.vfx_tier,
		lane_index,
		lane_total)


## Up to `want` spirits in range, nearest first.
func _nearest_many(reach: float, want: int) -> Array[Node2D]:
	var found: Array[Node2D] = []
	var reach_sq: float = reach * reach
	for spirit in _spirits:
		if not is_instance_valid(spirit) or not Impact.can_hurt(spirit):
			continue
		if _player.global_position.distance_squared_to(spirit.global_position) <= reach_sq:
			found.append(spirit)
	found.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return _player.global_position.distance_squared_to(a.global_position) \
			< _player.global_position.distance_squared_to(b.global_position))
	if found.size() > want:
		found.resize(want)
	return found


## Nearest spirit inside this distance.
func _nearest_in(reach: float) -> Node2D:
	var best: Node2D = null
	var best_far: float = reach
	var shielded: Node2D = null
	for spirit in _spirits:
		if not is_instance_valid(spirit) or not spirit.is_attackable():
			continue
		var far: float = Impact.apart(spirit, _player.global_position)
		if far > best_far:
			continue
		# A blow on a shield is wasted, but only while there is nothing better to strike.
		if not Impact.can_hurt(spirit):
			shielded = spirit
			continue
		best = spirit
		best_far = far
	return best if best != null else shielded


## The guardian, if it stands where the hero can see it.
func _guardian_in_sight() -> Node2D:
	if _guardian == null or not is_instance_valid(_guardian) or not _guardian.is_attackable() \
			or Impact.apart(_guardian, _player.global_position) > GUARDIAN_SIGHT:
		return null
	return _guardian


## Shake the screen briefly.
##
## **A hit must leave something on screen or it has no feel.** Spirits only vanishing is no different
## from a number going up. Harder shakes as heat rises make a pack push loud.
##
## Camera `offset` shakes only the world canvas and leaves a separate `CanvasLayer` HUD alone.
## Moving only the room node shakes the picture while structure coords used by player/spirits stay
## put, creating a few-pixel invisible wall — shake the whole world with the same screen transform.
## This run's hero presentation tier (0–5). Same order as price.
##
## **Screen shake and flash only.** If this value leaks into damage, fire rate, pierce, or other
## numbers, the sidegrade contract breaks and it becomes pay-to-win.
func _hero_vfx_tier() -> int:
	var hero: Hero = _hero_for_run()
	return 0 if hero == null else clampi(hero.vfx_tier, 0, 5)


##
## `push` is the way the blow went: the picture jumps that way and rings back, so a hit has a
## side. Four pixels at most, six for a guardian's fall, and always home again.
func _shake(strength: float, push: Vector2 = Vector2.ZERO) -> void:
	if _camera == null or not is_instance_valid(_camera) or not CombatFeel.effects:
		return
	var power: float = minf(strength, 4.0 if strength < 6.0 else 6.0)
	# The strongest one going owns the direction; a lesser one only keeps it alive.
	if power < _shake_power * (_shake_left / _shake_span):
		return
	_shake_power = power
	_shake_push = push.normalized()
	_shake_span = 0.165 if power <= 4.0 else 0.4
	_shake_left = _shake_span
	_shake_clock = 0.0


func _tick_shake(delta: float) -> void:
	if _camera == null or not is_instance_valid(_camera):
		_shake_power = 0.0
		_shake_left = 0.0
		return
	if _shake_left <= 0.0:
		if _camera.offset != Vector2.ZERO:
			_camera.offset = Vector2.ZERO
		return
	# The picture goes on ringing while the fight itself is held still.
	var real: float = delta
	if _hit_stop.is_holding():
		real = minf(delta / maxf(HitStop.STOP_SCALE, 0.001), 1.0 / 60.0)
	_shake_left = maxf(_shake_left - real, 0.0)
	_shake_clock += real
	if _shake_left <= 0.0:
		_stop_shake()
		return
	var fade: float = _shake_left / _shake_span
	var swing: float = _shake_power * fade
	var offset: Vector2
	if _shake_push == Vector2.ZERO:
		offset = Vector2(cos(_shake_clock * 83.0), sin(_shake_clock * 71.0 + 0.9)) * swing
	else:
		offset = _shake_push * cos(_shake_clock * 62.0) * swing \
			+ _shake_push.orthogonal() * sin(_shake_clock * 91.0) * swing * 0.3
	_camera.offset = offset.limit_length(_shake_power)


func _stop_shake() -> void:
	_shake_power = 0.0
	_shake_left = 0.0
	_shake_push = Vector2.ZERO
	if _camera != null and is_instance_valid(_camera):
		_camera.offset = Vector2.ZERO


## Stops and slow breaths are for those who want them, and never for a store capture, which
## needs the clock it asked for.
func _effects_full() -> bool:
	return CombatFeel.effects and not _capture_progress_frozen


func _hold(seconds: float) -> void:
	# Never while a card or the pause panel is up: the clock is given back by `_process()`,
	# which does not run then, and the panel would open in slow motion.
	if _effects_full() and not _over and not _transitioning and not get_tree().paused:
		_hit_stop.hold(seconds)


## Put every borrowed clock back and wipe the floor of thrown bodies: result, travel.
func _end_moment() -> void:
	if _storm_blows():
		_storm.queue_free()
	_hit_stop.release()
	HostilePace.value = 1.0
	_slow_left = 0.0
	_moonstep_primed = false
	_waves.clear()
	_defeats.clear()
	_numbers.clear()
	_sparks.clear()


func _tick_moment(delta: float) -> void:
	# Here and not from the kill itself: the same kill may open a card, and the burst waits
	# until the fight goes on.
	if _combo >= _next_nova():
		_burst_nova()
	if _slow_left > 0.0:
		_slow_left = maxf(_slow_left - delta, 0.0)
		# Speed comes back over the last fifth of a second.
		HostilePace.value = lerpf(1.0, MOONSTEP_PACE, clampf(_slow_left / 0.2, 0.0, 1.0))
	if _fall_left > 0.0:
		_fall_left -= delta
		if _fall_left <= 0.0:
			_darken_beacons()
			_try_open_cycle_reward()
			_change_cycle_world.call_deferred()


## The blade's path, over the fan the hit is judged by. A ring weapon has its own.
func _show_cut(
		direction: Vector2, half_arc: float, reach: float, heavy: bool, primary: bool) -> void:
	var hero: Hero = _hero_for_run()
	if hero.attack_profile == Hero.AttackProfile.ECLIPSE and not heavy:
		return
	_cut_side *= -1.0
	_sparks.cut(_player, direction.angle(), minf(half_arc, PI * 0.98), reach,
		hero.projectile_primary if primary else hero.projectile_secondary,
		minf(0.24 if primary else 0.18, _player.attack_cooldown_time * 0.95),
		_cut_side, heavy)


var _cut_side: float = 1.0


## Dashing through an attack that was landing: the night slows round you, the dash comes back
## sooner and the next blow is a heavy one.
func _moonstep(from: Vector2) -> void:
	_moonstep_spent = true
	_moonstep_primed = true
	_moonsteps += 1
	var wait: float = _player.refund_dash(MOONSTEP_REFUND, MOONSTEP_GRACE + MOONSTEP_REST)
	_invulnerable = maxf(_invulnerable, minf(MOONSTEP_GRACE, wait - MOONSTEP_REST))
	_slow_left = MOONSTEP_SLOW_SECONDS
	HostilePace.value = MOONSTEP_PACE
	var at: Vector2 = _player.global_position
	if _bullets != null and is_instance_valid(_bullets):
		_send_back(_bullets.take_near(at, Weave.STEP_RADIUS, Weave.MOST_SHOTS))
	_sparks.ring(at, 74.0, MOON_MINT, 0.5, 5.0)
	_sparks.contact(from - Vector2(0.0, Flight.HEIGHT), at - from, MOON_MINT, Impact.Weight.HEAVY)
	_numbers.shout(tr("MOONSTEP"), at, MOON_MINT, _player)
	_play_hero_sfx(SFX_MOONSTEP)
	Haptics.play(Haptics.THUMP, 0.7)
	_teach("moonstep")


## A bullet has brushed past. The hands quicken, the ring fills, and a full ring answers.
func _on_graze(at: Vector2, missile: bool) -> void:
	if _over or _transitioning or _invulnerable > 0.0:
		return
	var full: bool = _weave.graze(Weave.MISSILE_WORTH if missile else 1.0)
	_charge_finisher(Finisher.GRAZE)
	_settle_rates()
	var seen: Vector2 = Vector2(0.0, -Flight.HEIGHT)
	_sparks.contact(at + seen, at - _player.global_position, Color(1.0, 0.9, 0.55), Impact.Weight.LIGHT)
	if _graze_sfx_left <= 0.0:
		_graze_sfx_left = 0.05
		# Every near miss a step higher, until the ring is full.
		_play_world_sfx(SFX_GRAZE, 7.0, 0.75 + 0.5 * _weave.filled)
	if full:
		_moonlit_return()
	else:
		_teach("graze")


func _tick_weave(delta: float) -> void:
	_graze_sfx_left = maxf(_graze_sfx_left - delta, 0.0)
	if _weave.tick(delta):
		_settle_rates()
	_player.weave_filled = _weave.filled
	_player.weave_heat = float(_weave.heat) / float(Weave.MOST_HEAT)
	_shoot_down_missiles()


## Fighting forges another piece of what circles the hero.
func _charge_finisher(worth: float) -> void:
	if _over or _capture_progress_frozen or _storm_blows() \
			or (OS.is_debug_build() and _debug_hero_direction_capture_active):
		return
	var ready_before: bool = _finisher.is_ready()
	if _finisher.gain(worth, _cycle):
		_play_world_sfx(SFX_CORE, 11.0, 0.9 + 0.06 * float(_finisher.pieces()))
	_sync_finisher()
	_say_when_ready(ready_before)


func _say_when_ready(ready_before: bool) -> void:
	if _finisher.is_ready() and not ready_before:
		_numbers.shout(tr("FINISHER_READY"), _player.global_position, Color(1.0, 0.84, 0.36), _player)
		_play_reward_sfx(SFX_READY)
		_teach("unleash", Callable(), _on_finisher_pressed)


func _sync_finisher() -> void:
	var pieces: int = _finisher.pieces()
	if pieces > 0 and (_ring == null or not is_instance_valid(_ring)):
		_mount_ring(0)
	if _ring != null and is_instance_valid(_ring) and _ring.forged != pieces:
		_ring.forged = pieces
		_refresh_aux_weapons()
	_hud.set_finisher(pieces, _finisher.part())
	_finisher_button.show_gauge(pieces, _finisher.part())


## Where the hero stands in the picture, from the feet to the top of the head.
func _hero_seen() -> Rect2:
	var feet: Vector2 = get_viewport().get_canvas_transform() * _player.global_position
	return Rect2(feet + Vector2(-20.0, -60.0), Vector2(40.0, 66.0))


## Somebody ran into a saved piece: it is used up, they fall or fly, and so does whoever stands by.
func _on_piece_bumped(body: Node2D, at: Vector2) -> void:
	_finisher.use_one()
	_sync_finisher()
	var centre: Vector2 = Impact.body_centre(body)
	var damage: int = skill_damage(BUMP_DAMAGE)
	for spirit in _spirits.duplicate():
		if is_instance_valid(spirit) and spirit.is_attackable() and (spirit == body or
				Impact.body_centre(spirit).distance_to(centre) <= BUMP_REACH + Impact.body_radius(spirit)):
			Impact.strike(spirit, damage, _player.global_position, Impact.Weight.HEAVY)
	_sparks.ring(centre, BUMP_REACH + 8.0, _hero_for_run().projectile_primary, 0.26, 5.0)
	_sparks.contact(at, _player.global_position.direction_to(centre), _hero_for_run().projectile_primary, Impact.Weight.HEAVY)
	_shake(1.4)
	_play_world_sfx(SFX_CUT, 3.0, randf_range(0.86, 1.0))


func _storm_blows() -> bool:
	return _storm != null and is_instance_valid(_storm) and not _storm.is_queued_for_deletion()


func _tick_finisher(delta: float) -> void:
	if _ring != null and is_instance_valid(_ring) and _ring.away and not _storm_blows():
		_ring_back -= delta
		if _ring_back <= 0.0:
			_ring.away = false


## Whether what was saved up can be thrown now.
func _can_unleash() -> bool:
	return _finisher.is_ready() and not (_over or _transitioning or _capture_progress_frozen \
		or _storm_blows() or _fall_left > 0.0 or get_tree().paused \
		or (_ring != null and is_instance_valid(_ring) and _ring.away))


## The finisher's button. Nothing is wasted: too early, or with nobody in reach who can be hurt,
## everything goes on circling and the button only shakes its head.
func _on_finisher_pressed() -> void:
	var near: Node2D = _nearest_in(BladeStorm.reach_of(_hero_for_run().attack_profile)) if _can_unleash() else null
	if near == null or not Impact.can_hurt(near):
		_finisher_button.refuse()
		return
	_unleash()


## Everything that circles the hero goes up and comes down on the night.
func _unleash() -> void:
	_sync_finisher()
	if _ring == null or not is_instance_valid(_ring):
		return
	var places := PackedVector2Array()
	for index in _ring.visible_count():
		places.append(_ring.spot(index))
	var hero: Hero = _hero_for_run()
	# Each piece a relic gave makes all of them bite a little harder.
	var damage: int = skill_damage(float(BladeStorm.STYLES[hero.attack_profile]["damage"])
		* (1.0 + 0.1 * float(_ring.count))
		* BladeStorm.force_of(hero.attack_profile, _finisher.pieces()))
	_storm = BladeStorm.throw(self, _player, hero.attack_profile, places, damage, _spirits, _bullets,
		StageShots.GUARD_TONES.get(StageShots.GUARDS[hero.attack_profile], hero.projectile_primary))
	_storm.struck.connect(_on_storm_struck)
	_finisher.spend()
	_ring.away = true
	_ring.forged = 0
	_ring_back = 0.8
	_hud.set_finisher(0, 0.0)
	_finisher_button.show_gauge(0, 0.0)
	_hud.play_finisher(StoryNights.speaker_face(_hero_id(), "smug"),
		tr(BladeStorm.name_of(hero.attack_profile)), hero.projectile_primary, _storm.show_rank())
	# The night holds its breath while they rise.
	_slow_left = maxf(_slow_left, BladeStorm.RISE + BladeStorm.HANG + 0.15)
	HostilePace.value = MOONSTEP_PACE
	_invulnerable = maxf(_invulnerable, BladeStorm.RISE + BladeStorm.HANG + 0.3)
	_shake(2.6)
	_play_reward_sfx(SFX_FINISHER)
	Haptics.play(Haptics.THUMP, 1.0)


func _on_storm_struck(at: Vector2, heavy: bool) -> void:
	_shake(4.6 if heavy else 1.9)
	_play_world_sfx(SFX_SLAM if heavy else SFX_IMPACT, 3.0, 1.0 if heavy else randf_range(0.8, 0.95))
	if heavy:
		_hold(0.06)
		_sparks.burst(at, _hero_for_run().projectile_primary, true)


## The ring is full: everything in the air near the hero turns round and goes for the spirits.
func _moonlit_return() -> void:
	_weave.spend()
	var at: Vector2 = _player.global_position
	var places: PackedVector2Array = _bullets.take_near(at, Weave.RADIUS, Weave.MOST_SHOTS)
	var index: int = 0
	while places.size() < Weave.LEAST_SHOTS:
		places.append(at + Vector2.from_angle(TAU * float(index) / float(Weave.LEAST_SHOTS)) * 26.0)
		index += 1
	_send_back(places)
	var gold := Color(1.0, 0.84, 0.36)
	_sparks.ring(at, Weave.RADIUS, gold, 0.45, 7.0)
	_sparks.ring(at, Weave.RADIUS * 0.6, Color.WHITE, 0.3, 4.0)
	_numbers.shout(tr("MOONLIT_RETURN"), at, gold, _player)
	_invulnerable = maxf(_invulnerable, 0.35)
	# Whoever is nearly out and still goes in close gets a heart back for it.
	if _health * 2 <= _max_health:
		_set_health(_health + 1)
	_hold(0.05)
	_shake(3.0)
	_play_reward_sfx(SFX_OVERCHARGE, 1.35)
	Haptics.play(Haptics.THUMP, 0.9)


## Bullets taken out of the air at `places` fly on as the hero's own.
func _send_back(places: PackedVector2Array) -> void:
	if places.is_empty():
		return
	var volley: Node2D = missile_scene.instantiate()
	volley.damage = skill_damage(Weave.DAMAGE)
	volley.awakened = true
	volley.weight = Impact.Weight.SOLID
	_configure_hero_projectile(volley)
	volley.set_candidates(_spirits, get_instance_id())
	add_child(volley)
	volley.global_position = _player.global_position
	volley.launch_from(places, _nearest_many(420.0, places.size()), volley.damage)
	volley.reset_physics_interpolation()


## The hero's own shots and blades reach a missile that comes too near.
func _shoot_down_missiles() -> void:
	if _bullets == null or not is_instance_valid(_bullets) or _bullets.missile_count() <= 0:
		return
	var shots: PackedVector2Array = PackedVector2Array()
	for shot: Node in get_tree().get_nodes_in_group("friendly_projectiles"):
		if shot.has_method(&"flying"):
			for lane: Array in shot.call(&"flying"):
				shots.append(lane[0])
		elif shot is Node2D:
			shots.append((shot as Node2D).global_position)
	_bullets.burst_missiles(func(at: Vector2) -> bool:
		for shot: Vector2 in shots:
			if shot.distance_squared_to(at) < 196.0:
				return true
		return false)


## A missile goes off: whoever stands there is hurt by it, and that is never the hero.
func _on_missile_went_off(at: Vector2) -> void:
	var rose := Color(1.0, 0.55, 0.5)
	_sparks.burst(at - Vector2(0.0, Flight.HEIGHT) - KillSparks.BODY_LIFT, rose, false)
	_sparks.ring(at, BulletField.MISSILE_BLAST, rose, 0.3, 4.0)
	combat_impact(at, false)
	for spirit in _spirits.duplicate():
		if is_instance_valid(spirit) and spirit.is_attackable() and Flight.inside(at,
				Impact.body_centre(spirit), Impact.body_reach(spirit) + Vector2.ONE * BulletField.MISSILE_BLAST):
			Impact.strike(spirit, skill_damage(3.0), at, Impact.Weight.SOLID)


## Choose who plays next: near enough to be seen, not so near that nobody could get out of the way.
func _tick_solo(delta: float) -> void:
	if _capture_progress_frozen or _over or _escape_active:
		return
	_solo_left -= delta
	if _solo_left > 0.0:
		return
	_solo_left = 0.4
	var best: Node2D = null
	var best_worth: float = -INF
	for spirit in _spirits:
		if not is_instance_valid(spirit) or not spirit.can_play():
			continue
		var far: float = spirit.global_position.distance_to(_player.global_position)
		if far < 85.0 or far > 230.0:
			continue
		var worth: float = (60.0 if spirit.elite else 0.0) - absf(far - 140.0) + randf() * 40.0
		if worth > best_worth:
			best = spirit
			best_worth = worth
	if best == null:
		return
	var tune: SpiritSolo.Tune = SpiritSolo.pick(_cycle)
	best.play_solo(tune)
	_solo_left = SpiritSolo.gap(_cycle) * randf_range(0.85, 1.2)
	_play_world_sfx(SFX_BREATH, 9.0, 1.5)
	var soloist: int = best.get_instance_id()
	_teach("toss" if tune == SpiritSolo.Tune.TOSS else "solo", func() -> Array[Rect2]:
		return _lit([instance_from_id(soloist)], 50.0, 66.0))


func _on_solo_silenced(at: Vector2, bullets: int) -> void:
	_solos_silenced += 1
	_sparks.ring(at, 60.0, Color(1.0, 0.9, 0.6), 0.4, 5.0)
	if bullets > 0:
		_numbers.shout(tr("SOLO_SILENCED"), at, Color(1.0, 0.9, 0.6))
		_play_reward_sfx(SFX_CORE, 0.8)


## The count the next nova goes off at.
func _next_nova() -> int:
	if _novas_in_streak < NOVA_AT.size():
		return NOVA_AT[_novas_in_streak]
	return NOVA_AT[-1] + NOVA_EVERY * (_novas_in_streak - NOVA_AT.size() + 1)


## How far the streak is from the last nova to the next.
func _nova_ratio() -> float:
	if _combo < 3:
		return 0.0
	var before: int = 0
	if _novas_in_streak > 0:
		before = NOVA_AT[_novas_in_streak - 1] if _novas_in_streak <= NOVA_AT.size() \
			else _next_nova() - NOVA_EVERY
	return clampf(float(_combo - before) / float(maxi(_next_nova() - before, 1)), 0.0, 1.0)


## The streak pays out: moonlight bursts round the player, throws back what is near and turns
## the bullets in it to sparks. It leaves guardians alone.
func _burst_nova() -> void:
	if _over or _transitioning or _nova_bursting or _combo < _next_nova() \
			or get_tree().paused:
		return
	_novas_in_streak += 1
	_novas += 1
	_moonburst(_player.global_position, NOVA_RADIUS)
	# A card that is due would wipe the words off at once. Then the next burst explains itself.
	if _owed <= 0:
		_teach("nova")
	_queue_combat_hud()


## Moonlight goes off at `at`: it hurts whoever stands in it and takes the shots out of the air.
func _moonburst(at: Vector2, reach: float) -> void:
	_nova_bursting = true
	var damage: int = skill_damage(NOVA_DAMAGE)
	for spirit in _spirits.duplicate():
		if not is_instance_valid(spirit) or not spirit.is_attackable() or spirit == _guardian:
			continue
		if spirit.global_position.distance_to(at) <= reach:
			Impact.strike(spirit, damage, at, Impact.Weight.HEAVY)
	_nova_bursting = false
	if _bullets != null and is_instance_valid(_bullets):
		_bullets.dissolve_near(at, reach)
	# A guardian's volley flies as nodes of its own.
	for bolt in get_tree().get_nodes_in_group("hostile_projectiles"):
		if bolt is Node2D and bolt.global_position.distance_to(at) <= reach:
			_sparks.contact(bolt.global_position - Vector2(0.0, Flight.HEIGHT), bolt.global_position - at,
				Color(1.0, 0.86, 0.5), Impact.Weight.LIGHT)
			bolt.set_physics_process(false)
			bolt.queue_free()
	_sparks.ring(at, reach, Color(1.0, 0.86, 0.5), 0.5, 9.0)
	_sparks.ring(at, reach * 0.7, Color.WHITE, 0.36, 5.0)
	_sparks.burst(at, Color(1.0, 0.86, 0.5), true)
	_hold(0.05)
	_shake(3.6)
	_play_reward_sfx(SFX_LEVEL, 1.2)
	Haptics.play(Haptics.THUMP, 1.0)


func _on_guardian_broken(at: Vector2) -> void:
	if _over:
		return
	_guardian_breaks += 1
	_sparks.ring(at, 96.0, MOON_MINT, 0.55, 8.0)
	_sparks.burst(at, MOON_MINT, true)
	_numbers.shout(tr("GUARDIAN_BROKEN"), at + Vector2(0.0, -34.0), MOON_MINT)
	_hold(0.07)
	_shake(4.0)
	_play_reward_sfx(SFX_OVERCHARGE, 1.1)
	Haptics.play(Haptics.THUMP, 1.0)
	_teach("break")


## Loop the whole BGM sample. The baked loops start and end at exact zero, so the
## boundary cannot click; without this the track stops dead after one play.
##
## The endpoint is decoded samples (`length × mix_rate`), never WAV bytes. The
## baked loops import as QOA, where `data` is ~5 bytes per 20 samples — dividing
## bytes by two loops one bar and cuts the rest of the track.
func _loop_bgm(stream: AudioStream) -> void:
	var wav: AudioStreamWAV = stream as AudioStreamWAV
	if wav == null:
		return
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	var total: int = int(wav.get_length() * float(wav.mix_rate))
	if total > 0:
		wav.loop_end = total


## Draw one guardian tune from the bag. It holds all three, shuffled; when it empties it refills,
## and the refill's first draw is never the tune already playing.
func _draw_guardian_track() -> int:
	if _guardian_bag.is_empty():
		var order: Array[int] = [0, 1, 2]
		for i in range(2, 0, -1):
			var j: int = _music_rng.randi_range(0, i)
			var tmp: int = order[i]
			order[i] = order[j]
			order[j] = tmp
		if order[2] == _guardian_track:
			var other: int = _music_rng.randi_range(0, 1)
			order[2] = order[other]
			order[other] = _guardian_track
		_guardian_bag.append_array(order)
	_guardian_track = _guardian_bag.pop_back()
	return _guardian_track


## Count the rounds of a tune and change it at the end of the last one. The wrap is read off
## the audio clock, never a gameplay countdown, so the boundary follows audible playback at any
## time scale: pause freezes the position, a mode switch re-seeds it, and release stops the
## player. Between two rounds nothing is touched: the loop has its own ring in its first bar.
func _tick_music_rotation() -> void:
	if _bgm == null or not is_instance_valid(_bgm) or not _bgm.playing:
		_bgm_last_pos = 0.0
		return
	var pos: float = _bgm.get_playback_position()
	var wrapped: bool = pos < _bgm_last_pos - BGM_WRAP_MARGIN
	_bgm_last_pos = pos
	if not wrapped:
		return
	_music_rounds += 1
	if _music_rounds < MUSIC_ROUNDS:
		return
	if _music_arena_pool:
		_play_arena_theme(not _on_the_road)
	else:
		_select_guardian_theme()


## The tune of this place: run start, a new region, the guardian down.
func _select_arena_theme() -> void:
	_play_arena_theme(false)


func _play_arena_theme(road: bool) -> void:
	_on_the_road = road
	_music_arena_pool = true
	var place: int = int(_room.kind.encounter) if _room != null and _room.kind != null else 0
	_start_music(ROAD_THEME if road else PLACE_THEMES[clampi(place, 0, PLACE_THEMES.size() - 1)],
		_arena_bgm_pitch())


## Switch to a freshly drawn guardian tune at the encounter call.
func _select_guardian_theme() -> void:
	_music_arena_pool = false
	_start_music(GUARDIAN_THEMES[_draw_guardian_track()],
		minf(_arena_bgm_pitch() + GUARDIAN_PITCH_BONUS, BGM_PITCH_MAX))


func _start_music(stream: AudioStream, pitch: float) -> void:
	_bgm.stop()
	_bgm.stream = stream
	_loop_bgm(stream)
	_bgm.pitch_scale = pitch
	_bgm_last_pos = 0.0
	_music_rounds = 0
	_bgm.play()


## One hero's attack voices. Rate-limited: twin blades at full haste must not stack.
##
## The primary weapon owns its voice at full gain; a sidearm attack speaks the
## quieter backup voice. Melee heroes back up with spark shots, ranged heroes
## with a close bash — the cue follows the backup, not the hero. Two voices
## with two gaps, so when both real clocks fire in one tick the signature
## primary cue can never be swallowed by the backup's gate: the two overlap
## instead, whichever order the swing and the volley called in. Retrigger
## policy: each voice takes its latest call; calls inside the 70 ms gap are
## swallowed, so a primary volley and its Starfall answer share one cue.
func _play_weapon_sfx(profile: Hero.AttackProfile, sidearm: bool = false) -> void:
	if sidearm:
		_play_sidearm_sfx(profile)
		return
	if _weapon_sfx_left > 0.0 or _weapon_sfx == null:
		return
	_weapon_sfx_left = WEAPON_SFX_GAP
	match profile:
		Hero.AttackProfile.DANCER:
			_weapon_sfx.stream = SFX_TWIN
		Hero.AttackProfile.SAGE:
			_weapon_sfx.stream = SFX_RIFLE
		Hero.AttackProfile.KEEPER:
			_weapon_sfx.stream = SFX_SHOTGUN
		Hero.AttackProfile.KNIGHT:
			_weapon_sfx.stream = SFX_CANNON
		Hero.AttackProfile.ECLIPSE:
			_weapon_sfx.stream = SFX_SCYTHE
		_:
			_weapon_sfx.stream = SFX_SWORD
	_weapon_sfx.volume_db = DUCK_DB if _ducked else WEAPON_DB
	_weapon_sfx.pitch_scale = randf_range(0.97, 1.03)
	_weapon_sfx.play()


## The backup slot's own capped voice. Same gap, quieter gain, never the
## primary's stream — a melee backup that fires first in the tick leaves the
## ranged signature cue (and the reverse) exactly where the ear expects it.
func _play_sidearm_sfx(profile: Hero.AttackProfile) -> void:
	if _sidearm_sfx_left > 0.0 or _sidearm_sfx == null:
		return
	_sidearm_sfx_left = WEAPON_SFX_GAP
	if HeroWeapons.primary_side(profile) == HeroWeapons.Side.RANGED:
		_sidearm_sfx.stream = SFX_SWORD
	else:
		_sidearm_sfx.stream = SFX_TWIN
	_sidearm_sfx.volume_db = DUCK_DB if _ducked else SIDEARM_DB
	_sidearm_sfx.pitch_scale = randf_range(0.97, 1.03)
	_sidearm_sfx.play()


## A shot or swing connected. Projectiles in flight call this through
## `COMBAT_SFX_GROUP` so hits make sound without audio nodes on every shot.
func combat_impact(at: Vector2, big: bool) -> void:
	if big:
		_hold(0.045)
		_shake(2.6, at - _player.global_position)
		Haptics.play(Haptics.TAP, 0.5)
	if _impact_sfx_left > 0.0 or _impact_sfx == null:
		return
	_impact_sfx_left = IMPACT_SFX_GAP
	_impact_sfx.stream = SFX_IMPACT
	_impact_sfx.pitch_scale = randf_range(0.66, 0.74) if big \
		else randf_range(0.94, 1.06)
	_impact_sfx.volume_db = DUCK_DB if _ducked else IMPACT_DB + (3.0 if big else 0.0)
	_impact_sfx.play()


## Kill tick. Rate-limited harder: a chain clear is one pop, not twelve. A streak climbs a
## five-note scale, so the ear hears it growing.
func _play_kill_sfx(big: bool) -> void:
	if _kill_sfx_left > 0.0 or _reward_sfx == null:
		return
	_kill_sfx_left = KILL_SFX_GAP
	_reward_sfx.stream = SFX_KILL
	_reward_sfx.pitch_scale = randf_range(0.7, 0.76) if big \
		else pow(2.0, float(KILL_SCALE[clampi(_combo - 1, 0, KILL_SCALE.size() - 1)]) / 12.0)
	_reward_sfx.volume_db = DUCK_DB if _ducked else REWARD_DB
	_reward_sfx.play()


## Growth moments are never rate-limited: level, core, and overcharge are rare by
## design, and swallowing one would steal the earned surge. They get their own
## bounded voice, so a kill pop can never cut a level surge short and a surge
## never eats the kill tick — the two overlap instead. Retrigger policy: the
## latest growth call wins the growth voice; kill pops keep their own gap.
func _play_reward_sfx(stream: AudioStream, pitch: float = 1.0) -> void:
	if _growth_sfx == null:
		return
	_growth_sfx.stream = stream
	_growth_sfx.pitch_scale = pitch
	_growth_sfx.volume_db = DUCK_DB if _ducked else REWARD_DB
	_growth_sfx.play()


## What happens to the hero: a heart lost or returned, a dash, a moonstep.
func _play_hero_sfx(stream: AudioStream, quieter: float = 0.0, pitch: float = 1.0) -> void:
	_play_moment(_hero_sfx, stream, REWARD_DB - quieter, pitch)


## What the world does: a guardian, a gate, something beside the road.
func _play_world_sfx(stream: AudioStream, quieter: float = 0.0, pitch: float = 1.0) -> void:
	_play_moment(_world_sfx, stream, REWARD_DB - quieter, pitch)


func _play_moment(
		voice: AudioStreamPlayer, stream: AudioStream, volume: float, pitch: float) -> void:
	if voice == null or not voice.is_inside_tree():
		return
	voice.stream = stream
	voice.pitch_scale = pitch
	voice.volume_db = DUCK_DB if _ducked else volume
	voice.play()


## A guardian draws breath, or lands. Called through `COMBAT_SFX_GROUP`.
func guardian_cue(lands: bool) -> void:
	if _over:
		return
	var pitch: float = randf_range(0.92, 1.04)
	if lands:
		_play_world_sfx(SFX_SLAM, 1.0, pitch)
	else:
		_play_world_sfx(SFX_BREATH, 5.0, pitch)


## Something has been thrown and is on its way down, or has come down.
func lob_cue(lands: bool) -> void:
	if _over:
		return
	if lands:
		if _land_sfx_left <= 0.0:
			_land_sfx_left = LAND_SFX_GAP
			_play_world_sfx(SFX_SLAM, 10.0, randf_range(1.35, 1.6))
	elif _lob_sfx_left <= 0.0:
		_lob_sfx_left = LOB_SFX_GAP
		_play_world_sfx(SFX_LOB, 13.0, randf_range(0.9, 1.1))


## A thing that has been decided. This voice is never ducked: it speaks over a stopped game.
func _play_event_sfx(stream: AudioStream, pitch: float = 1.0) -> void:
	_event_sfx.stream = stream
	_event_sfx.pitch_scale = pitch
	_event_sfx.play()


func _tick_combat_sfx(delta: float) -> void:
	_lob_sfx_left = maxf(_lob_sfx_left - delta, 0.0)
	_land_sfx_left = maxf(_land_sfx_left - delta, 0.0)
	_weapon_sfx_left = maxf(_weapon_sfx_left - delta, 0.0)
	_sidearm_sfx_left = maxf(_sidearm_sfx_left - delta, 0.0)
	_impact_sfx_left = maxf(_impact_sfx_left - delta, 0.0)
	_kill_sfx_left = maxf(_kill_sfx_left - delta, 0.0)
	_update_duck()


## Duck busy combat voices while dialogue, a hero line, or a choice needs the ear.
## Runs from the per-frame tick (unpaused cases) and from panel visibility, the
## dialogue `finished` signal, and pause notifications (paused cases), so the gain
## is right whichever froze the tree. UI confirm voices stay loud on purpose.
func _update_duck() -> void:
	if not is_inside_tree():
		return
	var voice_up: bool = _voice_panel != null and is_instance_valid(_voice_panel) \
		and _voice_panel.visible
	var wants_duck: bool = _relic.visible or _run_choice.visible \
		or _result.visible or _dialogue.is_open() or voice_up or get_tree().paused
	if wants_duck == _ducked:
		return
	_ducked = wants_duck
	if _weapon_sfx != null:
		_weapon_sfx.volume_db = DUCK_DB if wants_duck else WEAPON_DB
	if _sidearm_sfx != null:
		_sidearm_sfx.volume_db = DUCK_DB if wants_duck else SIDEARM_DB
	if _impact_sfx != null:
		_impact_sfx.volume_db = DUCK_DB if wants_duck else IMPACT_DB
	if _reward_sfx != null:
		_reward_sfx.volume_db = DUCK_DB if wants_duck else REWARD_DB
	if _growth_sfx != null:
		_growth_sfx.volume_db = DUCK_DB if wants_duck else REWARD_DB
	for voice in [_hero_sfx, _world_sfx]:
		if voice != null and wants_duck:
			(voice as AudioStreamPlayer).volume_db = DUCK_DB


## Floor the fire interval and turn overflow into damage.
##
## **Without a floor the game stalls.** When only `_arrow_cooldown *= 0.7` existed,
## eight stacks of `Quick Draw` made the interval 0.066s — 181 shots per second.
## Missile lifetime is 2.8s, so **507 lived at once.** All run `Area2D`
## `_physics_process` and `_draw()`. Measured 60fps → **2fps**.
##
## Just clamping repeats the 300° fan-cap mistake — the card dies.
## Turn overflow ratio into damage so growth continues while node count is capped.
## Growth is **damage per second**, not shots per second, so the feel continues too.
const ARROW_CD_FLOOR: float = 0.34
const MELEE_CD_FLOOR: float = 0.11


func _settle_rates() -> void:
	var moonfire_rate: float = MOONFIRE_HASTE if _moonfire_on else 1.0
	var raw: float = _ranged_base_cd * _arrow_haste * moonfire_rate * _weave.haste()
	var over: float = 1.0
	if raw < ARROW_CD_FLOOR:
		over = ARROW_CD_FLOOR / raw
		raw = ARROW_CD_FLOOR
	_arrow_cooldown = raw
	_arrow_damage = _scaled(ARROW_BASE_HIT,
		_arrow_mult * _ranged_spec_mult * over * _moonfire_damage() * _frailty())
	_apply_haste()
	_refresh_aux_weapons()


## As health drops, the hand gets heavier.
##
## **Always at full power and HP is only a number.** Five hearts or one feeling the same means
## getting hit does not hurt, and if it does not hurt there is no reason to dodge.
##
## A hit already drops one missile rank, so a 65% low-HP penalty on top becomes an unrecoverable
## death spiral. Leave 85% at one heart — crisis is felt, but enough power remains to reclaim the
## ejected core.
const FRAIL_FLOOR: float = 0.85


## Power multiplier from current HP. Multiplies attack interval.
func _frailty() -> float:
	# Scale by "fraction of hearts lost," not "hearts left."
	#
	# Raw `ratio` never reaches the floor at one heart.
	# Rescale so one heart equals the floor.
	var full: float = float(maxi(_max_health, 1))
	var ratio: float = (float(_health) - 1.0) / maxf(full - 1.0, 1.0)
	return lerpf(FRAIL_FLOOR, 1.0, clampf(ratio, 0.0, 1.0))


## The more you push a pack, the faster the hand gets.
##
## This is how **"don't kite — dive in"** is taught in the fingers, not in words.
## Heat up and slash faster; slash faster and heat up more. Break the streak once and
## you start over — greed meets risk.
func _heat_up() -> void:
	_combo_left = COMBO_WINDOW
	if _nova_bursting:
		return
	_combo += 1
	var tier: int = mini(_combo / COMBO_STEP, COMBO_MAX_TIER)
	if tier != _combo_tier:
		_combo_tier = tier
		_apply_haste()
	_queue_combat_hud()


## Heat cools down.
func _cool_down(delta: float) -> void:
	if _combo <= 0:
		return
	_combo_left -= delta
	_hud.set_combo_window(_combo_left / COMBO_WINDOW)
	if _combo_left > 0.0:
		return
	_combo = 0
	_combo_tier = 0
	_novas_in_streak = 0
	_apply_haste()
	_queue_combat_hud()


## Reflect only the last value on an idle frame so one tick's AoE kills do not rewrite the same
## Label/gauge many times. Score, level, and attack-speed math already finished above.
func _queue_combat_hud() -> void:
	if _combat_hud_queued:
		return
	_combat_hud_queued = true
	_flush_combat_hud.call_deferred()


func _flush_combat_hud() -> void:
	_combat_hud_queued = false
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		_hud.set_kills(0)
		_hud.set_combo(0, 0)
		_hud.set_level_progress(0.0)
		return
	if _over or not is_inside_tree():
		return
	_hud.set_kills(_kills)
	_hud.set_combo(_combo, _combo_tier)
	_hud.set_nova_ratio(_nova_ratio())
	_show_level()


## The hero's own level, and the seal that inks itself on the way to the next one.
func _show_level() -> void:
	_hud.set_level(Vault.level(_hero_path_for_run()))
	_hud.set_level_progress(Vault.level_share(_hero_path_for_run()))


## Learn by playing: a second for a second, more for a beacon and for a guardian. Only in a run that
## a person plays, so no test and no picture for a store raises anybody's level.
func _learn(amount: float) -> void:
	if not Journey.armed or _capture_progress_frozen:
		return
	_lesson += amount
	if _lesson < 1.0:
		return
	var whole: int = int(_lesson)
	_lesson -= float(whole)
	var edge: float = 1.0 + Vault.level_edge(_hero_path_for_run())
	var gained: int = Vault.learn(_hero_path_for_run(), whole)
	_show_level()
	if gained <= 0:
		return
	# Harder from this moment on, not only from the next run.
	var harder: float = (1.0 + Vault.level_edge(_hero_path_for_run())) / edge
	_damage_mult *= harder
	_arrow_mult *= harder
	_apply_haste()
	_play_reward_sfx(SFX_LEVEL, 1.12)
	_hud.hero_tag.feel("laugh", 1.6)
	_hud.announce(tr("LEVEL_UP") % [Vault.level(_hero_path_for_run()), gained * Vault.LEVEL_SHARDS],
		Color(1.0, 0.88, 0.55, 1), 3.0)


## Put a moon ember into the gauge.
##
## During awakening do not secretly fill the next gauge. Instead extend time a little per ember.
## A good streak keeps the flame longer, but it is never locked on forever.
func _gain_moonfire(amount: float) -> void:
	if amount <= 0.0:
		return
	# During store capture, freeze moonfire numbers too. They set the left HUD panel's width, so a
	# before/after change fails all five locales.
	if _capture_progress_frozen:
		return
	if _moonfire_on:
		if not _moonfire_locked:
			_moonfire_left = minf(_moonfire_left + 0.16 * amount, MOONFIRE_SECONDS * 1.35)
			_hud.set_moonfire(_moonfire_left / MOONFIRE_SECONDS, true, false)
		return

	_moonfire_charge = minf(_moonfire_charge + amount, MOONFIRE_MAX)
	_hud.set_moonfire(_moonfire_charge / MOONFIRE_MAX, false, false)
	if _moonfire_charge >= MOONFIRE_MAX:
		_activate_moonfire(false)


## Heat every weapon. When the third beacon calls, lock until the guardian falls.
func _activate_moonfire(locked: bool, announce: bool = true) -> void:
	var was_on: bool = _moonfire_on
	if not was_on:
		# The third beacon restores a place in the same frame; this line
		# waits out the discovery like the guardian meet does.
		_say_after_discovery("moonfire")
	_moonfire_on = true
	_moonfire_locked = _moonfire_locked or locked
	_moonfire_charge = 0.0
	_moonfire_left = MOONFIRE_SECONDS + StoryGifts.moonfire_seconds()
	_player.set_moonfire(true, _moonfire_locked)
	_settle_rates()
	_refresh_aux_weapons()
	_hud.set_moonfire(1.0, true, _moonfire_locked)
	if announce:
		_hud.announce(tr("MOONFIRE_AWAKENED"), Color(0.72, 0.9, 1, 1))
	if not was_on:
		_play_event_sfx(SFX_CONFIRM, 1.18)
		_shake(2.2)


## Tick down awakening time only in normal combat with no guardian.
func _tick_moonfire(delta: float) -> void:
	if not _moonfire_on or _moonfire_locked:
		return
	_moonfire_left = maxf(_moonfire_left - delta, 0.0)
	_hud.set_moonfire(_moonfire_left / MOONFIRE_SECONDS, true, false)
	if _moonfire_left > 0.0:
		return
	_end_moonfire()


func _end_moonfire() -> void:
	_moonfire_on = false
	_moonfire_locked = false
	_moonfire_left = 0.0
	_player.set_moonfire(false)
	_settle_rates()
	_refresh_aux_weapons()
	_hud.set_moonfire(_moonfire_charge / MOONFIRE_MAX, false, false)


## Apply the attack interval for the current rank.
##
## Relics may already have multiplied `attack_cooldown_time`, so **do not overwrite.**
## Keep the relic share in `_relic_haste` and multiply together here.
func _apply_haste() -> void:
	var heat: float = (1.0 - COMBO_HASTE * float(_combo_tier)) * _weave.haste()
	var moonfire_rate: float = MOONFIRE_HASTE if _moonfire_on else 1.0
	# Lower power lengthens the interval. Divide because `_frailty()` is ≤ 1.
	var raw: float = _melee_base_cd * _relic_haste * heat \
		* moonfire_rate / _frailty()

	# Melee gets a floor too. Same reason as `_settle_rates()` above — when the interval falls under a
	# physics tick the relic does nothing, and four swings a frame only stack VFX.
	var over: float = 1.0
	if raw < MELEE_CD_FLOOR:
		over = MELEE_CD_FLOOR / raw
		raw = MELEE_CD_FLOOR
	_player.attack_cooldown_time = raw
	_player.attack_damage = _scaled(Player.DEFAULT_ATTACK_DAMAGE,
		_damage_mult * _melee_spec_mult * over * _moonfire_damage())


## Kills bring gifts, and each gift picks one relic.
##
## **This is the heart of endless growth.** Relics-only-after-three-beacons meant three picks and
## done. Hang them on kills and there is no end — the longer you last, the stronger you stay.
func _gain_progress(offer_now: bool = true) -> void:
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		return
	_level_progress += 1
	if _level_progress < _to_next:
		_queue_combat_hud()
		return

	_level_progress = 0
	_level += 1
	_to_next = mini(int(ceil(float(_to_next) * LEVEL_GROWTH)), LEVEL_CAP)
	_play_reward_sfx(SFX_LEVEL, 1.0 + 0.03 * float(mini(_level, 12)))
	_queue_combat_hud()
	_owed += 1
	if offer_now:
		_queue_relic_offer()


## Offer owed relics, never two on top of each other.
##
## At heat, ten kills a second once meant a panel every second. Then the owed ones opened in a row in
## one pause, and a choice that comes back the moment it is made looks as if it had not been taken.
## So each has the fight between it and the last one. Only at the end of a cycle, with nothing left to
## fight, do they still follow each other.
const OFFER_GAP: float = 10.0


func _queue_relic_offer() -> void:
	if _relic_offer_queued:
		return
	_relic_offer_queued = true
	_open_queued_relic_offer.call_deferred()


func _open_queued_relic_offer() -> void:
	_relic_offer_queued = false
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		return
	_offer_relic()


func _offer_relic() -> void:
	if _over or _owed <= 0 or _relic.visible \
			or _cycle_reward_queued or _cycle_reward_pending \
			or _run_choice.visible \
			or _pending_beacon_choice != null or _overcharge_beacon != null \
			or _escape_active or _transitioning \
			or get_tree().paused \
			or (_guardian != null and is_instance_valid(_guardian)):
		return
	# When a guardian kill overlaps level-up, settle only after all owed normal relics are taken.
	# Waiting the usual gap lets the new cycle's combat run first; blocking the decision wait forever
	# deadlocks relic and settlement on each other — so this path alone continues immediately.
	if not _cycle_decision_queued and _survived - _last_offer < OFFER_GAP:
		return
	_last_offer = _survived
	_owed -= 1
	_relic.cycle = _cycle
	_relic.open()
	if Journey.armed and _cycle <= Lessons.BASICS_UNTIL and not Onboarding.is_done("gift"):
		_explain_gifts()


func _try_open_cycle_reward() -> void:
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		_cycle_reward_queued = false
		_cycle_reward_pending = false
		return
	if not _cycle_reward_queued or _over or _fall_left > 0.0 \
			or _relic.visible or _run_choice.visible \
			or _pending_beacon_choice != null or _overcharge_beacon != null \
			or get_tree().paused:
		return
	_cycle_reward_queued = false
	_cycle_reward_pending = true
	_relic.open_guardian(tr("GUARDIAN_REWARD"), _cycle_reward_grant_count)


## One-run settlement choice opened only after guardian rewards. Open on an idle boundary after
## normal level-up cards and dialogue are all closed so modals do not stack.
func _try_open_cycle_decision() -> void:
	if not _cycle_decision_queued or _over or _transitioning \
			or _relic.visible or _result.visible or _run_choice.visible \
			or _pending_beacon_choice != null or _overcharge_beacon != null \
			or _owed > 0 or _story_playing or get_tree().paused:
		return
	if _story_end_due > 0:
		_play_night_end()
		return
	_journey_keep_place(true)
	_player.set_move_input(Vector2.ZERO)
	_stick.set_active(false)
	_pause.set_available(false)
	_run_choice.open_cycle(_completed_cycle, _journey_score_total(),
		Score.cycle_points(_cycle) - Score.cycle_points(_cycle - 1))


## Guardian down. Close the cycle and open the next.
##
## **The reward should be big, but do not wipe all damage.** For hunting three beacons and dropping
## the boss, grant one attack-path rank and one heart while keeping the previous cycle's wounds.
func _finish_cycle() -> void:
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		return
	_completed_cycle = _cycle
	_completed_cycle_overcharges = clampi(_overcharge_successes, 0, _beacons.size())
	_cycle_reward_grant_count = 2 if _overcharge_successes >= _beacons.size() else 1
	# A Moonless Trial pays two tiers of loot whatever you did at the beacons.
	if Expedition.is_trial(_completed_cycle):
		_cycle_reward_grant_count = 2
	_overcharge_successes = 0
	var guardian_terrain: int = _terrain_at(_zone_index)
	_cycle += 1
	_zone_serial += 1
	_zone_index = 0
	# A new loop opens somewhere new (never where the guardian just fell) once forks are open;
	# until then it walks the classic rotation.
	_route = [-1, -1, -1]
	if _forks_enabled and Expedition.forks_open(_cycle):
		_route[0] = Expedition.start_terrain(_run_seed, _cycle, guardian_terrain)
	_close_fork_gates()
	if _skills != null:
		_skills.new_cycle()
	_escape_active = false
	_transitioning = false
	_gate.close()
	_zone_wipe.visible = false
	# The loot panel pauses the game immediately, so waiting for the next `_process()` leaves the boss
	# HP bar behind the panel. Clear it first at the guardian signal.
	_hud.set_boss(false)
	# Close the duel’s threats where the duel ended so a leftover prior-guardian shot cannot knock off
	# a relic just received after the reward pick.
	_clear_hostile_projectiles()
	_clear_friendly_projectiles()
	# Shots whose `add_child` was reserved in the same physics tick are not in the group yet. Clear
	# once more after those reserved adds so even one shot crossing into the new cycle is closed.
	_clear_hostile_projectiles.call_deferred()
	_clear_friendly_projectiles.call_deferred()

	# Full heal would reset every cycle's damage and favor endless stalling.
	_set_health(_health + CYCLE_HEAL)

	# Unlock awakening locked during the guardian fight and return to explore music.
	_moonfire_charge = 0.0
	_end_moonfire()
	_select_arena_theme()
	# Guardian cleared. One line before the next peak.
	_finish_story_night()
	_say("guardian_down")

	# Trash returns.
	_spawn_timer = 2.0

	_lit_count = 0

	# Skip the normal level-up's 5.5s queue. Boss loot must show immediately with a dedicated title
	# and a locked three-path attack pick to read as a cycle reward.
	#
	# **Open the loot panel first.** Order: panel sets `get_tree().paused` and covers the screen,
	# then build the new terrain. Reverse it and one frame of scattering 380 props runs on a bare
	# screen — a hitch that feels like "cleared, then froze, then started." Terrain travel already
	# builds under a wipe (`ZONE_FADE_SECONDS`); only cycle transition was missing that.
	_cycle_reward_queued = true
	_learn(Vault.GUARDIAN_LESSON)
	# A guardian that fell stays down, whatever happens to the phone now.
	_journey_keep_place(true)
	_fall_left = 0.0 if _capture_progress_frozen or not _effects_full() \
		else GUARDIAN_FALL_SECONDS
	if _fall_left > 0.0:
		# `_tick_moment()` opens the loot and builds the next place once it has fallen. Until
		# then the beacons it was fought for stay lit.
		return
	_darken_beacons()
	_try_open_cycle_reward.call_deferred()

	# Build the new terrain outside a physics collision callback, then place beacons from that
	# structure list. Reverse the order and an empty coord in the old room can be mid-menhir in the new.
	_change_cycle_world.call_deferred()


## Beacons go dark again. Spots also move — looping the same places gets dull.
func _darken_beacons() -> void:
	for beacon in _beacons:
		beacon.reset()
	_hud.set_beacons(0, _beacons.size())
	_hud.set_cycle(_cycle)


func _change_cycle_world() -> void:
	if _over or not is_inside_tree() \
			or (OS.is_debug_build() and _debug_hero_direction_capture_active):
		return
	_change_world(false)
	_place_beacons()
	# A card has paused the night; the new place already shows behind it.
	if _stage != null:
		_stage.refresh()


## Decide whether to drop moon dew.
##
## Three branches.
##
## 1. **At full HP, convert only a rolled drop into score.** Scoring every kill would turn heal
##    chance into a full-HP bonus.
##    Uncollectable pickups littering the floor make the chance meaningless and the screen messy.
## 2. **At one heart the chance rises.** A breath right before death.
##    Do not announce it on screen — that reads as "they're going easy" and kills tension.
## 3. Otherwise the base chance.
func _maybe_drop_dew(at: Vector2, was_elite: bool = false) -> void:
	var outstanding: int = \
		get_tree().get_node_count_in_group("moon_dews") + _pending_dews
	# Elite guaranteed rescue is only once, near death, when no dew is on the field.
	var mercy: bool = was_elite and _health == 1 and outstanding == 0
	# Capping only live count lets the next dew spawn the instant one is picked, so late-game heal
	# rate scales with kill speed. Normal drops share one field clock and close at five per minute.
	if not mercy and _dew_drop_cooldown > 0.0:
		return
	var chance: float = (DEW_CHANCE_LOW if _health <= 1 else DEW_CHANCE) * _dew_multiplier \
		* float(_omen_effects["dew"]) * Expedition.dew_scale(_cycle)
	if not mercy and randf() > chance:
		return
	if _health >= _max_health:
		# Full-HP score conversion also consumed one "rolled normal dew." Leaving the clock open here
		# would let another normal dew roll in the same tick right after taking damage.
		_dew_drop_cooldown = DEW_DROP_COOLDOWN
		_kill_score += DEW_FULL_HEALTH_SCORE
		return
	if outstanding >= DEW_LIMIT:
		return

	_dew_drop_cooldown = DEW_DROP_COOLDOWN
	var dew: Area2D = _new_dew(at)
	# A spirit scattering is mid physics — a missile hits via `body_entered` and
	# `_perish` runs inside that. Attaching an `Area2D` there dies with
	# `Can't change this state while flushing queries`.
	_pending_dews += 1
	_attach_dew.call_deferred(dew)


func _new_dew(at: Vector2, out_of: Vector2 = Vector2.INF) -> Area2D:
	var dew: Area2D = dew_scene.instantiate()
	dew.position = at
	if out_of.is_finite():
		ChestToss.throw(dew, out_of)
	dew.set("target", _player)
	dew.set_meta(&"zone_serial", _zone_serial)
	dew.collected.connect(_on_dew_collected)
	return dew


func _attach_dew(dew: Area2D) -> void:
	_pending_dews = maxi(_pending_dews - 1, 0)
	if _over or (OS.is_debug_build() and _debug_hero_direction_capture_active) \
			or int(dew.get_meta(&"zone_serial", -1)) != _zone_serial:
		dew.queue_free()
		return
	add_child(dew)


## Dew was collected.
func _on_dew_collected(amount: int, _at: Vector2) -> void:
	if _over or (OS.is_debug_build() and _debug_hero_direction_capture_active):
		return
	if _health < _max_health:
		_play_hero_sfx(SFX_HEAL)
	_set_health(_health + amount)


## The only place that sets health.
##
## **Each heal path used to write separately and one was missed.** `_frailty()` hooks attack
## interval, but dew or beacon heals never called `_apply_haste()`, so even after returning to full
## HP there was a stretch fought at minimum power. The comment said "one dew heart brings the feel
## back" while the code never did.
##
## Future heal sources that only pass through here cannot miss it again.
func _set_health(value: int) -> void:
	var before: int = _health
	_health = clampi(value, 0, _max_health)
	_hud.set_health(_health)
	_settle_rates()
	# Speak only on the **moment of falling** to the last heart. Repeating while fighting in that
	# state turns the line into an alarm, not dialogue.
	if _health == 1 and before > 1:
		_say("low_health")


## Keep only living spirits. From Lesson 13 they appear and vanish.
func _prune_spirits() -> void:
	# Do not put a typed lambda in `filter()`.
	#
	# Writing `func(s: Node2D)` **failed the cast the moment a freed object was passed**, so
	# every call printed two error lines.
	#
	#     Cannot convert argument 1 from Object to Object.
	#     Trying to assign an array of type "Array" to a variable of type "Array[Node2D]"
	#
	# Worse: **the assignment fails and the dead reference stays.**
	# Dead spirits then occupy the `MAX_SPIRITS` roster and new ones never spawn.
	#
	# Through Lesson 13 spirits mostly only vanished via `retreat()`, so it rarely hit. Once they
	# could be cut, every death blew up. Caught in device logcat — `game:check` cannot see this.
	# Keep the same Array instance. Rings, ripples, and just-fired projectiles share this list;
	# swapping in a new array means later-born spirits are never seen again.
	for i in range(_spirits.size() - 1, -1, -1):
		if not is_instance_valid(_spirits[i]):
			_spirits.remove_at(i)


## Spawn interval at the current moment.
##
## Shortens as the run goes. Early gives learning time; late pushes hard.
## Straight drop from 6.0s to 2.2s over 90 seconds.
func _spawn_interval_now() -> float:
	# Tightens from 2.4s to 1.0s over 80 seconds, then keeps edging a little faster.
	var progress: float = clampf(_survived / 80.0, 0.0, 1.0)
	var base: float = lerpf(SPAWN_INTERVAL_START, SPAWN_INTERVAL_END, progress)
	var interval: float = maxf(base - _survived / 400.0, 0.34)
	if _encounter_kind() == RoomKind.Encounter.CROSSFIRE:
		interval *= 0.88                        # Field keeps fast lines rotating
	return maxf(interval * float(_omen_effects["spawn"]), 0.34)


## How many to release together in one burst.
##
## **Shortening only the interval is just "one spirit a bit more often."** Survivor chase feel
## comes from a clump arriving at once. Start sending pairs, then three at 90s, four at 3 minutes.
## Each cycle adds one more.
func _spawn_burst() -> int:
	var burst: int = 2
	if _survived >= 90.0:
		burst += 1
	if _survived >= 180.0:
		burst += 1
	return burst + (1 if _cycle >= 3 else 0)


func _raid_interval_now() -> float:
	match _encounter_kind():
		RoomKind.Encounter.CROSSFIRE:
			return RAID_EVERY * 0.86
		RoomKind.Encounter.CARAVAN:
			return RAID_EVERY * 1.08            # One escort is high value, so rest a little
		_:
			return RAID_EVERY


func _encounter_kind() -> int:
	if _room == null or _room.kind == null:
		return RoomKind.Encounter.ENCIRCLE
	return int(_room.kind.encounter)


## Send one more out of the dark.
##
## Which kind appears is set by **how many beacons are lit.** Meaner as the run advances.
func _spawn_spirit() -> void:
	_prune_spirits()
	var room: int = spirit_cap() - _spirits.size() - _raid_queue.size()
	if room <= 0:
		return

	# A pack spawning on one point looks like one oversized spirit. Scatter them around the same
	# entry so they push in as a fan.
	var at: Vector2 = _opening_spawn() if _in_opening() else _pack_spawn()
	var many: int = mini(_spawn_burst(), room)
	for i in many:
		var spread: Vector2 = Vector2.ZERO if i == 0 else \
			Vector2.RIGHT.rotated(randf() * TAU) * randf_range(26.0, 68.0)
		_summon(at + spread)


## Summon one spirit at that spot. Shared by normal spawns and raids.
func _summon(
		at: Vector2,
		forced_kind: String = "",
		toughness_scale: float = 1.0,
		force_elite: bool = false) -> Node2D:
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		return null
	var kind_path: String = forced_kind if not forced_kind.is_empty() else _pick_kind()
	var spirit: Node2D = spirit_scene.instantiate()
	spirit.kind = load(kind_path) as SpiritKind
	spirit.toughness = toughness() * maxf(toughness_scale, 0.1) * float(_omen_effects["hp"])
	spirit.omen_speed = float(_omen_effects["speed"])
	spirit.mob_cycle = _cycle
	spirit.elite = force_elite or randf() < elite_chance()

	spirit.position = _room.nearest_clear(_room.clamp_to_play(at), 10.0)
	add_child(spirit)
	_register_spirit(spirit)
	spirit.materialize()
	_announce_first_sight(kind_path)
	return spirit


## Say why this kind fights, once per run on first sight.
##
## The moment key is `meet_<kind id>` from the resource filename, so a new
## spirit is one `.tres` plus one HeroVoice row. Unknown kinds stay quiet
## instead of swallowing the strip with an empty take.
func _announce_first_sight(kind_path: String) -> void:
	var moment: String = "meet_" + kind_path.get_file().get_basename()
	if _seen_spirits.has(moment) or not HeroVoice.LINES.has(moment):
		return
	_seen_spirits[moment] = true
	_say(moment)


## How tough this cycle's spirits are.
##
## **The spine of endless play.** Cycles 1–3 grow 35% each to keep the old tempo; from cycle 4
## they grow 58% so late game is not a stroll. Guardians multiply this once more by
## `SpiritKind.guardian_toughness_scale()`.
##
## Past the official win (cycle 8) it grows more gently, so the endless stretch stays a game you can
## keep winning and not a wall. See `Expedition.toughness()`.
func toughness() -> float:
	return Expedition.toughness(_cycle)


## Guardian HP. Starts from the same multiplier as trash; from cycle 4 the boss alone gets an
## extra bump. Accelerating trash the same way leaves flashy spirits that will not die and
## "I'm not getting stronger" returns.
func guardian_toughness() -> float:
	return toughness() * SpiritKind.guardian_toughness_scale(_cycle)


## Chance an elite is mixed in.
##
## None in the first cycle. A ×3-tough enemy with no relics yet kills before learning starts.
## From the second cycle, 8% steps up to a 30% cap —
## tightened from 6%/25% after feedback that cycles 3–4 felt like a stroll.
func elite_chance() -> float:
	if _cycle < 2:
		return 0.0
	var chance: float = Expedition.elite_chance(_cycle)
	# The shipped cap of 30% applies through the official win; the endless stretch climbs to its own.
	var ceiling: float = 0.3 if Expedition.depth(_cycle) <= 0 else Expedition.ELITE_CEILING
	if _cycle <= Expedition.OFFICIAL_WIN_CYCLE:
		chance = 0.08 * float(_cycle - 1)
	if _encounter_kind() == RoomKind.Encounter.CARAVAN:
		chance += 0.06                           # Camp surfaces high-value targets more often
	chance += float(_omen_effects["elite"])
	return minf(chance, ceiling)


## How many spirits may be on screen at once. Grows each cycle.
##
## Fixed at 24 and even cycle 5 looks as sparse as the first.
## Five weapons with nothing to hit wastes those weapons.
func spirit_cap() -> int:
	# **Lowered after measuring on mobile.** Sixty spirits + twelve meteors was 1fps on the emulator.
	# Forty already packs an 808×360 screen; past that they only overlap and cannot be counted —
	# cost rises, what you see stays the same.
	# An omen can take spirits away (Iron Night) but never push past the ceiling.
	return clampi(
		mini(MAX_SPIRITS + 5 * (_cycle - 1), 40) + int(_omen_effects["cap"]), 12, 40)


## Place one of this terrain's beacons far out; fully rest the other terrain's two.
##
## Three in one room means even with three terrain resources you only see one screen until the first boss.
## Now one beacon is one zone, and the next beacon appears only after crossing the gate.
func _place_beacons() -> void:
	_place_current_beacon()
	_refresh_beacon_visibility()


func _place_current_beacon() -> void:
	var index: int = clampi(_zone_index, 0, _beacons.size() - 1)
	# A beacon stands in a clearing, where there is room to fight for it. Take the one
	# farthest from the entrance: a beacon underfoot right after a terrain change removes
	# any reason to run the new place.
	var best: Vector2 = Room.MAP * 0.5
	var best_distance: float = -1.0
	for at in _room.beacon_sites():
		var distance: float = at.distance_squared_to(_player.position)
		if distance > best_distance:
			best_distance = distance
			best = at
	_beacons[index].position = _room.nearest_clear(best, 42.0, 10.0)
	_beacons[index].reset_physics_interpolation()
	_place_motif(_beacons[index].position)
	_place_detour(_beacons[index].position)
	_treasures.clear()


## Stand this zone's memory motif beside its beacon clearing, dim.
##
## The motif is decor, not terrain: it never blocks and never fights. A fresh
## zone always starts dim so every run has a visible restoration to perform,
## even when the chronicle already holds this place.
func _place_motif(beacon_at: Vector2) -> void:
	if _motif == null or not is_instance_valid(_motif):
		return
	var terrain: int = _terrain_at(_zone_index)
	_motif.show_terrain(terrain)
	var offset: Vector2 = MOTIF_OFFSETS[clampi(terrain, 0, MOTIF_OFFSETS.size() - 1)]
	var at: Vector2 = _room.nearest_clear(
		_room.clamp_to_play(beacon_at + offset), 4.0)
	_motif.position = at
	_motif.reset_physics_interpolation()


## Stand this zone's detour in the clearing that is out of the way of both the entrance and
## the beacon, so going there is always a choice.
func _place_detour(beacon_at: Vector2) -> void:
	if _detour == null or not is_instance_valid(_detour):
		return
	var best: Vector2 = Room.MAP * 0.5
	var best_distance: float = -1.0
	for at in _room.beacon_sites():
		var distance: float = minf(at.distance_to(beacon_at), at.distance_to(_player.position))
		if distance > best_distance:
			best_distance = distance
			best = at
	_detour.stand(
		Detour.roll(_run_seed, (_cycle - 1) * WORLD_STEPS.size() + _zone_index),
		_room.nearest_clear(best, 26.0), _player)


func _on_detour_noticed(kind: Detour.Kind) -> void:
	if kind == Detour.Kind.RABBIT and not _over:
		_play_world_sfx(SFX_SQUEAK, 2.0)
	if _over or _detours_met.has(kind) or kind == Detour.Kind.MIMIC:
		return
	_detours_met[kind] = true
	_hud.announce(tr(_detour.label_key() + "_HINT"), _detour.tint(), 2.6)


## What leaving the road was worth.
func _on_detour_resolved(kind: Detour.Kind, at: Vector2) -> void:
	if _over:
		return
	match kind:
		Detour.Kind.CHEST:
			_scatter_embers(at, 7)
			_gain_growth(maxi(_to_next / 2, 3))
			_wake_guards(mini(2 + _cycle, 8))
			_hud.announce(tr("DETOUR_CHEST_OPEN"), _detour.tint(), 2.0)
		Detour.Kind.MIMIC:
			_scatter_embers(at, 12)
			_gain_growth(_to_next)
			_hud.announce(tr("DETOUR_CAUGHT"), _detour.tint(), 2.0)
		Detour.Kind.TABLE:
			if _health <= 1:
				_detour.refuse()
				_hud.announce(tr("DETOUR_TABLE_WEAK"), _detour.tint(), 2.0)
				return
			_set_health(_health - 1)
			_owed += 1
			_last_offer = -OFFER_GAP
			_queue_relic_offer()
		Detour.Kind.CART:
			_drink_potion()
		Detour.Kind.RABBIT:
			_scatter_embers(at, 8)
			if not _grant_overcharge_core(at):
				_gain_growth(_to_next)
			_hud.announce(tr("DETOUR_CAUGHT"), _detour.tint(), 2.0)
	_play_world_sfx(SFX_SQUEAK if kind == Detour.Kind.RABBIT else SFX_CHEST)
	_shake(2.6)
	Haptics.play(Haptics.THUMP, 0.7)


func _on_detour_escaped(_kind: Detour.Kind) -> void:
	if not _over:
		_hud.announce(tr("DETOUR_GONE"), _detour.tint(), 1.6)


## A small chest now and then, while there is a pack to fight and nothing else to run to.
func _tick_treasures(delta: float) -> void:
	if _capture_progress_frozen or _escape_active or _fall_left > 0.0 or _overcharge_beacon != null \
			or (_guardian != null and is_instance_valid(_guardian)):
		return
	var taken: Array[Vector2] = []
	for beacon in _beacons:
		if beacon.visible:
			taken.append(beacon.position)
	if _detour.beckons():
		taken.append(_detour.position)
	_treasures.tick(delta, _room, _player, taken)


func _on_treasure_turned_up(chest: Treasure) -> void:
	_show_treasure(chest)
	_sparks.burst(chest.position, Detour.GOLD, false)
	_play_world_sfx(SFX_CORE, 7.0, 0.8)


func _show_treasure(chest: Treasure) -> void:
	if _stage != null:
		_stage.props().add_find(chest)


## How much each thing a chest can hold would help just now. Nothing that would be lost on the hero.
func _treasure_wants() -> Dictionary:
	var hurt: float = float(_max_health - _health) / float(maxi(_max_health, 1))
	var near: int = 0
	for spirit in _spirits:
		if is_instance_valid(spirit) and spirit.position.distance_to(_player.position) < NOVA_RADIUS:
			near += 1
	var power: int = _missile_power + _regular_cores_outstanding + _ejected_cores_outstanding
	return {
		Treasures.Inside.HEART: (0.4 + 2.2 * hurt) * Expedition.dew_scale(_cycle) if _health < _max_health else 0.0,
		Treasures.Inside.FIREWORK: 1.2 if power < MissileProgression.MAX_POWER and _regular_cores_outstanding == 0 \
			else 0.0,
		Treasures.Inside.BLADES: 1.0 if not _finisher.is_full() and not _storm_blows() else 0.0,
		Treasures.Inside.GOLD: 0.8 if not _moonfire_on else 0.3,
		Treasures.Inside.BURST: 0.0 if near < 3 else 0.35 * float(mini(near, 6)),
	}


## The lid flies open and out it comes: things to pick up lie at its feet, the rest happens at once.
func _on_treasure_opened(at: Vector2) -> void:
	if _over:
		return
	var inside: Treasures.Inside = _treasures.choose(_treasure_wants())
	var before: Vector2 = at + Vector2(18.0 if _player.position.x < at.x else -18.0, 16.0)
	var word: String = tr(TREASURE_WORDS[inside])
	match inside:
		Treasures.Inside.HEART:
			_pending_dews += 1
			_attach_dew.call_deferred(_new_dew(before, at))
		Treasures.Inside.FIREWORK:
			_regular_cores_outstanding += 1
			_regular_core_progress_escrow = MissileProgression.threshold(_missile_power)
			_spawn_missile_core(before, false, at)
		Treasures.Inside.BLADES:
			var ready_before: bool = _finisher.is_ready()
			_finisher.give(TREASURE_BLADES)
			_sync_finisher()
			_ring.bring(TREASURE_BLADES, at)
			_say_when_ready(ready_before)
			word = word % [tr("GUARD_" + StageShots.GUARDS[_hero_for_run().attack_profile].to_upper()), TREASURE_BLADES]
		Treasures.Inside.GOLD:
			for index in 3:
				_drop_moon_ember(at + Vector2.from_angle(PI * (0.2 + 0.3 * float(index))) * 24.0, true, at)
		Treasures.Inside.BURST:
			_moonburst(at, NOVA_RADIUS)
	# Over the head, not across the face.
	_numbers.shout(word, _player.global_position + Vector2(0.0, -24.0), Detour.GOLD, _player)
	_sparks.burst(at, Detour.GOLD, true)
	_play_world_sfx(SFX_CHEST)
	_shake(1.6)
	Haptics.play(Haptics.THUMP, 0.5)


## One potion of the cart: a heart for the hurt, otherwise moonfire or growth.
func _drink_potion() -> void:
	if _health < _max_health:
		_set_health(_health + 1)
		_play_hero_sfx(SFX_HEAL)
		_hud.announce(tr("DETOUR_POTION_HEART"), Color(1.0, 0.6, 0.68), 2.0)
	elif not _moonfire_on:
		_activate_moonfire(false, false)
		_hud.announce(tr("DETOUR_POTION_MOON"), Color(0.55, 0.86, 1.0), 2.0)
	else:
		_gain_growth(_to_next)
		_hud.announce(tr("DETOUR_POTION_GROWTH"), Color(0.62, 0.95, 0.66), 2.0)


func _scatter_embers(at: Vector2, many: int) -> void:
	for index in many:
		_drop_moon_ember(
			at + Vector2.from_angle(TAU * float(index) / float(many)) \
				* randf_range(20.0, 46.0), false, at)


## Growth without a kill. The cards wait for the end of it, however many levels it was.
func _gain_growth(steps: int) -> void:
	for step in steps:
		_gain_progress(false)
	if _owed > 0:
		_queue_relic_offer()


## Opening a chest wakes what slept round it.
func _wake_guards(many: int) -> void:
	_prune_spirits()
	var guards: int = mini(many, spirit_cap() - _spirits.size() - _raid_queue.size())
	if guards <= 0 or (_guardian != null and is_instance_valid(_guardian)):
		return
	_queue_ambush(guards)
	_raid_spawn_left = 0.0


func _refresh_beacon_visibility() -> void:
	var active: int = clampi(_zone_index, 0, _beacons.size() - 1)
	for i in _beacons.size():
		_beacons[i].set_active(i == active)


## What the small map shows. The next thing to do blinks on it: a guardian if there is one, then the
## way out, then the nearest beacon that is dark. There is no moment with nothing to go to.
func _draw_up_map() -> void:
	var map: Minimap = _hud.minimap
	var fight: bool = _guardian != null and is_instance_valid(_guardian)
	var next: Node2D = null
	if not fight and not _escape_active:
		next = _overcharge_beacon if _overcharge_beacon != null and is_instance_valid(_overcharge_beacon) \
			else _nearest_dark_beacon()
	var marks: Array[Dictionary] = []
	for beacon in _beacons:
		if beacon.visible:
			marks.append({"at": beacon.position, "sign": WaySigns.Mark.BEACON,
				"done": beacon.lit and beacon != next, "tint": WaySigns.BEACON_COLOR, "wanted": beacon == next})
	if _detour != null and _detour.beckons():
		marks.append({"at": _detour.position, "sign": WaySigns.Mark.FIND, "tint": _detour.tint()})
	for chest: Treasure in _treasures.shut():
		marks.append({"at": chest.position, "sign": WaySigns.Mark.CHEST, "tint": Detour.GOLD})
	if _dropped_core != null and is_instance_valid(_dropped_core):
		marks.append({"at": _dropped_core.position, "sign": WaySigns.Mark.FIND, "tint": DROPPED_CORE_TINT,
			"wanted": true})
	if _escape_active and not fight:
		var fork: bool = _fork_options.size() == 2 and _gate_b != null and is_instance_valid(_gate_b)
		for gate: Node2D in ([_gate, _gate_b] if fork else [_gate]):
			var mark: Dictionary = {"at": gate.position, "sign": WaySigns.Mark.EXIT, "wanted": true,
				"tint": WaySigns.EXIT_COLOR}
			if fork:
				# Two ways out: the colour and the name of the place say which is which.
				var place: int = _fork_options[0 if gate == _gate else 1]
				mark["tint"] = WORLD_STEPS[place]["emblem"]
				mark["name"] = tr(_place_name(place, _zone_index + 1))
			marks.append(mark)
	if fight:
		marks.append({"at": _guardian.position, "sign": WaySigns.Mark.GUARDIAN, "wanted": true,
			"tint": WaySigns.GUARDIAN_COLOR})
	var foes := PackedVector2Array()
	for spirit in _spirits:
		if is_instance_valid(spirit):
			foes.append(spirit.position)
	map.marks = marks
	map.foes = foes
	var shown: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	map.follow(_player.position, shown * get_viewport().get_visible_rect())


## Once in a player's life: the map held up large, with the way to the first fire drawn on it. The
## night waits meanwhile. It comes when nothing else has the screen, and never to a machine.
func _show_map_guide(delta: float) -> void:
	if not Journey.armed or _over or _capture_progress_frozen or Onboarding.is_done("map") \
			or not Onboarding.is_done("move") or _lessons.is_open():
		return
	if _strip_blocked() or get_tree().paused or _guardian != null or _escape_active:
		_map_guide_wait = MAP_GUIDE_WAIT
		return
	_map_guide_wait -= delta
	if _map_guide_wait > 0.0 or _nearest_dark_beacon() == null:
		return
	if not STORE_CAPTURE_BOOT.read_request().is_empty():
		_map_guide_wait = INF
		return
	_journey_tip_learned("map")
	_player.set_move_input(Vector2.ZERO)
	_stick.set_active(false)
	_pause.set_available(false)
	_hud.set_banner_suppressed(true)
	_map_guide = MapGuide.new()
	_map_guide.finished.connect(_on_map_guide_finished)
	_dialogue.add_sibling(_map_guide)
	_map_guide.open(_hud.minimap, _room, _hud.map_paper())


func _on_map_guide_finished() -> void:
	_map_guide = null
	_lessons.rest()
	_invulnerable = maxf(_invulnerable, 1.0)
	_hud.set_banner_suppressed(false)
	_stick.set_active(true)
	_pause.set_available(true)
	get_tree().paused = false


func _nearest_dark_beacon() -> Node2D:
	var best: Node2D = null
	var best_distance: float = INF
	for beacon in _beacons:
		if not beacon.visible or beacon.lit:
			continue
		var distance: float = beacon.position.distance_to(_player.position)
		if distance < best_distance:
			best = beacon
			best_distance = distance
	return best


## Pick one of the kinds currently unlocked.
##
## Recently unlocked ones appear more often. Lasting 20 minutes and still seeing only wandering
## spirits makes growth feel pointless.
func _pick_kind() -> String:
	var open: Array = []
	for entry in SPIRIT_UNLOCKS:
		if _survived >= float(entry[0]):
			open.append(str(entry[1]))
	if open.is_empty():
		return str(SPIRIT_UNLOCKS[0][1])

	# Normal composition follows terrain too. If only raids differ, most of the 32s between them is
	# the same map again.
	var preferred: Array = []
	match _encounter_kind():
		RoomKind.Encounter.CROSSFIRE:
			for path in open:
				if path in [
					"res://resources/drifter.tres",
					"res://resources/stalker.tres",
					"res://resources/swarm.tres",
					"res://resources/caster.tres",
				]:
					preferred.append(path)
		RoomKind.Encounter.CARAVAN:
			for path in open:
				if path in [
					"res://resources/weaver.tres",
					"res://resources/ember.tres",
					"res://resources/caster.tres",
				]:
					preferred.append(path)
		RoomKind.Encounter.SQUALL:
			for path in open:
				if path in [
					"res://resources/wisp.tres",
					"res://resources/drifter.tres",
					"res://resources/swarm.tres",
				]:
					preferred.append(path)
		RoomKind.Encounter.TIDE:
			for path in open:
				if path in [
					"res://resources/wisp.tres",
					"res://resources/weaver.tres",
					"res://resources/stalker.tres",
				]:
					preferred.append(path)
		RoomKind.Encounter.VIGIL:
			for path in open:
				if path in [
					"res://resources/stalker.tres",
					"res://resources/caster.tres",
					"res://resources/ember.tres",
				]:
					preferred.append(path)
	if not preferred.is_empty() and randf() < 0.64:
		return str(preferred[randi_range(0, preferred.size() - 1)])

	# Weight toward the back (later unlocks). The last three take half.
	if open.size() > 3 and randf() < 0.5:
		return str(open[randi_range(open.size() - 3, open.size() - 1)])
	return str(open[randi_range(0, open.size() - 1)])


## Farthest point from the player. Popping up in their face feels unfair.
## The first moments of a new journey, before the first place has been learned.
func _in_opening() -> bool:
	return _cycle == 1 and _zone_index == 0 and _survived < OPENING_SECONDS \
		and not _capture_progress_frozen


## Out of the dark a few steps away, ahead of the way the player is going more often than not,
## and never so near that it can touch before it has finished appearing.
func _opening_spawn() -> Vector2:
	var ahead: float = _player.facing_vector().angle()
	for attempt in 6:
		var at: Vector2 = _player.position + Vector2.from_angle(
			ahead + randf_range(-1.5, 1.5) * (1.0 + 0.2 * float(attempt))) \
			* randf_range(OPENING_NEAR, OPENING_FAR)
		var clear: Vector2 = _room.nearest_clear(_room.clamp_to_play(at), 10.0)
		if clear.distance_to(_player.position) >= OPENING_NEAR * 0.85:
			return clear
	return _farthest_spawn()


func _farthest_spawn() -> Vector2:
	var best: Vector2 = _room.nearest_clear(SPAWN_POINTS[0], 10.0)
	for point in SPAWN_POINTS:
		var candidate: Vector2 = _room.nearest_clear(point, 10.0)
		if candidate.distance_to(_player.position) > best.distance_to(_player.position):
			best = candidate
	return best


## With somebody already near, the next pack starts at the far end of the map as always. With
## nobody near it comes from just outside the picture: the walk from the far end left every new
## place empty for some fifteen seconds.
func _pack_spawn() -> Vector2:
	for spirit in _spirits:
		if is_instance_valid(spirit) \
				and spirit.position.distance_to(_player.position) < COMPANY_REACH:
			return _farthest_spawn()
	return _nearest_dark_entrance()


## A guardian comes from just outside the picture. From the far end of the map it would take
## half a minute to walk up, and the greatest fight of the night would begin with nobody there.
func _guardian_spawn() -> Vector2:
	return _nearest_dark_entrance()


## The nearest entrance that is still outside the picture.
func _nearest_dark_entrance() -> Vector2:
	var best: Vector2 = _farthest_spawn()
	for point in SPAWN_POINTS:
		var candidate: Vector2 = _room.nearest_clear(point, 10.0)
		var far: float = candidate.distance_to(_player.position)
		if far >= GUARDIAN_NEAREST and far < best.distance_to(_player.position):
			best = candidate
	return best


## Appears the moment the last beacon lights.
func _summon_guardian() -> void:
	if _guardian != null \
			or (OS.is_debug_build() and _debug_hero_direction_capture_active):
		return

	# Clear prior raid queues and already-flying caster shots so the stage is a real one-on-one.
	_raid_queue.clear()
	_clear_hostile_projectiles()
	_clear_hostile_projectiles.call_deferred()

	# Trash steps aside.
	#
	# Leave them and one guardian + four spirits rush at once. Built that way for real and died the
	# instant the last beacon lit. **Not hard — impossible.**
	#
	# Clearing the stage makes the finale a one-on-one with the guardian.
	_prune_spirits()
	for s in _spirits:
		s.retreat()
	_spirits.clear()
	# Stay quiet only while facing the guardian. **Do not freeze forever** —
	# after the kill you are alone on an empty map. Built it that way and learned.
	# Cycle 1 guarantees a 12s duel; higher cycles let trash join earlier.
	# From cycle 5 the floor drops to 3s so late bosses are never alone.
	var quiet: float = 12.0 - 2.0 * float(_cycle - 1)
	_spawn_timer = maxf(quiet, 3.0 if _cycle >= 5 else 5.0)

	_guardian = spirit_scene.instantiate()
	var guardian_path: String = _guardian_resource_path()
	var boss: SpiritKind = (load(guardian_path) as SpiritKind).duplicate()
	_analytics_guardian_started_ms = _analytics_elapsed_ms()
	_analytics_track("guardian_started", {
		"guardian": _analytics_resource_id(guardian_path),
		"terrain": _analytics_terrain_id(),
		"cycle": _cycle,
		"elapsed_ms": _analytics_guardian_started_ms,
	})
	_guardian.set_meta(GUARDIAN_KIND_SOURCE_PATH_META, guardian_path)
	_guardian.set("guardian_cycle", _cycle)
	var terrain: int = _terrain_at(_zone_index)
	_guardian.mutations = Expedition.mutations_for(_run_seed, _cycle, terrain)
	_guardian.calls_pack.connect(_on_guardian_calls_pack)
	_guardian.broken.connect(_on_guardian_broken)
	# A guardian met again is the same one, and it remembers: the numeral counts the meetings.
	var meeting: int = int(_guardian_meetings.get(terrain, 0)) + 1
	_guardian_meetings[terrain] = meeting
	_guardian_title = tr(boss.display_name) + (" " + _numeral(meeting) if meeting > 1 else "")
	if _story_is_on() and StoryNights.STORY_GUARDIANS.has(_story_night):
		_guardian_title = StoryNights.speaker_name(
			str(StoryNights.STORY_GUARDIANS[_story_night]))
	_guardian_detail = _mutation_line(_guardian.mutations)
	boss.score_value = boss.score_value * _cycle
	# Tighten the burst-damage budget ratio each cycle too. Scaling only HP lets the cap grow with
	# HP and keeps minimum kill time constant. The floor each cycle is set by
	# `guardian_budget_floor()`.
	var pressure: float = SpiritKind.cycle_pressure(_cycle)
	var budget_floor: float = SpiritKind.guardian_budget_floor(_cycle)
	boss.guardian_burst_fraction = maxf(
		boss.guardian_burst_fraction / pressure, budget_floor)
	boss.guardian_sustain_fraction = maxf(
		boss.guardian_sustain_fraction / pressure, budget_floor)
	_guardian.kind = boss
	# Stack guardian-only acceleration on the trash multiplier. Late bosses must not become a weaker
	# climax than elite trash.
	_guardian.toughness = guardian_toughness()
	# Farthest from the player. Spawning beside the last beacon means a hit the moment it lights.
	_guardian.position = _guardian_spawn()
	add_child.call_deferred(_guardian)
	_register_spirit(_guardian)
	# Listen to the guardian alone. Mixing with trash leads to messy name compares.
	_guardian.perished.connect(func(_k: SpiritKind, _at: Vector2, _elite: bool) -> void:
		# What it was throwing turns to sparks with it.
		if _bullets != null and is_instance_valid(_bullets):
			_bullets.dissolve()
		# Projectiles already in flight behind the result screen can finish the guardian.
		# Do not reopen cycle, heal, or loot panels on an ended run.
		if _over:
			return
		_guardian = null
		_finish_cycle())
	# **`materialize()` must be deferred too.** `add_child` was deferred just above, so the guardian
	# is still outside the tree and `@onready var _hitbox` has not run.
	# Calling now dies with `Invalid assignment ... on a base object of type 'Nil'`.
	# Deferred calls run in registration order, so add_child is first. Reserve both at the same moment
	# so release intro timing stays the same. The second helper discards an already-attached guardian
	# only if debug direction capture turned on in between.
	_materialize_or_discard_guardian.call_deferred(_guardian)
	# Give the name and how to dodge in one line first. It should not look like a boss that only differs
	# in HP and color — learn this terrain's rule before taking the first pattern.
	_hud.announce(tr("GUARDIAN_INTRO") % [
		_guardian_title, tr(boss.guardian_rule)], boss.boss_accent)
	_guardian_called = false
	_tell_guardian()
	_announce_guardian_meet()
	_announce_mutations.call_deferred(_guardian, boss.boss_accent)


## Roman numeral for a guardian's meeting count. Past ten it falls back to digits.
func _numeral(value: int) -> String:
	const NUMERALS: PackedStringArray = [
		"", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
	return NUMERALS[value] if value > 0 and value < NUMERALS.size() else str(value)


## "Echo, Frenzy": the names of what a guardian gained, in the language in use.
func _mutation_line(gained: Array[int]) -> String:
	var names: PackedStringArray = PackedStringArray()
	for mutation in gained:
		names.append(tr(Expedition.mutation_name_key(mutation)))
	return ", ".join(names)


## A second banner after the introduction, so a mutated guardian is named before its first pattern.
## A Moonless Trial says so.
func _announce_mutations(guardian: Node2D, accent: Color) -> void:
	if _guardian_detail.is_empty():
		return
	await get_tree().create_timer(1.7, false).timeout
	if _over or guardian != _guardian or not is_instance_valid(guardian):
		return
	var line: String = tr("GUARDIAN_MUTATIONS") % _guardian_detail
	if Expedition.is_trial(_cycle):
		line = tr("TRIAL_NAME") + "! " + line
	_hud.announce(line, accent.lerp(Color.WHITE, 0.3), 2.2)


## Summoner: the guardian calls a pack around itself, as many as the cap allows.
func _on_guardian_calls_pack(at: Vector2, count: int) -> void:
	if _over or _transitioning or _capture_progress_frozen:
		return
	_prune_spirits()
	var many: int = mini(count, maxi(spirit_cap() - _spirits.size() - _raid_queue.size(), 0))
	var start: float = randf() * TAU
	for i in many:
		var angle: float = start + TAU * float(i) / float(maxi(many, 1))
		_summon(at + Vector2.RIGHT.rotated(angle) * 58.0, "", 0.75, false)
	_hud.announce(tr("GUARDIAN_PACK"), Color(1.0, 0.72, 0.5, 1.0))
	_shake(2.0)


## First meeting per guardian per run speaks its own line; later meetings
## fall back to the generic guardian moment. Only one voice line per spawn —
## the strip has no queue and the last call wins. The line waits out a fresh
## place discovery; the banner above already named the guardian and its rule.
func _announce_guardian_meet() -> void:
	# The path as it was at its call: by now this meeting is counted, and asking again would name
	# the form it takes at the next one.
	var moment: String = "meet_" + str(_guardian.get_meta(
		GUARDIAN_KIND_SOURCE_PATH_META, _guardian_resource_path())).get_file().get_basename()
	if not _seen_guardians.has(moment) and HeroVoice.LINES.has(moment):
		_seen_guardians[moment] = true
		_say_after_discovery(moment)
		return
	_say_after_discovery("guardian")


## At half health, once per guardian, it calls two swarm escorts.
##
## Skipped while capture progress is frozen: a mid-shot summon changes
## the store frame and ejects the capture.
func _tick_guardian_call() -> void:
	if _guardian_called or _over or _transitioning or _capture_progress_frozen:
		return
	if _guardian == null or not is_instance_valid(_guardian):
		return
	# `_health` is 0 until materialize runs, so the ratio reads 0 at spawn.
	# Firing there would overwrite the first-meeting line on the same strip.
	if int(_guardian.get("_health")) <= 0:
		return
	if _guardian.get_health_ratio() >= 0.5:
		return
	_guardian_called = true
	_summon(_guardian.position + Vector2(60, 0), "res://resources/swarm.tres")
	_summon(_guardian.position + Vector2(-60, 0), "res://resources/swarm.tres")
	_say("call_dark")

	# Music changes. The ear knows the finale first.
	_select_guardian_theme()


func _materialize_or_discard_guardian(guardian: Node2D) -> void:
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		if is_instance_valid(guardian):
			guardian.queue_free()
		if _guardian == guardian:
			_guardian = null
		return
	if not is_instance_valid(guardian):
		return
	guardian.materialize()


## Dash button pressed.
##
## Direction is **wherever you are walking now.** Standing still dashes the facing way.
## Used to be the right-stick push; a button has no direction, so take it from movement.
## In survivors dash is not "where should I go" but **"I need out now,"** so
## leaving the way you were already going is the right call.
func _on_dash_pressed() -> void:
	if _over or _transitioning:
		return
	var direction: Vector2 = _stick.get_value()
	if direction.length() < 0.01:
		direction = _player.facing_vector()
	var from: Vector2 = _player.global_position
	if not _player.dash(direction):
		return
	# A new dash, a new chance: one moonstep each.
	_moonstep_spent = false
	_play_hero_sfx(SFX_DASH, 7.0, randf_range(0.95, 1.06))
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		return
	_analytics_tutorial_step("dash")
	_journey_tip_learned("dash")
	if _skills != null:
		_skills.on_dash(from, from + direction.normalized() * Player.DASH_SPEED * Player.DASH_SECONDS)
	if Relic.family_resonant(_taken, Relic.Family.STARFALL):
		_starfall_primed = true
	if Relic.family_resonant(_taken, Relic.Family.FULL_MOON):
		_full_moon_primed = true
	if Relic.family_resonant(_taken, Relic.Family.MOON_DANCE) \
			or Relic.family_evolved(_taken, Relic.Family.MOON_DANCE):
		_moon_dance_sweep(from)


## Moon Dance — scan the dash segment once. At most 40 distance checks, no standing Area2D.
func _moon_dance_sweep(from: Vector2) -> void:
	await get_tree().create_timer(0.2, false).timeout
	if _over or _transitioning or not is_inside_tree():
		return
	var to: Vector2 = _player.global_position
	var total: int = Relic.family_total(_taken, Relic.Family.MOON_DANCE)
	var evolved: bool = Relic.family_evolved(_taken, Relic.Family.MOON_DANCE)
	var damage: int = _scaled(AUX_BASE_HIT,
		(0.8 if evolved else 0.55) * pow(1.15, float(maxi(total - 2, 0)))
		* _damage_mult * _frailty() * _moonfire_damage())
	for spirit in _spirits:
		if not is_instance_valid(spirit) or not spirit.is_attackable():
			continue
		if _distance_to_segment(spirit.global_position, from, to) <= 22.0:
			Impact.strike(spirit, damage, from, Impact.Weight.SOLID)
	_player.play_moon_dance()


func _distance_to_segment(point: Vector2, from: Vector2, to: Vector2) -> float:
	var line: Vector2 = to - from
	var length_sq: float = line.length_squared()
	if length_sq <= 0.001:
		return point.distance_to(from)
	var along: float = clampf((point - from).dot(line) / length_sq, 0.0, 1.0)
	return point.distance_to(from + line * along)


func _begin_tutorial() -> void:
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		_tutorial_step = 4
		_hud.debug_unlock_capture_banner()
		_hud.set_banner_suppressed(true)
		return
	# High-rank test states are not onboarding targets.
	if _cycle != 1 or _survived > 1.0 or _over:
		_tutorial_step = 4
		# A journey continued deep in needs no lessons, but tonight still has something to say.
		_open_run_story()
		return
	# How far this run's first steps have come, for the numbers and the store pictures. What is explained
	# to a player, and when, is up to `Lessons`.
	_tutorial_step = 1 if _journey_should_teach("move") else 4
	_open_run_story()


## Open the story of a run.
##
## Only a run a person is playing: the closing conversation pauses the game, and regression scenes
## simulate loops for minutes. They skip the title, so `RunEntry` filters them. Store capture passes the
## title too, so the request file it leaves is read here directly.
func _open_run_story() -> void:
	# Only runs that entered from the title pass. Filtering by tree shape failed twice —
	# the hero-direction capture test does `get_tree().root.add_child()` then also sets
	# `current_scene` to the arena, so both checks passed.
	# See `RunEntry`.
	if not RunEntry.consume_from_title():
		return
	if not STORE_CAPTURE_BOOT.read_request().is_empty():
		return
	# The first line plays over live combat instead of a pausing dialogue.
	if not Journey.armed:
		return
	if _cycle == 1 and not _journey_opening_played:
		_open_fresh_opening()
		return
	var here: Dictionary = _journey_snapshot.get("here", {}) if _journey_resuming else {}
	if int(here.get("stage", Here.FIGHT)) == Here.REWARD:
		# The night is over and still has its last word. The next one opens once the choice is made.
		_story_night = Chronicle.tonight()
		_story_end_due = int(here.get("story_end", 0))
		_story_start_due = true
		return
	_open_night()


# --- lessons --------------------------------------------------------------------

## Ask for the lesson about something that has just been met. Only a player is taught: tests and store
## pictures meet the night as it is. `spots` says what to light; without it `_lesson_spots()` knows.
func _teach(key: String, spots: Callable = Callable(), press: Callable = Callable()) -> void:
	if not Journey.armed or _over or _capture_progress_frozen or Onboarding.is_done(key):
		return
	# Whoever comes back deep into a journey knows how to walk, but not what is new in a fight.
	if key in Onboarding.KEYS and key not in Lessons.FOR_ALL and _cycle > Lessons.BASICS_UNTIL:
		return
	if key in Lessons.LATER and _lit_count == 0 and _cycle == 1:
		return
	# What circles comes first, then what all of it together can do. The six are kept until then.
	if key == "unleash" and not Onboarding.is_done("blade"):
		return
	_lessons.want(key, spots if spots.is_valid() else _lesson_spots.bind(key), press)


## Where the bodies of `things` are on the screen, for a pool of light. Those out of sight are left out.
func _lit(things: Array, wide: float, tall: float) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var sight: Rect2 = get_viewport().get_visible_rect().grow(-26.0)
	for thing: Variant in things:
		if not is_instance_valid(thing) or (thing as Node).is_queued_for_deletion():
			continue
		var feet: Vector2 = get_viewport().get_canvas_transform() * (thing as Node2D).global_position
		if sight.has_point(feet):
			rects.append(Rect2(feet - Vector2(wide * 0.5, tall * 0.86), Vector2(wide, tall)))
	return rects


## What each lesson is about, where it is right now. An empty list says that it is gone.
func _lesson_spots(key: String) -> Array[Rect2]:
	var hero: Array[Rect2] = [_hero_seen()]
	match key:
		"auto":
			return _lit([_nearest_in(200.0)], 46.0, 60.0)
		"dash":
			return [_dash_button.get_global_rect()]
		"beacon":
			return _lit([_nearest_dark_beacon()], 74.0, 96.0)
		"gate":
			return [_hud.map_paper()] if _escape_active else [] as Array[Rect2]
		"heart":
			return [_hud.hearts_seen()]
		"ember":
			var embers: Array[Rect2] = _lit([_nearest_of("moon_embers", 130.0)], 34.0, 40.0)
			# Picked up before there was time for it: then it is in the gauge.
			if not embers.is_empty() or _moonfire_charge > 0.0:
				embers.append(_hud.embers_seen())
			return embers
		"core":
			var cores: Array[Rect2] = _lit([_nearest_of("missile_cores", 170.0)], 40.0, 46.0)
			if not cores.is_empty() or _missile_power > 0:
				cores.append(_hud.fireworks_seen())
			return cores
		"chest":
			return _lit([_nearest_chest(230.0)], 52.0, 50.0)
		"blade":
			if _ring == null or not is_instance_valid(_ring) or _ring.away or _ring.forged <= 0:
				return []
			return [_hero_seen().grow_individual(30.0, 6.0, 30.0, 12.0), _finisher_button.get_global_rect()]
		"unleash":
			return [_finisher_button.get_global_rect(), _hero_seen().grow_individual(30.0, 6.0, 30.0, 12.0)] \
				if _finisher.is_ready() else [] as Array[Rect2]
		"guardian", "break":
			return _lit([_guardian], 116.0, 132.0) if _guardian != null else [] as Array[Rect2]
	return hero


## The nearest chest that is still shut, small or large.
func _nearest_chest(reach: float) -> Node2D:
	var chest: Node2D = null
	for one: Treasure in _treasures.shut():
		if one.position.distance_to(_player.position) < reach:
			reach = one.position.distance_to(_player.position)
			chest = one
	if _detour.beckons() and _detour.kind == Detour.Kind.CHEST \
			and _detour.position.distance_to(_player.position) < reach:
		chest = _detour
	return chest


func _nearest_of(group: StringName, reach: float) -> Node2D:
	var best: Node2D = null
	var least: float = reach
	for thing: Node in get_tree().get_nodes_in_group(group):
		var far: float = (thing as Node2D).global_position.distance_to(_player.global_position)
		if far < least and not thing.is_queued_for_deletion():
			least = far
			best = thing
	return best


## What is learned by walking into it: the arena looks round for whatever has not been explained yet.
func _look_for_lessons() -> void:
	if not Journey.armed or Onboarding.all_tips_done():
		return
	if _finisher.pieces() > 0:
		_teach("blade")
	if _finisher.is_ready():
		_teach("unleash", Callable(), _on_finisher_pressed)
	if not Onboarding.is_done("chest") and _nearest_chest(190.0) != null:
		_teach("chest")
	if _cycle > Lessons.BASICS_UNTIL:
		return
	_teach("move")
	# One thing after the other: who is near, then how to get away from them.
	if not Onboarding.is_done("auto"):
		if _nearest_in(150.0) != null:
			_teach("auto")
	elif not Onboarding.is_done("dash") and _nearest_in(84.0) != null:
		_teach("dash", Callable(), _on_dash_pressed)
	if not Onboarding.is_done("beacon"):
		var beacon: Node2D = _nearest_dark_beacon()
		if beacon != null and beacon.position.distance_to(_player.position) < BEACON_HINT_RADIUS:
			_teach("beacon")
	if not Onboarding.is_done("ember") and _nearest_of("moon_embers", 110.0) != null:
		_teach("ember")
	if not Onboarding.is_done("core") and (_missile_power > 0 or _nearest_of("missile_cores", 150.0) != null):
		_teach("core")
	if _escape_active:
		_teach("gate")


func _tick_lessons(delta: float) -> void:
	if _guardian != null and is_instance_valid(_guardian) and not Onboarding.is_done("guardian") \
			and not _lit([_guardian], 1.0, 1.0).is_empty():
		_teach("guardian")
	_look_for_lessons()
	var free: bool = not (_over or _strip_blocked() or get_tree().paused or _storm_blows()
		or _capture_progress_frozen or _map_guide != null)
	var key: String = _lessons.tick(delta, free)
	if not key.is_empty():
		_open_lesson(key)


## The night stands still until the slip is put away, and goes on from the same moment.
func _open_lesson(key: String) -> void:
	if not STORE_CAPTURE_BOOT.read_request().is_empty():
		_lessons.clear()
		return
	_lesson_was_paused = get_tree().paused
	if not _lesson_was_paused:
		_player.set_move_input(Vector2.ZERO)
		_stick.set_active(false)
		_pause.set_available(false)
		_hud.set_banner_suppressed(true)
		get_tree().paused = true
	var hero: Hero = _hero_for_run()
	var guard: String = StageShots.GUARDS[hero.attack_profile]
	_lessons.show(key, _dialogue, guard, StageShots.GUARD_TONES.get(guard, hero.projectile_primary))


## Over the cards, as soon as they lie where they belong.
func _explain_gifts() -> void:
	await get_tree().create_timer(0.35, true).timeout
	if not _relic.visible or _over or _lessons.is_open():
		return
	_teach("gift", func() -> Array[Rect2]: return [_relic.cards_seen()])
	if _lessons.is_waiting("gift"):
		_open_lesson("gift")


func _on_lesson_closed(key: String) -> void:
	if _lesson_was_paused:
		return
	_hud.set_banner_suppressed(false)
	_stick.set_active(true)
	_pause.set_available(true)
	get_tree().paused = false
	# The thumb was off the glass. Nobody is hit while it finds its way back.
	_invulnerable = maxf(_invulnerable, 1.0)
	if key == "move":
		# A few steps to try it, then where to.
		_map_guide_wait = 2.0


func _open_lesson_book() -> void:
	_pause.set_overlay_visible(false)
	_lesson_book = LessonBook.new()
	var hero: Hero = _hero_for_run()
	_lesson_book.guard = StageShots.GUARDS[hero.attack_profile]
	_lesson_book.tone = StageShots.GUARD_TONES.get(_lesson_book.guard, hero.projectile_primary)
	_lesson_book.closed.connect(func() -> void:
		_lesson_book = null
		_pause.set_overlay_visible(true))
	_dialogue.add_sibling(_lesson_book)


func _tick_tutorial() -> void:
	if _tutorial_step != 1:
		return
	if _player.position.distance_to(_tutorial_origin) < 28.0:
		return
	_tutorial_step = 2
	_analytics_tutorial_step("move")


## Contact with a spirit. Screen flashes red and one heart drops.
##
## Lesson 8 only flashed. Health and game over landed in Lesson 9; heart display in Lesson 10.
func _on_player_hit(from_position: Vector2) -> void:
	if _over or _invulnerable > 0.0:
		return
	if not _moonstep_spent and _player.dash_age() <= MOONSTEP_WINDOW:
		_moonstep(from_position)
		return
	# Moon Dance only slips contact for the short dash window. It does not clear shots or grant long i-frames.
	if Relic.family_evolved(_taken, Relic.Family.MOON_DANCE) and _player.is_dashing():
		return
	_invulnerable = _invulnerable_time
	_player.knock_back(from_position)
	_shake(3.0, _player.global_position - from_position)
	Haptics.play(Haptics.THUMP, 0.9)
	if _shielded:
		return
	# Moon Ward: the bubble takes this one.
	if _skills != null and _skills.absorb_hit():
		_hud.announce(tr("SKILL_WARD_HOLDS"), Color(0.72, 0.92, 1.0, 1.0))
		_shake(2.0)
		return
	_play_hero_sfx(SFX_HURT)
	_set_health(_health - Expedition.hit_weight(_cycle))
	_teach("heart")
	_eject_missile_power()
	_weave.spill()
	# One mistake is one heart: what flies near goes out with it, and the hero steps on in clear air.
	if _bullets != null and is_instance_valid(_bullets):
		_bullets.take_near(_player.global_position, HIT_CLEARS, 0)
	if _skills != null:
		_skills.on_player_hit(_player.global_position)
	if _health <= 0 and not _stand_again():
		_finish(false)

	if _flash != null and _flash.is_valid():
		_flash.kill()
	_hit_flash.modulate.a = 1.0
	_flash = create_tween()
	_flash.tween_property(_hit_flash, "modulate:a", 0.0, HIT_FLASH_SECONDS)


## Pass the fill a beacon reported to the ring under the player's feet.
##
## Standing between two beacons fills both. Show the one **filled the most.**
func _on_beacon_charge_changed(_beacon: Node2D, _ratio: float) -> void:
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		_player.set_charge(0.0)
		return
	var top: float = 0.0
	for beacon in _beacons:
		top = maxf(top, beacon.get_charge())
	_player.set_charge(top)


## Charge complete still does not raise the progress count yet. Lock the move finger and only after
## the modal picks stable lighting or overcharge does a real `ignite()` fire once.
func _on_beacon_charge_completed(beacon: Node2D) -> void:
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		beacon.ignite()
		return
	if _over or _transitioning or _pending_beacon_choice != null \
			or _overcharge_beacon != null or not is_instance_valid(beacon):
		if is_instance_valid(beacon):
			beacon.freeze()
		return
	var active_index: int = clampi(_zone_index, 0, _beacons.size() - 1)
	if not beacon.visible or beacon != _beacons[active_index]:
		beacon.freeze()
		return

	_pending_beacon_choice = beacon
	_player.set_charge(0.0)
	_open_beacon_choice()


## The choice at a full beacon. It gives back the pause it found, so it never opens over another panel:
## with a gift still up it would give back a pause that nobody ends.
func _open_beacon_choice() -> void:
	var beacon: Node2D = _pending_beacon_choice
	if beacon == null or not is_instance_valid(beacon) or _over or _run_choice.visible \
			or _relic.visible or get_tree().paused:
		return
	_player.set_move_input(Vector2.ZERO)
	_stick.set_active(false)
	_pause.set_available(false)
	_run_choice.open_beacon(
		beacon, _overcharge_successes, _overcharge_core_available())


func _on_run_choice_made(
		mode: RunChoicePanel.Mode,
		choice: RunChoicePanel.Choice,
		context: Variant) -> void:
	if mode == RunChoicePanel.Mode.BEACON:
		var beacon: Node2D = context as Node2D
		if beacon == null or not is_instance_valid(beacon) \
				or beacon != _pending_beacon_choice or _over:
			_pending_beacon_choice = null
			_restore_run_controls()
			return
		_pending_beacon_choice = null
		var beacon_mode: String = "overcharge" \
			if choice == RunChoicePanel.Choice.RIGHT else "normal"
		_analytics_track("beacon_choice", {
			"beacon": clampi(_beacons.find(beacon) + 1, 1, 9),
			"cycle": _cycle,
			"terrain": _analytics_terrain_id(),
			"mode": beacon_mode,
			"elapsed_ms": _analytics_elapsed_ms(),
		})
		_restore_run_controls()
		if choice == RunChoicePanel.Choice.RIGHT:
			_begin_overcharge(beacon)
		else:
			beacon.set_meta(&"_analytics_beacon_mode", "normal")
			beacon.ignite()
		return

	if mode != RunChoicePanel.Mode.CYCLE or not _cycle_decision_queued \
			or int(context) != _completed_cycle or _over:
		return
	_cycle_decision_queued = false
	_analytics_track("cycle_decision", {
		"choice": "cashout" if choice == RunChoicePanel.Choice.LEFT else "continue",
		"cycle": _completed_cycle,
		"overcharges": _completed_cycle_overcharges,
		"elapsed_ms": _analytics_elapsed_ms(),
	})
	if choice == RunChoicePanel.Choice.LEFT:
		# Cashout banks the completed cycle and seals the next gate, so the
		# journey continues there. The result below settles nothing twice.
		_journey_checkpoint(true)
		_finish(true)
		return
	# Carrying on seals the same gate and banks the same delta; only the run
	# continues instead of ending.
	_journey_checkpoint(true)
	_restore_run_controls()
	_announce_world_rule()
	_announce_depth_rule()
	_flush_night_start.call_deferred()


func _restore_run_controls() -> void:
	if _over or _transitioning:
		return
	_stick.set_active(true)
	_pause.set_available(true)


## A small boss fight holding the beacon for 6.5s. Briefly pause the normal spawn clock and send
## only two terrain-specific formations so the choice's risk reads.
func _begin_overcharge(beacon: Node2D) -> void:
	if _over or not is_instance_valid(beacon) or not beacon.begin_overcharge():
		if is_instance_valid(beacon) and not beacon.lit:
			beacon.ignite()
		return
	_overcharge_beacon = beacon
	beacon.set_meta(&"_analytics_beacon_mode", "overcharge")
	_overcharge_progress = 0.0
	_analytics_overcharge_started_ms = _analytics_elapsed_ms()
	_overcharge_abandon_left = OVERCHARGE_ABANDON_GRACE
	_overcharge_second_wave_sent = false
	_player.set_charge_overcharge(true)
	_player.set_charge(0.01)
	_raid_queue.clear()
	_queue_overcharge_wave(false)
	_hud.announce(tr("OVERCHARGE_STARTED"), Color(0.78, 0.58, 1.0, 1), 2.4)
	_shake(2.4)


## Past the official win circles of night rain fall for as long as the run lasts, thicker every depth
## and thicker the longer one place is held. Never while something else has the screen.
func _tick_night_rain(delta: float) -> void:
	if _over or _capture_progress_frozen or _fall_left > 0.0 or _escape_active:
		return
	for at in _night_rain.tick(delta, _cycle, _zone_serial, _player.global_position):
		var drop: GroundBurst = GroundBurst.mark(_player.get_parent(), _room.clamp_to_play(at),
			Expedition.rain_radius(_cycle), NightRain.FUSE, NightRain.COLOR,
			_player, _on_player_hit)
		if drop != null:
			drop.shape = "burr"


## What the new depth takes from you, said once when it changes: the first rain, and each
## time a hit starts to cost another heart.
func _announce_depth_rule() -> void:
	if _over:
		return
	var weight: int = Expedition.hit_weight(_cycle)
	if Expedition.depth(_cycle) == 1:
		_hud.announce(tr("DEPTH_RAIN"), NightRain.COLOR, 3.4)
	elif weight > Expedition.hit_weight(_cycle - 1):
		_hud.announce(tr("DEPTH_HIT_WEIGHT") % weight, NightRain.COLOR, 3.4)


func _tick_overcharge(delta: float) -> void:
	if _overcharge_beacon == null:
		return
	if not is_instance_valid(_overcharge_beacon) \
			or not _overcharge_beacon.is_overcharging():
		_finish_overcharge(false)
		return
	var distance: float = _player.global_position.distance_to(
		_overcharge_beacon.global_position)
	if distance <= OVERCHARGE_RADIUS:
		_overcharge_progress += delta / OVERCHARGE_SECONDS
		_overcharge_abandon_left = OVERCHARGE_ABANDON_GRACE
	else:
		_overcharge_progress -= delta / OVERCHARGE_SECONDS * OVERCHARGE_DECAY_SCALE
		if distance > OVERCHARGE_ABANDON_RADIUS:
			_overcharge_abandon_left -= delta
		else:
			_overcharge_abandon_left = minf(
				_overcharge_abandon_left + delta, OVERCHARGE_ABANDON_GRACE)
	_overcharge_progress = clampf(_overcharge_progress, 0.0, 1.0)
	_player.set_charge(_overcharge_progress)

	if not _overcharge_second_wave_sent \
			and _overcharge_progress >= OVERCHARGE_WAVE_AT:
		_overcharge_second_wave_sent = true
		_queue_overcharge_wave(true)
	if _overcharge_abandon_left <= 0.0:
		_finish_overcharge(false, true)
	elif _overcharge_progress >= 1.0:
		_finish_overcharge(true)


func _queue_overcharge_wave(second_wave: bool) -> void:
	_prune_spirits()
	var available: int = spirit_cap() - _spirits.size() - _raid_queue.size()
	var many: int = mini(
		OVERCHARGE_BASE_WAVE + (_cycle - 1) + (1 if second_wave else 0),
		maxi(available, 0))
	if many <= 0:
		return
	match _encounter_kind():
		RoomKind.Encounter.CROSSFIRE:
			_queue_crossfire(many)
		RoomKind.Encounter.CARAVAN:
			_queue_caravan(many)
		RoomKind.Encounter.SQUALL:
			_queue_squall(many)
		RoomKind.Encounter.TIDE:
			_queue_tide(many)
		RoomKind.Encounter.VIGIL:
			_queue_vigil(many)
		_:
			_queue_ambush(many)
	_raid_spawn_left = 0.0


func _finish_overcharge(success: bool, abandoned: bool = false) -> void:
	var beacon: Node2D = _overcharge_beacon
	var outcome: String = "success" if success \
		else ("abandoned" if abandoned else "failed")
	_overcharge_beacon = null
	_overcharge_progress = 0.0
	_overcharge_abandon_left = 0.0
	_overcharge_second_wave_sent = false
	_player.set_charge(0.0)
	_player.set_charge_overcharge(false)
	if not is_instance_valid(beacon):
		_analytics_track_overcharge_resolution(outcome, "none")
		return
	var core_granted: bool = false
	var reward: String = "none"
	if success:
		_overcharge_successes += 1
		_gain_moonfire(BEACON_CHARGE)
		core_granted = _grant_overcharge_core(beacon.position)
		reward = "core" if core_granted else "growth"
		_gain_progress(false)
		_play_reward_sfx(SFX_OVERCHARGE)
		_shake(4.0)
	_analytics_track_overcharge_resolution(outcome, reward)
	beacon.resolve_overcharge()
	# The third beacon's following guardian guide matters more. Leave overcharge outcomes as the last
	# banner only on the first two beacons.
	if _lit_count < _beacons.size():
		if success:
			var success_copy: String = tr(
				"OVERCHARGE_SUCCEEDED" if core_granted \
				else "OVERCHARGE_SUCCEEDED_MAX")
			if success_copy.contains("%d"):
				success_copy %= [_overcharge_successes, _beacons.size()]
			_hud.announce(
				success_copy,
				Color(1.0, 0.78, 0.36, 1), 2.6)
		else:
			_hud.announce(
				tr("OVERCHARGE_FAILED"), Color(1.0, 0.5, 0.48, 1), 2.2)


func _overcharge_core_available() -> bool:
	return _overcharge_reward_power() >= 0


## Re-count cores already complete and waiting in current progress by per-rank threshold.
##
## Regular cores keep the difficulty of the next power to collect; ejected cores keep the difficulty
## of the original recoverable power. If reserved cores already fill max power, modal and grant both
## return to growth; otherwise return the exact threshold rank of the next one core.
func _overcharge_reward_power() -> int:
	var committed: int = _missile_power + _regular_cores_outstanding
	if committed >= MissileProgression.MAX_POWER:
		return -1
	var base_power: int = _missile_threshold_power() + _regular_cores_outstanding
	var remaining: int = maxi(_missile_progress, 0)
	var queued: int = 0
	while committed + queued < MissileProgression.MAX_POWER:
		var queued_power: int = clampi(
			base_power + queued, 0, MissileProgression.MAX_POWER - 1)
		var needed: int = MissileProgression.threshold(queued_power)
		if remaining < needed:
			break
		remaining -= needed
		queued += 1
	if committed + queued >= MissileProgression.MAX_POWER:
		return -1
	return clampi(
		base_power + queued, 0, MissileProgression.MAX_POWER - 1)


func _grant_overcharge_core(at: Vector2) -> bool:
	# A floor ejected core is lost power and not yet recovered. Counting this state as max power
	# silently drops overcharge rewards. Treat only live power and already-earned regular cores as
	# confirmed power; when an ejected core frees its slot, the backlog below
	# comes out as a regular core.
	var reward_power: int = _overcharge_reward_power()
	if reward_power < 0:
		return false
	_missile_progress += MissileProgression.threshold(reward_power)
	_try_drop_missile_core(at)
	_refresh_missile_hud()
	return true


## Beacon heal checks whether this cycle already received it — not which beacon it was.
## Separated from signal handling so the once-per-cycle combat rule can be tested without side effects.
func _try_apply_beacon_heal() -> bool:
	if _beacon_healed_cycle == _cycle:
		return false
	# As the copy says, the cycle's first beacon spends the chance. Record it even if HP was full at
	# the first beacon or no relic is held yet. Do not create a hidden rule that defers the heal to a
	# second beacon after picking a relic or taking intentional damage.
	_beacon_healed_cycle = _cycle
	if _beacon_heal <= 0:
		return false
	if _health >= _max_health:
		return false
	_set_health(_health + _beacon_heal)
	return true


func _on_beacon_lit_changed(beacon: Node2D, is_lit: bool) -> void:
	if OS.is_debug_build() and _debug_hero_direction_capture_active:
		if is_lit:
			beacon.reset()
		beacon.freeze()
		return
	if not is_lit and beacon.has_meta(&"_ignore_hidden_reset_signal"):
		# Paired signal from the defensive reset below. It pairs with a true that was never counted, so
		# do not subtract it from the progress count either.
		beacon.remove_meta(&"_ignore_hidden_reset_signal")
		return
	if is_lit and not beacon.visible:
		# Do not raise progress when a debug/deferred signal lights a hidden next-terrain beacon.
		beacon.set_meta(&"_ignore_hidden_reset_signal", true)
		beacon.reset.call_deferred()
		beacon.set_active.call_deferred(false)
		return
	_lit_count += 1 if is_lit else -1
	_lit_count = clampi(_lit_count, 0, _beacons.size())

	# Raise the night tint by how many are lit. Which index lit does not matter.
	_hud.set_beacons(_lit_count, _beacons.size())

	if is_lit:
		var beacon_mode: String = str(beacon.get_meta(
			&"_analytics_beacon_mode", "normal"))
		beacon.remove_meta(&"_analytics_beacon_mode")
		_analytics_total_beacons += 1
		_analytics_track("beacon_lit", {
			"beacon": clampi(_beacons.find(beacon) + 1, 1, 9),
			"cycle": _cycle,
			"terrain": _analytics_terrain_id(),
			"mode": beacon_mode,
			"elapsed_ms": _analytics_elapsed_ms(),
		})
		_analytics_tutorial_step("beacon")
		_journey_tip_learned("beacon")
		if _tutorial_step < 4:
			_tutorial_step = 4
		_try_apply_beacon_heal()
		_player.cheer()
		# The moment a zone paints one step. The first restoration of a place
		# in this run speaks its memory instead of the routine beacon line —
		# the strip holds one line, so the discovery wins and the beacon
		# moment stays unspent for the next beacon.
		if _restore_place():
			_tell_beacon()
		else:
			if _tell_beacon():
				pass
			elif _lit_count >= _beacons.size():
				_say("beacon_last")
			elif _lit_count == 1:
				_say("beacon_first")
			else:
				_say("beacon_mid")

		if _lit_count >= _beacons.size():
			# The reward for hunting turns into combat power immediately. It stays on until the guardian
			# falls, so time spent finding a far-spawned boss is not a loss.
			_escape_active = false
			_gate.close()
			_activate_moonfire(true, false)
			_summon_guardian()
		else:
			var extended_moonfire: bool = _moonfire_on and not _moonfire_locked
			if extended_moonfire:
				_moonfire_left += BEACON_MOONFIRE_EXTENSION
				_hud.set_moonfire(_moonfire_left / MOONFIRE_SECONDS, true, false)
			else:
				_gain_moonfire(BEACON_CHARGE)
			_open_escape(extended_moonfire)

		_learn(Vault.BEACON_LESSON)
		_journey_keep_place(true)

	# First beacon is blue dawn, second sunrise, third day. Not just exposure — color temperature
	# must shift too or night does not look like it actually passed.
	_apply_time_tone()


## Light this zone's memory motif. Returns true when the restoration also
## spoke the place's discovery line.
##
## The motif always lights — a repeated terrain in this run, or a place the
## chronicle already holds, still shows its restoration. Only the line is
## once per run. The chronicle entry is recorded at restore time, not at
## speak time: a suppressed line still leaves its record behind.
func _restore_place() -> bool:
	var terrain: int = _terrain_at(_zone_index)
	if _motif != null and is_instance_valid(_motif):
		_motif.set_lit(true)
	var entry: String = PlaceMemory.chronicle_id(terrain)
	if not entry.is_empty() and not _over and not _capture_progress_frozen:
		Chronicle.mark(entry)
	return _maybe_show_place_memory(terrain)


## Speak this terrain's memory once per run. Returns true when it played.
##
## Never during a modal, a transition, or capture: the strip is nonblocking,
## but a line that lands on a choice, a wipe, or a store shot is still noise.
## A suppressed discovery is queued, never marked seen: it plays when the
## screen is quiet again, and its chronicle entry was already recorded at
## restore time.
func _maybe_show_place_memory(terrain: int) -> bool:
	var id: String = PlaceMemory.terrain_id(terrain)
	if id.is_empty() or _places_seen_run.has(id):
		return false
	if _over:
		return false
	if _voice_panel == null or not is_instance_valid(_voice_panel):
		return false
	if _capture_progress_frozen or _strip_blocked():
		if not _places_pending.has(terrain):
			_places_pending.append(terrain)
		_schedule_strip_flush()
		return false
	_places_seen_run[id] = true
	_say(PlaceMemory.moment(terrain))
	if not _places_pending.is_empty():
		_schedule_strip_flush()
	return true


## The pause screen carries the immediate story objective, refreshed every
## time it opens so the counts are never stale.
func _on_pause_changed(paused: bool) -> void:
	if paused:
		_pause.set_objective(_objective_text())
		_journey_keep_place()


func _objective_text() -> String:
	var where: String = tr("HUD_WAVE") % _cycle \
		if _cycle <= Expedition.OFFICIAL_WIN_CYCLE \
		else tr("HUD_DEPTH") % Expedition.depth(_cycle)
	var road: String = tr("OBJECTIVE_ROAD")
	if _story_night > 0:
		var asked: String = StoryNights.open_question(Chronicle.nights_done())
		if not asked.is_empty():
			road = tr("OPEN_QUESTION") + ": " + asked
	return "%s\n%s, %s" % [
		road, where,
		tr("OBJECTIVE_PLACES") % _places_seen_run.size()]
