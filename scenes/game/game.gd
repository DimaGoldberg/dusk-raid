extends Node2D
## Run orchestration for the jet shooter: the fight itself, hits and pickups,
## levels and their shop stops, the end of a run, continue and instant restart.
## Input lives in FlightControls, wave timing in WaveRunner, the guns in
## Weapons and the run's credits in RunLedger.

## The player asked to leave the run for the main menu.
signal menu_requested
## A level's boss is down and its pickups are in: time for the shop.
signal level_cleared(level: int, next_zone: String)

const TUNING: CombatTuning = preload("res://data/combat_tuning.tres")
## Taps this soon after a run ends are ignored, so a tap meant for the fight
## cannot skip the results.
const RESULTS_INPUT_DELAY_MSEC: int = 350
## How far above the bottom of the screen the jet starts.
const START_HEIGHT: float = 300.0
## Seconds between a boss going down and the shop opening, to enjoy the
## explosion and sweep up what it dropped.
const LEVEL_CLEAR_DELAY: float = 2.6
## Pickups come to the jet from anywhere on screen once a level is won.
const LEVEL_CLEAR_MAGNET: float = 5000.0
const NEXT_LEVEL_SAFETY_SECONDS: float = 1.5
const RAM_DAMAGE: float = 6.0
const CONTINUE_SAFETY_SECONDS: float = 2.5

## False while a menu covers the game; taps then belong to the menu.
var input_enabled: bool = false:
	set(value):
		input_enabled = value
		if _controls != null:
			_controls.enabled = value

var _waves: WaveRunner
var _ledger: RunLedger = RunLedger.new()
var _run_time: float = 0.0
## When the current level's shop stop begins, or -1 while its boss still stands.
var _level_clear_at: float = -1.0
## Where in the list of zones the run began; each level moves on to the next.
var _first_zone: int = 0
var _weapons: Weapons
var _ended_at_msec: int = 0
var _restarting: bool = false

@onready var _controls: FlightControls = $Controls
@onready var _backdrop: Backdrop = $BackdropLayer/Backdrop
@onready var _world: Node2D = $World
@onready var _props: GroundProps = $World/Props
@onready var _terrain: TerrainWorld = $Terrain
@onready var _pickups: PickupField = $World/Pickups
@onready var _enemies: EnemyField = $World/Enemies
@onready var _hostile: ShotPool = $World/Hostile
@onready var _friendly: ShotPool = $World/Friendly
@onready var _missiles: MissileRack = $World/Missiles
@onready var _jet: PlayerJet = $World/Jet
@onready var _effects: Effects = $World/Effects
@onready var _glow: GlowLayer = $World/Glow
@onready var _hud: Control = $Overlay/Hud
@onready var _prompt: Label = $Overlay/Prompt
@onready var _results: Control = $Overlay/Results


func _ready() -> void:
	_jet.tuning = TUNING
	_weapons = Weapons.new(TUNING)
	_controls.enabled = input_enabled
	_controls.is_missile_tap = _is_missile_tap
	_controls.pressed.connect(_on_press)
	_controls.steered.connect(_on_steered)
	_controls.missile_pressed.connect(_fire_missile)
	_enemies.destroyed.connect(_on_enemy_destroyed)
	_missiles.exploded.connect(_on_missile_exploded)
	_pickups.collected.connect(_on_pickup_collected)
	_results.continue_pressed.connect(_on_continue_pressed)
	_results.double_pressed.connect(_on_double_pressed)
	_results.menu_pressed.connect(menu_requested.emit)
	SaveService.changed.connect(_apply_cosmetics)
	get_viewport().size_changed.connect(_on_screen_resized)
	_apply_cosmetics()
	_reset_run()


## Starts a fresh run in the given mode, ready to take off.
func open(mode: GameState.Mode) -> void:
	GameState.mode = mode
	input_enabled = true
	_reset_run()


## Hands the screen to a menu: the land keeps drifting by behind it.
func close() -> void:
	input_enabled = false
	GameState.mode = GameState.Mode.ENDLESS
	_reset_run()


