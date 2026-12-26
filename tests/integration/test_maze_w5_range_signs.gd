extends "res://tests/integration/maze_play.gd"
## 三つの重さの板（5-2・ソロ）の立体迷路。札で石を待たせる道と、行き過ぎた石を押し戻す道を、操作だけで通す。

const LOW := "stone_low"
const MID_STONE := "stone_west"
const FAR := "stone_east"
const PODIUM := Vector3(4.5, 5, -1.5)
const WAIT_SPOT := Vector3(0.5, 5, -1.5)
const TOWER := Vector3(-19.5, 0, -14.5)
const HALL := Vector3(0.5, 0, -20.5)


func _up_to_the_far_stone() -> void:
	await _enter(World5Stages.RANGE_ID)
	await _route(
		[
			Vector3(10.0, 0, 23.0),
			Vector3(12.5, 0, 18.0),
			Vector3(12.5, 5, 6.0),
			Vector3(-3.0, 5, 5.5)
		]
	)
	await _middle_to_the_upper_garden()
	await _route(
		[
			Vector3(-13.0, 10, -11.3),
			Vector3(2.8, 10, -11.3),
			Vector3(5.5, 10, -12.6),
			Vector3(12.0, 10, -13.0)
		]
	)
	await _walk_to(Vector3(14.5, 10, -11.4))


func _middle_to_the_upper_garden() -> void:
	await _route([Vector3(-3.0, 5, -1.5), Vector3(-19.0, 5, -2.0), Vector3(-19.0, 5, -9.0)])
	await _walk_to(Vector3(-19.5, 5, -11.5))
	await _climb_spiral(TOWER, 3.0, 140, 50, Vector2i(6, 10))
	await _walk_to(Vector3(-14.0, 10, -14.5))


func _down_to_the_middle() -> void:
	await _route(
		[
			Vector3(12.0, 10, -13.0),
			Vector3(5.5, 10, -12.6),
			Vector3(2.8, 10, -11.3),
			Vector3(-13.0, 10, -11.3)
		]
	)
	await _route([Vector3(-14.0, 10, -14.5), Vector3(-16.4, 10, -15.5)])
	for step in 5:
		var turn := deg_to_rad(340.0 - step * 50.0)
		await _walk_to(TOWER + Vector3(cos(turn) * 3.0, 10 - step, sin(turn) * 3.0), 0.5)
	await _route([Vector3(-19.5, 5, -11.5), Vector3(-19.0, 5, -9.0), Vector3(-19.0, 5, -2.0)])
	await _route([Vector3(-3.0, 5, -1.5), WAIT_SPOT])


## 合図の床に乗り、key の石が x まで進んだら降りる。
func _ring_until(key: String, x: int) -> void:
	await _walk_to(PODIUM, 0.25)
	for i in 900:
		if _block(key).cell().x <= x:
			break
		await tree.physics_frame
	await _walk_to(WAIT_SPOT)
	await wait_physics_frames(60)


func _where() -> Array[int]:
	return [_block(LOW).cell().x, _block(MID_STONE).cell().x, _block(FAR).cell().x]


func _into_the_arcade() -> void:
	await _route([Vector3(0.0, 5, 1.0), Vector3(-1.5, 5, 6.0), Vector3(12.5, 5, 6.0)])
	await _route([Vector3(12.5, 0, 18.5), Vector3(9.5, 0, 23.5), Vector3(-7.0, 0, 23.0)])
	await _route([Vector3(-12.5, 0, 9.0), Vector3(-12.5, 0, -1.0), Vector3(-1.0, 0, -0.8)])


func _out_of_the_arcade() -> void:
	await _route([Vector3(8.0, 0, 4.5), Vector3(12.5, 0, 2.5), Vector3(15.5, 0, 2.5)])
	await _climb_spiral(Vector3(18.5, 0, 2.5), 3.0, 240, 60, Vector2i(1, 5))
	await _route([Vector3(15.5, 5, 6.0), Vector3(-1.5, 5, 6.0), Vector3(0.0, 5, 1.0), WAIT_SPOT])


