extends "res://tests/integration/maze_play.gd"
## 砦跡（5-6・ソロ）の立体迷路。2 枚の札をかじにして要石を窪みへ導く道と、下の水門を開けて最後を自分の
## 力で押す道を、操作だけで通す。

const KEY := "keystone"
const WEST := Vector3(-17.5, 0, -7.5)
const KEEP := Vector3(18.5, 0, -9.5)


func _up_to_the_keystone() -> void:
	await _enter(StageCatalog.FORT_ID)
	await _route([Vector3(0.5, 0, 20.0), Vector3(0.5, 0, 9.6), Vector3(-7.0, 0, 9.4)])
	await _route([Vector3(-8.6, 0, 6.5), Vector3(-8.6, 0, -5.5), Vector3(-9.6, 0, -7.4)])


func _climb_to_the_gallery() -> void:
	await _walk_to(Vector3(-14.5, 0, -7.5))
	await _climb_spiral(WEST, 3.0, 60, 60, Vector2i(1, 6))
	await _route([Vector3(-12.0, 6, -8.5), Vector3(-9.0, 6, -8.6), Vector3(-8.0, 6, -9.4)])


## 札を 2 枚とも取り、ban の札だけを付け直す（FORWARD なら付け直さない）。
func _leave_only(ban: RuleAction.Kind) -> void:
	await _take_sign(KEY)
	if ban != FORWARD:
		await _lend(_block(KEY), _ban_slot(ban), TriggerMode.Kind.NONE)


func _wait_cell(cell: Vector3i, frames := 6000) -> void:
	for i in frames:
		if _block(KEY).cell() == cell and not _block(KEY).is_moving_horizontally():
			return
		await tree.physics_frame
	fail("the keystone is at %s, not %s" % [_block(KEY).cell(), cell])


func _up_the_great_tower() -> void:
	assert_true(await _wait_door("keep_gate", false), "the keystone holds the gate down")
	await _route([Vector3(8.9, 0, 0.5), Vector3(8.9, 0, -5.0), Vector3(9.6, 0, -7.5)])
	await _walk_to(Vector3(15.0, 0, -7.5))
	await _climb_spiral(KEEP, 3.0, 135, -45, Vector2i(1, 15))
	await _route([Vector3(12.0, 15, -11.0), Vector3(-11.0, 15, -11.0), Vector3(-11.0, 15, 9.0)])
	await _ring("keep_bell")
	await _route([Vector3(-11.0, 15, 9.0), Vector3(-11.0, 15, -11.0), Vector3(12.0, 15, -11.0)])
	await _climb_spiral(KEEP, 3.0, 225, -45, Vector2i(15, 21))
	await _route([Vector3(22.7, 21, -13.7), Vector3(24.4, 21, -9.5), Vector3(22.6, 21, -4.4)])
	await _walk_to(Vector3(20.5, 22, -3.9))
	await _walk_into_goal()
	assert_true(await _cleared())


func test_steer_the_keystone_with_two_signs() -> void:
	await _up_to_the_keystone()
	await _climb_to_the_gallery()
	await _leave_only(BACK)
	# 北の回廊から、2 本の溝にはさまれた床へ飛び下りる
	await _route([Vector3(-3.0, 6, -9.0), Vector3(-3.0, 0, -5.2)])
	await _wait_cell(Vector3i(-3, -2, -8))
	await _leave_only(FORWARD)
	await _wait_cell(Vector3i(-1, -2, -6))
	await _lend(_block(KEY), _ban_slot(RIGHT), TriggerMode.Kind.NONE)
	await _walk_to(Vector3(-2.8, 0, 5.6))
	await _wait_cell(Vector3i(-1, -2, 4))
	await _leave_only(BACK)
	await _wait_cell(Vector3i(6, -3, 4))
	await _walk_to(Vector3(-3.0, 0, 0.5))
	await _jump_across(Vector3(-1.2, 0, 0.5), Vector3(0.8, 0, 0.5))
	await _up_the_great_tower()


func test_open_the_lower_way_and_push_the_last_steps() -> void:
	await _up_to_the_keystone()
	await _shove("stair_stone", LEFT, 2, Vector3(0.6, -0.5, -1.4))
	await _shove("stair_stone", FORWARD, 8, Vector3(1.4, -0.5, 0.3))
	assert_true(await _wait_door("ditch_gate", false), "the lower way is open")
	await _walk_to(Vector3(-7.6, 0, -5.4))
	await _walk_to(Vector3(-9.6, 0, -7.4))
	await _climb_to_the_gallery()
	await _leave_only(FORWARD)
	await _route([Vector3(8.8, 6, -9.0), Vector3(8.8, 6, 0.5), Vector3(5.5, 0, 0.5)])
	await _route([Vector3(8.8, 0, 0.5), Vector3(8.8, 0, 7.0)])
	await _wait_cell(Vector3i(6, -2, 8))
	# 「後ろ」の札を貼らないと、押した分だけ要石が自分で戻ってくる
	await _lend(_block(KEY), _ban_slot(BACK), TriggerMode.Kind.NONE)
	for i in 4:
		await _push_block(KEY, FORWARD)
	await _wait_cell(Vector3i(6, -3, 4))
	await _up_the_great_tower()


## 関所: 回廊の要石に乗って跳ねても、城壁の上（15 m）には届かない。
func test_the_rampart_is_out_of_the_keystones_reach() -> void:
	await _up_to_the_keystone()
	await _climb_to_the_gallery()
	await _walk_to(Vector3(-8.6, 7, -7.6), 0.3)
	assert_lt(await _ride_height(KEY), 14.2)


