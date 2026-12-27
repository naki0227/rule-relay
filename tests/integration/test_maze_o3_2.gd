extends "res://tests/integration/greenhouse_play.gd"
## 水路の花壇（O3-2・ソロ）の立体迷路。一つの風船を、自分・橋・筏へ付けかえて、湖の飛び石を出す道を、
## 操作だけで通す。

const PLANTER := "planter"
const URN := "urn"


## 風船を持って西の水路に流され、船着き場から上の花壇へ。
func _drift_to_the_deck() -> void:
	await _enter("o3_2")
	await _pick(Vector3(3.5, 1, 21.5), FLOAT)
	await _route([Vector3(-16.5, 1, 20.5), Vector3(-16.5, 1, 18.6)])
	for i in 1500:
		_face(Vector3(-16.5, 1, -24.0))
		_me().move_intent = Vector2(0, 1)
		if _me().global_position.z < -19.4:
			w.press_action(JUMP)
		if _me().is_on_floor() and _me().global_position.z < -20.5:
			break
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	await _route([Vector3(-16.5, 1, -24.0), Vector3(-16.5, 1, -31.5), Vector3(-2.0, 6, -31.5)])
	await _route([Vector3(17.0, 6, -31.5), Vector3(17.0, 6, -12.5), Vector3(13.8, 6, -12.5)])
	await _route([Vector3(13.8, 6, -9.0), Vector3(1.0, 12, -9.0), Vector3(1.0, 12, -12.5)])


## 植木箱の札を子羊に預ける。
func _sign_to_the_lamb() -> void:
	await _walk_to(Vector3(-2.6, 12, -13.0))
	await _take_sign(PLANTER)
	await _back_off_to(Vector3(5.0, 12, -14.0), 0.6)
	_hand_off_ban(FORWARD, _creature("lamb"))


## 箱を細い水路へ押し、東の石垣で止めて橋にする。
func _float_a_bridge(key: String) -> void:
	await _walk_to(_block(key).global_position + Vector3(-1.7, -0.5, 0.0))
	await _lend(_block(key), _slot_of(FLOAT), TriggerMode.Kind.NONE)
	while _block(key).cell().z > -17 and get_failures().is_empty():
		await _come_within_reach(key)
		await _push_block(key, FORWARD)
	assert_true(await _until_cell(key, Vector3i(8, 11, -17)), "%s bridges the channel" % key)


func _lamb_to_the_nest() -> void:
	await _walk_to(Vector3(6.5, 12, -13.0), 0.6)
	await _give_creature("lamb", [_slot_of(RIGHT), _slot_of(JUMP)])
	assert_true(await _wait_wish("lamb"), "the lamb crossed on the box")
	await _over([Vector2(8.6, -15.0), Vector2(8.6, -18.4), Vector2(9.4, -20.0)], 12)
	await _recall_creature("lamb")
	# 札も一緒に返ってくるので、巣に着いた子羊にもう一度預ける
	_hand_off_ban(FORWARD, _creature("lamb"))
	await wait_physics_frames(60)
	assert_true(_plate_pressed("nest_plate"))
	await _over([Vector2(8.6, -18.4), Vector2(8.6, -15.0), Vector2(6.2, -14.8)], 12)


## もう一つの箱を橋の上へ通し、自分も北の庭へ渡る。
func _stone_over(key: String) -> void:
	while _block(key).cell().x < 8 and get_failures().is_empty():
		await _come_within_reach(key)
		await _push_block(key, RIGHT)
	while _block(key).cell().z > -19 and get_failures().is_empty():
		await _come_within_reach(key)
		await _push_block(key, FORWARD)
	await _over([Vector2(8.5, -15.0), Vector2(8.5, -17.5)], 12)


func _stone_to_the_bed(key: String) -> void:
	await _stone_over(key)
	while _block(key).cell().z > -22 and get_failures().is_empty():
		await _push_block(key, FORWARD)
	while _block(key).cell().x > 1 and get_failures().is_empty():
		await _come_within_reach(key)
		await _push_block(key, LEFT)
	assert_true(_plate_pressed("bed_plate"), "the stone is on the bed plate")


## 橋から風船を取り戻すと、箱は沈んで、もとの場所へ戻る。
func _take_the_bridge_back(key: String, home: Vector3i) -> void:
	await _over([Vector2(8.0, -18.6)], 12)
	await _recall_lent(key, FLOAT)
	assert_true(await _until_cell(key, home), "%s is home again" % key)


func _ready_the_sluices(bridge: String, home: Vector3i, weight: String) -> void:
	await _float_a_bridge(bridge)
	await _lamb_to_the_nest()
	await _stone_to_the_bed(weight)
	await _take_the_bridge_back(bridge, home)
	assert_true(await _wait_door("lamb_sluice", false) and await _wait_door("stone_sluice", false))


func _follow(key: String, until: Callable, frames := 3600) -> void:
	for i in frames:
		if until.call():
			break
		var flat := _face(_block(key).global_position)
		_me().move_intent = Vector2(0, 1) if flat.length() > 0.2 else Vector2.ZERO
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_true(until.call(), "%s took me along (at %s)" % [key, _me().global_position])


## 岸ぞいに船着き場まで箱を押し、せり上がった飛び石を渡って島へ。
func _berth_and_finish(key: String) -> void:
	while _block(key).cell().x < -5 and get_failures().is_empty():
		await _come_within_reach(key)
		await _push_block(key, RIGHT)
	assert_true(await _wait_door("lily_0", true) and await _wait_door("lily_1", true))
	await _walk_to(Vector3(0.5, 1, 18.6))
	await wait_physics_frames(20)
	await _jump_across(Vector3(0.5, 1, 18.3), Vector3(0.5, 1, 15.2))
	await wait_physics_frames(20)
	await _jump_across(Vector3(0.5, 1, 14.5), Vector3(0.5, 1, 11.2))
	await _walk_into_goal()
	assert_true(await _cleared())


