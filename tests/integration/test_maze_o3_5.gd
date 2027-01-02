extends "res://tests/integration/greenhouse_play.gd"
## 大温室（O3-5・ソロ）の立体迷路。塔のまん中の池で、片方の箱に重い板と水門の板を行き来させ、もう片方を
## 水路へ出して生き物の橋にする。札は、もう動かないものへ預けていく。

const ANVIL := "anvil"
const LANTERN := "lantern"
const DOCK := Vector3i(4, 5, 7)
## 池のふち（高さ 10）を、南の中ほどから時計まわりに一周する。
const RING: Array[Vector3] = [
	Vector3(0.5, 10, 4.4),
	Vector3(-3.4, 10, 4.4),
	Vector3(-3.5, 10, 1.6),
	Vector3(-3.5, 10, -1.5),
	Vector3(-3.4, 10, -3.6),
	Vector3(-0.5, 10, -3.6),
	Vector3(3.4, 10, -3.6),
	Vector3(3.5, 10, -1.6),
	Vector3(3.5, 10, 0.6),
	Vector3(3.4, 10, 4.4),
	Vector3(0.5, 10, 4.4),
]


## 盤のマス（全探索と同じ番号）を、世界のセルに直す。
func _at(x: int, z: int) -> Vector3i:
	return Vector3i(x - 3, 6, z - 3)


## 堀を泳いで庭へ。おもりはかばんに入れる。
func _swim_the_moat() -> void:
	await _enter("o3_5")
	await _pick(Vector3(-3.5, 0, 24.5), SWIM)
	await _pick(Vector3(4.5, 0, 24.5), HEAVY)
	_to_inventory(HEAVY)
	await _walk_to(Vector3(1.5, 0, 20.6))
	for i in 1500:
		_face(Vector3(_me().global_position.x, 0, 0))
		_me().move_intent = Vector2(0, 1)
		if _me().global_position.z < 14.8:
			w.press_action(JUMP)
		if _me().is_on_floor() and _me().global_position.z < 13.6:
			break
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_lt(_me().global_position.z, 13.8, "swam across")


func _up_the_front_stairs() -> void:
	await _route([Vector3(12.0, 0, 12.5), Vector3(11.5, 0, 11.5), Vector3(-4.0, 7, 11.5)])
	await _hop(Vector3(-3.0, 7, 10.4), Vector3(-3.0, 7, 7.5))


func _hop(from: Vector3, to: Vector3) -> void:
	await _walk_to(from, 0.3)
	await wait_physics_frames(20)
	await _jump_across(from, to)


func _up_to_the_rim() -> void:
	await _route([Vector3(2.8, 7, 7.0), Vector3(3.0, 8, 5.5), Vector3(-1.0, 10, 5.5)])
	await _walk_to(Vector3(0.5, 10, 4.4))


## 池へ下りて灯りの箱の札を取り、西の口から水路に乗って、中の床へ上がる。札は長老うさぎへ。
func _move_the_sign_to_the_elder() -> void:
	await _walk_to(Vector3(-0.8, 10, 4.4))
	await _over_ice(Vector3(-1.5, 6, 0.5))
	await _take_sign(LANTERN)
	await _out_by_the_spillway()
	await _walk_to(_creature("elder").global_position, 1.8)
	_hand_off_ban(RIGHT, _creature("elder"))


func _out_by_the_spillway() -> void:
	await _over_ice(Vector3(-1.5, 6, -0.7))
	await _over_ice(Vector3(-1.5, 6, -2.5))
	for i in 1200:
		var at := _me().global_position
		if at.x > -3.8 and at.z > 4.8 and _me().is_on_floor():
			break
		var out := at.x < -4.2 and at.z > 5.2
		_face(Vector3(0, 0, at.z) if out or at.z > 5.2 else Vector3(-9, 0, -2.5))
		_me().move_intent = Vector2(0, 1)
		if out:
			w.press_action(JUMP)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_gt(_me().global_position.y, 6.9, "out by the west spillway")


## おもりを取り返しに池へ下り、西の口からまたふちへ戻る。
func _take_the_weight_back(key: String) -> void:
	await _round_to_the_south()
	await _walk_to(Vector3(-0.8, 10, 4.4))
	await _over_ice(Vector3(-0.5, 6, 0.5))
	await _over_ice(Vector3(1.6, 6, -0.6))
	var box := _block(key)
	assert_true(w.is_within_reach(box), "near %s" % key)
	w.interact(box)
	await wait_physics_frames(4)
	assert_ne(_slot_at_hand(HEAVY), -1, "the weight is back")
	_to_inventory(HEAVY)
	_to_hotbar(SWIM)
	await _out_by_the_spillway()
	_to_inventory(SWIM)
	await _up_to_the_rim()


