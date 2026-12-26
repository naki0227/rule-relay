extends "res://tests/integration/maze_play.gd"
## 転がる玉（2-4・ソロ）の立体迷路。石を転がしたまま鐘を鳴らす道と、落とし穴の底から谷へ運び出す道を通す。

const ID := "w2_rolling_shots"


## 岩棚の道 → 角の部屋。壁の中の石を角で曲げて呼び、足場にして頂へ。
func _up_to_the_summit() -> void:
	await _enter(ID)
	await _route(
		[
			Vector3(-9, 0, 10),
			Vector3(-9, 0, 2),
			Vector3(-22, 0, 1.8),
			Vector3(-22, 0, -1.5),
			Vector3(-3, 8, -1.5)
		]
	)
	await _route([Vector3(15.5, 8, -1.8), Vector3(15.5, 8, -7), Vector3(17, 8, -7)])
	await _roll(
		"rolling_step",
		FORWARD,
		Vector3(17.2, 8, -13.0),
		func(at: Vector3i) -> bool: return at.z == -14
	)
	await _roll(
		"rolling_step", LEFT, Vector3(14.8, 8, -12.2), func(at: Vector3i) -> bool: return at.x == 13
	)
	await _walk_to(Vector3(14.5, 8, -11.8), 0.2)
	await _walk_to(Vector3(13.5, 8, -12.2), 0.2)
	w.press_action(JUMP)
	await _walk_to(Vector3(13.5, 9, -13.5), 0.3)
	w.press_action(JUMP)
	await _route([Vector3(13.5, 10, -15.8), Vector3(12.5, 11, -15.5), Vector3(-1.5, 16, -15.5)])
	await _walk_to(Vector3(-8.0, 16, -13.5))


## くり返しで貸し、はなれた所から見届けて、手の届く所にいれば取り戻す。
func _roll(key: String, action: RuleAction.Kind, near: Vector3, done: Callable) -> void:
	var stone := _block(key)
	await _lend(stone, _slot_of(action), REPEAT)
	for i in 3000:
		if done.call(stone.cell()):
			break
		await tree.physics_frame
	assert_true(done.call(stone.cell()), "%s rolled to %s" % [key, stone.cell()])
	if action == FORWARD:
		await _back_up_to(near)
	else:
		await _walk_to(near)
	await _take_back(stone)


## W を貸しているあいだは前へ歩けないので、振り返って S で下がる。
func _back_up_to(target: Vector3) -> void:
	for i in 400:
		if _face(target).length() < 0.35:
			break
		_me().view_yaw += PI
		_me().move_intent = Vector2(0.0, -1.0)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO


func _take_back(stone: RuleBlock) -> void:
	if not get_failures().is_empty():
		return
	for i in 200:
		if w.ledger.tokens_on(stone.entity_id).is_empty():
			break
		if w.is_within_reach(stone):
			w.interact(stone)
		await tree.physics_frame
	assert_true(w.ledger.tokens_on(stone.entity_id).is_empty(), "took the power back")


func _ring_when(x: int) -> void:
	await _walk_to(Vector3(1.0, 16, -8.6))
	for i in 1500:
		if _block("rolling_rock").cell().x >= x:
			break
		await tree.physics_frame
	await _ring("isle_bell")


func test_ring_while_the_stone_rolls() -> void:
	await _up_to_the_summit()
	await _lend(_block("rolling_rock"), _slot_of(RIGHT), REPEAT)
	await _ring_when(-1)
	for i in 1800:
		if _block("rolling_rock").global_position.y < 9.0:
			break
		await tree.physics_frame
	assert_eq(_block("rolling_rock").cell(), Vector3i(11, 8, -12), "over the pit, down the shaft")
	await _route([Vector3(-3.5, 16, -10), Vector3(-3.5, 16, -15.5), Vector3(1, 16, -15.5)])
	await _route([Vector3(14, 10, -15.5), Vector3(14, 8, -12)])
	await _take_back(_block("rolling_rock"))
	# S を貸したまま下の角まで降り、洞くつの窓から取り戻す
	await _lend(_block("rolling_rock"), _slot_of(BACK), REPEAT)
	await _route([Vector3(15.5, 8, -7), Vector3(15.5, 8, -1.8), Vector3(14.5, 0, 1.5)])
	await _route([Vector3(14.5, 0, -6.0), Vector3(13.6, 0, -6.5)])
	for i in 900:
		if _block("rolling_rock").global_position.y < 3.0:
			break
		await tree.physics_frame
	assert_eq(_block("rolling_rock").cell(), Vector3i(11, 2, -7), "at the lower corner")
	await _take_back(_block("rolling_rock"))
	await _lend(_block("rolling_rock"), _slot_of(LEFT), REPEAT)
	await _route([Vector3(14.5, 0, -5), Vector3(14.5, 0, 1.5), Vector3(-22, 0, 2)])
	assert_true(await _wait_door("rolling_span", true, 1500))
	await _route([Vector3(-22, 0, -1.5), Vector3(-3, 8, -1.5), Vector3(6.5, 8, -1.5)])
	await _walk_into_goal([Vector3(6.5, 8, 8)])
	assert_true(await _cleared())


