extends "res://tests/integration/maze_glide_play.gd"
## 落ちる島々（ソロ）の立体迷路。砂の底まで落ち、重いを取り返して登り、最後は軽くなって飛ぶ。


## 首から砂の山へ落ち、箱を板まで走らせて重くし、開いた扉を出てから窓ごしに取り返す。
func _out_of_the_bell() -> void:
	await _enter("o2_3")
	await _route([Vector3(11.0, 24, 5.0), Vector3(9.0, 20, 3.5), Vector3(5.5, 16, 1.5)])
	await _drop(Vector3(2.5, -5, 1.0))
	await _pick_to_bag(Vector3(0.5, -4, 0.5), HEAVY)
	await _walk_to(Vector3(-7.0, -8, -1.5), 0.6)
	await _pick(Vector3(-7.5, -8, -4.5), RIGHT)
	await _walk_to(Vector3(-7.0, -8, 3.5), 0.6)
	_lend(_block("sand_box"), _slot_of(RIGHT), REPEAT)
	assert_true(await _until_cell("sand_box", Vector3i(10, -8, 6)), "ran onto the plate")
	assert_false(await _wait_door("bell_gate", false, 60), "too light alone")
	await _route([Vector3(-6.0, -8, -4.0), Vector3(1.0, -8, -7.5), Vector3(8.5, -8, -2.0)])
	await _walk_to(Vector3(9.2, -8, 4.0), 0.5)
	_unbag(HEAVY)
	_lend(_block("sand_box"), _slot_of(HEAVY), TriggerMode.Kind.NONE)
	assert_true(await _wait_door("bell_gate", false), "the heavy box holds the gate")
	await _route([Vector3(9.0, -8, 0.5), Vector3(15.5, -8, 0.5), Vector3(15.5, -8, 6.5)])
	await _walk_to(Vector3(13.6, -8, 6.5), 0.4)
	await _recall_all_from("sand_box")
	assert_true(await _wait_door("bell_gate", true), "shut behind")


## つづら折りの段でふちへ戻る。
func _climb_the_stairs() -> void:
	await _walk_to(Vector3(17.0, -8, 7.5), 0.5)
	for flight in 4:
		var base := -8.0 + flight * 8
		if flight % 2 == 0:
			await _route([Vector3(17.0, base + 8, -3.0), Vector3(20.0, base + 8, -3.5)])
		else:
			await _route([Vector3(20.0, base + 8, 7.0), Vector3(17.0, base + 8, 7.5)])


## 内の棚の子ぎつねを、D とジャンプで帰す。
func _send_the_kit_home() -> void:
	_unbag(RIGHT)
	await _route([Vector3(11.0, 24, 5.0), Vector3(8.8, 20, 2.5), Vector3(5.0, 20, 7.8)])
	await _walk_to(Vector3(-1.5, 20, 8.5), 0.4)
	await _give_creature("kit", [_slot_of(RIGHT), _slot_of(JUMP)])
	assert_true(await _wait_wish("kit"), "the kit is home")
	await _walk_to(Vector3(2.5, 20, 8.4), 0.5)
	await _recall_creature("kit")


func _fly_to_the_star() -> void:
	_bag(HEAVY)
	_unbag(FLOAT)
	await _lands(Vector3(-19.5, 24, 0.5), Vector3(-43.5, 20, 0.5), 5.0)
	await _walk_into_goal()
	assert_true(await _cleared())


## 解き方 1: 重くなって、風の吹くふちを西まで歩く。
func test_walking_the_windy_rim() -> void:
	await _out_of_the_bell()
	await _climb_the_stairs()
	await _send_the_kit_home()
	await _route(
		[
			Vector3(5.0, 20, 7.8),
			Vector3(8.5, 20, 0.5),
			Vector3(5.5, 20, -7.0),
			Vector3(-2.8, 20, -7.4)
		]
	)
	_bag(FLOAT)
	_unbag(HEAVY)
	await _route([Vector3(-2.3, 20, -8.4), Vector3(1.4, 23, -9.0), Vector3(1.4, 24, -12.0)])
	await _route([Vector3(-6.0, 24, -10.8), Vector3(-10.5, 24, -5.5), Vector3(-15.8, 24, 0.5)])
	await _fly_to_the_star()


## 解き方 2: 風の来ない内の棚を西へ回り、床にはまった石に持ち上げてもらってふちへ上がる。
func test_the_calm_terrace_below_the_wind() -> void:
	await _out_of_the_bell()
	await _climb_the_stairs()
	await _send_the_kit_home()
	await _route([Vector3(-4.8, 20, 7.7), Vector3(-8.5, 20, 3.0)])
	_bag(FLOAT)
	_unbag(HEAVY)
	await _leap_from("calm_lift", Vector3(-12.5, 24, 0.5))
	await _walk_to(Vector3(-16.0, 24, 0.5), 0.5)
	await _fly_to_the_star()


## 関所: 重くないと、ふちの西へは歩けない。風船だけで飛び出しても押し戻される。
func test_the_rim_wind_needs_the_weight() -> void:
	await _enter("o2_3")
	await _route([Vector3(11.0, 24, 5.0), Vector3(12.3, 24, 0.5), Vector3(8.5, 24, -9.0)])
	assert_false(await _try_walk_to(Vector3(-6.0, 24, -11.0), 0.5, 400), "pushed back")
	assert_gt(_me().global_position.x, -3.0)


## 歩いて踏み出し、床に着くまで待つ（ジャンプは使わない）。
func _drop(toward: Vector3) -> void:
	for i in 400:
		_me().move_intent = _steer(toward) if i < 40 else Vector2.ZERO
		await tree.physics_frame
		if i > 60 and _me().is_on_floor():
			break
	await wait_physics_frames(10)
