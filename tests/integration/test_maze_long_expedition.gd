extends "res://tests/integration/maze_play.gd"
## 遠征（6-4・ソロ）の立体迷路。四つの地方を違う順で回る二つの道と、巻き道の切れ目の関所。

const WADER := "wader"
const SKIMMER := "skimmer"
const SIGNED := "lookout_lift"
const TREE := Vector3(-18.5, 0, 22.5)


func _board_the_wader() -> void:
	await _route([Vector3(-16.4, 0, 6.0), Vector3(-16.0, 0, 3.6)])
	await _shove(WADER, LEFT, 2, Vector3(1.5, -0.5, 0))
	await wait_physics_frames(40)
	await _walk_to(Vector3(-18.4, 0, 3.5), 0.3)
	w.press_action(JUMP)
	await _walk_to(_block(WADER).global_position + Vector3(0, 0.5, 0), 0.25)


func _wait_wader(done: Callable) -> void:
	for i in 4500:
		if done.call(_block(WADER).cell()) and not _block(WADER).is_moving_horizontally():
			break
		await tree.physics_frame
	assert_true(done.call(_block(WADER).cell()), "waded to %s" % _block(WADER).cell())


## かばんに入った力を、空いた枠へ出して使えるようにする。
func _west() -> void:
	await _board_the_wader()
	# 左と前を両方貸すと、岩山にそって角を曲がる
	await _lend(_block(WADER), _slot_of(LEFT), REPEAT)
	await _lend(_block(WADER), _slot_of(FORWARD), REPEAT)
	await _wait_wader(func(at: Vector3i) -> bool: return at.z <= -7)
	# 前は貸しているので、後ろ向きに跳んで岸へ下りる
	_me().view_yaw = PI
	_me().move_intent = Vector2(0.0, -1.0)
	w.press_action(JUMP)
	await wait_physics_frames(28)
	_me().move_intent = Vector2.ZERO
	assert_lt(_me().global_position.z, -7.2, "ashore")
	await _recall_all_from(WADER)
	await _ring("west_bell")
	assert_true(await _wait_door("lake_gate", false))
	await _route([Vector3(-20.0, 0, -9.5), Vector3(-15.5, 0, -9.5)])


## 岬の石を飛び石の列の南へ合わせ、乗ってから「駆ける」を 3 回貸す。石の背から小島へ跳び移る。
func _east() -> void:
	await _route([Vector3(9.8, 0, 20.5), Vector3(10.0, 0, 26.0), Vector3(12.0, 0, 30.5)])
	await _pick_to_hotbar(Vector3(17.5, 0, 30.0), DASH)
	await _route([Vector3(20.0, 0, 30.5)])
	await _shove(SKIMMER, RIGHT, 4, Vector3(-1.5, -0.5, 0))
	await _shove(SKIMMER, FORWARD, 1, Vector3(0, -0.5, 1.4))
	await _climb_on(SKIMMER)
	for z: int in [26, 23, 20]:
		await _walk_to(_block(SKIMMER).global_position + Vector3(0, 0.5, 0), 0.2)
		await _lend(_block(SKIMMER), _slot_at_hand(DASH), SHOT)
		await _fire(DASH)
		await wait_physics_frames(60)
		assert_eq(_block(SKIMMER).cell(), Vector3i(25, -2, z), "on the stump")
		assert_gt(_me().global_position.y, -1.3, "still riding")
	await _walk_to(_block(SKIMMER).global_position + Vector3(0, 0.5, 0), 0.2)
	_face(Vector3(25.5, 0, 17.0))
	_me().move_intent = Vector2(0.0, 1.0)
	w.press_action(JUMP)
	await wait_physics_frames(40)
	_me().move_intent = Vector2.ZERO
	await _ring_and_leave_the_isle()


## 手袋があれば石はいらない。飛び石を走って跳び、最後の壁を登る。
func _east_by_hand() -> void:
	await _route([Vector3(10.0, 0, 26.0), Vector3(12.0, 0, 30.5), Vector3(25.5, 0, 30.5)])
	for z: float in [26.5, 23.5, 20.5]:
		await _stump_hop(Vector3(25.5, -2, z))
	await _scale(Vector3(25.5, -2, 20.3), Vector3(0, 0, -1), -0.1)
	await _walk_to(Vector3(25.5, 0, 17.0))
	await _ring_and_leave_the_isle()


