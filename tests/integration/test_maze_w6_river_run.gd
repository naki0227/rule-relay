extends "res://tests/integration/volcano_play.gd"
## 流れる川（ソロ）の立体迷路。筏を滝の裏の段にしてから流す道と、先に流して泉を回る道を、操作だけで通す。


func _to_the_shelf() -> void:
	await _take(Vector3(4.5, 0, 12.5), SWIM)
	await _walk_to(Vector3(-9.0, 0, 10.5))
	await _swim(Vector3(-16.0, 0, 1.0))
	await _route([Vector3(-18.0, 0, -1.0), Vector3(-24.5, 0, -1.0), Vector3(-24.5, 5, -13.8)])
	await _walk_to(Vector3(-15.5, 5, -13.0))


## 貸した移動が戻ってくるのを待ちながら、筏を 1 マスずつ押す。
func _nudge(action: RuleAction.Kind, to: Vector3i) -> void:
	await _throw_lend(_block("raft"), _slot_of(action), SHOT)
	w.press_action(action)
	assert_true(await _until_cell("raft", to, 120), "the raft moved to %s" % to)


func _over_the_steps_to_the_flag() -> void:
	assert_true(await _wait_door("step_0", true), "the rocks rose from the pool")
	await _walk_to(Vector3(0.0, 7, -14.2))
	await _jump_across(Vector3(0.0, 7, -13.7), Vector3(0.0, 7, -11.0))
	await _jump_across(Vector3(0.0, 7, -10.5), Vector3(0.7, 7, -8.0))
	await _jump_across(Vector3(0.4, 7, -7.5), Vector3(0.0, 7, -5.0))
	await _walk_into_goal([Vector3(0.0, 7, -2.0)])
	assert_true(await _cleared())


func test_the_raft_is_a_step_then_a_weight() -> void:
	await _enter(World6Stages.RIVER_ID)
	await _to_the_shelf()
	await _nudge(FORWARD, Vector3i(-16, 5, -16))
	await _nudge(FORWARD, Vector3i(-16, 5, -17))
	await _nudge(FORWARD, Vector3i(-16, 4, -18))
	await _climb_on("raft")
	for i in 4:
		await _push_block("raft", RIGHT)
	assert_true(await _until_cell("raft", Vector3i(5, 4, -18), 2400), "stopped at the weir")
	assert_almost(_me().global_position.y, 5.0, 0.3, "carried behind the fall")
	await _ride_up("raft", Vector3(6.8, 7, -17.5))
	for z: int in [-19, -20, -21]:
		await _nudge(FORWARD, Vector3i(5, 4, z))
	assert_true(await _drifts_to("raft", 21.5, -12.5), "over the fall and onto the plate")
	await _walk_to(Vector3(6.8, 7, -15.0))
	await _over_the_steps_to_the_flag()


func test_send_the_raft_first_and_go_over_the_top() -> void:
	await _enter(World6Stages.RIVER_ID)
	await _to_the_shelf()
	await _nudge(FORWARD, Vector3i(-16, 5, -16))
	await _nudge(FORWARD, Vector3i(-16, 5, -17))
	for z: int in [-18, -19, -20, -21]:
		await _nudge(FORWARD, Vector3i(-16, 4, z))
	for x: int in [-15, -14, -13, -12]:
		await _nudge(RIGHT, Vector3i(x, 4, -21))
	assert_true(await _drifts_to("raft", 21.5, -12.5, 4200), "the raft ran the whole river")
	await _walk_to(Vector3(-16.0, 5, -17.2))
	await _try_swim(Vector3(18.0, 4.5, -21.0), 1200)
	await _swim(Vector3(27.0, 0, -7.0), 1800)
	await _route([Vector3(27.0, 11, -30.0), Vector3(24.0, 12, -29.5), Vector3(16.0, 12, -28.0)])
	await _swim(Vector3(4.0, 12, -23.8))
	await _walk_to(Vector3(-4.0, 11, -20.0), 0.5)
	await _route([Vector3(-4.0, 11, -15.0), Vector3(-5.0, 7, -15.0), Vector3(0.0, 7, -14.8)])
	await _over_the_steps_to_the_flag()


## 関所: 泳いだだけでは岩棚に上がれず、足ひれが無ければ西の浜へも渡れない。
func test_the_ledge_needs_the_raft_and_the_pool_needs_the_fins() -> void:
	await _enter(World6Stages.RIVER_ID)
	assert_false(await _try_swim(Vector3(-16.0, 0, 1.0), 300), "sinks without the fins")
	await _to_the_shelf()
	await _walk_to(Vector3(-14.5, 5, -17.0))
	await _try_swim(Vector3(-10.0, 4.4, -18.5), 300)
	assert_false(await _try_swim(Vector3(0.0, 7, -15.5), 900), "the ledge is one step too high")
	assert_false(_door_closed("step_0"))
