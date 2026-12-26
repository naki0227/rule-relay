extends "res://tests/integration/maze_side_play.gd"
## 歯車の渡し（ソロ）の立体迷路。手の届かない大歯車の上の箱を、先に持たせた力で離れて操る。

const TOWER := Vector3(-24.5, 0, 14.5)


## 桟橋から塔を登り、つり棚へ跳び移る。
func _to_the_loft() -> void:
	await _over(
		[Vector2(-6.5, 24), Vector2(-20.5, 24), Vector2(-22.5, 22.5), Vector2(-22.5, 18)], 0
	)
	await _climb_spiral(TOWER, 3.4, 167.1, 38.57, Vector2i(1, 13))
	await _hop_to_the_loft()


func _hop_to_the_loft() -> void:
	await _walk_to(Vector3(-24.0, 13, 9.5))
	await _jump_across(Vector3(-24.0, 13, 8.5), Vector3(-24.0, 13, 3.5))


## 箱を踏み台にして張り出しへ上がり、D を取って戻る。
func _take_the_right() -> void:
	await _leap_from("cog", Vector3(-22.5, 18, -2.0))
	await _pick(Vector3(-24.5, 18, -2.5), RIGHT)
	await _walk_to(Vector3(-24.5, 18, -1.5))
	_me().move_intent = Vector2.ZERO
	await _try_walk_to(Vector3(-24.5, 13, 1.5), 0.5, 240)


func _beside_the_box() -> void:
	await _walk_to(Vector3(-22.5, 13, 1.7), 0.3)


## 持たせる力を渡し、W を最後に渡して送り出す。
func _send(steers: Array[RuleAction.Kind], mode := SHOT) -> void:
	await _beside_the_box()
	for action in steers:
		await _lend(_block("cog"), _slot_of(action), mode)
	await _lend(_block("cog"), _slot_of(FORWARD), REPEAT)


## 箱が cell に来て、そこで止まったままになるまで待つ。
func _rests_at(cell: Vector3i) -> bool:
	if not await _until_cell("cog", cell):
		return false
	await wait_physics_frames(110)
	return _block("cog").cell() == cell


## 塔を下り、渡り廊下から機関室へ。
func _down_to_the_hall() -> void:
	await _jump_across(Vector3(-24.0, 13, 4.0), Vector3(-24.0, 13, 9.5))
	for h in range(13, 5, -1):
		var turn := deg_to_rad(167.1 + 38.57 * (h - 1))
		await _walk_to(TOWER + Vector3(cos(turn) * 3.4, h, sin(turn) * 3.4), 0.6)
	await _route([Vector3(-19.0, 6, 14.5), Vector3(13.0, 6, 14.5)])


func _open_the_hall_and_take_the_left() -> void:
	await _send([RIGHT])
	assert_true(await _rests_at(Vector3i(0, 4, 2)), "the fixed tooth stops the box")
	w.press_action(RIGHT)
	assert_true(await _rests_at(Vector3i(1, 4, -1)), "one step east runs it to the first plate")
	assert_true(await _wait_door("cog_gate", false))
	await _down_to_the_hall()
	await _walk_to(Vector3(19.5, 6, 8.5))
	await _pick(Vector3(17.5, 6, 3.5), LEFT)


## 機関室からつり棚へ戻り、レバーで大歯車を空にする。
func _back_and_clear() -> void:
	await _route(
		[
			Vector3(19.5, 6, 8.5),
			Vector3(15.5, 6, 13.0),
			Vector3(13.0, 6, 14.5),
			Vector3(-20.0, 6, 14.5)
		]
	)
	await _climb_spiral(TOWER, 3.4, 0, 38.57, Vector2i(6, 13))
	await _hop_to_the_loft()
	await _pull_the_lever()


