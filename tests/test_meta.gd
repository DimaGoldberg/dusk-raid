extends "res://tests/test_base.gd"
## Catalog, ownership, purchases with credits, ad pacing and the daily challenge.

const SaveServiceScript: GDScript = preload("res://autoload/save_service.gd")
const AdServiceScript: GDScript = preload("res://autoload/ad_service.gd")
const TEST_PATH: String = "user://test_meta_save.cfg"


func _make_save() -> Node:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	var service: Node = SaveServiceScript.new()
	service.path = TEST_PATH
	service.load_data()
	return service


func _finish(service: Node) -> void:
	service.free()
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_catalog_ids_are_unique_and_named() -> void:
	var seen: Dictionary = {}
	for item: Resource in Catalog.JETS + Catalog.TRAILS + Catalog.BIOMES:
		assert_true(item.id != "", "an item has no id")
		assert_true(item.display_name != "", "%s has no name" % item.id)
		assert_false(seen.has(item.id), "id %s is used twice" % item.id)
		seen[item.id] = true


func test_each_list_starts_with_a_free_item() -> void:
	for items: Array in [Catalog.JETS, Catalog.TRAILS, Catalog.BIOMES]:
		assert_eq(items[0].price, 0, "price of the default %s" % items[0].id)
	assert_true(Catalog.JETS.size() >= 3 and Catalog.JETS.size() <= 8, "3 to 8 jets")


func test_unknown_id_falls_back_to_the_default() -> void:
	assert_eq(Catalog.jet("no_such_glider").id, Catalog.JETS[0].id, "glider fallback")
	assert_eq(Catalog.biome("").id, Catalog.BIOMES[0].id, "biome fallback")


func test_every_biome_has_its_gradients() -> void:
	for biome: BiomeDef in Catalog.BIOMES:
		for field: String in ["sky_top", "sky_horizon", "fog", "ground_top", "ground_face", "rim", "silhouette"]:
			assert_true(biome.get(field) is Gradient, "%s is missing %s" % [biome.id, field])
		assert_gt(biome.cycle_length, 0.0, "%s cycle length" % biome.id)


func test_new_player_owns_only_the_free_items() -> void:
	var save: Node = _make_save()
	assert_true(save.owns("paper_dart"), "should own the default glider")
	assert_true(save.owns("sparks"), "should own the default trail")
	assert_true(save.owns("palm_coast"), "should own the default zone")
	assert_eq(save.selected_biome, "palm_coast", "a new player starts on Palm Coast")
	assert_false(save.owns("moon_moth"), "should not own a priced glider")
	_finish(save)


func test_buying_spends_orbs_once() -> void:
	var save: Node = _make_save()
	save.credits = 500
	assert_true(save.buy("moon_moth", 400), "purchase with enough credits")
	assert_eq(save.credits, 100, "credits after buying")
	assert_true(save.owns("moon_moth"), "should own the glider after buying")
	assert_true(save.buy("moon_moth", 400), "buying again is harmless")
	assert_eq(save.credits, 100, "credits after buying twice")
	_finish(save)


func test_buying_without_enough_orbs_changes_nothing() -> void:
	var save: Node = _make_save()
	save.credits = 399
	assert_false(save.buy("moon_moth", 400), "purchase one orb short")
	assert_eq(save.credits, 399, "credits after a failed purchase")
	assert_false(save.owns("moon_moth"), "should not own the glider")
	_finish(save)


func test_ownership_and_choices_survive_a_reload() -> void:
	var save: Node = _make_save()
	save.credits = 1000
	save.buy("comet", 200)
	save.equipped_trail = "comet"
	save.haptics = false
	save.ad_free = true
	save.save_data()
	save.free()
	var again: Node = SaveServiceScript.new()
	again.path = TEST_PATH
	again.load_data()
	assert_true(again.owns("comet"), "should still own the trail")
	assert_eq(again.equipped_trail, "comet", "equipped trail")
	assert_eq(again.credits, 800, "credits")
	assert_false(again.haptics, "haptics setting should stay off")
	assert_true(again.ad_free, "remove-ads should persist")
	_finish(again)


func test_interstitials_follow_the_pacing_rules() -> void:
	var needed: int = AdServiceScript.RUNS_BETWEEN_INTERSTITIALS
	assert_false(AdServiceScript.interstitial_due(false, 1, 99), "never in the first session")
	assert_false(AdServiceScript.interstitial_due(false, 2, needed - 1), "not before enough runs")
	assert_true(AdServiceScript.interstitial_due(false, 2, needed), "due after enough runs")
	assert_false(AdServiceScript.interstitial_due(true, 5, 99), "never after remove-ads")


