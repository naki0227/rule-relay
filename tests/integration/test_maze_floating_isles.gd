extends "res://tests/integration/sky_play.gd"
## 浮島めぐり（ソロ）の立体迷路。発射台の「投げる」を塔の中から取り戻す道と、石を下の島へ落とす道。

const ID := StageCatalog.FLOATING_ID
const TOWER := Vector3(0.5, 0, -7.5)
const NOOK := Vector3i(1, 8, 1)


func _spiral(from: int, to: int) -> void:
	await _climb_helix(TOWER, 4.6, PI / 2.0 + TAU * from / 8.0, from, to)


func _launcher_into_the_nook() -> void:
	await _enter(ID)
	await _shove("launcher", RIGHT, 7, Vector3(-0.4, -0.5, 1.6))
	await _shove("launcher", FORWARD, 2, Vector3(0, -0.5, 1.6))
	assert_eq(_block("launcher").cell(), NOOK, "in the nook")
	await _arm("launcher")
	assert_true(await _wait_until_rung("root_bell"), "the ball fell onto the bell")


## 北の庭: 石を崖ぎわへ寄せ、跳ねて上の島へ。
func _yard_and_summit() -> void:
	await _walk_to(Vector3(0.5, 12, -17.0))
	await _shove("yard_stone", FORWARD, 3, Vector3(0, -0.5, 1.6))
	await _vault("yard_stone", Vector3(3.5, 18, -27.5))
	await _walk_to(Vector3(-4.5, 18, -30.0))
	await _ring("north_bell")
	assert_true(await _wait_door("summit_bridge", true), "the bridge rose")
	await _route([Vector3(5.5, 18, -28.5), Vector3(12.5, 18, -28.5)])
	await _walk_into_goal()
	assert_true(await _cleared())


func _nut_from_the_window() -> void:
	await _walk_to(Vector3(-7.4, 11, -7.5), 0.4)
	assert_true(_sees(_creature("isle_creature")), "the window looks at the isle")
	await _lend_by_throwing(_creature("isle_creature"), _slot_of(THROW))
	assert_true(await _wait_until_rung("nut_bell"), "the nut rang the bell")
	await _walk_to(Vector3(-4.8, 10, -7.5), 0.4)


func test_take_the_throw_back_from_inside() -> void:
	await _launcher_into_the_nook()
	await _route([Vector3(-9.0, 8, 3.0), Vector3(-9.0, 0, -0.5), Vector3(-9.8, 0, -6.5)])
	await _route([Vector3(-7.6, 0, -13.8), Vector3(-4.0, 0, -18.5), Vector3(0.5, 0, -18.5)])
	await _wait_door("root_door", false)
	await _route([Vector3(0.5, 0, -12), Vector3(0.5, 0, -3.5)])
	await _spiral(1, 7)
	await _walk_to(Vector3(1.4, 8, -1.2))
	await _disarm("launcher")
	await _spiral(9, 10)
	await _nut_from_the_window()
	await _spiral(11, 12)
	await _yard_and_summit()


func test_drop_the_stone_to_the_lower_isle() -> void:
	await _enter(ID)
	# 先に生き物へ渡してしまうと、もう発射台は使えない
	await _walk_to(Vector3(-12.0, 8, 3.5))
	await _lend_by_throwing(_creature("isle_creature"), _slot_of(THROW))
	assert_true(await _wait_until_rung("nut_bell"), "the nut rang the bell")
	await _shove("drop_stone", RIGHT, 7, Vector3(0, -0.5, 1.6))
	await wait_physics_frames(60)
	assert_lt(_block("drop_stone").cell().y, 1, "the stone fell to the lower isle")
	await _walk_to(Vector3(12.0, 8, 9.5))
	await _walk_to(Vector3(13.5, 0, 10.5))
	await _send("drop_stone", FORWARD, Vector3i(13, 0, -8))
	await _shove("drop_stone", LEFT, 2, Vector3(0, -0.5, 1.6))
	await _vault("drop_stone", Vector3(9.5, 6, -7.5))
	await _route([Vector3(5.5, 6, -7.5)])
	await _spiral(7, 12)
	await _yard_and_summit()


## 関所: 鐘が鳴りやむ前に走っても、塔の戸には間に合わない。取り戻すのは中からでないと意味がない。
func test_gate_the_door_shuts_before_a_runner_gets_there() -> void:
	await _launcher_into_the_nook()
	await _walk_to(Vector3(-0.2, 8, 1.5))
	await _disarm("launcher")
	await _route([Vector3(-9.0, 8, 3.0), Vector3(-9.0, 0, -0.5), Vector3(-9.8, 0, -6.5)])
	await _route([Vector3(-7.6, 0, -13.8), Vector3(-4.0, 0, -18.5)])
	assert_true(_door_closed("root_door"), "too late")


## 関所: 出発の島の石で跳んでも、塔の西の窓には届かない。
func test_gate_the_west_window_is_too_far_to_vault() -> void:
	await _enter(ID)
	await _shove("drop_stone", LEFT, 11, Vector3(0, -0.5, 1.6))
	await _shove("drop_stone", FORWARD, 5, Vector3(0, -0.5, 1.6))
	assert_eq(_block("drop_stone").cell(), Vector3i(-5, 8, 2), "at the nearest edge")
	assert_false(await _vault_reaches("drop_stone", Vector3(-8.0, 11, -6.8), 3.0), "too far")
