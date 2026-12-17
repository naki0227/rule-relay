extends "res://tests/integration/island_playthrough.gd"
## 鐘の谷（W2）の新しいステージを、ひとりで最初から最後まで自動で遊ぶ（通しプレイ）。
## 「こだまの鐘」（2-2）・「転がる玉」（2-4）。どれも、ひとりの道 2 通りを通す。
## 「鳴りつづける鐘」（2-5。時の鐘）は test_world2_timed_bells.gd。
## 操作はプレイヤーと同じ（歩く・段差で跳ぶ・渡す・押す・乗る・拾う・回収する・鐘を鳴らす）で、瞬間移動はしない。
## 協力の道は test_world2_coop.gd、関所と詰みの試遊は test_world2_probes.gd。

const BACK := RuleAction.Kind.BACK
const RIGHT := RuleAction.Kind.RIGHT
const ECHO_ID := "w2_echo_bells"
const ROLLING_ID := "w2_rolling_shots"

# --- 共通の部品 -----------------------------------------------------------------


func _inventory_to_hotbar(action: RuleAction.Kind) -> void:
	for v in w.ledger.inventory_vessels(_me().player_id):
		var t := w.ledger.token(v.token_id)
		if t.action == action and not t.is_prohibition:
			assert_true(w.ledger_actions.move_to_hotbar(v.id, _free_slot()), "to the hotbar")


## ホットバーで、action が器に入っている（まだ貸していない）スロット。
func _ready_slot(action: RuleAction.Kind) -> int:
	for slot in RuleLedger.HOTBAR_SIZE:
		var v := w.ledger.hotbar_vessel(slot, _me().player_id)
		if v != null:
			var t := w.ledger.token(v.token_id)
			if t.action == action and not t.is_prohibition and t.is_in_vessel():
				return slot
	return -1


## ブロック（key）の横（offset）へ歩いてから、移動を単発で渡してキーで 1 マス押す。times 回くり返す。
func _push_block(key: String, action: RuleAction.Kind, times: int, offset: Vector3) -> void:
	var block := _block(key)
	for i in times:
		var at := block.global_position + offset
		await _walk_to(Vector3(at.x, _me().global_position.y, at.z), 0.3)
		_lend(block, _slot_of(action), TriggerMode.Kind.SINGLE_SHOT)
		w.press_action(action)
		await wait_physics_frames(40)
		for f in 120:
			if block.is_grounded() and not block.is_moving_horizontally():
				break
			await tree.physics_frame


func _give_kit_a_move() -> void:
	var kit := _creature("kit")
	await _walk_to(kit.global_position + Vector3(-1.4, 0.0, 0.0), 0.4)
	_lend(kit, _slot_of(RIGHT), TriggerMode.Kind.NONE)


func _wait_block_at(key: String, cell: Vector3i, frames: int = 900) -> void:
	var block := _block(key)
	for i in frames:
		if block.cell() == cell and block.is_grounded() and not block.is_moving_horizontally():
			break
		await tree.physics_frame
	assert_eq(block.cell(), cell, "%s came to rest at %s" % [key, cell])


## 足もとの地面のセルにジャンプを単発で貸して乗り、上の段（onto）へ移る（受け入れた技 F3）。
func _ground_cell_lift(cell: Vector3i, onto: Vector3) -> void:
	await _walk_to(Vector3(cell.x + 0.5, cell.y + 1.0, cell.z + 0.5), 0.25)
	_lend(w.terrain_target(cell), _ready_slot(JUMP), TriggerMode.Kind.SINGLE_SHOT)
	w.press_action(JUMP)
	await _ride_up(onto)


func _ride_up(onto: Vector3) -> void:
	for i in 300:
		var flat := _face(onto)
		if flat.length() < 0.4 and _me().global_position.y > onto.y - 0.2:
			break
		_me().move_intent = Vector2(0.0, 1.0) if _me().global_position.y > onto.y else Vector2.ZERO
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_gt(_me().global_position.y, onto.y - 0.3, "rode up onto %s" % onto)


