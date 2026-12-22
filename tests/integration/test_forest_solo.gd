extends "res://tests/integration/world_playing.gd"
## 中継島からは押す人がいなくても、最初のひつじに手が届く。


func test_only_one_heavy_is_enough_for_both_crossings() -> void:
	director.classic_stages = false
	await _enter(World4Stages.PLATES_ID)
	await _walk_to(Vector3(7.5, 1, 3.5))
	await _give_creature("lamb", [_slot_of(LEFT)])
	assert_true(await _wait_wish("lamb"))
	assert_true(await _wait_door("plate_bridge", true))
	await _walk_to(Vector3(7.5, 1, 0.5))
	await _walk_to(Vector3(6.5, 1, 0.5))
	await _walk_to(Vector3(6.5, 1, -1.4), 0.18)
	await _walk_to(Vector3(4.5, 1, -1.5))
	var stone := _block("weight_stone")
	_lend(stone, _slot_of(RIGHT), TriggerMode.Kind.SINGLE_SHOT)
	await _fire(RIGHT)
	assert_true(await _wait_door("long_bridge", true))
	await _walk_to(Vector3(4.5, 1, -11.5))
	await _walk_into_goal([Vector3(4.5, 1, -15.5)])
	assert_true(await _cleared())
