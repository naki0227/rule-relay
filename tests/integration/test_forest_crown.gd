extends "res://tests/integration/world_playing.gd"
## 東の壁では命綱になる手袋を、西のうさぎに貸すか、自分で使うか。通常配置を二通り。

const GLOVES := Vector3(7.5, 2, -3.5)


func _up_east() -> void:
	await _lift_up("ledge_lift", Vector3(4.5, 0, -1.5), Vector3(5.5, 2, -3.5))


func test_loan_the_gloves_then_follow_the_bunny_up_the_western_spur() -> void:
	director.classic_stages = false
	await _enter(World4Stages.LADDER_ID)
	await _slide_stone("ladder_stone", Vector3(-1.0, 0, -2.5), LEFT, Vector3i(-6, 0, -3))
	await _walk_to(Vector3(-4.0, 0, -1.0), 0.4)
	await _give_creature("bunny", [_slot_of(JUMP), _slot_of(RIGHT)])
	assert_true(await _wait_wish("bunny"))
	assert_false(_me().can(JUMP))
	await _walk_to(Vector3(-4.5, 0, -2.5), 0.3)
	await _recall_creature("bunny")
	assert_true(await _wait_door("crown_walk", true))
	await _walk_to(Vector3(-6.5, 1, -2.5))
	await _walk_to(Vector3(-5.5, 1, -2.5))
	await wait_physics_frames(20)
	await _walk_to(Vector3(-5.5, 2, -3.5))
	await _walk_to(Vector3(-5.5, 3, -5.5))
	await _walk_to(Vector3(-5.5, 4, -8.5))
	await _walk_to(Vector3(-5.5, 4, -11.5))
	await _walk_to(Vector3(-5.5, 5, -12.5))
	await _walk_to(Vector3(-3.5, 6, -12.5))
	await _lift_up("crown_lift", Vector3(-1.5, 7, -12.5), Vector3(1.5, 9, -12.5))
	await _walk_into_goal()
	assert_true(await _cleared())


func test_keep_the_gloves_after_recovering_jump_and_cross_the_crown_from_the_right() -> void:
	director.classic_stages = false
	await _enter(World4Stages.LADDER_ID)
	await _slide_stone("ladder_stone", Vector3(-1.0, 0, -2.5), LEFT, Vector3i(-6, 0, -3))
	await _walk_to(Vector3(-4.0, 0, -1.0), 0.4)
	await _give_creature("bunny", [_slot_of(JUMP), _slot_of(RIGHT)])
	assert_true(await _wait_wish("bunny"))
	assert_false(_me().can(JUMP), "jump is still on the west bank")
	await _walk_to(Vector3(-4.5, 0, -2.5), 0.3)
	await _recall_creature("bunny")
	await _walk_to(Vector3(-4.5, 0, 0.5))
	await _up_east()
	await _walk_to(Vector3(7.5, 2, -4.5))
	await _walk_to(Vector3(8.5, 3, -4.5))
	await wait_physics_frames(20)
	await _walk_to(Vector3(9.5, 4, -4.5))
	await wait_physics_frames(20)
	await _walk_to(Vector3(9.5, 4, -5.5))
	await _walk_to(Vector3(9.5, 5, -6.5))
	await wait_physics_frames(20)
	await _walk_to(Vector3(9.5, 6, -7.5))
	await wait_physics_frames(20)
	await _walk_to(Vector3(9.5, 7, -8.5))
	await _lift_up("east_crown_lift", Vector3(9.5, 7, -8.5), Vector3(8.5, 9, -9.5))
	await _walk_into_goal()
	assert_true(await _cleared())
