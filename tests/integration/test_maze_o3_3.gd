extends "res://tests/integration/greenhouse_play.gd"
## 札の苗床（O3-3・ソロ）の立体迷路。一つの跳ぶ力と一枚の「跳ぶな」の札を、二匹と自分の間でやりくりする
## 道を、操作だけで通す。

const TERRACE := 5.0


func _boots_first() -> void:
	await _enter("o3_3")
	await _route([Vector3(3.0, 0, 6.0), Vector3(3.0, 0, 1.0), Vector3(1.5, 0, -11.0)])
	await _pick(Vector3(1.5, 0, -11.5), JUMP)
	await _route([Vector3(3.0, 0, 1.0), Vector3(3.0, 0, 6.0)])


func _mole_to_the_knoll() -> void:
	await _walk_to(Vector3(9.0, 0, 11.6), 0.5)
	await _give_creature("mole", [_slot_of(LEFT), _slot_of(JUMP)])
	assert_true(await _wait_plate("knoll_plate"), "the mole climbed the knoll")
	await _get_back("mole", Vector3(12.0, 0, 12.9))
	await wait_physics_frames(120)
	assert_true(_plate_pressed("knoll_plate"), "and stays there")


func _wait_plate(key: String, frames := 1500) -> bool:
	for i in frames:
		if _plate_pressed(key):
			return true
		await tree.physics_frame
	return false


## 台の下の stand まで歩き、生き物が動かなくなってから全部返してもらう。
func _get_back(key: String, stand: Vector3) -> void:
	await _walk_to(stand)
	await wait_physics_frames(60)
	await _recall_creature(key)


func _into_the_burrow() -> void:
	assert_true(await _wait_door("burrow", false))
	await _route([Vector3(-13.0, 0, 8.0), Vector3(-13.0, 0, -3.5), Vector3(-17.0, 0, -3.5)])
	assert_true(await _step_warp(Vector3(-19.5, 0, 0.5)), "up through the hole")


func _take_the_kits_sign() -> void:
	await _walk_to(Vector3(-17.0, TERRACE, -3.5), 0.5)
	await _recall_creature("kit")
	assert_true(w.ledger.player_prohibited(JUMP, _me().player_id), "the sign is mine now")


## 台地の南のへりから砂の庭へ飛び降り、モグラの台の下へ。
func _down_to_the_mole() -> void:
	await _route([Vector3(-17.5, TERRACE, 2.5), Vector3(-17.5, 0, 6.5), Vector3(8.0, 0, 11.0)])
	await _walk_to(Vector3(12.0, 0, 12.9))


## 谷を跳び越え、東の岸の板から子ぎつねに力を投げる。
func _kit_to_the_shoulder() -> void:
	await _walk_to(Vector3(-14.6, TERRACE, -2.5))
	await wait_physics_frames(20)
	await _jump_across(Vector3(-14.3, TERRACE, -2.5), Vector3(-11.4, TERRACE, -2.5))
	await _walk_to(Vector3(-11.4, TERRACE, -3.4))
	assert_true(await _wait_plate("bank_plate"))
	await wait_physics_frames(90)
	await _throw_lend(_creature("kit"), _slot_of(RIGHT), TriggerMode.Kind.NONE)
	await _throw_lend(_creature("kit"), _slot_of(JUMP), TriggerMode.Kind.NONE)
	assert_true(await _wait_plate("shoulder_plate"), "the kit climbed to the shoulder")
	await wait_physics_frames(60)


## 谷へ下りて穴を通り直し、台の下で返してもらう。
func _back_through_the_hole(stand: Vector3) -> void:
	await _route([Vector3(-12.4, TERRACE, -2.5), Vector3(-13.0, 0, -3.5), Vector3(-17.0, 0, -3.5)])
	assert_true(await _step_warp(Vector3(-19.5, 0, 0.5)), "through the hole again")
	await _get_back("kit", stand)


func _mole_to_the_crown() -> void:
	await _walk_to(Vector3(12.4, 0, 12.6))
	await _give_creature("mole", [_slot_of(LEFT), _slot_of(JUMP)])
	assert_true(await _wait_plate("crown_plate"), "the mole climbed to the crown")
	await _get_back("mole", Vector3(14.5, 0, 11.8))


func _kit_to_the_nest() -> void:
	await _walk_to(Vector3(-14.6, TERRACE, -2.5))
	await wait_physics_frames(20)
	await _jump_across(Vector3(-14.3, TERRACE, -2.5), Vector3(-11.4, TERRACE, -2.5))
	await _route([Vector3(-9.5, TERRACE, -4.0), Vector3(-9.5, TERRACE, -11.0)])
	await _route([Vector3(-10.5, TERRACE + 1.0, -12.5), Vector3(-10.5, 7, -14.4)])
	assert_true(await _wait_plate("watch_plate"))
	await wait_physics_frames(90)
	await _throw_lend(_creature("kit"), _slot_of(RIGHT), TriggerMode.Kind.NONE)
	await _throw_lend(_creature("kit"), _slot_of(JUMP), TriggerMode.Kind.NONE)
	assert_true(await _wait_wish("kit"), "the kit is home")


