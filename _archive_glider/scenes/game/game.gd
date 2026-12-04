extends Node3D
## Run orchestration: launch, fly, collect, end, continue and instant restart.

## The player asked to leave the run for the main menu.
signal menu_requested

## On the plateau, just behind the cliff edge.
const START_POSITION: Vector2 = Vector2(-3.0, 1.2)
## Orbs picked up within this many seconds of each other build a combo.
const COMBO_WINDOW: float = 1.2
## A continue puts the glider this far above the highest ground just ahead.
const REVIVE_CLEARANCE: float = 14.0
const REVIVE_LOOKAHEAD: float = 60.0
## Taps this soon after a run ends are ignored, so a tap meant for the flight
## cannot skip the results.
const RESULTS_INPUT_DELAY_MSEC: int = 350
const SWOOP_POP_SCALE: float = 1.7
## Height above ground at which the music's high layer is fully in.
const FULL_ALTITUDE: float = 45.0

## False while a menu covers the game; taps then belong to the menu.
var input_enabled: bool = false

var _profile: TerrainProfile
var _touches: Dictionary[int, bool] = {}
var _mouse_down: bool = false
var _key_down: bool = false
var _combo: int = 0
var _combo_time_left: float = 0.0
## Orbs from this run already added to the save, so a continue never pays twice.
var _banked_orbs: int = 0
var _ended_at_msec: int = 0
var _run_counted: bool = false
var _orbs_doubled: bool = false
var _restarting: bool = false
var _trail_id: String = ""
var _glider_id: String = ""

@onready var _glider: Glider = $Glider
@onready var _body: MeshInstance3D = $Glider/Body
@onready var _terrain: TerrainStreamer = $TerrainStreamer
@onready var _atmosphere: Atmosphere = $Atmosphere
@onready var _orb_field: OrbField = $OrbField
@onready var _hazard_field: HazardField = $HazardField
@onready var _camera_rig: CameraRig = $CameraRig
@onready var _hud: Control = $Overlay/Hud
@onready var _prompt: Label = $Overlay/Prompt
@onready var _results: Control = $Overlay/Results


func _ready() -> void:
	_glider.crashed.connect(_end_run.bind(GameState.EndReason.CRASHED))
	_glider.light_ran_out.connect(_end_run.bind(GameState.EndReason.OUT_OF_LIGHT))
	_glider.swooped.connect(_on_glider_swooped)
	_orb_field.orb_collected.connect(_on_orb_collected)
	_results.continue_pressed.connect(_on_continue_pressed)
	_results.double_pressed.connect(_on_double_pressed)
	_results.menu_pressed.connect(menu_requested.emit)
	_atmosphere.attach(_terrain, _hazard_field, _glider)
	SaveService.changed.connect(_apply_cosmetics)
	_apply_cosmetics()
	_reset_run()


## Starts a fresh run in the given mode, ready to launch.
func open(mode: GameState.Mode) -> void:
	GameState.mode = mode
	input_enabled = true
	_reset_run()


## Hands the screen to a menu: the world stays visible behind it.
func close() -> void:
	input_enabled = false
	GameState.mode = GameState.Mode.ENDLESS
	_reset_run()


