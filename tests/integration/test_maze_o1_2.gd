extends "res://tests/integration/maze_side_play.gd"
## 時計じかけの回廊（ソロ）の立体迷路。ひとつの鐘で開く 2 つの戸を、箱を挟んで順に抜ける。

const TOWER := Vector3(-19.5, 9, -19.5)
const DOWN: Array[Vector3] = [
	Vector3(0.7, 21, 6.5), Vector3(0.7, 21, -0.5), Vector3(8.4, 15, -0.5), Vector3(7.5, 15, -5.0)
]


## A を拾い、1 つ目の戸の箱に前進をくり返しで持たせて、鐘を鳴らす。
func _wedge_the_dial_gate() -> void:
	await _pick(Vector3(-4.5, 21, 14.5), LEFT)
	await _walk_to(Vector3(2.5, 21, 14.7), 0.25)
	await _lend(_block("cog_a"), _slot_of(FORWARD), REPEAT)
	await _strike()
	assert_true(await _until_cell("cog_a", Vector3i(2, 21, 9), 400), "the box is in the doorway")
	await _walk_to(Vector3(0.7, 21, 11.5))


func _strike() -> void:
	await _walk_to(Vector3(-11.4, 21, 24.0), 0.4)
	w.interact(w.bells_by_key["clock"])
	await wait_physics_frames(2)
	assert_true(w.activated.has("clock"))


## 中の戸の箱に、西向きの力を待たせておく。
func _ready_the_second_box() -> void:
	await _walk_to(Vector3(0.7, 21, 7.2))
	await _recall_all_from("cog_a")
	await _route(DOWN)
	await _walk_to(Vector3(-2.4, 15, -6.6), 0.3)
	await _lend(_block("cog_b"), _slot_of(LEFT), REPEAT)


## 挟んだままの戸を通って鐘へ戻り、もう一度鳴らして 2 つ目の戸に箱を挟む。
func _strike_again() -> void:
	await _route([DOWN[3], DOWN[2], DOWN[1], DOWN[0], Vector3(0.7, 21, 11.5)])
	await _strike()
	assert_true(await _until_cell("cog_b", Vector3i(-9, 15, -8), 400), "wedged in the second gate")
	await _walk_to(Vector3(0.7, 21, 11.5))
	await _route(DOWN)


## 戸は箱が抜けると閉じるので、先に自分がくぐってから、中から箱を外す。
func _roll_the_second_box_down() -> void:
	if _me().global_position.x > -9.0:
		await _walk_to(Vector3(-7.0, 15, -9.3), 0.3)
	await _walk_to(Vector3(-11.4, 15, -9.5), 0.3)
	await _recall_all_from("cog_b")
	await _push_block("cog_b", FORWARD)
	await _leave_with("cog_b", LEFT, REPEAT)
	assert_true(await _until_cell("cog_b", Vector3i(-21, 9, -9)), "it drops into the hall")


func _give_the_kit_its_way() -> void:
	await _walk_to(Vector3(-18.0, 9, -17.0), 0.4)
	await _give_creature("kit", [_slot_of(JUMP), _slot_of(LEFT)])
	assert_true(await _wait_wish("kit"), "the kit is in the nest")
	await _recall_creature("kit")
	assert_true(_creature("kit").is_wish_met())


func _climb_to_the_flag() -> void:
	await _climb_spiral(TOWER, 4.4, 180, 30, Vector2i(10, 27))
	await _walk_into_goal()
	assert_true(await _cleared())


