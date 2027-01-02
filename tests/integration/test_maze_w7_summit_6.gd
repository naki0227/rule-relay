extends "res://tests/integration/maze_play.gd"
## 頂の祭り（8-3・ソロ）の立体迷路。祭りの石を、客席から舞台の祭壇まで送り届ける。

const ID := World7Finale.SUMMIT_6
const GUEST := "festival_stone"
const FLOAT := RuleAction.Kind.FLOAT
const SWIM := RuleAction.Kind.SWIM
const SLUICE := Vector3i(-16, -1, 2)
const BEHIND := Vector3(0.0, -0.5, 1.6)


## 風船を付けて、客席から湖の岸へ落とし、水ぎわまで押す。
func _dress_and_send_off() -> void:
	await _pick_to_hotbar(Vector3(5.5, 12, 27.5), FLOAT)
	await _walk_to(Vector3(3.6, 12, 28.0))
	await _lend(_block(GUEST), _slot_of(FLOAT), TriggerMode.Kind.NONE)
	await _shove(GUEST, FORWARD, 1, BEHIND)
	await _route([Vector3(4.6, 12, 26.6), Vector3(4.6, 0, 24.0)])
	assert_true(await _wait_guest(Vector3i(2, 0, 25)), "down on the shore")
	await _shove(GUEST, FORWARD, 3, BEHIND)


func _wait_guest(cell: Vector3i, frames := 900) -> bool:
	for i in frames:
		var at := _block(GUEST)
		if at.cell() == cell and not at.is_moving_horizontally() and at.is_grounded():
			return true
		await tree.physics_frame
	return false


func _ride_the_current() -> void:
	await _shove(GUEST, FORWARD, 1, BEHIND)
	var frames := 0
	while frames < 3600 and _block(GUEST).cell() != SLUICE:
		_keep_to_the_middle()
		await tree.physics_frame
		frames += 1
	_me().move_intent = Vector2.ZERO
	assert_lt(frames, 25 * 60, "the ride down the lake is short")


## 石のまん中へ寄りつづける（石が進むと、足が少しずつ後ろへずれる）。
func _keep_to_the_middle() -> void:
	var flat := _face(_block(GUEST).global_position)
	_me().move_intent = Vector2(0.0, 1.0) if flat.length() > 0.2 else Vector2.ZERO


## 岸へ降り、谷むこうの子に「投げる」を投げ渡して鐘を鳴らしてもらう。石は水門を抜け、湖のワープから北の段へ。
func _the_nut_opens_the_sluice() -> void:
	await _walk_to(Vector3(-17.8, 0, 2.5))
	await _throw_lend(_creature("river_creature"), _slot_of(THROW), TriggerMode.Kind.NONE)
	await _the_guest_goes_up()


func _the_guest_goes_up() -> void:
	for i in 1800:
		if _block(GUEST).cell().y >= 16:
			break
		await tree.physics_frame
	assert_eq(_block(GUEST).cell().y, 16, "through the lake warp to the north seats")


func _climb_to_the_north_seats() -> void:
	await _route([Vector3(-20.5, 0, -1.5), Vector3(-20.5, 6, -9.0), Vector3(-15.0, 6, -20.5)])
	await _route([Vector3(-11.5, 6, -25.4), Vector3(7.0, 6, -25.4)])
	await _pick_to_hotbar(Vector3(8.5, 6, -25.5), HEAVY)
	await _route([Vector3(-15.0, 6, -25.4), Vector3(-24.5, 6, -26.5), Vector3(-24.5, 6, -29.5)])
	await _route([Vector3(-12.0, 16, -29.5), Vector3(-9.5, 16, -27.0)])


## 石から風船と札を取り、かわりにおもりを付けて、向かい風の中を東の板まで押す。
func _parade_against_the_wind() -> void:
	await _walk_to(_block(GUEST).global_position + Vector3(0, -0.5, -2.4))
	await _recall_all_from(GUEST)
	await _hand_off_ban(JUMP, _block(GUEST))
	await _lend(_block(GUEST), _slot_of(HEAVY), TriggerMode.Kind.NONE)
	await _drive(GUEST, RIGHT, Vector3(0, -0.5, -2.4), func(at: Vector3i) -> bool: return at.x >= 6)
	assert_true(await _wait_door("parade_gate", false), "the weight opens the gate")


## 時の鐘を鳴らし、橋が出ている間に石を舞台へ渡す。
func _over_the_bridge_in_time() -> void:
	await _shove(GUEST, BACK, 3, Vector3(0, -0.5, -1.6))
	await _walk_to(Vector3(0.5, 16, -23.0))
	await _ring("summit_chime")
	await _drive(GUEST, BACK, Vector3(0, -0.5, -1.6), func(at: Vector3i) -> bool: return at.z >= 3)


func _to_the_altar() -> void:
	await _drive(GUEST, LEFT, Vector3(1.6, -0.5, 0), func(at: Vector3i) -> bool: return at.x <= -5)
	assert_true(await _wait_plate("altar"), "the guest is on the altar")
	await _walk_into_goal()
	assert_true(await _cleared())
	assert_true(SummitFestival.of(w).started, "the festival begins")


