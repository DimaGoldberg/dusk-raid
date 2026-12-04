extends "res://tests/test_base.gd"

const GliderScript: GDScript = preload("res://scenes/game/glider.gd")
const TerrainProfileScript: GDScript = preload("res://scenes/game/terrain_profile.gd")
const TUNING: GliderTuning = preload("res://data/glider_tuning.tres")

const FRAME: float = 1.0 / 60.0

var _crash_count: int = 0
var _light_out_count: int = 0
var _swoop_count: int = 0


## Project tuning with the light drain off, for tests about flight alone.
func _endless_tuning() -> GliderTuning:
	var tuning: GliderTuning = TUNING.duplicate()
	tuning.light_drain_per_second = 0.0
	tuning.light_drain_growth_per_km = 0.0
	return tuning


func _make_glider(terrain: TerrainProfile = null, tuning: GliderTuning = null) -> Glider:
	var glider: Glider = GliderScript.new()
	glider.tuning = tuning if tuning != null else _endless_tuning()
	glider.terrain = terrain
	glider.place(Vector2(0.0, 1000.0))
	glider.launch()
	return glider


func _fly(glider: Glider, seconds: float, holding: bool, frame: float = FRAME) -> void:
	glider.holding = holding
	for i: int in roundi(seconds / frame):
		glider.advance(frame)


func test_holding_dives_and_gains_speed() -> void:
	var held: Glider = _make_glider()
	var released: Glider = _make_glider()
	_fly(held, 2.0, true)
	_fly(released, 2.0, false)
	assert_lt(held.position.y, released.position.y - 5.0, "held glider height")
	assert_gt(held.velocity.x, released.velocity.x + 3.0, "held glider forward speed")
	assert_lt(held.velocity.y, 0.0, "held glider vertical speed")
	held.free()
	released.free()


func test_release_after_dive_climbs_then_loses_speed() -> void:
	var glider: Glider = _make_glider()
	_fly(glider, 3.0, true)
	var dive_speed: float = glider.velocity.x
	var lowest: float = glider.position.y
	var highest: float = lowest
	glider.holding = false
	for i: int in 240:
		glider.advance(FRAME)
		lowest = minf(lowest, glider.position.y)
		highest = maxf(highest, glider.position.y)
	assert_gt(highest, lowest + 4.0, "height regained after pulling out")
	assert_lt(glider.velocity.x, dive_speed - 3.0, "forward speed after the climb")
	glider.free()


func test_forward_speed_stays_within_limits() -> void:
	var glider: Glider = _make_glider()
	for holding: bool in [true, false, true, false]:
		glider.holding = holding
		for i: int in 600:
			glider.advance(FRAME)
			assert_true(glider.velocity.x >= TUNING.min_forward_speed, "below minimum forward speed")
			assert_true(glider.velocity.x <= TUNING.max_forward_speed, "above maximum forward speed")
	glider.free()


func test_sink_rate_is_bounded() -> void:
	var glider: Glider = _make_glider()
	_fly(glider, 20.0, true)
	var terminal: float = glider.velocity.y
	_fly(glider, 5.0, true)
	assert_almost_eq(glider.velocity.y, terminal, 0.01, "dive reaches a terminal sink rate")
	glider.free()


func test_flight_is_framerate_independent() -> void:
	var results: Array[Vector3] = []
	for frame: float in [1.0 / 30.0, 1.0 / 60.0, 1.0 / 144.0]:
		var glider: Glider = _make_glider()
		_fly(glider, 1.5, true, frame)
		_fly(glider, 2.0, false, frame)
		_fly(glider, 1.0, true, frame)
		results.append(glider.position)
		glider.free()
	assert_lt(results[0].distance_to(results[1]), 0.5, "30 fps against 60 fps")
	assert_lt(results[2].distance_to(results[1]), 0.5, "144 fps against 60 fps")


func test_hitting_the_ground_crashes_once() -> void:
	var terrain: TerrainProfile = TerrainProfileScript.new(5)
	var glider: Glider = _make_glider(terrain)
	glider.place(Vector2(-3.0, 1.2))
	glider.launch()
	glider.crashed.connect(func() -> void: _crash_count += 1)
	_fly(glider, 30.0, true)
	assert_eq(_crash_count, 1, "crash signals")
	assert_false(glider.flying, "still flying after a crash")
	var ground: float = terrain.height(glider.position.x)
	assert_almost_eq(glider.position.y, ground + TUNING.collision_radius, 0.001, "rests on the ground line")
	var resting: Vector3 = glider.position
	_fly(glider, 1.0, false)
	assert_eq(glider.position, resting, "position after the crash")
	glider.free()


func test_one_long_frame_cannot_tunnel_through_ground() -> void:
	var terrain: TerrainProfile = TerrainProfileScript.new(5)
	var glider: Glider = _make_glider(terrain)
	glider.place(Vector2(-3.0, 1.2))
	glider.launch()
	glider.holding = true
	glider.advance(30.0)
	assert_false(glider.flying, "still flying after a 30 second frame")
	assert_gt(glider.position.y, terrain.height(glider.position.x), "height against the ground")
	glider.free()


func test_never_touching_the_screen_ends_the_run() -> void:
	for noise_seed: int in 5:
		assert_lt(_fly_run(noise_seed, false), 1500.0, "hands-off distance, seed %d" % noise_seed)


func test_reasonable_play_keeps_the_run_going() -> void:
	for noise_seed: int in 8:
		assert_gt(_fly_run(noise_seed, true), 3000.0, "bot distance, seed %d" % noise_seed)


