extends "res://tests/integration/maze_play.gd"
## 押し石の小道（1-4 ソロ）: うねる長い土手。溝を全部直してからひなを放す道と、渡り終えた石を次の溝へ使い回す道。

const PATH := "w1_push_path"


func _borrow() -> void:
	await _walk_to(_creature("kit").global_position + Vector3(1.4, 0, 0), 0.5)
	await _recall_creature("kit")
	assert_true(_me().can(JUMP), "borrowed the chick's jump")


## 一つめの溝: 土手の上の石を、遠い側（北）まで押す。
func _first_trench() -> void:
	await _route([Vector3(-14.5, 0, 6), Vector3(-14.5, 1, 3), Vector3(-14.8, 2, 0.6)])
	await _shove("stone_bank", FORWARD, 2, Vector3(0.9, -0.5, 1.4))
	await _push_block("stone_bank", FORWARD)
	assert_eq(_block("stone_bank").cell(), Vector3i(-16, 0, -5), "under the far bank")


## 二つめの溝: 原っぱの石を遠い側（東）の列へそろえ、跳ばせて南から入れる。
func _second_trench_from_the_lawn() -> void:
	await _shove("stone_lawn", RIGHT, 2, Vector3(0, -0.5, 1.6))
	await _shove("stone_lawn", FORWARD, 2, Vector3(0, -0.5, 1.6))
	await _walk_to(_block("stone_lawn").global_position + Vector3(0, -0.5, 1.6), 0.4)
	await _hop_block("stone_lawn", FORWARD)
	assert_eq(_block("stone_lawn").cell(), Vector3i(-11, 1, -9))


## 三つめの溝: 土手の下をくぐり、物見の岩の中を登って、上から遠い側（西）へ落とす。
func _third_trench_from_above() -> void:
	await _route([Vector3(6.5, 0, -6), Vector3(6.5, 0, -14), Vector3(6.5, 0, -26)])
	await _route([Vector3(6.5, 0, -35.5), Vector3(5.5, 0, -39.5)])
	await _over([Vector2(-5.5, -39.5), Vector2(-7.5, -39.8), Vector2(-10.5, -42.5)], 9)
	await _over([Vector2(-3, -42.5), Vector2(-1.5, -39)], 13)
	await _push_block("stone_look_out", LEFT)
	await _shove("stone_look_out", BACK, 5, Vector3(-1.0, -0.5, -1.4))
	await wait_physics_frames(40)
	assert_eq(_block("stone_look_out").cell(), Vector3i(0, 9, -33))


func _back_to_the_lawn() -> void:
	await _over([Vector2(-2.5, -38.5), Vector2(-7.5, -38.5), Vector2(-7.5, -26)], 0)
	await _route([Vector3(6.5, 0, -18), Vector3(6.5, 0, -6)])


func _to_the_flag() -> void:
	var home := await _wait_wish("kit", 6000)
	assert_true(home, "the chick is home (at %s)" % _creature("kit").global_position)
	assert_true(await _wait_door("sky_bridge", true), "the nest raised the bridge")
	await _route(
		[
			Vector3(12.5, 0, -6.5),
			Vector3(15.5, 0, -8.5),
			Vector3(16.5, 0, -9.5),
			Vector3(32.6, 0, -9.5)
		]
	)
	await _walk_into_goal()
	assert_true(await _cleared())


func test_mend_all_three_trenches_then_let_the_chick_go() -> void:
	await _enter(PATH)
	await _borrow()
	await _first_trench()
	await _over([Vector2(-12, -1)], 0)
	await _second_trench_from_the_lawn()
	await _third_trench_from_above()
	await _back_to_the_lawn()
	await _walk_to(Vector3(-12, 0, 6.5))
	await _give_creature("kit", [_slot_of(JUMP), _slot_of(RIGHT)])
	await _to_the_flag()


