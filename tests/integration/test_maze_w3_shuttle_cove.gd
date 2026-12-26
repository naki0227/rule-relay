extends "res://tests/integration/sky_play.gd"
## 往復足場の入り江（ソロ）の立体迷路。舟を降りてから重しに送る道と、岸の石を 2 そう目の舟にする道。

const ID := World3Stages.SHUTTLE_COVE_ID
const SOUTH := Vector3i(4, 5, 1)
const CORNER := Vector3i(4, 5, -7)
const WEST := Vector3i(-5, 5, -7)
const NORTH := Vector3i(-5, 5, -13)
const EAST := Vector3i(9, 5, -7)
## 北から戻った舟は、幅 2 の幹の南の列に入る。
const BACK_LANE := Vector3i(0, 0, 1)


func _to_the_south_dock() -> void:
	await _enter(ID)
	assert_eq(_slot_of(JUMP), -1, "no jump in the cove")
	await _climb_bell_steps("south_bell", Vector3(-3.5, 0, 4.5), Vector3.RIGHT, 3)
	await _walk_to(Vector3(4.5, 6, 3.0))


## 南の船着き場から舟に乗り、付いている W と S を取って自分のものにする。
func _take_the_boat() -> void:
	await _board("south_boat", SOUTH)
	await _recall_all_from("south_boat")


func _send_the_lamb_up() -> void:
	await _walk_to(Vector3(11.5, 6, -5.8), 0.4)
	# 舟を東へ送るのに D が要るので、子ひつじには舟から取った余りの W を渡す
	await _give_creature("lamb", [_slot_of(FORWARD)])
	assert_true(await _wait_wish("lamb"), "the lamb hopped up its rock")


func _through_the_cave() -> void:
	assert_true(await _wait_door("cave_door", false), "the door is open")
	await _route([Vector3(-4.5, 6, -18), Vector3(-4.5, 6, -22), Vector3(-6.5, 6, -23.8)])
	await _climb_bell_steps("hall_bell", Vector3(-5.5, 6, -25.5), Vector3.RIGHT, 4)
	await _route([Vector3(4, 14, -25.5), Vector3(3.5, 14, -20.5), Vector3(-2, 14, -18)])
	await _walk_into_goal()
	assert_true(await _cleared())


func test_send_the_boat_back_as_a_weight() -> void:
	await _to_the_south_dock()
	await _take_the_boat()
	await _sail("south_boat", FORWARD, CORNER)
	await _sail("south_boat", RIGHT, EAST)
	assert_true(await _wait_door("cave_door", false), "the boat holds the plate down")
	await _send_the_lamb_up()
	await _board("south_boat", EAST)
	await _sail("south_boat", LEFT, WEST)
	assert_true(_door_closed("cave_door"), "it shuts behind the boat")
	await _sail("south_boat", FORWARD, NORTH)
	await _walk_to(Vector3(-4.5, 6, -14.6), 0.3)
	# くり返しの S を残すと、南の枝へそれていく。単発なら手もとに戻る
	for i in 7:
		assert_true(_sees(_block("south_boat")), "in sight from the dock")
		await _throw_lend(_block("south_boat"), _slot_of(BACK), SHOT)
		await _fire(BACK)
	assert_eq(_block("south_boat").cell(), WEST + BACK_LANE, "back at the corner")
	await _sail("south_boat", RIGHT, EAST + BACK_LANE)
	await _through_the_cave()


func test_the_pier_rock_is_a_second_boat() -> void:
	await _to_the_south_dock()
	await _take_the_boat()
	await _sail("south_boat", FORWARD, CORNER)
	await _sail("south_boat", RIGHT, EAST)
	await _walk_to(Vector3(10.8, 6, -6.5))
	await _send_the_lamb_up()
	# 東の船着き場から砂浜へ飛び降りて、南の段を上がり直す
	await _route(
		[
			Vector3(11.5, 6, -3.5),
			Vector3(8.2, 0, -3.5),
			Vector3(8.2, 0, -4.6),
			Vector3(1.5, 0, -4.6)
		]
	)
	await _walk_to(Vector3(-5.0, 0, 1.0))
	await _climb_bell_steps("south_bell", Vector3(-3.5, 0, 4.5), Vector3.RIGHT, 3)
	await _shove("pier_rock", LEFT, 3, Vector3(0, -0.5, 1.6))
	await _shove("pier_rock", FORWARD, 2, Vector3(0, -0.5, 1.6))
	assert_eq(_block("pier_rock").cell(), SOUTH, "the rock sits in the trough")
	await _board("pier_rock", SOUTH)
	await _sail("pier_rock", FORWARD, CORNER)
	await _sail("pier_rock", LEFT, WEST)
	await _sail("pier_rock", FORWARD, NORTH)
	await _walk_to(Vector3(-4.5, 6, -14.6), 0.3)
	await _through_the_cave()


## 関所: 舟が無いと、といの中からも船着き場からも北へは行けない。
func test_the_trough_needs_a_boat() -> void:
	await _to_the_south_dock()
	await _take_the_boat()
	await _walk_to(Vector3(4.5, 6, 2.6))
	await _sail("south_boat", FORWARD, CORNER)
	assert_false(await _try_walk_to(Vector3(-4.5, 6, -14.5), 0.4, 900), "the walls are too high")
	assert_lt(_me().global_position.y, 5.3, "down in the trough")
	assert_true(_door_closed("cave_door"))