func _pull_the_lever() -> void:
	await _walk_to(Vector3(-20.8, 13, 3.4), 0.3)
	w.interact(null)
	assert_true(await _until_cell("cog", Vector3i(-22, 13, 0)), "the box comes home")
	assert_true(w.ledger.player_can(FORWARD, 1), "and so does what it carried")
	w.interact(null)
	assert_true(await _wait_door("piston_0", true))


## 屋根から寝かせた歯車へ渡り、巣の動物を助けて旗へ。
func _finish(spare: RuleAction.Kind) -> void:
	assert_true(await _wait_door("roof_bridge", true), "the bridge is up")
	await _down_to_the_hall()
	await _route([Vector3(15.5, 6, 13.0), Vector3(23.5, 6, 12.8)])
	await _route([Vector3(23.5, 12, 0.5), Vector3(18.5, 12, -0.5), Vector3(18.5, 12, -9.0)])
	await _walk_to(Vector3(16.6, 12, -15.5), 0.25)
	await _give_creature("wish", [_slot_of(spare), _slot_of(JUMP)])
	assert_true(await _wait_wish("wish"), "the step carries it to the nest")
	await _recall_creature("wish")
	assert_true(_creature("wish").is_wish_met())
	await _route([Vector3(20.5, 12, -15.0), Vector3(21.5, 12, -21.0)])
	await _jump_across(Vector3(21.5, 12, -24.4), Vector3(21.5, 12, -30.0))
	await _walk_to(Vector3(20.0, 12, -30.5))
	await _walk_into_goal([Vector3(8.0, 18, -30.5)])
	assert_true(await _cleared())


func test_two_turns_carried_from_the_start() -> void:
	await _enter("o1_1")
	await _to_the_loft()
	await _take_the_right()
	await _open_the_hall_and_take_the_left()
	await _back_and_clear()
	await _send([RIGHT, LEFT])
	assert_true(await _rests_at(Vector3i(0, 4, 2)))
	w.press_action(RIGHT)
	assert_true(await _rests_at(Vector3i(1, 4, -1)))
	w.press_action(LEFT)
	assert_true(await _rests_at(Vector3i(0, 4, -3)), "and one step back west to the second")
	await _finish(RIGHT)


func test_the_box_climbs_the_slanting_teeth_by_itself() -> void:
	await _enter("o1_1")
	await _to_the_loft()
	await _take_the_right()
	await _open_the_hall_and_take_the_left()
	await _back_and_clear()
	await _send([LEFT], REPEAT)
	assert_true(await _rests_at(Vector3i(-4, 4, 0)), "forward and left by turns")
	await _finish(RIGHT)


## 関所: 前進だけ・行き過ぎ・置き去りは、どれも手もとへ戻る。
func test_wrong_orders_come_home() -> void:
	await _enter("o1_1")
	await _to_the_loft()
	await _take_the_right()
	await _send([])
	assert_true(await _rests_at(Vector3i(0, 4, 2)), "forward alone only reaches the tooth")
	await _pull_the_lever()
	await _send([RIGHT], REPEAT)
	assert_true(await _until_cell("cog", Vector3i(0, 4, 5)))
	assert_true(await _until_cell("cog", Vector3i(-22, 13, 0)), "both at once run off the edge")
	await wait_physics_frames(30)
	await _beside_the_box()
	await _lend(_block("cog"), _slot_of(FORWARD), SHOT)
	await _fire(FORWARD)
	await _lend(_block("cog"), _slot_of(FORWARD), SHOT)
	assert_true(await _until_cell("cog", Vector3i(0, 4, 5)))
	await _fire(FORWARD)
	assert_true(await _until_cell("cog", Vector3i(0, 4, 4)), "it stops with nothing left")
	await _pull_the_lever()


## 関所: 箱を踏み台にしても大歯車にも向かいにも届かず、箱はつり棚から出られない。
func test_the_loft_keeps_its_box() -> void:
	await _enter("o1_1")
	await _to_the_loft()
	assert_false(await _ride_leap("cog", Vector3(-9.5, 13, 0.5)), "too far to the great gear")
