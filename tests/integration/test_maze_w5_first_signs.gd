extends "res://tests/integration/maze_play.gd"
## はじめての札（5-1・ソロ）の立体迷路。2 枚の札を入れ替えて石と台の両方を使う道と、台には触らず、
## 石を足場にしてから板へ送る道を、操作だけで通す。

const STONE := "sign_stone"
const LIFT := "sign_lift"
const MID := Vector3(0.5, 0, -7.5)
const NORTH: Array[Vector3] = [
	Vector3(-9.6, 0, -6.5),
	Vector3(-8.9, 0, -11.0),
	Vector3(-6.2, 0, -14.4),
	Vector3(-3.0, 0, -15.4),
	Vector3(1.0, 0, -15.7)
]
const SOUTH: Array[Vector3] = [
	Vector3(-3.0, 0, -15.4), Vector3(-6.2, 0, -14.4), Vector3(-8.9, 0, -11.0)
]


func _into_the_garden() -> void:
	await _enter(World5Stages.FIRST_ID)
	await _route([Vector3(0.5, 0, 12), Vector3(0.5, 0, 1.5), Vector3(-6.5, 0, -1.5)])


func _put_ban(action: RuleAction.Kind, key: String) -> void:
	await _lend(_block(key), _ban_slot(action), TriggerMode.Kind.NONE)
	assert_false(w.ledger.player_prohibited(action, _me().player_id), "parked the sign")


func _along_the_top_to_the_flag() -> void:
	await _route([Vector3(0.5, 2, -18.4), Vector3(0.5, 2, -22.0)])
	await _climb_spiral(MID, 16.6, 290, 12, Vector2i(3, 10))
	# 階段の溝の内側を北へ戻り、うさぎの窓の脇を通って南の橋へ
	await _route([Vector3(14.3, 10, -3.5), Vector3(14.3, 10, -8.5), Vector3(12.2, 10, -14.8)])
	await _route([Vector3(8.0, 10, -19.5), Vector3(0.5, 10, -23.5), Vector3(-10, 10, -20)])
	await _route(
		[
			Vector3(-15.0, 10, -15.8),
			Vector3(-17.4, 10, -12),
			Vector3(-17.4, 10, -8),
			Vector3(-16.7, 10, -4),
			Vector3(-10, 10, 3)
		]
	)
	await _route([Vector3(0.5, 10, 6)])
	assert_true(await _wait_door("pavilion_bridge", true), "the nut raised the bridge")
	await _route([Vector3(0.5, 10, 0), Vector3(0.5, 10, -2.6)])
	await _climb_spiral(MID, 5.0, 150, 55, Vector2i(11, 14))
	await _walk_into_goal()
	assert_true(await _cleared())


## 西の抜け道から、上の道では手の届かなかったうさぎの札を取り、「投げる」を渡す。
func _bunny_rings_the_bell() -> void:
	await _walk_to(Vector3(-14.5, 0, -8.4))
	await _recall_creature("sign_bunny")
	await _give_creature("sign_bunny", [_slot_of(THROW)])
	assert_true(await _wait_until_rung("terrace_bell"), "the nut rang the bell")
	await _recall_creature("sign_bunny")
	await _route([Vector3(-9.0, 0, -8.0)])


func _beside(key: String, off: Vector3) -> void:
	await _walk_to(_block(key).global_position + off, 0.4)


## 石を北の板まで歩かせ、力を取り返す。札も一緒に戻るので、石へ付け直しておく。
func _send_the_stone_to_the_plate(sign_action: RuleAction.Kind) -> void:
	await _lend(_block(STONE), _slot_of(FORWARD), REPEAT)
	await _walk_to(Vector3(-6.2, 0, -14.2))
	assert_true(await _wait_door("stair_gate", false, 1500), "the stone reached its plate")
	await _recall_all_from(STONE)
	await _put_ban(sign_action, STONE)


func test_swap_the_two_signs() -> void:
	await _into_the_garden()
	await _beside(STONE, Vector3(-1.4, -0.5, 0.6))
	await _take_sign(STONE)
	await _route(NORTH)
	await _take_sign(LIFT)
	await _put_ban(FORWARD, LIFT)
	await _route(SOUTH)
	await _beside(STONE, Vector3(-1.4, -0.5, -0.6))
	await _put_ban(JUMP, STONE)
	await _send_the_stone_to_the_plate(JUMP)
	await _bunny_rings_the_bell()
	await _route(NORTH)
	# 「前」の札が付いた台の上では前へ歩けない。後ろ向きに乗って、後ろ向きに降りる
	await _lend(_block(LIFT), _slot_of(JUMP), SHOT)
	await _back_off_to(Vector3(2.5, 0, -16.5), 0.2)
	w.press_action(JUMP)
	for i in 60:
		if _me().global_position.y > 2.05:
			break
		await tree.physics_frame
	await _back_off_to(Vector3(2.0, 2, -18.4))
	await _along_the_top_to_the_flag()


func test_the_stone_is_a_step_first_and_a_weight_after() -> void:
	await _into_the_garden()
	await _beside(STONE, Vector3(-1.4, -0.5, 0.6))
	await _take_sign(STONE)
	await _route(NORTH)
	await _put_ban(FORWARD, LIFT)
	await _route(SOUTH)
	await _shove(STONE, FORWARD, 12, Vector3(-1.4, -0.5, 0.4))
	await _shove(STONE, RIGHT, 4, Vector3(0.2, -0.5, 1.4))
	assert_eq(_block(STONE).cell(), Vector3i(-4, 0, -16))
	await _bunny_rings_the_bell()
	await _route([NORTH[0], NORTH[1], Vector3(-3.5, 0, -14.4)])
	await _walk_to(Vector3(-3.5, 1, -15.5), 0.25)
	await _walk_to(Vector3(-3.3, 2, -17.3))
	# 足場にしていた石を、上から板へ送り返す
	await _lend(_block(STONE), _slot_of(LEFT), REPEAT)
	assert_true(await _wait_door("stair_gate", false, 900), "sent from step to plate")
	await _along_the_top_to_the_flag()


## 関所: 板に石が無ければ階段の戸は開かない。人が踏んでも、上がるころには閉まっている。
func test_the_stairs_need_the_weight_to_stay() -> void:
	await _into_the_garden()
	await _route([NORTH[0], NORTH[1], Vector3(-7.5, 0, -15.5)])
	await wait_physics_frames(60)
	await _route([Vector3(-3.5, 0, -14.8)])
	await wait_physics_frames(60)
	assert_true(_door_closed("stair_gate"), "a body leaving the plate closes the stairs")


## 関所: 石に乗って跳ねても、下の道からは生け垣の上に届かない。
func test_the_hedge_is_too_high_for_the_stone() -> void:
	await _into_the_garden()
	await _beside(STONE, Vector3(-1.4, -0.5, 0.6))
	await _take_sign(STONE)
	await _route(NORTH)
	await _put_ban(FORWARD, LIFT)
	await _route(SOUTH)
	await _beside(STONE, Vector3(-1.4, -0.5, 0))
	assert_lt(await _ride_height(STONE), 7.2, "garden to the hedge top")
