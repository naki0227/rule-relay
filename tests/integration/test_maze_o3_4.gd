extends "res://tests/integration/greenhouse_play.gd"
## 凍った池（O3-4・ソロ）の立体迷路。真上に重なった二枚の氷の間を、軽い箱は風で昇り、おもりの箱は落ちる。
## 十七手の読みを、操作だけで通す。

const FROST := "frost_box"
const MOON := "moon_box"
## 下の池のふち（中庭）と、上の氷のふち（回廊）に立つ所。
const COURT: Array[Vector3] = [
	Vector3(-2.4, 0, -7.6),
	Vector3(0.5, 0, -7.6),
	Vector3(2.2, 0, -7.6),
	Vector3(4.5, 0, -7.8),
	Vector3(4.5, 0, -5.6),
	Vector3(3.6, 0, -5.0),
	Vector3(3.6, 0, -3.5),
	Vector3(3.6, 0, -1.6),
	Vector3(4.5, 0, -0.8),
	Vector3(4.5, 0, 1.6),
	Vector3(2.6, 0, 1.6),
	Vector3(2.0, 0, 0.7),
	Vector3(0.5, 0, 0.7),
	Vector3(-2.4, 0, 0.7),
]
const DECK: Array[Vector3] = [
	Vector3(-2.4, 11, -7.4),
	Vector3(0.5, 11, -7.4),
	Vector3(3.6, 11, -7.4),
	Vector3(3.6, 11, -3.5),
	Vector3(3.6, 11, 0.6),
	Vector3(0.5, 11, 0.6),
	Vector3(-2.4, 11, 0.6),
]


func _low(x: int, z: int) -> Vector3i:
	return Vector3i(x - 3, -5, z - 6)


func _high(x: int, z: int) -> Vector3i:
	return Vector3i(x - 3, 6, z - 6)


## おもりはかばんに入れて、川を泳いで中庭へ。
func _swim_over() -> void:
	await _enter("o3_4")
	await _pick(Vector3(-4.5, 0, 20.5), SWIM)
	await _pick(Vector3(5.5, 0, 20.5), HEAVY)
	_to_inventory(HEAVY)
	await _walk_to(Vector3(-6.5, 0, 18.7))
	for i in 1500:
		_face(Vector3(_me().global_position.x, 0, 0.0))
		_me().move_intent = Vector2(0, 1)
		if _me().global_position.z < 8.7:
			w.press_action(JUMP)
		if _me().is_on_floor() and _me().global_position.z < 7.6:
			break
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_lt(_me().global_position.z, 7.8, "swam across")


## 池へ下りて霜の箱の札を取り、風に乗って上の氷へ。
func _fetch_the_sign() -> void:
	await _walk_to(Vector3(4.2, 0, 1.4))
	await _walk_to(Vector3(0.5, 0, 0.6))
	await _over_ice(Vector3(0.5, -5, -4.0))
	await _take_sign(FROST)
	assert_true(w.ledger.player_prohibited(BACK, _me().player_id), "the sign is mine")


## 風の口から上の氷へ、西の水路を泳いで台へ、石段で回廊へ。
func _up_the_vent() -> void:
	for i in 900:
		if _me().global_position.y > 6.0:
			break
		_face(Vector3(-1.5, 0, -4.5))
		_me().move_intent = Vector2(0, 1)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_gt(_me().global_position.y, 5.9, "rode the wind up")


func _out_by_the_canal() -> void:
	for i in 1500:
		var at := _me().global_position
		if at.x < -13.2 and _me().is_on_floor():
			break
		_face(Vector3(-20.0, 0, -3.5) if at.x < -3.4 else Vector3(-3.5, 0, -3.5))
		_me().move_intent = Vector2(0, 1)
		if at.x < -11.0 and at.x > -13.0:
			w.press_action(JUMP)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_lt(_me().global_position.x, -13.0, "out by the canal")


func _down_to_the_court() -> void:
	await _route([Vector3(-13.6, 6, -8.0), Vector3(-3.0, 11, -8.0), Vector3(3.5, 11, -8.5)])
	await _route([Vector3(8.0, 0, -9.0)])


