extends "res://tests/integration/maze_play.gd"
## ワープの石（6-1・ソロ）の立体迷路。足場の石を上から落として重しにする道、栓の石を重しにする道、グローブの道を通す。

const ID := World6Stages.WARP_ID
const CRATE := "warp_crate"
const CORK := "spire_stone"
const PLAZA := Vector3(-7.5, 16, 19.5)


## 石を先に送り、出口が空いてから自分も移る。石は東の段の下で止まる。
func _send_the_crate_and_follow() -> void:
	await _route([Vector3(-4.0, 16, 22.5), Vector3(-10.5, 16, 21.0)])
	await _lend(_block(CRATE), _slot_of(RIGHT), REPEAT)
	await _wait_cell(CRATE, Vector3i(6, 8, -18))
	assert_true(await _step_warp(PLAZA), "followed the crate")
	await _walk_to(Vector3(5.5, 8, -16.6))
	await _recall_all_from(CRATE)


func _wait_cell(key: String, cell: Vector3i) -> void:
	for i in 1800:
		if _block(key).cell() == cell and not _block(key).is_moving_horizontally():
			return
		await tree.physics_frame
	fail("%s is at %s, not %s" % [key, _block(key).cell(), cell])


func _up_the_step() -> void:
	await _walk_to(Vector3(4.4, 8, -17.5))
	w.press_action(JUMP)
	await _walk_to(_block(CRATE).global_position + Vector3(0, 0.5, 0), 0.3)
	w.press_action(JUMP)
	await _walk_to(Vector3(8.0, 10, -17.8))


func _through_the_gate_to_the_top() -> void:
	assert_true(await _wait_door("shelf_gate", false), "the gate sank")
	await _route([Vector3(12.5, 10, -18.5), Vector3(14.5, 10, -19.5), Vector3(14.5, 15, -32)])
	await _route([Vector3(4.0, 20, -31.5), Vector3(0.5, 20, -26.0)])


func _free_the_exit(from: Vector3) -> void:
	await _walk_to(from)
	await _throw_push(CORK, FORWARD, 3)


func _nut_then_flag() -> void:
	await _route([Vector3(-3.5, 20, -20.0), Vector3(-1.0, 20, -26.0)])
	await _lend_by_throwing(_creature("warp_bunny"), _slot_of(THROW))
	assert_true(await _wait_until_rung("terrace_bell"), "the nut rang the bell")
	assert_true(await _step_warp(Vector3(0.5, 20, -20.5)), "the exit is free")
	await _walk_into_goal()
	assert_true(await _cleared())


## 足場にした石を、登った棚の上から押し落として、底の板の重しにする。
func test_drop_the_step_onto_the_plate() -> void:
	await _enter(ID)
	await _send_the_crate_and_follow()
	await _up_the_step()
	assert_true(_door_closed("shelf_gate"))
	await _push_block(CRATE, BACK)
	await _push_block(CRATE, BACK)
	await _through_the_gate_to_the_top()
	assert_false(await _step_warp(Vector3(0.5, 20, -20.5)), "a stone sits on the exit")
	await _free_the_exit(Vector3(0.5, 20, -17.5))
	await _nut_then_flag()


## 先に向こうの栓を投げた力で落とし、それを重しにする。足場の石は置いたまま。
func test_the_cork_becomes_the_weight() -> void:
	await _enter(ID)
	await _free_the_exit(Vector3(0.5, 16, 16.5))
	await wait_physics_frames(90)
	assert_eq(_block(CORK).cell().y, 0, "the cork fell to the bottom")
	await _send_the_crate_and_follow()
	await _route([Vector3(-6.0, 8, -13.5), Vector3(-4.0, 0, -5.0)])
	await _drive(CORK, RIGHT, Vector3(0, -0.5, 1.4), func(at: Vector3i) -> bool: return at.x == 6)
	for i in 14:
		if _plate_pressed("deep_plate"):
			break
		await _shove(CORK, FORWARD, 1, Vector3(1.4, -0.5, 0))
	assert_true(await _step_warp(Vector3(-3.5, 0, -8.5)), "back up to the south cliff")
	assert_true(await _step_warp(PLAZA))
	await _up_the_step()
	await _through_the_gate_to_the_top()
	await _nut_then_flag()


