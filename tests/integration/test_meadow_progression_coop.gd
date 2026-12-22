extends "res://tests/integration/coop_stage_route.gd"
## 入場時の名簿ごとに異なる位置から、実際に通信して全員でクリアする。

const BACK := RuleAction.Kind.BACK
const LEFT := RuleAction.Kind.LEFT
const RIGHT := RuleAction.Kind.RIGHT
const FORWARD := RuleAction.Kind.FORWARD


func _go(stage_id: String, port: int, count: int) -> void:
	await _start(stage_id, port, count, false)
	assert_eq(_w(0).def.variant.seats.size(), count)


## 仲間から受けたJは器がなく、UIでは空き枠を選んで次の相手へ貸す。
func _lend(i: int, target: Node3D, action: RuleAction.Kind, mode: TriggerMode.Kind) -> void:
	if _slot(i, action) != -1:
		await super._lend(i, target, action, mode)
		return
	await party.settle(i)
	var w := _w(i)
	var slot := _free_slot(i)
	var token_id := WorldQueries.giveable_token(w.ledger, party.pid(i), slot)
	assert_ne(token_id, -1, "received medal can be selected")
	if token_id == -1:
		return
	assert_eq(w.ledger.token(token_id).action, action)
	w.select_slot(slot)
	w.set_lend_mode(mode)
	var before := party.ledger_digest(i)
	assert_eq(w.lend_to(target, false), RuleLedger.LendResult.OK, "borrowed effect lent")
	await party.until(
		func() -> bool: return party.ledger_digest(i) != before, "received lent effect"
	)
	await party.until(party.converged, "received capability loan converges")


func _ride_live_west(i: int) -> void:
	await _walk(i, Vector3(-3.5, 0, -0.5))
	await _walk(i, Vector3(-3.5, 0, -1.5), 0.20)
	var me := _w(i).player
	var at := Vector3(-3.5, 2, -3.55)
	for n in range(480):
		var flat := Vector3(at.x, me.position.y, at.z) - me.position
		me.view_yaw = atan2(-flat.x, -flat.z)
		me.move_intent = Vector2(0, 1) if me.position.y >= 2.0 else Vector2.ZERO
		if me.position.z < -3.3:
			break
		await tree.physics_frame
	me.move_intent = Vector2.ZERO
	assert_gt(me.position.y, 1.9)
	await _walk(i, at)


func _relay_split(count: int, port: int) -> void:
	await _go(StageCatalog.RELAY_ID, port, count)
	# 反対の棚から来る仲間が石を用意する。下組はまだJを奪わず、動く台を全員で利用する。
	for n in range(3):
		await _walk(1, Vector3(5.7, 2, float(-9 - n) + 0.5))
		await _push(1, _block(1, "turn_lift"), FORWARD)
	assert_eq(_block(0, "turn_lift").cell(), Vector3i(4, 2, -12))
	for i in range(0, count, 2):
		await _ride_live_west(i)
	if not _w(0).ledger.tokens_on(_block(0, "bouncer").entity_id).is_empty():
		await _interact_and_hold(0, _block(0, "bouncer"), JUMP)
	assert_eq(_w(0).ledger.ability_count(JUMP, party.pid(0)), 1)
	for i in range(0, count, 2):
		await _walk_route(i, [Vector3(-3.5, 2, -9.6), Vector3(4.5, 2, -10.5)])
	var holder := 0
	for i in count:
		if i != holder:
			await _walk(i, Vector3(5.6, 2, -11.5))
			await _walk(holder, Vector3(5.3, 4, -13.5))
			await _give(holder, i, JUMP)
			holder = i
		await _walk_route(
			i, [Vector3(4.5, 2, -10.5), Vector3(4.5, 3, -11.5), Vector3(4.5, 4, -13.6)]
		)
	assert_eq(party.host().last_clear_text, "", "the flag still waits for the whole team")
	for i in count:
		await _walk(i, Vector3(2.1 + i, 3, -16.6))
	await _assert_cleared_by_everyone(StageCatalog.RELAY_ID)


func test_relay_duo() -> void:
	await _relay_split(2, 54800)


func test_relay_trio() -> void:
	await _relay_split(3, 54801)


func test_relay_quartet() -> void:
	await _relay_split(4, 54802)


func _steps_split(count: int, port: int) -> void:
	await _go("w1_lift_steps", port, count)
	await _walk(0, Vector3(-2.5, 0, 0.5))
	await _push(0, _block(0, "stone_low"), BACK)
	await _walk(0, Vector3(-2.2, 0, 3.5))
	await _interact_and_hold(0, _creature(0, "critter"), JUMP)
	await _walk_route(0, [Vector3(-3.5, 1, 0.5), Vector3(-3.5, 2, -2.5), Vector3(2.5, 2, -4.6)])
	await _give(0, 1, JUMP)
	await _walk(1, Vector3(4.5, 2, -6.5))
	await _ride_lift(1, "terrace_lift", Vector3(4.5, 4, -9.7))
	await _walk(1, Vector3(-2.5, 4, -10.4))
	await _push(1, _block(1, "stone_high"), LEFT)
	await _push(1, _block(1, "stone_high"), BACK)
	await _settle_block(0, "stone_high")
	assert_eq(_block(0, "stone_high").cell(), Vector3i(-4, 2, -8))
	await _walk_route(
		1,
		[
			Vector3(-3.5, 4, -10.5),
			Vector3(-3.5, 2, -5.5),
			Vector3(-2.5, 2, -1.5),
			Vector3(-2.5, 0, 2.5),
			Vector3(-2.2, 0, 3.5)
		]
	)
	await _lend(1, _creature(1, "critter"), JUMP, TriggerMode.Kind.NONE)
	await _lend(1, _creature(1, "critter"), RIGHT, TriggerMode.Kind.NONE)
	assert_true(await _wait_creature_in("critter", OpenIslandsW1.STEPS_NEST))
	for i in count:
		if i % 2 != 0 or i == 0:
			await _walk(i, Vector3(4.5, 0, 2.5))
		await _walk(i, Vector3(2.8 + i, 0, 4.4))
	await _assert_cleared_by_everyone("w1_lift_steps")


