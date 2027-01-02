extends "res://tests/integration/maze_side_play.gd"
## 大からくり（ソロ）の立体迷路。1 台の発射台で 2 つの鐘を撃ち分け、3 つの条件をそろえる。

const TOWER := Vector3(13.5, 0, 15.5)


func _down_the_tower() -> void:
	await _walk_to(Vector3(10.3, 25, 15.0), 0.4)
	for h in range(24, 8, -1):
		await _walk_to(_stair(h), 0.5)
	await _route([Vector3(10.6, 8, 15.5), Vector3(5.5, 8, 15.5), Vector3(0.5, 8, 6.5)])


func _stair(h: int) -> Vector3:
	var angle := deg_to_rad(228 + 41.5 * (h - 9))
	return TOWER + Vector3(cos(angle) * 3.3, h, sin(angle) * 3.3)


func _up_the_tower() -> void:
	await _route([Vector3(5.5, 8, 15.5), Vector3(10.6, 8, 15.5)])
	for h in range(9, 25):
		await _walk_to(_stair(h), 0.5)
	await _route([Vector3(10.3, 25, 15.0), Vector3(11.4, 25, 13.0)])
	await _to_the_axle()


func _to_the_axle() -> void:
	await _route([Vector3(13.5, 25, 11.6), Vector3(13.0, 25, 4.0), Vector3(13.0, 25, 1.0)])


func _start_at_the_tower() -> void:
	await _walk_to(Vector3(9.0, 25, 15.5), 0.3)


## 西の小部屋でレバーを入れ、「重い」を拾う。
func _west_room() -> void:
	await _route(
		[
			Vector3(0.5, 8, 1.7),
			Vector3(-4.5, 10, 1.7),
			Vector3(-7.5, 10, 1.6),
			Vector3(-9.5, 11, 1.6)
		]
	)
	await _walk_to(Vector3(-14.5, 14, -0.7), 0.2)
	w.interact(null)
	await wait_physics_frames(10)
	assert_true(MechanismSet.of(w).levers[0].on, "the lever is in")
	await _pick(Vector3(-14.5, 14, 2.5), HEAVY)


func _free_the_launcher() -> void:
	await _walk_to(Vector3(15.0, 25, 0.0), 0.3)
	await _recall_all_from("launcher")


## 発射台を溝の終わりまで西へ。
func _slide_the_launcher() -> void:
	for i in 5:
		await _walk_to(_block("launcher").global_position + Vector3(-1.2, -0.5, 1.8), 0.4)
		await _push_block("launcher", LEFT)
	assert_true(await _until_cell("launcher", Vector3i(11, 25, -1)))


## ワープの石へ踏みこみ、移ったらすぐ止まる。
func _onto_the_stone(stone: Vector3) -> void:
	for i in 120:
		if absf(_me().global_position.y - stone.y) > 3.0:
			break
		_me().move_intent = _steer(stone)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	await wait_physics_frames(20)


func _through_the_axle_stone() -> void:
	await _walk_to(Vector3(12.9, 25, 1.4), 0.3)
	await _onto_the_stone(Vector3(11.5, 25, 2.5))
	assert_almost(_me().global_position.y, 14.0, 0.6, "in the east room")


## 箱を板へ送って「重い」を渡し、動物に A とジャンプを持たせて石へ送る。
func _load_the_east_scale() -> void:
	await _walk_to(Vector3(12.5, 14, 2.9), 0.4)
	await _leave_with("weight", FORWARD, REPEAT)
	assert_true(await _until_cell("weight", Vector3i(12, 14, -3)))
	await _walk_to(Vector3(12.5, 14, -1.0), 0.4)
	await _recall_all_from("weight")
	await _lend(_block("weight"), _slot_of(HEAVY), TriggerMode.Kind.NONE)


func _back_to_the_axle() -> void:
	await _walk_to(Vector3(14.4, 14, 1.0), 0.4)
	await _onto_the_stone(Vector3(15.5, 14, 3.5))
	assert_almost(_me().global_position.y, 25.0, 0.6, "back on the axle")


func _send_the_elder() -> void:
	await _walk_to(Vector3(13.5, 14, 1.0), 0.5)
	await _give_creature("elder", [_slot_of(LEFT), _slot_of(JUMP)])
	assert_true(await _elder_leaves(), "the elder took the stone")


func _elder_leaves() -> bool:
	for i in 900:
		if _creature("elder").global_position.y > 24.0:
			return true
		await tree.physics_frame
	return false


func _home_and_flag() -> void:
	assert_true(await _wait_door("axle_gate", false), "all three hold the gate")
	await _walk_to(Vector3(12.4, 25, 0.5), 0.4)
	await _route([Vector3(9.5, 25, 0.8), Vector3(7.5, 25, 0.5), Vector3(7.5, 25, -4.0)])
	assert_true(await _wait_wish("elder"), "the elder is home")
	await _walk_to(Vector3(5.0, 25, -3.7), 0.5)
	await _recall_creature("elder")
	await _route([Vector3(7.5, 25, -4.0), Vector3(7.5, 25, 0.5), Vector3(-8.0, 25, 0.5)])
	await _walk_into_goal()
	assert_true(await _cleared())