func _stump_hop(land: Vector3) -> void:
	_face(land)
	_me().move_intent = Vector2(0.0, 1.0)
	await wait_physics_frames(8)
	w.press_action(JUMP)
	await _walk_to(land, 0.3)
	await wait_physics_frames(15)
	assert_almost(_me().global_position.y, land.y, 0.2, "hopped to %s" % land)


func _ring_and_leave_the_isle() -> void:
	await wait_physics_frames(20)
	assert_almost(_me().global_position.y, 0.0, 0.2, "on the isle")
	await _ring("east_bell")
	assert_true(await _step_warp(Vector3(24.5, 0, 17.5)), "home by the stone")


func _forest() -> void:
	await _route([Vector3(-28.0, 0, 22.5), Vector3(-18.5, 0, 25.2)])
	await _lend_by_throwing(_creature("forest_creature"), _slot_of(THROW))
	assert_true(await _wait_until_rung("forest_bell"), "the nut rang the bell")


func _lookout() -> void:
	await _walk_to(Vector3(14.6, 0, -25.5))
	await _recall_all_from(SIGNED)
	await _walk_to(Vector3(13.5, 0, -28.0))
	await _hand_off_ban(JUMP, _block("spare_stone"))
	await _walk_to(Vector3(14.6, 0, -25.5))
	assert_true(await _ride_leap(SIGNED, Vector3(19.0, 6, -25.5)), "up the lookout")
	await _ring("lookout_bell")


func _up_the_winding_road() -> void:
	await _route([Vector3(0.5, 0, 14.5), Vector3(5.5, 1, 7.6), Vector3(9.6, 2, 4.6)])
	await _route([Vector3(12.6, 3, 0.4), Vector3(13.6, 4, -4.5), Vector3(12.7, 5, -9.8)])
	await _route([Vector3(9.8, 6, -14.0), Vector3(5.2, 7, -16.8), Vector3(0.5, 8, -18.0)])
	await _route([Vector3(-5.0, 9, -17.6), Vector3(-9.0, 10, -15.3), Vector3(-13.0, 11, -11.0)])
	await _route([Vector3(-12.7, 12, -4.5), Vector3(-11.6, 13, 0.4), Vector3(-8.8, 14, 4.6)])
	await _route([Vector3(-4.0, 15, 7.5), Vector3(-2.5, 16, 2.5)])
	await _walk_into_goal()
	assert_true(await _cleared())


func test_west_first_then_the_stone_flies_me_east() -> void:
	await _enter(StageCatalog.EXPEDITION_ID)
	await _route(
		[
			Vector3(-4.0, 9, 30.0),
			Vector3(-13.5, 0, 29.5),
			Vector3(-10.5, 0, 24.5),
			Vector3(-9.0, 0, 16.0)
		]
	)
	await _west()
	await _route([Vector3(-15.0, 0, 9.0), Vector3(-6.0, 0, 16.5), Vector3(6.0, 0, 19.0)])
	await _east()
	await _route([Vector3(-9.0, 0, 16.0), Vector3(-13.0, 0, 14.0), Vector3(-28.5, 0, 13.0)])
	await _forest()
	await _route([Vector3(-28.5, 0, 22.5), Vector3(-28.5, 0, 13.0), Vector3(-13.0, 0, 13.5)])
	await _route([Vector3(0.5, 0, 13.0), Vector3(0.5, 0, -4.0), Vector3(17.0, 0, -22.5)])
	await _lookout()
	await _walk_to(Vector3(17.0, 6, -25.0))
	await _route([Vector3(14.0, 0, -20.0), Vector3(0.5, 0, -4.0)])
	await _up_the_winding_road()


