extends Control

## On-screen info. Health, beacon count, time survived.
##
## HUD **decides nothing.** It only draws values the arena reports.
## Whether health 0 ends the run is the arena's call.

## The objective, drawn: a cold brazier per beacon, a lit one once it burns.
## Three glyphs read at a glance in a fight where "Beacons 2/3" needs a read.
const BEACON_ON: Texture2D = preload("res://assets/custom/ui/menu/beacon_on.png")
const BEACON_OFF: Texture2D = preload("res://assets/custom/ui/menu/beacon_off.png")
## Pop played on a brazier the moment it lights.
const BEACON_POP_SECONDS: float = 0.32

@onready var _beacons: Label = $RightPanel/Row/Beacons
@onready var _time: Label = $RightPanel/Row/Time
@onready var _kills: Label = $RightPanel/Row/Kills
@onready var _level: Label = $RightPanel/Row/Level
@onready var _rank: Label = $RightPanel/Row/Rank
@onready var _beacons_label: Label = $RightPanel/Row/Beacons
@onready var _beacon_row: HBoxContainer = $RightPanel/Row/BeaconIcons
var _beacon_icons: Array[TextureRect] = []
@onready var _relics: HBoxContainer = $LeftPanel/Stack/Relics
@onready var _banner: Label = $Banner
@onready var _boss: Control = $Boss
@onready var _boss_fill: Control = $Boss/Fill
@onready var _boss_name: Label = $Boss/Name
@onready var _combo: Label = $Combo
@onready var _moonfire_label: Label = $LeftPanel/Stack/MoonfireRow/Label
@onready var _world: Label = $World
@onready var _evolution: Label = $LeftPanel/Stack/Evolution
## The face, the lanterns, the notches and the seal in the corner on the left.
@onready var hero_tag := HeroTag.new()
@onready var _moonfire_gauge := MoonfireGauge.new()
@onready var _missile_fuse := FuseRow.new()
## The paper in the corner on the right, and the map drawn on it, under the name of the place.
const MAP_TOP: float = 24.0
## The line at the foot of the paper: its lettering, how small it may get, the size of a brazier
## beside it, and the bare paper left at both ends.
const FOOT_FONT: int = 12
const FOOT_LEAST: int = 8
const BRAZIER: Vector2 = Vector2(15.0, 17.0)
const FOOT_MARGIN: float = 10.0
@onready var _sheet := MapSheet.new()
@onready var minimap := Minimap.new()
@onready var _missile_power: Label = $LeftPanel/Stack/MissilePower
@onready var _missile_recovery: Label = $LeftPanel/Stack/MissileRecovery

## Language changes need a redraw, so the last values are kept.
var _lit: int = 0
## False until the arena has sent its first beacon count, so the initial
## "0 lit" state does not play a pop.
var _beacons_ready: bool = false
var _total: int = 0
var _kill_count: int = 0
var _kills_room: String = "    000"
var _cycle: int = 1
var _moonfire_ratio: float = 0.0
var _moonfire_active: bool = false
var _moonfire_locked: bool = false
var _moonfire_initialized: bool = false
var _moonfire_fill_step: int = -1
var _world_key: String = "WORLD_FOREST"
var _time_key: String = "TIME_NIGHT"
var _omen_keys: Array[String] = []
var _boss_detail: Label = null
var _evolution_family: Relic.Family = Relic.Family.NONE
var _evolution_progress: int = 0
var _evolution_tier: int = 0
var _evolution_at: int = Relic.DEFAULT_EVOLVE_AT
var _missile_level: int = 0
var _missile_max: int = 8
var _missile_progress: int = 0
var _missile_needed: int = 2
var _missile_waiting: bool = false
var _recovery_active: bool = false
var _recovery_seconds: float = 0.0
var _recovery_whole: int = -1
var _recovery_direction: Vector2 = Vector2.UP
var _combo_count: int = 0
var _whole_seconds: int = -1
## Source list so already-picked relic chips retranslate on a language change.
var _relic_items: Array = []
## One current tween so a new banner is not killed by the previous one's exit tween.
var _banner_tween: Tween = null
var _banner_suppressed: bool = false
var _banner_ink: Control = null
var _banner_visible_before_suppression: bool = false
## Freeze the banner only while store device capture reads a verified frame.
## Only an Arena on a debug APK that consumed an explicit request file can turn this on.
var _debug_capture_banner_locked: bool = false
## One-time reminder offer chip under the banner. Built on demand so the
## combat HUD carries no extra node until the first receipt offers one.
var _offer_button: WorldButton = null
var _offer_callback: Callable = Callable()

## Lines that only speak when there is news, and are gone again after.
##
## The screen of a fight used to hold nine lines of letters at once, and nothing in it read. Now the
## things themselves show how they stand: lanterns, a fuse, a pot of fire. The words come up for a
## moment when something changes and leave the field to the bullets.
const QUIET_HOLD_SECONDS: float = 2.2
const QUIET_REST_ALPHA: float = 0.0
const QUIET_FADE_SPEED: float = 2.6

## `Label -> seconds of full brightness left`.
var _quiet_hold: Dictionary = {}
## How much is left of a corner while the hero stands behind it, and how near is near.
const THIN: float = 0.25
const WAY_ROOM: float = 14.0
## `Label -> the text it last showed`, so a setter called every frame with the
## same value does not read as a change.
var _quiet_text: Dictionary = {}


