extends "res://tests/integration/volcano_play.gd"
## 火口のふもと（ソロ）の立体迷路。重くなって沈み、軽くなって昇る。洞くつの向かい風を行く道と、石を重くする道。

const ID := "w7_summit_1"


## おもりを拾い、西のたて穴へ沈んで鐘を鳴らす。
func _sink_to_the_bell() -> void:
	await _take(Vector3(5.5, 0, 19.5), HEAVY)
	await _route([Vector3(-9.5, 0, 17.5), Vector3(-15.0, 0, 14.5), Vector3(-18.5, 0, 8.0)])
	await _step_into(Vector3(-18.5, 0, 4.5))
	assert_almost(_me().global_position.y, -8.0, 0.4, "sank through the hot wind")
	await _walk_to(Vector3(-20.5, -8, 8.0))
	await _ring("deep_bell")


## 横穴をふさぐ石を、風に戻される前に押し続け、途中のくぼみへ入れる。
func _park_the_cave_stone() -> void:
	await _walk_to(Vector3(-15.5, -8, 1.8))
	var stone := _block("cave_stone")
	for i in 30:
		if stone.cell().x >= -9:
			break
		await _lend(stone, _slot_of(RIGHT), SHOT)
		w.press_action(RIGHT)
		for f in 34:
			var gap := stone.global_position.x - _me().global_position.x
			_face(Vector3(stone.global_position.x, -8, 0.5))
			_me().move_intent = Vector2(0.0, 1.0) if gap > 1.4 else Vector2.ZERO
			await tree.physics_frame
		_me().move_intent = Vector2.ZERO
	await _push_block("cave_stone", BACK)
	assert_true(await _until_cell("cave_stone", Vector3i(-9, -8, 1), 90), "out of the wind")


## くぼみの板: 石だけでも、重い自分だけでも足りない。石を奥へ押し、重いままとなりに乗る。
func _weigh_in_the_alcove() -> void:
	assert_true(_door_closed("cave_gate"), "a light stone is not enough")
	await _push_block("cave_stone", BACK)
	assert_true(await _until_cell("cave_stone", Vector3i(-9, -8, 2), 90), "deep in the alcove")
	await _walk_to(Vector3(-8.5, -8, 1.5))
	assert_true(await _wait_door("cave_gate", false), "the stone and my weight together")
	await _walk_to(Vector3(-8.5, -8, 0.5))


## 穴の上へ歩き、落ち着くまで待つ。
func _step_into(at: Vector3, frames := 240) -> void:
	for i in frames:
		var flat := _face(at)
		_me().move_intent = Vector2(0.0, 1.0) if flat.length() > 0.3 else Vector2.ZERO
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO


## 塔のたて穴の風に乗って頂へ。
func _ride_the_plume() -> void:
	for i in 300:
		if _me().global_position.y > 11.9:
			break
		await tree.physics_frame
	await _step_into(Vector3(4.0, 12, 0.5), 120)
	assert_true(await _cleared())


## 南から追い風に乗って湖をこえる。
func _over_the_lake() -> bool:
	await _walk_to(Vector3(0.5, 0, 17.0))
	return await _leap(Vector3(0.5, 0, 14.3), Vector3(0.5, 0, 7.2))


func _leap(edge: Vector3, land: Vector3) -> bool:
	var ahead := (land - edge).normalized()
	for i in 200:
		_face(land)
		_me().move_intent = Vector2(0.0, 1.0)
		if (_me().global_position - edge).dot(ahead) > -0.1:
			break
		await tree.physics_frame
	w.press_action(JUMP)
	await wait_physics_frames(8)
	for i in 120:
		if _me().is_on_floor() or _me().global_position.y < land.y - 1.0:
			break
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	print("    leapt to %s" % _me().global_position)
	# 溶岩に落ちて出発点へ戻されても同じ高さに立つので、場所でも確かめる
	var off := _me().global_position - land
	return absf(off.y) < 0.3 and Vector2(off.x, off.z).length() < 3.0


func test_heavy_through_the_cave_then_light_up_the_tower() -> void:
	await _enter(ID)
	await _sink_to_the_bell()
	await _park_the_cave_stone()
	await _weigh_in_the_alcove()
	await _walk_to(Vector3(-3.0, -8, 0.5))
	await _walk_to(Vector3(0.5, -8, 0.5))
	_bag(HEAVY)
	await _ride_the_plume()


