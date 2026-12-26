extends "res://tests/integration/maze_play.gd"


func test_debug() -> void:
	await _enter(World5Stages.FIRST_ID)
	await _route(
		[Vector3(0.5, 0, 12), Vector3(0.5, 0, 1.5), Vector3(7.5, 0, 0.5), Vector3(8.5, 0, -8)]
	)
	await _route([Vector3(6.5, 0, -13.5), Vector3(3.0, 0, -15.5)])
	await _take_sign("sign_lift")
	await _lend(_block("sign_lift"), _slot_of(JUMP), REPEAT)
	await _walk_to(Vector3(2.5, 0, -16.5), 0.2)
	var line := ""
	for i in 400:
		await tree.physics_frame
		if i % 6 == 0:
			line += " %.1f/%.1f" % [_block("sign_lift").global_position.y, _me().global_position.y]
	print("peak ", line)