## 池のふちを、近いほうの回りで南の石段の上まで歩く。
func _round_to_the_south() -> void:
	var here := 0
	for i in RING.size():
		var near := _me().global_position.distance_to(RING[here])
		if _me().global_position.distance_to(RING[i]) < near:
			here = i
	var toward := 1 if here > RING.size() / 2 else -1
	while here > 0 and here < RING.size():
		await _walk_to(RING[here], 0.3)
		here += toward
	await _walk_to(RING[0], 0.3)


func _start() -> void:
	await _swim_the_moat()
	await _up_the_front_stairs()
	await _up_to_the_rim()
	await _move_the_sign_to_the_elder()
	await _up_to_the_rim()


## 重い板に箱がのっているうちに、東の踊り場の小部屋から「浮く」を取り、池のふちの北へ飛び降りる。
func _fetch_the_balloon() -> void:
	assert_true(await _wait_door("float_gate", false), "the heavy box opened the glass room")
	await _down_to_the_middle()
	await _hop(Vector3(3.2, 7, 7.0), Vector3(6.2, 7, 7.0))
	await _route([Vector3(10.8, 7, 4.0), Vector3(10.8, 11, -6.5), Vector3(11.0, 11, -8.0)])
	_to_inventory(SWIM)
	await _pick(Vector3(10.5, 11, -11.5), FLOAT)
	await _route([Vector3(11.0, 11, -7.5), Vector3(8.0, 11, -6.5)])
	await _hop(Vector3(6.6, 11, -5.5), Vector3(2.5, 10, -5.5))
	await _walk_to(Vector3(-0.5, 10, -3.6))


func _down_to_the_middle() -> void:
	await _round_to_the_south()
	await _route([Vector3(-1.0, 10, 5.5), Vector3(2.8, 8, 5.5), Vector3(2.8, 7, 7.0)])


func _weigh_down(key: String) -> void:
	_to_hotbar(HEAVY)
	var none := TriggerMode.Kind.NONE
	assert_true(await _lend_from_rim(_block(key), _slot_of(HEAVY), none, _along(RING)))
	await wait_physics_frames(20)
	assert_true(_plate_pressed("weight_plate") or _plate_pressed("sluice_plate"))


func _blow_up(key: String) -> void:
	var none := TriggerMode.Kind.NONE
	assert_true(await _lend_from_rim(_block(key), _slot_of(FLOAT), none, _along(RING)))


## 橋がかかったら、長老の「跳ぶな」は自分が引き受け、庭から風に乗って、跳ばずに北の踊り場へ上がる。
## 上から長老へ、跳ぶ力、進む力の順に投げる。
func _elder_home() -> void:
	await _down_to_the_middle()
	await _walk_to(Vector3(2.5, 7, 7.0))
	await _take_both_signs()
	await _ride_the_garden_wind()
	await _throw_to_the_elder()
	var elder := _creature("elder")
	assert_true(await _wait_wish("elder", 3600), "the elder is home (%s)" % elder.global_position)
	await _walk_to(Vector3(-6.4, 15, -8.0))
	await _recall_creature("elder")
	_hand_off_ban(RIGHT, elder)
	_hand_off_ban(JUMP, elder)


func _take_both_signs() -> void:
	var elder := _creature("elder")
	await _walk_to(elder.global_position, 1.8)
	_to_inventory(BACK)
	w.interact(elder)
	await wait_physics_frames(4)
	assert_true(w.ledger.player_prohibited(JUMP, _me().player_id), "I cannot jump now")
	_hand_off_ban(RIGHT, elder)


func _ride_the_garden_wind() -> void:
	await _walk_to(Vector3(0.5, 7, 8.7))
	await _walk_to(Vector3(-0.5, 0, 9.5))
	await _route([Vector3(-6.6, 0, 9.5), Vector3(-6.6, 0, -8.8)])
	for i in 1500:
		var at := _me().global_position
		if at.y > 14.9 and _me().is_on_floor():
			break
		_face(Vector3(-4.0, 0, -10.0) if at.y < 15.0 else Vector3(-1.5, 0, -10.0))
		_me().move_intent = Vector2(0, 1)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_gt(_me().global_position.y, 14.9, "up without a jump")


