extends "res://tests/integration/maze_play.gd"
## 札の庭（5-3・ソロ）の立体迷路。札を先へ投げながら城門まで運ぶ道と、札は手前に置いたまま
## 替わりの石を板に残す道を、操作だけで通す。

const HOPPER := "bouncer"


## 札を target へ投げて預ける。
func _throw_the_sign(target: String) -> void:
	await _throw_lend(_block(target), _ban_slot(JUMP), TriggerMode.Kind.NONE)
	assert_false(w.ledger.player_prohibited(JUMP, _me().player_id), "parked on %s" % target)


func _start() -> void:
	await _enter(StageCatalog.GARDEN_ID)
	assert_true(w.ledger.player_prohibited(JUMP, _me().player_id), "the garden rule")


func _park_the_sign_across() -> void:
	await _route([Vector3(2.0, 0, 26.5), Vector3(-5.5, 0, 26.0), Vector3(-6.0, 0, 21.0)])
	await _walk_to(Vector3(-9.0, 0, 21.0))
	await _throw_the_sign("far_stone")


func _over_the_first_channel() -> void:
	if w.ledger.player_prohibited(JUMP, _me().player_id):
		await _park_the_sign_across()
	assert_true(
		await _run_and_jump(
			Vector3(-9.0, 0, 21.0), Vector3(-11.6, 0, 21.0), Vector3(-16.5, 0, 21.0)
		),
		"over the first channel"
	)


func _to_the_foot_of_the_ledge() -> void:
	await _route([Vector3(-19.0, 0, 12.0), Vector3(-26.5, 0, 9.0), Vector3(-26.5, 0, 5.0)])
	await _route([Vector3(-18.5, 0, 4.0), Vector3(-18.5, 0, 0.0), Vector3(-22.5, 0, -7.0)])


func _up_the_shaft() -> void:
	await _route([Vector3(-22.5, 0, -13.5), Vector3(-22.5, 0, -18.0), Vector3(-20.5, 0, -18.6)])
	await _leap_from("garden_lift", Vector3(-20.5, 5, -18.0))


func _across_the_north_garden(with_sign: bool) -> void:
	await _route([Vector3(-15.5, 5, -16.5), Vector3(-10.0, 5, -20.4), Vector3(1.0, 5, -17.0)])
	if with_sign:
		await _throw_the_sign("north_stone")
	assert_true(
		await _run_and_jump(Vector3(1.0, 5, -17.0), Vector3(3.5, 5, -17.0), Vector3(8.0, 5, -16.0)),
		"over the second channel"
	)
	await _route([Vector3(8.2, 5, -15.7), Vector3(11.0, 5, -15.7), Vector3(11.0, 5, -17.6)])


func _up_to_the_gate_garden() -> void:
	await _walk_to(Vector3(20.5, 5, -17.6))
	await _leap_from("shrine_lift", Vector3(20.5, 10, -12.6))


func _through_the_castle() -> void:
	assert_true(await _wait_door("castle_gate", false), "the gate stays down")
	await _route([Vector3(19.0, 10, -8.0), Vector3(18.0, 10, 0.5), Vector3(7.0, 10, 0.5)])
	await _route([Vector3(6.8, 10, -5.0)])
	for i in 6:
		await _walk_to(Vector3(5.0 - i * 2, 11 + i, -5.4), 0.5)
	for i in 3:
		await _walk_to(Vector3(-5.5, 17 + i, -3.0 + i * 2), 0.5)
	await _ring("shrine_bell")
	# 南の胸壁の切れ目から、外の階段で旗の露台へ下りる
	await _route([Vector3(5.0, 19, 7.5), Vector3(5.4, 18, 11.5)])
	for i in 5:
		await _walk_to(Vector3(4.5 - i, 17 - i, 11.5), 0.4)
	await _walk_into_goal()
	assert_true(await _cleared())


func test_the_sign_goes_ahead_of_me() -> void:
	await _start()
	await _over_the_first_channel()
	await _take_sign("far_stone")
	await _to_the_foot_of_the_ledge()
	await _throw_the_sign("ledge_stone")
	await _up_the_shaft()
	await _walk_to(Vector3(-22.5, 5, -14.4))
	await _take_sign("ledge_stone")
	await _across_the_north_garden(true)
	await _walk_to(Vector3(12.0, 5, -17.4))
	await _take_sign("north_stone")
	await _route([Vector3(23.5, 5, -23.0)])
	await _ring("east_bell")
	await _walk_to(Vector3(24.5, 5, -17.8))
	# 跳ねている石に当たらなければ、札は手もとへ戻る。当たるまで投げ直す
	for i in 12:
		await _throw_lend(_block(HOPPER), _ban_slot(JUMP), TriggerMode.Kind.NONE)
		if not w.ledger.player_prohibited(JUMP, _me().player_id):
			print("    peak hit on throw %d" % (i + 1))
			break
		await wait_physics_frames(7)
	assert_false(w.ledger.player_prohibited(JUMP, _me().player_id), "parked on the hopper")
	await _up_to_the_gate_garden()
	await _through_the_castle()