func test_daily_best_resets_on_a_new_day() -> void:
	var save: Node = _make_save()
	assert_true(save.record_daily("2026-10-10", 800.0), "first daily run is a best")
	assert_false(save.record_daily("2026-10-10", 500.0), "shorter run the same day")
	assert_eq(save.daily_best, 800.0, "best for the day")
	assert_true(save.record_daily("2026-10-11", 300.0), "first run of the next day")
	assert_eq(save.daily_best, 300.0, "best after the day changed")
	_finish(save)


func test_daily_challenge_is_the_same_for_one_date() -> void:
	assert_eq(Catalog.daily_seed("2026-10-10"), Catalog.daily_seed("2026-10-10"), "seed for one date")
	assert_true(Catalog.daily_seed("2026-10-10") != Catalog.daily_seed("2026-10-11"), "seeds differ between dates")
	assert_eq(Catalog.daily_biome("2026-10-10").id, Catalog.daily_biome("2026-10-10").id, "biome for one date")


func test_every_upgrade_track_is_complete() -> void:
	for track: String in Upgrades.TRACKS:
		var info: Dictionary = Upgrades.TRACKS[track]
		assert_true(info["title"] != "", "%s has no title" % track)
		assert_eq(info["prices"].size(), info["steps"].size() - 1, "%s prices against steps" % track)
		for level: int in range(1, Upgrades.max_level(track)):
			assert_gt(Upgrades.price(track, level), 0, "%s price at level %d" % [track, level])
			if level > 1:
				assert_gt(Upgrades.price(track, level), Upgrades.price(track, level - 1), "%s price at level %d" % [track, level])
		assert_eq(Upgrades.price(track, Upgrades.max_level(track)), 0, "%s price past the top" % track)


func test_each_upgrade_level_is_a_step_up() -> void:
	var tuning: CombatTuning = preload("res://data/combat_tuning.tres")
	for level: int in range(2, 5):
		assert_gt(Upgrades.barrels(level).size(), Upgrades.barrels(level - 1).size(), "barrels at level %d" % level)
		assert_lt(Upgrades.fire_interval(level, tuning), Upgrades.fire_interval(level - 1, tuning), "volley gap at level %d" % level)
		assert_gt(Upgrades.bullet_damage(level, tuning), Upgrades.bullet_damage(level - 1, tuning), "damage at level %d" % level)
	assert_eq(Upgrades.barrels(1).size(), 2, "barrels at level 1")
	assert_eq(Upgrades.pierce(1), 0, "piercing at level 1")
	assert_eq(Upgrades.pierce(3), 2, "piercing at level 3")
	assert_eq(Upgrades.max_missiles(3, tuning), tuning.max_missiles + 4, "missiles carried at rack level 3")
	assert_gt(Upgrades.start_missiles(2, tuning), Upgrades.start_missiles(1, tuning), "starting missiles at rack level 2")
	assert_gt(Upgrades.blast_scale(2), Upgrades.blast_scale(1), "blast at warhead level 2")


func test_upgrade_spends_credits_and_survives_a_reload() -> void:
	var save: Node = _make_save()
	assert_eq(save.upgrade_level(Upgrades.RATE), 1, "starting fire rate level")
	save.credits = Upgrades.price(Upgrades.RATE, 1) - 1
	assert_false(save.buy_upgrade(Upgrades.RATE), "upgrade one credit short")
	assert_eq(save.upgrade_level(Upgrades.RATE), 1, "level after a failed upgrade")
	save.credits = Upgrades.price(Upgrades.RATE, 1) + 7
	assert_true(save.buy_upgrade(Upgrades.RATE), "upgrade with enough credits")
	assert_eq(save.upgrade_level(Upgrades.RATE), 2, "level after upgrading")
	assert_eq(save.upgrade_level(Upgrades.DAMAGE), 1, "other tracks are untouched")
	assert_eq(save.credits, 7, "credits left")
	save.free()
	var again: Node = SaveServiceScript.new()
	again.path = TEST_PATH
	again.load_data()
	assert_eq(again.upgrade_level(Upgrades.RATE), 2, "level after reload")
	_finish(again)