## 解き方 1: 箱 1 つ。板に自分も乗ると開き、押し続けている箱が自分から戸口へ入る。
func test_one_box_rolls_from_the_plate_into_the_gate() -> void:
	await _enter("o1_2")
	await _wedge_the_dial_gate()
	await _ready_the_second_box()
	await _strike_again()
	await _roll_the_second_box_down()
	await _walk_to(Vector3(-19.4, 15, -8.5))
	await _walk_to(Vector3(-20.4, 9, -7.4), 0.4)
	await _recall_all_from("cog_b")
	await _leave_with("cog_b", FORWARD, REPEAT)
	assert_true(await _until_cell("cog_b", Vector3i(-21, 9, -12)))
	await _walk_to(Vector3(-20.5, 9, -10.5), 0.2)
	assert_true(await _until_cell("cog_b", Vector3i(-21, 9, -13)), "the box walks into the gate")
	await _route([Vector3(-22.4, 9, -11.0), Vector3(-22.4, 9, -15.4)])
	await _recall_all_from("cog_b")
	await _give_the_kit_its_way()
	await _climb_to_the_flag()


## 解き方 2: 1 つ目の戸の箱も連れて来て、箱 2 つを板に載せる。
func test_both_boxes_sit_on_the_plate() -> void:
	await _enter("o1_2")
	await _wedge_the_dial_gate()
	await _ready_the_second_box()
	await _strike_again()
	await _walk_to(Vector3(-7.4, 15, -7.4), 0.3)
	await _recall_all_from("cog_b")
	await _route([DOWN[3], DOWN[2], DOWN[1], DOWN[0]])
	await _push_block("cog_a", LEFT)
	await _leave_with("cog_a", FORWARD, REPEAT)
	assert_true(await _until_cell("cog_a", Vector3i(1, 15, -9)), "down the drop to its stop")
	await _route([DOWN[1], DOWN[2], DOWN[3], Vector3(2.4, 15, -7.0)])
	await _recall_all_from("cog_a")
	await _leave_with("cog_a", LEFT, REPEAT)
	assert_true(await _until_cell("cog_a", Vector3i(-21, 9, -9), 2300), "past the wedged box")
	await _walk_to(Vector3(-7.0, 15, -9.3), 0.3)
	await _walk_to(Vector3(-19.4, 15, -8.5))
	await _walk_to(Vector3(-20.4, 9, -7.4), 0.4)
	await _recall_all_from("cog_a")
	await _leave_with("cog_a", FORWARD, REPEAT)
	assert_true(await _until_cell("cog_a", Vector3i(-21, 9, -12)))
	await _walk_to(Vector3(-19.4, 9, -10.5))
	await _recall_all_from("cog_a")
	await _to_the_second_gate_again()
	await _roll_the_second_box_down()
	await _walk_to(Vector3(-19.4, 15, -8.5))
	await _walk_to(Vector3(-20.4, 9, -7.4), 0.4)
	await _recall_all_from("cog_b")
	await _leave_with("cog_b", FORWARD, REPEAT)
	assert_true(await _until_cell("cog_b", Vector3i(-21, 9, -11)))
	assert_true(await _wait_door("tower_gate", false), "two boxes hold the gate")
	await _walk_to(Vector3(-19.4, 9, -10.5))
	await _recall_all_from("cog_b")
	await _walk_to(Vector3(-22.4, 9, -10.0))
	await _walk_to(Vector3(-22.4, 9, -15.4))
	await _give_the_kit_its_way()
	await _climb_to_the_flag()


## 重さの間の外階段を登って、戸に挟んだままの箱の所へ戻る。
func _to_the_second_gate_again() -> void:
	await _walk_to(Vector3(-21.0, 9, -4.0))
	for i in 6:
		await _walk_to(Vector3(-19.5 + i, 10 + i, -4.0), 0.4)
	await _route([Vector3(-12.0, 15, -4.0), Vector3(-12.0, 15, -9.0)])


## 関所: 鐘を鳴らしてから走っても間に合わず、板はひとりの重さでは足りない。
func test_running_and_one_weight_are_not_enough() -> void:
	await _enter("o1_2")
	await _strike()
	await _try_walk_to(Vector3(0.7, 21, 10.8), 0.3, 400)
	assert_false(await _try_walk_to(Vector3(0.7, 21, 6.0), 0.3, 200), "too late for the gate")
