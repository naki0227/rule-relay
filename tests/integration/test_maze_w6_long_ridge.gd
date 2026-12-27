extends "res://tests/integration/volcano_play.gd"
## 長い尾根（ソロ）の立体迷路。風船を石に貸して溶岩の川を下る道と、自分に使って頂から滑空する道を、操作だけで通す。


## はじめの溜まりを、浮かべた石で渡る。
func _over_the_pond() -> void:
	await _take(Vector3(0.5, 0, 27.5), FLOAT)
	await _walk_to(Vector3(-0.5, 0, 26.6))
	await _lend(_block("pond_stone"), _slot_of(FLOAT), NONE)
	for i in 2:
		await _push_block("pond_stone", FORWARD)
	assert_true(await _until_cell("pond_stone", Vector3i(-1, -1, 23), 200), "afloat on the lava")
	await _climb_on("pond_stone")
	for z: int in [22, 21, 20, 19]:
		await _push_block("pond_stone", FORWARD)
		assert_true(await _until_cell("pond_stone", Vector3i(-1, -1, z), 200), "drifted to %d" % z)
	await _walk_to(Vector3(-0.5, 0, 17.5))
	await _recall_all_from("pond_stone")
	await _walk_to(Vector3(-0.5, 0, 14.0))


## 岸の石のおもりを外して風船に替え、川へ押し出して乗る。
func _launch() -> void:
	await _route([Vector3(-0.5, 0, 4.0), Vector3(0.5, 0, 0.5), Vector3(4.6, 0, 0.5)])
	await _recall_all_from("river_stone")
	await _lend(_block("river_stone"), _slot_of(FLOAT), NONE)
	await _push_block("river_stone", RIGHT)
	await _walk_to(Vector3(6.3, 0, 0.5))
	await _push_block("river_stone", RIGHT)
	await _climb_on("river_stone")
	for i in 3:
		await _push_block("river_stone", RIGHT)


func test_ride_the_stone_down_the_lava() -> void:
	await _enter(World6Stages.RIDGE_ID)
	await _over_the_pond()
	await _launch()
	assert_true(await _drifts_to("river_stone", 11.5, -18.5), "stopped at the second rock")
	await _route([Vector3(12.7, 1, -18.5), Vector3(13.6, 1, -16.5)])
	await _ring("ridge_bell")
	await _walk_to(Vector3(12.7, 1, -18.5))
	await _climb_on("river_stone")
	for i in 2:
		await _push_block("river_stone", LEFT)
	assert_true(await _drifts_to("river_stone", 9.5, -26.5), "ran aground at the end of the river")
	print("    aground: %s" % _block("river_stone").cell())
	await _climb_on("river_stone")
	for i in 3:
		await _push_block("river_stone", FORWARD)
	await _recall_all_from("river_stone")
	await _leap_from("river_stone", Vector3(9.5, 5, -30.6))
	await _walk_into_goal([])
	assert_true(await _cleared())


func test_glide_from_the_bridge_and_from_the_peak() -> void:
	await _enter(World6Stages.RIDGE_ID)
	await _over_the_pond()
	await _climb_the_back()
	await _route([Vector3(8.0, 8, -3.5), Vector3(15.5, 8, -3.5)])
	assert_true(
		await _glide_across(Vector3(16.0, 8, -6.4), Vector3(17.5, 4, -13.0)), "to the bell rock"
	)
	await _walk_to(Vector3(14.5, 1, -15.8))
	await _ring("ridge_bell")
	await _route(
		[
			Vector3(13.6, 1, -14.5),
			Vector3(14.0, 1, -11.5),
			Vector3(15.5, 2, -11.5),
			Vector3(16.5, 3, -10.5)
		]
	)
	await _walk_to(Vector3(17.0, 4, -14.0))
	assert_true(
		await _glide_across(Vector3(16.4, 4, -17.6), Vector3(15.0, 0, -28.5)), "to the isle"
	)
	await _jump_across(Vector3(11.3, 0, -28.5), Vector3(6.8, 0, -28.5))
	await _route([Vector3(3.5, 0, -29.0), Vector3(-7.0, 3, -29.0), Vector3(-10.5, 0, -24.0)])
	await _climb_from_the_foot()
	await _shove("back_stone", FORWARD, 2, Vector3(0, -0.5, 1.6))
	await _leap_from("back_stone", Vector3(0.5, 15, -13.0))
	await _walk_to(Vector3(6.3, 14, -13.5))
	assert_true(
		await _glide_across(Vector3(6.5, 14, -23.4), Vector3(10.5, 4, -32.5)), "to the flag"
	)
	assert_true(await _cleared())


## 南の口 → 西の抜け道 → 西のふもと → 回廊 → 尾根の背。
func _climb_the_back() -> void:
	await _route([Vector3(-0.5, 0, 4.0), Vector3(-1.0, 0, 0.5), Vector3(-11.5, 0, -0.5)])
	await _climb_from_the_foot()


func _climb_from_the_foot() -> void:
	await _route([Vector3(-11.5, 5, -14.5), Vector3(5.5, 5, -14.5), Vector3(5.5, 8, -6.0)])


## 関所: 風船が無ければ溜まりを渡れず、石なしでは頂に登れず、背から旗へは滑空でも届かない。
func test_the_peak_needs_the_stone() -> void:
	await _enter(World6Stages.RIDGE_ID)
	await _over_the_pond()
	await _climb_the_back()
	await _route([Vector3(8.0, 8, -3.5), Vector3(15.5, 8, -3.5)])
	assert_false(
		await _glide_across(Vector3(16.0, 8, -6.4), Vector3(12.5, 5, -30.5)), "the flag is too far"
	)


## 関所: おもりが付いたままの石は、風船を足しても溶岩に沈む。
func test_the_weight_sinks_the_raft() -> void:
	await _enter(World6Stages.RIDGE_ID)
	await _over_the_pond()
	await _route([Vector3(-0.5, 0, 4.0), Vector3(0.5, 0, 0.5), Vector3(4.6, 0, 0.5)])
	await _lend(_block("river_stone"), _slot_of(FLOAT), NONE)
	await _push_block("river_stone", RIGHT)
	await _walk_to(Vector3(6.3, 0, 0.5))
	await _push_block("river_stone", RIGHT)
	await wait_physics_frames(200)
	assert_false(_block("river_stone").afloat, "sank with the weight on")
	assert_eq(_block("river_stone").cell(), Vector3i(6, 0, 0), "back on the bank")