func test_take_the_first_stone_along_after_the_chick_has_crossed() -> void:
	await _enter(PATH)
	await _borrow()
	await _first_trench()
	await _over([Vector2(-12, -1), Vector2(-12, 6.5)], 0)
	await _give_creature("kit", [_slot_of(JUMP), _slot_of(RIGHT)])
	await wait_physics_frames(900)
	var kit := _creature("kit")
	assert_almost(kit.global_position.y, 3.0, 0.2, "it waits before the second trench")
	await _route([Vector3(-12, 0, -4), Vector3(-19.5, 0, -4), Vector3(-20.5, 0, -13.8)])
	await _walk_to(Vector3(kit.global_position.x, 0, -13.8))
	await _recall_creature("kit")
	assert_true(_me().can(JUMP), "took the jump back from below")
	await _route([Vector3(-20.5, 0, -13.8), Vector3(-19.5, 0, -4), Vector3(-17.6, 0, -4)])
	await _hop_block("stone_bank", FORWARD)
	assert_eq(_block("stone_bank").cell(), Vector3i(-16, 2, -6), "out of the trench")
	await _route([Vector3(-12, 0, -4), Vector3(-12, 0, 6), Vector3(-14.5, 0, 6)])
	await _over([Vector2(-14.5, 0.6), Vector2(-14.5, -2.4)], 2)
	await _jump_across(Vector3(-14.5, 2, -2.5), Vector3(-14.5, 2, -6.5))
	await _push_block("stone_bank", FORWARD)
	await _hop_block("stone_bank", FORWARD)
	await _push_block("stone_bank", FORWARD)
	assert_eq(_block("stone_bank").cell(), Vector3i(-16, 3, -9), "up on the bank")
	await _walk_to(Vector3(-14.5, 3, -8.5))
	for i in 5:
		await _push_block("stone_bank", RIGHT)
	await wait_physics_frames(30)
	assert_eq(
		_block("stone_bank").cell(), Vector3i(-11, 1, -9), "the same stone mends the next one"
	)
	await _over([Vector2(-13.0, -6.5)], 0)
	await _third_trench_from_above()
	await _over([Vector2(-2.5, -38.5), Vector2(-7.5, -38.5), Vector2(-7.5, -26)], 0)
	await _over([Vector2(-7.5, -15), Vector2(kit.global_position.x, -13.8)], 0)
	await _give_creature("kit", [_slot_of(JUMP), _slot_of(RIGHT)])
	await _route([Vector3(-7.5, 0, -16), Vector3(6.5, 0, -16), Vector3(6.5, 0, -6)])
	await _to_the_flag()


## 近い側に置いた石は段にならない。押し直せば直る。
func test_a_stone_under_the_near_bank_is_not_a_step() -> void:
	await _enter(PATH)
	await _borrow()
	await _route([Vector3(-14.5, 0, 6), Vector3(-14.5, 1, 3), Vector3(-14.8, 2, 0.6)])
	await _shove("stone_bank", FORWARD, 2, Vector3(0.9, -0.5, 1.4))
	assert_eq(_block("stone_bank").cell(), Vector3i(-16, 0, -4))
	await _over([Vector2(-12, -1), Vector2(-12, 6.5)], 0)
	await _give_creature("kit", [_slot_of(JUMP), _slot_of(RIGHT)])
	await wait_physics_frames(700)
	assert_gt(_creature("kit").global_position.z, -4.0, "the chick will not go down there")
	assert_true(_creature("kit").global_position.y > 1.5, "it waits on the near bank")
	await _route([Vector3(-12, 0, -3.5), Vector3(-13.4, 0, -3.5)])
	await _push_block("stone_bank", FORWARD)
	await wait_physics_frames(700)
	assert_lt(_creature("kit").global_position.z, -5.5, "one more push and it crosses")


## 石を岸の先まで運び、昇りながら自分も跳んでも、旗の小島には届かない。
func test_the_flag_islet_is_too_far_to_leap() -> void:
	await _enter(PATH)
	await _borrow()
	await _walk_to(Vector3(-11, 0, -5))
	await _shove("stone_lawn", RIGHT, 27, Vector3(-1.4, -0.5, 1.2))
	await _shove("stone_lawn", FORWARD, 4, Vector3(1.0, -0.5, -1.2))
	await _shove("stone_lawn", RIGHT, 3, Vector3(0, -0.5, 1.6))
	assert_eq(_block("stone_lawn").cell(), Vector3i(17, 0, -10), "at the tip of the shore")
	await _try_leap_from("stone_lawn", Vector3(32, 0, -9.5))
	var fell := _me().global_position
	assert_true(fell.x < 29.0 or fell.y < -2.0, "short of the islet (at %s)" % fell)


## 三つめの溝で石を南へ滑らせきっても、受け皿の縁で止まり、北へ押し戻せる。
func test_the_third_trench_catches_a_stone_that_slides_through() -> void:
	await _enter(PATH)
	await _borrow()
	await _third_trench_from_above()
	await _walk_to(Vector3(0.5, 13, -34.5))
	await _slide("stone_look_out", BACK)
	assert_eq(_block("stone_look_out").cell(), Vector3i(0, 9, -29), "the lip holds it")
	await _slide("stone_look_out", FORWARD)
	assert_eq(_block("stone_look_out").cell(), Vector3i(0, 9, -33), "and it comes back")
