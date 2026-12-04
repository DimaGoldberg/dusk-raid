extends "res://tests/test_base.gd"

const FlightPathScript: GDScript = preload("res://scenes/game/flight_path.gd")
const BOUNDS: Rect2 = Rect2(0.0, 0.0, 720.0, 1280.0)


func _every_route() -> Array[FlightPath]:
	var routes: Array[FlightPath] = [
		FlightPath.sweep(-1.0, 0.2, 0.14), FlightPath.sweep(1.0, 0.3, 0.08),
		FlightPath.rise(0.3, 1.0), FlightPath.orbit(0.5, 130.0, 1.0),
		FlightPath.snake(0.5, 150.0, 0.0), FlightPath.loop(-1.0), FlightPath.loop(1.0),
		FlightPath.pincer(-1.0, 0.2, 0.4), FlightPath.pincer(1.0, 0.2, 0.6),
	]
	return routes


func test_every_route_starts_and_ends_off_screen() -> void:
	for route: FlightPath in _every_route():
		var length: float = route.duration(BOUNDS)
		assert_true(length > 1.0 and length < 20.0, "route %d lasts %.1f seconds" % [route.kind, length])
		assert_false(BOUNDS.has_point(route.position(0.0, BOUNDS)), "route %d should start off screen" % route.kind)
		assert_false(BOUNDS.has_point(route.position(length, BOUNDS)), "route %d should end off screen" % route.kind)
		assert_false(route.is_done(length * 0.5, BOUNDS), "route %d is not done half way" % route.kind)
		assert_true(route.is_done(length + 0.01, BOUNDS), "route %d is done at its end" % route.kind)


func test_every_route_crosses_the_screen_without_jumps() -> void:
	for route: FlightPath in _every_route():
		var length: float = route.duration(BOUNDS)
		var on_screen: int = 0
		var before: Vector2 = route.position(0.0, BOUNDS)
		var steps: int = int(length * 60.0)
		for i: int in range(1, steps + 1):
			var at: Vector2 = route.position(i / 60.0, BOUNDS)
			assert_lt(at.distance_to(before), 30.0, "route %d jump at step %d" % [route.kind, i])
			if BOUNDS.has_point(at):
				on_screen += 1
			before = at
		assert_gt(on_screen, 60, "frames route %d spends on screen" % route.kind)


func test_sweep_crosses_from_its_own_side() -> void:
	var from_left: FlightPath = FlightPath.sweep(-1.0, 0.2, 0.1)
	assert_lt(from_left.position(0.0, BOUNDS).x, 0.0, "start of a sweep from the left")
	assert_gt(from_left.position(from_left.duration(BOUNDS), BOUNDS).x, BOUNDS.end.x, "end of a sweep from the left")
	var from_right: FlightPath = FlightPath.sweep(1.0, 0.2, 0.1)
	assert_gt(from_right.position(0.0, BOUNDS).x, BOUNDS.end.x, "start of a sweep from the right")


func test_rise_comes_from_below_reaches_the_top_and_goes_back_down() -> void:
	var route: FlightPath = FlightPath.rise(0.3, 1.0)
	assert_gt(route.position(0.0, BOUNDS).y, BOUNDS.end.y, "start of a climb from behind")
	var highest: float = INF
	for i: int in int(route.duration(BOUNDS) * 60.0):
		highest = minf(highest, route.position(i / 60.0, BOUNDS).y)
	assert_lt(highest, BOUNDS.size.y * 0.25, "highest point of a climb from behind")
	assert_gt(route.position(route.duration(BOUNDS), BOUNDS).y, BOUNDS.end.y, "end of a climb from behind")
	assert_true(route.enters_off_top(), "a climb from behind is warned about")
	assert_false(FlightPath.snake(0.5, 150.0, 0.0).enters_off_top(), "a snake from the top is not")


func test_ring_members_keep_their_distance_from_the_centre() -> void:
	var a: FlightPath = FlightPath.orbit(0.5, 130.0, 0.0)
	var b: FlightPath = FlightPath.orbit(0.5, 130.0, PI)
	for i: int in 200:
		var age: float = i / 30.0
		assert_almost_eq(a.position(age, BOUNDS).distance_to(b.position(age, BOUNDS)), 260.0, 0.5, "ring width at %.1f s" % age)


func test_escort_circles_its_leader_until_the_leader_is_gone() -> void:
	var field: EnemyField = EnemyField.new()
	var shots: ShotPool = ShotPool.new()
	var leader: Enemy = field.spawn(Enemy.Kind.GUNSHIP, Vector2(360.0, 300.0), 0)
	var escort: Enemy = field.spawn(Enemy.Kind.DRONE, Vector2(360.0, 300.0), 0)
	escort.path = FlightPath.escort(leader, 150.0, 0.0)
	for i: int in 60:
		field.advance(1.0 / 60.0, BOUNDS, Vector2(360.0, 1100.0), shots)
	assert_almost_eq(escort.position.distance_to(leader.position), 150.0, 6.0, "escort distance from its leader")
	field.damage(leader, 9999.0)
	field.advance(1.0 / 60.0, BOUNDS, Vector2(360.0, 1100.0), shots)
	assert_true(escort.path == null, "escort should break away once its leader is destroyed")
	var before: float = escort.position.y
	for i: int in 30:
		field.advance(1.0 / 60.0, BOUNDS, Vector2(360.0, 1100.0), shots)
	assert_gt(escort.position.y, before + 50.0, "escort flies down after breaking away")
	field.free()
	shots.free()


func test_nothing_climbs_up_from_under_the_jet() -> void:
	for jet_x: float in [60.0, 200.0, 360.0, 520.0, 680.0]:
		for step: int in 21:
			var across: float = step / 20.0
			var lane: float = WaveRunner.clear_lane(across, BOUNDS, jet_x)
			var x: float = lane * BOUNDS.size.x
			assert_true(absf(x - jet_x) >= WaveRunner.REAR_CLEARANCE - 0.01,
					"lane %.2f with the jet at %.0f starts %.0f away" % [across, jet_x, absf(x - jet_x)])
			assert_true(x > -1.0 and x < BOUNDS.size.x + 1.0, "lane %.2f with the jet at %.0f stays on screen" % [across, jet_x])
	assert_eq(WaveRunner.clear_lane(0.9, BOUNDS, 100.0), 0.9, "a lane well clear of the jet is left alone")