## 関所: 札を持ったまま行かせると、要石は手前の分かれ道へそれ、閉じた水門の前で止まる。
func test_without_steering_it_ends_at_the_closed_gate() -> void:
	await _up_to_the_keystone()
	await _climb_to_the_gallery()
	await _leave_only(FORWARD)
	await _wait_cell(Vector3i(0, -2, 8), 9000)
	await wait_physics_frames(240)
	assert_eq(_block(KEY).cell(), Vector3i(0, -2, 8))
	assert_true(_door_closed("keep_gate"))


## 札を 2 枚とも貼って要石を止め、手もとの力だけで action へ times 回押す（要石のそばへ寄りながら）。
func _nudge(action: RuleAction.Kind, times: int, beside: Vector3) -> void:
	for i in times:
		await _walk_to(_block(KEY).global_position + beside, 0.5)
		await _push_block(KEY, action)


## 窪みに納まった要石を見届け、鐘と旗まで行けることを確かめる。
func _finish_from(at: Vector3) -> void:
	await _wait_cell(Vector3i(6, -3, 4))
	await _walk_to(at)
	await _up_the_great_tower()


## 詰み 1: 要石をいちばん奥（最初の溝の東の端）まで行かせても、押し戻して正しい溝へ入れられる。
func test_the_far_end_of_the_first_ditch_is_not_a_trap() -> void:
	await _up_to_the_keystone()
	await _climb_to_the_gallery()
	await _leave_only(BACK)
	await _route([Vector3(8.8, 6, -9.0), Vector3(8.8, 6, -5.0), Vector3(5.5, 0, -5.5)])
	await _wait_cell(Vector3i(8, -2, -8))
	await _walk_to(Vector3(6.5, 0, -5.6))
	await _take_sign(KEY)
	await _lend(_block(KEY), _ban_slot(RIGHT), TriggerMode.Kind.NONE)
	await _nudge(LEFT, 9, Vector3(0.0, 1.5, 2.9))
	await _wait_cell(Vector3i(-1, -2, 4))
	await _walk_to(Vector3(1.0, 0, 0.5))
	await _walk_to(Vector3(0.7, 0, 2.6))
	await _leave_only(BACK)
	await _finish_from(Vector3(5.5, 0, 0.5))


## 詰み 2: 要石を溝の外へ跳び出させても、自分の「右」と「後ろ」で溝へ戻る。
func test_the_keystone_can_come_back_from_the_hall_floor() -> void:
	await _up_to_the_keystone()
	await _climb_to_the_gallery()
	await _leave_only(BACK)
	await _route([Vector3(-3.0, 6, -9.0), Vector3(-3.0, 0, -5.2)])
	await _wait_cell(Vector3i(-3, -2, -8))
	await _leave_only(FORWARD)
	await _wait_cell(Vector3i(-1, -2, -6))
	await _lend(_block(KEY), _ban_slot(RIGHT), TriggerMode.Kind.NONE)
	await _lend(_block(KEY), _ban_slot(BACK), TriggerMode.Kind.NONE)
	await _hop_block(KEY, LEFT)
	assert_eq(_block(KEY).cell().x, -2, "it left the ditch")
	assert_gt(_block(KEY).cell().y, -2)
	await _chime_is_out_of_reach_from_the_keystone()
	await _leave_only(BACK)
	await _wait_cell(Vector3i(-1, -2, _block(KEY).cell().z))
	await _leave_only(RIGHT)
	await _route([Vector3(5.5, 0, -4.5), Vector3(5.5, 0, 0.5), Vector3(0.9, 0, 2.2)])
	await _wait_cell(Vector3i(-1, -2, 4))
	await _leave_only(BACK)
	await _finish_from(Vector3(5.5, 0, 0.5))


## 要石を鐘のほうへ寄せて乗り、跳ねながら触ろうとしても、鳴り続ける鐘は止められない。
func _chime_is_out_of_reach_from_the_keystone() -> void:
	var lever: Node3D = null
	for found: SwitchLever in MechanismSet.of(w).levers:
		lever = found
	await _climb_on(KEY)
	await _lend(_block(KEY), _slot_of(JUMP), SHOT)
	w.press_action(JUMP)
	var nearest := INF
	for i in 120:
		if i == 12:
			w.press_action(JUMP)
		_face(lever.global_position)
		_me().move_intent = Vector2(0, 1) if i > 8 else Vector2.ZERO
		nearest = minf(nearest, w._distance_from_chest(lever))
		w.interact(lever)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	print("    peak chime distance %.2f" % nearest)
	assert_gt(nearest, Tuning.TOUCH_REACH + RuleBlock.SIZE * 0.5, "the chime hangs out of reach")
	# 鐘の下の溝へ落ちるので、段から上がって要石のそばへ戻る
	await _route([Vector3(1.6, -2, -1.5), Vector3(1.6, -1, -0.5), Vector3(1.6, 0, 1.0)])
	await _route([Vector3(5.5, 0, 0.5), Vector3(5.5, 0, -4.5), Vector3(1.6, 0, -4.8)])


## 詰み 3: 押しすぎた広間の石が最初の溝をふさいでも、跳ばせてどけられる。
func test_the_hall_stone_never_blocks_the_ditch_for_good() -> void:
	await _up_to_the_keystone()
	await _shove("stair_stone", FORWARD, 11, Vector3(-1.4, -0.5, 0.8))
	await _walk_to(Vector3(-8.2, 0, -5.4))
	for i in 3:
		await _push_block("stair_stone", FORWARD)
	assert_eq(_block("stair_stone").cell(), Vector3i(-7, -2, -8), "it fell into the ditch")
	await _hop_block("stair_stone", FORWARD)
	assert_eq(_block("stair_stone").cell(), Vector3i(-7, 0, -9), "and hops out on the far side")
