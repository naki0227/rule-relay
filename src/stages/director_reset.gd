class_name DirectorReset
extends RefCounted
## 全員リセットでは入場時の配置を維持する。「最初から」は新しい入場であり、ここを通らない。


static func apply(d: PartyDirector, decision: PartyResetDecision) -> void:
	var world := d.world
	var loadout := d.loadout
	var start: Dictionary = d._snapshots[PartyLifecycle.STAGE_START]
	var saved: Dictionary = d._snapshots.get(decision.checkpoint_id, start)
	if (
		not WorldSnapshot.matches(world, saved["world"] as Dictionary)
		or not loadout.matches(saved["loadout"] as Dictionary)
	):
		world.message_posted.emit("配置が異なるため、チェックポイントから復元できません")
		return
	var at := (
		world.checkpoint_position(decision.checkpoint_id)
		if decision.checkpoint_id != PartyLifecycle.STAGE_START
		else world.spawn_for(RuleLedger.PLAYER_ID)
	)
	WorldSnapshot.apply(world, saved["world"] as Dictionary)
	loadout.restore_state(saved["loadout"] as Dictionary)
	# 鳴らした鐘も、その時点に戻す（やり直したのに「鳴らした」まま数えない）
	world.activated = (saved.get("activated", PackedStringArray()) as PackedStringArray).duplicate()
	for player_id in decision.active_player_ids:
		if not world.ledger.has_entity(player_id):
			world.ledger.register_player(player_id)
		elif not world.ledger.players().has(player_id):
			world.ledger.set_player_present(player_id, true)
	# いない人（抜けた・通信が切れたまま）の手元は、戻った先のチェックポイントに置く（拾える）
	for player_id in world.ledger.players():
		if not decision.active_player_ids.has(player_id):
			world.ledger.set_player_present(player_id, false, at)
	# ソロ中の観戦者はCPに戻っても空の手で待機する（次の入場の名簿から消さない）。
	for waiting in d.lifecycle.players_in(PartyLifecycle.State.WAITING_SPECTATOR):
		if not world.ledger.has_entity(waiting):
			world.ledger.register_player(waiting)
		else:
			world.ledger.set_player_present(waiting, true)
	for player_id in decision.active_player_ids:
		loadout.restore_joiner(world.ledger, player_id, decision.active_player_ids.find(player_id))
	if loadout.headcount != decision.headcount:
		loadout.rebuild_helpers(world.ledger, decision.headcount)
	for i in decision.active_player_ids.size():
		var player_id := decision.active_player_ids[i]
		var target := at + Vector3(0.8 * i, 0.3, 0.0)
		if (
			decision.checkpoint_id == PartyLifecycle.STAGE_START
			and not world.def.variant.seats.is_empty()
		):
			# A/Bが別の岸でも同じ側へ集めない。遅れて加わった人には空いている席を割り当てる。
			target = world.def.spawn_point(
				_seat(world.def.variant, decision.active_player_ids, player_id)
			)
		d._teleport(player_id, target)
	world.message_posted.emit("チェックポイントからやり直します（世界も元に戻りました）")


static func _seat(variant: StageVariant, active: PackedInt32Array, player: int) -> int:
	var seats := variant.seats.duplicate()
	seats.resize(StageDef.MAX_PLAYERS)
	for i in seats.size():
		if not active.has(seats[i]):
			seats[i] = 0
	for id in active:
		if not seats.has(id):
			seats[seats.find(0)] = id
	return seats.find(player)
