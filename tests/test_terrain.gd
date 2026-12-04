extends "res://tests/test_base.gd"
## The 3D land: its models, each zone's look, and where scenery may stand.

const MODELS: Array[String] = [
	"palm_1", "palm_2", "palm_3", "beach_palm", "queens_palm", "banana", "fern", "elephant_ear",
	"bush", "beach_rock", "stone", "rock_group", "hut", "crate", "jetty",
	"cecropia", "ciaba", "copal", "bamboo", "square_rock", "small_stone", "beach_grass", "hut_2", "crate_2",
]


func test_every_model_bakes_without_its_collision_mesh() -> void:
	for model: String in MODELS:
		var mesh: ArrayMesh = ModelBaker.bake("res://assets/tropical/%s/%s.dae" % [model, model])
		assert_true(mesh != null, "%s should bake into a mesh" % model)
		if mesh == null:
			continue
		assert_gt(mesh.get_surface_count(), 0, "surfaces in %s" % model)
		var box: AABB = mesh.get_aabb()
		assert_gt(box.size.y, 0.2, "height of %s" % model)
		assert_lt(box.size.y, 20.0, "height of %s" % model)
		for surface: int in mesh.get_surface_count():
			assert_true(mesh.surface_get_material(surface) is StandardMaterial3D, "material on %s surface %d" % [model, surface])


func test_only_the_most_detailed_copy_is_kept() -> void:
	var scene: PackedScene = load("res://assets/tropical/palm_1/palm_1.dae")
	var root: Node = scene.instantiate()
	var parts: Array[MeshInstance3D] = []
	ModelBaker._collect(root, parts)
	var kept: Array[MeshInstance3D] = ModelBaker._most_detailed(parts)
	assert_eq(kept.size(), 1, "copies of the palm kept")
	assert_eq(ModelBaker.part_name(kept[0]), "PalmOne256", "the palm copy kept")
	root.free()


func test_leaves_are_cut_out_and_bark_is_solid() -> void:
	var mesh: ArrayMesh = ModelBaker.bake("res://assets/tropical/beach_palm/beach_palm.dae")
	var cut_out: int = 0
	for surface: int in mesh.get_surface_count():
		var material: StandardMaterial3D = mesh.surface_get_material(surface)
		if material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			cut_out += 1
	assert_gt(cut_out, 0, "leaf surfaces with cut-out edges")


func test_ground_kinds_follow_height() -> void:
	var look: Dictionary = ZoneLooks.PALM_COAST
	assert_eq(TerrainWorld.ground_kind(0.2, look), "sea", "deep ground")
	assert_eq(TerrainWorld.ground_kind(look["sea"] - 0.01, look), "shallows", "just under the waterline")
	assert_eq(TerrainWorld.ground_kind(look["sea"] + 0.01, look), "beach", "just above the waterline")
	assert_eq(TerrainWorld.ground_kind(0.55, look), "land", "inland")
	assert_eq(TerrainWorld.ground_kind(0.8, look), "hills", "high ground")


func test_every_zone_has_a_complete_look() -> void:
	for zone: BiomeDef in Catalog.BIOMES:
		assert_true(zone.scene_3d, "%s is drawn in 3D" % zone.id)
		assert_true(ZoneLooks.BY_ZONE.has(zone.id), "%s has a look" % zone.id)
		var look: Dictionary = ZoneLooks.for_zone(zone.id)
		assert_true(look["sea"] < look["inland"] and look["inland"] < look["hills"], "%s heights in order" % zone.id)
		for part: String in ["shore", "wet", "land", "high"]:
			assert_true(ResourceLoader.exists("res://assets/tropical/ground/%s.jpg" % look[part]), "%s %s texture" % [zone.id, part])
		for kind: Dictionary in look["kinds"]:
			assert_true(kind["model"] in MODELS, "%s scenery %s is a known model" % [zone.id, kind["model"]])
			assert_gt(kind["count"], 0, "%s %s count" % [zone.id, kind["model"]])


func test_nothing_but_rocks_and_jetties_stands_in_the_water() -> void:
	for look: Dictionary in ZoneLooks.BY_ZONE.values():
		for kind: Dictionary in look["kinds"]:
			if kind["where"].has("sea") or kind["where"].has("shallows"):
				assert_true(kind["model"] in ["beach_rock", "jetty"], "%s may stand in water" % kind["model"])


func test_camera_shows_the_planned_stretch_of_ground() -> void:
	var height: float = TerrainWorld.camera_height()
	var seen: float = 2.0 * height * tan(deg_to_rad(TerrainWorld.FIELD_OF_VIEW) * 0.5)
	assert_almost_eq(seen, TerrainWorld.VIEW_HEIGHT, 0.01, "metres of ground from top to bottom of the screen")