## 先に見張り台で手袋を取る。池の岩壁も大木も、外から登って鳴らせる。小島へは飛び石を跳んで、最後の壁を手で登る。
func test_lookout_first_then_the_gloves_climb_everything() -> void:
	await _enter(StageCatalog.EXPEDITION_ID)
	await _route([Vector3(1.0, 9, 25.0), Vector3(0.5, 0, 17.0), Vector3(0.5, 0, -4.0)])
	await _route([Vector3(17.0, 0, -22.5)])
	await _lookout()
	await _pick_and_wear(Vector3(20.5, 6, -23.5), RuleVessel.Part.HANDS)
	await _route([Vector3(17.0, 6, -25.0), Vector3(14.0, 0, -20.0), Vector3(0.5, 0, -4.0)])
	await _route([Vector3(-14.0, 0, -5.5), Vector3(-16.5, 0, -10.0)])
	await _scale(Vector3(-16.6, 0, -13.5), Vector3(-1, 0, 0), 3.9)
	await _route([Vector3(-19.0, 4, -13.5), Vector3(-21.8, 0, -10.8)])
	await _ring("west_bell")
	assert_true(await _wait_door("lake_gate", false))
	await _route([Vector3(-20.0, 0, -9.5), Vector3(-15.0, 0, -9.5), Vector3(-16.4, 0, 2.0)])
	await _route([Vector3(-15.0, 0, 9.0), Vector3(-9.0, 0, 16.0), Vector3(-10.5, 0, 22.5)])
	await _scale(Vector3(-11.5, 0, 22.5), Vector3(-1, 0, 0), 9.0)
	await _walk_to(Vector3(-17.0, 9, 21.6))
	await _ring("forest_bell")
	await _route([Vector3(-11.0, 0, 22.5), Vector3(-6.0, 0, 18.0), Vector3(9.8, 0, 20.5)])
	await _east_by_hand()
	await _route([Vector3(2.5, 0, 16.0)])
	await _up_the_winding_road()


## 関所: 鐘を鳴らす前の切れ目は跳び越せない。札の付いた石は跳ねず、谷の小島へは走って跳んでも届かない。
func test_the_gaps_the_sign_and_the_abyss_hold() -> void:
	await _enter(StageCatalog.EXPEDITION_ID)
	await _route([Vector3(1.0, 9, 25.0), Vector3(0.5, 0, 15.5)])
	await _route([Vector3(5.5, 1, 7.6), Vector3(9.6, 2, 4.6), Vector3(12.8, 3, 1.0)])
	_face(Vector3(13.5, 5, -9.0))
	_me().move_intent = Vector2(0.0, 1.0)
	await wait_physics_frames(18)
	w.press_action(JUMP)
	await wait_physics_frames(90)
	_me().move_intent = Vector2.ZERO
	assert_lt(_me().global_position.y, 1.0, "fell into the gap")
	await _route([Vector3(17.0, 0, -5.0), Vector3(17.0, 0, -22.5), Vector3(14.6, 0, -25.5)])
	assert_false(await _ride_leap(SIGNED, Vector3(19.0, 6, -25.5)), "the sign keeps it down")


## 関所: 石なしでは小島の壁を越えられない。
func test_the_isle_wall_needs_the_stone() -> void:
	await _enter(StageCatalog.EXPEDITION_ID)
	await _route([Vector3(1.0, 9, 25.0), Vector3(3.0, 0, 20.0), Vector3(9.8, 0, 20.5)])
	await _route([Vector3(10.0, 0, 26.0), Vector3(12.0, 0, 30.5), Vector3(25.5, 0, 30.5)])
	for z: float in [26.5, 23.5, 20.5]:
		await _stump_hop(Vector3(25.5, -2, z))
	_face(Vector3(25.5, 0, 17.0))
	_me().move_intent = Vector2(0.0, 1.0)
	w.press_action(JUMP)
	await wait_physics_frames(60)
	assert_lt(_me().global_position.y, -1.5, "two steps is too high")


## 関所: 手袋があっても、峰の外の壁は雪庇で止まる。
func test_the_gloves_do_not_climb_the_peak_from_outside() -> void:
	await _enter(StageCatalog.EXPEDITION_ID)
	await _route([Vector3(1.0, 9, 25.0), Vector3(0.5, 0, 17.0), Vector3(0.5, 0, -4.0)])
	await _route([Vector3(17.0, 0, -22.5)])
	await _lookout()
	await _pick_and_wear(Vector3(20.5, 6, -23.5), RuleVessel.Part.HANDS)
	await _route([Vector3(17.0, 6, -25.0), Vector3(14.0, 0, -20.0)])
	for wall: Array in [
		[Vector3(4.5, 0, -23.0), Vector3(-0.35, 0, 1)],
		[Vector3(-11.5, 0, -20.0), Vector3(0.7, 0, 0.9)],
		[Vector3(-16.8, 0, -13.0), Vector3(1, 0, 0.3)],
		[Vector3(-16.0, 0, 4.0), Vector3(1, 0, -0.6)],
		[Vector3(-2.5, 0, 13.0), Vector3(0, 0, -1)],
	]:
		await _walk_to(wall[0])
		var top := await _scale(wall[0], (wall[1] as Vector3).normalized(), 30.0, 420)
		assert_lt(top, 13.0, "a brim holds at %s" % wall[0])
		await _walk_to(wall[0])
