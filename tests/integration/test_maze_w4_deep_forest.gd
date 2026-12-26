extends "res://tests/integration/maze_play.gd"
## 森の奥（ソロ）の立体迷路。枝の先で待たせた動物が、鐘の 8 秒で沼を渡る。木の実の道と発射台の道を操作だけで通す。

const START := Vector3(-15.5, 0, 16.5)
const BEAST := Vector3(17.5, 0, 16.5)
const NUT := Vector3(-15.5, 0, -13.5)
const FLAG := Vector3(16.5, 0, -13.5)
const TIP := AABB(Vector3(14, 9.5, 0), Vector3(5, 2, 4))


func _around(middle: Vector3, radius: float, angle: float, height: int) -> Vector3:
	var turn := deg_to_rad(angle)
	return Vector3(middle.x + cos(turn) * radius, height, middle.z + sin(turn) * radius)


## はじめの木を登って、木の実の子のジャンプを借りる（自分のと合わせて 2 つ持つ）。
func _borrow_the_kits_jump() -> void:
	await _walk_to(Vector3(-15.5, 0, 23.5))
	await _climb_spiral(START, 4.2, 85, -25, Vector2i(1, 8))
	await _to_the_kit()
	await _recall_creature("kit")


func _to_the_kit() -> void:
	await _route([Vector3(-16.0, 8, -5), Vector3(-10.5, 8, -5.5)])


## 沼の下をくぐって、けものに力を渡し、同じ道で枝へ戻る。
func _send_the_beast_and_return() -> void:
	await _route([Vector3(-16.0, 8, -5), Vector3(-16.0, 8, 11)])
	for h in range(8, -7, -1):
		await _walk_to(_around(START, 4.2, 260.0 - 25.0 * (h + 6), h), 0.6)
	await _route([Vector3(-9.5, -7, 16.5), Vector3(12, -7, 16.5)])
	await _climb_spiral(BEAST, 3.4, 180, 30, Vector2i(-6, 0))
	await _walk_to(Vector3(23.4, 0, 17.0))
	await _give_creature("forest_wish", [_slot_at_hand(JUMP), _slot_of(LEFT)])
	await _route([Vector3(23.4, 0, 16.5), Vector3(20.5, 0, 16.5)])
	for h in range(-1, -7, -1):
		await _walk_to(_around(BEAST, 3.4, 180.0 + 30.0 * (h + 6), h), 0.6)
	await _route([Vector3(12, -7, 16.5), Vector3(-9.5, -7, 16.5), Vector3(-14.0, -7, 14.5)])
	await _climb_spiral(START, 4.2, 260, -25, Vector2i(-6, 0))
	await _climb_spiral(START, 4.2, 85, -25, Vector2i(1, 8))
	await _to_the_kit()
	assert_true(await _wait_creature_in("forest_wish", TIP), "the beast waits at the tip")


func _seat_the_kit() -> void:
	await _give_creature("kit", [_slot_at_hand(JUMP), _slot_of(RIGHT)])
	assert_true(await _wait_wish("kit"), "the kit is on its knot")


func _over_the_bridge_to_the_flag() -> void:
	assert_true(await _wait_wish("forest_wish"), "the beast crossed while the bell rang")
	assert_true(await _wait_door("forest_bridge", true), "and holds the high bridge")
	await _walk_to(Vector3(-9.0, 8, -7.0), 0.4)
	await _recall_creature("kit")
	assert_true(_creature("kit").is_wish_met(), "the kit stays without its jump")
	await _route([Vector3(-12.5, 8, -5.5), Vector3(-15.5, 8, -6.5)])
	await _climb_spiral(NUT, 7.0, 126, 36, Vector2i(9, 14))
	await _route([Vector3(-10.5, 14, -18.8), Vector3(8.5, 14, -18.5), Vector3(13.0, 14, -17.5)])
	await _climb_spiral(FLAG, 4.0, 285, 51, Vector2i(15, 20))
	await _walk_into_goal([Vector3(6.0, 20, -14.0)])
	assert_true(await _cleared())


func test_the_beast_waits_then_the_kit_rings() -> void:
	await _enter(World4Stages.DEEP_FOREST_ID)
	await _borrow_the_kits_jump()
	await _send_the_beast_and_return()
	await _seat_the_kit()
	await _throw_lend(_creature("kit"), _slot_of(THROW), TriggerMode.Kind.NONE)
	assert_true(await _wait_until_rung("cage_bell"), "the nut rang the bell")
	await _over_the_bridge_to_the_flag()


func test_the_launcher_rings_after_the_nut_was_wasted() -> void:
	await _enter(World4Stages.DEEP_FOREST_ID)
	await _walk_to(Vector3(-15.5, 0, 23.5))
	await _climb_spiral(START, 4.2, 85, -25, Vector2i(1, 8))
	await _to_the_kit()
	await _give_creature("kit", [_slot_of(RIGHT)])
	assert_true(await _wait_wish("kit"), "the kit is on its knot")
	await _throw_lend(_creature("kit"), _slot_of(THROW), TriggerMode.Kind.NONE)
	assert_true(await _wait_until_rung("cage_bell"), "too early")
	await _walk_to(Vector3(-9.0, 8, -7.0), 0.4)
	await _recall_creature("kit")
	await _send_the_beast_and_return()
	await wait_physics_frames(300)
	assert_false(_creature("forest_wish").is_wish_met(), "the root is down again")
	assert_false(_door_closed("forest_bridge"))
	var launcher := _block("launcher")
	await _walk_to(Vector3(-7.6, 8, -4.5), 0.3)
	await _throw_lend(launcher, _slot_of(RIGHT), SHOT)
	await _fire(RIGHT)
	await wait_physics_frames(30)
	await _throw_lend(launcher, _slot_of(THROW), TriggerMode.Kind.NONE)
	assert_true(await _wait_until_rung("cage_bell"), "the launcher rang the bell")
	await _over_the_bridge_to_the_flag()


## 関所: 沼のふちは跳び越せず、鐘が鳴らなければ上の橋も沼の根も出ない。
func test_the_swamp_cannot_be_jumped() -> void:
	await _enter(World4Stages.DEEP_FOREST_ID)
	await _route([Vector3(-10.0, 0, 21.4), Vector3(-8.7, 0, 20.8)])
	w.press_action(JUMP)
	assert_false(await _try_walk_to(Vector3(-2.5, 0, 20.5), 0.5, 240), "the poison is too wide")
	assert_false(_door_closed("swamp_root"))
	assert_false(_door_closed("forest_bridge"))
