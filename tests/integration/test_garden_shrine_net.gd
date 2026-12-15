extends "res://tests/integration/world_coop.gd"
## 通常の2人配置: 東の射手と、ジャンプ禁止を保ったまま社への橋を支える壁登り役。


func _wear_gloves() -> void:
	await _pick(1, Vector3(-10.5, 0, -0.5), CLIMB)
	var gloves := _w(1).ledger.hotbar_vessel(_slot(1, CLIMB), party.pid(1))
	assert_true(_w(1).ledger_actions.equip(gloves.id), "equip the found gloves")
	await party.until(func() -> bool: return _me(1).can(CLIMB), "wait for equipped gloves")


func _leave_ban_as_luggage(target: Node3D) -> void:
	var world := _w(0)
	var pid := party.pid(0)
	for v in world.ledger.inventory_vessels(pid):
		var token := world.ledger.token(v.token_id)
		if token.action != JUMP or not token.is_prohibition:
			continue
		var slot := _free_slot(0)
		assert_true(world.ledger_actions.move_to_hotbar(v.id, slot))
		await party.until(func() -> bool: return world.ledger.hotbar_vessel(slot, pid) != null)
		world.select_slot(slot)
		assert_eq(world.lend_to(target, false), RuleLedger.LendResult.OK)
		await party.until(func() -> bool: return not world.ledger.player_prohibited(JUMP, pid))
		return
	fail("the shooter starts with a jump ban")


func _cross_the_garden(i: int) -> void:
	assert_true(await _walk(i, Vector3(5.5, 0, -1.5)), "beside the first bridge")
	assert_true(
		await _walk(i, Vector3(5.5, 0, -6.6)), "crossed the first bridge from the east bell"
	)


func _use_lift(id: String, stand: Vector3, landing: Vector3) -> void:
	var world := _w(0)
	var lift := _node(0, id) as RuleBlock
	assert_true(await _walk(0, stand), "approach the lift")
	await _give(0, id, JUMP, false, TriggerMode.Kind.SINGLE_SHOT)
	var top := lift.global_position + Vector3.UP * 0.5
	assert_true(await _walk(0, top, 0.22), "get on the lift")
	world.press_action(JUMP)
	await party.until(func() -> bool: return _me(0).global_position.y > landing.y + 0.08)
	assert_true(await _walk(0, landing, 0.37), "land on the next level")


func test_east_ringer_and_climber_leave_a_bridge_for_each_other() -> void:
	await _start(StageCatalog.GARDEN_ID, 49000, false)
	assert_eq(_host().def.variant.mode(), StageVariant.Mode.MULTI)
	await _wear_gloves()
	assert_true(await _walk(0, Vector3(12.5, 0, 1.5)))
	await _interact(0, "launcher")
	await _give(0, "launcher", THROW)
	await party.until(func() -> bool: return _host().activated.has("east_bell"))
	assert_false(_door_closed("shrine_walkway"), "the east bell does not open the shrine bridge")

	await _cross_the_garden(1)
	assert_true(await _walk(1, Vector3(5.5, 2, -8.6)), "climb the near wall")
	assert_true(await _walk(1, Vector3(-2.5, 2, -7.7), 0.30))
	await _give(1, "shrine_near_stone", FORWARD, false, TriggerMode.Kind.SINGLE_SHOT)
	await _fire(1, FORWARD)
	await _wait_door("shrine_walkway", true)
	assert_true(
		_w(1).ledger.player_prohibited(JUMP, party.pid(1)), "the climber never drops the ban"
	)
	assert_true(await _walk(1, Vector3(0.5, 2, -10.5)))
	assert_true(await _walk(1, Vector3(0.5, 2, -14.5)), "cross the bridge the climber kept up")
	assert_true(await _walk(1, Vector3(0.5, 4, -17.0)), "climb the shrine wall")
	await _ring(1, "shrine_bell")
	assert_true(await _walk(1, Vector3(0.7, 3, -22.2)))
	assert_eq(party.host().last_clear_text, "", "a lone visitor cannot clear")

	await _leave_ban_as_luggage(_node(0, "post"))
	await _cross_the_garden(0)
	await _use_lift("garden_lift", Vector3(-2.5, 0, -6.55), Vector3(-3.5, 2, -8.3))
	assert_true(await _walk(0, Vector3(3.1, 2, -10.45)))
	assert_true(await _walk(0, Vector3(3.1, 2, -14.5)), "the waiting climber left a way")
	assert_true(await _walk(0, Vector3(4.65, 2, -14.5), 0.22))
	await _interact(0, "shrine_lift")
	# F で回収した禁止は空き枠へ直接入るので、その新しい禁止を指定して渡す。
	var world := _w(0)
	var pid := party.pid(0)
	var signed_slot := -1
	for i in RuleLedger.HOTBAR_SIZE:
		var v := world.ledger.hotbar_vessel(i, pid)
		if v != null and world.ledger.token(v.token_id).is_prohibition:
			if world.ledger.token(v.token_id).action == JUMP:
				signed_slot = i
	assert_true(signed_slot >= 0, "the lift's jump ban reached the hotbar")
	world.select_slot(signed_slot)
	assert_eq(
		world.lend_to(world.terrain_target(Vector3i(5, 1, -15)), false), RuleLedger.LendResult.OK
	)
	await party.until(func() -> bool: return not world.ledger.player_prohibited(JUMP, pid))
	await _use_lift("shrine_lift", Vector3(4.65, 2, -14.5), Vector3(3.5, 4, -17.5))
	await _both_in_goal([Vector3(-0.5, 3, -22.2), Vector3(0.7, 3, -22.2)])
