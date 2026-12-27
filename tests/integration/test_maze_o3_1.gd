extends "res://tests/integration/greenhouse_play.gd"
## 氷の温室（O3-1・ソロ）の立体迷路。七手の氷を解き、上の氷の棚から箱を柱の頭へ落とす道と、
## まちがえて下の氷へ落とした箱を、もう一つの箱を踏み台にして上げる道を、操作だけで通す。

const SEED := "seed_box"
const BULB := "bulb_box"
## 池のふちを一筆書きにした道（西の北 → 南 → 東の北）の、曲がり角。
const RIM: Array[Vector3] = [
	Vector3(-4.6, 5, -2.5),
	Vector3(-4.6, 5, 0.5),
	Vector3(-4.6, 5, 4.7),
	Vector3(-1.5, 5, 4.7),
	Vector3(1.5, 5, 4.7),
	Vector3(4.7, 5, 4.7),
	Vector3(4.7, 5, 1.5),
	Vector3(4.7, 5, -2.0),
]
const SHELF_STANDS: Array[Vector2] = [
	Vector2(0.7, -8.5),
	Vector2(0.7, -6.0),
	Vector2(-1.5, -8.5),
	Vector2(-1.5, -5.6),
	Vector2(4.8, -8.5)
]


func _pond(at: Vector2i, y := 0) -> Vector3i:
	return Vector3i(at.x - 3, y, at.y - 3)


func _rim_index() -> int:
	var best := 0
	for i in RIM.size():
		if _me().global_position.distance_to(RIM[i]) < _me().global_position.distance_to(RIM[best]):
			best = i
	return best


## ふちを歩いて、見える所から投げて押す。
func _push_on_pond(key: String, action: RuleAction.Kind, cell: Vector3i) -> void:
	await _rim_lend(key, _slot_of(action), SHOT)
	w.press_action(action)
	await wait_physics_frames(10)
	await _stops_at(key, cell)


func _rim_lend(key: String, slot: int, mode: TriggerMode.Kind) -> void:
	var here := _rim_index()
	var tour: Array[Vector3] = [RIM[here]]
	var toward := 1 if here < RIM.size() / 2 else -1
	for i in range(1, RIM.size()):
		var at := here + i * toward
		if at >= 0 and at < RIM.size():
			tour.append(RIM[at])
	for i in range(RIM.size()):
		var at := here - i * toward
		if at >= 0 and at < RIM.size():
			tour.append(RIM[at])
	assert_true(await _lend_from_rim(_block(key), slot, mode, tour), "%s from the rim" % key)


func _to_the_garden() -> void:
	await _enter("o3_1")
	await _route([Vector3(0.5, 11, 16.5), Vector3(9.5, 11, 14.5), Vector3(12.5, 11, 12.5)])
	await _route([Vector3(12.5, 5, -1.0), Vector3(9.8, 5, -0.5), Vector3(9.8, 5, 4.6)])


func _garden_to_pond_shore() -> void:
	await _route([Vector3(5.0, 5, 5.5), Vector3(-10.9, 5, 5.5), Vector3(-10.9, 5, 16.5)])
	await _route([Vector3(-12.5, 5, 16.6), Vector3(-12.5, 0, 4.5), Vector3(-10.5, 0, 3.0)])
	await wait_physics_frames(20)
	await _jump_across(Vector3(-9.4, 0, 2.5), Vector3(-5.5, 0, 2.5))


func _pond_shore_to_garden() -> void:
	await wait_physics_frames(20)
	await _jump_across(Vector3(-5.6, 0, 2.5), Vector3(-10.0, 0, 2.5))
	await _route([Vector3(-12.5, 0, 4.5), Vector3(-12.5, 5, 16.6), Vector3(-10.9, 5, 16.5)])
	await _route([Vector3(-10.9, 5, 5.5), Vector3(-4.6, 5, 4.7)])


## 氷の上を歩いて箱の札を取り、岸へ戻る。
func _fetch_sign(key: String) -> void:
	await _come_within_reach(key)
	await _take_sign(key)
	await _over_ice(Vector3(-2.5, 0, 1.5))
	await _over_ice(Vector3(-5.0, 0, 2.5))


func _over_ice(at: Vector3) -> void:
	for i in 900:
		var flat := _face(at)
		if flat.length() < 0.5:
			break
		_me().move_intent = Vector2(0, 1) if _me().velocity.length() < 2.0 else Vector2.ZERO
		if i % 40 == 39 and _me().velocity.length() < 0.3:
			w.press_action(JUMP)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	await wait_physics_frames(10)


