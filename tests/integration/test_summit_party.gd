extends TestCase
## 3・4人目にも役割を配り、全端末で同じ人数分・位置になることを実際の部屋で確認する。

const NetParty := preload("res://tests/integration/net_party.gd")


func test_three_players_can_split_between_the_two_banks() -> void:
	await _river_team(3, 48400)


func test_four_players_can_split_between_the_two_banks() -> void:
	await _river_team(4, 48500)


func _river_team(count: int, port: int) -> void:
	var party := NetParty.new(self, count, "zz_summit_split")
	await party.open(StageCatalog.HUB_ID, port)
	await party.join_all()
	for key: String in [World6Stages.RIVER_ID, World7Finale.SUMMIT_4, World7Finale.SUMMIT_6]:
		await party.enter(key)
		for i in count:
			var w := party.world(i)
			assert_eq(w.def.variant.mode(), StageVariant.Mode.MULTI)
			assert_eq(w.def.variant.seats.size(), count)
			assert_eq(w.entity_ids, party.world(0).entity_ids)
			assert_eq(w.def.spawn_points, party.world(0).def.spawn_points)
			var fins := 0
			for t in w.ledger.all_tokens():
				if t.action == RuleAction.Kind.SWIM:
					fins += 1
			assert_eq(fins, count - 1, key + " one raft pilot, fins for every swimmer")
			assert_eq(w.ledger.validate(), PackedStringArray())
		assert_true(party.converged(), key)
	await party.close()
