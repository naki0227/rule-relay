extends "res://tests/integration/maze_play.gd"
## 鳴りつづける鐘（2-5・ソロ）の立体迷路。石を戸に押し付けておく道と、せり上がる壁の上に置いておく道を通す。

const ID := "w2_timed_bells"
const STONE := "time_stone"


func _ring_time_bell() -> void:
	await _walk_to(Vector3(16.5, 8, 10.9))
	await _ring("timed_bell")
	await _wait_door("time_span", true)


## 南東の台地へ上がり、鐘が鳴っているうちに橋を渡って、石を谷へ落とす。
func _fetch_the_stone() -> void:
	await _enter(ID)
	await _route([Vector3(2.0, 0, 18.5), Vector3(5.0, 0, 18.5), Vector3(20.5, 8, 18.5)])
	await _route([Vector3(22.8, 8, 18), Vector3(22.8, 8, 15)])
	await _ring_time_bell()
	await _route([Vector3(12.5, 8, 7.5), Vector3(11.5, 8, -6.5), Vector3(15.5, 8, -10.5)])
	await _move_to(LEFT, Vector3(0, -0.5, 1.5), func(at: Vector3i) -> bool: return at.x == 4)
	await wait_physics_frames(60)
	await _route([Vector3(6.5, 8, -11.5), Vector3(2.0, 0, -11.5)])
	await _move_to(BACK, Vector3(-1.5, -0.5, 0), func(at: Vector3i) -> bool: return at.z == -4)


func _move_to(action: RuleAction.Kind, beside: Vector3, done: Callable) -> void:
	for i in 40:
		if done.call(_block(STONE).cell()) or not get_failures().is_empty():
			break
		await _shove(STONE, action, 1, beside)
	assert_true(done.call(_block(STONE).cell()), "stone at %s" % _block(STONE).cell())


func _back_to_the_bell() -> void:
	await _route([Vector3(-9, 0, -0.5), Vector3(-3.4, 0, 3.8), Vector3(0.5, 0, 8)])
	await _route([Vector3(2.0, 0, 18.5), Vector3(5.0, 0, 18.5), Vector3(20.5, 8, 18.5)])
	await _route([Vector3(22.8, 8, 18), Vector3(22.8, 8, 15)])
	await _ring_time_bell()


## 戸の奥の敷居から、底の無い割れ目を跳び越える。
func _over_the_crack() -> void:
	await _walk_to(Vector3(-16.4, 1, -5.45), 0.2)
	await wait_physics_frames(20)
	await _jump_across(Vector3(-16.4, 1, -5.45), Vector3(-19.6, 1, -5.6))


func _up_the_north_west_and_over_to_the_flag() -> void:
	await _over_the_crack()
	await _route([Vector3(-26, 4, -7), Vector3(-26, 12, -25.5), Vector3(-15, 16, -25.5)])
	await _route([Vector3(-15, 16, -20.0), Vector3(-9.8, 16, -20.0)])
	await _ring("island_bell")
	await _route([Vector3(-15, 16, -18), Vector3(-19.5, 16, -10), Vector3(-19.5, 16, 6.5)])
	await _walk_into_goal([Vector3(-15, 16, 9.5)])
	assert_true(await _cleared())


## 石を戸に押し付けたまま鐘を鳴らしに行く。戸が沈むと石が入り、戸は閉じられなくなる。
func test_leave_the_stone_pushing_at_the_door() -> void:
	await _fetch_the_stone()
	await _move_to(LEFT, Vector3(0, -0.5, 1.5), func(at: Vector3i) -> bool: return at.x == -13)
	await _move_to(FORWARD, Vector3(1.5, -0.5, 0), func(at: Vector3i) -> bool: return at.z == -7)
	await _move_to(LEFT, Vector3(0.5, -0.5, 1.5), func(at: Vector3i) -> bool: return at.x == -15)
	await _lend(_block(STONE), _slot_of(LEFT), REPEAT)
	await _back_to_the_bell()
	await wait_physics_frames(60 * 16)
	assert_eq(_block(STONE).cell(), Vector3i(-16, 0, -7), "the stone holds the door")
	assert_false(_door_closed("west_wall"), "the wall is down again")
	assert_false(_door_closed("west_door"), "the door cannot close")
	await _route([Vector3(8, 8, 8), Vector3(2.5, 0, 4.2), Vector3(-3.4, 0, 3.8)])
	await _route([Vector3(-9, 0, 0), Vector3(-13.5, 0, -5.6), Vector3(-15.8, 0, -5.8)])
	await _up_the_north_west_and_over_to_the_flag()


