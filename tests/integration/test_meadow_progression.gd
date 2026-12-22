extends "res://tests/integration/world_playing.gd"
## 通常入場での地形・台帳・クリア判定を、操作だけで通す。

const SHOT := TriggerMode.Kind.SINGLE_SHOT


func before_each() -> void:
	super.before_each()
	director.classic_stages = false


func _route(points: Array[Vector3]) -> void:
	for at in points:
		await _walk_to(at)


func _push_at(target: Node3D, action: RuleAction.Kind) -> void:
	_lend(target, _slot_of(action), SHOT)
	await _fire(action)
	await wait_physics_frames(20)


func _push_block(key: String, action: RuleAction.Kind) -> void:
	await _push_at(_block(key), action)


func _give_animal(key: String, action: RuleAction.Kind) -> void:
	_lend(_creature(key), _slot_of(action), TriggerMode.Kind.NONE)
	await wait_physics_frames(5)


func _rests_on(key: String) -> bool:
	var ids := PackedInt32Array([1])
	return (w.clear_snapshot(ids, ids).supported as PackedStringArray).has(key)


func test_relay_recall_reuses_the_same_jump_in_the_other_cove() -> void:
	await _enter(StageCatalog.RELAY_ID)
	assert_false(_me().can(JUMP))
	await _walk_to(Vector3(-3.5, 0, -0.6))
	await _recall_all_from("bouncer")
	assert_eq(w.ledger.ability_count(JUMP, _me().player_id), 1)
	assert_false(await _try_walk_to(Vector3(-5.5, 2, -3.8), 0.3, 120))
	await _lift_up("bouncer", Vector3(-3.5, 0, -0.6), Vector3(-3.5, 2, -3.6))
	await _route([Vector3(-3.5, 2, -9.5), Vector3(4.5, 2, -10.5)])
	assert_false(
		await _try_walk_to(Vector3(5.5, 4, -14.5), 0.3, 180), "a normal jump is not enough"
	)
	assert_eq(director.last_clear_text, "")
	for n in range(3):
		await _walk_to(Vector3(5.7, 2, float(-9 - n) + 0.5))
		await _push_block("turn_lift", FORWARD)
	assert_eq(_block("turn_lift").cell(), Vector3i(4, 2, -12))
	await _route([Vector3(4.5, 2, -10.6), Vector3(4.5, 3, -11.5), Vector3(4.5, 4, -13.6)])
	await _walk_into_goal()
	assert_true(await _cleared())


func test_relay_ride_live_repeater_and_recall_from_its_upper_lip() -> void:
	await _enter(StageCatalog.RELAY_ID)
	await _walk_to(Vector3(-3.5, 0, -0.5))
	await _walk_to(Vector3(-3.5, 0, -1.5), 0.20)
	var at := Vector3(-3.5, 2, -3.55)
	for frame in 360:
		var ready := _me().position.y >= 2.0
		_face(at)
		_me().move_intent = Vector2.UP * -1.0 if ready else Vector2.ZERO
		if _me().position.z < -3.28:
			break
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_gt(_me().position.y, 1.9)
	assert_false(_me().can(JUMP), "the rising tile, not the player, still owns J")
	await _walk_to(Vector3(-3.5, 2, -3.55))
	await _recall_all_from("bouncer")
	await _route([Vector3(-3.5, 2, -9.5), Vector3(4.5, 2, -10.5)])
	# Two moves, then rising from the stone instead of moving it all the way to the cliff.
	for n in range(2):
		await _walk_to(Vector3(5.7, 2, float(-9 - n) + 0.5))
		await _push_block("turn_lift", FORWARD)
	await _walk_to(Vector3(4.5, 3, -10.5))
	_lend(_block("turn_lift"), _slot_of(JUMP), SHOT)
	w.press_action(JUMP)
	var target := Vector3(4.5, 4, -13.6)
	for frame in 110:
		_face(target)
		var moving := _me().position.y >= 3.8 and _me().position.z >= -13.45
		_me().move_intent = Vector2(0, 1) if moving else Vector2.ZERO
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_gt(_me().position.y, 3.9)
	assert_eq(_block("turn_lift").cell(), Vector3i(4, 2, -11))
	await _walk_into_goal()
	assert_true(await _cleared())


func _steps_borrow() -> void:
	await _walk_to(Vector3(-2.2, 0, 3.5))
	w.interact(_creature("critter"))
	await wait_physics_frames(4)
	assert_eq(w.ledger.ability_count(JUMP, _me().player_id), 1)


func _steps_climb() -> void:
	await _lift_up("shore_lift", Vector3(4.5, 0, 2.5), Vector3(4.5, 2, -1.6))
	await _lift_up("terrace_lift", Vector3(4.5, 2, -6.5), Vector3(4.5, 4, -9.7))