func _wait_plate(key: String) -> bool:
	for i in 120:
		if _plate_pressed(key):
			return true
		await tree.physics_frame
	return false


func test_ride_with_the_guest_all_the_way() -> void:
	await _enter(ID)
	await _dress_and_send_off()
	await _ride_the_current()
	await _the_nut_opens_the_sluice()
	await _climb_to_the_north_seats()
	await _parade_against_the_wind()
	await _over_the_bridge_in_time()
	await _to_the_altar()


## 流れに押されながら to へ泳ぎ、岸に触れたら跳んで上がる。
func _swim(to: Vector3) -> bool:
	for i in 1200:
		var flat := _face(to)
		_me().move_intent = Vector2(0.0, 1.0)
		if i % 20 == 0 and _me().global_position.y < -0.3:
			w.press_action(JUMP)
		await tree.physics_frame
		if flat.length() < 0.5 and _me().is_on_floor():
			_me().move_intent = Vector2.ZERO
			return true
	_me().move_intent = Vector2.ZERO
	return false


## 足ひれで湖を渡り、鐘は自分で鳴らす。北の段では石を風の帯の外へ押し出し、おもりは板の上でだけ使う。
## 途中で、水門・重さの板の関所も確かめる。
func test_swim_ahead_and_slip_past_the_wind() -> void:
	await _enter(ID)
	await _dress_and_send_off()
	await _shove(GUEST, FORWARD, 1, BEHIND)
	await _route([Vector3(3.8, 0, 24.5)])
	await _pick_to_hotbar(Vector3(8.5, 0, 28.5), SWIM)
	await _route([Vector3(8.5, 0, 24.5), Vector3(11.0, 0, 22.6)])
	assert_true(await _swim(Vector3(2.5, 0, 10.5)), "swam to the foot of the stage")
	await _route([Vector3(-9.8, 0, 5.5), Vector3(-10.8, 0, 2.0)])
	assert_true(await _wait_guest(SLUICE, 3600), "the guest waits at the sluice")
	await wait_physics_frames(300)
	assert_eq(_block(GUEST).cell(), SLUICE, "nothing passes the sluice before the bell")
	await _route([Vector3(-9.2, 1, 0.5)])
	await _ring("river_bell")
	await _the_guest_goes_up()
	await _route([Vector3(-10.8, 0, 2.0), Vector3(-9.4, 0, 6.6)])
	assert_true(await _swim(Vector3(-17.8, 0, 6.5)), "swam to the west bank")
	_to_inventory(SWIM)
	await _climb_to_the_north_seats()
	await _shove(GUEST, FORWARD, 2, Vector3(1.6, -0.5, 0.0))
	await _drive(GUEST, RIGHT, Vector3(0, -0.5, -1.8), func(at: Vector3i) -> bool: return at.x >= 6)
	await _shove(GUEST, BACK, 2, Vector3(0, -0.5, -1.6))
	await wait_physics_frames(60)
	assert_true(_door_closed("parade_gate"), "a light guest does not open the gate")
	await _recall_all_from(GUEST)
	await _hand_off_ban(JUMP, _block(GUEST))
	await _lend(_block(GUEST), _slot_of(HEAVY), TriggerMode.Kind.NONE)
	assert_true(await _wait_door("parade_gate", false), "the weight opens the gate")
	assert_false(_door_closed("stage_bridge"), "no bridge before the chime")
	await _over_the_bridge_in_time()
	await _to_the_altar()


## 関所: 風船を付けない石は湖に沈んで客席へ戻る。足ひれの無い人も泳げない。戻れば、やり直せる。
func test_the_lake_takes_the_unprepared() -> void:
	await _enter(ID)
	await _shove(GUEST, FORWARD, 1, BEHIND)
	await _route([Vector3(4.6, 12, 26.6), Vector3(4.6, 0, 24.0)])
	assert_true(await _wait_guest(Vector3i(2, 0, 25)), "down on the shore")
	await _shove(GUEST, FORWARD, 4, BEHIND)
	assert_true(await _wait_guest(Vector3i(2, 12, 26)), "back on the seats")
	assert_false(await _try_walk_to(Vector3(2.5, 0, 10.5), 0.5, 600), "cannot swim")
	await wait_physics_frames(120)
	assert_gt(_me().global_position.y, -1.0, "and I can try again")


## 北の段に上げた石を湖へ落としても、客席からでなく、最後に着いた区切りへ戻る。
func test_a_guest_dropped_late_comes_back_to_the_last_rest() -> void:
	await _enter(ID)
	await _dress_and_send_off()
	await _ride_the_current()
	await _the_nut_opens_the_sluice()
	await _climb_to_the_north_seats()
	await _parade_against_the_wind()
	await _over_the_bridge_in_time()
	# 舞台の東の縁から落とす
	await _drive(GUEST, RIGHT, Vector3(-1.6, -0.5, 0), func(at: Vector3i) -> bool: return at.y < 12)
	assert_true(await _wait_guest(Vector3i(6, 16, -24)), "back on the plate by the gate")