func _through_the_gate() -> void:
	assert_true(await _wait_door("stair_gate", false), "three stones on three plates")
	await _middle_to_the_upper_garden()
	await _route([Vector3(-13.0, 10, -12.0), Vector3(0.5, 10, -11.8), Vector3(0.5, 10, -15.5)])
	await _climb_spiral(HALL, 4.9, 135, 45, Vector2i(11, 17))
	await _walk_into_goal()
	assert_true(await _cleared())


func test_let_one_stone_wait_at_a_time() -> void:
	await _up_to_the_far_stone()
	await _take_sign(FAR)
	await _down_to_the_middle()
	await _route([Vector3(1.0, 5, -2.5), Vector3(3.4, 5, -2.6)])
	await _lend(_block(MID_STONE), _ban_slot(LEFT), TriggerMode.Kind.NONE)
	await _ring_until(LOW, 8)
	assert_eq(_where(), [8, 4, 13], "the signed stone did not hear")
	await _route([Vector3(1.0, 5, -2.5), Vector3(3.4, 5, -2.6)])
	await _take_sign(MID_STONE)
	await _ring_until(LOW, 7)
	assert_eq(_where(), [7, 3, 12], "one free step for everyone")
	await _into_the_arcade()
	await _route([Vector3(2.0, 0, 0.0), Vector3(6.0, 0, 0.2)])
	await _lend(_block(LOW), _ban_slot(LEFT), TriggerMode.Kind.NONE)
	await _walk_to(Vector3(8.0, 0, 0.0))
	await _out_of_the_arcade()
	await _ring_until(MID_STONE, 1)
	assert_eq(_where(), [7, 1, 10])
	await _through_the_gate()


func test_push_the_early_ones_back() -> void:
	await _up_to_the_far_stone()
	await _take_sign(FAR)
	await _down_to_the_middle()
	await _ring_until(MID_STONE, 1)
	assert_eq(_where(), [6, 1, 11], "the low stone went one too far")
	await _walk_to(Vector3(1.5, 5, -3.6))
	await _push_block(MID_STONE, RIGHT)
	await _into_the_arcade()
	await _route([Vector3(2.0, 0, 0.0), Vector3(6.0, 0, 0.2)])
	await _push_block(LOW, RIGHT)
	await _walk_to(Vector3(7.0, 0, 0.2))
	await _push_block(LOW, RIGHT)
	await _out_of_the_arcade()
	await _ring_until(MID_STONE, 1)
	assert_eq(_where(), [7, 1, 10])
	await _through_the_gate()


## 関所: 上の庭の石に乗って跳ねても、あずまやの上には届かない。
func test_the_belvedere_is_out_of_the_stones_reach() -> void:
	await _up_to_the_far_stone()
	await _walk_to(Vector3(14.5, 11, -9.6), 0.25)
	assert_lt(await _ride_height(FAR), 17.2, "upper garden to the belvedere")


## 行き過ぎた石は水路に落ち、元の場所へ戻る。
func test_a_stone_that_goes_too_far_comes_home() -> void:
	await _enter(World5Stages.RANGE_ID)
	await _route(
		[
			Vector3(10.0, 0, 23.0),
			Vector3(12.5, 0, 18.0),
			Vector3(12.5, 5, 6.0),
			Vector3(-1.5, 5, 6.0)
		]
	)
	await _route([Vector3(0.0, 5, 1.0), PODIUM])
	var home := _block(MID_STONE).cell()
	var left_home := false
	for i in 1500:
		left_home = left_home or _block(MID_STONE).cell().y < 4
		if left_home and _block(MID_STONE).cell() == home:
			break
		await tree.physics_frame
	assert_true(left_home, "fell in the canal")
	assert_eq(_block(MID_STONE).cell(), home)
