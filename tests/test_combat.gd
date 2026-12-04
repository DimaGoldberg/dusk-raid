extends "res://tests/test_base.gd"

const ShotPoolScript: GDScript = preload("res://scenes/game/shot_pool.gd")
const EnemyScript: GDScript = preload("res://scenes/game/enemy.gd")
const EnemyFieldScript: GDScript = preload("res://scenes/game/enemy_field.gd")
const MissileRackScript: GDScript = preload("res://scenes/game/missile_rack.gd")
const PickupFieldScript: GDScript = preload("res://scenes/game/pickup_field.gd")
const PlayerJetScript: GDScript = preload("res://scenes/game/player_jet.gd")
const TUNING: CombatTuning = preload("res://data/combat_tuning.tres")

const BOUNDS: Rect2 = Rect2(0.0, 0.0, 720.0, 1280.0)
const FRAME: float = 1.0 / 60.0

var _destroyed: Array = []
var _explosions: int = 0
var _collected: Array = []


func _make_field() -> EnemyField:
	var field: EnemyField = EnemyFieldScript.new()
	field.destroyed.connect(func(enemy: Enemy) -> void: _destroyed.append(enemy))
	return field


func test_shots_move_and_leave_the_screen() -> void:
	var shots: ShotPool = ShotPoolScript.new()
	shots.fire(Vector2(360.0, 1000.0), Vector2(0.0, -1500.0))
	shots.advance(0.1, BOUNDS)
	assert_eq(shots.count(), 1, "shots still on screen")
	shots.advance(1.0, BOUNDS)
	assert_eq(shots.count(), 0, "shots after flying off the top")
	shots.free()


func test_hits_take_only_the_shots_that_touch() -> void:
	var shots: ShotPool = ShotPoolScript.new()
	shots.fire(Vector2(100.0, 100.0), Vector2.ZERO)
	shots.fire(Vector2(110.0, 100.0), Vector2.ZERO)
	shots.fire(Vector2(400.0, 100.0), Vector2.ZERO)
	assert_eq(shots.take_hits(Vector2(105.0, 100.0), 20.0), 2, "hits on the target")
	assert_eq(shots.count(), 1, "shots left")
	assert_eq(shots.take_hits(Vector2(105.0, 100.0), 20.0), 0, "hits on a second pass")
	shots.free()


func test_piercing_shot_passes_through_and_hits_each_enemy_once() -> void:
	var shots: ShotPool = ShotPoolScript.new()
	shots.fire(Vector2(100.0, 100.0), Vector2.ZERO, 1)
	assert_eq(shots.take_hits(Vector2(100.0, 100.0), 20.0, 11), 1, "first enemy is hit")
	assert_eq(shots.count(), 1, "the shot flies on")
	assert_eq(shots.take_hits(Vector2(100.0, 100.0), 20.0, 11), 0, "same enemy is not hit twice")
	assert_eq(shots.take_hits(Vector2(100.0, 100.0), 20.0, 22), 1, "second enemy is hit")
	assert_eq(shots.count(), 0, "the shot stops at the second enemy")
	shots.free()


func test_enemies_get_tougher_on_later_waves() -> void:
	var early: Enemy = EnemyScript.new()
	early.setup(Enemy.Kind.GUNSHIP, Vector2.ZERO, 0, 0.0)
	var late: Enemy = EnemyScript.new()
	late.setup(Enemy.Kind.GUNSHIP, Vector2.ZERO, 20, 0.0)
	assert_gt(late.hp, early.hp * 1.3, "gunship hp at level 20")


func test_enemy_is_destroyed_once() -> void:
	var field: EnemyField = _make_field()
	var drone: Enemy = field.spawn(Enemy.Kind.DRONE, Vector2(300.0, 300.0), 0)
	field.damage(drone, 1.0)
	assert_eq(_destroyed.size(), 0, "destroyed after one hit")
	assert_eq(field.enemies.size(), 1, "enemies after one hit")
	field.damage(drone, 5.0)
	field.damage(drone, 5.0)
	assert_eq(_destroyed.size(), 1, "destroyed signals")
	assert_eq(field.enemies.size(), 0, "enemies after the kill")
	field.free()


func test_blast_damages_only_what_is_in_reach() -> void:
	var field: EnemyField = _make_field()
	field.spawn(Enemy.Kind.DRONE, Vector2(300.0, 300.0), 0)
	field.spawn(Enemy.Kind.DRONE, Vector2(340.0, 300.0), 0)
	var far: Enemy = field.spawn(Enemy.Kind.DRONE, Vector2(700.0, 900.0), 0)
	field.damage_area(Vector2(320.0, 300.0), 100.0, 10.0)
	assert_eq(_destroyed.size(), 2, "enemies caught in the blast")
	assert_eq(field.enemies, [far] as Array[Enemy], "enemies left")
	field.free()


func test_missiles_go_for_the_toughest_enemy_on_screen() -> void:
	var field: EnemyField = _make_field()
	field.spawn(Enemy.Kind.DRONE, Vector2(360.0, 900.0), 0)
	var gunship: Enemy = field.spawn(Enemy.Kind.GUNSHIP, Vector2(100.0, 200.0), 0)
	field.spawn(Enemy.Kind.BOSS, Vector2(360.0, -500.0), 0)
	assert_eq(field.pick_target(Vector2(360.0, 1000.0), BOUNDS), gunship, "target")
	field.free()


