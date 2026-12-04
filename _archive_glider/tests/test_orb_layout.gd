extends "res://tests/test_base.gd"

const TerrainProfileScript: GDScript = preload("res://scenes/game/terrain_profile.gd")
const OrbLayoutScript: GDScript = preload("res://scenes/game/orb_layout.gd")


func _make_layout(layout_seed: int) -> OrbLayout:
	return OrbLayoutScript.new(TerrainProfileScript.new(layout_seed), layout_seed)


func test_same_seed_gives_same_orbs() -> void:
	var a: OrbLayout = _make_layout(9)
	var b: OrbLayout = _make_layout(9)
	for cell: int in 40:
		assert_eq(a.orbs_in_cell(cell), b.orbs_in_cell(cell), "cell %d" % cell)


func test_launch_area_has_no_orbs() -> void:
	var layout: OrbLayout = _make_layout(9)
	for cell: int in range(-3, OrbLayout.FIRST_CELL):
		assert_eq(layout.orbs_in_cell(cell).size(), 0, "orbs in cell %d" % cell)


func test_orbs_sit_above_the_ground_inside_their_cell() -> void:
	var terrain: TerrainProfile = TerrainProfileScript.new(4)
	var layout: OrbLayout = OrbLayoutScript.new(terrain, 4)
	for cell: int in range(OrbLayout.FIRST_CELL, 200):
		for orb: Vector2 in layout.orbs_in_cell(cell):
			assert_eq(layout.cell_of(orb.x), cell, "cell of orb at %.1f" % orb.x)
			assert_true(orb.y >= terrain.height(orb.x) + OrbLayout.MIN_CLEARANCE - 0.001,
					"orb at %.1f is too close to the ground" % orb.x)


func test_most_cells_have_orbs() -> void:
	var layout: OrbLayout = _make_layout(21)
	var filled: int = 0
	var total: int = 0
	for cell: int in range(OrbLayout.FIRST_CELL, OrbLayout.FIRST_CELL + 200):
		var count: int = layout.orbs_in_cell(cell).size()
		total += count
		if count > 0:
			filled += 1
	assert_gt(filled, 140, "cells with orbs out of 200")
	assert_lt(filled, 200, "cells with orbs out of 200")
	assert_gt(total, 600, "orbs across 200 cells")
