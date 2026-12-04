extends "res://tests/test_base.gd"

const WaveDirectorScript: GDScript = preload("res://scenes/game/wave_director.gd")


func _describe(spawns: Array) -> Array:
	var out: Array = []
	for spawn: WaveDirector.Spawn in spawns:
		out.append([spawn.kind, spawn.across, spawn.delay])
	return out


func test_same_seed_gives_the_same_run() -> void:
	var a: WaveDirector = WaveDirectorScript.new(77)
	var b: WaveDirector = WaveDirectorScript.new(77)
	for number: int in range(1, 60):
		assert_eq(_describe(a.wave(number)), _describe(b.wave(number)), "wave %d" % number)


func test_different_seeds_give_different_runs() -> void:
	var a: WaveDirector = WaveDirectorScript.new(1)
	var b: WaveDirector = WaveDirectorScript.new(2)
	var differing: int = 0
	for number: int in range(1, 40):
		if _describe(a.wave(number)) != _describe(b.wave(number)):
			differing += 1
	assert_gt(differing, 15, "waves that differ")


func test_every_wave_brings_something() -> void:
	var director: WaveDirector = WaveDirectorScript.new(5)
	for number: int in range(1, 100):
		assert_gt(director.wave(number).size(), 0, "enemies in wave %d" % number)


func test_a_run_opens_gently() -> void:
	for run_seed: int in 20:
		var director: WaveDirector = WaveDirectorScript.new(run_seed)
		for spawn: WaveDirector.Spawn in director.wave(1):
			assert_eq(spawn.kind, Enemy.Kind.DRONE, "kind in wave 1, seed %d" % run_seed)
			assert_true(spawn.path == null, "wave 1 should come straight down from the top, seed %d" % run_seed)
		for spawn: WaveDirector.Spawn in director.wave(2):
			assert_true(spawn.kind in [Enemy.Kind.DRONE, Enemy.Kind.TANK, Enemy.Kind.FIELD_TANK], "kind %d in wave 2, seed %d" % [spawn.kind, run_seed])


func test_every_level_has_tanks() -> void:
	for run_seed: int in 20:
		var director: WaveDirector = WaveDirectorScript.new(run_seed)
		for level: int in 4:
			for in_level: int in WaveDirector.TANK_WAVES:
				var tanks: int = 0
				for spawn: WaveDirector.Spawn in director.wave(level * WaveDirector.BOSS_EVERY + in_level):
					if spawn.kind in [Enemy.Kind.TANK, Enemy.Kind.FIELD_TANK]:
						tanks += 1
				assert_gt(tanks, 0, "tanks in wave %d of level %d, seed %d" % [in_level, level + 1, run_seed])


func test_second_level_is_only_a_little_tougher_than_the_first() -> void:
	var early: Enemy = Enemy.new()
	early.setup(Enemy.Kind.GUNSHIP, Vector2.ZERO, 0, 0.0)
	var level_two: Enemy = Enemy.new()
	level_two.setup(Enemy.Kind.GUNSHIP, Vector2.ZERO, WaveDirector.BOSS_EVERY, 0.0)
	assert_lt(level_two.hp, early.hp * 1.3, "gunship hp at the start of level 2")
	var director: WaveDirector = WaveDirectorScript.new(3)
	assert_gt(director.gap_after(WaveDirector.BOSS_EVERY + 1), 3.5, "seconds between waves early in level 2")


func test_boss_comes_alone_on_every_eighth_wave() -> void:
	var director: WaveDirector = WaveDirectorScript.new(9)
	for number: int in range(1, 50):
		var spawns: Array = director.wave(number)
		var bosses: int = 0
		for spawn: WaveDirector.Spawn in spawns:
			if spawn.kind == Enemy.Kind.BOSS:
				bosses += 1
		if number % WaveDirector.BOSS_EVERY == 0:
			assert_eq(bosses, 1, "bosses in wave %d" % number)
			assert_eq(spawns.size(), 1, "enemies in boss wave %d" % number)
		else:
			assert_eq(bosses, 0, "bosses in wave %d" % number)


