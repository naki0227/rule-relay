extends "res://tests/integration/coop_stage_route.gd"


func _ring_valley() -> void:
	var bell := _w(0).bells_by_key["valley_bell"]
	await _walk(0, Vector3(0.5, 0, -1.3))
	await party.settle(0)
	_w(0).interact(bell)
	await party.until(bell.is_ringing, "near bell opens the other shore")


func _valley_route(players: int, port: int) -> void:
	const STAGE := "bell_valley"
	await _start(STAGE, port, players, false)
	await _ring_valley()
	await _walk(1, Vector3(6.5, 0, 1.5))
	await _push(1, _block(1, "return_stone"), RuleAction.Kind.FORWARD)
	await _walk(1, Vector3(7.5, 0, 1.5))
	await _push(1, _block(1, "east_stone"), RuleAction.Kind.FORWARD)
	for i: int in range(2, players):
		if i % 2 == 0:
			await _walk_route(i, [Vector3(0.5, 0, -1.2), Vector3(5.5, 0, -1.2)])
		else:
			await _walk(i, Vector3(6.5, 0, 1.5))
	for i: int in range(players):
		if i == 0:
			await _walk(i, Vector3(5.5, 0, -1.2))
		await _walk_route(
			i, [Vector3(8.4, 0, -1.0), Vector3(12.6, 0, -1.0), Vector3(17.25, 0, -1.5)]
		)
	await _assert_cleared_by_everyone(STAGE)


func test_two_banks_two_players() -> void:
	await _valley_route(2, free_port())


func test_two_banks_three_players() -> void:
	await _valley_route(3, free_port())


func test_two_banks_four_players() -> void:
	await _valley_route(4, free_port())


func _hand_ring(i: int, key: String, at: Vector3) -> void:
	await _walk(i, at)
	await party.settle(i)
	_w(i).interact(_w(i).bells_by_key[key])
	await party.until(_w(0).bells_by_key[key].is_ringing, "%s rang" % key)


func test_three_bells_cross_links_two_players() -> void:
	const STAGE := "three_bells"
	await _start(STAGE, free_port(), 2, false)
	await _hand_ring(0, "east_bell", Vector3(10.5, 0, -1.15))
	await _hand_ring(1, "west_bell", Vector3(-7.5, 0, -1.15))
	await _walk_route(0, [Vector3(5.5, 0, -3.5), Vector3(5.5, 0, -10.5), Vector3(2.5, 0, -14.5)])
	await _walk_route(1, [Vector3(-5.5, 0, -3.5), Vector3(-5.5, 0, -10.5), Vector3(1.25, 0, -15.5)])
	await _push(1, _block(1, "nut_step"), RuleAction.Kind.RIGHT)
	await _walk_route(0, [Vector3(6.5, 0, -15.5), Vector3(6.5, 0, -21.5)])
	await _hand_ring(0, "north_bell", Vector3(6.35, 0, -21.5))
	await _walk_route(0, [Vector3(5.45, 0, -21.5), Vector3(6.1, 0, -23.5)])
	await _walk_route(1, [Vector3(6.6, 0, -15.5), Vector3(6.6, 0, -21.6), Vector3(7.0, 0, -23.5)])
	await _assert_cleared_by_everyone(STAGE)


func test_timed_relay_two_players() -> void:
	const STAGE := "w2_timed_bells"
	await _start(STAGE, free_port(), 2, false)
	await _walk(1, Vector3(8.5, 0, 1.5))
	await _lend(
		1,
		_w(1).terrain_target(Vector3i(8, -1, 1)),
		RuleAction.Kind.JUMP,
		TriggerMode.Kind.SINGLE_SHOT
	)
	_w(1).press_action(RuleAction.Kind.JUMP)
	await _ride_up(1, Vector3(8.5, 2, 0.45))
	await _walk_route(0, [Vector3(1.0, 2, -1.05)])
	await _walk_route(1, [Vector3(1.1, 2, -1.25)])
	await _hand_ring(0, "timed_bell", Vector3(1.0, 2, -2.55))
	await wait_physics_frames(75)
	await _walk_route(0, [Vector3(0.7, 2, -4.25), Vector3(0.7, 3, -5.45), Vector3(0.7, 3, -8.55)])
	await _walk_route(1, [Vector3(0.7, 2, -4.25), Vector3(0.7, 3, -5.45), Vector3(0.7, 3, -8.55)])
	await _hand_ring(0, "island_bell", Vector3(0.5, 3, -8.55))
	await wait_physics_frames(75)
	for i: int in range(2):
		await _walk_route(
			i, [Vector3(0.5, 3, -12.45), Vector3(0.5, 4, -14.55), Vector3(2.4 + i, 3, -22.0)]
		)
	await _assert_cleared_by_everyone(STAGE)


