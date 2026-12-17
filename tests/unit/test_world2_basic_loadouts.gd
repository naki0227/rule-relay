extends TestCase
const STAGES = [
	"bell_valley",
	"w2_echo_bells",
	"three_bells",
	"w2_rolling_shots",
	"w2_timed_bells",
	"windy_ridge"
]


func test_basic_only_inventory_in_all_world2_layouts() -> void:
	var bad: Array[String] = []
	for id: String in STAGES:
		for n: int in range(1, 5):
			var ids := PackedInt32Array()
			for i in n:
				ids.append(i + 1)
			var d := StageCatalog.by_id(id, StageVariant.new(ids))
			var tokens: Array = []
			tokens.append_array(d.world_items)
			for placements: Array in d.helpers.values():
				tokens.append_array(placements)
			for b in d.blocks:
				tokens.append_array(b.tokens)
				if b.is_launcher():
					bad.append("%s/%d: launcher" % [id, n])
			for c in d.creatures:
				tokens.append_array(c.tokens)
			var actions: Array = []
			for t: Variant in tokens:
				actions.append(t.action)
			for i in n:
				var load := d.loadout_for(i)
				actions.append_array(load)
				for a: int in [0, 1, 2, 3]:
					if load.count(a) != 1:
						bad.append("%s/%d: bad basic loadout" % [id, n])
			actions.append_array(d.start_equipment)
			actions.append_array(d.start_inventory)
			for a: int in actions:
				if a > RuleAction.Kind.JUMP:
					bad.append("%s/%d: early ability %s" % [id, n, a])
	assert_eq(bad, [], "all 24 World 2 variants contain only basic powers")