func test_spawns_stay_near_the_screen_and_arrive_soon() -> void:
	var director: WaveDirector = WaveDirectorScript.new(13)
	for number: int in range(1, 120):
		for spawn: WaveDirector.Spawn in director.wave(number):
			assert_true(spawn.across > -0.15 and spawn.across < 1.15, "wave %d spawn at %.2f across" % [number, spawn.across])
			assert_true(spawn.delay >= 0.0 and spawn.delay < 6.0, "wave %d spawn delay %.2f" % [number, spawn.delay])


func test_all_enemy_kinds_show_up_across_a_few_runs() -> void:
	var seen: Dictionary = {}
	for run_seed: int in 6:
		var director: WaveDirector = WaveDirectorScript.new(run_seed)
		for number: int in range(1, 65):
			for spawn: WaveDirector.Spawn in director.wave(number):
				seen[spawn.kind] = true
	for kind: int in Enemy.Kind.values():
		assert_true(seen.has(kind), "enemy kind %d never appeared" % kind)


## The routes enemies fly in a level, gathered over many seeds.
func _routes_in_level(level: int) -> Dictionary:
	var routes: Dictionary = {}
	for run_seed: int in 30:
		var director: WaveDirector = WaveDirectorScript.new(run_seed)
		for in_level: int in range(1, WaveDirector.BOSS_EVERY):
			for spawn: WaveDirector.Spawn in director.wave((level - 1) * WaveDirector.BOSS_EVERY + in_level):
				if spawn.path != null:
					routes[spawn.path.kind] = true
	return routes


func test_each_level_theme_fights_differently() -> void:
	var patrol: Dictionary = _routes_in_level(1)
	var ambush: Dictionary = _routes_in_level(2)
	var armour: Dictionary = _routes_in_level(3)
	var swarm: Dictionary = _routes_in_level(4)
	assert_false(patrol.has(FlightPath.Kind.RISE), "level 1 should have nothing coming from behind")
	assert_true(ambush.has(FlightPath.Kind.RISE), "the ambush level should attack from behind")
	assert_true(ambush.has(FlightPath.Kind.PINCER), "the ambush level should close in from both sides")
	assert_true(swarm.has(FlightPath.Kind.ORBIT), "the swarm level should bring rings")
	assert_false(armour.has(FlightPath.Kind.ORBIT) or armour.has(FlightPath.Kind.SNAKE), "the armour level should have no rings or snakes")
	assert_true(patrol != ambush and ambush != swarm and patrol != swarm, "themes should use different sets of routes")
	assert_eq(WaveDirector.theme_of_level(1), WaveDirector.theme_of_level(5), "themes repeat every four levels")
	for level: int in range(1, 5):
		assert_true(WaveDirector.theme_name(level) != "", "level %d has a theme name" % level)


func test_the_armour_level_always_has_tanks_and_each_level_its_own_boss() -> void:
	var director: WaveDirector = WaveDirectorScript.new(4)
	for in_level: int in range(1, WaveDirector.BOSS_EVERY):
		var tanks: int = 0
		for spawn: WaveDirector.Spawn in director.wave(2 * WaveDirector.BOSS_EVERY + in_level):
			if spawn.kind == Enemy.Kind.TANK or spawn.kind == Enemy.Kind.HEAVY_TANK:
				tanks += 1
		assert_gt(tanks, 0, "tanks in wave %d of the armour level" % in_level)
	var styles: Dictionary = {}
	for level: int in range(1, 5):
		styles[director.wave(level * WaveDirector.BOSS_EVERY)[0].style] = true
	assert_eq(styles.size(), 4, "different bosses over four levels")


func test_waves_come_faster_but_never_too_fast() -> void:
	var director: WaveDirector = WaveDirectorScript.new(1)
	assert_lt(director.gap_after(20), director.gap_after(1), "gap after wave 20")
	assert_eq(director.gap_after(500), WaveDirector.GAP_MIN, "gap late in a run")