func _up_to_the_flag() -> void:
	assert_true(await _wait_door("stair_gate", false), "the kit opened the stairs on its way")
	await _walk_to(Vector3(-14.6, TERRACE, -7.0))
	await wait_physics_frames(20)
	await _jump_across(Vector3(-14.3, TERRACE, -7.0), Vector3(-11.4, TERRACE, -7.0))
	await _route(
		[Vector3(-9.0, TERRACE, -7.0), Vector3(-6.6, TERRACE, -7.0), Vector3(5.5, 10, -7.0)]
	)
	await _route([Vector3(10.0, 10, -7.0), Vector3(10.0, 10, -9.0), Vector3(-1.0, 15, -9.0)])
	await _walk_into_goal([Vector3(-1.0, 15, -11.5)])
	assert_true(await _cleared())


## 見張り台から谷へ下り、穴を通り直して、巣の下で返してもらって旗へ。
func _finish_from_the_watch() -> void:
	await _kit_to_the_nest()
	await _route([Vector3(-11.5, 7, -14.4), Vector3(-13.0, 0, -14.4), Vector3(-13.0, 0, -3.5)])
	await _walk_to(Vector3(-17.0, 0, -3.5))
	assert_true(await _step_warp(Vector3(-19.5, 0, 0.5)))
	await _walk_to(Vector3(-16.0, TERRACE, -6.0))
	await _get_back("kit", Vector3(-16.6, TERRACE, -14.0))
	await _up_to_the_flag()


## 札はすぐモグラへ。モグラを上へやる間だけ自分で持ち、また預ける。
func test_pass_the_sign_along() -> void:
	await _boots_first()
	await _mole_to_the_knoll()
	await _into_the_burrow()
	await _take_the_kits_sign()
	await _down_to_the_mole()
	_hand_off_ban(JUMP, _creature("mole"))
	await _into_the_burrow()
	await _kit_to_the_shoulder()
	await _back_through_the_hole(Vector3(-16.6, TERRACE, -10.0))
	await _down_to_the_mole()
	await _recall_creature("mole")
	await _mole_to_the_crown()
	_hand_off_ban(JUMP, _creature("mole"))
	await _into_the_burrow()
	await _finish_from_the_watch()


## 肩まで上がった子ぎつねに札を返しておき、モグラが頂に着いてから、もう一度運ぶ。
func test_leave_the_sign_on_the_kit_for_a_while() -> void:
	await _boots_first()
	await _mole_to_the_knoll()
	await _into_the_burrow()
	await _take_the_kits_sign()
	await _down_to_the_mole()
	_hand_off_ban(JUMP, _creature("mole"))
	await _into_the_burrow()
	await _kit_to_the_shoulder()
	# モグラから札を取り返して、子ぎつねへ運ぶ（跳ぶ力は子ぎつねが持ったまま）
	await _route([Vector3(-12.4, TERRACE, -2.5), Vector3(-13.0, 0, 5.5), Vector3(8.0, 0, 11.0)])
	await _get_back("mole", Vector3(12.0, 0, 12.9))
	await _into_the_burrow()
	await _get_back("kit", Vector3(-16.6, TERRACE, -10.0))
	_hand_off_ban(JUMP, _creature("kit"))
	await _down_to_the_mole()
	await _mole_to_the_crown()
	await _into_the_burrow()
	await _get_back("kit", Vector3(-16.6, TERRACE, -10.0))
	await _down_to_the_mole()
	await _walk_to(Vector3(14.5, 0, 11.8))
	_hand_off_ban(JUMP, _creature("mole"))
	await _into_the_burrow()
	await _finish_from_the_watch()


## 札を持ったままでは谷を越えられない。札の付いたモグラは、段が出ていても上がれない。
func test_the_sign_holds_whoever_has_it() -> void:
	await _boots_first()
	assert_true(_door_closed("burrow"), "the hole is shut until the mole climbs")
	await _mole_to_the_knoll()
	await _into_the_burrow()
	await _take_the_kits_sign()
	await _try_walk_to(Vector3(-11.4, TERRACE, -2.5), 0.3, 240)
	assert_lt(_me().global_position.y, 1.0, "fell into the gully instead of jumping it")
	assert_true(_me().is_on_floor(), "and landed on the sand")
	await _route([Vector3(-13.0, 0, 5.5), Vector3(8.0, 0, 11.0), Vector3(12.0, 0, 12.9)])
	_hand_off_ban(JUMP, _creature("mole"))
	await _into_the_burrow()
	await _kit_to_the_shoulder()
	await _back_through_the_hole(Vector3(-16.6, TERRACE, -10.0))
	await _down_to_the_mole()
	await _give_creature("mole", [_slot_of(LEFT), _slot_of(JUMP)])
	assert_false(await _wait_plate("crown_plate", 900), "the signed mole stays on the knoll")


## 力を貸したまま谷や庭へ下りても、跳ばずに歩いて返してもらいに行ける。
func test_no_step_is_final() -> void:
	await _boots_first()
	await _mole_to_the_knoll()
	await _into_the_burrow()
	await _take_the_kits_sign()
	await _give_creature("kit", [_slot_of(RIGHT), _slot_of(JUMP)])
	await _down_to_the_mole()
	await _into_the_burrow()
	await _get_back("kit", Vector3(-15.8, TERRACE, -12.0))
	assert_ne(_slot_at_hand(JUMP), -1, "the jump is back in hand")
	_hand_off_ban(JUMP, _creature("kit"))
	assert_true(_me().can(JUMP), "and the sign can go back where it was")
