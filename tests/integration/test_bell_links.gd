extends "res://tests/integration/island_playthrough.gd"
## 実際の投射、5秒を越える待機、投げ渡し、集合まで。操作以外では進行させない。


func test_throw_returns_to_the_player_for_the_far_stone_after_the_bell_stops() -> void:
	director.classic_stages = false
	await _enter(StageCatalog.BELL_ID)
	assert_eq(w.def.variant.mode(), StageVariant.Mode.SOLO)
	assert_true(w.ledger.player_prohibited(JUMP, _me().player_id))
	await _walk_to(Vector3(-1.5, 0, 0.5))
	_lend(_block("launcher"), _slot_of(THROW), TriggerMode.Kind.NONE)
	assert_true(await _wait_until_rung("valley_bell"))
	await _recall_all_from("launcher")
	await wait_physics_frames(400)
	assert_false(w.bells_by_key["valley_bell"].is_ringing())
	var mechanisms := MechanismSet.of(w)
	assert_true(mechanisms.doors[0].is_closed(), "the latched path stays up")
	assert_true(mechanisms.doors[1].is_open(), "the far bridge is still down")
	await _walk_to(Vector3(-1.5, 0, -1.5))
	await _walk_to(Vector3(7.5, 0, -1.5))
	var stone := _block("east_stone")
	assert_false(w.is_within_reach(stone))
	w.toggle_reach()
	await _lend(stone, _slot_of(FORWARD), TriggerMode.Kind.SINGLE_SHOT)
	w.press_action(FORWARD)
	await wait_physics_frames(100)
	assert_eq(stone.cell(), Vector3i(14, 0, 0))
	assert_true(mechanisms.doors[1].is_closed(), "far path raised by the stone")
	await _walk_into_goal([Vector3(15.5, 0, -1.5)])
	assert_true(await _cleared())
