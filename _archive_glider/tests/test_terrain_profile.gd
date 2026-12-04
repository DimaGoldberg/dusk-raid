extends "res://tests/test_base.gd"

const TerrainProfileScript: GDScript = preload("res://scenes/game/terrain_profile.gd")


func test_same_seed_gives_same_ground() -> void:
	var a: TerrainProfile = TerrainProfileScript.new(42)
	var b: TerrainProfile = TerrainProfileScript.new(42)
	for x: int in range(0, 2000, 37):
		assert_eq(a.height(x), b.height(x), "height at %d" % x)


func test_different_seeds_give_different_ground() -> void:
	var a: TerrainProfile = TerrainProfileScript.new(1)
	var b: TerrainProfile = TerrainProfileScript.new(2)
	var differing: int = 0
	for x: int in range(200, 2000, 50):
		if not is_equal_approx(a.height(x), b.height(x)):
			differing += 1
	assert_gt(differing, 30, "sample points that differ")


func test_launch_plateau_is_flat() -> void:
	var profile: TerrainProfile = TerrainProfileScript.new(7)
	for x: int in range(-300, 1):
		assert_eq(profile.height(x), 0.0, "plateau height at %d" % x)


func test_cliff_drops_away_after_the_edge() -> void:
	var profile: TerrainProfile = TerrainProfileScript.new(7)
	assert_lt(profile.height(TerrainProfile.CLIFF_WIDTH), -TerrainProfile.CLIFF_DROP * 0.9, "foot of the cliff")


func test_ground_is_continuous() -> void:
	var profile: TerrainProfile = TerrainProfileScript.new(11)
	var x: float = -5.0
	while x < 3000.0:
		assert_lt(absf(profile.height(x + 0.1) - profile.height(x)), 1.0, "jump at %.1f" % x)
		x += 0.1


func test_ground_trends_downhill() -> void:
	var profile: TerrainProfile = TerrainProfileScript.new(3)
	assert_lt(profile.height(5000.0), profile.height(1000.0) - 400.0, "height lost over 4 km")


func test_river_floods_valleys_but_not_the_launch() -> void:
	var biome: BiomeDef = preload("res://data/biomes/sunken_valley.tres")
	var profile: TerrainProfile = TerrainProfileScript.new(9, biome)
	assert_true(profile.has_water, "sunken valley should have a river")
	assert_eq(profile.height(TerrainProfile.CLIFF_WIDTH), profile.ground_height(TerrainProfile.CLIFF_WIDTH), "foot of the cliff is dry")
	var flooded: int = 0
	var dry: int = 0
	var x: float = 300.0
	while x < 6000.0:
		assert_true(profile.height(x) >= profile.ground_height(x), "surface under the ground at %.0f" % x)
		assert_true(profile.height(x) >= profile.water_height(x), "surface under the water at %.0f" % x)
		if profile.height(x) > profile.ground_height(x):
			flooded += 1
		else:
			dry += 1
		x += 5.0
	assert_gt(flooded, 50, "flooded sample points")
	assert_gt(dry, flooded, "dry sample points")