## 立つ所を順にまわり、見えたら投げて押す。cell で止まるか確かめる。
func _slide_box(
	key: String, action: RuleAction.Kind, cell: Vector3i, stands: Array[Vector3]
) -> void:
	assert_true(
		await _lend_from_rim(_block(key), _slot_of(action), SHOT, _along(stands)), "saw %s" % key
	)
	w.press_action(action)
	await wait_physics_frames(10)
	await _stops_at(key, cell)


func _park_the_sign() -> void:
	await _down_to_the_court()
	await _walk_to(_creature("bunny").global_position, 1.6)
	_hand_off_ban(BACK, _creature("bunny"))


func _fired(key: String, action: RuleAction.Kind, cell: Vector3i) -> void:
	w.press_action(action)
	await wait_physics_frames(10)
	await _stops_at(key, cell)


## ふち ring（一筆書き）を、いまいる所の近くから終わりまで行き、始めまで戻る順。
func _along(ring: Array[Vector3]) -> Array[Vector3]:
	var here := 0
	for i in ring.size():
		if (
			_me().global_position.distance_to(ring[i])
			< _me().global_position.distance_to(ring[here])
		):
			here = i
	var tour := ring.slice(here)
	for i in range(ring.size() - 2, -1, -1):
		tour.append(ring[i])
	return tour


func _load(key: String, action: RuleAction.Kind, stands: Array[Vector3]) -> void:
	assert_true(
		await _lend_from_rim(_block(key), _slot_of(action), SHOT, _along(stands)), "saw %s" % key
	)


## 中庭から、霜の箱を風で上の氷へ昇らせて脇へどかし、月の箱には「右」を貸したまま先に上へ行く。
## 回廊に着いてから月の箱を動かすと、それも風に乗って昇ってくる。
func _frost_first() -> void:
	await _load(FROST, RIGHT, COURT)
	await _slide_box(FROST, BACK, _high(1, 1), COURT)
	await _fired(FROST, RIGHT, _high(2, 1))
	await _slide_box(MOON, BACK, _low(0, 1), COURT)
	await _load(MOON, RIGHT, COURT)
	await _over_ice(Vector3(1.0, -5, -3.0))
	await _up_the_vent()
	await _to_the_deck()
	await _fired(MOON, RIGHT, _high(1, 1))


## 月の箱が風の口をふさいでいるので、下から昇って、触って横へどける。
func _moon_first() -> void:
	await _slide_box(MOON, BACK, _low(0, 1), COURT)
	await _slide_box(MOON, RIGHT, _high(1, 1), COURT)
	await _load(FROST, BACK, COURT)
	await _over_ice(Vector3(1.0, -5, -3.0))
	for i in 600:
		if w.is_within_reach(_block(MOON)):
			break
		_face(Vector3(-1.5, 0, -4.5))
		_me().move_intent = Vector2(0, 1)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	await _lend(_block(MOON), _slot_of(RIGHT), SHOT)
	await _fired(MOON, RIGHT, _high(2, 1))
	await _up_the_vent()
	await _to_the_deck()
	await _fired(FROST, BACK, _high(1, 1))


func _to_the_deck() -> void:
	await _out_by_the_canal()
	await _route([Vector3(-13.6, 6, -8.0), Vector3(-3.0, 11, -8.0)])


## 回廊から: plug を上の板へ、sinker は風の口へ戻しておもりを貸し、下へ落とす。
func _pin_one_drop_the_other(plug: String, sinker: String) -> void:
	await _slide_box(plug, RIGHT, _high(5, 1), DECK)
	await _slide_box(sinker, RIGHT, _high(2, 1), DECK)
	await _slide_box(plug, LEFT, _high(3, 1), DECK)
	assert_true(_plate_pressed("rink_plate"))
	await _slide_box(sinker, LEFT, _high(1, 1), DECK)
	_to_hotbar(HEAVY)
	var slot := _slot_of(HEAVY)
	var stands := _along(DECK)
	assert_true(await _lend_from_rim(_block(sinker), slot, TriggerMode.Kind.NONE, stands))
	await _stops_at(sinker, _low(1, 1))
	await _route([Vector3(3.5, 11, -8.5), Vector3(8.0, 0, -9.0), Vector3(4.5, 0, -7.8)])


