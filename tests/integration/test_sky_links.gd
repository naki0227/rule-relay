extends "res://tests/integration/world_coop.gd"
## 3-5: 上の射手を戻すレバーと、最後のひとつのジャンプの返却まで実入力でたどる。


func test_launcher_crossing_returns_the_shooter_and_relays_a_single_jump() -> void:
	await _start(World3Stages.GAP_RELAY_ID, 48300, false)
	assert_eq(_slot(0, JUMP), -1)
	assert_true(await _wait_door("shooter_return", false))
	await _give(1, "lamb", RIGHT, true)
	assert_true(await _wait_wish("lamb"))
	assert_true(await _walk(1, Vector3(0.5, 0, 0.5)))
	await _give(0, "launcher", THROW)
	assert_true(await _wait_door("relay_bridge", true))
	assert_true(await _walk(1, Vector3(0.5, 0, -10.5)))
	assert_true(await _walk(1, Vector3(-2.5, 0, -11.5)))
	await party.settle(1)
	_w(1).interact(null)
	assert_true(await _wait_door("shooter_return", true))
	for p: Vector3 in [
		Vector3(6.5, 3, -12.5),
		Vector3(6.5, 0, -9.5),
		Vector3(-2.5, 0, -9.5),
		Vector3(-3.5, 0, -12.5)
	]:
		assert_true(await _walk(0, p))
	await _give(1, 0, JUMP)
	assert_true(await _walk(1, Vector3(-4.5, 0, -12.5)))
	for i in 2:
		assert_true(await _walk(i, Vector3(-4.5, 1, -13.5)))
		assert_true(await _walk(i, Vector3(-4.5, 2, -15.1)))
		if i == 0:
			assert_true(await _walk(0, Vector3(-4.5, 2, -14.45), 0.15))
			await party.settle(0)
			await party.settle(1)
			_w(0).select_slot(_free_slot(0))
			assert_eq(_w(0).lend_to(_w(0).avatars[party.pid(1)], false), RuleLedger.LendResult.OK)
			await party.until(
				func() -> bool: return _w(1).ledger.player_can(JUMP, party.pid(1)), "jump returned"
			)
	await _both_in_goal([Vector3(-4.6, 1, -18), Vector3(-3.4, 1, -18)])