## Start the secondary lines at rest so the first frame is already calm.
func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR
	add_to_group("moonlit_hud")
	add_child(_sheet)
	move_child(_sheet, 0)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_sheet.offset_left = -8.0 - MapSheet.WIDE
	_sheet.offset_right = -8.0
	_sheet.offset_top = 4.0
	add_child(minimap)
	minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left = -8.0 - (MapSheet.WIDE + Minimap.WIDE) * 0.5
	minimap.offset_right = minimap.offset_left + Minimap.WIDE
	_lay_out_map(1)
	add_child(_moonfire_gauge)
	_moonfire_gauge.position = Vector2(8.0, 56.0)
	add_child(hero_tag)
	hero_tag.position = Vector2(2.0, 4.0)
	_relics.add_sibling(_missile_fuse)
	_kills.draw.connect(func() -> void:
		var big: float = float(_kills.get_theme_font_size("font_size")) / float(FOOT_FONT)
		Cutout.spirit(_kills.get_canvas_item(), Vector2(6.0 * big, _kills.size.y * 0.5), big))
	add_child(_cut)
	set_finisher(0, 0.0)
	_cut.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_cut.position.y = size.y * 0.5 - 2.0
	_evolution.visible = false
	for label in _quiet_labels():
		_quiet_text[label] = label.text
		_quiet_hold[label] = 0.0
		label.modulate.a = QUIET_REST_ALPHA


## The paper is as tall as what is on it: the name of the place and its omens, the map, the foot.
func _lay_out_map(lines: int) -> void:
	var top: float = MAP_TOP + 12.0 * float(lines - 1)
	minimap.offset_top = top
	minimap.offset_bottom = top + Minimap.TALL
	var panel: Control = $RightPanel
	panel.offset_top = top + Minimap.TALL + 1.0
	panel.offset_bottom = panel.offset_top + 18.0
	_sheet.offset_bottom = panel.offset_bottom + 2.0


## Where the small map lies on the screen, for the pointers that must not count on what is behind it.
func map_paper() -> Rect2:
	return _sheet.get_global_rect()


## The camera stops at the edge of the map and the hero walks on, right under the paper in a corner.
## Whoever stands there has to be seen, and what comes at them too. `body` is the hero on the screen.
func make_way(body: Rect2, delta: float, buttons: Array[Control] = []) -> void:
	var map: bool = _sheet.get_global_rect().grow(WAY_ROOM).intersects(body)
	for part: CanvasItem in [_sheet, minimap, $RightPanel]:
		_thin(part, map, delta)
	for part: Control in [hero_tag, $LeftPanel, _moonfire_gauge]:
		_thin(part, part.is_visible_in_tree() and part.get_global_rect().grow(WAY_ROOM).intersects(body), delta)
	for button: Control in buttons:
		button.self_modulate.a = move_toward(button.self_modulate.a,
			THIN if button.get_global_rect().intersects(body) else 1.0, delta * 5.0)


func _thin(part: CanvasItem, covers: bool, delta: float) -> void:
	part.modulate.a = move_toward(part.modulate.a, THIN if covers else 1.0, delta * 5.0)


## The hero whose face looks out of the corner.
func set_hero(id: String) -> void:
	hero_tag.show_hero(id)


## The lines that come and go.
func _quiet_labels() -> Array[Label]:
	return [_evolution, _missile_power, _moonfire_label] as Array[Label]


## Pop a line to full if its rendered text actually changed.
##
## Compare the text, not the call. `set_missile_recovery()` runs every frame
## while a recovery ticks, and `_notification()` replays every setter on a
## language change; neither is news on its own.
func _mark_quiet(label: Label) -> void:
	if label == null:
		return
	if _quiet_text.get(label, "") == label.text:
		return
	_quiet_text[label] = label.text
	_quiet_hold[label] = QUIET_HOLD_SECONDS
	label.modulate.a = 1.0


func _process(delta: float) -> void:
	for label: Label in _quiet_labels():
		if label == null:
			continue
		var hold: float = float(_quiet_hold.get(label, 0.0))
		if hold > 0.0:
			_quiet_hold[label] = maxf(hold - delta, 0.0)
			continue
		if label.modulate.a > QUIET_REST_ALPHA:
			label.modulate.a = maxf(
				label.modulate.a - delta * QUIET_FADE_SPEED, QUIET_REST_ALPHA)


## Snap every secondary line to rest and stop mid-fade.
##
## A store capture compares the state before and after the shot; a line caught
## halfway through fading would make those two frames differ and eject the
## capture. The arena calls this alongside its other capture freezes.
func debug_settle_quiet_labels() -> void:
	for label: Label in _quiet_labels():
		if label == null:
			continue
		_quiet_hold[label] = 0.0
		_quiet_text[label] = label.text
		label.modulate.a = QUIET_REST_ALPHA
	hero_tag.settle()


## Language can change while paused. The engine only auto-updates text written
## in the scene. **Code-filled spots listen to this and redraw themselves.**
func _notification(what: int) -> void:
	# This notification can arrive before `_ready()`. `@onready` may still be empty.
	if what == NOTIFICATION_TRANSLATION_CHANGED and _beacons != null:
		set_beacons(_lit, _total)
		set_kills(_kill_count)
		_moonfire_initialized = false
		set_moonfire(_moonfire_ratio, _moonfire_active, _moonfire_locked)
		set_world(_world_key, _time_key)
		set_evolution(_evolution_family, _evolution_progress,
			_evolution_tier, _evolution_at)
		set_missile_power(
			_missile_level, _missile_max, _missile_progress,
			_missile_needed, _missile_waiting)
		set_finisher(_finisher_pieces, _finisher_part)
		set_missile_recovery(
			_recovery_seconds, _recovery_direction, _recovery_active)
		set_relics(_relic_items)
		set_combo(_combo_count, _combo_tier)