func test_lend_the_weight_to_the_stone_in_the_wind() -> void:
	await _enter(ID)
	await _sink_to_the_bell()
	_bag(HEAVY)
	await _step_into(Vector3(-18.5, 0, 4.5))
	assert_gt(_me().global_position.y, 0.0, "the wind carried me up")
	await _step_into(Vector3(-18.5, 0, 9.0), 90)
	print("    out ", _me().global_position)
	await _route([Vector3(-9.5, 0, 17.5), Vector3(13.0, 0, 20.0), Vector3(18.0, 0, 24.0)])
	await _walk_to(Vector3(18.0, 5, 13.0))
	_unbag(HEAVY)
	await _walk_to(Vector3(17.5, 5, 10.8))
	await _lend(_block("vent_stone"), _slot_of(HEAVY), NONE)
	for i in 2:
		await _toss_and_push("vent_stone", RIGHT)
	for i in 9:
		await _toss_and_push("vent_stone", FORWARD)
	assert_true(await _until_cell("vent_stone", Vector3i(18, 5, 0), 60), "stays on the plate")
	assert_true(await _wait_door("tower_gate", false))
	await _route([Vector3(18.0, 5, 13.0), Vector3(18.0, 0, 24.0), Vector3(13.0, 0, 20.0)])
	assert_true(await _over_the_lake(), "the tailwind carried me over the lake")
	await _walk_to(Vector3(0.5, 0, 4.0))
	_me().move_intent = Vector2(0.0, 1.0)
	await wait_physics_frames(30)
	_me().move_intent = Vector2.ZERO
	await _ride_the_plume()


## 関所: 軽いままでは沈めず、向かい風を進めず、軽い石は板に残らない。
func test_the_wind_holds_everything_light() -> void:
	await _enter(ID)
	await _route([Vector3(-9.5, 0, 17.5), Vector3(-15.0, 0, 14.5), Vector3(-18.5, 0, 8.0)])
	await _step_into(Vector3(-18.5, 0, 4.5))
	assert_gt(_me().global_position.y, 0.0, "too light to sink")
	await _step_into(Vector3(-18.5, 0, 9.0), 90)
	print("    out ", _me().global_position)
	await _route([Vector3(-9.5, 0, 17.5), Vector3(13.0, 0, 20.0), Vector3(18.0, 0, 24.0)])
	await _route([Vector3(18.0, 5, 13.0), Vector3(17.5, 5, 10.8)])
	await _toss_and_push("vent_stone", RIGHT)
	await _toss_and_push("vent_stone", FORWARD)
	await _toss_and_push("vent_stone", FORWARD)
	await wait_physics_frames(2300)
	assert_true(_door_closed("tower_gate"), "a light stone is blown off the plate")
	assert_eq(_block("vent_stone").cell(), Vector3i(16, 5, 9), "back in its niche")


func test_the_cave_wind_and_the_lake_need_the_right_weight() -> void:
	await _enter(ID)
	await _sink_to_the_bell()
	await _walk_to(Vector3(-15.5, -8, 2.0))
	assert_false(await _try_walk_to(Vector3(-13.0, -8, 0.5), 0.4, 300), "the stone plugs the cave")
	await _park_the_cave_stone()
	_bag(HEAVY)
	assert_false(await _try_walk_to(Vector3(-4.0, -8, 0.5), 0.4, 400), "blown back")
	for i in 600:
		_face(Vector3(-4.0, -8, 0.5))
		_me().move_intent = Vector2(0.0, 1.0)
		if i % 20 == 0:
			w.press_action(JUMP)
		await tree.physics_frame
		assert_lt(_me().global_position.x, -6.0, "jumping does not beat the wind either")
	_me().move_intent = Vector2.ZERO


## 湖の関所と帰り道: 追い風の外では跳んでも届かない。塔の島からは、北の追い風で外の岸へ戻れる。
func test_only_the_tailwind_crosses_the_lake() -> void:
	await _enter(ID)
	await _walk_to(Vector3(-4.0, 0, 17.0))
	assert_false(
		await _leap(Vector3(-4.0, 0, 14.3), Vector3(-4.0, 0, 7.2)), "too wide without wind"
	)
	await wait_physics_frames(240)
	await _route([Vector3(-9.5, 0, 17.5), Vector3(0.5, 0, 17.0)])
	assert_true(await _over_the_lake(), "over with the wind")
	await _route([Vector3(4.5, 0, 5.8), Vector3(4.6, 0, 4.4), Vector3(6.6, 0, 3.8)])
	await _route([Vector3(6.6, 0, -3.4), Vector3(4.6, 0, -3.5), Vector3(4.5, 0, -5.8)])
	await _walk_to(Vector3(0.5, 0, -5.5))
	assert_true(await _leap(Vector3(0.5, 0, -6.7), Vector3(0.5, 0, -14.6)), "back to the shore")
	assert_lt(_me().global_position.z, -13.5, "on the far shore")