func _process(delta: float) -> void:
	var flying: bool = GameState.phase == GameState.Phase.FLYING
	var ground_speed: float = 1.0 if flying else 0.35
	_backdrop.advance(delta, ground_speed, float(GameState.wave_in_level()) / WaveDirector.BOSS_EVERY)
	_props.advance(delta, get_viewport_rect(), ground_speed, _backdrop.tint())
	if _terrain.active:
		_terrain.advance(delta, ground_speed, float(GameState.wave_in_level()) / WaveDirector.BOSS_EVERY)
	_glow.begin_frame()
	_effects.advance(delta)
	_world.position = _effects.shake_offset()
	if flying:
		_fly(delta, get_viewport_rect())
	else:
		_jet.advance(delta)
	_jet.damage = GameState.max_armor - GameState.armor
	for lit: Node in [_jet, _enemies, _missiles, _pickups, _effects]:
		lit.add_lights()
	_hud.show_missiles(GameState.missiles, _weapons.reload_share())


func _fly(delta: float, bounds: Rect2) -> void:
	_run_time += delta
	var keys: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if keys != Vector2.ZERO:
		_jet.steer(keys * TUNING.key_speed * delta, bounds)
	_jet.advance(delta)

	_weapons.advance(delta, _controls.is_firing(), _jet, _friendly, _effects)

	var level_won: bool = _level_clear_at >= 0.0
	_waves.held = level_won
	_waves.advance(_run_time, bounds, _enemies, _jet.position)
	_effects.warn(_waves.incoming(_run_time, bounds), bounds)
	_enemies.advance(delta, bounds, _jet.position, _hostile)
	_friendly.advance(delta, bounds)
	_hostile.advance(delta, bounds)
	_missiles.advance(delta, bounds, _enemies, TUNING)
	_pickups.advance(delta, bounds, _jet.position, LEVEL_CLEAR_MAGNET if level_won else TUNING.magnet_radius)

	for enemy: Enemy in _enemies.enemies.duplicate():
		var hits: int = _friendly.take_hits(enemy.position, enemy.radius, enemy.get_instance_id())
		if hits > 0:
			_effects.hit(enemy.position + Vector2(randf_range(-0.5, 0.5), randf_range(0.0, 0.7)) * enemy.radius)
			_enemies.damage(enemy, hits * _weapons.bullet_damage())

	if _jet.invulnerable <= 0.0:
		var rammed: Enemy = _enemies.touching(_jet.position, TUNING.hit_radius, true)
		if _hostile.take_hits(_jet.position, TUNING.hit_radius) > 0:
			_hit_jet()
		elif rammed != null:
			_enemies.damage(rammed, RAM_DAMAGE)
			_hit_jet()
	if level_won and _run_time >= _level_clear_at and GameState.phase == GameState.Phase.FLYING:
		_finish_level()
	var intensity: float = clampf(GameState.wave / 16.0, 0.0, 1.0)
	AudioService.set_flight(intensity, 1.0 if _enemies.has_boss() else 0.4)


func _is_missile_tap(at: Vector2) -> bool:
	return GameState.phase == GameState.Phase.FLYING and _hud.is_over_missile(at)


func _on_steered(by: Vector2) -> void:
	if GameState.phase == GameState.Phase.FLYING:
		_jet.steer(by * TUNING.steer_sensitivity, get_viewport_rect())


func _on_press(at: Vector2) -> void:
	match GameState.phase:
		GameState.Phase.READY:
			GameState.start_run()
			_jet.flying = true
			_prompt.visible = false
			_announce_level()
		GameState.Phase.ENDED:
			var too_soon: bool = Time.get_ticks_msec() - _ended_at_msec < RESULTS_INPUT_DELAY_MSEC
			if not too_soon and not _restarting and not _results.is_over_button(at):
				_restarting = true
				AdService.show_interstitial_if_due(_reset_run)


