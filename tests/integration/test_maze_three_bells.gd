extends "res://tests/integration/maze_play.gd"
## 三つの鐘の島（2-3・ソロ）の立体迷路。橋の重しを空けて使い回す道と、囲い庭の石で中央へ跳ぶ近道を通す。

const LANE := -18.5


## 石に乗って西の段々を上がり、石ごと中腹の広場へ。
func _ride_up_the_west() -> void:
	await _enter(StageCatalog.THREE_BELLS_ID)
	await _route([Vector3(-6, 0, 15), Vector3(-9.8, 0, 9.5)])
	await _shove("nut_step", LEFT, 7, Vector3(1.6, -0.5, 0))
	await _shove("nut_step", FORWARD, 2, Vector3(1.6, -0.5, 0))
	assert_eq(_block("nut_step").cell(), Vector3i(-19, 0, 7))
	w.press_action(JUMP)
	await _walk_to(Vector3(LANE, 1, 7.5), 0.2)
	for i in 4:
		await _hop_block("nut_step", FORWARD)
	assert_eq(_block("nut_step").cell(), Vector3i(-19, 8, 3))
	assert_gt(_me().global_position.y, 8.9, "rode up with the stone")


func _ring_west() -> void:
	await _route([Vector3(-16.5, 8, -5.5), Vector3(-19, 8, -8.0), Vector3(-20.8, 8, -8.2)])
	await _ring("west_bell")
	await _route([Vector3(-19, 8, -8.0), Vector3(-16.5, 8, -5.5)])


## 真ん中の岩から北の塔へ上がって鐘を鳴らし、真ん中へ戻る。
func _ring_north_and_return() -> void:
	await _climb_north()
	await _ring("north_bell")
	assert_true(await _wait_door("stair_gate", false))
	await _route([Vector3(3.8, 16, -37), Vector3(4.5, 16, -39.5), Vector3(9.5, 13, -39.5)])
	await _route([Vector3(9.5, 8, -26), Vector3(2.5, 8, -26), Vector3(2.5, 8, -14.5)])


func _climb_north() -> void:
	await _route([Vector3(3.6, 8, -11), Vector3(2.5, 8, -14.5), Vector3(2.5, 8, -26)])
	await _route([Vector3(9.5, 8, -26), Vector3(9.5, 13, -39.5), Vector3(4.5, 16, -39.5)])
	await _route([Vector3(3.8, 16, -36), Vector3(0.5, 16, -28)])


func _ring_east() -> void:
	await _route([Vector3(4.2, 8, -9.5), Vector3(15.5, 8, -9.5)])
	await _lift_up("east_lift", Vector3(17.5, 8, -11.5), Vector3(17.5, 10, -16.5))
	await _route([Vector3(22.5, 11, -17), Vector3(22.5, 16, -5.8)])
	await _ring("east_bell")
	assert_true(await _wait_door("plate_lid", false))


func _up_the_opened_stairs_to_the_flag() -> void:
	assert_true(await _wait_door("flag_span", true))
	await _route([Vector3(0.5, 0, 14.5), Vector3(0.5, 0, 11), Vector3(0.5, 8, -5.8)])
	await _route([Vector3(3.6, 8, -8)])
	await _climb_north()
	await _walk_into_goal([Vector3(-1.5, 16, -24.5), Vector3(-1.5, 16, -14)])
	assert_true(await _cleared())


## 石で橋を支えて渡り、北の鐘で階段を開けてから、石を取りに戻って囲い庭へ落とす。
func test_free_the_bridge_stone_and_use_it_again() -> void:
	await _ride_up_the_west()
	await _walk_to(Vector3(-17, 8, 1.5))
	await _shove("nut_step", FORWARD, 5, Vector3(1.6, -0.5, 0))
	assert_true(await _wait_door("west_bridge", true))
	await _ring_west()
	await _route([Vector3(-16.5, 8, -9.5), Vector3(-5, 8, -9.5), Vector3(-2.5, 8, -5.9)])
	await _route([Vector3(3.6, 8, -8)])
	await _ring_north_and_return()
	await _ring_east()
	# 東の塔から真ん中へ、開いた階段は使わず、まだ架かっている橋で西へ戻る
	await _route([Vector3(22.5, 11, -17), Vector3(17.5, 8, -11.5), Vector3(4.2, 8, -9.5)])
	await _route([Vector3(3.6, 8, -8), Vector3(-2.5, 8, -5.9), Vector3(-5, 8, -9.5)])
	await _route([Vector3(-16.5, 8, -9.5), Vector3(-17, 8, -1.0)])
	await _shove("nut_step", BACK, 1, Vector3(1.6, -0.5, 1.0))
	await _shove("nut_step", RIGHT, 3, Vector3(0, -0.5, 1.6))
	await _shove("nut_step", FORWARD, 11, Vector3(-1.4, -0.5, 0))
	await _drop_after_the_stone()
	await _route([Vector3(-9, 2, -18.5), Vector3(-4.6, 1, -18.5), Vector3(-5, 0, -14)])
	await _round_the_middle()
	await _up_the_opened_stairs_to_the_flag()


