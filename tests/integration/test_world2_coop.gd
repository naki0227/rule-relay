extends "res://tests/integration/coop_stage_route.gd"
## 鐘の谷（W2）の新しいステージの協力の道（2 人のオンライン協力。部品は coop_stage_route.gd）。
## ひとりの道は test_world2_stages.gd、関所と詰みの試遊は test_world2_probes.gd。

const BACK := RuleAction.Kind.BACK
const FORWARD := RuleAction.Kind.FORWARD
const LEFT := RuleAction.Kind.LEFT
const RIGHT := RuleAction.Kind.RIGHT
const THROW := RuleAction.Kind.THROW
## こだまの鐘の信号の持ち上げ台の上（休んでいるとき。跳ねている途中の位置では歩く先を決めない）
const LIFT_1_TOP := Vector3(2.5, 0.0, 0.5)
const LIFT_2_TOP := Vector3(2.5, 2.0, -6.5)


## i 番目が、手の届く鐘（key）を F で鳴らし、ホストの画面で鳴るまで待つ。
func _ring(i: int, key: String) -> void:
	await party.settle(i)
	var bell := _w(i).bells_by_key[key]
	_w(i).interact(bell)
	var host_bell := _w(0).bells_by_key[key]
	await party.until(host_bell.is_ringing, "side %d rings %s" % [i, key])


## ホストの画面で鐘（key）が鳴りやむまで待つ。
func _until_quiet(key: String) -> void:
	var bell := _w(0).bells_by_key[key]
	await party.until(func() -> bool: return not bell.is_ringing(), "%s goes quiet" % key, 600)


func _wait_block_at(key: String, cell: Vector3i, frames: int = 900) -> void:
	var block := _block(0, key)
	await party.until(
		func() -> bool:
			return (
				block.cell() == cell and block.is_grounded() and not block.is_moving_horizontally()
			),
		"%s rests at %s" % [key, cell],
		frames
	)


func _push_times(i: int, key: String, action: RuleAction.Kind, times: int, offset: Vector3) -> void:
	for k in times:
		var at := _block(i, key).global_position + offset
		await _walk(i, Vector3(at.x, _w(i).player.global_position.y, at.z), 0.3)
		await _push(i, _block(i, key), action)
		await _settle_block(0, key)


func _give_kit_a_move(i: int) -> void:
	var kit := _creature(i, "kit")
	await _walk(i, kit.global_position + Vector3(-1.4, 0.0, 0.0), 0.4)
	await _lend(i, kit, RIGHT, TriggerMode.Kind.NONE)


## こだまの鐘: 1 人が信号の持ち上げ台に乗り、もう 1 人が鐘を鳴らす。交代して 2 人とも上がる。
func test_echo_bells_one_rides_while_the_other_rings() -> void:
	await _start("w2_echo_bells", 52200)
	await _give_kit_a_move(1)
	await _walk(0, LIFT_1_TOP, 0.25)
	await _walk(1, Vector3(0.5, 0.0, 0.6), 0.3)
	await _ring(1, "echo_bell_1")
	await _ride_up(0, Vector3(2.5, 2.0, -1.6))
	await _walk(0, Vector3(0.5, 2.0, -1.6))
	await _until_quiet("echo_bell_1")
	await _walk(1, LIFT_1_TOP, 0.25)
	await _ring(0, "echo_bell_1")
	await _ride_up(1, Vector3(2.5, 2.0, -1.6))
	await _wait_block_at("echo_stone_1", Vector3i(-4, 0, 0))
	await _until_quiet("echo_bell_1")
	await _walk(0, LIFT_2_TOP, 0.25)
	await _walk(1, Vector3(0.5, 2.0, -6.6), 0.3)
	await _ring(1, "echo_bell_2")
	await _ride_up(0, Vector3(2.5, 4.0, -8.6))
	await _walk(0, Vector3(0.5, 4.0, -8.7))
	await _until_quiet("echo_bell_2")
	await _walk(1, LIFT_2_TOP, 0.25)
	await _ring(0, "echo_bell_2")
	await _ride_up(1, Vector3(2.5, 4.0, -8.6))
	await _wait_block_at("echo_stone_2", Vector3i(-4, 2, -7))
	assert_true(await _wait_creature_in("kit", OpenIslandsW2.ECHO_NEST), "the kit is home")
	await _walk(0, Vector3(2.0, 3.0, -14.5))
	await _walk(1, Vector3(3.9, 3.0, -14.5))
	await _assert_cleared_by_everyone("w2_echo_bells")


