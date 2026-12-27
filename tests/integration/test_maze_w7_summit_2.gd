extends "res://tests/integration/volcano_play.gd"
## 噴煙の階段（ソロ）の立体迷路。噴煙に浮かべた石から跳ぶ道と、岩室のダッシュで渡る道を、操作だけで通す。

const ID := "w7_summit_2"


## 噴煙（真ん中 at）に入り、上の端 top まで昇る。
func _rise(at: Vector3, top: float) -> void:
	if not get_failures().is_empty():
		return
	for i in 700:
		var flat := _face(at)
		_me().move_intent = Vector2(0.0, 1.0) if flat.length() > 0.25 else Vector2.ZERO
		if _me().global_position.y > top - 0.1 and flat.length() < 0.4:
			break
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_gt(_me().global_position.y, top - 0.5, "rode the plume to %s" % top)


## 空中を land へ進む。dash なら、出てすぐに空中でダッシュする。立てた高さが同じなら true。
func _drift(land: Vector3, dash := false) -> bool:
	if not get_failures().is_empty():
		return false
	_face(land)
	_me().move_intent = Vector2(0.0, 1.0)
	for i in 900:
		var flat := _face(land)
		if flat.length() < 0.4:
			_me().move_intent = Vector2.ZERO
		if dash and i == 50:
			w.press_action(DASH)
		await tree.physics_frame
		if i > 20 and _me().is_on_floor() or _me().global_position.y < land.y - 2.0:
			break
	_me().move_intent = Vector2.ZERO
	print("    drifted to %s (wanted %s)" % [_me().global_position, land])
	return absf(_me().global_position.y - land.y) < 0.4


func _to_the_low_shelf() -> void:
	await _take(Vector3(-4.5, 0, 12.5), FLOAT)
	await _walk_to(Vector3(0.5, 0, 7.5))
	await _rise(Vector3(0.0, 0, 3.5), 11.0)
	assert_true(await _drift(Vector3(-10.5, 8, 0.5)), "floated to the west shelf")


## 石に乗って噴煙へ入り、上の端で石から石ごと跳ねて land へ渡る。
func _ride_the_stone(key: String, into: RuleAction.Kind, top: float, land: Vector3) -> void:
	await _climb_on(key)
	await _push_block(key, into)
	for i in 400:
		if _me().global_position.y > top - 0.2 and _block(key).is_grounded():
			break
		await tree.physics_frame
	await wait_physics_frames(60)
	for i in 2:
		await _push_block(key, into)
	print("    %s hovers at %s, me %s" % [key, _block(key).global_position, _me().global_position])
	await _lend(_block(key), _slot_of(JUMP), SHOT)
	w.press_action(JUMP)
	await wait_physics_frames(10)
	w.press_action(JUMP)
	assert_true(await _drift(land), "leapt off the stone in the sky")


func test_a_stone_in_the_plume_is_a_step_in_the_sky() -> void:
	await _enter(ID)
	await _to_the_low_shelf()
	await _shove("low_stone", FORWARD, 2, Vector3(1.4, -0.5, 1.0))
	await _shove("low_stone", RIGHT, 4, Vector3(0, -0.5, 1.6))
	await _ride_the_stone("low_stone", RIGHT, 18.0, Vector3(8.8, 15, -8.5))
	await _walk_to(Vector3(12.0, 15, -7.0))
	await _ring("plume_bell")
	await _shove("mid_stone", BACK, 2, Vector3(0.6, -0.5, 1.8))
	await _shove("mid_stone", LEFT, 1, Vector3(0.4, -0.5, 1.6))
	await _ride_the_stone("mid_stone", LEFT, 25.0, Vector3(-10.0, 22, -8.0))
	await _walk_into_goal([])
	assert_true(await _cleared())


func test_the_dash_from_the_nook() -> void:
	await _enter(ID)
	var kit := _creature("knoll_creature")
	await _walk_to(Vector3(-5.5, 0, 9.0))
	await _give_creature("knoll_creature", [_slot_of(LEFT), _slot_of(JUMP)])
	assert_true(await _wait_door("nook_gate", false), "the creature holds the gate")
	print("    kit ", kit.global_position)
	await _recall_creature("knoll_creature")
	await _walk_to(Vector3(-13.5, 0, 6.5))
	await _take(Vector3(-17.5, 0, 6.5), DASH)
	await _walk_to(Vector3(-13.0, 0, 6.5))
	await _to_the_low_shelf()
	await _rise(Vector3(-6.6, 8, -8.5), 18.0)
	assert_true(await _drift(Vector3(8.8, 15, -8.8), true), "dashed across")
	await _walk_to(Vector3(11.0, 15, -5.5))
	await _ring("plume_bell")
	await _rise(Vector3(8.3, 15, -6.5), 25.0)
	assert_true(await _drift(Vector3(-10.0, 22, -8.0), true), "to the top")
	await _walk_into_goal([])
	assert_true(await _cleared())


func test_float_alone_falls_onto_the_shelf_below() -> void:
	await _enter(ID)
	await _to_the_low_shelf()
	await _rise(Vector3(-6.6, 8, -8.5), 18.0)
	assert_false(await _drift(Vector3(8.8, 15, -8.8)), "the east shelf is too far")


## 関所: 風船が無ければ西の棚にも届かない。
func test_without_the_balloon_the_plume_drops_me() -> void:
	await _enter(ID)
	await _walk_to(Vector3(0.5, 0, 7.5))
	await _rise(Vector3(0.0, 0, 3.5), 11.0)
	assert_false(await _drift(Vector3(-10.5, 8, 0.5)), "fell to the bottom of the shaft")


## 戻し方: 棚の石を底へ落としても、溶岩へ押し入れれば元の棚へ戻る。ダッシュが無くても詰まない。
func test_a_dropped_stone_comes_back_through_the_lava() -> void:
	await _enter(ID)
	await _to_the_low_shelf()
	await _shove("low_stone", BACK, 4, Vector3(0, -0.5, -1.6))
	await _shove("low_stone", RIGHT, 5, Vector3(-1.6, -0.5, 0))
	await wait_physics_frames(120)
	var stone := _block("low_stone")
	print("    dropped to %s" % stone.global_position)
	assert_lt(stone.global_position.y, 1.0, "the stone fell to the bottom")
	await _walk_to(Vector3(-9.5, 8, 0.5))
	await _step_off(Vector3(-5.5, 0, 0.5))
	for i in 16:
		if stone.global_position.y > 7.0:
			break
		await _toss_and_push("low_stone", RIGHT)
	await wait_physics_frames(200)
	print("    back at %s" % stone.global_position)
	assert_eq(stone.cell(), Vector3i(-13, 8, -6), "the lava gave it back")


func _step_off(at: Vector3) -> void:
	for i in 400:
		var flat := _face(at)
		_me().move_intent = Vector2(0.0, 1.0) if flat.length() > 0.3 else Vector2.ZERO
		await tree.physics_frame
		if i > 30 and _me().is_on_floor() and _me().global_position.y < 1.0:
			break
	_me().move_intent = Vector2.ZERO
