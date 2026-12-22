extends TestCase
## 章の力が、人数別の拾い物や石の中から早く出てこないことを保証する。


func _assert_without(stage_id: String, forbidden: Array[RuleAction.Kind]) -> void:
	for count in range(1, 5):
		var players := PackedInt32Array()
		for seat in range(1, count + 1):
			players.append(seat)
		var stage := StageCatalog.by_id(stage_id, StageCatalog.layout_for(stage_id, players))
		assert_true(stage != null, stage_id)
		if stage == null:
			continue
		var present := []
		present.append_array(stage.start_equipment)
		present.append_array(stage.start_inventory)
		for loadout: Array in stage.loadouts:
			present.append_array(loadout)
		for item: StageDef.PlacementSpec in stage.world_items:
			present.append(item.action)
		for item: StageDef.PlacementSpec in stage.helpers.get(count, []):
			present.append(item.action)
		for spec: Variant in stage.blocks + stage.creatures:
			for token: StageDef.TokenSpec in spec.tokens:
				if not token.is_prohibition:
					present.append(token.action)
		for ability in forbidden:
			assert_false(
				present.has(ability),
				"%s with %d players exposes %s" % [stage_id, count, RuleAction.Kind.keys()[ability]]
			)


func test_midworld_tools_are_not_available_a_chapter_early() -> void:
	var later: Array[RuleAction.Kind] = [
		RuleAction.Kind.HEAVY,
		RuleAction.Kind.FLOAT,
		RuleAction.Kind.SWIM,
		RuleAction.Kind.CLIMB,
		RuleAction.Kind.HIGH_JUMP,
		RuleAction.Kind.DASH,
	]
	for id: String in [
		"w4_nut_toss",
		"w3_shuttle_cove",
		"floating_isles",
		"w3_wind_path",
		"w3_gap_relay",
		"w3_cloud_corridor",
	]:
		_assert_without(id, later)
	later.pop_back()
	for id: String in [
		"w3_dash_beach",
		"w4_creature_ladder",
		"creature_nest",
		"w4_weight_plates",
		"w4_herd_path",
		"w4_deep_forest",
	]:
		_assert_without(id, later)
	later.pop_back()
	for id: String in [
		"w5_first_signs",
		"w5_range_signs",
		"ban_garden",
		"w5_ice_garden",
		"w5_sign_relay",
		"ruined_fort",
	]:
		_assert_without(id, later)
	later.pop_back()
	for id: String in [
		"w6_warp_stones",
		"w6_misty_terraces",
		"w6_peak_bells",
		"long_expedition",
	]:
		_assert_without(id, later)
