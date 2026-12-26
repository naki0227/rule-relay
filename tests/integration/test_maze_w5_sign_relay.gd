extends "res://tests/integration/maze_play.gd"
## 札の受け渡し（5-5・ソロ）の立体迷路。1 枚の札を橋と屋上の門に使い回す道と、右へ戻る石を左へ
## 押し続けて、門の開いた間にくぐる道を、操作だけで通す。

const LAMB := "relay_lamb"
const STONE := "heavy_stone"


func _seat_the_lamb() -> void:
	await _enter(World5Stages.RELAY_ID)
	await _route([Vector3(0.5, 0, 19), Vector3(-4.0, 0, 15.5)])
	await _recall_creature(LAMB)
	await _give_creature(LAMB, [_slot_of(BACK), _slot_of(JUMP)])
	assert_true(await _wait_wish(LAMB), "the lamb sits on its plate")
	await wait_physics_frames(60)
	await _walk_to(_creature(LAMB).global_position * Vector3(1, 0, 1) + Vector3(0.5, 0, -2.6), 0.5)
	await _recall_creature(LAMB)


## 石を西へ 1 つ寄せ、「右」の札で留める。橋が上がり、内の門が閉まる。
func _hold_the_bridge() -> void:
	await _throw_lend(_block(STONE), _slot_of(LEFT), SHOT)
	await _throw_lend(_block(STONE), _ban_slot(RIGHT), TriggerMode.Kind.NONE)
	await _fire(LEFT)
	assert_true(await _wait_door("drawbridge", true), "the bridge stays up")


func _cross_and_take_the_sign_back() -> void:
	await _walk_to(Vector3(0.5, 0, 12.6))
	await _hold_the_bridge()
	await _route([Vector3(0.5, 0, 6), Vector3(0.5, 0, 0.5)])
	assert_true(await _wait_door("inner_gate", true), "the inner gate shuts behind the bridge")
	await _take_sign(STONE)
	assert_true(await _wait_door("inner_gate", false), "and opens again without the sign")


func _through_the_walls_to_the_hall() -> void:
	await _route([Vector3(0.5, 0, -11.5), Vector3(-17.5, 0, -7.5), Vector3(-21.5, 0, -6.5)])
	await _route([Vector3(-24.5, 0, -5.6)])
	await _climb_spiral(Vector3(-25.5, 0, -1.5), 3.4, -100, -62, Vector2i(1, 5))
	await _route([Vector3(-21, 5, -2.5), Vector3(0.5, 5, -2.0)])


func _up_the_east_tower() -> void:
	await _route([Vector3(21, 5, -2.5)])
	await _climb_spiral(Vector3(26.5, 0, -1.5), 3.4, 250, 70, Vector2i(6, 10))
	await _route([Vector3(21, 10, -2.5), Vector3(9.5, 10, -2.5)])


func _to_the_flag() -> void:
	await _route([Vector3(6.9, 10, -2.5), Vector3(6.9, 10, -5.5), Vector3(-5.8, 16, -5.5)])
	await _walk_into_goal([Vector3(-5.5, 16, -1.5)])
	assert_true(await _cleared())


func test_put_the_same_sign_back_from_inside_the_wall() -> void:
	await _seat_the_lamb()
	await _cross_and_take_the_sign_back()
	await _through_the_walls_to_the_hall()
	await _hold_the_bridge()
	await _up_the_east_tower()
	assert_false(_door_closed("roof_gate"), "the roof gate is open while the bridge is up")
	await _to_the_flag()


func test_slip_through_while_the_stone_is_pushed_back_and_forth() -> void:
	await _seat_the_lamb()
	await _cross_and_take_the_sign_back()
	await _through_the_walls_to_the_hall()
	await _throw_lend(_block(STONE), _slot_of(LEFT), REPEAT)
	await _up_the_east_tower()
	assert_true(await _wait_door("roof_gate", true))
	assert_true(await _wait_door("roof_gate", false))
	await _to_the_flag()


## 関所: 札で留めなければ、橋は渡りきる前に沈む。
func test_the_bridge_sinks_without_the_sign() -> void:
	await _seat_the_lamb()
	await _walk_to(Vector3(0.5, 0, 12.6))
	await _throw_lend(_block(STONE), _slot_of(LEFT), SHOT)
	w.press_action(LEFT)
	await wait_physics_frames(20)
	assert_false(await _try_walk_to(Vector3(0.5, 0, 0.5), 0.5, 200), "too short to cross")


## 関所: 橋を下げたままでは屋上に出られない。
func test_the_roof_gate_stays_shut_while_the_bridge_is_down() -> void:
	await _seat_the_lamb()
	await _cross_and_take_the_sign_back()
	await _through_the_walls_to_the_hall()
	await _up_the_east_tower()
	await _route([Vector3(6.9, 10, -2.5), Vector3(6.9, 10, -5.5)])
	assert_false(await _try_walk_to(Vector3(3.0, 11, -5.5), 0.5, 200), "the roof gate is shut")