func test_rolling_stone_coop_opens_west_and_east_bridges() -> void:
	const STAGE := "w2_rolling_shots"
	await _start(STAGE, free_port(), 2, false)
	await _walk_route(0, [Vector3(-8.5, 0, 4.5), Vector3(-8.25, 1, 2.5)])
	await _push(0, _block(0, "return_rock"), RuleAction.Kind.BACK)
	await _walk_route(1, [Vector3(-11.5, 0, 4.35), Vector3(-8.2, 0, 4.35)])
	for i: int in range(5):
		await _walk(0, Vector3(0.3, 0, 4.5 - i))
		await _push(0, _block(0, "rolling_rock"), RuleAction.Kind.FORWARD)
	for i: int in range(6):
		await _walk(0, Vector3(0.3 + i, 0, -0.5))
		await _push(0, _block(0, "rolling_rock"), RuleAction.Kind.RIGHT)
	await _walk_route(0, [Vector3(6.5, 1, .5), Vector3(16.5, 0, .5)])
	await _hand_ring(0, "isle_bell", Vector3(16.5, 0, .5))
	await _walk(0, Vector3(6.5, 1, .5))
	var kit := _creature(1, "kit")
	await _walk(1, kit.global_position + Vector3(-1.4, 0, 0))
	await _lend(1, kit, RuleAction.Kind.RIGHT, TriggerMode.Kind.NONE)
	await _walk(0, Vector3(0.5, 0, -7.5))
	await _ride_lift(0, "plateau_lift", Vector3(-2.5, 2, -8.5))
	await _walk(0, Vector3(-3.5, 2, -6.65))
	await _push(0, _w(0).terrain_target(Vector3i(-4, 1, -5)), RuleAction.Kind.BACK)
	assert_true(await _wait_creature_in("kit", OpenIslandsW2.ROLLING_NEST))
	await _walk_route(1, [Vector3(-3.5, 1, -3.45), Vector3(-3.5, 2, -6.5)])
	await _walk_route(0, [Vector3(-3.5, 2, -6.5), Vector3(-5.7, 1, -11.2)])
	await _walk(1, Vector3(-6.2, 1, -11.2))
	await _assert_cleared_by_everyone(STAGE)


func test_ridge_two_banks_with_no_equipment() -> void:
	const STAGE := "windy_ridge"
	await _start(STAGE, free_port(), 2, false)
	await _hand_ring(0, "wind_bell", Vector3(2.5, 0, -3.0))
	await _walk_route(
		0,
		[
			Vector3(3.8, 0, -3.8),
			Vector3(3.8, 0, -5.55),
			Vector3(2.5, 1, -5.55),
			Vector3(2.5, 2, -7.9),
			Vector3(-5.5, 2, -8.8)
		]
	)
	await _walk_route(
		1,
		[
			Vector3(-2.5, 0, -4.8),
			Vector3(-2.5, 1, -5.55),
			Vector3(-2.5, 2, -7.9),
			Vector3(-4.2, 2, -9.4)
		]
	)
	await _hand_ring(0, "ridge_bell", Vector3(-5.5, 2, -9.0))
	for i: int in range(2):
		await _walk_route(
			i,
			[
				Vector3(-4.2, 2, -9.4),
				Vector3(-4.2, 2, -12.15),
				Vector3(-5.5, 3, -12.35),
				Vector3(-5.5, 4, -14.55),
				Vector3(-2.5, 5, -19.3),
				Vector3(-2.5, 6, -21.55)
			]
		)
	await _walk(0, Vector3(-2.4, 6, -23.5))
	await _push(0, _block(0, "saddle_west"), RuleAction.Kind.RIGHT)
	for i: int in range(2):
		await _walk_route(
			i, [Vector3(-2.5, 6, -24.6), Vector3(-2.5, 6, -29.9), Vector3(-2.5 + i, 5, -31.0)]
		)
	await _assert_cleared_by_everyone(STAGE)