## How many lanterns hang on the string. The arena passes `MAX_HEALTH`.
func set_max_health(count: int) -> void:
	hero_tag.set_lives(count)


func set_health(value: int) -> void:
	hero_tag.set_health(value)


## Compact cloud-rank chip, pushed by the production host from actual
## coordinator snapshots. The text arrives preformatted with its honest
## source label ("#12 · live"); an empty rank hides the chip instead of
## showing a fake one. Never in the quiet set: the rank stays readable.
func set_cloud_rank(display: String) -> void:
	_rank.text = display
	_rank.visible = not display.strip_edges().is_empty()
	_fit_foot()


## Hide the rank chip: no rank, no cloud, or signed out.
func clear_cloud_rank() -> void:
	_rank.text = ""
	_rank.visible = false
	_fit_foot()


func set_beacons(lit: int, total: int) -> void:
	var previous_lit: int = _lit
	_lit = lit
	_total = total
	_ensure_beacon_icons(total)
	for index in _beacon_icons.size():
		var icon: TextureRect = _beacon_icons[index]
		icon.texture = BEACON_ON if index < lit else BEACON_OFF
		# Only a brazier that just lit gets the pop; a language change or a
		# cycle reset re-runs this with the same count and must stay still.
		if index >= previous_lit and index < lit and _beacons_ready:
			_pop(icon)
	# The night on the stamp says which one this is; the words stay for a run without a story.
	_beacons.visible = _cycle > 1 and _night <= 0
	if _cycle > Expedition.OFFICIAL_WIN_CYCLE:
		# Past the official win the count is how deep you are, not which wave.
		_beacons.text = tr("HUD_DEPTH") % Expedition.depth(_cycle)
	else:
		_beacons.text = tr("HUD_WAVE") % _cycle if _cycle > 1 else ""
	_beacons_ready = true
	_fit_foot()


## Grow or shrink the brazier strip to `total`, cloning the first cell like the
## hearts do so art and alignment live in the scene and not in code.
func _ensure_beacon_icons(total: int) -> void:
	if _beacon_icons.is_empty():
		_beacon_icons.append(_beacon_row.get_child(0) as TextureRect)
	while _beacon_icons.size() < total:
		var clone: TextureRect = _beacon_icons[0].duplicate() as TextureRect
		_beacon_row.add_child(clone)
		_beacon_icons.append(clone)
	while _beacon_icons.size() > maxi(total, 1):
		_beacon_icons.pop_back().queue_free()


func _pop(icon: TextureRect) -> void:
	icon.pivot_offset = icon.size * 0.5
	icon.scale = Vector2(1.7, 1.7)
	var tween: Tween = create_tween()
	tween.tween_property(icon, "scale", Vector2.ONE, BEACON_POP_SECONDS) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Spirits scattered. Arrived in Chapter 17.
##
## Even at 0, do not vacate the slot. A first-kill cell would shove neighbors.
func set_kills(value: int) -> void:
	_kill_count = value
	# A little spirit is drawn in the space before the number.
	_kills.text = "    %d" % value
	# Three figures' room from the first one on: the tenth of a night comes in a busy moment.
	_kills_room = "    %03d" % value
	_hold_width(_kills, _kills_room)


## The foot of the map stays on the paper: with a word beside the braziers the whole line is written
## smaller, braziers and all.
func _fit_foot() -> void:
	var row: HBoxContainer = $RightPanel/Row
	for tall in range(FOOT_FONT, FOOT_LEAST - 1, -1):
		for label: Label in [_beacons, _kills, _time, _rank]:
			label.add_theme_font_size_override("font_size", tall)
		for icon: TextureRect in _beacon_icons:
			icon.custom_minimum_size = (BRAZIER * tall / FOOT_FONT).round()
		row.add_theme_constant_override("separation", 5 if tall == FOOT_FONT else 3)
		_hold_width(_kills, _kills_room)
		_hold_width(_time, _time.text)
		if row.get_combined_minimum_size().x <= MapSheet.WIDE - FOOT_MARGIN:
			return


## The hand-written digits are not equally wide. The room a number takes is that of its widest
## digits, so the row does not shiver sideways every second.
func _hold_width(label: Label, text: String) -> void:
	var font: Font = label.get_theme_font("font")
	var tall: int = label.get_theme_font_size("font_size")
	var widest: float = 0.0
	for digit in 10:
		var line: String = ""
		for letter: String in text:
			line += str(digit) if letter.is_valid_int() else letter
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x)
	label.custom_minimum_size.x = ceilf(widest)


## Time survived. **It counts up, not down.**
##
## The countdown is gone. Put an ending clock on an endlessly growing game
## and the run ends before growth starts. This number is now the record.
func set_survived(seconds: float) -> void:
	var whole: int = int(seconds)
	if whole == _whole_seconds:
		return
	_whole_seconds = whole
	var longer: bool = whole % 600 == 0
	_time.text = "%d:%02d" % [whole / 60, whole % 60]
	_hold_width(_time, _time.text)
	if longer:
		_fit_foot()


## Current level.
func set_level(value: int) -> void:
	_level.text = tr("HUD_LEVEL") % value
	hero_tag.set_level(value)


## How far to the next level. 0–1.
##
## No numbers. Making people read "7/13" is noisy, and all they need is
## "is it about to rise." The seal inks itself from the foot up.
func set_level_progress(ratio: float) -> void:
	hero_tag.set_progress(clampf(ratio, 0.0, 1.0))