func _fire_missile() -> void:
	if GameState.phase != GameState.Phase.FLYING or GameState.missiles <= 0 or not _weapons.missile_ready():
		return
	GameState.missiles -= 1
	_weapons.missile_launched()
	_missiles.launch(_jet.position, _enemies.pick_target(_jet.position, get_viewport_rect()), TUNING)
	AudioService.play_launch()
	_buzz(20)


func _reset_run() -> void:
	var run_seed: int = randi()
	var zone: BiomeDef = Catalog.biome(SaveService.selected_biome)
	if GameState.mode == GameState.Mode.DAILY:
		# UTC, so the day turns over at the same moment for everyone.
		GameState.daily_date = Time.get_date_string_from_system(true)
		run_seed = Catalog.daily_seed(GameState.daily_date)
		zone = Catalog.daily_biome(GameState.daily_date)
	for pool: Node in [_enemies, _hostile, _friendly, _missiles, _pickups, _effects]:
		pool.clear()
	_first_zone = Catalog.BIOMES.find(zone)
	_enter_zone(1)
	_jet.visible = true
	_jet.flying = false
	_jet.place(_start_position())
	_run_time = 0.0
	_waves = WaveRunner.new(run_seed)
	_waves.begin_level(_run_time)
	_ledger = RunLedger.new()
	_level_clear_at = -1.0
	_controls.release()
	_restarting = false
	_weapons.reset_timers()
	_refit()
	GameState.reset_run(TUNING.max_armor, _weapons.start_missiles())
	AudioService.set_idle()
	_results.visible = false
	_prompt.visible = input_enabled
	_hud.visible = input_enabled


func _start_position() -> Vector2:
	var bounds: Rect2 = get_viewport_rect()
	return Vector2(bounds.get_center().x, bounds.end.y - START_HEIGHT)


func _hit_jet() -> void:
	GameState.armor -= 1
	GameState.jet_hit.emit()
	_jet.invulnerable = TUNING.invulnerable_seconds
	_effects.explode(_jet.position, 80.0, Color(1.0, 0.6, 0.4))
	_effects.add_shake(16.0)
	AudioService.play_hit()
	_buzz(60)
	if GameState.armor <= 0:
		_end_run()


func _end_run() -> void:
	GameState.end_run()
	_ended_at_msec = Time.get_ticks_msec()
	_jet.visible = false
	_jet.flying = false
	_effects.explode(_jet.position, 190.0, Color(1.0, 0.7, 0.35))
	_effects.add_shake(28.0)
	AudioService.play_explosion()
	AudioService.play_lose()
	AudioService.set_idle()
	var books: Dictionary = _ledger.settle()
	_results.show_run(GameState.score, GameState.level, GameState.credits, books["best"], books["is_new_best"],
			GameState.mode == GameState.Mode.DAILY,
			GameState.can_continue and AdService.is_rewarded_ready(),
			_ledger.can_double() and AdService.is_rewarded_ready())


## The zone a level is flown over: the one the run started in, then each of
## the others in turn, round and round.
func zone_for_level(level: int) -> BiomeDef:
	return Catalog.BIOMES[(_first_zone + level - 1) % Catalog.BIOMES.size()]


func _enter_zone(level: int) -> void:
	var zone: BiomeDef = zone_for_level(level)
	_backdrop.reset(zone)
	_props.scatter(get_viewport_rect(), zone)
	# A 3D zone is drawn by TerrainWorld; the flat ground and its 2D scenery step aside.
	_backdrop.visible = not zone.scene_3d
	_props.visible = not zone.scene_3d
	if zone.scene_3d:
		_terrain.activate(randi(), zone.id)
	else:
		_terrain.deactivate()


## Stops for the shop between levels. Credits picked up so far are banked
## first, so they can be spent there.
func _finish_level() -> void:
	GameState.phase = GameState.Phase.INTERMISSION
	_ledger.bank()
	_hostile.clear()
	_friendly.clear()
	_controls.release()
	_jet.flying = false
	input_enabled = false
	_hud.visible = false
	AudioService.set_idle()
	AudioService.play_level_clear()
	level_cleared.emit(GameState.level, zone_for_level(GameState.level + 1).display_name)


