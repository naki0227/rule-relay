extends "res://tests/integration/maze_side_play.gd"
## 札の歯車（ソロ）の立体迷路。跳ね箱の拍子で、戸と橋が逆に入れかわる。


## 札を荷箱に預け、跳ね箱のジャンプを取って止める。
func _park_the_ban_and_stop_the_beat() -> void:
	await _walk_to(Vector3(6.5, 8, 19.3), 0.4)
	_hand_off_ban(JUMP, _block("crate"))
	await _to_the_hopper()
	await _recall_all_from("hopper")
	assert_true(await _until_cell("hopper", Vector3i(-7, 8, 19)))
	await wait_physics_frames(60)


func _to_the_hopper() -> void:
	await _route([Vector3(0.0, 8, 22.5), Vector3(-6.5, 8, 22.5)])


## 跳ね箱に単発のジャンプを預け、いまいる所から 1 回だけ跳ばす。
func _one_beat() -> void:
	await _lend(_block("hopper"), _slot_at_hand(JUMP), SHOT)
	await _far_beat()


func _far_beat() -> void:
	var was := _door_closed("far_bridge")
	w.press_action(JUMP)
	assert_true(await _wait_door("far_bridge", not was), "one landing, one change")
	await wait_physics_frames(50)


func _set_the_gate(open: bool) -> void:
	if _door_closed("yard_gate") == open:
		await _one_beat()
	assert_eq(_door_closed("yard_gate"), not open)


## 型の札を取って前へ送り、下の床で W を取り返して、札は箱へ返す。
func _send_the_mold() -> void:
	await _walk_to(Vector3(-5.5, 8, 9.2), 0.3)
	await _recall_all_from("mold")
	assert_true(w.ledger.player_prohibited(FORWARD, _me().player_id), "the ban came along")
	await _lend(_block("mold"), _slot_of(FORWARD), REPEAT)
	assert_true(await _until_cell("mold", Vector3i(-6, 2, -3)), "down the slot, onto the plate")
	await _route([Vector3(-3.2, 8, 9.0), Vector3(3.2, 8, 9.0), Vector3(4.6, 8, 2.5)])
	for i in 5:
		await _walk_to(Vector3(7.5 + i, 7 - i, 2.5), 0.4)
	await _route([Vector3(11.0, 2, 5.5), Vector3(3.5, 2, 5.5), Vector3(-3.6, 2, 2.5)])
	await _walk_to(Vector3(-3.6, 2, -1.4), 0.4)
	await _recall_all_from("mold")
	_hand_off_ban(FORWARD, _block("mold"))
	assert_false(_door_closed("house_gate"), "the plate stays down")


func _up_to_the_gallery() -> void:
	await _route([Vector3(-3.6, 2, 2.5), Vector3(3.5, 2, 5.5), Vector3(11.0, 2, 5.0)])
	for i in 6:
		await _walk_to(Vector3(11.5 - i, 3 + i, 2.5), 0.4)
	await _route([Vector3(4.6, 8, 2.5), Vector3(4.6, 8, 8.4), Vector3(10.5, 8, 8.9)])
	for i in 5:
		await _walk_to(Vector3(11.0 - i * 2, 9 + i, 11.0), 0.5)
	await _route([Vector3(-9.8, 13, 11.0), Vector3(-9.8, 13, -1.8), Vector3(0.5, 13, -1.8)])


func _across_and_home() -> void:
	await _route([Vector3(0.5, 13, -4.6), Vector3(0.5, 13, -14.5)])
	await _give_creature("bunny", [_slot_of(RIGHT), _slot_at_hand(JUMP)])
	assert_true(await _wait_wish("bunny"), "the bunny is home")
	await _route([Vector3(0.5, 13, -18.5), Vector3(-3.0, 13, -20.4)])
	await _recall_creature("bunny")
	await _route([Vector3(0.5, 13, -19.8), Vector3(0.5, 13, -22.5)])
	await _climb_spiral(Vector3(0.5, 0, -24.5), 3.3, 130, 40, Vector2i(14, 22))
	await _route([Vector3(0.5, 22, -19.5)])
	await _walk_into_goal()
	assert_true(await _cleared())


