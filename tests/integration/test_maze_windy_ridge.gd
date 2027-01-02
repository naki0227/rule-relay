extends "res://tests/integration/maze_play.gd"
## 風の尾根（2-6・ソロ）の立体迷路。橋の石に「戻る力」を貸しておく道と、石を戸のくさびにして持って上がる道を通す。

const ID := "windy_ridge"
const GUST := "gust_stone"
const SADDLE := "saddle"


func _to_the_bell_hall() -> void:
	await _route([Vector3(-1.5, 0, 3.4), Vector3(-11.5, 4, 3.4)])
	await _route([Vector3(-16.0, 4, 3.4), Vector3(-23.5, 8, 3.0), Vector3(-23.0, 8, -1.5)])
	await _walk_to(Vector3(-18.5, 8, -1.8))


func _shove_to(key: String, action: RuleAction.Kind, beside: Vector3, done: Callable) -> void:
	for i in 60:
		if done.call(_block(key).cell()) or not get_failures().is_empty():
			break
		await _shove(key, action, 1, beside)
	assert_true(done.call(_block(key).cell()), "%s at %s" % [key, _block(key).cell()])


## 岩棚の窓から、溝の石に手を伸ばせる所。
func _at_the_window() -> void:
	await _route([Vector3(-11.5, 4, 3.0), Vector3(-15.2, 4, 2.4)])


func _down_to_the_shelf() -> void:
	await _route([Vector3(-18.5, 8, -1.8), Vector3(-23.0, 8, -1.5), Vector3(-23.5, 8, 3.0)])
	await _walk_to(Vector3(-17.0, 4, 3.2))


func _through_the_gate_and_up() -> void:
	await _route([Vector3(-17.4, 8, -5.4), Vector3(-17.4, 9, -8.6), Vector3(-17.0, 9, -9.0)])
	await _route([Vector3(-2.5, 16, -8.8), Vector3(-2.0, 16, -2.6)])


## 重しの石をふもとの板へ運び、橋の石には、鐘と反対へ動く力をくり返しで貸しておく。
func test_lend_the_way_back_before_ringing() -> void:
	await _enter(ID)
	assert_true(await _wait_door("saddle_bridge", true), "the bridge is up at the start")
	await _to_the_bell_hall()
	await _shove_to(
		SADDLE, LEFT, Vector3(1.2, -0.5, -1.0), func(at: Vector3i) -> bool: return at.x == -24
	)
	await _shove_to(
		SADDLE, BACK, Vector3(1.4, -0.5, -0.5), func(at: Vector3i) -> bool: return at.z >= 5
	)
	await wait_physics_frames(60)
	await _route([Vector3(-22.6, 8, 4.0), Vector3(-22.2, 0, 7.0)])
	await _shove_to(
		SADDLE, BACK, Vector3(1.4, -0.5, 0), func(at: Vector3i) -> bool: return at.z == 8
	)
	await _shove_to(
		SADDLE, RIGHT, Vector3(0, -0.5, 1.4), func(at: Vector3i) -> bool: return at.x == 15
	)
	await _shove_to(
		SADDLE, FORWARD, Vector3(-1.1, -0.5, 0.6), func(at: Vector3i) -> bool: return at.z == 0
	)
	await _shove_to(
		SADDLE, RIGHT, Vector3(-0.8, -0.5, 1.3), func(at: Vector3i) -> bool: return at.x == 19
	)
	assert_true(await _wait_door("flag_step", true))
	await _route([Vector3(15.5, 0, 2.0), Vector3(15.5, 0, 8.5), Vector3(-0.5, 0, 9.0)])
	await _walk_to(Vector3(-1.5, 0, 3.4))
	await _at_the_window()
	await _lend(_block(GUST), _slot_of(LEFT), REPEAT)
	await _route([Vector3(-16.0, 4, 3.4), Vector3(-23.5, 8, 3.0), Vector3(-23.0, 8, -1.5)])
	await _route([Vector3(-18.5, 8, -1.8), Vector3(-15.8, 8, -3.4)])
	await _ring("wind_bell")
	await _through_the_gate_and_up()
	assert_true(await _wait_door("saddle_bridge", true, 900), "the stone came back by itself")
	assert_eq(_block(GUST).cell(), Vector3i(-16, 4, -1))
	await _route([Vector3(11.5, 16, -2.6), Vector3(16.5, 17, -2.6)])
	await _walk_into_goal([Vector3(19.5, 18, -2.6)])
	assert_true(await _cleared())


