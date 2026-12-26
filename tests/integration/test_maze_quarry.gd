extends "res://tests/integration/maze_play.gd"
## 採石場（ソロ）の立体迷路。広間の石を外から外す遠回りと、離れて動かす近道の両方を、操作だけで通す。


func _take_jump() -> void:
	await _route(
		[Vector3(0.5, 0, 6), Vector3(0.5, 0, -7), Vector3(2.5, 0, -14), Vector3(0.5, 0, -21)]
	)
	await _route([Vector3(0.5, 0, -31), Vector3(6.5, 0, -32.0)])
	await _recall_all_from("quarry_jump")
	await _route([Vector3(0.5, 0, -31), Vector3(0.5, 0, -19)])


func _west_stairs_up() -> void:
	await _route([Vector3(-17, 0, -12.5), Vector3(-19.5, 0, -12.5), Vector3(-19.5, 8, -28.5)])
	await _route([Vector3(-11.5, 8, -25)])


func _over_west_pillar() -> void:
	await _route([Vector3(-10.5, 8, -18), Vector3(-10.5, 8, -9), Vector3(-8.5, 8, -3)])


func _up_the_tower() -> void:
	await _route([Vector3(10.5, 8, -3), Vector3(11.5, 8, -9), Vector3(11.5, 8, -19)])
	await _lift_up("tower_lift", Vector3(10.5, 8, -25.5), Vector3(7.0, 10, -25.5))
	await _route([Vector3(1.5, 11, -25.5), Vector3(-0.7, 12, -25.5)])
	await _lift_up("flag_lift", Vector3(-1.5, 12, -25.5), Vector3(-4.5, 14, -25.5))
	await _walk_into_goal([Vector3(-4.5, 14, -22.5), Vector3(0.5, 14, -21.5)])
	assert_true(await _cleared())


func test_the_long_way_round_reuses_one_stone() -> void:
	await _enter(StageCatalog.QUARRY_ID)
	await _take_jump()
	await _shove("hall_stone", FORWARD, 7, Vector3(1.6, -0.5, 0))
	await _shove("hall_stone", RIGHT, 8, Vector3(-1.6, -0.5, 0))
	assert_true(await _wait_door("east_pillar", false))
	await _route([Vector3(7, 0, -13), Vector3(17.5, 0, -13), Vector3(20.5, 0, -14)])
	await _route([Vector3(20.5, 8, 3), Vector3(24.5, 8, 3)])
	await _jump_across(Vector3(24.5, 8, -5.2), Vector3(24.5, 8, -9.8))
	await _walk_to(Vector3(24.5, 9, -21.7))
	await _jump_across(Vector3(24.5, 9, -22.4), Vector3(24.5, 8, -27))
	await _route([Vector3(24.5, 8, -40.5), Vector3(9.5, 8, -40.5)])
	await _jump_across(Vector3(8.7, 8, -40.5), Vector3(4.5, 8, -40.5))
	await _walk_to(Vector3(-3.5, 8, -40.5))
	await _jump_across(Vector3(-4.4, 8, -40.5), Vector3(-8.5, 8, -40.5))
	await _route([Vector3(-23.5, 8, -40.5), Vector3(-23.5, 8, -14.5), Vector3(-19, 0, -12.5)])
	await _west_stairs_up()
	await _over_west_pillar()
	await _shove("terrace_stone", LEFT, 3, Vector3(0, 0.5, -1.0))
	await _shove("terrace_stone", BACK, 3, Vector3(1.0, 0.5, 0))
	assert_true(await _wait_door("low_gate", false))
	await _route([Vector3(9.5, 8, -7.5), Vector3(5.5, 0, -7.5), Vector3(5.8, 0, -17.5)])
	await _push_block("hall_stone", LEFT)
	assert_true(await _wait_door("east_pillar", true))
	await _route([Vector3(5, 0, -8), Vector3(-6, 0, -7.5), Vector3(-17.5, 0, -7.5)])
	await _west_stairs_up()
	await _over_west_pillar()
	await _up_the_tower()


func test_a_stone_told_to_leave_later_raises_the_pillar() -> void:
	await _enter(StageCatalog.QUARRY_ID)
	await _take_jump()
	await _shove("hall_stone", FORWARD, 7, Vector3(1.6, -0.5, 0))
	await _shove("hall_stone", LEFT, 8, Vector3(1.6, -0.5, 0))
	assert_true(await _wait_door("west_pillar", false))
	await _walk_to(Vector3(-5.8, 0, -17.5))
	_lend(_block("hall_stone"), _slot_of(RIGHT), SHOT)
	await _route([Vector3(-7, 0, -13), Vector3(-17.5, 0, -13)])
	await _west_stairs_up()
	await _fire(RIGHT)
	assert_true(await _wait_door("west_pillar", true))
	await _over_west_pillar()
	await _up_the_tower()


## 関所: 石に乗って跳ねても、テラスと山の上には届かない。
func test_stones_cannot_hop_the_walls() -> void:
	await _enter(StageCatalog.QUARRY_ID)
	await _take_jump()
	await _shove("hall_stone", RIGHT, 7, Vector3(-1.6, -0.5, 0))
	assert_lt(await _ride_height("hall_stone"), 7.9, "hall to terrace")
	# 出発の置き直し（テラスから先だけを測る）
	_me().global_position = Vector3(-1.5, 9.2, 1.0)
	await wait_physics_frames(10)
	assert_lt(await _ride_height("terrace_stone"), 11.5, "terrace to the mountain top")
