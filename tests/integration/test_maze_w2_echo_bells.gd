extends "res://tests/integration/maze_play.gd"
## こだまの鐘（2-2・ソロ）の立体迷路。二つの鐘の音で溝の石を送る道と、窓から手で押す道を、操作だけで通す。


## 前庭 → 穴の底 → 鐘の台に乗って棚へ → 跳ぶ力。
func _up_to_the_shelf() -> void:
	await _enter("w2_echo_bells")
	assert_eq(_slot_of(JUMP), -1, "no jump at the start")
	await _route([Vector3(0.5, 0, 24), Vector3(0.5, 0, 11), Vector3(-6, 0, 10.5)])
	await _walk_to(Vector3(-12.5, 0, 8.5), 0.25)
	await _ring_from_here("echo_bell_1")
	await _off_the_lift("echo_lift_1", Vector3(-15.0, 2, 8.5))
	await _walk_to(Vector3(-17, 2, 9.4))
	await _recall_all_from("echo_jump")


func _ring_from_here(key: String) -> void:
	var bell := w.bells_by_key[key]
	_face(bell.global_position)
	assert_true(w.is_within_reach(bell), "%s in reach" % key)
	w.interact(bell)
	await wait_physics_frames(2)
	assert_true(bell.is_ringing(), "rang " + key)


## 鐘の音で跳ねる台が上がった所で、段の上へ歩く。
func _off_the_lift(key: String, onto: Vector3) -> void:
	for i in 400:
		_face(onto)
		var up := _me().global_position.y > onto.y - 0.05
		_me().move_intent = Vector2(0.0, 1.0) if up else Vector2.ZERO
		await tree.physics_frame
		if up and _me().is_on_floor() and not _on(key):
			break
	_me().move_intent = Vector2.ZERO
	assert_gt(_me().global_position.y, onto.y - 0.3, "off %s onto %s" % [key, onto])


func _on(key: String) -> bool:
	return FloorBans.blocks_under(_me()).has(_block(key))


func _wait_silence(key: String) -> void:
	while w.bells_by_key[key].is_ringing():
		await tree.physics_frame


func _through_the_tower_to_the_flag() -> void:
	assert_true(await _wait_door("west_bridge", true))
	await _route(
		[
			Vector3(-17.5, 8, -4.5),
			Vector3(-16.5, 8, 0.5),
			Vector3(0.5, 8, 0.5),
			Vector3(16.5, 8, 0.5)
		]
	)
	await _walk_to(Vector3(17.5, 8, -5.5), 0.25)
	await _ring_from_here("echo_bell_3")
	await _off_the_lift("echo_lift_2", Vector3(20.5, 10, -5.5))
	await _route([Vector3(22.5, 10, -4.5), Vector3(22.5, 16, 9.5), Vector3(14.5, 16, 15.5)])
	await _route([Vector3(2.0, 16, 19.3), Vector3(0.5, 16, 17.5)])
	await _ring_from_here("crown_bell")
	assert_true(await _wait_door("crown_bridge", true))
	await _walk_into_goal([Vector3(0.5, 16, 5)])
	assert_true(await _cleared())


## 下の鐘で溝の途中まで、上の鐘で板まで。上の鐘だけでは、石に音が届かない。
func test_two_bells_pass_the_stone_along() -> void:
	await _up_to_the_shelf()
	await _wait_silence("echo_bell_1")
	await _route([Vector3(-20.5, 2, 6.5), Vector3(-20.5, 8, -8), Vector3(-16.5, 8, -5.2)])
	await _ring_from_here("echo_bell_2")
	assert_false(w.is_receiving_signal(_block("echo_stone").entity_id), "too far below")
	await _wait_silence("echo_bell_2")
	await _route([Vector3(-20.5, 8, -8), Vector3(-20.5, 2, 6.5), Vector3(-16.5, 2, 8.5)])
	for i in 3:
		if _block("echo_stone").cell().z > 0:
			await _ring_from_here("echo_bell_1")
			await _wait_silence("echo_bell_1")
	assert_eq(_block("echo_stone").cell(), Vector3i(-17, 4, 0))
	await _route([Vector3(-20.5, 2, 6.5), Vector3(-20.5, 8, -8), Vector3(-16.5, 8, -5.2)])
	for i in 3:
		if _block("echo_stone").cell().z > -5:
			await _ring_from_here("echo_bell_2")
			await _wait_silence("echo_bell_2")
	assert_eq(_block("echo_stone").cell(), Vector3i(-17, 4, -5))
	await _through_the_tower_to_the_flag()


## 棚と階段の窓から手を伸ばして、溝の石を押す。
func test_push_the_stone_through_the_windows() -> void:
	await _up_to_the_shelf()
	await _wait_silence("echo_bell_1")
	await _walk_to(Vector3(-16.8, 2, 6.7), 0.25)
	while _block("echo_stone").cell().z > 2 and get_failures().is_empty():
		await _push_block("echo_stone", FORWARD)
		await wait_physics_frames(20)
	await _route([Vector3(-20.5, 2, 6.5), Vector3(-20.0, 5, 0.5), Vector3(-18.6, 5, 0.4)])
	while _block("echo_stone").cell().z > -5 and get_failures().is_empty():
		if _block("echo_stone").cell().z == -1:
			await _walk_to(Vector3(-18.6, 5, -0.6), 0.2)
		await _push_block("echo_stone", FORWARD)
		await wait_physics_frames(20)
	await _route([Vector3(-20.5, 5, 0.5), Vector3(-20.5, 8, -8), Vector3(-16.5, 8, -5.2)])
	await _through_the_tower_to_the_flag()


## 案内は青い台のそばで出て、音で台が動いたら消える。
func test_the_signal_hint_shows_and_goes_away() -> void:
	await _enter("w2_echo_bells")
	var hud := Hud.new()
	hud.world = w
	tree.root.add_child(hud)
	await _route([Vector3(0.5, 0, 24), Vector3(0.5, 0, 11), Vector3(-6, 0, 10.5)])
	await _walk_to(Vector3(-12.5, 0, 8.5), 0.25)
	for key: String in ["move", "look", "select", "fire", "recall", "save"]:
		for i in HintMemory.LEARN_AFTER:
			hud.hints.used(key)
	hud.update_context(null, false, false)
	assert_eq(hud.context_actions(), PackedStringArray(["乗ったまま鐘を鳴らす"]))
	await _ring_from_here("echo_bell_1")
	hud.update_context(null, false, false)
	assert_false(hud.hints.should_show("signal"), "learned")
	hud.queue_free()


## 関所: 台を回廊や塔の下へ運んで跳ねても、塔の部屋・ふちの上には届かない。
func test_the_lift_cannot_hop_the_crater() -> void:
	await _up_to_the_shelf()
	# 出発の置き直し（回廊から塔までと、回廊からふちまでだけを測る）
	_block("echo_lift_1").teleport(Vector3(-16.5, 8.5, 2.5), 0.0)
	_me().global_position = Vector3(-17.4, 8.1, 4.5)
	await wait_physics_frames(10)
	assert_lt(await _ride_height("echo_lift_1"), 15.5, "gallery to the rim")
	_block("echo_lift_1").teleport(Vector3(-14.5, 8.5, 5.5), 0.0)
	_me().global_position = Vector3(-16.4, 8.1, 5.5)
	await wait_physics_frames(10)
	assert_false(await _ride_leap("echo_lift_1", Vector3(-5.3, 8, 1.5)), "gallery to the tower")