## 石を戸の奥へ入れて、上の台地から谷へ飛び降りてしまっても詰まない。石は敷居で止まり、閉じた戸の外から
## 押せば割れ目へ落ちて、元の台地へ戻る。
func test_the_stone_left_behind_the_door_comes_home() -> void:
	await _fetch_the_stone()
	await _move_to(LEFT, Vector3(0, -0.5, 1.5), func(at: Vector3i) -> bool: return at.x == -13)
	await _move_to(FORWARD, Vector3(1.5, -0.5, 0), func(at: Vector3i) -> bool: return at.z == -7)
	await _move_to(LEFT, Vector3(0.5, -0.5, 1.5), func(at: Vector3i) -> bool: return at.x == -15)
	await _lend(_block(STONE), _slot_of(LEFT), REPEAT)
	await _back_to_the_bell()
	await wait_physics_frames(60 * 16)
	await _route([Vector3(8, 8, 8), Vector3(2.5, 0, 4.2), Vector3(-3.4, 0, 3.8)])
	await _route([Vector3(-9, 0, 0), Vector3(-13.5, 0, -5.6)])
	await _recall_all_from(STONE)
	await _walk_to(Vector3(-15.5, 0, -5.45), 0.3)
	await _hop_block(STONE, LEFT)
	assert_eq(_block(STONE).cell(), Vector3i(-17, 1, -7), "the stone sits on the sill")
	await _route([Vector3(-16.4, 1, -5.45)])
	assert_true(await _wait_door("west_door", false))
	await _over_the_crack()
	assert_true(await _wait_door("west_door", true), "the door shut behind us")
	await _route([Vector3(-26, 4, -7), Vector3(-26, 12, -25.5), Vector3(-15, 16, -25.5)])
	await _route([Vector3(-15, 16, -18), Vector3(-19.5, 16, -10), Vector3(-19.5, 0, -2.5)])
	await _route([Vector3(-13.5, 0, -3.5), Vector3(-14.4, 0, -6.5)])
	await _push_block(STONE, LEFT)
	await wait_physics_frames(180)
	assert_eq(_block(STONE).cell(), Vector3i(16, 8, -13), "the stone is home again")
	assert_true(w.ledger.tokens_on(_block(STONE).entity_id).is_empty())
	assert_true(_me().can(LEFT) and _me().can(JUMP), "and nothing is lost")


## 石をせり上がる壁の上に置き、低い道を開けたまま、戸が沈んでいるうちに走り込む。
func test_hold_the_wall_down_and_run() -> void:
	await _fetch_the_stone()
	await _move_to(LEFT, Vector3(0, -0.5, 1.5), func(at: Vector3i) -> bool: return at.x == -6)
	await _back_to_the_bell()
	await _route([Vector3(8, 8, 8), Vector3(2.5, 0, 4.2), Vector3(-3.4, 0, 3.8)])
	await _route([Vector3(-9, 0, 0), Vector3(-13.5, 0, -6.6), Vector3(-16.4, 1, -6.6)])
	assert_false(_door_closed("west_wall"), "the stone kept the wall down")
	await _up_the_north_west_and_over_to_the_flag()


## 石を置かずに走っても、西の谷の口が閉じて間に合わない。旗へは石の二段跳びでも届かない。
func test_no_way_without_holding_a_rock() -> void:
	await _enter(ID)
	await _route([Vector3(2.0, 0, 18.5), Vector3(5.0, 0, 18.5), Vector3(20.5, 8, 18.5)])
	await _route([Vector3(22.8, 8, 18), Vector3(22.8, 8, 15)])
	await _ring_time_bell()
	await _route([Vector3(8, 8, 8), Vector3(2.5, 0, 4.2), Vector3(-3.4, 0, 3.8)])
	assert_false(await _try_walk_to(Vector3(-9, 0, 0), 0.4, 300), "the wall shuts the west gorge")
	_block(STONE).teleport(Vector3(-18.5, 16.5, -5.5), 0.0)
	_me().global_position = Vector3(-18.5, 16.1, -7.5)
	await wait_physics_frames(10)
	assert_false(await _ride_leap(STONE, Vector3(-18.5, 16, 6.0)), "over the west gorge")
