extends "res://tests/integration/world_playing.gd"
## 通常の採石場と風の尾根。上の装備を取ることと、次の人に道を残すことは別。

const SOCKET := "quarry_scale"


func before_each() -> void:
	super.before_each()
	director.classic_stages = false


func _nudge(key: String, action: RuleAction.Kind) -> void:
	_lend(_block(key), _slot_of(action), TriggerMode.Kind.SINGLE_SHOT)
	await _fire(action)
	assert_true(_me().can(action), "a single shot comes back")


func _support() -> PackedStringArray:
	var ids := PackedInt32Array([1])
	return w.clear_snapshot(ids, ids).supported as PackedStringArray


func test_quarry_a_foot_raises_the_span_but_leaves_no_load() -> void:
	await _enter(StageCatalog.QUARRY_ID)
	await _walk_to(Vector3(0.5, 0, -3.5), 0.18)
	assert_true(await _wait_door("quarry_rim", true))
	assert_true(_plate_pressed(SOCKET))
	assert_false(_support().has(SOCKET))
	await _walk_to(Vector3(-1.5, 0, -3.5))
	await wait_physics_frames(30)
	assert_true(await _wait_door("quarry_rim", false), "the span drops when the last foot leaves")
	assert_false(_support().has(SOCKET))


func test_quarry_the_ban_tames_the_spring_and_the_sign_stays_on_the_scale() -> void:
	await _enter(StageCatalog.QUARRY_ID)
	await _walk_to(Vector3(2.5, 0, -2.4))
	w.interact(_block("stone_b"))
	await wait_physics_frames(2)
	assert_false(_me().can(JUMP))
	await _walk_to(Vector3(1.5, 0, -3.2), 0.2)
	_hand_off_ban(JUMP, _block("spring"))
	await wait_physics_frames(60)
	await _nudge("stone_b", LEFT)
	await _nudge("stone_b", LEFT)
	assert_true(await _wait_door("quarry_rim", true))
	assert_true(_support().has(SOCKET))
	# 止めたままでは足元の禁止で跳べない。札も取り直して、板の石へ置き直す。
	await _recall_all_from("spring")
	assert_false(_me().can(JUMP))
	_hand_off_ban(JUMP, _block("stone_b"))
	await _walk_to(Vector3(1.5, 1, -4.5))
	await _walk_to(Vector3(1.5, 2, -5.5))
	await _walk_to(Vector3(5.5, 2, -5.5))
	await _walk_to(Vector3(6.5, 2, -5.5))
	await _pick_and_wear(Vector3(7, 2, 0.5), RuleVessel.Part.HANDS)
	await _walk_to(Vector3(9.5, 5, 0.5))
	await _walk_to(Vector3(9.5, 5, -9.5))
	await _walk_into_goal([Vector3(0.5, 5, -9.5)])
	assert_true(await _cleared())


func test_quarry_mine_the_step_and_weigh_the_plate_with_it_instead_of_the_named_stones() -> void:
	await _enter(StageCatalog.QUARRY_ID)
	await _walk_to(Vector3(-0.5, 0, -4.5), 0.2)
	var seam := Vector3i(0, 1, -6)
	_lend(w.terrain_target(seam), _slot_of(BACK), TriggerMode.Kind.SINGLE_SHOT)
	await _fire(BACK)
	var cut := w.blocks[w.promoted[seam]]
	assert_eq(cut.cell(), Vector3i(0, 0, -5))
	assert_false(_support().has(SOCKET))
	_lend(cut, _slot_of(BACK), TriggerMode.Kind.SINGLE_SHOT)
	await _fire(BACK)
	assert_true(await _wait_door("quarry_rim", true))
	assert_true(_support().has(SOCKET))
	assert_eq(_block("stone_b").cell(), Vector3i(2, 0, -4))
	await _walk_to(Vector3(0.5, 1, -5.5))
	await _walk_to(Vector3(-1.5, 2, -5.5))
	await _walk_to(Vector3(-5.5, 2, -5.5))
	await _pick_and_wear(Vector3(-6.5, 2, -3.5), RuleVessel.Part.FEET)
	await _walk_to(Vector3(0.5, 2, -5.5))
	await _walk_to(Vector3(-0.5, 3, -7.5))
	await _walk_to(Vector3(-0.5, 5, -9.5))
	await _walk_into_goal()
	assert_true(await _cleared())


func _north_pass() -> void:
	await _enter(StageCatalog.WINDY_ID)
	await _walk_to(Vector3(1.5, 0, -4.5))
	w.interact(_block("rusty_lift"))
	await wait_physics_frames(2)
	assert_false(_me().can(JUMP))
	_hand_off_ban(JUMP, w.terrain_target(Vector3i(0, -1, -6)))
	await _lift_up("rusty_lift", Vector3(1.5, 0, -4.5), Vector3(1.5, 2, -7.5))
	await _ring("wind_bell")


func _over_the_bridge() -> void:
	assert_true(await _wait_door("saddle_bridge", true))
	assert_true(_support().has("ridge_socket"))
	await _walk_to(Vector3(-2.5, 6, -22.5))
	await _walk_to(Vector3(-2.5, 6, -29.5))
	await _walk_into_goal()
	assert_true(await _cleared())


func test_ridge_walk_the_east_face_and_slide_the_west_stone_right() -> void:
	await _north_pass()
	await _pick_and_wear(Vector3(8.5, 2, -11.5), RuleVessel.Part.HANDS)
	await _walk_to(Vector3(0.5, 2, -11.5))
	await _walk_to(Vector3(0.5, 4, -17.5))
	await _walk_to(Vector3(-0.5, 6, -22.5))
	await _nudge("saddle_west", RIGHT)
	await _over_the_bridge()


func test_ridge_boots_can_crest_the_steps_but_they_cannot_repair_the_bridge() -> void:
	await _north_pass()
	await _pick_and_wear(Vector3(-8.5, 2, -8.5), RuleVessel.Part.FEET)
	await _walk_to(Vector3(0.5, 2, -11.5))
	await _walk_to(Vector3(0.5, 4, -17.5))
	await _walk_to(Vector3(1.5, 6, -22.5))
	assert_true(_me().can(RuleAction.Kind.HIGH_JUMP))
	assert_false(_support().has("ridge_socket"))
	await _nudge("saddle", LEFT)
	await _over_the_bridge()