## 鐘に手が届く所で鳴らす（歩いて近づかない。台の上に乗ったまま鳴らすとき用）。
func _ring_here(key: String) -> void:
	var bell := w.bells_by_key[key]
	_face(bell.global_position)
	w.interact(bell)
	await wait_physics_frames(2)
	assert_true(bell.is_ringing(), "rang %s from where I stand" % key)


# --- こだまの鐘 -------------------------------------------------------------------


func _put(key: String, origin: Vector3, action: RuleAction.Kind, dest: Vector3i) -> void:
	await _walk_to(origin, .25)
	var stone := _block(key)
	_lend(stone, _slot_of(action), TriggerMode.Kind.SINGLE_SHOT)
	w.press_action(action)
	for i in 150:
		await tree.physics_frame
		if stone.cell() == dest and not stone.is_moving_horizontally():
			return
	fail("failed to move %s : %s instead of %s" % [key, stone.cell(), dest])


func test_valley_west_and_east() -> void:
	director.classic_stages = false
	await _enter("bell_valley")
	await _walk_to(Vector3(.5, 0, -1.5))
	await _ring("valley_bell")
	await _walk_to(Vector3(6.5, 0, -1.5))
	await _put("east_stone", Vector3(7.5, 0, 1.5), FORWARD, Vector3i(8, 0, 0))
	await _walk_into_goal([Vector3(8.4, 0, -1), Vector3(12.6, 0, -1)])
	assert_true(await _cleared())


func test_valley_reuse_west_stone() -> void:
	director.classic_stages = false
	await _enter("bell_valley")
	await _walk_to(Vector3(.5, 0, -1.5))
	await _ring("valley_bell")
	await _walk_to(Vector3(6.5, 0, -1.5))
	await _put("north_stone", Vector3(6.5, 0, .5), RuleAction.Kind.RIGHT, Vector3i(8, 0, 0))
	await _walk_into_goal([Vector3(8.4, 0, -1), Vector3(12.6, 0, -1)])
	assert_true(await _cleared())


func test_three_hand_bells() -> void:
	director.classic_stages = false
	await _enter("three_bells")
	await _walk_to(Vector3(10.5, 0, -.5))
	await _ring("east_bell")
	await _walk_to(Vector3(3.5, 0, 6.5))
	await _walk_to(Vector3(-5.5, 0, 6.5))
	await _walk_to(Vector3(-7.5, 0, -.5))
	await _ring("west_bell")
	await _walk_to(Vector3(-5.5, 0, -3.5))
	await _walk_to(Vector3(-5.5, 0, -11.5))
	await _walk_to(Vector3(1.5, 0, -14.5))
	await _put("nut_step", Vector3(1.25, 0, -15.5), RuleAction.Kind.RIGHT, Vector3i(3, 0, -16))
	await _walk_to(Vector3(6.5, 0, -15.5))
	await _walk_to(Vector3(6.5, 0, -21.5))
	await _ring("north_bell")
	await _walk_to(Vector3(5.45, 0, -21.5))
	await _walk_into_goal()
	assert_true(await _cleared())


func test_ridge_j_and_weight() -> void:
	director.classic_stages = false
	await _enter("windy_ridge")
	await _walk_to(Vector3(2.5, 1, -5.55))
	await _walk_to(Vector3(2.5, 2, -7.6))
	await _walk_to(Vector3(-5.5, 2, -8.8))
	await _ring("wind_bell")
	await _walk_to(Vector3(-4.2, 2, -9.4))
	await _walk_to(Vector3(-4.2, 2, -12.15))
	await _walk_to(Vector3(-5.5, 3, -12.35))
	await _walk_to(Vector3(-5.5, 3, -12.8))
	await _walk_to(Vector3(-5.5, 4, -14.55))
	await _walk_to(Vector3(-2.5, 5, -19.3))
	await _walk_to(Vector3(-2.5, 5, -19.8))
	await _walk_to(Vector3(-2.5, 6, -21.55))
	await _put("saddle_west", Vector3(-2.4, 6, -23.5), RuleAction.Kind.RIGHT, Vector3i(0, 6, -24))
	await _walk_into_goal([Vector3(-2.5, 6, -24.6), Vector3(-2.5, 6, -29.9)])
	assert_true(await _cleared())