## 石を戸にはさんで開けたままにし、橋の石を窓から戻す。石は戸から引き入れ、旗の前の段にする。
func test_wedge_the_gate_and_carry_the_step() -> void:
	await _enter(ID)
	await _to_the_bell_hall()
	await _shove_to(
		SADDLE, LEFT, Vector3(1.2, -0.5, -1.0), func(at: Vector3i) -> bool: return at.x == -18
	)
	await _shove_to(
		SADDLE, FORWARD, Vector3(1.4, -0.5, 0), func(at: Vector3i) -> bool: return at.z == -6
	)
	await _lend(_block(SADDLE), _slot_of(RuleAction.Kind.FORWARD), REPEAT)
	await wait_physics_frames(20)
	await _ring_backwards()
	await wait_physics_frames(60 * 7)
	assert_eq(_block(SADDLE).cell(), Vector3i(-18, 8, -7), "wedged in the gate")
	assert_false(_door_closed("ridge_gate"))
	assert_false(_door_closed("saddle_bridge"), "the bell sent the bridge stone away")
	await _back_up_to(Vector3(-16.6, 8, -5.4))
	await _take_back(SADDLE)
	await _down_to_the_shelf()
	await _at_the_window()
	await _shove_gust_home()
	await _to_the_hall_from_the_shelf()
	await _route([Vector3(-16.4, 8, -5.6), Vector3(-16.5, 9, -8.8)])
	await _hop_block(SADDLE, FORWARD)
	assert_eq(_block(SADDLE).cell(), Vector3i(-18, 9, -8), "pulled inside")
	await _carry_up_the_stairs()


func _ring_backwards() -> void:
	await _back_up_to(Vector3(-15.8, 8, -3.4))
	await _ring("wind_bell")


func _shove_gust_home() -> void:
	for i in 6:
		if _block(GUST).cell().x == -16:
			break
		await _walk_to(Vector3(clampf(_block(GUST).global_position.x, -15.2, -12.5), 4, 2.4), 0.3)
		await _push_block(GUST, LEFT)
	assert_true(await _wait_door("saddle_bridge", true), "the bridge is up again")


func _to_the_hall_from_the_shelf() -> void:
	await _route([Vector3(-16.0, 4, 3.4), Vector3(-23.5, 8, 3.0), Vector3(-23.0, 8, -1.5)])
	await _walk_to(Vector3(-18.5, 8, -1.8))


## 石を先に立てて階段を上がり、橋を渡り、旗の段の前へ。
func _carry_up_the_stairs() -> void:
	var stone := _block(SADDLE)
	for i in 60:
		if stone.cell().x >= 17 or not get_failures().is_empty():
			break
		if stone.cell().x == -3 and stone.cell().z < -3:
			await _hop_or_push(RIGHT)
		elif stone.cell().x == -2 and stone.cell().z < -3:
			await _beside(Vector3(-1.3, 0, 0))
			await _push_block(SADDLE, BACK)
		else:
			await _hop_or_push(RIGHT)
	assert_eq(stone.cell(), Vector3i(17, 16, -3), "the stone is the step now")
	await _walk_to(Vector3(15.0, 16, -2.5))
	w.press_action(JUMP)
	await _walk_to(stone.global_position + Vector3(0, 0.5, 0), 0.25)
	w.press_action(JUMP)
	await _walk_into_goal([Vector3(19.5, 18, -2.5)])
	assert_true(await _cleared())


func _beside(offset: Vector3) -> void:
	var at := _block(SADDLE).global_position + offset
	for i in 400:
		if _face(at).length() < 0.4:
			break
		_me().move_intent = Vector2(0.0, 1.0)
		if i % 30 == 29 and _me().is_on_floor():
			w.press_action(JUMP)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO


func _hop_or_push(action: RuleAction.Kind) -> void:
	await _beside(Vector3(-1.4, 0, 0))
	var before := _block(SADDLE).cell()
	await _push_block(SADDLE, action)
	if _block(SADDLE).cell() == before:
		w.interact(_block(SADDLE))
		await wait_physics_frames(5)
		await _hop_block(SADDLE, action)


## W を貸しているあいだは前へ歩けないので、振り返って S で下がる。
func _back_up_to(target: Vector3) -> void:
	for i in 400:
		if _face(target).length() < 0.35:
			break
		_me().view_yaw += PI
		_me().move_intent = Vector2(0.0, -1.0)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO


func _take_back(key: String) -> void:
	for i in 200:
		if w.ledger.tokens_on(_block(key).entity_id).is_empty():
			break
		w.interact(_block(key))
		await tree.physics_frame
	assert_true(w.ledger.tokens_on(_block(key).entity_id).is_empty(), "took the power back")


## 先に鳴らして上がるだけでは橋が無い。鞍部は石の二段跳びでも越えられない。
func test_ringing_first_drops_the_bridge() -> void:
	await _enter(ID)
	await _to_the_bell_hall()
	await _walk_to(Vector3(-15.8, 8, -3.4))
	await _ring("wind_bell")
	await _through_the_gate_and_up()
	assert_false(_door_closed("saddle_bridge"), "no bridge")
	_block(SADDLE).teleport(Vector3(-1.5, 16.5, -2.5), 0.0)
	_me().global_position = Vector3(-3.4, 16.1, -2.5)
	await wait_physics_frames(10)
	assert_false(await _ride_leap(SADDLE, Vector3(10.0, 16, -2.5)), "over the saddle")
