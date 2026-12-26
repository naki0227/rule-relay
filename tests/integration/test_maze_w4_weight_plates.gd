extends "res://tests/integration/maze_play.gd"
## 重さの板（ソロ）の立体迷路。石を先に倒木の中で送る道と、石に上の道を登らせる道を、操作だけで通す。

const LAMB := "lamb"
const TREE := Vector3(19.5, 0, 0.5)


func _seat_the_lamb_and_take_the_jump() -> void:
	await _walk_to(_creature(LAMB).global_position + Vector3(0, 0, 1.4), 0.5)
	await _give_creature(LAMB, [_slot_of(RIGHT)])
	assert_true(await _wait_wish(LAMB))
	assert_true(await _wait_door("log_pillar", true), "the pillar fills the break")
	await _walk_to(Vector3(-15.8, 8, 9.5))
	await _recall_creature(LAMB)
	await wait_physics_frames(120)
	assert_true(_door_closed("log_pillar"), "the lamb stays on its stump")


func _up_the_root_steps() -> void:
	await _route([Vector3(-20.5, 8, 4.5), Vector3(-28.5, 8, 4.0), Vector3(-29.3, 8, 1.5)])
	for i in 6:
		await _walk_to(Vector3(-27.0 + i * 2, 9 + i, 0.5), 0.5)


func _over_the_log_to_the_flag() -> void:
	await _route([Vector3(-10, 14, 1.6), Vector3(8.5, 14, 1.6)])
	assert_true(await _wait_door("tree_gate", false), "the stone opened the trunk")
	await _route([Vector3(10, 14, 0.5), Vector3(15.5, 14, 0.5)])
	await _climb_spiral(TREE, 4.2, 135, -40, Vector2i(15, 22))
	await _walk_into_goal([Vector3(15.6, 22, -1.6), Vector3(13, 22, 0.5)])
	assert_true(await _cleared())


func test_send_the_stone_through_before_the_lamb_sits() -> void:
	await _enter("w4_weight_plates")
	await _route([Vector3(-17.5, 8, 5.9), Vector3(-11.5, 8, 5.7), Vector3(-11.5, 8, 0.5)])
	await _shove("log_stone", RIGHT, 13, Vector3(-1.6, -0.5, 0))
	assert_true(_plate_pressed("log_plate"))
	await _route([Vector3(-11.5, 8, 0.5), Vector3(-11.5, 8, 5.7), Vector3(-17.5, 8, 5.9)])
	await _seat_the_lamb_and_take_the_jump()
	await _up_the_root_steps()
	await _over_the_log_to_the_flag()


func test_seat_the_lamb_first_and_drop_the_stone_from_above() -> void:
	await _enter("w4_weight_plates")
	await _seat_the_lamb_and_take_the_jump()
	await _route([Vector3(-20.5, 8, 4.5), Vector3(-28.5, 8, 4.0), Vector3(-30.5, 8, 2.4)])
	await _shove("bank_stone", RIGHT, 1, Vector3(-0.5, -0.5, 1.7))
	for i in 6:
		await _hop_up("bank_stone")
	assert_eq(_block("bank_stone").cell(), Vector3i(-18, 14, 0), "climbed the root steps")
	await _shove("bank_stone", RIGHT, 23, Vector3(-0.3, -0.5, 1.15))
	await wait_physics_frames(60)
	assert_eq(_block("bank_stone").cell(), Vector3i(5, 8, 0), "fell through the skylight")
	for i in 3:
		await _walk_to(Vector3(4.4, 14, 0.5), 0.2)
		await _throw_lend(_block("bank_stone"), _slot_of(RIGHT), SHOT)
		await wait_physics_frames(30)
		await _fire(RIGHT)
		await wait_physics_frames(40)
	assert_true(_plate_pressed("log_plate"))
	await _over_the_log_to_the_flag()


## 石にジャンプと D を貸して、1 段上へ跳ね上げる。
func _hop_up(key: String) -> void:
	var stone := _block(key)
	var from := stone.cell()
	await _walk_to(stone.global_position + Vector3(-0.2, -0.5, 1.15), 0.4)
	await _lend(stone, _slot_of(JUMP), SHOT)
	await _lend(stone, _slot_of(RIGHT), SHOT)
	w.press_action(JUMP)
	await wait_physics_frames(8)
	w.press_action(RIGHT)
	await wait_physics_frames(70)
	if stone.cell().y == from.y + 1 and from.y < 13:
		await _shove(key, RIGHT, 1, Vector3(0, -0.5, 1.15))


## 関所: 子羊が台にいないと上の道は切れている。板に石が無いと幹の戸は開かない。
func test_the_break_and_the_gate_hold() -> void:
	await _enter("w4_weight_plates")
	await _walk_to(_creature(LAMB).global_position + Vector3(0, 0, 1.4), 0.5)
	await _recall_creature(LAMB)
	await _up_the_root_steps()
	await _walk_to(Vector3(-3.0, 14, 0.5))
	w.press_action(JUMP)
	assert_false(await _try_walk_to(Vector3(4.5, 14, 0.5), 0.5, 200), "the break is too wide")
	assert_lt(_me().global_position.y, 9.0, "landed inside the log")
	await _enter("w4_weight_plates")
	await _seat_the_lamb_and_take_the_jump()
	await _up_the_root_steps()
	await _route([Vector3(-10, 14, 1.6), Vector3(8.5, 14, 1.6)])
	assert_true(_door_closed("tree_gate"))
	assert_false(await _try_walk_to(Vector3(15, 14, 0.5), 0.5, 200), "the trunk is shut")
