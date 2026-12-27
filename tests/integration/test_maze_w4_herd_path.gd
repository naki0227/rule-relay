extends "res://tests/integration/maze_play.gd"
## 群れの道（ソロ）の立体迷路。歩く子羊を板の上で止める道と、岸の石を洞くつへ落とす道を、操作だけで通す。

const CORE := Vector3(0.5, 0, 0.5)


func _stop_when_past(key: String, z: float) -> void:
	for i in 900:
		if _creature(key).global_position.z < z:
			break
		await tree.physics_frame
	await _recall_move(key)


## 子羊から移動だけ取り戻す代わりに、全部取り戻す（F は全部。ジャンプは自分が使える）。
func _recall_move(key: String) -> void:
	await _recall_creature(key)
	await wait_physics_frames(60)


func _up_the_trunk(to: int) -> void:
	await _route([Vector3(-0.5, 2, 10), Vector3(-0.5, 3, 7), Vector3(-1.0, 3, 4.5)])
	await _climb_spiral(CORE, 5.0, 130, 46, Vector2i(4, to))


func _to_the_flag() -> void:
	assert_true(await _wait_door("herd_bridge", true, 1200), "three on the scale")
	await _route([Vector3(-7.5, 12, 1.0), Vector3(-15, 12, 1.5), Vector3(-19.7, 12, 1.5)])
	await _walk_into_goal([Vector3(-23.0, 13, -0.5)])
	assert_true(await _cleared())


func test_stop_a_walking_lamb_on_the_inner_plate() -> void:
	await _enter(World4Stages.HERD_ID)
	await _walk_to(Vector3(1.0, 0, 23.5))
	await _recall_creature("lamb_a")  # 段を上がるため、まず子羊のジャンプを借りる
	await _route([Vector3(1.8, 0, 21), Vector3(1.8, 1, 15.5)])
	assert_true(await _wait_door("cave_gate", false), "I hold the gate")
	await _walk_to(Vector3(1.6, 1, 14.3), 0.2)
	await _throw_lend(_creature("lamb_a"), _slot_of(JUMP), TriggerMode.Kind.NONE)
	await _throw_lend(_creature("lamb_a"), _slot_of(RIGHT), TriggerMode.Kind.NONE)
	await _stop_when_past("lamb_a", 12.6)
	assert_true(_plate_pressed("inner_plate"), "the lamb stopped on the inner plate")
	await _send_c()
	await _call_the_rest_from_above()


func _send_c() -> void:
	await _route([Vector3(1.6, 1, 18.5), Vector3(1.0, 0, 21.0), Vector3(-7.9, 0, 21.0)])
	await _give_creature("lamb_c", [_slot_of(LEFT)])
	await _route([Vector3(0.0, 0, 21.0), Vector3(1.6, 1, 18.0), Vector3(1.4, 1, 14.0)])


## b を小島から呼び、上で b のジャンプを受け取って、下で待つ a へ投げる。
func _call_the_rest_from_above() -> void:
	await _up_the_trunk(9)
	assert_true(_door_closed("islet_root"), "and it holds the root to the islet")
	await _walk_to(Vector3(8.5, 10, 0.5))
	await _throw_lend(_creature("lamb_b"), _slot_of(BACK), TriggerMode.Kind.NONE)
	assert_true(await _wait_wish("lamb_b"))
	assert_true(await _wait_wish("lamb_c"))
	await _climb_spiral(CORE, 5.0, 46, 46, Vector2i(10, 11))
	await _walk_to(Vector3(-1.4, 12, 4.8), 0.3)
	await _recall_creature("lamb_b")  # 座った子羊の力は、もう要らない
	await _climb_down_to_the_north_step()
	await _throw_lend(_creature("lamb_a"), _slot_of(JUMP), TriggerMode.Kind.NONE)
	await _throw_lend(_creature("lamb_a"), _slot_of(RIGHT), TriggerMode.Kind.NONE)
	assert_true(await _wait_wish("lamb_a"), "a is seated")
	await wait_physics_frames(600)
	for key in World4Stages.HERD:
		assert_true(_creature(key).is_wish_met(), key + " stays on the scale while we look around")
	await _climb_spiral(CORE, 5.0, 314, 46, Vector2i(8, 11))
	await _to_the_flag()


## 洞くつの奥がまっすぐ見える、北側の段（高さ 7）へ下りる。
func _climb_down_to_the_north_step() -> void:
	for h: int in [11, 10, 9, 8, 7]:
		var angle := deg_to_rad(46.0 - 46.0 * (10 - h))
		await _walk_to(CORE + Vector3(cos(angle) * 5.0, h, sin(angle) * 5.0), 0.5)


func _borrow_a_jump_and_go_to_the_bank() -> void:
	await _enter(World4Stages.HERD_ID)
	await _walk_to(Vector3(1.0, 0, 23.5))
	await _recall_creature("lamb_a")
	await _route([Vector3(8.0, 0, 27.5), Vector3(14.5, 0, 25.0)])
	await _climb_spiral(CORE, 26.0, 40, -7, Vector2i(2, 9))
	await _route(
		[
			Vector3(22.0, 9, 3.0),
			Vector3(20.6, 9, 4.0),
			Vector3(19.6, 9, 10.0),
			Vector3(17.0, 9, 14.4),
			Vector3(7.6, 9, 15.5)
		]
	)