func _throw_to_the_elder() -> void:
	var none := TriggerMode.Kind.NONE
	var elder := _creature("elder")
	var stands: Array[Vector3] = [Vector3(-1.5, 15, -7.5), Vector3(-3.5, 15, -7.5)]
	assert_true(await _lend_from_rim(elder, _slot_of(JUMP), none, stands), "from above")
	assert_true(await _lend_from_rim(elder, _slot_of(FORWARD), none, stands), "from above")


func _to_the_flag() -> void:
	assert_true(await _wait_door("flag_gate", false), "the heavy box is back on its plate")
	await _route([Vector3(-8.5, 15, -7.0)])
	for i in 900:
		var at := _me().global_position
		if at.z > -5.4 and _me().is_on_floor():
			break
		_face(Vector3(-11.0, 0, -7.0) if at.y < 20.0 else Vector3(-11.0, 0, 0))
		_me().move_intent = Vector2(0, 1)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_gt(_me().global_position.y, 19.9, "rode the wind up the glass tube")
	await _walk_to(Vector3(-10.5, 13, 3.8))
	await _walk_into_goal()
	assert_true(await _cleared())


## 水門があいている間に、raft へ「浮く」と「右」を貸して、東の船着き場まで流す。
func _launch(raft: String) -> void:
	assert_true(await _wait_door("sluice", false), "the sluice is open")
	await _blow_up(raft)
	await _load(raft, RIGHT, RING)
	w.press_action(RIGHT)
	assert_true(await _until_cell(raft, DOCK), "%s is a raft at the dock" % raft)


func test_the_anvil_is_the_bridge() -> void:
	await _start()
	await _slide_box(ANVIL, RIGHT, _at(3, 4), RING)
	await _slide_box(ANVIL, FORWARD, _at(3, 1), RING)
	await _slide_box(ANVIL, LEFT, _at(0, 1), RING)
	await _slide_box(LANTERN, RIGHT, _at(5, 2), RING)
	await _slide_box(LANTERN, FORWARD, _at(5, 0), RING)
	await _slide_box(LANTERN, LEFT, _at(4, 0), RING)
	await _slide_box(LANTERN, BACK, _at(4, 3), RING)
	await _weigh_down(ANVIL)
	await _fetch_the_balloon()
	await _slide_box(ANVIL, RIGHT, _at(5, 1), RING)
	await _slide_box(ANVIL, BACK, _at(5, 5), RING)
	await _slide_box(LANTERN, RIGHT, _at(5, 3), RING)
	await _slide_box(ANVIL, FORWARD, _at(5, 4), RING)
	await _slide_box(LANTERN, LEFT, _at(1, 3), RING)
	await _slide_box(LANTERN, BACK, _at(1, 5), RING)
	await _slide_box(LANTERN, RIGHT, _at(3, 5), RING)
	await _slide_box(LANTERN, BACK, _at(3, 6), RING)
	await _take_the_weight_back(ANVIL)
	await _weigh_down(LANTERN)
	await _launch(ANVIL)
	await _slide_box(LANTERN, FORWARD, _at(3, 1), RING)
	await _slide_box(LANTERN, LEFT, _at(0, 1), RING)
	await _elder_home()
	await _to_the_flag()


func test_the_lantern_is_the_bridge() -> void:
	await _start()
	await _slide_box(ANVIL, RIGHT, _at(3, 4), RING)
	await _slide_box(ANVIL, FORWARD, _at(3, 1), RING)
	await _slide_box(ANVIL, LEFT, _at(0, 1), RING)
	await _slide_box(LANTERN, RIGHT, _at(5, 2), RING)
	await _weigh_down(ANVIL)
	await _fetch_the_balloon()
	await _slide_box(ANVIL, BACK, _at(0, 2), RING)
	await _slide_box(ANVIL, RIGHT, _at(4, 2), RING)
	await _slide_box(ANVIL, BACK, _at(4, 3), RING)
	await _slide_box(LANTERN, BACK, _at(5, 5), RING)
	await _slide_box(ANVIL, RIGHT, _at(5, 3), RING)
	await _slide_box(LANTERN, FORWARD, _at(5, 4), RING)
	await _slide_box(ANVIL, LEFT, _at(1, 3), RING)
	await _slide_box(ANVIL, BACK, _at(1, 5), RING)
	await _slide_box(ANVIL, RIGHT, _at(3, 5), RING)
	await _slide_box(ANVIL, BACK, _at(3, 6), RING)
	await _launch(LANTERN)
	await _slide_box(ANVIL, FORWARD, _at(3, 1), RING)
	await _slide_box(ANVIL, LEFT, _at(0, 1), RING)
	await _elder_home()
	await _to_the_flag()


