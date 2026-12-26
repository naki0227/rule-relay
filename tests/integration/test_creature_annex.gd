extends TestCase
## 遊ぶ場所を広げても、動物の行き先は変わらない（広げた所の小山に釣られて、巣から離れない）。


## 地形だけの高さ {マス: 立てる高さ}。
func _heights(stage: StageDef) -> Dictionary:
	var heights := {}
	for box: Array in stage.terrain_boxes:
		var low := box[0] as Vector3i
		var high := box[1] as Vector3i
		for x in range(low.x, high.x + 1):
			for z in range(low.z, high.z + 1):
				var at := Vector2i(x, z)
				heights[at] = maxf(float(heights.get(at, -99.0)), high.y + 1.0)
	return heights


## 進んでは考え直すのをくり返して、最後に止まるマス。
func _destination(stage: StageDef, creature: StageDef.CreatureSpec) -> Vector2i:
	var all := _heights(stage)
	var at := Vector2i(floori(creature.position.x), floori(creature.position.z))
	var able := {RuleAction.Kind.FORWARD: true, RuleAction.Kind.JUMP: true}
	var nest := stage.clear_condition.carry_area(creature.key)
	for i in 8:
		var plan := CreatureMind.plan(
			at,
			stage.creature_heights(all, at),
			able,
			Tuning.PLAYER_JUMP_HEIGHT,
			false,
			{},
			false,
			Vector2i.MAX,
			nest
		)
		if plan.path.is_empty():
			break
		at = plan.path[-1]
	return at


func test_animals_never_choose_the_added_ground() -> void:
	var checked := 0
	for stage_id: String in StageCatalog.layouts:
		for seats: PackedInt32Array in [PackedInt32Array([1]), PackedInt32Array([1, 2])]:
			var stage := StageCatalog.by_id(stage_id, StageCatalog.layout_for(stage_id, seats))
			for creature in stage.creatures:
				var at := _destination(stage, creature)
				assert_false(stage.annex_cells.has(at), "%s %s: %s" % [stage_id, creature.key, at])
				checked += 1
	assert_gt(checked, 40, "looked at the animals of every stage")


## 押し石の小道と持ち上げ台の段々は、道を作る前は原っぱで待つ（畑の小山へ行かない）。
## 広げた地形があるのは協力の配置だけ（ソロは立体迷路で、道の途中まで歩いて待つ。test_maze_w1_push_path）。
func test_meadow_animals_wait_on_the_meadow_until_a_path_exists() -> void:
	for stage_id: String in ["w1_push_path", "w1_lift_steps"]:
		var stage := StageCatalog.by_id(
			stage_id, StageCatalog.layout_for(stage_id, PackedInt32Array([1, 2]))
		)
		var creature := stage.creatures[0]
		var start := Vector2i(floori(creature.position.x), floori(creature.position.z))
		assert_eq(_destination(stage, creature), start, stage_id)


func test_an_animal_already_on_the_added_ground_can_still_walk_back() -> void:
	var stage := StageDef.new()
	stage.annex([[Vector3i(5, 0, 0), Vector3i(6, 0, 0), "rock"]])
	var heights := {Vector2i(4, 0): 0.0, Vector2i(5, 0): 1.0}
	assert_eq(stage.creature_heights(heights, Vector2i(4, 0)).size(), 1, "added ground is ignored")
	assert_eq(stage.creature_heights(heights, Vector2i(5, 0)).size(), 2, "unless standing on it")
