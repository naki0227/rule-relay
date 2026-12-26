extends "res://tests/integration/maze_play.gd"
## 持ち上げ台の段々（1-3 ソロ）: つづら折りの崖。台そのものを段にする道と、台で岩室へ上がって
## 中の石を落とす道を、操作だけで通す。

const STEPS := "w1_lift_steps"


func _low_step() -> void:
	await _walk_to(Vector3(-5.6, 0, -0.8))
	await _push_block("stone_low", LEFT)
	assert_eq(_block("stone_low").cell(), Vector3i(-4, 0, -3))


func _borrow() -> void:
	await _walk_to(Vector3(-7.8, 0, -1.2))
	await _recall_creature("critter")
	assert_true(_me().can(JUMP), "borrowed the animal's jump")


## T1 の戸口から崖の中を通って、T2 の窓へ。
func _inside_to_the_window() -> void:
	await _route([Vector3(-3.5, 1, -2.5), Vector3(-1.5, 2, -2.5), Vector3(1.5, 2, -4)])
	await _route([Vector3(1.5, 2, -14.5), Vector3(-1.4, 2, -16)])
	await _lift_up("shore_lift", Vector3(4.8, 2, -16.0), Vector3(8, 4, -17.5))
	await _route([Vector3(7.8, 4, -20.8), Vector3(-0.5, 8, -20.5), Vector3(-2.5, 8, -19.5)])
	await _walk_to(Vector3(-2.5, 8, -7))


## T1 の上の段の石を、くぼみを避けて南の列から落とす。
func _middle_step() -> void:
	await _over([Vector2(4, -6.5), Vector2(14.5, -6.5), Vector2(14.5, -2.5)], 5)
	await _walk_to(Vector3(12, 5, -2.5))
	await _push_block("stone_high", BACK)
	await _push_block("stone_high", BACK)
	assert_eq(_block("stone_high").cell(), Vector3i(10, 5, -2))
	await _shove("stone_high", LEFT, 3, Vector3(1.6, -0.5, 0))
	assert_eq(_block("stone_high").cell(), Vector3i(7, 3, -2))


func _up_to_the_top_lane() -> void:
	await _over([Vector2(14.5, -3), Vector2(14.5, -6.5), Vector2(-14.5, -6.5)], 10)
	await _route([Vector3(-14.5, 10, -10.5), Vector3(-8.5, 11, -10.5)])


func _down_to_the_animal() -> void:
	await _route([Vector3(-14.5, 10, -9), Vector3(-10.5, 9, -5.8), Vector3(-10.5, 0, -1.5)])


func _send_the_animal() -> void:
	var critter := _creature("critter")
	var beside := critter.global_position + Vector3(0.6, 0, 1.6)
	await _walk_to(beside, 0.5)
	await _give_creature("critter", [_slot_of(JUMP), _slot_of(RIGHT)])


func _to_the_flag() -> void:
	var home := await _wait_wish("critter", 5400)
	assert_true(home, "the animal is home (at %s)" % _creature("critter").global_position)
	assert_true(await _wait_door("flag_gate", false), "the nest opened the gate below")
	await _route([Vector3(-14.5, 0, -2), Vector3(-14.5, 0, -11)])
	await _walk_into_goal()
	assert_true(await _cleared())


func test_the_lift_itself_becomes_the_last_step() -> void:
	await _enter(STEPS)
	await _low_step()
	await _borrow()
	await _inside_to_the_window()
	await _middle_step()
	await _up_to_the_top_lane()
	await _hop_block("terrace_lift", BACK)
	assert_eq(
		_block("terrace_lift").cell(), Vector3i(-6, 11, -11), "out of its pit, under the riser"
	)
	await _down_to_the_animal()
	await _send_the_animal()
	await _to_the_flag()


func test_the_stone_from_the_cave_becomes_the_last_step() -> void:
	await _enter(STEPS)
	await _low_step()
	await _borrow()
	await _inside_to_the_window()
	await _middle_step()
	await _up_to_the_top_lane()
	await _lift_up("terrace_lift", Vector3(-7.3, 11, -11.5), Vector3(-4.0, 13, -11.0))
	await _walk_to(Vector3(0.2, 13, -14.6))
	await _shove("stone_spare", BACK, 5, Vector3(1.6, -0.5, 0))
	await _shove("stone_spare", LEFT, 4, Vector3(1.6, -0.5, 0))
	assert_eq(_block("stone_spare").cell(), Vector3i(-6, 11, -11))
	await _route([Vector3(-2, 13, -9.5), Vector3(-2, 8, -7), Vector3(-10, 0, -1)])
	await _send_the_animal()
	await _to_the_flag()