func _bunny_home() -> void:
	assert_true(await _wait_door("nest_gate", false), "the heavy box opened the nest garden")
	await _walk_to(Vector3(8.0, 0, -9.0))
	await _walk_to(_creature("bunny").global_position, 1.6)
	await _give_creature("bunny", [_slot_of(RIGHT), _slot_of(JUMP)])
	assert_true(await _wait_wish("bunny"), "the bunny is home")
	await _route([Vector3(-0.5, 0, -12.5), Vector3(-0.5, 0, -17.5), Vector3(3.5, 0, -18.2)])
	await _recall_creature("bunny")
	_hand_off_ban(BACK, _creature("bunny"))


func _to_the_flag() -> void:
	await _route([Vector3(-0.5, 0, -17.5), Vector3(-0.5, 0, -12.5), Vector3(-2.4, 0, -7.6)])
	await _over_ice(Vector3(-1.5, -5, -5.5))
	await _up_the_vent()
	await _out_by_the_canal()
	await _route([Vector3(-13.6, 6, -8.0), Vector3(-3.0, 11, -8.0), Vector3(5.0, 11, -8.0)])
	await _route([Vector3(5.0, 11, -3.0), Vector3(12.6, 11, -3.0)])
	await _walk_into_goal()
	assert_true(await _cleared())


func _start() -> void:
	await _swim_over()
	await _fetch_the_sign()
	await _up_the_vent()
	await _out_by_the_canal()
	await _park_the_sign()
	await _slide_box(MOON, LEFT, _low(0, 0), COURT)
	await _slide_box(FROST, LEFT, _low(1, 0), COURT)


func test_the_frost_box_stays_up() -> void:
	await _start()
	await _frost_first()
	await _pin_one_drop_the_other(FROST, MOON)
	await _slide_box(MOON, BACK, _low(1, 5), COURT)
	await _slide_box(MOON, LEFT, _low(0, 5), COURT)
	await _slide_box(MOON, FORWARD, _low(0, 3), COURT)
	await _slide_box(MOON, RIGHT, _low(2, 3), COURT)
	assert_true(_plate_pressed("pit_plate"))
	await _bunny_home()
	await _to_the_flag()


func test_the_moon_box_stays_up() -> void:
	await _start()
	await _moon_first()
	await _pin_one_drop_the_other(MOON, FROST)
	await _slide_box(FROST, BACK, _low(1, 5), COURT)
	await _slide_box(FROST, LEFT, _low(0, 5), COURT)
	await _slide_box(FROST, FORWARD, _low(0, 3), COURT)
	await _slide_box(FROST, RIGHT, _low(2, 3), COURT)
	assert_true(_plate_pressed("pit_plate"))
	await _bunny_home()
	await _to_the_flag()


## おもりを手もとに持つと風に乗れない。かばんへしまえば乗れる。おもりを持った自分が下の板に乗れば
## 巣の戸は開くが、旗の手前の戸は、自分が離れれば閉じる。
func test_the_weight_decides_who_rises() -> void:
	await _swim_over()
	await _fetch_the_sign()
	_to_hotbar(HEAVY)
	await _over_ice(Vector3(-1.5, -5, -4.5))
	await wait_physics_frames(240)
	assert_lt(_me().global_position.y, -3.0, "too heavy for the wind")
	await _over_ice(Vector3(-0.5, -5, -2.5))
	assert_true(await _wait_door("nest_gate", false), "heavy enough for the plate")
	_to_inventory(HEAVY)
	assert_true(await _wait_door("nest_gate", true), "and light again")
	await _up_the_vent()
	assert_true(_door_closed("flag_gate") and _door_closed("flag_gate_2"))


## 上の氷の口から水路へすべり出た箱は、沈んで下の家へ戻る。おもりは手もとへ返る。
func test_no_step_is_final() -> void:
	await _start()
	await _frost_first()
	await _slide_box(MOON, BACK, _high(1, 2), DECK)
	await _slide_box(MOON, LEFT, _high(-1, 2), DECK)
	_to_hotbar(HEAVY)
	var stands := _along(DECK)
	assert_true(await _lend_from_rim(_block(MOON), _slot_of(HEAVY), TriggerMode.Kind.NONE, stands))
	await _load(MOON, LEFT, DECK)
	w.press_action(LEFT)
	assert_true(await _until_cell(MOON, _low(3, 0)), "sank, and is back in the pond")
	assert_ne(_slot_at_hand(HEAVY), -1, "the weight is back in hand")