func test_rolling_j_and_weight() -> void:
	director.classic_stages = false
	await _enter("w2_rolling_shots")
	await _push_block("rolling_rock", FORWARD, 5, Vector3(-1.25, -.5, 0))
	await _push_block("rolling_rock", RuleAction.Kind.RIGHT, 6, Vector3(-1.25, -.5, 0))
	assert_eq(_block("rolling_rock").cell(), Vector3i(7, 0, -1))
	await _walk_to(Vector3(6.5, 1, .5))
	await _walk_to(Vector3(16.5, 0, .5))
	await _ring("isle_bell")
	await _walk_to(Vector3(6.5, 1, .5))
	await _lift_up("plateau_lift", Vector3(.5, 0, -7.5), Vector3(-2.5, 2, -8.5))
	await _walk_to(Vector3(-3.5, 2, -6.65), .28)
	var edge := Vector3i(-4, 1, -5)
	_lend(w.terrain_target(edge), _slot_of(RuleAction.Kind.BACK), TriggerMode.Kind.SINGLE_SHOT)
	w.press_action(RuleAction.Kind.BACK)
	await wait_physics_frames(60)
	await _walk_to(Vector3(-2.5, 2, -5.6))
	await _walk_to(Vector3(-2.5, 0, -2.8))
	await _give_kit_a_move()
	assert_true(await _wait_creature_in("kit", OpenIslandsW2.ROLLING_NEST, 2100))
	await _walk_to(Vector3(-3.5, 1, -3.45))
	await _walk_to(Vector3(-3.5, 2, -6.5))
	await _walk_into_goal()
	assert_true(await _cleared())


func test_timed_island_relay() -> void:
	director.classic_stages = false
	await _enter("w2_timed_bells")
	await _ground_cell_lift(Vector3i(8, -1, 1), Vector3(8.5, 2.0, 0.4))
	await _walk_to(Vector3(1.0, 2.0, -2.55))
	await _ring_here("timed_bell")
	await wait_physics_frames(75)
	await _walk_to(Vector3(0.7, 2.0, -4.25))
	await _walk_to(Vector3(0.7, 3.0, -5.45))
	await _walk_to(Vector3(0.7, 3.0, -8.55))
	var bell := w.bells_by_key["island_bell"]
	_face(bell.global_position)
	w.interact(bell)
	await wait_physics_frames(2)
	assert_true(bell.is_ringing())
	await wait_physics_frames(75)
	await _walk_to(Vector3(0.5, 3.0, -12.45))
	await _walk_to(Vector3(0.5, 4.0, -14.55))
	await _walk_into_goal()
	assert_true(await _cleared())


func test_three_bells_no_easy_exit_without_weight() -> void:
	director.classic_stages = false
	await _enter("three_bells")
	await _walk_to(Vector3(10.5, 0, -.5))
	await _ring("east_bell")
	await _walk_to(Vector3(3.5, 0, 6.5))
	await _walk_to(Vector3(-5.5, 0, 6.5))
	await _walk_to(Vector3(-7.5, 0, -.5))
	await _ring("west_bell")
	await _walk_to(Vector3(-5.5, 0, -3.5))
	await _walk_to(Vector3(-5.5, 0, -11.5))
	await _walk_to(Vector3(6.5, 0, -15.0))
	var reached := await _run_and_jump(
		Vector3(6.5, 0, -15.0), Vector3(6.5, 0, -15.92), Vector3(6.5, 0, -22.5)
	)
	if reached:
		await _ring("north_bell")
		await _walk_into_goal([Vector3(6.4, 0, -22.5)])
	assert_false(await _cleared(20), "crossing alone does not keep the north bridge supported")
