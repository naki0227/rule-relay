extends TestCase
## 実際に入場するソロ～4人の配置を調べる。クラシック比較用データはキャンペーンではない。

const EXPOSED_IN := {
	RuleAction.Kind.THROW: "w4_nut_toss",
	RuleAction.Kind.DASH: "w3_dash_beach",
	RuleAction.Kind.HIGH_JUMP: "ban_garden",
	RuleAction.Kind.CLIMB: "w6_warp_stones",
	RuleAction.Kind.SWIM: "w6_river_run",
	RuleAction.Kind.FLOAT: "w6_river_run",  # 筏に先に付いている。手元に配るのは次の面。
	RuleAction.Kind.HEAVY: "w6_long_ridge",
}


func _record(actions: Dictionary, action: RuleAction.Kind) -> void:
	actions[action] = 1 + int(actions.get(action, 0))


func _abilities(def: StageDef, count: int) -> Dictionary:
	var result := {}
	for i in count:
		for action in def.loadout_for(i):
			_record(result, action)
		for action in def.start_inventory:
			_record(result, action)
		for action in def.start_equipment:
			_record(result, action)
		for action in def.prohibitions:
			_record(result, action)
	for entry: StageDef.PlacementSpec in def.world_items + def.helpers_for(count):
		_record(result, entry.action)
	for block in def.blocks:
		for token in block.tokens:
			_record(result, token.action)
	for animal in def.creatures:
		for token in animal.tokens:
			_record(result, token.action)
	return result


func test_campaign_57_maps_respect_the_order_in_all_four_party_sizes() -> void:
	var main := CampaignPlan.main_worlds()
	var order := {}
	var index := 0
	for world in main:
		for slot in world.slots:
			order[slot.stage_id] = index
			index += 1
	for count in range(1, 5):
		var seats := PackedInt32Array(range(1, count + 1))
		for slot in CampaignPlan.slots():
			var id := slot.stage_id
			var info := "%s/%d人" % [id, count]
			var def := StageCatalog.by_id(id, StageCatalog.layout_for(id, seats))
			assert_true(def.problems().is_empty(), info + str(def.problems()))
			var actions := _abilities(def, count)
			if slot.world_id == "w1":
				assert_eq(int(actions.get(RuleAction.Kind.JUMP, 0)), 1, info)
				assert_true(def.prohibitions.is_empty(), info)
				for block in def.blocks:
					assert_false(
						block.tokens.any(
							func(t: StageDef.TokenSpec) -> bool: return t.is_prohibition
						),
						info
					)
			if slot.world_id == "w1" or slot.world_id == "w2":
				for block in def.blocks:
					assert_false(block.is_launcher(), info)
				for creature in def.creatures:
					assert_eq(creature.held_item, "", info)
			if not order.has(id):
				continue  # 寄り道はW7の後。道具を組み合わせてよい。
			for action: RuleAction.Kind in EXPOSED_IN:
				var first := EXPOSED_IN[action] as String
				if id == first:
					assert_true(actions.has(action), "%s introduces %s" % [info, action])
				elif int(order[id]) < int(order[first]):
					assert_false(
						actions.has(action), "%s exposes %s before %s" % [info, action, first]
					)


func test_the_reassigned_chapters_are_eight_with_no_replay_ids_lost() -> void:
	assert_eq(CampaignPlan.main_worlds().size(), 8)
	assert_eq(CampaignPlan.slots().size(), 57)
	assert_eq(CampaignPlan.slot("w4_nut_toss").label(), "3-1")
	assert_eq(CampaignPlan.slot("w3_dash_beach").label(), "4-1")
	assert_eq(CampaignPlan.slot("w6_river_run").label(), "7-1")
	assert_eq(CampaignPlan.slot("w7_summit_6").label(), "8-3")
	assert_false(CampaignPlan.is_stage_open("w7_summit_3", []))
	assert_true(CampaignPlan.is_stage_open("w7_summit_3", ["w7_summit_4"]))
	# 以前に解いたステージはW8へ移っても再プレイ可。未クリアの次の面を直接は開けない。
	assert_true(CampaignPlan.is_stage_open("w7_summit_5", ["w7_summit_5"]))
	assert_false(CampaignPlan.is_stage_open("w7_summit_6", ["w7_summit_5"]))
	for w in CampaignPlan.worlds():
		if w.optional:
			assert_false(CampaignPlan.is_region_open(w, ["w3_cloud_corridor"], [w.id]))
			assert_true(CampaignPlan.is_region_open(w, ["w7_summit_1"], [w.id]))