func test_ride_the_box_over_the_falls() -> void:
	await _drift_to_the_deck()
	await _sign_to_the_lamb()
	await _ready_the_sluices(PLANTER, Vector3i(-4, 12, -14), URN)
	await wait_physics_frames(20)
	await _jump_across(Vector3(7.5, 12, -17.5), Vector3(7.5, 12, -14.8))
	await _walk_to(Vector3(-2.5, 12, -14.0))
	await _climb_on(PLANTER)
	await _lend(_block(PLANTER), _slot_of(FLOAT), TriggerMode.Kind.NONE)
	while _block(PLANTER).cell().x > -11 and get_failures().is_empty():
		await _push_block(PLANTER, LEFT)
		await _follow(PLANTER, func() -> bool: return _over_box(PLANTER))
	await _follow(PLANTER, func() -> bool: return _block(PLANTER).cell().z == 17)
	assert_almost(_me().global_position.y, 1.0, 0.3, "still on the box after the falls")
	await _walk_to(Vector3(_me().global_position.x, 1, 18.6))
	await _berth_and_finish(PLANTER)


## 箱の役を入れ替える。筏は一人で滝へ流し、自分は東の戸口から階段を下りて先回りする。
func test_send_the_other_box_down_alone() -> void:
	await _drift_to_the_deck()
	await _sign_to_the_lamb()
	await _ready_the_sluices(URN, Vector3i(4, 12, -13), PLANTER)
	await wait_physics_frames(20)
	await _jump_across(Vector3(7.5, 12, -17.5), Vector3(7.5, 12, -14.8))
	await _come_within_reach(URN)
	await _lend(_block(URN), _slot_of(FLOAT), TriggerMode.Kind.NONE)
	while _block(URN).cell().x > -11 and get_failures().is_empty():
		await _come_within_reach(URN)
		await _push_block(URN, LEFT)
	assert_true(_door_open_for_good(), "the garden door stays open")
	await _down_the_stairs()
	await _walk_to(Vector3(-10.0, 1, 18.6))
	for i in 1800:
		if _block(URN).cell().z >= 16 and _block(URN).cell().y == 0:
			break
		await tree.physics_frame
	await _berth_and_finish(URN)


func _door_open_for_good() -> bool:
	return not _door_closed("garden_door")


func _down_the_stairs() -> void:
	await _route([Vector3(10.0, 12, -13.0), Vector3(17.5, 12, -12.5), Vector3(17.5, 12, -9.0)])
	await _route([Vector3(17.5, 1, 17.0), Vector3(17.5, 1, 19.0), Vector3(12.0, 1, 19.5)])


## 水門が閉じている間、筏は滝へ行けない。橋が無ければ子羊は渡れない。
func test_the_sluices_and_the_channel_hold() -> void:
	await _drift_to_the_deck()
	await _sign_to_the_lamb()
	await _walk_to(Vector3(6.5, 12, -13.0), 0.6)
	await _give_creature("lamb", [_slot_of(RIGHT), _slot_of(JUMP)])
	assert_false(await _wait_wish("lamb", 900), "no bridge, no crossing")
	await _recall_creature("lamb")
	_hand_off_ban(FORWARD, _creature("lamb"))
	await _come_within_reach(PLANTER)
	await _lend(_block(PLANTER), _slot_of(FLOAT), TriggerMode.Kind.NONE)
	while _block(PLANTER).cell().x > -11 and get_failures().is_empty():
		await _come_within_reach(PLANTER)
		await _push_block(PLANTER, LEFT)
	await wait_physics_frames(600)
	assert_lt(_block(PLANTER).global_position.z, -11.0, "held by the sluice")
	assert_almost(_block(PLANTER).global_position.y, 11.5, 0.05, "still up here")
	await _come_within_reach(PLANTER)
	await _recall_lent(PLANTER, FLOAT)
	assert_true(await _until_cell(PLANTER, Vector3i(-4, 12, -14)), "and it can be taken back")


## 「後ろ」が無くても詰まない: 行きすぎた箱は北の溝へ落とせばもどる。風船を上に残して落ちても、
## 世界ごと直前の控えに戻るので、風船は無くならない。
func test_no_step_is_final() -> void:
	await _drift_to_the_deck()
	await _sign_to_the_lamb()
	await _float_a_bridge(PLANTER)
	await _stone_over(URN)
	while _block(URN).cell().z > -29 and get_failures().is_empty():
		await _come_within_reach(URN)
		await _push_block(URN, FORWARD)
	assert_true(await _until_cell(URN, Vector3i(4, 12, -13)), "the ditch sends it home")
	await _until_near(Vector3(3.5, 12, -16.5))
	for i in 600:
		if _me().global_position.y < 3.0:
			break
		await tree.physics_frame
	assert_true(await _landed_at_spawn(), "fell into the channel without the balloon")
	await _pick(Vector3(3.5, 1, 21.5), FLOAT)


func _until_near(water: Vector3) -> void:
	for i in 300:
		_face(water)
		_me().move_intent = Vector2(0, 1)
		if _me().global_position.y < 11.0:
			break
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO


func _landed_at_spawn() -> bool:
	for i in 600:
		if _me().is_on_floor() and _me().global_position.z > 18.0:
			return true
		await tree.physics_frame
	return false


func _over_box(key: String) -> bool:
	var d := _block(key).global_position - _me().global_position
	return Vector2(d.x, d.z).length() < 0.25
