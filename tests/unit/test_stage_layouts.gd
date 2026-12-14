extends TestCase
## 旧配置と同じ島・別々の攻略。専用ルートの追加ごとに1〜4人の検査も自動的に増える。


func test_every_layout_has_a_stable_identity_and_a_valid_start_for_each_party() -> void:
	assert_eq(StageCatalog.all_stages().size(), 57)
	assert_true(StageCatalog.layouts.has(StageCatalog.INTRO_ID))
	for key: String in StageCatalog.layouts:
		var original := StageCatalog.by_id(key)
		var solo := StageCatalog.by_id(key, StageCatalog.layout_for(key, [1]))
		var multi := StageCatalog.by_id(key, StageCatalog.layout_for(key, [1, 2]))
		assert_ne(solo.terrain_boxes, multi.terrain_boxes, key + " has two maps")
		for n in range(1, StageDef.MAX_PLAYERS + 1):
			var ids := PackedInt32Array([1, 2, 3, 4]).slice(0, n)
			var layout := StageCatalog.layout_for(key, ids)
			var stage := StageCatalog.by_id(key, layout)
			var label := "%s x%d" % [key, n]
			assert_eq(
				stage.variant.mode(),
				StageVariant.Mode.SOLO if n == 1 else StageVariant.Mode.MULTI,
				label
			)
			assert_eq(stage.display_name, original.display_name, label)
			assert_eq(stage.stage_id, original.stage_id, label)
			assert_eq(stage.problems(), PackedStringArray(), label)
			assert_true(stage.clear_condition.goal_area().has_volume(), label)
			var replica := StageCatalog.by_id(
				key, StageCatalog.decode_layout(key, layout.identity(key))
			)
			assert_eq(stage.spawn_points, replica.spawn_points, label)
			assert_eq(stage.terrain_boxes, replica.terrain_boxes, label)
			assert_eq(_issue(stage, ids), _issue(replica, ids), label)
			if n <= 2:
				_check_ground(stage, label)
		assert_eq(StageCatalog.by_id(key).terrain_boxes, original.terrain_boxes, key + " classic")


func _issue(stage: StageDef, players: PackedInt32Array) -> Dictionary:
	var ledger := RuleLedger.new()
	for i in players:
		if i != RuleLedger.PLAYER_ID:
			ledger.register_player(i)
	var ids := StageLoadout.register_entities(ledger, stage)
	StageLoadout.new(stage, ids).apply(ledger, players)
	assert_eq(ledger.validate(), PackedStringArray(), stage.stage_id)
	return ids


func _check_ground(stage: StageDef, label: String) -> void:
	var floor_cells := {}
	for box: Array in stage.terrain_boxes:
		var low: Vector3i = box[0]
		var high: Vector3i = box[1]
		for x in range(low.x, high.x + 1):
			for z in range(low.z, high.z + 1):
				var at := Vector2i(x, z)
				floor_cells[at] = maxi(int(floor_cells.get(at, -100)), high.y + 1)
	var occupied := {}
	for block in stage.blocks:
		assert_false(occupied.has(block.cell), label + " overlaps " + block.key)
		occupied[block.cell] = true
		var at := Vector2i(block.cell.x, block.cell.z)
		assert_true(floor_cells.has(at), label + " unsupported " + block.key)
		assert_true(int(floor_cells.get(at, -100)) <= block.cell.y, label + " buried " + block.key)
	for point: Vector3 in stage.spawn_points:
		assert_false(occupied.has(Vector3i(point.floor())), label + " spawn " + str(point))
		occupied[Vector3i(point.floor())] = true
	for point: Vector3 in stage.spawn_points + stage.checkpoints + stage.return_pads:
		var at := Vector2i(floori(point.x), floori(point.z))
		assert_eq(floor_cells.get(at), floori(point.y), label + " footing " + str(point))