## 転がる玉: ホストが発射台を押し、参加者が台地の「投げる」を取ってきて発射台へ渡す（投げる×2）。
## ホストが発射台を台地の壁ぎわへ滑らせ、参加者が生き物に移動を渡す。2 人とも発射台を足場に上がる。
func test_rolling_shots_one_pushes_and_one_fetches_the_throw() -> void:
	await _start("w2_rolling_shots", 52300)
	await _walk(1, Vector3(-0.5, 0.0, -7.5), 0.25)
	await _ride_lift(1, "plateau_lift", Vector3(-2.5, 2.0, -8.5))
	await _walk(1, Vector3(-3.5, 2.0, -6.5), 0.6)
	await _interact_and_hold(1, null, THROW)
	await _walk(1, Vector3(0.5, 0.0, -3.5))
	await _push_times(0, "launcher", FORWARD, 5, Vector3(-1.5, -0.5, 0.0))
	await _push_times(0, "launcher", RIGHT, 4, Vector3(0.0, -0.5, 1.5))
	assert_eq(_block(0, "launcher").cell(), Vector3i(6, 0, -1), "lined up")
	var launcher_at := _block(0, "launcher").global_position
	await _walk(0, launcher_at + Vector3(-1.5, -0.5, 0.0), 0.3)
	await _walk(1, launcher_at + Vector3(-1.5, -0.5, 1.2), 0.3)
	await _lend(0, _block(0, "launcher"), THROW, TriggerMode.Kind.NONE)
	await _lend(1, _block(1, "launcher"), THROW, TriggerMode.Kind.NONE)
	await party.until(
		func() -> bool: return _w(0).activated.has("isle_bell"), "the far bell rings", 600
	)
	await _push_times(0, "launcher", FORWARD, 4, Vector3(-1.5, -0.5, 0.0))
	await _walk(0, Vector3(5.5, 0.0, -3.5), 0.3)
	await _lend(0, _block(0, "launcher"), LEFT, TriggerMode.Kind.REPEAT)
	await _wait_block_at("launcher", Vector3i(-1, 0, -5))
	await _walk(0, _block(0, "launcher").global_position + Vector3(0.0, -0.5, 1.6), 0.4)
	await party.settle(0)
	_w(0).interact(_block(0, "launcher"))
	await party.until(
		func() -> bool: return _w(0).ledger.tokens_on(_block(0, "launcher").entity_id).is_empty(),
		"recalled everything from the launcher"
	)
	await _give_kit_a_move(1)
	assert_true(await _wait_creature_in("kit", OpenIslandsW2.ROLLING_NEST), "the kit is home")
	await _walk_route(0, [Vector3(-0.5, 1.0, -4.5), Vector3(-3.5, 2.0, -5.5)])
	await _walk_route(1, [Vector3(-0.5, 1.0, -4.5), Vector3(-3.5, 2.0, -6.0)])
	await _walk(0, Vector3(-6.5, 1.0, -11.5))
	await _walk(1, Vector3(-5.5, 1.0, -11.5))
	await _assert_cleared_by_everyone("w2_rolling_shots")


## 三つの鐘の島（2026-11-30 本人の判断で北の鐘は崖の生き物の木の実だけ）: 参加者が先にジャンプをホストへ渡し、
## グローブで北の崖を登って、台地の北の縁の生き物へ自分の「投げる」を渡す。ホストは発射台で東、持ち上げ台で西を
## 鳴らし、ジャンプ×2 で落石から段・台地へ上がる。2 人ともゴールの窪みへ。
func test_three_bells_coop_split_launcher_and_creature() -> void:
	await _start(StageCatalog.THREE_BELLS_ID, 52400)
	await _give(1, 0, JUMP)
	# 参加者: グローブを拾って身につけ、北の崖を登る
	await _walk(1, Vector3(8.5, 0.0, 9.5), 0.5)
	await party.settle(1)
	_w(1).interact(null)
	var gloves := func() -> RuleVessel:
		for v in carried(_w(1).ledger, party.pid(1)):
			if v.part == RuleVessel.Part.HANDS:
				return v
		return null
	await party.until(func() -> bool: return gloves.call() != null, "the gloves are picked up")
	assert_true(_w(1).ledger_actions.equip((gloves.call() as RuleVessel).id), "wear the gloves")
	await party.until(
		func() -> bool: return _w(1).ledger.player_can(RuleAction.Kind.CLIMB, party.pid(1)),
		"the gloves are on"
	)
	await party.until(party.converged, "after wearing the gloves")
	await _walk_route(
		1,
		[
			Vector3(0.5, 0.0, -13.6),
			Vector3(0.5, 3.0, -16.5),
			Vector3(0.5, 5.0, -18.6),
			Vector3(-0.5, 5.0, -24.5),
		]
	)
	await _lend(1, _creature(1, "cliff_creature"), THROW, TriggerMode.Kind.NONE)
	await party.until(
		func() -> bool: return _w(0).activated.has("north_bell"),
		"the nut rings the north bell",
		600
	)
	# ホスト: 発射台で東、持ち上げ台で西
	await _walk(0, Vector3(9.5, 0.0, 1.5))
	await _lend(0, _block(0, "launcher"), THROW, TriggerMode.Kind.NONE)
	await party.until(
		func() -> bool: return _w(0).activated.has("east_bell"), "the launcher rings east", 600
	)
	await _walk(0, Vector3(-13.5, 1.0, 1.5))
	await _ride_lift(0, "west_lift", Vector3(-16.5, 3.0, -0.5))
	await _walk(0, Vector3(-18.1, 3.0, -0.5), 0.3)
	await party.settle(0)
	_w(0).interact(_w(0).bells_by_key["west_bell"])
	await party.until(
		func() -> bool: return _w(0).activated.has("west_bell"), "the west bell rings", 300
	)
	# ホスト: ジャンプ×2 で落石 → 段 → 台地（協力の近道）
	await _walk_route(
		0,
		[
			Vector3(-12.5, 0.0, -2.5),
			Vector3(-2.5, 0.0, -12.5),
			Vector3(-2.5, 2.0, -13.5),
			Vector3(-2.5, 3.0, -15.5),
			Vector3(-2.5, 5.0, -18.5),
		]
	)
	await _walk(0, Vector3(-1.5, 5.0, -20.5))
	await _walk(1, Vector3(0.5, 5.0, -20.5))
	await _walk(0, Vector3(-1.5, 4.0, -22.5))
	await _walk(1, Vector3(0.5, 4.0, -22.5))
	await _assert_cleared_by_everyone(StageCatalog.THREE_BELLS_ID)