## Draw moon-ember charge and awakening duration on the same gauge.
func set_moonfire(ratio: float, active: bool, locked: bool) -> void:
	var next_ratio: float = clampf(ratio, 0.0, 1.0)
	var fill_step: int = roundi(next_ratio * 60.0)
	var state_changed: bool = not _moonfire_initialized \
		or _moonfire_active != active or _moonfire_locked != locked
	_moonfire_ratio = next_ratio
	_moonfire_active = active
	_moonfire_locked = locked
	if not state_changed and fill_step == _moonfire_fill_step:
		return
	_moonfire_initialized = true
	_moonfire_fill_step = fill_step
	if locked or active:
		_moonfire_label.text = tr("HUD_MOONFIRE_LOCKED" if locked else "HUD_MOONFIRE_ACTIVE")
		_mark_quiet(_moonfire_label)
	else:
		_moonfire_label.text = tr("HUD_EMBERS")
		_quiet_text[_moonfire_label] = _moonfire_label.text
	_moonfire_label.add_theme_color_override("font_color", Paper.OCHRE if locked else Color(0.72, 0.95, 1.0))
	_moonfire_gauge.set_state(_moonfire_ratio, active, locked)


## Current terrain and time of day. Killing a guardian changes terrain and
## lighting beacons brings day; keep that flow on one small line. Art-only
## change is easy to misread as a color grade.
const MOON_SIZE: Vector2 = Vector2(13, 13)

var _night: int = 0
var _moon: MoonPhase = null


func set_world(world_key: String, time_key: String) -> void:
	_world_key = world_key
	_time_key = time_key
	var line: String = tr("HUD_WORLD") % [tr(world_key), tr(time_key)]
	# The rules this place carries stand under its name, one to a line.
	for key in _omen_keys:
		line += "\n" + tr(key)
	_world.text = line
	var font: Font = _world.get_theme_font("font")
	var room: float = _world.offset_right - _world.offset_left
	# Chinese letters fill their whole square, down to the frame of the map.
	var tall: int = 11 if TranslationServer.get_locale().begins_with("zh") else 13
	while tall > 9 and _widest(font, line, tall) > room:
		tall -= 1
	_world.add_theme_font_size_override("font_size", tall)
	_world.add_theme_constant_override("line_spacing", 12 - ceili(font.get_height(tall)))
	_lay_out_map(_omen_keys.size() + 1)
	_place_moon()


static func _widest(font: Font, text: String, tall: int) -> float:
	var wide: float = 0.0
	for line: String in text.split("\n"):
		wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x)
	return wide


## Which night of the story this is. The moon beside the name of the place shows it too.
## Built on the first call: a run that tells no story has no moon to draw.
func set_night(night: int) -> void:
	_night = maxi(night, 0)
	_sheet.night = _night
	if _moon == null and _night > 0:
		_moon = MoonPhase.new()
		_moon.name = &"Moon"
		_moon.size = MOON_SIZE
		add_child(_moon)
	if _moon != null:
		_moon.night = _night
	if not _world_key.is_empty():
		set_world(_world_key, _time_key)


func _place_moon() -> void:
	if _moon == null:
		return
	_moon.position = Vector2(_sheet.position.x + _sheet.size.x - MOON_SIZE.x - 6.0, _sheet.position.y + 5.0)


## The omens of the zone you are in (translation keys). Empty clears them.
func set_omens(keys: Array[String]) -> void:
	_omen_keys = keys.duplicate()
	set_world(_world_key, _time_key)


## Briefly show only the evolution currently being pushed.
##
## All three paths on one line is longer than the moonlight gauge in English
## and invades screen center. Cards show all three; combat HUD keeps only the
## last-changed main.
func set_evolution(family: Relic.Family, progress: int, tier: int,
		evolve_at: int = 0) -> void:
	_evolution_family = family
	_evolution_progress = maxi(progress, 0)
	_evolution_tier = maxi(tier, 0)
	_evolution_at = Relic.family_evolve_at(family) if evolve_at <= 0 \
		else maxi(evolve_at, 1)

	if family == Relic.Family.NONE:
		# Nothing gathered yet, nothing to say.
		_evolution.visible = false
		return

	_evolution.visible = true
	var family_name: String = tr(Relic.family_name_key(family))
	if _evolution_progress >= _evolution_at:
		_evolution.text = tr("HUD_EVOLUTION_LEVEL") % [
			family_name, maxi(_evolution_tier, 1)]
	else:
		_evolution.text = tr("HUD_EVOLUTION_PROGRESS") % [
			family_name, _evolution_progress, _evolution_at]
	_evolution.add_theme_color_override("font_color",
		Relic.family_accent(family).lerp(Paper.PULP, 0.35))
	_mark_quiet(_evolution)


## Compat path while existing Arena and debug tools move onto the new state API.
func set_disc(invest: int, evolve_at: int) -> void:
	var safe_at: int = maxi(evolve_at, 1)
	set_evolution(Relic.Family.STARFALL, mini(maxi(invest, 0), safe_at),
		1 + maxi(invest - safe_at, 0) if invest >= safe_at else 0, safe_at)


## Missile rank grown from kill cores, and progress to the next core.
func set_missile_power(
		level: int,
		max_level: int,
		progress: int,
		needed: int,
		waiting: bool = false) -> void:
	_missile_max = maxi(max_level, 1)
	_missile_level = clampi(level, 0, _missile_max)
	_missile_needed = maxi(needed, 1)
	_missile_progress = clampi(progress, 0, _missile_needed)
	_missile_waiting = waiting
	var full: bool = _missile_level >= _missile_max
	if _missile_waiting:
		_missile_power.text = tr("HUD_MISSILE_CORE_WAITING")
	else:
		_missile_power.text = tr("HUD_MISSILE_MAX") if full else tr("HUD_MISSILE_POWER")
	_missile_fuse.show_count(0 if _missile_waiting else _missile_level, _missile_max,
		float(_missile_progress) / float(_missile_needed))
	_mark_quiet(_missile_power)