func test_drones_fly_down_and_off_the_screen() -> void:
	var field: EnemyField = _make_field()
	var shots: ShotPool = ShotPoolScript.new()
	field.spawn(Enemy.Kind.DRONE, Vector2(360.0, -50.0), 0)
	for i: int in 60:
		field.advance(FRAME, BOUNDS, Vector2(360.0, 1000.0), shots)
	assert_gt(field.enemies[0].position.y, 150.0, "drone height after a second")
	for i: int in 600:
		field.advance(FRAME, BOUNDS, Vector2(360.0, 1000.0), shots)
	assert_eq(field.enemies.size(), 0, "drones after flying past")
	assert_eq(_destroyed.size(), 0, "an escaped drone is not a kill")
	assert_eq(shots.count(), 0, "drones never shoot")
	field.free()
	shots.free()


func test_gunship_holds_and_shoots_at_the_jet() -> void:
	var field: EnemyField = _make_field()
	var shots: ShotPool = ShotPoolScript.new()
	var gunship: Enemy = field.spawn(Enemy.Kind.GUNSHIP, Vector2(360.0, -50.0), 0)
	for i: int in 600:
		field.advance(FRAME, BOUNDS, Vector2(360.0, 1100.0), shots)
	assert_true(gunship.position.y > 150.0 and gunship.position.y < 400.0, "gunship should hold near the top")
	assert_gt(shots.count(), 2, "shots fired by the gunship")
	field.free()
	shots.free()


func test_missile_homes_in_and_destroys_its_target() -> void:
	var field: EnemyField = _make_field()
	var rack: MissileRack = MissileRackScript.new()
	rack.exploded.connect(func(_at: Vector2) -> void: _explosions += 1)
	var drone: Enemy = field.spawn(Enemy.Kind.DRONE, Vector2(120.0, 300.0), 0)
	rack.launch(Vector2(600.0, 1100.0), drone, TUNING)
	for i: int in 300:
		rack.advance(FRAME, BOUNDS, field, TUNING)
	assert_eq(_explosions, 1, "explosions")
	assert_eq(_destroyed, [drone], "enemies destroyed")
	assert_eq(rack.count(), 0, "missiles still flying")
	field.free()
	rack.free()


func test_missile_with_no_target_flies_off() -> void:
	var field: EnemyField = _make_field()
	var rack: MissileRack = MissileRackScript.new()
	rack.launch(Vector2(360.0, 1100.0), null, TUNING)
	for i: int in 300:
		rack.advance(FRAME, BOUNDS, field, TUNING)
	assert_eq(rack.count(), 0, "missiles still flying")
	field.free()
	rack.free()


func test_pickups_fly_to_a_nearby_jet_and_are_collected() -> void:
	var pickups: PickupField = PickupFieldScript.new()
	pickups.collected.connect(func(kind: PickupField.Kind) -> void: _collected.append(kind))
	var jet: Vector2 = Vector2(360.0, 1000.0)
	pickups.drop(PickupField.Kind.MISSILES, jet + Vector2(100.0, -60.0))
	pickups.drop(PickupField.Kind.CREDIT, Vector2(50.0, 100.0))
	for i: int in 30:
		pickups.advance(FRAME, BOUNDS, jet, TUNING.magnet_radius)
	assert_eq(_collected, [PickupField.Kind.MISSILES], "pickups collected")
	assert_eq(pickups.count(), 1, "pickups still falling")
	for i: int in 900:
		pickups.advance(FRAME, BOUNDS, jet, TUNING.magnet_radius)
	assert_eq(pickups.count(), 0, "pickups after falling off the bottom")
	pickups.free()


func test_jet_follows_steering_and_stays_on_screen() -> void:
	var jet: PlayerJet = PlayerJetScript.new()
	jet.tuning = TUNING
	jet.place(Vector2(360.0, 1000.0))
	jet.steer(Vector2(150.0, -200.0), BOUNDS)
	for i: int in 60:
		jet.advance(FRAME)
	assert_almost_eq(jet.position.x, 510.0, 1.0, "jet x after steering")
	assert_almost_eq(jet.position.y, 800.0, 1.0, "jet y after steering")
	jet.steer(Vector2(5000.0, 5000.0), BOUNDS)
	for i: int in 120:
		jet.advance(FRAME)
	assert_true(BOUNDS.has_point(jet.position), "jet should stay on screen")
	assert_lt(jet.position.x, BOUNDS.end.x - 10.0, "jet x at the right edge")
	jet.free()


