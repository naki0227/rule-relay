extends "res://tests/integration/coop_stage_route.gd"
## 2人用の導入を出現地点から遊ぶ。貸し手と乗り手を分け、戻ってくる1個だけで最後も往復。


func test_a_single_jump_lifts_the_other_player_who_drops_a_west_step() -> void:
	await _start(StageCatalog.INTRO_ID, 46500, 2, false)
	assert_eq(_w(1).def.variant.mode(), StageVariant.Mode.MULTI)
	assert_eq(_slot(1, JUMP), -1)
	await _walk(0, Vector3(-0.5, 0, -4.5))
	await _walk(1, Vector3(1.5, 0, -4.5), 0.2)
	await _lend(0, _block(0, "lift"), JUMP, TriggerMode.Kind.SINGLE_SHOT)
	_w(0).press_action(JUMP)
	await _ride_up(1, Vector3(1.5, 2, -6.5))
	await _walk(1, Vector3(-1.5, 2, -6.5))
	await _push(1, _block(1, "west_step"), RuleAction.Kind.BACK)
	await _settle_block(0, "west_step")
	assert_lt(_block(0, "west_step").global_position.y, 1.0)
	await _walk(0, Vector3(-1.5, 1, -4.5), 0.22)
	await _walk(0, Vector3(-1.5, 2, -6.5))
	await _walk(0, Vector3(-0.5, 2, -8.5))
	await _walk(1, Vector3(0.5, 2, -9.5), 0.2)
	await _lend(0, _block(0, "relay_lift"), JUMP, TriggerMode.Kind.SINGLE_SHOT)
	_w(0).press_action(JUMP)
	await _ride_up(1, Vector3(0.5, 4, -11.5))
	await _walk(1, Vector3(1.5, 3, -13.5))
	await _settle_block(0, "relay_lift")
	await _ride_lift(0, "relay_lift", Vector3(0.5, 4, -11.5))
	await _walk(0, Vector3(-0.5, 3, -13.5))
	await _assert_cleared_by_everyone(StageCatalog.INTRO_ID)
