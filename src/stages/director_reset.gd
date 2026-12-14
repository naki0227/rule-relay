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
	var targets: Array[Vector3] = []
	if decision.checkpoint_id != PartyLifecycle.STAGE_START:
		targets = checkpoint_targets(world, decision.checkpoint_id)
	for i in decision.active_player_ids.size():
		var player_id := decision.active_player_ids[i]
		var target := at + Vector3(0.8 * i, 0.3, 0.0)
		if not targets.is_empty():
			target = targets[i]
		elif not world.def.variant.seats.is_empty():
			# A/Bが別の岸でも同じ側へ集めない。遅れて加わった人には空いている席を割り当てる。
			target = world.def.spawn_point(
				_seat(world.def.variant, decision.active_player_ids, player_id)
			)
		d._teleport(player_id, target)
	world.message_posted.emit("チェックポイントからやり直します（世界も元に戻りました）")


## 狭い台でも台座から離れないよう、足場のある隣接セルの方向だけに広げる。
## 1列に並べると、3・4人目が谷や段差の中に戻る。復活のときは0番を生存者に残す。
static func checkpoint_targets(world: StageWorld, cp: String) -> Array[Vector3]:
	var at := world.checkpoint_position(cp)
	var points: Array[Vector3] = []
	var lift := Vector3.UP * 0.3
	if world.def.variant.seats.is_empty():
		for i in StageDef.MAX_PLAYERS:
			points.append(at + lift + Vector3.RIGHT * 0.8 * i)
		return points
	if _open(world, at):
		points.append(at + lift)
	# 台座の半径は1.3m。幅1マスの通路でも、中心から前後に二人ずつ立てる。
	for distance: float in [0.6, 1.2]:
		for direction: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var spot := at + direction * distance
			if _open(world, spot):
				points.append(spot + lift)
				if points.size() == StageDef.MAX_PLAYERS:
					return points
	# 動かした箱などで余白がない場合、アバター同士は衝突しないので安全な場所を共有する。
	while points.size() < StageDef.MAX_PLAYERS:
		points.append(at + lift if points.is_empty() else points[0])
	return points


static func _open(world: StageWorld, at: Vector3) -> bool:
	var cell := Vector3i(at.floor())
	if not world.terrain.has_cell(cell + Vector3i.DOWN):
		return false
	for offset: Vector3i in [Vector3i.ZERO, Vector3i.UP]:
		if world.terrain.has_cell(cell + offset):
			return false
	var r := PlayerAvatar.RADIUS
	var body := AABB(at - Vector3(r, 0, r), Vector3(2 * r, PlayerAvatar.HEIGHT + 0.3, 2 * r))
	for block: RuleBlock in world.blocks.values():
		if body.intersects(AABB(block.global_position - Vector3.ONE * 0.5, Vector3.ONE)):
			return false
	for bell in world.bells:
		if body.intersects(
			AABB(bell.global_position - Vector3(0.5, 0, 0.5), Vector3(1, Bell.HEIGHT, 1))
		):
			return false
	for door in world.def.mechanisms.doors:
		if body.intersects(AABB(Vector3(door.cell), Vector3(door.size))):
			return false
	for warp in world.def.mechanisms.warps:
		if cell == warp.cell:
			return false
	for plate in world.def.mechanisms.plates:
		var extent := Vector3(plate.size.x, 1, plate.size.y)
		if AABB(Vector3(plate.cell), extent).has_point(at):
			return false
	return true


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