func _steps_make_upper() -> void:
	await _walk_to(Vector3(-2.5, 4, -10.4))
	await _push_block("stone_high", LEFT)
	assert_eq(_block("stone_high").cell(), Vector3i(-4, 4, -9))
	await _push_block("stone_high", BACK)
	assert_eq(_block("stone_high").cell(), Vector3i(-4, 2, -8))


func _steps_return() -> void:
	await _route(
		[
			Vector3(-3.5, 4, -10.5),
			Vector3(-3.5, 2, -5.5),
			Vector3(-2.5, 2, -1.5),
			Vector3(-2.5, 0, 2.5),
			Vector3(-2.2, 0, 3.5),
		]
	)


func test_steps_keep_and_return_a_jump_after_making_two_animal_steps() -> void:
	await _enter("w1_lift_steps")
	await _steps_borrow()
	await _steps_climb()
	await _steps_make_upper()
	await _steps_return()
	await _give_animal("critter", JUMP)
	await _give_animal("critter", RIGHT)
	await _walk_into_goal()
	assert_eq(director.last_clear_text, "", "upper repair alone cannot get the animal home")
	await _walk_to(Vector3(-2.5, 0, 0.5))
	await _push_block("stone_low", BACK)
	assert_eq(_block("stone_low").cell(), Vector3i(-4, 0, 0))
	assert_true(await _wait_creature_in("critter", w.def.clear_condition.carry_area("critter")))
	await _walk_into_goal()
	assert_true(await _cleared())


func test_steps_form_the_low_step_first_and_climb_without_the_shore_lift() -> void:
	await _enter("w1_lift_steps")
	await _walk_to(Vector3(-2.5, 0, 0.5))
	await _push_block("stone_low", BACK)
	await _steps_borrow()
	await _route([Vector3(-3.5, 1, 0.5), Vector3(-3.5, 2, -2.5), Vector3(4.5, 2, -5.5)])
	await _lift_up("terrace_lift", Vector3(4.5, 2, -6.5), Vector3(4.5, 4, -9.7))
	await _steps_make_upper()
	await _steps_return()
	await _give_animal("critter", JUMP)
	await _give_animal("critter", RIGHT)
	assert_true(await _wait_creature_in("critter", w.def.clear_condition.carry_area("critter")))
	await _walk_into_goal()
	assert_true(await _cleared())


func _carve(cell: Vector3i, action: RuleAction.Kind) -> Vector3i:
	await _push_at(w.terrain_target(cell), action)
	assert_true(w.promoted.has(cell), "the exposed gold edge really moved")
	return w.blocks[w.promoted[cell]].cell() if w.promoted.has(cell) else Vector3i.MAX


func _release_kit() -> void:
	await _walk_to(Vector3(0.8, 0, 3.5))
	if _me().can(JUMP):
		await _give_animal("kit", JUMP)
	await _give_animal("kit", RIGHT)


func test_path_work_from_below_without_ever_borrowing_the_chicks_jump() -> void:
	await _enter("w1_push_path")
	await _release_kit()
	await _walk_into_goal()
	assert_eq(director.last_clear_text, "", "a walk to the flag does not cross for the chick")
	await _walk_to(Vector3(7.5, 0, 0.5))
	assert_eq(await _carve(Vector3i(7, 1, -1), BACK), Vector3i(7, 0, 0))
	await _route([Vector3(8.5, 0, 1.65), Vector3(8.5, 0, -2.5), Vector3(8.5, 0, -7.6)])
	assert_eq(await _carve(Vector3i(7, 2, -8), BACK), Vector3i(7, 1, -7))
	assert_true(await _wait_creature_in("kit", w.def.clear_condition.carry_area("kit")))
	assert_false(_me().can(JUMP), "the chick kept the move all the way")
	await _route([Vector3(8.5, 0, -1.5), Vector3(7.5, 0, 2.5)])
	await _walk_into_goal()
	assert_true(await _cleared())