## 札は最初の石に置いてくる。跳ね石をどけて、花壇の上の石を板に残す。
func test_leave_the_sign_and_bring_another_weight() -> void:
	await _start()
	await _over_the_first_channel()
	await _to_the_foot_of_the_ledge()
	await _up_the_shaft()
	await _walk_to(Vector3(-15.5, 5, -16.5))
	await _across_the_north_garden(false)
	await _route([Vector3(12.0, 5, -18.4), Vector3(23.5, 5, -23.0)])
	await _ring("east_bell")
	await _up_to_the_gate_garden()
	# 跳ね石を花壇の横まで運び、いっしょに跳ねて上がる
	await _route([Vector3(20.5, 10, -10.3), Vector3(23.6, 10, -10.8), Vector3(23.4, 10, -12.0)])
	await _push_block(HOPPER, BACK)
	await _push_block(HOPPER, BACK)
	await _push_block(HOPPER, BACK)
	assert_gt(_block(HOPPER).cell().z, -13, "the hopper left its plate")
	await _leap_from(HOPPER, Vector3(25.5, 12, -7.5))
	await _walk_to(Vector3(27.4, 12, -6.5))
	await _push_block("spare_stone", LEFT)
	await _push_block("spare_stone", LEFT)
	await _walk_to(Vector3(22.8, 10, -6.5))
	# 跳ね石が降りている間は通れないので、板に着くまで押す
	for i in 12:
		if _block("spare_stone").cell().z > -14:
			await _shove("spare_stone", FORWARD, 1, Vector3(-1.4, -0.5, 0.2))
	assert_eq(_block("spare_stone").cell(), Vector3i(24, 10, -14), "the stone is on the plate")
	await _through_the_castle()


## 関所: 跳ね石が跳ねているだけでは、門はくぐれるほど下がらない。
func test_a_hopping_weight_never_opens_the_gate() -> void:
	await _start()
	await _over_the_first_channel()
	await _to_the_foot_of_the_ledge()
	await _up_the_shaft()
	await _walk_to(Vector3(-15.5, 5, -16.5))
	await _across_the_north_garden(false)
	await _walk_to(Vector3(12.0, 5, -18.4))
	await _up_to_the_gate_garden()
	await _route([Vector3(19.0, 10, -8.0), Vector3(18.0, 10, 0.5)])
	assert_false(await _try_walk_to(Vector3(6.0, 10, 0.5), 0.4, 900), "kept out by the gate")
	assert_gt(_me().global_position.x, 8.5)


## 関所: ジャンプブーツで跳んでも、北の庭と城門の庭の壁は越えられない。札を持つ間はブーツも階段も使えない。
func test_the_boots_do_not_climb_the_walls() -> void:
	await _start()
	assert_lt(await _jump_peak(), 0.1, "the sign in my hand holds me down")
	await _park_the_sign_across()
	await _route([Vector3(-6.0, 0, 21.0), Vector3(-5.5, 0, 26.0), Vector3(2.0, 0, 26.5)])
	await _route([Vector3(10.0, 0, 27.0), Vector3(12.5, 0, 22.5), Vector3(19.5, 0, 22.5)])
	await _route([Vector3(24.5, 0, 25.0), Vector3(25.5, 0, 14.0), Vector3(25.5, 5, 2.0)])
	await _route([Vector3(24.0, 5, 0.5), Vector3(24.0, 5, -5.5)])
	await _pick_and_wear(Vector3(20.5, 5, -6.5), RuleVessel.Part.FEET)
	await _route([Vector3(24.0, 5, -5.5), Vector3(24.0, 5, 0.5), Vector3(25.5, 5, 2.0)])
	await _route([Vector3(25.5, 0, 14.0), Vector3(24.5, 0, 25.0), Vector3(19.5, 0, 22.5)])
	await _route([Vector3(12.5, 0, 22.5), Vector3(10.0, 0, 27.0)])
	await _route([Vector3(2.0, 0, 26.5), Vector3(-5.5, 0, 26.0), Vector3(-6.0, 0, 21.0)])
	await _over_the_first_channel()
	await _to_the_foot_of_the_ledge()
	assert_lt(await _jump_peak(), 2.6, "the ledge is five high")


func _jump_peak() -> float:
	var peak := 0.0
	w.press_action(JUMP)
	for i in 90:
		await tree.physics_frame
		peak = maxf(peak, _me().global_position.y)
	print("    boots peak %.2f" % peak)
	return peak
