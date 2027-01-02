extends "res://tests/integration/island_playthrough.gd"
## W/A/S/D を渡す前に、ブロックが動く向きを矢印で見せる（MoveCompass。2027-01-02 本人の試遊「付与する前に分かりたい」）。

const PATH := "w1_push_path"
const ALL: Array[RuleAction.Kind] = MoveCompass.MOVES

var _stone: RuleBlock


func _compass() -> MoveCompass:
	return w.get_node("MoveCompass") as MoveCompass


## 平らな所のブロックと、手もとの移動の能力（have の分だけ）をそろえる。
func _stand_by_a_stone(have: Array[RuleAction.Kind]) -> void:
	director.classic_stages = false
	await _enter(PATH)
	_stone = _block("stone_lawn")
	for slot in RuleLedger.HOTBAR_SIZE:
		var v := w.ledger.hotbar_vessel(slot, _me().player_id)
		if v != null:
			w.ledger.move_to_inventory(v.id)
	for i in have.size():
		w.ledger.give_player_item(have[i], false, i, _me().player_id)
	w.select_slot(0)


func _aim_at(target: Node3D) -> void:
	_compass().set_process(false)
	_compass().show_for(target)


func test_arrows_point_where_the_block_will_really_go() -> void:
	await _stand_by_a_stone(ALL.duplicate())
	for yaw: float in [0.0, PI * 0.5, PI]:
		w.camera_rig.yaw = yaw
		_aim_at(_stone)
		for action in ALL:
			var arrow := _compass().get_node("Arrow%s" % RuleAction.label(action)) as Node3D
			var side := arrow.global_position - _stone.global_position
			var way := Vector3(RuleAction.world_direction(action))
			assert_gt(side.dot(way), 0.8, "%s is on the side it moves to" % arrow.name)
			assert_gt((-arrow.global_basis.z).normalized().dot(way), 0.99, "and points that way")


## どの枠を選ぶかを決める前に分かるよう、別の能力（ジャンプ）を選んでいる間も出す。
func test_arrows_show_before_choosing_the_slot() -> void:
	await _stand_by_a_stone([JUMP, FORWARD, LEFT])
	_aim_at(_stone)
	assert_eq(_compass().shown(), [FORWARD, LEFT] as Array[RuleAction.Kind], "both moves in hand")
	assert_false(
		(_compass().get_child(ALL.size()) as Node3D).visible, "no landing mark until one is chosen"
	)


## 貸した能力の矢印は消え、狙いを外すか、移動の能力を持っていなければ何も出さない。
func test_arrows_go_away_when_they_would_not_help() -> void:
	await _stand_by_a_stone([FORWARD, LEFT])
	_aim_at(null)
	assert_true(_compass().shown().is_empty(), "nothing without a target")
	var v := w.ledger.hotbar_vessel(0, _me().player_id)
	var ids := PackedInt32Array([_stone.entity_id])
	var mode := TriggerMode.Kind.SINGLE_SHOT
	assert_eq(w.ledger.lend_token(v.token_id, _me().player_id, ids, mode), 0, "W is lent")
	w.select_slot(1)
	_aim_at(_stone)
	assert_eq(_compass().shown(), [LEFT] as Array[RuleAction.Kind], "only what is left in hand")
	w.ledger.move_to_inventory(w.ledger.hotbar_vessel(1, _me().player_id).id)
	w.select_slot(5)
	_aim_at(_stone)
	assert_true(_compass().shown().is_empty(), "nothing in hand, nothing shown")


## 1 マス先の印は、ブロックが実際に動く場所と同じ。
func test_the_landing_mark_is_where_the_block_goes() -> void:
	await _stand_by_a_stone([LEFT])
	await wait_physics_frames(10)
	_aim_at(_stone)
	var mark := _compass().get_child(ALL.size()) as Node3D
	assert_true(mark.visible, "the way is free")
	var expected := mark.global_position
	var v := w.ledger.hotbar_vessel(0, _me().player_id)
	var ids := PackedInt32Array([_stone.entity_id])
	w.ledger.lend_token(v.token_id, _me().player_id, ids, TriggerMode.Kind.SINGLE_SHOT)
	w.press_action(LEFT)
	await wait_physics_frames(60)
	assert_lt(_stone.global_position.distance_to(expected), 0.1, "the stone stopped on the mark")
