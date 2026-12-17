extends "res://tests/integration/world_coop.gd"
## 片岸のひつじと中継島の普通の石で、それぞれの橋を支える。


func test_lamb_and_normal_stone_support_different_bridges() -> void:
	await _start(World4Stages.PLATES_ID, 48200, false)
	assert_eq(_host().def.variant.mode(), StageVariant.Mode.MULTI)
	assert_true(await _walk(1, Vector3(5.5, 1, -2.5)))
	assert_true(await _wait_door("plate_bridge", false))
	assert_true(await _wait_door("long_bridge", false))
	assert_true(await _walk(0, Vector3(7.5, 1, 3.5)))
	await _give(0, "lamb", LEFT)
	assert_true(await _wait_wish("lamb"))
	assert_true(await _wait_door("plate_bridge", true), "lamb holds the first bridge")
	assert_false(_door_closed("long_bridge"), "the lamb cannot hold the long bridge from afar")
	assert_true(await _walk(1, Vector3(4.5, 1, -2.5)))
	await _give(1, "weight_stone", RIGHT, false, TriggerMode.Kind.SINGLE_SHOT)
	await _fire(1, RIGHT)
	assert_true(await _wait_door("long_bridge", true), "the normal stone supports the long bridge")
	assert_true(await _walk(0, Vector3(7.5, 1, 0.5)))
	assert_true(await _walk(0, Vector3(6.5, 1, 0.5)))
	assert_true(await _walk(0, Vector3(6.5, 1, -1.4), 0.18))
	assert_true(await _walk(0, Vector3(4.5, 1, -1.5)))
	for i in 2:
		assert_true(await _walk(i, Vector3(4.5, 1, -11.5)))
		assert_true(await _walk(i, Vector3(4.5, 1, -15.5)))
	await _both_in_goal([Vector3(0.5, 0, -15.5), Vector3(1.5, 0, -15.5)])