var _finisher_pieces: int = 0
var _finisher_part: float = 0.0
@onready var _cut: FinisherCut = FinisherCut.new()


## The finisher's gauge: a notch round the face for every piece that circles the hero.
func set_finisher(pieces: int, part: float) -> void:
	_finisher_pieces = pieces
	_finisher_part = part
	hero_tag.set_finisher(pieces, part)


## The hero's face and the name of the finisher shoot across the left of the screen.
func play_finisher(face: Texture2D, text: String, tone: Color, rank: int = 0) -> void:
	hero_tag.feel("angry", 1.4)
	_cut.position = Vector2(0.0, size.y * 0.5 - 2.0)
	_cut.play(face, text, tone, _banner.get_theme_font("font"), rank)


## Lifetime and direction of a core dropped by a hit.
##
## Even if the core flings off camera, an edge arrow keeps pointing. Type and
## marks stay orange-red so it does not mix with ordinary blue kill cores.
func set_missile_recovery(
		seconds_left: float,
		direction: Vector2,
		active: bool = true) -> void:
	_recovery_active = active
	_recovery_seconds = maxf(seconds_left, 0.0)
	if direction.length_squared() > 0.001:
		_recovery_direction = direction.normalized()
	var whole: int = ceili(_recovery_seconds)
	if _recovery_whole != whole or _missile_recovery.visible != active:
		_recovery_whole = whole
		_missile_recovery.visible = active
		if active:
			_missile_recovery.text = tr("HUD_MISSILE_RECOVERY") % whole
			_mark_quiet(_missile_recovery)
	queue_redraw()


func clear_missile_recovery() -> void:
	if not _recovery_active:
		return
	set_missile_recovery(0.0, _recovery_direction, false)


func _draw() -> void:
	if not _recovery_active:
		return
	var direction: Vector2 = _recovery_direction
	if direction.length_squared() <= 0.001:
		direction = Vector2.UP
	var center: Vector2 = size * 0.5
	var half: Vector2 = Vector2(
		maxf(size.x * 0.5 - 28.0, 1.0),
		maxf(size.y * 0.5 - 28.0, 1.0))
	var edge_scale: float = minf(
		half.x / maxf(absf(direction.x), 0.001),
		half.y / maxf(absf(direction.y), 0.001))
	var at: Vector2 = center + direction * edge_scale
	var pulse: float = 0.5 + 0.5 * sin(
		float(Time.get_ticks_msec()) * 0.012)
	BeaconCompass.draw_pointer(self, at, direction.angle(), BeaconCompass.Mark.FIND,
		Color(1.0, 0.62, 0.24), pulse)


## Stack picked relics on the left.
##
## Seeing what you gathered is the taste of building a loadout. Invisible and
## they forget after picking, then the next pick is thoughtless.
## Redraw the held relic list whole.
##
## Needed **when a relic is dropped.** `add_relic` only knows how to add, so
## there is no way to erase a loss. Recreating a few chips is cheap — call
## only on a hit.
## Unfold at most three so long English names do not invade locale/time.
const CHIP_LIMIT: int = 3
## Relic emblem size in the strip.
const RELIC_ICON_SIZE: int = 21

## A sentence in the banner takes at most this much of the width.
const BANNER_SHARE: float = 0.4


func set_relics(taken: Array) -> void:
	_relic_items = taken.duplicate()
	for chip in _relics.get_children():
		chip.queue_free()

	var count: Dictionary = {}
	var first: Dictionary = {}
	for relic in taken:
		var label: String = relic.display_name
		count[label] = int(count.get(label, 0)) + 1
		if not first.has(label):
			first[label] = relic

	# **Most stacked first.** At level 40 all fourteen kinds gather and names
	# alone fill two rows across the screen and cover the HUD. Only saw it
	# after actually shooting that screen. Reading a build needs **a few
	# mains**, not everything.
	var names: Array = count.keys()
	names.sort_custom(func(a: String, b: String) -> bool:
		return int(count[a]) > int(count[b]))

	for i in mini(names.size(), CHIP_LIMIT):
		var label: String = str(names[i])
		_relics.add_child(_make_chip(first[label] as Relic, int(count[label])))

	if names.size() > CHIP_LIMIT:
		var more: Label = Label.new()
		more.text = "+%d" % (names.size() - CHIP_LIMIT)
		more.add_theme_color_override("font_color", Paper.PULP)
		more.add_theme_color_override("font_outline_color", Paper.INK)
		more.add_theme_constant_override("outline_size", 5)
		more.add_theme_font_override("font", _evolution.get_theme_font("font"))
		more.add_theme_font_size_override("font_size", 11)
		more.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_relics.add_child(more)