func test_striker_lines_up_then_dives_at_the_jet() -> void:
	var field: EnemyField = _make_field()
	var shots: ShotPool = ShotPoolScript.new()
	var jet: Vector2 = Vector2(600.0, 1100.0)
	var striker: Enemy = field.spawn(Enemy.Kind.STRIKER, Vector2(200.0, -50.0), 0)
	# How long it takes to fly in varies a little from striker to striker; one
	# second in, none has committed yet, and by three seconds every one has.
	for i: int in 60:
		field.advance(FRAME, BOUNDS, jet, shots)
	assert_eq(striker.dive, Vector2.ZERO, "striker should still be lining up")
	for i: int in 120:
		field.advance(FRAME, BOUNDS, jet, shots)
	assert_gt(striker.dive.length(), 500.0, "dive speed")
	assert_gt(striker.dive.x, 0.0, "dive heads toward the jet's side")
	for i: int in 300:
		field.advance(FRAME, BOUNDS, jet, shots)
	assert_eq(field.enemies.size(), 0, "strikers after diving off the screen")
	assert_eq(shots.count(), 0, "strikers never shoot")
	field.free()
	shots.free()


func test_carrier_launches_drones_until_destroyed() -> void:
	var field: EnemyField = _make_field()
	var shots: ShotPool = ShotPoolScript.new()
	var carrier: Enemy = field.spawn(Enemy.Kind.CARRIER, Vector2(360.0, -50.0), 0)
	for i: int in 420:
		field.advance(FRAME, BOUNDS, Vector2(360.0, 1100.0), shots)
	assert_true(field.enemies.has(carrier), "carrier should hold on screen")
	assert_gt(field.enemies.size(), 2, "enemies on screen with a carrier at work")
	field.damage(carrier, 9999.0)
	var after: int = field.enemies.size()
	for i: int in 240:
		field.advance(FRAME, BOUNDS, Vector2(360.0, 1100.0), shots)
	assert_true(field.enemies.size() <= after, "no more drones once the carrier is gone")
	field.free()
	shots.free()


func test_ufo_fires_rings_and_ace_fires_single_shots() -> void:
	for kind: Enemy.Kind in [Enemy.Kind.UFO, Enemy.Kind.ACE]:
		var field: EnemyField = _make_field()
		var shots: ShotPool = ShotPoolScript.new()
		field.spawn(kind, Vector2(360.0, 60.0), 0)
		for i: int in 200:
			field.advance(FRAME, BOUNDS, Vector2(360.0, 1100.0), shots)
		assert_gt(shots.count(), 0, "shots from enemy kind %d" % kind)
		field.free()
		shots.free()


func test_heavy_tank_is_on_the_ground_and_tough() -> void:
	var heavy: Enemy = EnemyScript.new()
	heavy.setup(Enemy.Kind.HEAVY_TANK, Vector2.ZERO, 0, 0.0)
	var tank: Enemy = EnemyScript.new()
	tank.setup(Enemy.Kind.TANK, Vector2.ZERO, 0, 0.0)
	assert_true(heavy.is_grounded() and tank.is_grounded(), "both tanks are ground units")
	assert_gt(heavy.hp, tank.hp * 2.0, "heavy tank hp")


func test_each_boss_arrives_holds_near_the_top_and_attacks() -> void:
	for style: int in BossBrain.STYLES:
		var field: EnemyField = _make_field()
		var shots: ShotPool = ShotPoolScript.new()
		var boss: Enemy = field.spawn(Enemy.Kind.BOSS, Vector2(360.0, -70.0), 7)
		boss.style = style
		BossBrain.prepare(boss)
		var lowest: float = -INF
		var fired: int = 0
		for i: int in 900:
			field.advance(FRAME, BOUNDS, Vector2(360.0, 1100.0), shots)
			lowest = maxf(lowest, boss.position.y)
			fired = maxi(fired, shots.count())
			assert_true(boss.position.x > 0.0 and boss.position.x < BOUNDS.end.x, "boss %d wandered off the side" % style)
		assert_true(field.enemies.has(boss), "boss %d should still be there" % style)
		assert_gt(fired, 3, "shots in the air from boss %d" % style)
		if style == 1:
			assert_gt(lowest, BOUNDS.size.y * 0.6, "how far down the raider charges")
			assert_lt(boss.position.y, BOUNDS.size.y * 0.8, "where the raider is at the end")
		else:
			assert_lt(lowest, BOUNDS.size.y * 0.35, "lowest point boss %d reaches" % style)
		if style == 3:
			assert_gt(field.enemies.size(), 3, "enemies on screen with the hive and its escorts")
		field.free()
		shots.free()


func test_route_followers_leave_when_their_route_ends() -> void:
	var field: EnemyField = _make_field()
	var shots: ShotPool = ShotPoolScript.new()
	var drone: Enemy = field.spawn(Enemy.Kind.DRONE, Vector2(-80.0, 250.0), 0)
	drone.path = FlightPath.sweep(-1.0, 0.2, 0.1)
	var seen_on_screen: bool = false
	for i: int in 400:
		field.advance(FRAME, BOUNDS, Vector2(360.0, 1100.0), shots)
		seen_on_screen = seen_on_screen or BOUNDS.has_point(drone.position)
	assert_true(seen_on_screen, "a drone on a sweep should cross the screen")
	assert_eq(field.enemies.size(), 0, "enemies after the sweep has finished")
	assert_eq(_destroyed.size(), 0, "kills when a drone simply flew off")
	field.free()
	shots.free()
