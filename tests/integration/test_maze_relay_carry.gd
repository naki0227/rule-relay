extends "res://tests/integration/maze_play.gd"
## みんなで回す（1-2 ソロ）: ふたつの丘。石を谷へ落として東の岩棚へ上がる道と、肩から谷を跳び越える道を、操作だけで通す。

const RELAY := StageCatalog.RELAY_ID


func _take_the_jump_below() -> void:
	await _route([Vector3(-0.5, 0, 2), Vector3(-3.5, 0, -13.5)])
	await _recall_all_from("bouncer")
	assert_eq(w.ledger.ability_count(JUMP, _me().player_id), 1, "the only jump of the stage")
	await wait_physics_frames(60)
	await _lift_up("bouncer", Vector3(-4.8, 0, -13.5), Vector3(-9.0, 2, -13.5))


## はねる台に乗ったまま上がり、台に残した力を上の段から取る。
func _ride_first_and_take_it_from_above() -> void:
	await _route([Vector3(-0.5, 0, 2), Vector3(-4.8, 0, -13.5)])
	await _walk_to(Vector3(-6.5, 0, -13.5), 0.3)
	for frame in 400:
		_face(Vector3(-9.0, 2, -13.5))
		_me().move_intent = Vector2(0, 1) if _me().position.y >= 1.95 else Vector2.ZERO
		if _me().position.x < -8.3:
			break
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_false(_me().can(JUMP), "the tile still owns the jump")
	await _walk_to(Vector3(-9.0, 2, -13.5))
	await _recall_all_from("bouncer")


func _up_to_the_west_shoulder() -> void:
	await _route([Vector3(-12.5, 2, -13.5), Vector3(-12.5, 6, -24.5), Vector3(-8.5, 6, -23.5)])
	await _walk_to(Vector3(-7.7, 6, -18))
	await _jump_across(Vector3(-7.7, 6, -15.6), Vector3(-7.7, 6, -11))


func _east_shoulder_to_the_flag() -> void:
	await _shove("turn_lift", FORWARD, 2, Vector3(1.6, -0.5, 0))
	await _ride_up("turn_lift", Vector3(17.5, 9, -2.5))
	await _over([Vector2(21.5, -6), Vector2(22.5, -13.5), Vector2(19.5, -22)], 13.5)
	await _route([Vector3(15.5, 14, -25.5), Vector3(-14.5, 14, -25.5)])
	await _over([Vector2(-17, -18.5), Vector2(-15.5, -8)], 16)
	await _walk_into_goal()
	assert_true(await _cleared())


func test_drop_the_west_stone_and_climb_from_the_valley() -> void:
	await _enter(RELAY)
	await _take_the_jump_below()
	await _up_to_the_west_shoulder()
	await _walk_to(Vector3(-8.5, 6, -6.4))
	_leave_with("west_stone", RIGHT, REPEAT)
	assert_true(await _until_cell("west_stone", Vector3i(5, 0, -5)), "it slid across the valley")
	await _route([Vector3(-3.5, 6, -4.5), Vector3(-1, 0, -3.5), Vector3(4.0, 0, -6.0)])
	await _recall_all_from("west_stone")
	await _shove("west_stone", FORWARD, 3, Vector3(-1.6, -0.5, 0))
	await _ride_up("west_stone", Vector3(6.8, 3, -8))
	await _route([Vector3(14, 3, -8.5), Vector3(25.5, 6, -8.5), Vector3(25, 6, -5)])
	await _route([Vector3(22, 6, 1), Vector3(19, 6, 3)])
	await _east_shoulder_to_the_flag()


func test_leap_the_broken_bridge_from_the_stone() -> void:
	await _enter(RELAY)
	await _ride_first_and_take_it_from_above()
	await _up_to_the_west_shoulder()
	await _shove("west_stone", RIGHT, 6, Vector3(0, -0.5, -1.6))
	assert_eq(_block("west_stone").cell(), Vector3i(-3, 6, -5), "at the tip of the broken bridge")
	await _leap_from("west_stone", Vector3(6.0, 6, -4.5))
	await _route([Vector3(9.5, 6, -3), Vector3(12, 6, 1), Vector3(16, 6, 4)])
	await _east_shoulder_to_the_flag()


## 関所: 跳ぶ力を取るまで段へ上がれない。取っても、自分の跳びでは落ちた橋を越えられない。
func test_the_first_shelf_and_the_broken_bridge_are_gates() -> void:
	await _enter(RELAY)
	assert_false(_me().can(JUMP))
	assert_eq(w.ledger.world_vessels().size(), 0, "no jump lies on the ground")
	assert_false(await _try_walk_to(Vector3(8, 1, 10.5), 0.3, 200), "one step is a wall")
	await _take_the_jump_below()
	await _up_to_the_west_shoulder()
	assert_false(
		await _run_and_jump(Vector3(-7, 6, -4.5), Vector3(-2.3, 6, -4.5), Vector3(6, 6, -4.5), 150),
		"the plain jump does not cross"
	)


## 関所: 西の肩の石に乗って跳ねても、西の頂（旗）と頂の橋には届かない。
func test_the_west_stone_does_not_reach_the_west_top() -> void:
	await _enter(RELAY)
	await _take_the_jump_below()
	await _up_to_the_west_shoulder()
	assert_lt(await _ride_height("west_stone"), 13.3, "shoulder to the arch and the top")


## 石を島の外や、東の肩から谷へ押しても、低い縁で止まる（やり直しが要らない）。
func test_the_curbs_keep_both_stones_on_their_shoulders() -> void:
	await _enter(RELAY)
	await _take_the_jump_below()
	await _up_to_the_west_shoulder()
	await _shove("west_stone", BACK, 5, Vector3(-1.2, -0.5, -1.0))
	await _slide("west_stone", LEFT)
	print("    west rim: ", _block("west_stone").cell())
	assert_eq(_block("west_stone").cell().y, 6, "the outer rim holds it")
	await _slide("west_stone", BACK)
	print("    south rim: ", _block("west_stone").cell())
	assert_eq(_block("west_stone").cell().y, 6, "and so does the south rim")
	await _shove("west_stone", FORWARD, 1, Vector3(1.2, -0.5, -1.0))
	await _walk_to(_block("west_stone").global_position + Vector3(1.6, -0.5, 1.2), 0.4)
	await _slide("west_stone", RIGHT)
	assert_eq(_block("west_stone").cell().y, 0, "only the valley side is open")
	await _slide("west_stone", BACK)
	assert_eq(_block("west_stone").cell().y, 0, "the valley mouth is closed too")
	print("    west stone rests at ", _block("west_stone").cell())