## 札を箱から外し、回廊の見晴らし台から、棚の上のもう一つの箱へ投げて預ける。
func _park_sign_on_the_shelf() -> void:
	await _to_the_garden()
	await _garden_to_pond_shore()
	await _over_ice(Vector3(-1.5, 0, 1.5))
	await _fetch_sign(SEED)
	assert_true(w.ledger.player_prohibited(LEFT, _me().player_id), "the sign came to me")
	await _pond_shore_to_garden()
	await _garden_to_lookout()
	await _throw_lend(_block(BULB), _ban_slot(LEFT), TriggerMode.Kind.NONE)
	assert_false(w.ledger.player_prohibited(LEFT, _me().player_id), "parked on the shelf")


func _garden_to_lookout() -> void:
	await _route(
		[Vector3(5.0, 5, 5.5), Vector3(9.8, 5, 4.6), Vector3(9.8, 5, -0.5), Vector3(12.5, 5, -1.0)]
	)
	await _route(
		[
			Vector3(12.5, 11, 12.5),
			Vector3(8.5, 11, 14.5),
			Vector3(1.5, 11, 14.5),
			Vector3(0.5, 11, 9.8)
		]
	)


func _lookout_to_garden() -> void:
	await _route(
		[
			Vector3(1.5, 11, 14.5),
			Vector3(8.5, 11, 14.5),
			Vector3(12.5, 11, 12.5),
			Vector3(12.5, 5, -1.0)
		]
	)
	await _route([Vector3(9.8, 5, -0.5), Vector3(9.8, 5, 4.6), Vector3(4.7, 5, 4.7)])


## 下の池の七手（S A S A W D W）で、箱を板の上に止める。
func _seven_moves() -> void:
	await _push_on_pond(SEED, BACK, _pond(Vector2i(5, 3)))
	await _push_on_pond(SEED, LEFT, _pond(Vector2i(3, 3)))
	await _push_on_pond(SEED, BACK, _pond(Vector2i(3, 6)))
	await _push_on_pond(SEED, LEFT, _pond(Vector2i(2, 6)))
	await _push_on_pond(SEED, FORWARD, _pond(Vector2i(2, 4)))
	await _push_on_pond(SEED, RIGHT, _pond(Vector2i(4, 4)))
	await _push_on_pond(SEED, FORWARD, _pond(Vector2i(4, 1)))
	assert_true(await _wait_door("root_gate", false), "the root gate opens")


## 開いた門から塔のらせんを上り、氷の棚の東の床へ。
func _up_to_the_shelf() -> void:
	await _garden_to_pond_shore()
	await wait_physics_frames(20)
	await _jump_across(Vector3(-5.6, 0, 2.5), Vector3(-10.0, 0, 2.5))
	await _route([Vector3(-15.5, 0, 2.5), Vector3(-15.5, 0, -16.5), Vector3(-4.5, 0, -16.5)])
	await _climb_spiral(Vector3(0.5, 0, -16.5), 3.0, 172.1 + 42.35, 42.35, Vector2i(1, 14))
	await _route([Vector3(5.0, 14, -12.5), Vector3(5.5, 14, -8.5)])


func _shelf(at: Vector2i) -> Vector3i:
	return Vector3i(at.x - 3, 14, at.y - 9)


## 棚の氷の上を歩き、箱が見える所から投げて押す。
func _push_on_shelf(key: String, action: RuleAction.Kind, cell: Vector3i) -> void:
	await _shelf_lend(_block(key), _slot_of(action), SHOT)
	w.press_action(action)
	await wait_physics_frames(10)
	await _stops_at(key, cell)


func _shelf_lend(target: Node3D, slot: int, mode: TriggerMode.Kind) -> void:
	if await _lend_from_rim(target, slot, mode, [_me().global_position]):
		return
	for at in SHELF_STANDS:
		if target.global_position.distance_to(Vector3(at.x, 14.5, at.y)) < 1.2:
			continue
		await _over_ice(Vector3(0.7, 14, -8.5))
		await _over_ice(Vector3(at.x, 14, at.y))
		if await _lend_from_rim(target, slot, mode, [_me().global_position]):
			return
	fail("no place on the shelf to throw from")