func test_carry_the_fallen_stone_out_to_the_valley() -> void:
	await _up_to_the_summit()
	await _ring_when(-20)
	await _wait_silence()
	await _walk_to(Vector3(-8.0, 16, -13.5))
	await _lend(_block("rolling_rock"), _slot_of(RIGHT), REPEAT)
	for i in 1800:
		if _block("rolling_rock").global_position.y < 1.0:
			break
		await tree.physics_frame
	assert_eq(_block("rolling_rock").cell(), Vector3i(1, 0, -12), "fell into the pit")
	# 岩棚の道から谷へ降り、西の洞くつを通って底へ
	await _route([Vector3(-3.5, 16, -15.5), Vector3(1, 16, -15.5), Vector3(14, 10, -15.5)])
	await _route([Vector3(14, 8, -12), Vector3(15.5, 8, -7), Vector3(15.5, 8, -1.8)])
	await _route([Vector3(14.5, 0, 1.5), Vector3(-11.8, 0, 2), Vector3(-11.8, 0, -11.5)])
	await _walk_to(Vector3(1.4, 0, -13.2))
	await _take_back(_block("rolling_rock"))
	await _shove_until(LEFT, func(at: Vector3i) -> bool: return at.x == -12)
	await _shove_until(BACK, func(at: Vector3i) -> bool: return at.z == 12)
	await _shove_until(RIGHT, func(at: Vector3i) -> bool: return at.x == -3)
	w.press_action(JUMP)
	await _walk_to(_block("rolling_rock").global_position + Vector3(0, 0.5, 0), 0.2)
	for i in 4:
		await _hop_block("rolling_rock", RIGHT)
	assert_eq(_block("rolling_rock").cell(), Vector3i(1, 2, 12))
	assert_true(await _ride_leap("rolling_rock", Vector3(5.0, 8, 12.5)), "up to the flag")
	assert_true(await _cleared())


func _shove_until(action: RuleAction.Kind, done: Callable) -> void:
	for i in 40:
		if done.call(_block("rolling_rock").cell()) or not get_failures().is_empty():
			break
		await _shove("rolling_rock", action, 1, Vector3(0, -0.5, -1.5))
	assert_true(done.call(_block("rolling_rock").cell()), str(_block("rolling_rock").cell()))


func _wait_silence() -> void:
	for i in 600:
		if not _door_closed("pit_cover"):
			return
		await tree.physics_frame


## 近道の検査: 岩棚から旗へは石の二段跳びで届かず、下の角の口へは洞くつから石を入れられない。
func test_no_shortcut_past_the_summit_stone() -> void:
	await _enter(ID)
	_block("rolling_step").teleport(Vector3(6.5, 8.5, -0.5), 0.0)
	_me().global_position = Vector3(6.5, 8.1, -2.5)
	await wait_physics_frames(10)
	assert_false(await _ride_leap("rolling_step", Vector3(6.5, 8, 11.0)), "road to the flag")
	_block("rolling_step").teleport(Vector3(13.5, 0.5, -6.5), 0.0)
	_me().global_position = Vector3(14.8, 0.1, -5.0)
	await wait_physics_frames(10)
	await _hop_block("rolling_step", LEFT)
	assert_eq(
		_block("rolling_step").cell(), Vector3i(13, 0, -7), "cannot hop into the lower corner"
	)