## One relic in the strip: its emblem, and a `×N` corner badge once it has stacked.
##
## Emblems read at a glance and take a third of the width the names did. A relic
## with no emblem yet falls back to the old text chip, so a new `.tres` never
## renders as a blank gap while its art is still on the way.
func _make_chip(relic: Relic, stack: int) -> Control:
	if relic.icon == null:
		var text_chip: Label = Label.new()
		text_chip.set_meta("relic", relic.display_name)
		text_chip.text = tr(relic.display_name) if stack <= 1 \
			else "%s ×%d" % [tr(relic.display_name), stack]
		text_chip.add_theme_color_override("font_color", relic.accent)
		text_chip.add_theme_font_override("font", _evolution.get_theme_font("font"))
		text_chip.add_theme_font_size_override("font_size", 11)
		text_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return text_chip

	# Two nodes per relic, not three: the emblem itself, and its `×N` pinned to the
	# emblem's bottom-right corner like a stack count on an inventory slot. A
	# side-by-side icon and label needs a container node on top, and every node in
	# the arena counts against the late-game budget.
	var chip: TextureRect = TextureRect.new()
	chip.set_meta("relic", relic.display_name)
	chip.texture = relic.icon
	chip.custom_minimum_size = Vector2(RELIC_ICON_SIZE, RELIC_ICON_SIZE)
	chip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# The emblems are 48px art shown at 22: a filtered downscale, where the
	# project's default nearest filter would drop every other pixel into noise.
	chip.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge: Label = Label.new()
	badge.name = &"Count"
	badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
	badge.offset_right = 4.0
	badge.offset_bottom = 3.0
	badge.add_theme_color_override("font_color", Color(1, 0.95, 0.8, 1))
	badge.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.14, 1))
	badge.add_theme_constant_override("outline_size", 4)
	badge.add_theme_font_override("font", _evolution.get_theme_font("font"))
	badge.add_theme_font_size_override("font_size", 11)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(badge)
	_set_chip_count(chip, relic, stack)
	return chip


func _set_chip_count(chip: Control, relic: Relic, stack: int) -> void:
	if chip is Label:
		(chip as Label).text = "%s ×%d" % [tr(relic.display_name), stack] \
			if stack > 1 else tr(relic.display_name)
		return
	var badge: Label = chip.get_node_or_null("Count") as Label
	if badge != null:
		badge.text = "×%d" % stack
		badge.visible = stack > 1


func add_relic(relic: Relic) -> void:
	_relic_items.append(relic)
	var stack: int = 0
	for item in _relic_items:
		if item.display_name == relic.display_name:
			stack += 1

	# From the fourth kind, re-sort everything and fold to the top three plus
	# `+N`. The live pick path once moved onto this function and bypassed
	# `set_relics()`'s cap.
	var unique: Dictionary = {}
	for item in _relic_items:
		unique[item.display_name] = true
	if unique.size() > CHIP_LIMIT:
		set_relics(_relic_items)
		return

	# If it already exists, raise rank only — no new chip.
	# Chips that keep growing fill the left of the screen.
	for existing in _relics.get_children():
		if str(existing.get_meta("relic", "")) != relic.display_name:
			continue
		_set_chip_count(existing as Control, relic, stack)
		existing.scale = Vector2(1.4, 1.4)
		existing.create_tween().tween_property(existing, "scale", Vector2.ONE, 0.24) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return

	var chip: Control = _make_chip(relic, stack)
	_relics.add_child(chip)

	# Pop when it attaches. Appear quietly and they miss it.
	chip.modulate.a = 0.0
	chip.scale = Vector2(1.6, 1.6)
	var pop: Tween = chip.create_tween()
	pop.set_parallel(true)
	pop.tween_property(chip, "modulate:a", 1.0, 0.3)
	pop.tween_property(chip, "scale", Vector2.ONE, 0.3) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Which cycle. Lighting three beacons and downing the guardian raises it by one.
func set_cycle(value: int) -> void:
	_cycle = value
	set_beacons(_lit, _total)


## Brief banner in screen center.
##
## Lighting three beacons spawns a guardian off-screen, and **tell them
## nothing and they do not know what happened.** "After lighting all three,
## where do I go" was asked twice. An arrow is not enough — they must
## **know** first, then look.
## Guide banner. `hold` can lengthen the stay.
##
## Default 1.5s is tuned for in-combat notices. A first-learn sentence needs
## time to read; on device people said "the tutorial never shows" — it did,
## then vanished as soon as they started moving.
## Receipt plus a one-time reminder offer chip. Accept runs the given
## callback (the reminder controller's enable flow, which may request OS
## permission); ignoring it plays on: the chip fades with the banner.
func announce_offer(text: String, offer_text: String,
		on_accept: Callable, hold: float = 4.0) -> void:
	announce(text, Color(1.0, 0.86, 0.5, 1), hold)
	_offer_callback = on_accept
	_ensure_offer_button()
	_offer_button.text = offer_text
	_offer_button.visible = true
	_offer_button.modulate.a = 0.0
	var pop: Tween = create_tween()
	pop.tween_property(_offer_button, "modulate:a", 1.0, 0.18)
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.chain().tween_callback(_hide_offer)


