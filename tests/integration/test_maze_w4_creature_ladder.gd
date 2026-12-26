extends "res://tests/integration/maze_play.gd"
## 生き物のはしご（ソロ）の立体迷路。外の樹皮を回る道と、うさぎの棚を自分も登る近道を、操作だけで通す。

const BUNNY := "bunny"


## 底の石を棚に寄せて、うさぎを 1 つめの待ち場所（板の棚）まで登らせ、下から力を取り戻す。
func _send_the_bunny_to_the_perch() -> void:
	await _route([Vector3(0.5, 0, 18), Vector3(0.5, 0, 4), Vector3(2.5, 0, 0.5)])
	await _shove("ladder_stone", FORWARD, 4, Vector3(0, -0.5, 1.6))
	assert_eq(_block("ladder_stone").cell(), Vector3i(2, 0, -6), "against the low shelf")
	await _walk_to(_creature(BUNNY).global_position + Vector3(-1.4, 0, 0), 0.5)
	await _give_creature(BUNNY, [_slot_of(JUMP), _slot_of(RIGHT)])
	assert_true(await _wait_door("root_bridge", true, 1800), "the waiting bunny holds the bridge")
	await _walk_to(Vector3(-4.6, 0, 1.0), 0.3)
	await _recall_creature(BUNNY)
	await wait_physics_frames(200)
	assert_true(_door_closed("root_bridge"), "the bunny stays where it stands")


## 回廊の石を窓から落として次の段を作り、投げ渡した力でうさぎを巣へ。
func _drop_the_second_rung_and_go_up() -> void:
	await _shove("gallery_stone", BACK, 3, Vector3(0, -0.5, -1.6))
	await _shove("gallery_stone", RIGHT, 4, Vector3(-1.0, -0.5, 0))
	await wait_physics_frames(60)
	assert_eq(_block("gallery_stone").cell(), Vector3i(-7, 4, 3), "fell onto the perch shelf")
	await _walk_to(Vector3(-7.7, 9, 3.5), 0.2)
	await _throw_lend(_creature(BUNNY), _slot_of(JUMP), TriggerMode.Kind.NONE)
	await _throw_lend(_creature(BUNNY), _slot_of(RIGHT), TriggerMode.Kind.NONE)
	assert_true(await _wait_wish(BUNNY))
	await _route([Vector3(-10.5, 9, 3.5), Vector3(-10.5, 9, 11), Vector3(0.5, 9, 9.5)])
	await _recall_creature(BUNNY)
	assert_true(await _wait_door("crown_gate", false))
	await _route([Vector3(0.5, 9, 11), Vector3(10.5, 9, 11), Vector3(10.5, 16, -7)])
	await _walk_into_goal([Vector3(7, 16, -9), Vector3(0.5, 16, -9), Vector3(0.5, 16, 11)])
	assert_true(await _cleared())


func test_around_the_bark_while_the_bunny_holds_the_root() -> void:
	await _enter(World4Stages.LADDER_ID)
	await _send_the_bunny_to_the_perch()
	await _route(
		[Vector3(0.5, 0, 6), Vector3(0.5, 0, 22), Vector3(12, 0, 21), Vector3(20.5, 0, 11)]
	)
	await _route([Vector3(20.5, 8, -9), Vector3(20.5, 8, -20.5), Vector3(-10.5, 8, -20.5)])
	await _route([Vector3(-10.5, 8, -12), Vector3(-10.5, 9, -3)])
	await _drop_the_second_rung_and_go_up()


func test_ride_the_first_stone_and_climb_the_bunnys_own_ladder() -> void:
	await _enter(World4Stages.LADDER_ID)
	await _send_the_bunny_to_the_perch()
	# 底の石を南の棚（高さ 6）のそばまで戻し、乗って跳ねる
	await _shove("ladder_stone", BACK, 10, Vector3(-1.6, -0.5, 0))
	await _shove("ladder_stone", LEFT, 5, Vector3(0, -0.5, -1.6))
	await _leap_from("ladder_stone", Vector3(-4.3, 6, 4.7))
	await _route([Vector3(-2.5, 7, 6.5), Vector3(0.5, 8, 7), Vector3(0.5, 9, 10.5)])
	await _route([Vector3(-10.5, 9, 11), Vector3(-10.5, 9, -3)])
	await _drop_the_second_rung_and_go_up()


## 関所: うさぎがいなければ根の橋は無く、走って跳んでも渡れない。底の石に乗っても回廊（高さ 9）には届かない。
func test_neither_a_running_jump_nor_a_stone_replaces_the_bunny() -> void:
	await _enter(World4Stages.LADDER_ID)
	await _route([Vector3(0.5, 0, 18), Vector3(0.5, 0, 4), Vector3(2.5, 0, 0.5)])
	assert_lt(await _ride_height("ladder_stone"), 7.9, "pit to the gallery")
	await _route([Vector3(0.5, 0, 6), Vector3(0.5, 0, 22), Vector3(12, 0, 21)])
	await _route([Vector3(20.5, 0, 11), Vector3(20.5, 8, -9), Vector3(20.5, 8, -20.5)])
	await _walk_to(Vector3(6.0, 8, -20.5))
	w.press_action(JUMP)
	assert_false(await _try_walk_to(Vector3(-7, 8, -20.5), 0.5, 180), "the gap is too wide")
	assert_lt(_me().global_position.y, 1.0, "fell to the roots, not out of the world")