func test_upgrade_cannot_go_past_the_top_level() -> void:
	var save: Node = _make_save()
	save.credits = 100000
	for i: int in 10:
		save.buy_upgrade(Upgrades.PIERCE)
	assert_eq(save.upgrade_level(Upgrades.PIERCE), Upgrades.max_level(Upgrades.PIERCE), "level after many upgrades")
	var before: int = save.credits
	assert_false(save.buy_upgrade(Upgrades.PIERCE), "upgrade at the top level")
	assert_eq(save.credits, before, "credits after a refused upgrade")
	_finish(save)


func test_old_single_gun_level_becomes_upgrade_tracks() -> void:
	var save: Node = _make_save()
	save.gun_level = 4
	save.save_data()
	save.free()
	var again: Node = SaveServiceScript.new()
	again.path = TEST_PATH
	again.load_data()
	assert_eq(again.upgrade_level(Upgrades.RATE), 2, "fire rate from an old level-4 gun")
	assert_eq(again.upgrade_level(Upgrades.BARRELS), 3, "barrels from an old level-4 gun")
	assert_eq(again.upgrade_level(Upgrades.DAMAGE), 1, "damage from an old level-4 gun")
	assert_eq(again.gun_level, 1, "old gun level is cleared once converted")
	_finish(again)


func test_spending_needs_enough_credits() -> void:
	var save: Node = _make_save()
	save.credits = 30
	assert_false(save.spend(31), "spend more than the balance")
	assert_eq(save.credits, 30, "credits after a refused spend")
	assert_true(save.spend(25), "spend within the balance")
	assert_eq(save.credits, 5, "credits after spending")
	_finish(save)


func test_old_saves_move_from_ember_hills_to_palm_coast_once() -> void:
	var save: Node = _make_save()
	save.selected_biome = "ember_hills"
	save.zones_version = 1
	save.save_data()
	save.free()
	var again: Node = SaveServiceScript.new()
	again.path = TEST_PATH
	again.load_data()
	assert_eq(again.selected_biome, "palm_coast", "an old save starting in Ember Hills moves to Palm Coast")
	again.selected_biome = "ember_hills"
	again.save_data()
	again.load_data()
	assert_eq(again.selected_biome, "ember_hills", "a later choice of Ember Hills is kept")
	_finish(again)


func test_new_player_flies_the_ba2_and_old_saves_switch_once() -> void:
	var save: Node = _make_save()
	assert_eq(save.equipped_jet, "ba2", "a new player flies the BA-2")
	assert_true(save.owns("ba2"), "the BA-2 is free")
	save.equipped_jet = "paper_dart"
	save.zones_version = 2
	save.save_data()
	save.load_data()
	assert_eq(save.equipped_jet, "ba2", "an old save on the Falcon moves to the BA-2")
	save.equipped_jet = "paper_dart"
	save.save_data()
	save.load_data()
	assert_eq(save.equipped_jet, "paper_dart", "a later choice of the Falcon is kept")
	_finish(save)


func test_the_ba2_is_drawn_from_its_3d_model() -> void:
	var jet: PlayerJet = PlayerJet.new()
	jet.set_look(Catalog.jet("ba2"), Catalog.TRAILS[0])
	assert_eq(jet.get_child_count(), 1, "a 3D stage for the model")
	assert_true(jet.get_child(0) is ModelStage, "the stage is a ModelStage")
	jet.set_look(Catalog.jet("paper_dart"), Catalog.TRAILS[0])
	assert_true(jet.get_child(0).is_queued_for_deletion(), "a sprite jet drops the 3D stage")
	jet.free()


func test_every_ship_jet_and_enemy_ship_has_its_model_and_paint() -> void:
	var ships: Array = EnemyModels.SHIPS.values() + EnemyModels.BOSS_SHIPS
	for jet: CosmeticDef in Catalog.JETS:
		if jet.shape == CosmeticDef.Shape.SHIP:
			ships.append([jet.ship_model, jet.ship_paint])
			assert_gt(jet.price, 0, "%s is bought with credits" % jet.id)
	for ship: Array in ships:
		assert_true(ResourceLoader.exists("res://assets/ships/%s.obj" % ship[0]), "model %s" % ship[0])
		assert_true(ResourceLoader.exists("res://assets/ships/%s_%s.jpg" % ship), "paint %s %s" % ship)


func test_a_ship_jet_flies_as_a_live_model() -> void:
	var jet: PlayerJet = PlayerJet.new()
	jet.set_look(Catalog.jet("spitfire"), Catalog.TRAILS[0])
	assert_true(jet.get_child(0) is ModelStage, "the Spitfire is a 3D model")
	assert_eq((jet.get_child(0) as ModelStage).render_target_update_mode, SubViewport.UPDATE_ALWAYS, "it re-renders as it banks")
	jet.free()
