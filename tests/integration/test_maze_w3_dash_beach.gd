extends "res://tests/integration/sky_play.gd"
## ダッシュの浜（ソロ）の立体迷路。石を飛ばして切り株の戸を開ける道と、石で跳んでから空を渡る道。

const ID := World3Stages.DASH_BEACH_ID


## うさぎに A を渡して砂丘へ上げ、ジャンプを借りて、ダッシュを拾う。
func _borrow_and_pick() -> void:
	await _enter(ID)
	await _walk_to(Vector3(-0.2, 0, 19.5), 0.4)
	await _give_creature("bunny", [_slot_of(LEFT)])
	assert_true(await _wait_wish("bunny"), "the bunny is on its dune")
	await _walk_to(Vector3(-3.0, 0, 20.3), 0.3)
	await _recall_creature("bunny")
	assert_true(w.ledger.player_can(JUMP, _me().player_id), "borrowed the jump")
	await _pick(Vector3(0.5, 0, 9.5), DASH)
	await _route([Vector3(5.0, 0, 9.5), Vector3(10.5, 0, 7.5), Vector3(15.5, 0, 8.0)])


func _up_the_ring() -> void:
	assert_true(await _wait_door("root_door", false), "the root door is open")
	await _walk_to(Vector3(16.5, 0, 3.6))
	await _jump_across(Vector3(16.5, 0, 3.4), Vector3(16.5, 0, 0.5))
	await _walk_to(Vector3(15.5, 0, -5.0))
	for i in 9:
		var a := -0.33 - 0.15 * i
		var y := clampi(int((-0.28 - a) / 0.15) + 1, 1, 8)
		await _walk_to(Vector3(cos(a) * 18.2, y, sin(a) * 18.2), 0.6, 300)
	await _route([Vector3(0.0, 8, -18.0), Vector3(0.0, 8, -13.5)])


## 溝の手前の石にダッシュを貸して、溝の向こうの板へ飛ばす。
func _dash_a_stone_over() -> void:
	await _shove("root_a", RIGHT, 1, Vector3(0, -0.5, 1.6))
	await _shove("root_a", FORWARD, 2, Vector3(0, -0.5, 1.6))
	assert_eq(_block("root_a").cell(), Vector3i(15, 0, 3), "in front of the ditch")
	await _push_block("root_a", DASH)
	await wait_physics_frames(40)
	assert_true(_plate_pressed("root_plate"), "it flew onto the plate")


func test_a_flying_stone_opens_the_stump() -> void:
	await _borrow_and_pick()
	await _dash_a_stone_over()
	await _up_the_ring()
	await _fly(Vector3(-4.6, 8, -11.6), Vector3(-10.6, 8, -8.6))
	await _walk_to(Vector3(-13.0, 8, -3.2))
	await _jump_across(Vector3(-13.0, 8, -1.3), Vector3(-13.0, 8, 2.0))
	await _shove("shelf_stone", FORWARD, 3, Vector3(0, -0.5, 1.6))
	await _push_block("shelf_stone", DASH)
	await wait_physics_frames(40)
	assert_true(_plate_pressed("stump_plate"), "the second stone flew too")
	await _jump_across(Vector3(-12.4, 8, 1.3), Vector3(-12.4, 8, -2.0))
	await _fly(Vector3(-12.3, 8, -2.6), Vector3(-7.0, 8, 0.5))
	await _walk_to(Vector3(-4.0, 8, 0.5))
	await _climb_helix(Vector3(0.5, 0, 0.5), 3.4, PI, 8, 14)
	await _walk_into_goal()
	assert_true(await _cleared())


func test_vault_and_dash_from_the_east_shelf() -> void:
	await _borrow_and_pick()
	# 1 つ目の石で溝を埋め、その上を 2 つ目が通る
	await _shove("root_a", FORWARD, 3, Vector3(0, -0.5, 1.6))
	assert_eq(_block("root_a").cell(), Vector3i(14, -1, 2), "the ditch is filled")
	await _shove("root_b", LEFT, 2, Vector3(0, -0.5, 1.6))
	await _shove("root_b", FORWARD, 6, Vector3(0, -0.5, 1.6))
	await _shove("root_b", RIGHT, 1, Vector3(0, -0.5, 1.6))
	assert_true(_plate_pressed("root_plate"), "pushed over the filled ditch")
	await _up_the_ring()
	await _fly(Vector3(5.4, 8, -11.6), Vector3(11.0, 8, -8.4))
	await _shove("east_stone", LEFT, 2, Vector3(0, -0.5, 1.6))
	assert_true(await _vault_dash("east_stone", Vector3(4.5, 14, 1.5)), "over to the stump")
	await _walk_into_goal()
	assert_true(await _cleared())


## 関所: ダッシュの無い跳び移りでは、切り株の上に届かない。
func test_gate_the_vault_alone_is_too_short() -> void:
	await _borrow_and_pick()
	await _dash_a_stone_over()
	await _up_the_ring()
	await _fly(Vector3(5.4, 8, -11.6), Vector3(11.0, 8, -8.4))
	await _shove("east_stone", LEFT, 2, Vector3(0, -0.5, 1.6))
	assert_false(await _vault_reaches("east_stone", Vector3(4.5, 14, 1.5), 3.5), "too short")


## 関所: 洞の石を湖へ出して跳んでも、棚には上がれない。
func test_gate_no_shelf_from_the_lake_floor() -> void:
	await _borrow_and_pick()
	await _shove("root_a", BACK, 1, Vector3(1.6, -0.5, 0))
	await _shove("root_a", LEFT, 5, Vector3(0, -0.5, 1.6))
	assert_eq(_block("root_a").cell().y, 0, "out on the lake floor")
	assert_lt(await _ride_height("root_a"), 7.5, "the shelf is at 8")


## 案内: 棚の縁では、ダッシュを持っているときに「跳んでからダッシュ」が出る。
func test_the_shelf_teaches_jump_then_dash() -> void:
	await _borrow_and_pick()
	await _dash_a_stone_over()
	await _up_the_ring()
	await _attach_hud()
	await _walk_to(Vector3(-3.5, 8, -12.4), 0.4)
	assert_true(_shown().has("跳んでからダッシュ"), str(_shown()))