## 札を棚の箱から取り、下の池の板の上の箱へ投げ返す。
func _drop_the_sign_back() -> void:
	await _over_ice(Vector3(0.7, 14, -8.5))
	await _over_ice(Vector3(0.7, 14, -6.0))
	await _take_sign(BULB)
	await _over_ice(Vector3(0.7, 14, -8.5))
	await _over_ice(Vector3(5.0, 14, -8.5))
	await _walk_to(Vector3(9.0, 14, -7.0))
	assert_true(
		await _lend_from_rim(
			_block(SEED),
			_ban_slot(LEFT),
			TriggerMode.Kind.NONE,
			[Vector3(8.6, 14, -1.0), Vector3(8.5, 14, 0.8), Vector3(8.4, 14, -3.0)]
		)
	)
	await _route([Vector3(9.0, 14, -7.5), Vector3(5.0, 14, -8.5)])
	assert_false(w.ledger.player_prohibited(LEFT, _me().player_id), "the sign is on the lower box")


## 棚の九手（W D W A W A S D S）。最後に南のへりから、板の載った柱の真上へ落ちる。
func _nine_moves() -> void:
	await _push_on_shelf(BULB, FORWARD, _shelf(Vector2i(2, 3)))
	await _push_on_shelf(BULB, RIGHT, _shelf(Vector2i(5, 3)))
	await _push_on_shelf(BULB, FORWARD, _shelf(Vector2i(5, 2)))
	await _push_on_shelf(BULB, LEFT, _shelf(Vector2i(3, 2)))
	await _push_on_shelf(BULB, FORWARD, _shelf(Vector2i(3, 0)))
	await _push_on_shelf(BULB, LEFT, _shelf(Vector2i(0, 0)))
	await _push_on_shelf(BULB, BACK, _shelf(Vector2i(0, 1)))
	await _push_on_shelf(BULB, RIGHT, _shelf(Vector2i(4, 1)))
	await _push_on_shelf(BULB, BACK, _pond(Vector2i(4, 0), 3))
	assert_true(await _wait_door("sky_step_0", true), "the iron steps rise")


## 棚の東の口から回廊へ降り、西の階段と鉄の台を伝って旗へ。
func _to_the_flag() -> void:
	if _me().global_position.y > 13.0:
		await _over_ice(Vector3(0.7, 14, -8.5))
		await _over_ice(Vector3(5.0, 14, -8.5))
	if _me().global_position.y < 12.0 and _me().global_position.y > 10.0:
		await _route([Vector3(1.5, 11, 14.5), Vector3(8.5, 11, 14.5)])
	elif _me().global_position.y > 13.0:
		await _route([Vector3(11.0, 14, -7.5), Vector3(14.5, 11, -7.5), Vector3(17.0, 11, 0.5)])
	elif _me().global_position.y < 4.9:  # 池へ落ちても、岸から庭へ戻れる
		await _over_ice(Vector3(1.5, 0, -0.5))
		await _over_ice(Vector3(-2.5, 0, 1.5))
		await _over_ice(Vector3(-5.0, 0, 2.5))
		await _pond_shore_to_garden()
		await _garden_to_lookout()
		await _route([Vector3(1.5, 11, 14.5), Vector3(8.5, 11, 14.5)])
	else:  # 棚のへりから庭へすべり落ちても、庭から回廊へ上がれる
		await _route([Vector3(9.8, 5, -6.0), Vector3(12.5, 5, -1.0)])
	await _route([Vector3(12.5, 11, 12.5), Vector3(8.5, 11, 14.5), Vector3(0.5, 11, 16.5)])
	await _route([Vector3(-10.0, 11, 14.0), Vector3(-15.5, 11, 11.5), Vector3(-17.5, 11, 11.5)])
	await _route([Vector3(-17.5, 22, -13.0), Vector3(-17.6, 22, -12.5)])
	await wait_physics_frames(20)
	await _jump_across(Vector3(-17.4, 22, -12.5), Vector3(-13.0, 22, -12.5))
	await wait_physics_frames(20)
	await _jump_across(Vector3(-12.4, 22, -12.5), Vector3(-9.0, 22, -12.5))
	await wait_physics_frames(20)
	await _jump_across(Vector3(-8.4, 22, -12.5), Vector3(-5.0, 22, -12.5))
	await _walk_into_goal()
	assert_true(await _cleared())


