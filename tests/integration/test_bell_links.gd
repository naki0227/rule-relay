extends "res://tests/integration/island_playthrough.gd"
## 実際に鳴らした鐘の橋と、石を残す橋を別々に確認する。


func test_bell_ends_but_only_the_latched_path_stays() -> void:
	director.classic_stages = false
	await _enter(StageCatalog.BELL_ID)
	await _walk_to(Vector3(0.5, 0, -1.5))
	await _ring("valley_bell")
	await wait_physics_frames(400)
	assert_false(w.bells_by_key["valley_bell"].is_ringing())
	var mechanisms := MechanismSet.of(w)
	assert_true(mechanisms.doors[0].is_closed(), "the latched path stays up")
	assert_true(mechanisms.doors[1].is_open(), "the far bridge still needs weight")
	await _walk_to(Vector3(6.5, 0, -1.5))
	await _walk_to(Vector3(7.5, 0, 1.5))
	var stone := _block("east_stone")
	_lend(stone, _slot_of(FORWARD), TriggerMode.Kind.SINGLE_SHOT)
	w.press_action(FORWARD)
	await wait_physics_frames(100)
	assert_eq(stone.cell(), Vector3i(8, 0, 0))
	assert_true(mechanisms.doors[1].is_closed(), "the second path is supported")
	await _walk_into_goal([Vector3(8.4, 0, -1), Vector3(12.6, 0, -1)])
	assert_true(await _cleared())
