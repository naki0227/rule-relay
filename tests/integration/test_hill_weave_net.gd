extends "res://tests/integration/world_coop.gd"
## W1-5の両岸を2台で登る。片方が動物に手袋を渡した後、もう片方が上から石とジャンプを渡す。

const BOOTS := RuleAction.Kind.HIGH_JUMP
const CHILD := "islet_critter"


func _wear(i: int, action: RuleAction.Kind, at: Vector3) -> void:
	await _pick(i, at, action)
	var v := _w(i).ledger.hotbar_vessel(_slot(i, action), party.pid(i))
	assert_true(_w(i).ledger_actions.equip(v.id))
	await party.until(func() -> bool: return _me(i).can(action), "equipped")
	await party.until(party.converged, "equipment reached the other side")


func _west() -> void:
	assert_false(_me(1).can(JUMP))
	await _wear(1, CLIMB, Vector3(-6.5, 0, 3.5))
	await _walk(1, Vector3(-6.5, 0, 1.0))
	_me(1).view_yaw = 0
	_me(1).move_intent = Vector2(0, 1)
	await wait_physics_frames(80)
	var grip := _me(1).position
	_me(1).move_intent = Vector2.RIGHT
	await wait_physics_frames(78)
	assert_gt(_me(1).position.x - grip.x, 5.5)
	assert_lt(absf(_me(1).position.y - grip.y), 0.15)
	await _walk(1, Vector3(_me(1).position.x, 7, -1.5))
	await _pick(1, Vector3(-1.5, 7, -5.5), THROW)
	await _walk(1, Vector3(1.5, 7, -10.5))
	await _walk(1, Vector3(10.5, 7, -10.5))
	var v := _w(1).ledger.equipped_vessel(RuleVessel.Part.HANDS, party.pid(1))
	assert_true(_w(1).ledger_actions.move_to_hotbar(v.id, _free_slot(1)))
	await party.until(func() -> bool: return _slot(1, CLIMB) >= 0, "ready to throw the gloves")
	await _give(1, CHILD, CLIMB, true)
	await _give(1, CHILD, LEFT, true)
	assert_true(await _wait_wish(CHILD))
	await _walk(1, Vector3(1.5, 7, -10.5))
	await _walk(1, Vector3(-2.5, 7, -10.5))


func _east() -> void:
	await _wear(0, BOOTS, Vector3(8.5, 0, 3.5))
	await _walk(0, Vector3(9.5, 0, 3.0))
	await _walk(0, Vector3(9.5, 2, 0.5), 0.2)
	_me(0).view_yaw = 0
	_me(0).move_intent = Vector2(0, 1)
	await wait_physics_frames(5)
	_w(0).press_action(JUMP)
	await _walk(0, Vector3(9.5, 3, -3.5), 0.6)
	await _walk(0, Vector3(9.5, 5, -7.5))
	await _walk(0, Vector3(9.5, 7, -11.5))
	await _walk(0, Vector3(-4.5, 7, -11.5))
	await _walk(0, Vector3(-4.5, 9, -14.5))


func test_boots_on_one_bank_gloves_on_the_other_then_share_a_single_jump() -> void:
	await _start(StageCatalog.HILL_ID, 48900, false)
	await _west()
	await _east()
	await _give(0, "meeting_step", BACK, false, TriggerMode.Kind.SINGLE_SHOT)
	await _fire(0, BACK)
	var stone := _node(0, "meeting_step") as RuleBlock
	await party.until(
		func() -> bool: return stone.cell() == Vector3i(-3, 7, -12) and stone.is_grounded(),
		"step fell into place"
	)
	await _walk(0, Vector3(-2.5, 9, -12.6))
	await _give(0, 1, JUMP)
	assert_false(_me(0).can(JUMP))
	assert_true(_me(1).can(JUMP))
	await _walk(1, Vector3(-2.5, 8, -11.5))
	await _walk(1, Vector3(-2.5, 9, -14.5))
	await _both_in_goal([Vector3(-4.5, 8, -16.5), Vector3(-2.5, 8, -16.5)])