## 筏がなければ、長老に跳ぶ力を貸しても中の床と池のふちから出られない。戸はどちらも閉じている。
func test_the_elder_needs_the_raft() -> void:
	await _start()
	assert_true(_door_closed("float_gate") and _door_closed("flag_gate"))
	await _down_to_the_middle()
	var elder := _creature("elder")
	await _walk_to(elder.global_position, 1.8)
	w.interact(elder)
	await wait_physics_frames(4)
	await _walk_to(Vector3(2.0, 7, 7.5))
	await _lend(elder, _slot_of(JUMP), TriggerMode.Kind.NONE)
	await _lend(elder, _slot_of(FORWARD), TriggerMode.Kind.NONE)
	for i in 900:
		await tree.physics_frame
		if elder.global_position.x > 4.9 or elder.global_position.y < 5.9:
			break
	assert_lt(absf(elder.global_position.x), 4.2, "still on the middle deck or the rim")
	assert_gt(elder.global_position.y, 5.9, "and did not fall")


## 堀に落ちても、跳ばずに庭へ上がれる（庭からは風で上へ戻れる）。
func test_out_of_the_moat_without_a_jump() -> void:
	await _start()
	await _down_to_the_middle()
	await _walk_to(Vector3(0.5, 7, 8.7))
	await _walk_to(Vector3(-0.5, 0, 9.5))
	await _walk_to(Vector3(-13.0, 0, 9.5))
	for i in 60:
		_face(Vector3(-20, 0, 9.5))
		_me().move_intent = Vector2(0, 1)
		await tree.physics_frame
	assert_lt(_me().global_position.x, -14.0, "swimming")
	for i in 3000:
		var at := _me().global_position
		if at.x > -12.0 and at.x < 12.0 and absf(at.z) < 12.0:
			break
		# 流れに乗って塔のまわりを回り、西の船着き場の前で東へ泳ぐ
		var out := Vector3(at.x, 0, at.z)
		if at.x < -11.9 and at.z < 13.0:
			out += Vector3(5, 0, 0) if at.z > 3.8 and at.z < 9.0 else Vector3(-14.4 - at.x, 0, 1)
		elif at.z > 13.0:
			out += Vector3(5, 0, 0)
		elif at.x > 13.0:
			out += Vector3(0, 0, -5)
		else:
			out += Vector3(-5, 0, 0)
		_face(out)
		_me().move_intent = Vector2(0, 1)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	await wait_physics_frames(20)
	assert_gt(_me().global_position.x, -12.3, "out of the moat (%s)" % _me().global_position)
	assert_true(_me().is_on_floor())


## 「浮く」を貸した箱が西の口から出ても、庭へ落ちるだけ。取り返して堀へ押せば、沈んで池へ戻る。
func test_a_box_out_of_the_wrong_mouth_comes_home() -> void:
	await _start()
	await _slide_box(LANTERN, FORWARD, _at(0, 0), RING)
	await _load(LANTERN, LEFT, RING)
	w.press_action(LEFT)
	await wait_physics_frames(30)
	assert_true(await _until_cell(LANTERN, _at(0, 2)), "sank, and is back in the pond")


## 「浮く」を貸した箱が西の口から出ると、水路の先から庭へ落ちる。力を取り返して堀へ押せば、沈んで池へ戻る。
func test_a_raft_out_of_the_wrong_mouth_comes_home() -> void:
	await _start()
	await _slide_box(ANVIL, RIGHT, _at(3, 4), RING)
	await _slide_box(ANVIL, FORWARD, _at(3, 1), RING)
	await _slide_box(LANTERN, FORWARD, _at(0, 0), RING)
	await _slide_box(ANVIL, LEFT, _at(0, 1), RING)
	await _weigh_down(ANVIL)
	await _fetch_the_balloon()
	await _blow_up(LANTERN)
	await _load(LANTERN, LEFT, RING)
	w.press_action(LEFT)
	assert_true(await _until_cell(LANTERN, Vector3i(-5, 0, 9)), "over the fall, into the garden")
	await _down_to_the_middle()
	await _walk_to(Vector3(0.5, 7, 8.7))
	await _walk_to(Vector3(-3.0, 0, 9.5))
	w.interact(_block(LANTERN))
	for i in 9:
		await _lend(_block(LANTERN), _slot_of(LEFT), SHOT)
		await _fire(LEFT)
		await _walk_to(Vector3(maxf(_block(LANTERN).global_position.x + 2.0, -12.0), 0, 9.5))
	assert_true(await _until_cell(LANTERN, _at(0, 2)), "sank, and is back in the pond")