func test_drop_the_bank_stone_and_slip_it_under_the_gate() -> void:
	await _borrow_a_jump_and_go_to_the_bank()
	await _shove("bank_stone", LEFT, 4, Vector3(1.6, -0.5, 0))
	await wait_physics_frames(60)
	await _walk_to(Vector3(1.5, 1, 17.7), 0.6)
	await _shove("bank_stone", LEFT, 1, Vector3(0, -0.5, 1.3))
	await _shove("bank_stone", FORWARD, 3, Vector3(0, -0.5, 1.6))
	var stone := _block("bank_stone")
	await _walk_to(stone.global_position + Vector3(0, -0.5, 1.6), 0.4)
	await _lend(stone, _slot_of(JUMP), SHOT)
	await _lend(stone, _slot_of(FORWARD), SHOT)
	w.press_action(JUMP)
	await wait_physics_frames(8)
	w.press_action(FORWARD)
	await wait_physics_frames(80)
	assert_eq(stone.cell(), Vector3i(1, 2, 12), "slipped under the gate onto the inner plate")
	assert_true(_plate_pressed("inner_plate"))
	await _send_c()
	await _throw_lend(_creature("lamb_a"), _slot_of(JUMP), TriggerMode.Kind.NONE)
	await _throw_lend(_creature("lamb_a"), _slot_of(RIGHT), TriggerMode.Kind.NONE)
	await _stop_when_past("lamb_a", 12.6)
	await _call_the_rest_from_above()


## ふもとで a と c にジャンプを返して 2 匹とも送り出し、自分だけ跳べずに残っても詰まない。
## 子羊が天びんの前を通ると、ふもとの戸が開いたままになり、石から天びんの前へ戻って力を借り直せる。
func test_the_root_door_brings_a_jumpless_player_back_to_the_lambs() -> void:
	await _enter(World4Stages.HERD_ID)
	await _walk_to(Vector3(1.0, 0, 23.5))
	await _recall_creature("lamb_a")
	await _route([Vector3(1.8, 0, 21), Vector3(1.8, 1, 15.5)])
	assert_true(await _wait_door("cave_gate", false), "I hold the gate")
	await _walk_to(Vector3(1.6, 1, 14.3), 0.2)
	await _throw_lend(_creature("lamb_a"), _slot_of(JUMP), TriggerMode.Kind.NONE)
	await _throw_lend(_creature("lamb_a"), _slot_of(RIGHT), TriggerMode.Kind.NONE)
	assert_true(await _wait_wish("lamb_a"), "a went up alone")
	assert_false(_me().can(JUMP), "and I cannot jump")
	await _route([Vector3(1.6, 1, 18.5), Vector3(1.0, 0, 21.0), Vector3(-7.9, 0, 21.0)])
	await _give_creature("lamb_c", [_slot_of(LEFT)])
	await wait_physics_frames(900)
	await _route([Vector3(-1.6, 0, 21.0), Vector3(-1.6, 0, 18.5)])
	assert_true(w.is_within_reach(_creature("lamb_c")), "c waits in reach of the low path")
	assert_true(await _wait_door("root_door", false), "the lamb opened the root door")
	await _route([Vector3(-1.6, 0, 21.0), Vector3(1.5, 0, 27.0), Vector3(8.0, 0, 26.5)])
	for i in 60:
		if _me().global_position.y > 6.0:
			break
		await _try_walk_to(Vector3(8.5, 0, 21.5), 0.3, 6)
	await wait_physics_frames(30)
	assert_almost(_me().global_position.y, 12.0, 0.5, "the stone took me up to the scale")
	await _walk_to(Vector3(-6.3, 12, 1.4))
	await _recall_creature("lamb_a")
	assert_true(_me().can(JUMP) and _me().can(RIGHT), "the seated lamb gave it all back")
	assert_true(_creature("lamb_a").is_wish_met(), "and it keeps its seat")


## 岸の石を枯れ木へ跳ね上げても、枝の上には乗らない（乗ると、付けた力ごと手が届かなくなる）。
func test_the_bank_stone_cannot_climb_the_dead_tree() -> void:
	await _borrow_a_jump_and_go_to_the_bank()
	await _shove("bank_stone", RIGHT, 4, Vector3(-1.6, -0.5, 0))
	await _shove("bank_stone", BACK, 1, Vector3(-1.6, -0.5, 0))
	assert_eq(_block("bank_stone").cell(), Vector3i(10, 9, 17))
	await _hop_block("bank_stone", BACK)
	assert_eq(_block("bank_stone").cell(), Vector3i(10, 9, 17), "the trunk is too tall")


## 関所: 板に誰もいなければ門は開かない。奥の板が空なら、小島の子羊は沼を渡らない。
func test_no_lamb_passes_without_a_weight_on_the_plates() -> void:
	await _enter(World4Stages.HERD_ID)
	await _walk_to(Vector3(1.0, 0, 23.5))
	await _give_creature("lamb_a", [_slot_of(RIGHT)])
	await wait_physics_frames(900)
	assert_gt(_creature("lamb_a").global_position.z, 14.0, "stays in front of the gate")
	await _throw_lend(_creature("lamb_c"), _slot_of(LEFT), TriggerMode.Kind.NONE)
	assert_false(_door_closed("islet_root"))