func _round_the_middle() -> void:
	await _route([Vector3(-5.1, 0, -12.2), Vector3(-7, 0, -10), Vector3(-7, 0, 13)])


## 石が縁を越えて庭へ落ちたら、自分も飛び降りて、奥の板まで押す。
func _drop_after_the_stone() -> void:
	var stone := _block("nut_step")
	while stone.cell().z > -13 and get_failures().is_empty():
		await _shove("nut_step", FORWARD, 1, Vector3(-1.4, -0.5, 0.3))
	await wait_physics_frames(60)
	assert_eq(stone.cell(), Vector3i(-16, 2, -13), "fell into the yard")
	await _walk_to(Vector3(-15.2, 2, -14.5), 0.4)
	var row := -23 if not _door_closed("plate_lid") else -22
	while stone.cell().z > row and get_failures().is_empty():
		await _shove("nut_step", FORWARD, 1, Vector3(1.4, -0.5, 0))
	if row == -23:
		await _push_block("nut_step", FORWARD)


## 橋を使わず、囲い庭に落とした石に乗って、庭から真ん中の岩へ跳ぶ。
func test_leap_from_the_yard_without_the_bridge() -> void:
	await _ride_up_the_west()
	await _shove("nut_step", FORWARD, 2, Vector3(1.6, -0.5, 0))
	await _ring_west()
	await _walk_to(Vector3(-16.5, 8, 0.5))
	await _shove("nut_step", RIGHT, 3, Vector3(0, -0.5, 1.6))
	await _shove("nut_step", FORWARD, 13, Vector3(-1.4, -0.5, 0))
	await _drop_after_the_stone()
	await _shove("nut_step", BACK, 6, Vector3(1.6, -0.5, 0))
	await _shove("nut_step", RIGHT, 7, Vector3(0, -0.5, -1.6))
	print("    stone ", _block("nut_step").cell())
	assert_true(await _ride_leap("nut_step", Vector3(-3.5, 8, -12.5)), "yard to the middle")
	await _route([Vector3(-3.6, 8, -8), Vector3(-1.5, 8, -6.2), Vector3(3.6, 8, -8)])
	await _ring_north_and_return()
	await _ring_east()
	await _route([Vector3(22.5, 11, -17), Vector3(17.5, 8, -11.5), Vector3(4.2, 8, -9.5)])
	await _route([Vector3(3.6, 8, -8), Vector3(0, 8, -6.2), Vector3(-3.6, 8, -8)])
	await _route([Vector3(-7, 0, -9.5), Vector3(-5.1, 0, -12.2), Vector3(-5, 0, -14)])
	await _route([Vector3(-4.6, 1, -18.5), Vector3(-9, 2, -18.5)])
	await _shove("nut_step", LEFT, 7, Vector3(0, -0.5, -1.6))
	await _shove("nut_step", FORWARD, 8, Vector3(1.4, -0.5, 0))
	assert_eq(_block("nut_step").cell(), Vector3i(-16, 2, -24))
	await _route([Vector3(-9, 2, -18.5), Vector3(-4.6, 1, -18.5), Vector3(-5, 0, -14)])
	await _round_the_middle()
	await _up_the_opened_stairs_to_the_flag()


## 旗へは、北の頂に石を運び上げて跳んでも届かない。中腹からも高さが足りない。
func test_the_flag_needs_its_bridge() -> void:
	await _enter(StageCatalog.THREE_BELLS_ID)
	for from: Vector3 in [Vector3(-1.5, 16.5, -24.5), Vector3(-1.5, 16.5, -26.5)]:
		_block("nut_step").teleport(from, 0.0)
		_me().global_position = from + Vector3(-1.8, -0.4, 0)
		await wait_physics_frames(10)
		assert_false(
			await _ride_leap("nut_step", Vector3(-1.5, 16, -13.5)), "north top to the flag"
		)
	for from: Vector3 in [Vector3(3.5, 8.5, -9.5), Vector3(8.5, 8.5, -9.5)]:
		_block("nut_step").teleport(from, 0.0)
		_me().global_position = from + Vector3(1.8, -0.4, 0)
		await wait_physics_frames(10)
		assert_false(await _ride_leap("nut_step", Vector3(1.5, 16, -10.5)), "middle to the flag")