func test_path_west_two_cells_from_different_banks() -> void:
	await _enter("w1_push_path")
	await _walk_to(Vector3(0.8, 0, 3.5))
	w.interact(_creature("kit"))
	await wait_physics_frames(4)
	assert_true(_me().can(JUMP), "one J, borrowed to reach the upper bank")
	await _walk_to(Vector3(-2.6, 0, 0.5))
	assert_eq(await _carve(Vector3i(-4, 1, -1), BACK), Vector3i(-4, 0, 0))
	await _walk_to(Vector3(-3.5, 1, 0.5), 0.24)
	await wait_physics_frames(20)
	await _route([Vector3(-3.5, 2, -3.5), Vector3(-3.5, 2, -4.9)])
	assert_eq(await _carve(Vector3i(-4, 1, -6), FORWARD), Vector3i(-4, 1, -7))
	await _route([Vector3(-3.5, 2, -3.5), Vector3(4.5, 2, -3.5), Vector3(4.5, 2, -5.0)])
	# The thin east ditch is jumpable by the player. The chick still needs the western two cells.
	await _jump_across(Vector3(4.5, 2, -5.35), Vector3(4.5, 3, -9.5))
	await _route([Vector3(-3.5, 3, -10.5), Vector3(-3.5, 3, -10.1)])
	assert_eq(await _carve(Vector3i(-4, 2, -9), BACK), Vector3i(-4, 1, -8))
	await _route(
		[
			Vector3(-3.5, 3, -9.5),
			Vector3(-3.5, 2, -7.5),
			Vector3(-3.5, 2, -3.5),
			Vector3(-2.5, 2, -1.5),
			Vector3(-2.5, 0, 2.5),
		]
	)
	await _release_kit()
	assert_true(await _wait_creature_in("kit", w.def.clear_condition.carry_area("kit")))
	await _walk_into_goal()
	assert_true(await _cleared())


func _hill_west() -> void:
	await _lift_up("hill_lower", Vector3(-5.5, 0, 0.5), Vector3(-5.5, 2, -3.6))
	await _lift_up("hill_upper", Vector3(-5.5, 2, -5.5), Vector3(-5.5, 4, -8.6))


func _hill_east() -> void:
	await _route([Vector3(7.5, 0, -1.5), Vector3(7.5, 1, -4.5), Vector3(7.5, 2, -7.5)])
	await _walk_to(Vector3(7.5, 3, -9.5))
	await _lift_up("east_lift", Vector3(7.5, 3, -9.5), Vector3(7.5, 5, -12.6))


func test_hill_raise_the_return_route_from_the_west() -> void:
	await _enter(StageCatalog.HILL_ID)
	await _hill_west()
	await _walk_to(Vector3(-5.5, 4, -11.6))
	await _push_block("west_load", RIGHT)
	assert_eq(_block("west_load").cell(), Vector3i(-5, 4, -12), "rock blocks a direct shove")
	await _push_block("west_load", FORWARD)
	await _push_block("west_load", RIGHT)
	await _push_block("west_load", RIGHT)
	assert_true(await _wait_door("hill_bridge", true))
	assert_true(_rests_on("west_socket"))
	await _walk_into_goal(
		[
			Vector3(-3.5, 4, -14.5),
			Vector3(5.5, 4, -14.5),
			Vector3(5.5, 4, -17.5),
			Vector3(6.5, 4, -22.5)
		]
	)
	assert_true(await _cleared())


func test_hill_cross_from_the_east_only_after_carving_the_bridge_weight() -> void:
	await _enter(StageCatalog.HILL_ID)
	await _hill_east()
	await _walk_to(Vector3(7.5, 5, -16.1))
	assert_false(
		await _run_and_jump(
			Vector3(7.5, 5, -14.9), Vector3(7.5, 5, -16.4), Vector3(7.5, 4, -22.6), 140
		),
		"the plain ridge jump does not replace the missing path to the flag"
	)
	assert_false(_rests_on("west_socket") or _rests_on("east_socket"))
	# 死んでも始点から再試行できる。もう一度同じ尾根へ。
	if _me().position.y < 3.9:
		await _enter(StageCatalog.HILL_ID)
		await _hill_east()
	await _route([Vector3(7.5, 5, -16.15), Vector3(5.5, 4, -16.5), Vector3(4.5, 4, -15.5)])
	assert_eq(await _carve(Vector3i(4, 4, -14), BACK), Vector3i(4, 4, -13))
	assert_true(await _wait_door("hill_bridge", true))
	assert_true(_rests_on("east_socket"))
	await _walk_into_goal([Vector3(5.5, 4, -16.5), Vector3(6.5, 4, -22.5)])
	assert_true(await _cleared())


func _quarry_take_jump() -> void:
	await _walk_to(Vector3(1.5, 0, 2.7))
	await _recall_all_from("quarry_jump")


func _quarry_lower_stone() -> void:
	await _walk_to(Vector3(-7.5, 0, 0.5))
	await _push_block("low_load", RIGHT)
	await _push_block("low_load", RIGHT)
	await _walk_to(Vector3(-6.5, 0, 0.5))
	await _push_block("low_load", FORWARD)
	await _push_block("low_load", FORWARD)
	assert_true(await _wait_door("south_span", true))
	assert_true(_rests_on("lower_socket"))


func _quarry_terraces() -> void:
	await _lift_up("quarry_lower", Vector3(2.5, 0, -3.5), Vector3(2.5, 2, -6.6))
	await _lift_up("quarry_upper", Vector3(2.5, 2, -8.5), Vector3(2.5, 4, -11.6))