func _process(delta: float) -> void:
	_glider.holding = input_enabled and _is_holding()
	_glider.advance(delta)
	if GameState.phase == GameState.Phase.FLYING:
		GameState.distance = maxf(_glider.position.x, 0.0)
		_orb_field.update(Vector2(_glider.position.x, _glider.position.y))
		_hazard_field.update(_glider)
		var tuning: GliderTuning = _glider.tuning
		var speed: float = inverse_lerp(tuning.min_forward_speed, tuning.max_forward_speed, _glider.velocity.x)
		var altitude: float = (_glider.position.y - _profile.height(_glider.position.x)) / FULL_ALTITUDE
		AudioService.set_flight(clampf(speed, 0.0, 1.0), clampf(altitude, 0.0, 1.0))
	GameState.light = _glider.light
	_combo_time_left = maxf(_combo_time_left - delta, 0.0)
	_terrain.update_focus(_glider.position.x)
	_camera_rig.follow(_glider, delta)
	_atmosphere.update(GameState.distance, _glider.light, _camera_rig.position, _glider.flying, delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = true
			_on_press(event.position)
		else:
			_touches.erase(event.index)
	elif event is InputEventMouseButton:
		# Touches also arrive as emulated mouse clicks; those are already counted.
		if event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
			_mouse_down = event.pressed
			if event.pressed:
				_on_press(event.position)
	elif event.is_action("ui_accept") and not event.is_echo():
		_key_down = event.is_pressed()
		if _key_down:
			_on_press(Vector2.INF)


func _notification(what: int) -> void:
	# A release that happens while the app is in the background never arrives.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_touches.clear()
		_mouse_down = false
		_key_down = false


func _is_holding() -> bool:
	return _mouse_down or _key_down or not _touches.is_empty()


func _on_press(at: Vector2) -> void:
	if not input_enabled:
		return
	match GameState.phase:
		GameState.Phase.READY:
			_glider.launch()
			GameState.start_run()
			_prompt.visible = false
		GameState.Phase.ENDED:
			var too_soon: bool = Time.get_ticks_msec() - _ended_at_msec < RESULTS_INPUT_DELAY_MSEC
			if not too_soon and not _restarting and not _results.is_over_button(at):
				_restarting = true
				AdService.show_interstitial_if_due(_reset_run)


func _reset_run() -> void:
	var run_seed: int = randi()
	var biome: BiomeDef = Catalog.biome(SaveService.selected_biome)
	if GameState.mode == GameState.Mode.DAILY:
		# UTC, so the day turns over at the same moment for everyone.
		GameState.daily_date = Time.get_date_string_from_system(true)
		run_seed = Catalog.daily_seed(GameState.daily_date)
		biome = Catalog.daily_biome(GameState.daily_date)
	_profile = TerrainProfile.new(run_seed, biome)
	var hazards: HazardLayout = HazardLayout.new(_profile, biome, run_seed)
	_glider.terrain = _profile
	_glider.place(START_POSITION)
	_terrain.reset(_profile, START_POSITION.x)
	_hazard_field.reset(hazards, START_POSITION.x)
	_orb_field.reset(OrbLayout.new(_profile, run_seed, hazards), START_POSITION.x)
	_camera_rig.snap_to(_glider)
	_atmosphere.reset(biome, _profile, run_seed, START_POSITION.x)
	_combo = 0
	_combo_time_left = 0.0
	_banked_orbs = 0
	_run_counted = false
	_orbs_doubled = false
	_restarting = false
	GameState.reset_run()
	AudioService.set_idle()
	_results.visible = false
	_prompt.visible = input_enabled
	_hud.visible = input_enabled


func _end_run(reason: GameState.EndReason) -> void:
	GameState.end_run(reason)
	_ended_at_msec = Time.get_ticks_msec()
	if not _run_counted:
		_run_counted = true
		SaveService.count_run()
	var daily: bool = GameState.mode == GameState.Mode.DAILY
	var is_new_best: bool = SaveService.record_run(GameState.distance, GameState.orbs - _banked_orbs)
	var best: float = SaveService.best_distance
	if daily:
		is_new_best = SaveService.record_daily(GameState.daily_date, GameState.distance)
		best = SaveService.daily_best
	_banked_orbs = GameState.orbs
	AudioService.play_crash()
	AudioService.set_idle()
	_buzz(60)
	_results.show_run(reason, GameState.distance, GameState.orbs, best, is_new_best, daily,
			GameState.can_continue and AdService.is_rewarded_ready(),
			not _orbs_doubled and GameState.orbs > 0 and AdService.is_rewarded_ready())


func _on_continue_pressed() -> void:
	if GameState.phase == GameState.Phase.ENDED and GameState.can_continue:
		AdService.show_rewarded(_on_continue_ad_done)


func _on_continue_ad_done(granted: bool) -> void:
	if not granted or GameState.phase != GameState.Phase.ENDED or not GameState.can_continue:
		return
	var highest_ground: float = -INF
	var ahead: float = 0.0
	while ahead <= REVIVE_LOOKAHEAD:
		highest_ground = maxf(highest_ground, _profile.height(_glider.position.x + ahead))
		ahead += 2.0
	var from_x: float = _glider.position.x
	var clear_of: float = maxf(highest_ground, _hazard_field.highest_spire_between(from_x - 5.0, from_x + REVIVE_LOOKAHEAD))
	_glider.revive(clear_of + REVIVE_CLEARANCE)
	_camera_rig.snap_to(_glider)
	GameState.resume_run()
	_results.visible = false


func _on_double_pressed() -> void:
	if GameState.phase == GameState.Phase.ENDED and not _orbs_doubled:
		AdService.show_rewarded(_on_double_ad_done)


func _on_double_ad_done(granted: bool) -> void:
	if not granted or GameState.phase != GameState.Phase.ENDED or _orbs_doubled:
		return
	_orbs_doubled = true
	SaveService.orbs += GameState.orbs
	SaveService.save_data()
	_results.show_doubled(GameState.orbs * 2)


func _on_orb_collected() -> void:
	_combo = _combo + 1 if _combo_time_left > 0.0 else 0
	_combo_time_left = COMBO_WINDOW
	_glider.add_light(_glider.tuning.orb_light)
	GameState.add_orb()
	AudioService.play_orb(_combo)
	_buzz(10)


func _on_glider_swooped() -> void:
	GameState.swooped.emit()
	AudioService.play_swoop()
	_buzz(30)
	_glider.scale = Vector3.ONE * SWOOP_POP_SCALE
	create_tween().tween_property(_glider, "scale", Vector3.ONE, 0.25)


## Re-applies the equipped glider and trail when either has changed.
func _apply_cosmetics() -> void:
	if SaveService.equipped_glider != _glider_id:
		_glider_id = SaveService.equipped_glider
		_body.apply(Catalog.glider(_glider_id))
	if SaveService.equipped_trail != _trail_id:
		_trail_id = SaveService.equipped_trail
		_atmosphere.set_trail(Catalog.trail(_trail_id))


func _buzz(msec: int) -> void:
	if SaveService.haptics:
		Input.vibrate_handheld(msec)