## 解き方 1: 戸を開けて止め、単発のジャンプを預けたまま中へ。入ってから跳ばして、橋に替える。
func test_the_far_landing_turns_the_gate_into_a_bridge() -> void:
	await _enter("o1_4")
	assert_true(w.ledger.player_prohibited(JUMP, _me().player_id))
	await _park_the_ban_and_stop_the_beat()
	await _set_the_gate(true)
	await _lend(_block("hopper"), _slot_at_hand(JUMP), SHOT)
	await _route([Vector3(0.5, 8, 22.5), Vector3(0.5, 8, 14.5), Vector3(0.0, 8, 10.0)])
	assert_false(_door_closed("far_bridge"), "no bridge while the gate is open")
	await _far_beat()
	assert_true(_door_closed("yard_gate"), "the gate shut behind")
	await _send_the_mold()
	await _up_to_the_gallery()
	await _across_and_home()


## 解き方 2: 橋の側で止めて札は跳ね箱へ。荷箱を塀の下へ送り、乗って塀を越える。
func test_over_the_wall_on_the_crate() -> void:
	await _enter("o1_4")
	await _park_the_ban_and_stop_the_beat()
	await _set_the_gate(false)
	await _route([Vector3(0.0, 8, 22.5), Vector3(6.5, 8, 19.3)])
	await _recall_all_from("crate")
	await _to_the_hopper()
	_hand_off_ban(JUMP, _block("hopper"))
	await _route([Vector3(0.0, 8, 22.5), Vector3(4.6, 8, 18.0)])
	for i in 3:
		await _walk_to(_block("crate").global_position + Vector3(0, -0.5, 1.7), 0.4)
		await _push_block("crate", FORWARD)
	assert_true(await _until_cell("crate", Vector3i(6, 8, 14)))
	# ジャンプを 2 つとも預けると、箱は 2 倍の高さまで跳ぶ
	await _climb_on("crate")
	await _lend(_block("crate"), _slot_at_hand(JUMP), SHOT)
	await _ride_up("crate", Vector3(6.5, 13, 13.4))
	await _walk_to(Vector3(7.0, 11, 11.4), 0.5)
	await _route([Vector3(8.5, 8, 8.5), Vector3(3.2, 8, 9.0), Vector3(-3.2, 8, 9.0)])
	await _send_the_mold()
	await _up_to_the_gallery()
	await _across_and_home()


## 関所: 札を持ったままでは段も登れない。橋の無い所は跳べず、下の床の石で荷さばき場へ戻れる。
func test_the_ban_holds_and_the_gap_holds() -> void:
	await _enter("o1_4")
	await _to_the_hopper()
	w.press_action(JUMP)
	await wait_physics_frames(10)
	assert_lt(_me().global_position.y, 8.2, "no jumping with the ban in hand")
	await _route([Vector3(0.0, 8, 22.5)])
	await _park_the_ban_and_stop_the_beat()
	await _set_the_gate(true)
	await _route([Vector3(0.5, 8, 22.5), Vector3(0.5, 8, 14.5), Vector3(3.2, 8, 9.0)])
	await _walk_to(Vector3(8.5, 8, 8.9))
	for i in 5:
		await _walk_to(Vector3(11.0 - i * 2, 9 + i, 11.0), 0.5)
	await _route([Vector3(-9.8, 13, 11.0), Vector3(-9.8, 13, -1.8), Vector3(0.5, 13, -1.8)])
	_me().move_intent = _steer(Vector3(0.5, 13, -15.0))
	for i in 90:
		_me().move_intent = _steer(Vector3(0.5, 13, -15.0))
		if _me().global_position.z < -4.0 and _me().is_on_floor():
			w.press_action(JUMP)
		await tree.physics_frame
	await wait_physics_frames(60)
	assert_lt(_me().global_position.y, 12.0, "the gap is too wide")
