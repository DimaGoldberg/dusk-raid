extends "res://tests/test_base.gd"

const TerrainProfileScript: GDScript = preload("res://scenes/game/terrain_profile.gd")
const HazardLayoutScript: GDScript = preload("res://scenes/game/hazard_layout.gd")
const OrbLayoutScript: GDScript = preload("res://scenes/game/orb_layout.gd")
const EMBER_HILLS: BiomeDef = preload("res://data/biomes/ember_hills.tres")


func _make_layout(layout_seed: int, biome: BiomeDef = EMBER_HILLS) -> HazardLayout:
	return HazardLayoutScript.new(TerrainProfileScript.new(layout_seed, biome), biome, layout_seed)


func _spire(half_width: float, height: float) -> HazardLayout.Hazard:
	var hazard: HazardLayout.Hazard = HazardLayout.Hazard.new()
	hazard.kind = HazardLayout.Kind.SPIRE
	hazard.position = Vector2(100.0, 0.0)
	hazard.half_width = half_width
	hazard.height = height
	return hazard


func test_same_seed_gives_same_hazards() -> void:
	var a: HazardLayout = _make_layout(3)
	var b: HazardLayout = _make_layout(3)
	for cell: int in 80:
		var first: HazardLayout.Hazard = a.hazard_in_cell(cell)
		var second: HazardLayout.Hazard = b.hazard_in_cell(cell)
		assert_eq(first == null, second == null, "cell %d has a hazard" % cell)
		if first != null and second != null:
			assert_eq(first.kind, second.kind, "kind in cell %d" % cell)
			assert_eq(first.position, second.position, "position in cell %d" % cell)


func test_run_opens_with_clear_sky() -> void:
	var layout: HazardLayout = _make_layout(3)
	for cell: int in range(-2, HazardLayout.FIRST_CELL):
		assert_true(layout.hazard_in_cell(cell) == null, "cell %d should be clear" % cell)


func test_hazards_stay_inside_their_cell() -> void:
	var layout: HazardLayout = _make_layout(8)
	for cell: int in range(HazardLayout.FIRST_CELL, 300):
		var hazard: HazardLayout.Hazard = layout.hazard_in_cell(cell)
		if hazard == null:
			continue
		assert_eq(layout.cell_of(hazard.position.x - hazard.half_width), cell, "left edge, cell %d" % cell)
		assert_eq(layout.cell_of(hazard.position.x + hazard.half_width), cell, "right edge, cell %d" % cell)


func test_every_kind_appears_at_about_its_chance() -> void:
	var layout: HazardLayout = _make_layout(12)
	var counts: Dictionary = {HazardLayout.Kind.SPIRE: 0, HazardLayout.Kind.GUST: 0, HazardLayout.Kind.DARK_CLOUD: 0}
	var cells: int = 2000
	for cell: int in range(HazardLayout.FIRST_CELL, HazardLayout.FIRST_CELL + cells):
		var hazard: HazardLayout.Hazard = layout.hazard_in_cell(cell)
		if hazard != null:
			counts[hazard.kind] += 1
	assert_almost_eq(counts[HazardLayout.Kind.SPIRE] / float(cells), EMBER_HILLS.spire_chance, 0.04, "spire share")
	assert_almost_eq(counts[HazardLayout.Kind.GUST] / float(cells), EMBER_HILLS.gust_chance, 0.04, "gust share")
	assert_almost_eq(counts[HazardLayout.Kind.DARK_CLOUD] / float(cells), EMBER_HILLS.dark_cloud_chance, 0.04, "cloud share")


func test_spire_is_hit_at_its_base_but_not_beside_its_tip() -> void:
	var spire: HazardLayout.Hazard = _spire(3.0, 20.0)
	assert_true(spire.contains(Vector2(100.0, 5.0), 0.5), "centre of the spire should hit")
	assert_true(spire.contains(Vector2(102.5, 1.0), 0.5), "edge of the base should hit")
	assert_false(spire.contains(Vector2(102.5, 19.0), 0.5), "beside the tip should miss")
	assert_false(spire.contains(Vector2(100.0, 21.0), 0.5), "above the tip should miss")
	assert_false(spire.contains(Vector2(104.0, 1.0), 0.5), "clear of the base should miss")


func test_gust_and_cloud_cover_their_area() -> void:
	var gust: HazardLayout.Hazard = HazardLayout.Hazard.new()
	gust.kind = HazardLayout.Kind.GUST
	gust.position = Vector2(0.0, 10.0)
	gust.half_width = 20.0
	gust.height = 40.0
	assert_true(gust.contains(Vector2(15.0, 30.0), 0.5), "inside the gust")
	assert_false(gust.contains(Vector2(25.0, 30.0), 0.5), "beside the gust")
	assert_false(gust.contains(Vector2(0.0, 60.0), 0.5), "above the gust")
	var cloud: HazardLayout.Hazard = HazardLayout.Hazard.new()
	cloud.kind = HazardLayout.Kind.DARK_CLOUD
	cloud.position = Vector2(0.0, 10.0)
	cloud.half_width = 20.0
	cloud.height = 10.0
	assert_true(cloud.contains(Vector2(0.0, 15.0), 0.5), "middle of the cloud")
	assert_false(cloud.contains(Vector2(19.0, 19.0), 0.5), "corner outside the cloud's oval")


func test_orbs_keep_clear_of_spires() -> void:
	var terrain: TerrainProfile = TerrainProfileScript.new(6, EMBER_HILLS)
	var hazards: HazardLayout = HazardLayoutScript.new(terrain, EMBER_HILLS, 6)
	var orbs: OrbLayout = OrbLayoutScript.new(terrain, 6, hazards)
	var spires: int = 0
	for cell: int in range(HazardLayout.FIRST_CELL, 400):
		var hazard: HazardLayout.Hazard = hazards.hazard_in_cell(cell)
		if hazard == null or hazard.kind != HazardLayout.Kind.SPIRE:
			continue
		spires += 1
		for orb_cell: int in [orbs.cell_of(hazard.position.x) - 1, orbs.cell_of(hazard.position.x), orbs.cell_of(hazard.position.x) + 1]:
			for orb: Vector2 in orbs.orbs_in_cell(orb_cell):
				assert_true(absf(orb.x - hazard.position.x) > hazard.half_width + OrbLayout.SPIRE_CLEARANCE,
						"orb at %.1f sits too close to the spire at %.1f" % [orb.x, hazard.position.x])
	assert_gt(spires, 20, "spires checked")
