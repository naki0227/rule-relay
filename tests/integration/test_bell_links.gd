extends "res://tests/integration/maze_play.gd"
## 鐘の谷（2-1・ソロ）で、鳴り終わっても残る道（岩戸）と、重しが要る道（旗への橋）を別々に確認する。


func test_bell_ends_but_only_the_latched_path_stays() -> void:
	await _enter(StageCatalog.BELL_ID)
	assert_true(_door_closed("bell_gate"), "the gate starts shut")
	await _route([Vector3(0.5, 0, 10), Vector3(0.0, 0, -8), Vector3(-0.5, 0, -17)])
	await _route([Vector3(4.5, 0, -25.5), Vector3(4.0, 3, -30.5), Vector3(1.5, 4, -30.5)])
	await _ring("valley_bell")
	await wait_physics_frames(400)
	assert_false(w.bells_by_key["valley_bell"].is_ringing())
	assert_false(_door_closed("bell_gate"), "the latched path stays open")
	assert_false(_door_closed("flag_span"), "the far bridge still needs weight")
	await _route([Vector3(-0.5, 4, -27.5), Vector3(-5.5, 0, -29.5), Vector3(-15.5, 0, -29.5)])
	await _route([Vector3(-15.5, 8, -9.5), Vector3(-8.5, 8, -10.5), Vector3(-8.5, 8, -18.5)])
	await _route([Vector3(7.0, 8, -18.5)])
	await _shove("step_stone", BACK, 3, Vector3(-1.6, -0.5, 0))
	await _walk_to(Vector3(8.5, 8, -15.2))
	await _walk_to(Vector3(8.5, 9, -12.5), 0.2)
	await _hop_block("step_stone", BACK)
	await _shove("step_stone", BACK, 5, Vector3(1.6, -0.5, 0))
	assert_true(await _wait_door("flag_span", true), "the second path is supported")
	await _route([Vector3(14.5, 10, -8.5), Vector3(14.5, 16, 6.5), Vector3(10.5, 16, 6.5)])
	await _route([Vector3(10.5, 16, 1.5)])
	await _walk_into_goal([Vector3(-1.5, 16, 1.5)])
	assert_true(await _cleared())