## 関所: 見晴らし台からも庭からも、旗への台は沈んだまま。下の箱を岸へ出しても、水路で家へ戻る。
func test_gates_hold_without_both_boxes() -> void:
	await _to_the_garden()
	await _route([Vector3(12.5, 5, -1.0), Vector3(12.5, 11, 12.5), Vector3(8.5, 11, 14.5)])
	await _route([Vector3(0.5, 11, 16.5), Vector3(-10.0, 11, 14.0), Vector3(-15.5, 11, 11.5)])
	await _route([Vector3(-17.5, 11, 11.5), Vector3(-17.5, 22, -13.0), Vector3(-17.6, 22, -12.5)])
	assert_false(_door_closed("sky_step_0"), "the first iron step is down")
	await _walk_off(Vector3.RIGHT)
	assert_lt(_me().global_position.y, 12.0, "the gap is not jumped")


## 詰みなし: 池の外へ出した箱は水路に沈んで、もとの場所へ戻る。
func test_a_box_in_the_channel_comes_home() -> void:
	await _to_the_garden()
	await _garden_to_pond_shore()
	await _over_ice(Vector3(-1.5, 0, 1.5))
	await _fetch_sign(SEED)
	await _pond_shore_to_garden()
	await _garden_to_lookout()
	await _throw_lend(_block(BULB), _ban_slot(LEFT), TriggerMode.Kind.NONE)
	await _lookout_to_garden()
	await _push_on_pond(SEED, BACK, _pond(Vector2i(5, 3)))
	await _push_on_pond(SEED, LEFT, _pond(Vector2i(3, 3)))
	await _push_on_pond(SEED, BACK, _pond(Vector2i(3, 6)))
	await _push_on_pond(SEED, LEFT, _pond(Vector2i(2, 6)))
	await _push_on_pond(SEED, FORWARD, _pond(Vector2i(2, 4)))
	await _push_on_pond(SEED, LEFT, _pond(Vector2i(-1, 4)))
	await _garden_to_pond_shore()
	for i in 3:
		await _come_within_reach(SEED)
		await _push_block(SEED, LEFT)
	await _stops_at(SEED, _pond(Vector2i(5, 1)))


func test_drop_the_second_box_onto_the_stump() -> void:
	await _park_sign_on_the_shelf()
	await _lookout_to_garden()
	await _seven_moves()
	await _up_to_the_shelf()
	await _drop_the_sign_back()
	await _nine_moves()
	await _to_the_flag()


## 別の解き方: 上の箱をすぐ南へ落とす（柱の列ではない）。下の氷で板の箱の南に着け、板の箱を踏み台にして
## 柱の頭まで二段跳ばす。
func test_hop_the_second_box_over_the_first() -> void:
	await _park_sign_on_the_shelf()
	await _lookout_to_garden()
	await _seven_moves()
	await _up_to_the_shelf()
	await _drop_the_sign_back()
	await _push_on_shelf(BULB, BACK, _pond(Vector2i(2, 0)))
	assert_true(_door_closed("root_gate") == false, "the lower box still holds the gate")
	await _over_ice(Vector3(0.7, 14, -8.5))
	await _over_ice(Vector3(5.0, 14, -8.5))
	await _route([Vector3(9.8, 14, -7.5), Vector3(9.8, 14, 1.2)])
	await _walk_off(Vector3.BACK, 60)
	await _route([Vector3(9.8, 5, 4.6), Vector3(4.7, 5, 4.7)])
	await _push_on_pond(BULB, RIGHT, _pond(Vector2i(3, 0)))
	await _push_on_pond(BULB, BACK, _pond(Vector2i(3, 6)))
	await _push_on_pond(BULB, LEFT, _pond(Vector2i(2, 6)))
	await _push_on_pond(BULB, FORWARD, _pond(Vector2i(2, 4)))
	await _push_on_pond(BULB, RIGHT, _pond(Vector2i(4, 4)))
	await _push_on_pond(BULB, FORWARD, _pond(Vector2i(4, 2)))
	await _hop_north(1)
	await _hop_north(3)
	assert_eq(_block(BULB).cell(), _pond(Vector2i(4, 0), 3))
	assert_true(await _wait_door("sky_step_1", true), "the iron steps rise")
	await _route([Vector3(4.7, 5, 4.7)])
	await _garden_to_lookout()
	await _to_the_flag()


## 池のふちから跳ぶ力と前の力を投げて貸し、箱を一つ北の高い所へ跳び移らせる。
func _hop_north(height: int) -> void:
	await _rim_lend(BULB, _slot_of(JUMP), SHOT)
	await _rim_lend(BULB, _slot_of(FORWARD), SHOT)
	w.press_action(JUMP)
	await wait_physics_frames(18)
	w.press_action(FORWARD)
	await wait_physics_frames(90)
	assert_eq(_block(BULB).cell().y, height, "hopped")