## 早まって動物に移動を渡しても、動物は次の切れ目の下で待ち、原っぱから力を取り返せる（詰まない）。
func test_sending_the_animal_too_early_can_be_taken_back() -> void:
	await _enter(STEPS)
	await _low_step()
	await _walk_to(Vector3(-7.8, 0, -1.2))
	await _give_creature("critter", [_slot_of(LEFT)])
	await wait_physics_frames(900)
	var critter := _creature("critter")
	assert_false(critter.is_wish_met(), "the middle riser stops it")
	assert_almost(critter.global_position.y, 3.0, 0.2, "it waits under the middle riser")
	await _over([Vector2(-6, 2), Vector2(critter.global_position.x, 0.8)], 0)
	await _recall_creature("critter")
	assert_true(_me().can(JUMP), "took the jump back from the lawn")


## まっすぐ落とした石は、くぼみにはまって段にならない。旗の戸は、巣に着くまで開かない。
func test_the_hollow_swallows_a_straight_push() -> void:
	await _enter(STEPS)
	await _low_step()
	await _borrow()
	await _inside_to_the_window()
	await _over([Vector2(4, -6.5), Vector2(14.5, -6.5), Vector2(14.5, -2.5)], 5)
	await _shove("stone_high", LEFT, 3, Vector3(1.6, -0.5, 0))
	assert_eq(_block("stone_high").cell(), Vector3i(7, 2, -4), "flush with the lane")
	assert_true(_door_closed("flag_gate"))
	await _walk_to(Vector3(5.6, 3, -2.5))
	await _hop_block("stone_high", BACK)
	assert_eq(_block("stone_high").cell(), Vector3i(7, 2, -3), "one row back")
	await _hop_block("stone_high", BACK)
	assert_eq(_block("stone_high").cell(), Vector3i(7, 3, -2), "and out of the hollow again")


## 真ん中の段の石を原っぱへ落としても、下から押して・跳ばして元の道へ戻せる。
func test_a_stone_on_the_lawn_climbs_back_to_the_lane() -> void:
	await _enter(STEPS)
	await _low_step()
	await _borrow()
	await _inside_to_the_window()
	await _over([Vector2(4, -6.5), Vector2(14.5, -6.5), Vector2(14.5, -2.5)], 5)
	await _slide("stone_high", BACK)
	assert_eq(_block("stone_high").cell().y, 0, "down on the lawn, not off the island")
	print("    on the lawn at ", _block("stone_high").cell())
	await _shove("stone_high", FORWARD, _block("stone_high").cell().z, Vector3(1.4, -0.5, -0.6))
	await _shove("stone_high", LEFT, 8, Vector3(1.4, -0.5, 0.6))
	assert_eq(_block("stone_high").cell(), Vector3i(2, 0, 0), "below the low lane")
	await _hop_block("stone_high", FORWARD)
	assert_eq(_block("stone_high").cell(), Vector3i(2, 2, -1), "two steps up in one hop")
	await _hop_block("stone_high", RIGHT)
	assert_eq(_block("stone_high").cell(), Vector3i(3, 3, -1))
	await _route([Vector3(1.0, 0, 1.5), Vector3(-5, 0, 0.6), Vector3(-3.5, 1, -2.5)])
	await _over([Vector2(-1, -2.5), Vector2(1.8, -1.8)], 2)
	await _shove("stone_high", RIGHT, 1, Vector3(-1.2, -1.5, 0.2))
	await _shove("stone_high", RIGHT, 3, Vector3(-0.9, -0.5, -1.1))
	assert_eq(_block("stone_high").cell(), Vector3i(7, 3, -1), "the middle step is mended")


## 旗の見える窓は、石に乗って跳ねても通れない（のぞくだけ）。
func test_the_flag_window_is_only_to_look_through() -> void:
	await _enter(STEPS)
	await _low_step()
	await _borrow()
	await _over([Vector2(-6, 0.8), Vector2(-4.5, -1.2)], 0)
	await _shove("stone_low", LEFT, 5, Vector3(0.6, -0.5, 1.5))
	print("    window stone at ", _block("stone_low").cell())
	await _push_block("stone_low", FORWARD)
	assert_eq(_block("stone_low").cell(), Vector3i(-9, 0, -4), "right under the window")
	assert_false(await _try_leap_from("stone_low", Vector3(-8.5, 2, -7.5)))
	assert_gt(_me().global_position.z, -5.0, "still outside")
