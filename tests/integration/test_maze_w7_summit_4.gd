extends "res://tests/integration/volcano_play.gd"
## 流れの上の鐘（ソロ）の立体迷路。石だけを溶岩へ送って自分は泳ぐ道と、石に乗って溶岩の橋を渡る道。

const ID := "w7_summit_4"


## 南の丘へ登って風船を取り、石に貸して溶岩の岸まで寄せる。
func _load_the_stone() -> void:
	await _route([Vector3(-15.0, 0, 21.8), Vector3(-15.0, 0, 19.5), Vector3(1.5, 8, 19.5)])
	await _take(Vector3(3.5, 8, 17.5), FLOAT)
	await _walk_to(Vector3(4.5, 8, 17.2))
	await _lend(_block("flow_stone"), _slot_of(FLOAT), NONE)
	for i in 2:
		await _push_block("flow_stone", RIGHT)


## 扉から塔の中の段を上がり、北の丘を通って頂の旗へ。
func _up_to_the_flag() -> void:
	await _route([Vector3(14.5, 0, -6.8), Vector3(5.5, 0, -6.8), Vector3(-0.5, 0, -9.5)])
	assert_true(await _wait_door("summit_gate", false), "the stone holds the gate open")
	await _route([Vector3(-0.5, 1, -16.8), Vector3(-11.5, 6, -16.5), Vector3(-12.5, 6, -17.0)])
	await _route([Vector3(-12.5, 6, -19.5), Vector3(0.5, 8, -19.5), Vector3(3.5, 8, -19.5)])
	await _walk_to(Vector3(3.0, 12, -11.5))
	await _walk_into_goal([Vector3(-4.0, 12, -12.5)])
	assert_true(await _cleared())


func test_send_the_stone_on_the_lava_and_swim_the_river() -> void:
	await _enter(ID)
	await _load_the_stone()
	await _push_block("flow_stone", RIGHT)
	await _route([Vector3(1.0, 8, 19.0), Vector3(-15.0, 0, 19.5), Vector3(-15.0, 0, 16.5)])
	await _route([Vector3(-3.5, 0, 12.5), Vector3(3.8, 2, 12.0), Vector3(8.5, 2, 11.5)])
	await _take(Vector3(10.5, 2, 6.5), SWIM)
	await _swim(Vector3(17.8, 0, -0.5), 900)
	await _ring("river_bell")
	await _jump_across(Vector3(18.5, 0, -1.7), Vector3(18.5, 0, -5.8))
	assert_true(await _drifts_to("flow_stone", 8.5, -17.5, 3000), "the lava carried the stone")
	await _up_to_the_flag()


func test_ride_the_stone_over_the_river() -> void:
	await _enter(ID)
	await _load_the_stone()
	await _climb_on("flow_stone")
	await _push_block("flow_stone", RIGHT)
	await _over_the_arch(13.0, 10.6)
	await _over_the_arch(-7.0, -9.4)
	assert_true(await _drifts_to("flow_stone", 8.5, -17.5, 1500), "aground")
	await _walk_to(Vector3(6.5, 8, -17.5))
	await _recall_all_from("flow_stone")
	assert_true(_plate_pressed("flow_plate"), "the bare stone still weighs on the plate")
	await _route([Vector3(6.5, 8, -19.5), Vector3(14.5, 8, -19.5), Vector3(14.5, 8, -12.6)])
	assert_true(
		await _glide_across(Vector3(15.2, 8, -11.4), Vector3(18.5, 0, -1.3)), "down to the bell"
	)
	await _ring("river_bell")
	await _jump_across(Vector3(18.5, 0, -1.7), Vector3(18.5, 0, -5.8))
	await _up_to_the_flag()


## 流される石の上で待ち、アーチの前で上へ跳び移り、反対側へ出てきた石に降りる。
func _over_the_arch(near: float, far: float) -> void:
	var stone := _block("flow_stone")
	for i in 3000:
		if stone.global_position.z < near + 0.6:
			break
		await tree.physics_frame
	await _walk_to(Vector3(7.5, 8, near + 1.5), 0.3, 200)
	await _walk_to(Vector3(7.5, 10, near - 1.0), 0.35, 300)
	await _walk_to(Vector3(7.5, 9, far - 0.1), 0.3, 200)
	for i in 1200:
		if stone.global_position.z < far - 0.9:
			break
		await tree.physics_frame
	await _walk_to(Vector3(8.5, 8, stone.global_position.z), 0.35, 200)
	print("    past the arch at %s on %s" % [_me().global_position, stone.global_position])


## 関所: 足ひれが無いと谷で沈み、溶岩では足ひれも風船も役に立たない。石を送らないと塔の扉は開かない。
func test_the_gate_and_both_streams_hold() -> void:
	await _enter(ID)
	await _route(
		[
			Vector3(-15.5, 0, 21.8),
			Vector3(-15.0, 0, 16.8),
			Vector3(-0.5, 0, 12.5),
			Vector3(3.8, 2, 12.0),
			Vector3(8.5, 2, 11.5)
		]
	)
	await _take(Vector3(10.5, 2, 6.5), SWIM)
	await _swim(Vector3(17.8, 0, -0.5), 900)
	await _ring("river_bell")
	await _jump_across(Vector3(18.5, 0, -1.7), Vector3(18.5, 0, -5.8))
	await _route([Vector3(14.5, 0, -6.8), Vector3(5.5, 0, -6.8), Vector3(-0.5, 0, -9.5)])
	assert_true(_door_closed("summit_gate"), "nobody holds the plate")
	assert_false(await _try_walk_to(Vector3(-0.5, 0, -14.0), 0.4, 200), "shut")


## 関所: 風船があっても、橋の崩れた縁は滑空で越えられず、足ひれなしで谷に入れば沈む。
func test_the_broken_rim_and_the_river_stop_me() -> void:
	await _enter(ID)
	await _route([Vector3(-15.0, 0, 21.8), Vector3(-15.0, 0, 19.5), Vector3(1.5, 8, 19.5)])
	await _take(Vector3(3.5, 8, 17.5), FLOAT)
	await _route([Vector3(7.5, 8, 15.0), Vector3(7.5, 10, 12.0), Vector3(7.5, 8, 7.5)])
	assert_false(
		await _glide_across(Vector3(7.5, 8, 5.4), Vector3(7.5, 8, -3.0)), "the rim is broken"
	)
