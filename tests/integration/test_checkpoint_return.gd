extends TestCase
## 台座での全員リセット／復活。先に落ちた人を崖や壁の中に戻さない。

const NetParty := preload("res://tests/integration/net_party.gd")


func test_four_players_rewind_and_revive_without_falling_off_the_checkpoint() -> void:
	var p := NetParty.new(self, 4, "zz_checkpoint_return")
	await p.open(StageCatalog.HUB_ID, 48600)
	await p.join_all()
	for key: String in [StageCatalog.BELL_ID, World6Stages.WARP_ID]:
		await p.enter(key)
		var cp := p.host().world.def.checkpoints[1]
		await p.place(0, cp + Vector3(0, 0.1, 0))
		await p.until(
			func() -> bool: return p.host().lifecycle.latest_checkpoint() == "cp1",
			key + " activates cp1",
			90
		)
		for d in p.directors:
			d.request_vote()
		await p.until(
			func() -> bool: return p.host().lifecycle.reset_count() == 1, key + " resets", 120
		)
		await _assert_landed(p, cp, key + " reset")
		for i in range(1, 4):
			p.world(i).player.global_position = Vector3(0, Tuning.FALL_LIMIT_Y - 3, 0)
			p.world(i).player.velocity = Vector3.ZERO
		await p.until(
			func() -> bool:
				return (
					p.host().lifecycle.players_in(PartyLifecycle.State.DEAD_SPECTATING).size() == 3
				),
			key + " all three dead",
			90
		)
		var old := p.world(1).player.remote_state()
		old.append(p.host().stage_run_id)
		old.append(p.nets[1].local_arrival)
		p.host().world.interact(null)
		await p.until(
			func() -> bool:
				return p.host().lifecycle.players_in(PartyLifecycle.State.ACTIVE).size() == 4,
			key + " revived",
			90
		)
		await p.until(
			func() -> bool: return p.nets[1].local_arrival > int(old[6]), key + " relocated", 90
		)
		# 復活後に、落ちた時点で送った位置が遅れて到着。これで二度死なない。
		p.nets[1].set_physics_process(false)
		p.nets[1]._avatar_state.rpc_id(1, old)
		await wait_physics_frames(12)
		p.nets[1].set_physics_process(true)
		await _assert_landed(p, cp, key + " revive")
		assert_eq(p.host().lifecycle.reset_count(), 1)
	await p.close()


func _assert_landed(p: NetParty, cp: Vector3, label: String) -> void:
	await wait_physics_frames(34)
	for i in 4:
		var actor := p.world(i).player
		assert_false(p.directors[i].is_spectating(), label)
		for prev in i:
			assert_gt(
				actor.global_position.distance_to(p.world(prev).player.global_position), 0.5, label
			)
		assert_true(actor.is_on_floor(), label)
		assert_lt(absf(actor.global_position.y - cp.y), 0.1, label)
		assert_lt(actor.global_position.distance_to(cp), StageWorld.CHECKPOINT_RADIUS, label)
		assert_eq(p.host().lifecycle.state_of(p.pid(i)), PartyLifecycle.State.ACTIVE, label)
	assert_true(p.converged(), label)