## 南の崖から飛び降りて、北の洞くつの奥のグローブを着ける。
func _fetch_the_gloves() -> void:
	if _me().global_position.y > 10.0:
		await _route([Vector3(-5.5, 16, 14.5), Vector3(-5.5, 0, 9.0), Vector3(-10.5, 0, -8.0)])
	await _route([Vector3(-10.5, 0, -24.0), Vector3(-8.5, 0, -29.5)])
	await _pick_and_wear(Vector3(-7.5, 0, -30.5), RuleVessel.Part.HANDS)
	await _route([Vector3(-8.5, 0, -25.0), Vector3(-10.0, 0, -20.0), Vector3(-10.0, 0, -8.0)])


## グローブがあれば段は登れる。石は初めから重しに使える。
func test_gloves_climb_the_shelf_and_the_bunnys_block() -> void:
	await _enter(ID)
	await _fetch_the_gloves()
	assert_true(await _step_warp(Vector3(-3.5, 0, -8.5)))
	await _send_the_crate_and_follow()
	await _shove(CRATE, BACK, 2, Vector3(-1.4, -0.5, 0))
	await _route([Vector3(5.5, 8, -17.6), Vector3(8.0, 10, -17.8)])
	await _through_the_gate_to_the_top()
	await _free_the_exit(Vector3(0.5, 20, -17.5))
	await _route([Vector3(-3.5, 20, -20.0), Vector3(-3.5, 20, -28.0), Vector3(-6.0, 24, -28.0)])
	await _ring("terrace_bell")
	await _walk_to(Vector3(-2.0, 20, -26.0))
	assert_true(await _step_warp(Vector3(0.5, 20, -20.5)))
	await _walk_into_goal()
	assert_true(await _cleared())


## 関所: 石の二段跳びでは旗の柱へ届かず、グローブでも雪庇の下で止まる。
func test_the_gap_and_the_eaves_hold() -> void:
	await _enter(ID)
	await _route([Vector3(-4.0, 16, 22.5), Vector3(-10.5, 16, 21.0)])
	await _shove(CRATE, FORWARD, 2, Vector3(0, -0.5, 1.6))
	await _drive(CRATE, RIGHT, Vector3(0, -0.5, 1.2), func(at: Vector3i) -> bool: return at.x == 1)
	await _shove(CRATE, FORWARD, 1, Vector3(-1.4, -0.5, 0.8))
	assert_false(await _ride_leap(CRATE, Vector3(1.5, 16, 3.5)), "leapt to the flag")
	assert_lt(_me().global_position.y, 14.0, "fell short of the pillar's top")
	await _route([Vector3(-9.0, 0, 6.0), Vector3(-10.5, 0, -8.0), Vector3(-10.5, 0, -24.0)])
	await _fetch_the_gloves()
	for foot: Vector3 in [Vector3(-14.5, 0, -6.0), Vector3(17.5, 0, -6.5)]:
		await _route([Vector3(foot.x, 0, -4.0)])
		var top := await _jump_against(foot, foot + Vector3(0, 0, -30), 600)
		assert_gt(top, 12.0, "climbs the ice")
		assert_lt(top, 19.0, "stopped under the eaves from %s" % foot)


## 天井の下: ワープで着いた石も人も棚の床に立ち、登る力を貸した石は天井で止まる（山の上へ抜けない）。
func test_a_climbing_stone_stops_at_the_ceiling() -> void:
	await _enter(ID)
	await _route([Vector3(-5.5, 16, 14.5), Vector3(-5.5, 0, 9.0), Vector3(-10.5, 0, -8.0)])
	await _route([Vector3(-10.5, 0, -24.0), Vector3(-8.5, 0, -29.5)])
	await _pick(Vector3(-7.5, 0, -30.5), CLIMB)
	await _route([Vector3(-8.5, 0, -25.0), Vector3(-10.0, 0, -20.0), Vector3(-10.0, 0, -8.0)])
	assert_true(await _step_warp(Vector3(-3.5, 0, -8.5)))
	await _send_the_crate_and_follow()
	assert_almost(_me().global_position.y, 8.0, 0.1, "stands on the ledge, not on the cliff")
	await _shove(CRATE, FORWARD, 2, Vector3(-1.4, -0.5, 0))
	await _lend(_block(CRATE), _slot_of(CLIMB), TriggerMode.Kind.NONE)
	await wait_physics_frames(400)
	assert_gt(_block(CRATE).global_position.y, 11.0, "climbed the back wall")
	assert_lt(_block(CRATE).global_position.y, 14.0, "stopped under the ceiling")