func announce(text: String, tone: Color, hold: float = 1.5) -> void:
	if _debug_capture_banner_locked:
		return
	_hide_offer()
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner.text = text
	_ink_banner()
	_banner.add_theme_color_override("font_color", tone)
	# Even a long English weaken line's intro pop must not clip off-screen.
	# Short copy is a shout and keeps its size and pop. A sentence is read, not
	# shouted: it shrinks until it leaves the sides of the field in view.
	var font: Font = _banner.get_theme_font("font")
	var font_size: int = 20
	var safe_width: float = get_viewport_rect().size.x - 48.0
	while font_size > 14 and font.get_string_size(text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x > safe_width * BANNER_SHARE:
		font_size -= 1
	_banner.add_theme_font_size_override("font_size", font_size)
	var text_width: float = font.get_string_size(text,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var pop_scale: float = minf(1.3, safe_width / maxf(text_width, 1.0))
	pop_scale = maxf(pop_scale, 1.0)
	_banner.modulate.a = 0.0
	_banner.scale = Vector2(pop_scale, pop_scale)
	if _banner_suppressed:
		_banner_visible_before_suppression = true
	_banner.visible = not _banner_suppressed

	_banner_tween = create_tween()
	_banner_tween.set_parallel(true)
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.18)
	_banner_tween.tween_property(_banner, "scale", Vector2.ONE, 0.24) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.chain().tween_interval(hold)
	_banner_tween.chain().tween_property(_banner, "modulate:a", 0.0, 0.5)
	_banner_tween.chain().tween_callback(func() -> void: _banner.visible = false)


## A pull of the brush behind the words, so they are read on any ground.
func _ink_banner() -> void:
	if _banner_ink == null:
		_banner_ink = Control.new()
		_banner_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_banner_ink.show_behind_parent = true
		_banner_ink.draw.connect(_draw_banner_ink)
		_banner.add_child(_banner_ink)
	_banner_ink.queue_redraw()


func _draw_banner_ink() -> void:
	var tall: int = _banner.get_theme_font_size("font_size")
	var wide: float = _banner.get_theme_font("font").get_string_size(
		_banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, tall).x
	var middle := Vector2(_banner.size.x * 0.5, _banner.get_line_height() * 0.52)
	Paper.stroke(_banner_ink.get_canvas_item(), middle + Vector2(-wide * 0.5 - 18.0, 1.5),
		middle + Vector2(wide * 0.5 + 12.0, -1.5), float(tall) * 1.7, Color(Paper.INK, 0.72), _banner.text.length())


## Hide the center banner briefly so it does not show through the pause title.
## Tree and Tween are paused too, so keep visibility instead of deleting, and
## resume from remaining time.
func _ensure_offer_button() -> void:
	if _offer_button != null:
		return
	_offer_button = WorldButton.new()
	_offer_button.kind = "steel"
	_offer_button.visible = false
	_offer_button.set_anchors_preset(Control.PRESET_CENTER)
	_offer_button.anchor_left = 0.5
	_offer_button.anchor_top = 0.5
	_offer_button.anchor_right = 0.5
	_offer_button.anchor_bottom = 0.5
	_offer_button.offset_left = -110.0
	_offer_button.offset_top = 92.0
	_offer_button.offset_right = 110.0
	_offer_button.offset_bottom = 124.0
	_offer_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_offer_button.grow_vertical = Control.GROW_DIRECTION_BOTH
	_offer_button.add_theme_font_override(
		"font", _banner.get_theme_font("font"))
	_offer_button.add_theme_font_size_override("font_size", 13)
	_offer_button.add_theme_color_override(
		"font_color", Color(0.92, 0.9, 0.98, 1))
	_offer_button.pressed.connect(_on_offer_pressed)
	add_child(_offer_button)


func _on_offer_pressed() -> void:
	var callback: Callable = _offer_callback
	_offer_callback = Callable()
	_hide_offer()
	if callback.is_valid():
		callback.call()


func _hide_offer() -> void:
	_offer_callback = Callable()
	if _offer_button != null:
		_offer_button.visible = false


func set_banner_suppressed(value: bool) -> void:
	if _banner_suppressed == value:
		return
	_banner_suppressed = value
	if value:
		_banner_visible_before_suppression = _banner.visible
		_banner.visible = false
	else:
		_banner.visible = _banner_visible_before_suppression
		_banner_visible_before_suppression = false


## Debug-APK store device capture only. Pin the translated live banner fully
## opaque so a scheduled raid, moon-ember notice, or exit Tween cannot cover
## the capture frame.
func debug_lock_capture_banner(text: String, tone: Color) -> void:
	if not OS.is_debug_build():
		return
	_debug_capture_banner_locked = false
	announce(text, tone)
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = null
	_banner.modulate.a = 1.0
	_banner.scale = Vector2.ONE
	_banner.visible = not _banner_suppressed
	if _banner_suppressed:
		_banner_visible_before_suppression = true
	_debug_capture_banner_locked = true


## JSON used by capture automation holds HUD's actual display state, not intended copy.
func debug_capture_banner_snapshot() -> Dictionary:
	if not OS.is_debug_build():
		return {}
	return {
		"locked": _debug_capture_banner_locked,
		"visible": _banner.visible and _banner.modulate.a >= 0.999,
		"text": _banner.text,
	}


func debug_unlock_capture_banner() -> void:
	if not OS.is_debug_build():
		return
	_debug_capture_banner_locked = false
	clear_banner()


## Clear the banner immediately.
##
## Called when the relic panel opens. **A leftover notice behind a paused
## screen overlaps the title** — "spirits are swarming" and "moonlight offers
## a gift" actually stacked on one line. The game is paused anyway, so there
## is no reason to read it.
func clear_banner() -> void:
	if _debug_capture_banner_locked:
		return
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	if _banner_suppressed:
		_banner_visible_before_suppression = false
	_banner.visible = false
	_banner.modulate.a = 0.0


## Guardian health bar. On screen only while it is alive.
##
## **No HP on a boss and you cannot tell if hitting is doing anything.**
## People actually asked "I keep hitting this, is the health even going down?"
## A guardian takes thirty hits to fall (~16s); with no display those 16s
## feel like forever.
func set_boss(
		alive: bool,
		ratio: float = 1.0,
		boss_name: String = "",
		accent: Color = Color(0.86, 0.42, 0.5, 1),
		detail: String = "") -> void:
	if _boss.visible != alive:
		_boss.visible = alive
		# The streak steps up, clear of the guardian's name and health.
		_combo.offset_top = COMBO_TOP - (COMBO_LIFT if alive else 0.0)
		_combo.offset_bottom = _combo.offset_top + COMBO_TALL
		_place_nova_bar()
		if alive:
			_boss.modulate.a = 0.0
			create_tween().tween_property(_boss, "modulate:a", 1.0, 0.3)
	if not alive:
		return
	_boss_name.text = boss_name
	_boss_name.add_theme_color_override("font_color", accent)
	_set_boss_detail(detail, accent)
	_boss_fill.anchor_right = clampf(ratio, 0.0, 1.0)
	# The rounded fill cannot draw below its own two end caps, so a nearly empty
	# bar hides instead of turning into a smear.
	_boss_fill.visible = ratio > 0.02
	# Low remaining glows red. The finish is visible. The fill texture is neutral
	# white, so tinting it is the whole colour.
	_boss_fill.self_modulate = Color(1, 0.35, 0.32, 1) if ratio < 0.3 else accent


## A small line under the bar naming what this guardian has gained. Built the first time a
## mutated guardian appears, so a plain fight adds no node.
func _set_boss_detail(detail: String, accent: Color) -> void:
	if detail.is_empty() and _boss_detail == null:
		return
	if _boss_detail == null:
		_boss_detail = Label.new()
		_boss_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# Hangs just under the bar, as wide as the bar.
		_boss_detail.anchor_left = 0.0
		_boss_detail.anchor_right = 1.0
		_boss_detail.anchor_top = 1.0
		_boss_detail.anchor_bottom = 1.0
		_boss_detail.offset_top = 2.0
		_boss_detail.offset_bottom = 14.0
		_boss_detail.add_theme_font_override("font", _boss_name.get_theme_font("font"))
		_boss_detail.add_theme_font_size_override("font_size", 11)
		_boss_detail.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08, 0.9))
		_boss_detail.add_theme_constant_override("outline_size", 3)
		_boss.add_child(_boss_detail)
	_boss_detail.text = detail
	_boss_detail.visible = not detail.is_empty()
	_boss_detail.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.35))


