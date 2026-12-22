extends TestCase
## 旧配置と同じ島・別々の攻略。専用ルートの追加ごとに1〜4人の検査も自動的に増える。


func test_every_layout_has_a_stable_identity_and_a_valid_start_for_each_party() -> void:
	assert_eq(StageCatalog.all_stages().size(), 57)
	assert_eq(StageCatalog.layouts.size(), 57)
	for key: String in StageCatalog.layouts:
		var original := StageCatalog.by_id(key)
		var solo := StageCatalog.by_id(key, StageCatalog.layout_for(key, [1]))
		var multi := StageCatalog.by_id(key, StageCatalog.layout_for(key, [1, 2]))
		# 一部は壁を増やすのでなく、同じ谷を挟んで別の作業から始める。鏡写しの同じ役割にはしない。
		if solo.terrain_boxes == multi.terrain_boxes:
			assert_ne(solo.spawn_point(0), multi.spawn_point(1), key + " starts apart in co-op")
			assert_gt(
				multi.spawn_point(0).distance_to(multi.spawn_point(1)),
				3.0,
				key + " has distinct starting positions for the two roles"
			)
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
			_check_ground(stage, label, n)
			_check_empty_goal(stage, ids, label)
		assert_eq(StageCatalog.by_id(key).terrain_boxes, original.terrain_boxes, key + " classic")


## 地形自体が関門の面（ソロの採石場は立体迷路。関門は test_quarry_maze が見る）以外は、初期状態のまま全員がゴールに立っても目的は満たせない。
func _check_empty_goal(stage: StageDef, ids: PackedInt32Array, label: String) -> void:
	var positions := {}
	var entities := {}
	for id in ids:
		positions[id] = stage.clear_condition.goal_area().get_center()
	for block in stage.blocks:
		entities[block.key] = RuleBlock.cell_center(block.cell)
	for creature in stage.creatures:
		entities[creature.key] = creature.position
	var snapshot := {"active": ids, "grounded": ids, "positions": positions, "entities": entities}
	var terrain_only := (
		stage.stage_id in ["intro_jump_lend", "relay_carry"]
		or (stage.stage_id == "quarry" and not VariantKit.coop(stage))
	)
	assert_eq(stage.clear_condition.is_met(snapshot), terrain_only, label + " goal alone")


func _issue(stage: StageDef, players: PackedInt32Array) -> Dictionary:
	var ledger := RuleLedger.new()
	for i in players:
		if i != RuleLedger.PLAYER_ID:
			ledger.register_player(i)
	var ids := StageLoadout.register_entities(ledger, stage)
	StageLoadout.new(stage, ids).apply(ledger, players)
	assert_eq(ledger.validate(), PackedStringArray(), stage.stage_id)
	_check_supply(stage, ledger, players.size())
	return ids


## 片道飛行や渡河の途中では、先頭の装備を後続に返せない。実際に配ったトークンを数える。
func _check_supply(stage: StageDef, ledger: RuleLedger, count: int) -> void:
	var gear := {}
	for t in ledger.all_tokens():
		if not t.is_prohibition:
			gear[t.action] = int(gear.get(t.action, 0)) + 1
	var key := stage.stage_id
	if key in ["o2_1", "o2_2", "o2_3", "o2_4", "o2_5"]:
		assert_eq(gear.get(RuleAction.Kind.FLOAT), count, key + " float")
	if key in ["o2_4", "o2_5"]:
		assert_eq(gear.get(RuleAction.Kind.DASH), count, key + " dash")
	if key in ["o3_4", "o3_5"]:
		assert_eq(gear.get(RuleAction.Kind.SWIM), count, key + " fins")
	if key in ["w6_river_run", "w7_summit_4", "w7_summit_6"]:
		assert_eq(gear.get(RuleAction.Kind.SWIM), maxi(1, count - 1), key + " pilot")
	if key == "o3_2":
		assert_eq(gear.get(RuleAction.Kind.FLOAT), 1, key + " one raft")
	if key == "o3_3":
		assert_eq(gear.get(RuleAction.Kind.JUMP), 1, key + " one jump")


func _check_ground(stage: StageDef, label: String, count: int) -> void:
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
		assert_true(
			floor_cells.has(at) or _afloat(stage, block), label + " unsupported " + block.key
		)
		assert_false(_solid(stage, block.cell), label + " buried " + block.key)
	for plate in stage.mechanisms.plates:
		for x in plate.size.x:
			for z in plate.size.y:
				var at := plate.cell + Vector3i(x, 0, z)
				assert_false(_solid(stage, at), label + " buried plate " + plate.key)
				assert_true(
					_solid(stage, at + Vector3i.DOWN) or _water_cell(stage, at),
					label + " unsupported plate " + plate.key
				)
	for cell in stage.inlays:
		assert_false(occupied.has(cell), label + " overlaps inlay " + str(cell))
		assert_false(stage.fixed_cells.has(cell), label + " locked inlay " + str(cell))
		assert_eq(
			floor_cells.get(Vector2i(cell.x, cell.z)), cell.y + 1, label + " inlay " + str(cell)
		)
		occupied[cell] = true
	for token in stage.world_items + stage.helpers_for(count):
		if not token.block_key.is_empty():
			continue
		var feet := Vector3i(token.position.floor())
		assert_true(_solid(stage, feet + Vector3i.DOWN), label + " item floor " + str(feet))
		assert_false(_solid(stage, feet), label + " buried item " + str(feet))
		assert_false(occupied.has(feet), label + " overlaps item " + str(feet))
		occupied[feet] = true
	for bell in stage.bells:
		occupied[Vector3i(bell.position.floor())] = true
	for point: Vector3 in stage.spawn_points:
		assert_false(occupied.has(Vector3i(point.floor())), label + " spawn " + str(point))
		occupied[Vector3i(point.floor())] = true
	for point: Vector3 in stage.spawn_points + stage.checkpoints + stage.return_pads:
		var at := Vector2i(floori(point.x), floori(point.z))
		assert_eq(floor_cells.get(at), floori(point.y), label + " footing " + str(point))


## W4-6の檻のように上に屋根がある場所も、足元と同じ高さを直接調べる。
func _solid(stage: StageDef, at: Vector3i) -> bool:
	for box: Array in stage.terrain_boxes:
		var low: Vector3i = box[0]
		var high: Vector3i = box[1]
		if at.clamp(low, high) == at:
			return true
	return false


# 水上の筏は底なしの水場に浮くので、陸の仮床を置かない。
func _afloat(stage: StageDef, block: StageDef.BlockSpec) -> bool:
	var floating := false
	for token in block.tokens:
		if token.action == RuleAction.Kind.FLOAT:
			if token.is_prohibition:
				return false
			floating = true
	return floating and _water_cell(stage, block.cell)


## 水路終端の板は岸でなく浮き箱の底に高さを合わせる。
func _water_cell(stage: StageDef, at: Vector3i) -> bool:
	for water in stage.nature.waters:
		if water.contains(Vector3(at)) and water.float_bottom() == at.y:
			return true
	return false