func test_steps_duo() -> void:
	await _steps_split(2, 54803)


func test_steps_trio() -> void:
	await _steps_split(3, 54804)


func test_steps_quartet() -> void:
	await _steps_split(4, 54805)


func _path_split(count: int, port: int) -> void:
	await _go("w1_push_path", port, count)
	await _walk(0, Vector3(7.5, 0, 0.5))
	await _push(0, _w(0).terrain_target(Vector3i(7, 1, -1)), BACK)
	await _walk(1, Vector3(7.0, 3, -9.5))
	await _push(1, _w(1).terrain_target(Vector3i(7, 2, -8)), BACK)
	await _walk(0, Vector3(0.8, 0, 3.5))
	await _lend(0, _creature(0, "kit"), RIGHT, TriggerMode.Kind.NONE)
	assert_true(await _wait_creature_in("kit", OpenIslandsW1.PATH_NEST))
	for i in count:
		if i % 2 != 0:
			await _walk_route(
				i, [Vector3(8.5, 0, -10.5), Vector3(8.5, 0, 1.5), Vector3(7.5, 0, 2.5)]
			)
		await _walk(i, Vector3(3.7 + i, 0, 4.5))
	await _assert_cleared_by_everyone("w1_push_path")


func test_path_duo() -> void:
	await _path_split(2, 54806)


func test_path_trio() -> void:
	await _path_split(3, 54807)


func test_path_quartet() -> void:
	await _path_split(4, 54808)


## 同じJを低い棚の搭乗者へ返し、全員が上がってから次の台に進む。
func _raise_west_group(key: String, from: Vector3, near_top: Vector3, count: int) -> void:
	var holder := 0
	for i in range(0, count, 2):
		await _walk(i, from)
		if i != holder:
			await _walk(holder, near_top)
			await _give(holder, i, JUMP)
			holder = i
		await _ride_lift(i, key, near_top)
	if holder != 0:
		await _give(holder, 0, JUMP)


func _hill_split(count: int, port: int) -> void:
	await _go(StageCatalog.HILL_ID, port, count)
	await _walk(1, Vector3(4.5, 4, -15.5))
	await _push(1, _w(1).terrain_target(Vector3i(4, 4, -14)), BACK)
	await _raise_west_group("hill_lower", Vector3(-5.5, 0, -1.1), Vector3(-5.5, 2, -3.55), count)
	await _raise_west_group("hill_upper", Vector3(-5.5, 2, -6.1), Vector3(-5.5, 4, -8.55), count)
	for i in count:
		if i % 2 == 0:
			await _walk_route(
				i, [Vector3(-5.5, 4, -14.5), Vector3(5.5, 4, -14.5), Vector3(5.5, 4, -17.5)]
			)
		await _walk_route(
			i, [Vector3(6.5, 4, -16.5), Vector3(6.5, 4, -22.5), Vector3(5.5 + i, 4, -23.0)]
		)
	await _assert_cleared_by_everyone(StageCatalog.HILL_ID)


func test_hill_duo() -> void:
	await _hill_split(2, 54809)


func test_hill_trio() -> void:
	await _hill_split(3, 54810)


func test_hill_quartet() -> void:
	await _hill_split(4, 54811)


func _quarry_split(count: int, port: int) -> void:
	await _go(StageCatalog.QUARRY_ID, port, count)
	await _walk(1, Vector3(1.5, 4, -12.2))
	await _push(1, _block(1, "high_load"), LEFT)
	await _push(1, _block(1, "high_load"), LEFT)
	assert_eq(_block(0, "high_load").cell(), Vector3i(0, 4, -13))
	await _walk(0, Vector3(-7.5, 0, 0.5))
	await _push(0, _block(0, "low_load"), RIGHT)
	await _push(0, _block(0, "low_load"), RIGHT)
	await _walk(0, Vector3(-6.5, 0, 0.5))
	await _push(0, _block(0, "low_load"), FORWARD)
	await _push(0, _block(0, "low_load"), FORWARD)
	assert_eq(_block(0, "low_load").cell(), Vector3i(-6, 0, -3))
	await _walk(0, Vector3(1.5, 0, 2.6))
	await _interact_and_hold(0, _block(0, "quarry_jump"), JUMP)
	await _raise_west_group("quarry_lower", Vector3(2.5, 0, -4.1), Vector3(2.5, 2, -6.55), count)
	await _raise_west_group("quarry_upper", Vector3(2.5, 2, -9.1), Vector3(2.5, 4, -11.55), count)
	for i in count:
		if i == 1:
			# 左へ動く石に押されたら、無理に横切らず西へ逃がしてから橋へ回る。
			await _walk_route(i, [Vector3(-2.6, 4, -12.35), Vector3(-2.5, 4, -15.5)])
		else:
			await _walk(i, Vector3(2.5, 4, -14.6))
		await _walk_route(
			i, [Vector3(-0.5, 4, -16.5), Vector3(-0.5, 4, -23.5), Vector3(-2.0 + i, 3, -24.6)]
		)
	await _assert_cleared_by_everyone(StageCatalog.QUARRY_ID)


func test_quarry_duo() -> void:
	await _quarry_split(2, 54812)


func test_quarry_trio() -> void:
	await _quarry_split(3, 54813)


func test_quarry_quartet() -> void:
	await _quarry_split(4, 54814)