## The way to the next streak nova, and a guardian's break gauge. One small bar each, built
## the first time it is needed.
var _nova_bar: MiniGauge = null
var _break_bar: MiniGauge = null


func set_nova_ratio(ratio: float) -> void:
	if ratio <= 0.0 or not _combo.visible:
		if _nova_bar != null:
			_nova_bar.visible = false
		return
	if _nova_bar == null:
		_nova_bar = MiniGauge.new()
		_nova_bar.size = Vector2(64.0, 5.0)
		add_child(_nova_bar)
		_nova_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_place_nova_bar()
	_nova_bar.visible = true
	_nova_bar.show_ratio(ratio, Color(1.0, 0.82, 0.42))


## Under the count.
func _place_nova_bar() -> void:
	if _nova_bar == null:
		return
	var bottom: float = _combo.offset_top + 9.0 + float(
		_combo.get_theme_font_size("font_size"))
	_nova_bar.position = Vector2(size.x * 0.5 - 32.0, bottom)


## `left` is how much of the streak's window remains, 0 to 1. Its last second blinks.
func set_combo_window(left: float) -> void:
	if not _combo.visible:
		return
	_combo.modulate.a = 1.0 if left > 0.32 \
		else 0.45 + 0.55 * absf(cos(left * 26.0))


func set_break(ratio: float, open: bool) -> void:
	if _break_bar == null:
		if ratio <= 0.0:
			return
		_break_bar = MiniGauge.new()
		_boss.add_child(_break_bar)
		_break_bar.size = Vector2(150.0, 5.0)
	# Under the health bar, and under the line that names mutations, tails and all, when there is one.
	var top: float = _boss.size.y + 2.0
	if _boss_detail != null and _boss_detail.visible:
		top = _boss_detail.position.y + _boss_detail.get_theme_font("font").get_height(
			_boss_detail.get_theme_font_size("font_size"))
	_break_bar.position = Vector2(_boss.size.x * 0.5 - 75.0, top)
	_break_bar.show_ratio(ratio, Color(0.6, 1.0, 0.8) if open else Color(1.0, 0.95, 0.72))


func debug_boss_visible() -> bool:
	return OS.is_debug_build() and _boss.visible and _boss.is_visible_in_tree() \
		and not _boss_name.text.strip_edges().is_empty()


## Kill streak. Hotter and larger as it climbs.
##
## A number alone is "so what." **Grow and flush color when the rank rises**
## so chaining kills being worth it arrives in the eye, not only the hand.
const COMBO_TONES: Array[Color] = [
	Color(0.85, 0.9, 1, 1), Color(1, 0.92, 0.7, 1), Color(1, 0.82, 0.5, 1),
	Color(1, 0.68, 0.4, 1), Color(1, 0.52, 0.36, 1), Color(1, 0.38, 0.34, 1),
]

## Where the streak stands, and how far it steps up while a guardian is there.
const COMBO_TOP: float = 58.0
const COMBO_TALL: float = 24.0
const COMBO_LIFT: float = 26.0

var _combo_tier: int = 0


func set_combo(count: int, tier: int) -> void:
	_combo_count = count
	if count <= 0:
		_combo.visible = false
		_combo_tier = 0
		return

	_combo.visible = true
	_combo.text = tr("HUD_COMBO") % count
	_combo.add_theme_color_override("font_color", COMBO_TONES[mini(tier, COMBO_TONES.size() - 1)])
	_combo.add_theme_font_size_override("font_size", 13 + 3 * tier)

	# Pop only the instant rank rises. Every kill would be noisy.
	if tier <= _combo_tier:
		return
	_combo_tier = tier
	hero_tag.feel("laugh", 1.6)
	_combo.scale = Vector2(1.5, 1.5)
	create_tween().tween_property(_combo, "scale", Vector2.ONE, 0.22) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