func _quarry_high_stone() -> void:
	await _walk_to(Vector3(1.5, 4, -12.2))
	await _push_block("high_load", LEFT)
	await _push_block("high_load", LEFT)
	assert_true(await _wait_door("north_span", true))
	assert_true(_rests_on("upper_socket"))


func _quarry_finish() -> void:
	await _walk_into_goal([Vector3(-0.5, 4, -16.5), Vector3(-0.5, 4, -23.5)])
	assert_true(await _cleared())


func test_quarry_two_heights_make_two_physical_sections() -> void:
	await _enter(StageCatalog.QUARRY_ID)
	await _quarry_lower_stone()
	await _quarry_take_jump()
	await _route([Vector3(-6.5, 0, -1.7), Vector3(-5.5, 2, -3.5)])
	await _walk_to(Vector3(-5.5, 1, -2.5), 0.25)
	assert_true(_rests_on("lower_socket"))
	assert_false(_rests_on("upper_socket"))
	assert_eq(director.last_clear_text, "", "one load and an ordinary hop don't finish the quarry")
	await _quarry_terraces()
	await _quarry_high_stone()
	await _quarry_finish()


func test_quarry_top_first_and_cut_an_unmarked_weight_from_the_floor() -> void:
	await _enter(StageCatalog.QUARRY_ID)
	await _quarry_take_jump()
	await _quarry_terraces()
	await _walk_to(Vector3(-1.5, 4, -15.1))
	await _push_block("high_spare", BACK)
	await _push_block("high_spare", RIGHT)
	assert_true(_rests_on("upper_socket"))
	# Drop from the upper shelf, then work the marked edge from above.
	await _route(
		[
			Vector3(-6.5, 4, -12.5),
			Vector3(-6.5, 2, -8.5),
			Vector3(-6.5, 2, -6.5),
		]
	)
	await _route([Vector3(-3.5, 2, -6.5), Vector3(-3.5, 0, -2.55), Vector3(-5.5, 0, -1.85)])
	await wait_physics_frames(6)
	assert_eq(await _carve(Vector3i(-6, 1, -4), BACK), Vector3i(-6, 0, -3))
	assert_true(await _wait_door("south_span", true))
	assert_true(_rests_on("lower_socket"))
	assert_eq(_block("low_load").cell(), Vector3i(-8, 0, -1))
	await _route([Vector3(-5.5, 1, -2.5), Vector3(2.5, 0, -2.5)])
	await _quarry_terraces()
	await _quarry_finish()


func test_relay_returned_jump_stays_strong_but_does_not_skip_the_second_side() -> void:
	await _enter(StageCatalog.RELAY_ID)
	await _walk_to(Vector3(-3.5, 0, -0.6))
	await _recall_all_from("bouncer")
	await _walk_to(Vector3(-3.5, 0, -1.5), 0.2)
	_lend(_block("bouncer"), _slot_of(JUMP), SHOT)
	w.press_action(JUMP)
	await wait_physics_frames(3)
	assert_true(_me().can(JUMP), "the lift returned J at the start of its jump")
	w.press_action(JUMP)
	var high := _me().position.y
	var goal := _goal().get_center()
	for frame in 110:
		_face(goal)
		_me().move_intent = Vector2(0, 1)
		high = maxf(high, _me().position.y)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_gt(high, 4.4, "high returned jump is still possible")
	assert_eq(director.last_clear_text, "", "one chain from the first launch does not finish")


func test_quarry_old_weight_as_step_can_reach_the_flag_but_not_replace_upper_span() -> void:
	await _enter(StageCatalog.QUARRY_ID)
	await _quarry_lower_stone()
	await _quarry_take_jump()
	await _walk_to(Vector3(-6.5, 0, -1.8))
	await _walk_to(Vector3(-5.5, 1, -2.5), 0.25)
	assert_true(_rests_on("lower_socket"))
	assert_eq(director.last_clear_text, "", "the old counterweight/front hop is not a finish")
	await _quarry_terraces()
	await _walk_to(Vector3(-0.5, 4, -16.5))
	var leap := await _run_and_jump(
		Vector3(-0.5, 4, -17.5), Vector3(-0.5, 4, -18.96), Vector3(-0.5, 4, -22.85), 160
	)
	print("    quarry one-span leap landed=", leap, " at ", _me().position)
	assert_true(leap, "the runner actually crossed past the missing upper span")
	await _walk_into_goal()
	assert_true(_goal().has_point(_me().position), "the expert route really landed in goal")
	assert_false(_rests_on("upper_socket"))
	assert_eq(director.last_clear_text, "", "a leap cannot substitute for keeping both spans")
