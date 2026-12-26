extends "res://tests/integration/maze_play.gd"
## 木の実投げ（ソロ）の立体迷路。木の実で橋を出す道と、岩棚の発射台で橋を出す道を、操作だけで通す。

const KIT := "kit"
const HOME := Vector3(0.5, 0, 0.5)
const FAR := Vector3(0.5, 0, -37.5)


func _up_to_the_window() -> void:
	await _enter(World4Stages.NUT_TOSS_ID)
	await _route([Vector3(0.5, 0, 20), Vector3(0.5, 0, 7)])
	await _climb_spiral(HOME, 6.6, 45, -27, Vector2i(1, 5))
	await _route([Vector3(0.5, 5, -6.5), Vector3(0.5, 5, -13.3)])


func _cross_to_the_terrace() -> void:
	assert_true(await _wait_door("sea_bridge", true, 400), "the bridge rose")
	await _route([Vector3(0.5, 5, -18), Vector3(0.5, 5, -23.5)])


## 向こうの島の上から、来た島の鐘を撃ち返す。「投げる」は取り戻して手もとにあること。
func _shoot_back_from_the_far_top() -> void:
	await _route([Vector3(0.5, 5, -26.5), Vector3(0.5, 5, -31.5)])
	await _climb_spiral(FAR, 5.8, 66, -63, Vector2i(6, 12))
	await _route([Vector3(4.0, 12, -32.5), Vector3(5.5, 12, -30.5)])
	var launcher := _block("launcher")
	await _lend(launcher, _slot_of(RIGHT), SHOT)
	w.press_action(RIGHT)
	await wait_physics_frames(90)
	assert_eq(launcher.cell(), Vector3i(7, 12, -28), "slid into line")
	await _lend(launcher, _slot_of(THROW), REPEAT)
	assert_true(await _wait_until_rung("home_bell"), "hit the bell on the home isle")
	assert_true(await _wait_door("rock_step_1", true), "the way up rose inside the home cave")


func _home_to_the_flag() -> void:
	await _route([Vector3(4.0, 12, -32.5)])
	for i in 6:
		var angle := deg_to_rad(66.0 - 63.0 * (5 - i))
		await _walk_to(FAR + Vector3(cos(angle) * 5.8, 11 - i, sin(angle) * 5.8), 0.5)
	await _route([Vector3(0.5, 5, -31.5), Vector3(0.5, 5, -18), Vector3(0.5, 5, -10)])
	await _route([Vector3(-1.5, 5, -5.8), Vector3(-4.5, 6, -5), Vector3(-4.5, 7, -3)])
	await _climb_spiral(HOME, 6.2, 190, -19, Vector2i(8, 13))
	await _walk_into_goal([Vector3(0.5, 13, 9), Vector3(0.5, 13, 14)])
	assert_true(await _cleared())


func test_borrow_the_throw_back_and_shoot_the_home_bell() -> void:
	await _up_to_the_window()
	await _throw_lend(_creature(KIT), _slot_of(RIGHT), TriggerMode.Kind.NONE)
	assert_true(await _wait_wish(KIT))
	await _throw_lend(_creature(KIT), _slot_of(THROW), SHOT)
	assert_true(await _wait_until_rung("nut_bell"), "the nut rang the bell")
	await _cross_to_the_terrace()
	await _walk_to(Vector3(4.5, 6, -23.5))
	await _recall_creature(KIT)
	await _walk_to(Vector3(0.5, 5, -23.5))
	await _shoot_back_from_the_far_top()
	await _home_to_the_flag()


func test_use_the_terrace_launcher_and_keep_the_nut() -> void:
	await _up_to_the_window()
	var launcher := _block("terrace_launcher")
	await _throw_lend(launcher, _slot_of(RIGHT), SHOT)
	w.press_action(RIGHT)
	await wait_physics_frames(90)
	assert_eq(launcher.cell(), Vector3i(13, 7, -28), "slid into line")
	await _throw_lend(launcher, _slot_of(THROW), REPEAT)
	assert_true(await _wait_until_rung("nut_bell"), "the launcher rang the bell")
	await _cross_to_the_terrace()
	await _walk_to(_creature(KIT).global_position + Vector3(1.4, 0, 0), 0.5)
	await _give_creature(KIT, [_slot_of(RIGHT)])
	assert_true(await _wait_wish(KIT))
	await _route([Vector3(3.5, 6, -24.5), Vector3(5.5, 7, -24.6)])
	await _recall_creature(KIT)
	await _route([Vector3(3.5, 6, -24.5), Vector3(5.5, 7, -24.5), Vector3(7.5, 8, -24.6)])
	await _walk_to(Vector3(11.2, 7, -26.5))
	await _press_reach(launcher)
	await _route(
		[
			Vector3(9.0, 7, -26.2),
			Vector3(8.4, 8, -24.6),
			Vector3(6.9, 8, -24.6),
			Vector3(5.5, 7, -24.5),
			Vector3(0.5, 5, -23.5)
		]
	)
	await _shoot_back_from_the_far_top()
	await _home_to_the_flag()


## 台に貸した力を F で全部取り戻す。
func _press_reach(stone: RuleBlock) -> void:
	for i in 120:
		if w.ledger.tokens_on(stone.entity_id).is_empty():
			return
		if w.is_within_reach(stone):
			w.interact(stone)
		await tree.physics_frame
	fail("could not take the ability back")


## 関所: 橋が無ければ海は跳び越せない。沈んだ岩が無ければ、窓の棚から上の棚には届かない。
func test_the_sea_and_the_sunken_steps_cannot_be_jumped() -> void:
	await _up_to_the_window()
	await _walk_to(Vector3(-1.5, 5, -5.8))
	w.press_action(JUMP)
	assert_false(await _try_walk_to(Vector3(-6.0, 8, -0.5), 0.5, 240), "no way up yet")
	assert_lt(_me().global_position.y, 7.0)
	await _up_to_the_window()
	w.press_action(JUMP)
	assert_false(await _try_walk_to(Vector3(0.5, 5, -23.0), 0.5, 240), "the sea is too wide")
	assert_false(_door_closed("sea_bridge"))