## Leaves the shop and flies into the next level, with any upgrade just bought.
func start_next_level() -> void:
	if GameState.phase != GameState.Phase.INTERMISSION:
		return
	GameState.level += 1
	GameState.phase = GameState.Phase.FLYING
	_enter_zone(GameState.level)
	_refit()
	_level_clear_at = -1.0
	_waves.begin_level(_run_time)
	_jet.flying = true
	_jet.invulnerable = NEXT_LEVEL_SAFETY_SECONDS
	input_enabled = true
	_hud.visible = true
	_announce_level()


## Puts up the banner naming the level, its zone and what kind of fight it is.
func _announce_level() -> void:
	_hud.announce("Level %d" % GameState.level,
			"%s: %s" % [zone_for_level(GameState.level).display_name, WaveDirector.theme_name(GameState.level)])


func _on_continue_pressed() -> void:
	if GameState.phase == GameState.Phase.ENDED and GameState.can_continue:
		AdService.show_rewarded(_on_continue_ad_done)


func _on_continue_ad_done(granted: bool) -> void:
	if not granted or GameState.phase != GameState.Phase.ENDED or not GameState.can_continue:
		return
	_hostile.clear()
	_jet.visible = true
	_jet.flying = true
	_jet.invulnerable = CONTINUE_SAFETY_SECONDS
	_controls.release()
	GameState.resume_run()
	_results.visible = false


func _on_double_pressed() -> void:
	if GameState.phase == GameState.Phase.ENDED and _ledger.can_double():
		AdService.show_rewarded(_on_double_ad_done)


func _on_double_ad_done(granted: bool) -> void:
	if granted and GameState.phase == GameState.Phase.ENDED and _ledger.can_double():
		_results.show_doubled(_ledger.double())


func _on_enemy_destroyed(enemy: Enemy) -> void:
	GameState.score += enemy.score()
	var boss: bool = enemy.kind == Enemy.Kind.BOSS
	_effects.explode(enemy.position, enemy.radius * 2.4, EnemyArt.COLORS[enemy.kind])
	_effects.add_shake(26.0 if boss else enemy.radius * 0.15)
	AudioService.play_explosion()
	_pickups.drop_loot(enemy, TUNING, GameState.armor < GameState.max_armor)
	if boss:
		_level_clear_at = _run_time + LEVEL_CLEAR_DELAY


func _on_missile_exploded(at: Vector2) -> void:
	_effects.explode(at, TUNING.blast_radius * _missiles.blast_scale, Color(1.0, 0.75, 0.4))
	_effects.add_shake(10.0)
	AudioService.play_explosion()
	_buzz(25)


func _on_pickup_collected(kind: PickupField.Kind) -> void:
	match kind:
		PickupField.Kind.CREDIT:
			GameState.credits += 1
		PickupField.Kind.MISSILES:
			GameState.missiles = mini(GameState.missiles + TUNING.missiles_per_pickup, _weapons.max_missiles())
		PickupField.Kind.REPAIR:
			GameState.armor = mini(GameState.armor + 1, GameState.max_armor)
	AudioService.play_pickup(kind != PickupField.Kind.CREDIT)


## Fits the weapon upgrades the player owns right now.
func _refit() -> void:
	_weapons.refit()
	_missiles.blast_scale = _weapons.blast_scale()


func _apply_cosmetics() -> void:
	_jet.set_look(Catalog.jet(SaveService.equipped_jet), Catalog.trail(SaveService.equipped_trail))


func _on_screen_resized() -> void:
	# Before take-off the jet sits at a spot measured from the screen edges.
	if GameState.phase == GameState.Phase.READY:
		_jet.place(_start_position())


func _buzz(msec: int) -> void:
	if SaveService.haptics:
		Input.vibrate_handheld(msec)