## 解き方 1: 箱に A を持たせて戸の前で待たせ、手で打った鐘のあいだに戸口へ挟む。
func test_a_box_waits_at_the_west_gate() -> void:
	await _enter("o1_5")
	await _start_at_the_tower()
	await _down_the_tower()
	await _route([Vector3(0.5, 8, 1.7), Vector3(-3.6, 10, 2.4)])
	await _leave_with("cog", LEFT, REPEAT)
	assert_true(await _until_cell("cog", Vector3i(-7, 10, 0)))
	await _route([Vector3(0.5, 8, 1.7), Vector3(0.5, 8, 6.5)])
	await _up_the_tower()
	await _route([Vector3(14.5, 25, 0.0), Vector3(15.4, 25, -1.6), Vector3(15.6, 25, -3.9)])
	w.interact(w.bells_by_key["west_clock"])
	assert_true(await _until_cell("cog", Vector3i(-8, 10, 0), 400), "wedged from afar")
	await _route([Vector3(15.4, 25, -1.6), Vector3(14.5, 25, 0.0), Vector3(13.0, 25, 1.0)])
	await _route([Vector3(13.0, 25, 4.0), Vector3(13.5, 25, 11.6), Vector3(11.4, 25, 13.0)])
	await _down_the_tower()
	await _west_room()
	await _route([Vector3(-9.5, 11, 1.6), Vector3(-7.5, 10, 1.6)])
	await _recall_all_from("cog")
	await _route([Vector3(-4.5, 10, 1.7), Vector3(0.5, 8, 1.7), Vector3(0.5, 8, 6.5)])
	await _up_the_tower()
	await _free_the_launcher()
	await _slide_the_launcher()
	await _through_the_axle_stone()
	await _pick(Vector3(10.5, 14, 2.5), RuleAction.Kind.THROW)
	await _load_the_east_scale()
	await _send_the_elder()
	await _back_to_the_axle()
	await _walk_to(Vector3(12.6, 25, 0.8), 0.4)
	await _lend(_block("launcher"), _slot_of(RuleAction.Kind.THROW), REPEAT)
	await _home_and_flag()


## 解き方 2: 先に「投げる」を取り、発射台で西の鐘を鳴らし続けて戸を開けておく。あとで北の鐘へ動かす。
func test_one_launcher_plays_both_bells() -> void:
	await _enter("o1_5")
	await _start_at_the_tower()
	await _walk_to(Vector3(11.4, 25, 13.0), 0.4)
	await _to_the_axle()
	await _through_the_axle_stone()
	await _pick(Vector3(10.5, 14, 2.5), RuleAction.Kind.THROW)
	await _back_to_the_axle()
	await _free_the_launcher()
	await _lend(_block("launcher"), _slot_of(RuleAction.Kind.THROW), REPEAT)
	assert_true(await _wait_door("west_gate", false))
	await _route(
		[
			Vector3(13.0, 25, 1.0),
			Vector3(13.0, 25, 4.0),
			Vector3(13.5, 25, 11.6),
			Vector3(11.4, 25, 13.0)
		]
	)
	await _down_the_tower()
	assert_false(_door_closed("west_gate"), "it keeps ringing")
	await _west_room()
	await _walk_to(Vector3(-13.6, 14, 0.4), 0.3)
	await _onto_the_stone(Vector3(-12.5, 14, 2.5))
	await _walk_to(Vector3(4.0, 8, 12.5), 0.5)
	await _up_the_tower()
	await _slide_the_launcher()
	assert_true(await _wait_until_rung("far_chime"), "now it plays the other bell")
	await _through_the_axle_stone()
	await _load_the_east_scale()
	await _send_the_elder()
	await _back_to_the_axle()
	await _home_and_flag()


## 関所: 鐘を打ってから走っても西の戸に間に合わず、北の鐘は張り出しから手が届かない。
func test_no_hand_reaches_two_places() -> void:
	await _enter("o1_5")
	await _start_at_the_tower()
	await _walk_to(Vector3(11.4, 25, 13.0), 0.4)
	await _to_the_axle()
	await _route([Vector3(14.5, 25, 0.0), Vector3(15.4, 25, -1.6), Vector3(15.3, 25, -4.5)])
	assert_false(w.is_within_reach(w.bells_by_key["far_chime"]), "the far bell")
	w.interact(w.bells_by_key["west_clock"])
	await _try_walk_to(Vector3(15.4, 25, -1.6), 0.3, 60)
	await wait_physics_frames(120)
	assert_true(await _wait_door("west_gate", true, 120), "shut again before the stairs")