## Flies up to three minutes and returns the distance reached. With play_well
## the glider dives when it has room and pulls out before the ground.
func _fly_run(noise_seed: int, play_well: bool) -> float:
	var terrain: TerrainProfile = TerrainProfileScript.new(noise_seed)
	var glider: Glider = _make_glider(terrain)
	glider.place(Vector2(-3.0, 1.2))
	glider.launch()
	for i: int in 180 * 60:
		if not glider.flying:
			break
		glider.holding = play_well and _has_room_to_dive(glider, terrain)
		glider.advance(FRAME)
	var distance: float = glider.position.x
	glider.free()
	return distance


func _has_room_to_dive(glider: Glider, terrain: TerrainProfile) -> bool:
	var highest_ground: float = -INF
	var ahead: float = 0.0
	while ahead <= glider.velocity.x * 1.5:
		highest_ground = maxf(highest_ground, terrain.height(glider.position.x + ahead))
		ahead += 2.0
	var clearance: float = glider.position.y - highest_ground
	return clearance > 12.0 and glider.velocity.x < TUNING.max_forward_speed * 0.9


func test_light_drains_and_ends_the_run_once() -> void:
	var glider: Glider = _make_glider(null, TUNING)
	glider.light_ran_out.connect(func() -> void: _light_out_count += 1)
	_fly(glider, 5.0, false)
	assert_almost_eq(glider.light, 1.0 - 5.0 * TUNING.light_drain_per_second, 0.02, "light after 5 seconds")
	assert_true(glider.flying, "should still fly with light left")
	_fly(glider, 60.0, false)
	assert_eq(glider.light, 0.0, "light at the end")
	assert_false(glider.flying, "should stop flying with no light")
	assert_eq(_light_out_count, 1, "light-out signals")
	glider.free()


func test_light_drains_faster_further_out() -> void:
	var near: Glider = _make_glider(null, TUNING)
	var far: Glider = _make_glider(null, TUNING)
	far.position.x = 5000.0
	_fly(near, 2.0, false)
	_fly(far, 2.0, false)
	assert_lt(far.light, near.light - 0.05, "light 5 km out")
	near.free()
	far.free()


func test_orb_light_tops_out_at_full() -> void:
	var glider: Glider = _make_glider()
	glider.light = 0.5
	glider.add_light(0.2)
	assert_almost_eq(glider.light, 0.7, 0.0001, "light after an orb")
	glider.add_light(5.0)
	assert_eq(glider.light, 1.0, "light after too many orbs")
	glider.free()


func test_revive_restores_flight_with_partial_light() -> void:
	var glider: Glider = _make_glider(null, TUNING)
	_fly(glider, 60.0, false)
	glider.revive(500.0)
	assert_true(glider.flying, "should fly after a continue")
	assert_eq(glider.light, TUNING.continue_light, "light after a continue")
	assert_eq(glider.position.y, 500.0, "height after a continue")
	glider.free()


## Sets up a fast, low dive over the cliff face, which is steeply downhill.
func _dive_over_cliff(forward_speed: float, clearance: float) -> Glider:
	var terrain: TerrainProfile = TerrainProfileScript.new(5)
	var glider: Glider = _make_glider(terrain)
	glider.swooped.connect(func() -> void: _swoop_count += 1)
	glider.position = Vector3(4.0, terrain.height(4.0) + clearance, 0.0)
	glider.velocity = Vector2(forward_speed, -5.0)
	glider.holding = true
	glider.advance(FRAME)
	return glider


func test_release_low_and_fast_over_a_downslope_swoops() -> void:
	var glider: Glider = _dive_over_cliff(22.0, 4.0)
	var before: float = glider.velocity.x
	glider.holding = false
	glider.advance(FRAME)
	assert_eq(_swoop_count, 1, "swoops")
	assert_gt(glider.velocity.x, before + TUNING.swoop_boost - 1.0, "forward speed after the swoop")
	assert_gt(glider.velocity.y, 0.0, "vertical speed after the swoop")
	glider.free()


func test_swoop_needs_speed() -> void:
	var glider: Glider = _dive_over_cliff(TUNING.swoop_min_speed - 4.0, 4.0)
	glider.holding = false
	glider.advance(FRAME)
	assert_eq(_swoop_count, 0, "swoops when slow")
	glider.free()


func test_swoop_needs_to_be_near_the_ground() -> void:
	var glider: Glider = _dive_over_cliff(22.0, TUNING.swoop_max_clearance + 10.0)
	glider.holding = false
	glider.advance(FRAME)
	assert_eq(_swoop_count, 0, "swoops when high")
	glider.free()


func test_swoop_window_expires() -> void:
	var glider: Glider = _dive_over_cliff(22.0, 4.0)
	# Carry on holding well clear of the ground until the window has passed.
	glider.position.y += 400.0
	_fly(glider, TUNING.swoop_window + 0.2, true)
	glider.holding = false
	glider.advance(FRAME)
	assert_eq(_swoop_count, 0, "swoops after the window")
	glider.free()


func test_swoop_can_pass_top_speed_only_for_a_while() -> void:
	var glider: Glider = _dive_over_cliff(TUNING.max_forward_speed, 4.0)
	glider.position.y += 400.0
	glider.holding = false
	glider.advance(FRAME)
	assert_gt(glider.velocity.x, TUNING.max_forward_speed + 1.0, "speed just after the swoop")
	_fly(glider, 5.0, true)
	assert_true(glider.velocity.x <= TUNING.max_forward_speed, "speed should fall back under the maximum")
	glider.free()
