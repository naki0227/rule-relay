extends TestCase
## 体の使い方に合った動き（2026-12-22 本人「登る時は登ってほしい」「それぞれの動きにしっかり合わせて」）。

var world: GameWorld


func before_each() -> void:
	world = GameWorld.new()
	tree.root.add_child(world)
	TerrainBuilder.add_box(world, Vector3i(-5, -1, -5), Vector3i(5, -1, 5), Color.GRAY)
	TerrainBuilder.add_box(world, Vector3i(-2, 0, -3), Vector3i(2, 3, -1), Color.GRAY)
	for action: RuleAction.Kind in RuleAction.BASIC:
		world.ledger.give_player_item(action, false, int(action))
	world.spawn_player(Vector3(0.5, 0.0, 2.5))
	await wait_physics_frames(5)


func after_each() -> void:
	world.queue_free()
	await tree.process_frame


func _state() -> StringName:
	return world.player.animation_state()


func _bone(bone_name: String) -> Transform3D:
	var skeleton := world.player.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	return skeleton.get_bone_global_pose(skeleton.find_bone(bone_name))


## 登る間は体が壁（北）を向き、右手と左手が交互に上へ出る。手を止めれば姿勢も止まり、離せば落ちる。
func test_climbing_faces_the_wall_and_alternates_the_hands() -> void:
	world.ledger.give_player_item(RuleAction.Kind.CLIMB, false, 6)
	world.player.face(PI * 0.5)  # 西を向いてから登り始める
	world.player.global_position = Vector3(0.5, 0.0, 0.31)
	world.player.move_intent = Vector2(0.0, 1.0)
	var lead := {}
	var climbed := 0
	for i in 80:
		await tree.physics_frame
		if not world.player.climbing:
			continue
		climbed += 1
		assert_eq(_state(), RigAnimator.CLIMB, "climbs instead of holding the jump pose")
		var turn := _bone("b_arm_r").basis.y.y - _bone("b_arm_l").basis.y.y
		if absf(turn) > 0.3:
			lead[signf(turn)] = true
	assert_gt(climbed, 40, "went up the wall")
	assert_eq(lead.size(), 2, "both hands take their turn on top")
	var visual := world.player.get_node("Visual") as Node3D
	assert_almost(wrapf(visual.rotation.y, -PI, PI), 0.0, 0.1, "the body faces the wall")


func test_jump_rises_falls_and_lands() -> void:
	world.press_action(RuleAction.Kind.JUMP)
	var seen: Array[StringName] = []
	for i in 90:
		await tree.physics_frame
		if seen.is_empty() or seen.back() != _state():
			seen.append(_state())
	assert_eq(
		seen.slice(maxi(0, seen.find(RigAnimator.JUMP))),
		[RigAnimator.JUMP, RigAnimator.FALL, RigAnimator.LAND, RigAnimator.IDLE],
		"push off, fall, absorb, rest"
	)


func test_small_step_down_does_not_play_the_landing() -> void:
	world.player.global_position.y = 0.12
	for i in 20:
		await tree.physics_frame
		assert_ne(_state(), RigAnimator.LAND, "a tiny drop is not a landing")


func test_friends_see_the_same_motion() -> void:
	var friend := PlayerAvatar.new()
	friend.puppet = true
	world.add_child(friend)
	var expected: Dictionary[PlayerAvatar.Motion, StringName] = {
		PlayerAvatar.Motion.CLIMB_UP: RigAnimator.CLIMB,
		PlayerAvatar.Motion.DASH: RigAnimator.DASH,
		PlayerAvatar.Motion.SWIM: RigAnimator.SWIM,
		PlayerAvatar.Motion.RISE: RigAnimator.JUMP,
	}
	for how: PlayerAvatar.Motion in expected:
		friend.apply_remote(Vector3.ZERO, 0.0, false, how * 2)
		await wait_physics_frames(3)
		assert_eq(friend.animation_state(), expected[how], "motion %d" % how)
		assert_false(friend.remote_on_floor, "the floor flag travels beside the motion")
	friend.apply_remote(Vector3.ZERO, 0.0, false, PlayerAvatar.STANDING)
	assert_true(friend.remote_on_floor)
	friend.apply_remote(Vector3.ZERO, 0.0, false, 9999)
	assert_eq(friend.remote_motion, PlayerAvatar.Motion.SWIM, "a bad value is kept in range")
