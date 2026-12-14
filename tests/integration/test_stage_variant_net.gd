extends TestCase
## 入場→途中参加→CP→最初からの境界と、ホストが渡す復元データを実際のENetで検証する。

const NetParty := preload("res://tests/integration/net_party.gd")
const ID := "zz_stage_variant"

var party: NetParty


func before_each() -> void:
	StageCatalog.test_stages[ID] = _base
	StageCatalog.layouts[ID] = _layout
	party = NetParty.new(self, 3, "zz_variant")
	await party.open()


func after_each() -> void:
	await party.close()
	StageCatalog.test_stages.erase(ID)
	StageCatalog.layouts.erase(ID)


func _base() -> StageDef:
	var stage := StageCatalog.intro_jump_lend()
	stage.stage_id = ID
	return stage


func _layout(stage: StageDef) -> void:
	if stage.variant.mode() == StageVariant.Mode.MULTI:
		stage.spawn_points[0] = Vector3(-3.5, 0.0, 2.5)
		stage.spawn_points[1] = Vector3(3.5, 0.0, 2.5)
		stage.blocks.append(StageDef.BlockSpec.new("extra", Vector3i(-4, 0, 0)))
		stage.helpers[3] = [
			StageDef.PlacementSpec.in_world(RuleAction.Kind.DASH, Vector3(-4.5, 0.0, 4.5))
		]


func test_new_arrival_waits_for_new_run_instead_of_swapping_the_solo_checkpoint() -> void:
	var host := party.host()
	host.enter_stage(ID)
	var original := host.stage_run_id
	assert_eq(host.world.def.variant.mode(), StageVariant.Mode.SOLO)
	await party.join(1)
	await party.until(func() -> bool: return party.directors[1].is_spectating(), "waiting")
	host.request_vote()
	await party.until(func() -> bool: return host.lifecycle.reset_count() == 1, "solo reset")
	await wait_physics_frames(10)
	assert_eq(host.stage_run_id, original)
	assert_eq(host.world.def.variant.mode(), StageVariant.Mode.SOLO)
	assert_true(party.directors[1].is_spectating())
	assert_true(host.world.ledger.players().has(2))
	host.request_restart()
	await party.until(func() -> bool: return party.directors[1].stage_run_id != original, "new run")
	assert_eq(host.world.def.variant.mode(), StageVariant.Mode.MULTI)
	assert_eq(party.world(1).def.variant.seats, PackedInt32Array([1, 2]))
	assert_eq(party.world(1).entity_ids, host.world.entity_ids)
	assert_true(host.world.entity_ids.has("extra"))
	await party.join(2)
	assert_eq(party.world(2).def.variant.seats.size(), 2, "not guessed from the live roster")
	host.request_vote()
	party.directors[1].request_vote()
	await party.until(func() -> bool: return host.lifecycle.headcount() == 3, "join on reset")
	await wait_physics_frames(15)
	# もう一度「入場時は2人」のCPへ。2回目も第三者の持ち物と3人用補助が必要。
	host.request_vote()
	party.directors[1].request_vote()
	await party.until(func() -> bool: return host.lifecycle.reset_count() == 2, "repeat reset")
	await wait_physics_frames(15)
	assert_eq(host.loadout.helper_token_ids().size(), 1)
	assert_eq(host.world.ledger.ability_count(RuleAction.Kind.FORWARD, 3), 1)
	for side in 3:
		var world := party.world(side)
		assert_eq(world.def.variant.seats, PackedInt32Array([1, 2]))
		assert_lt(world.player.global_position.distance_to(world.def.spawn_point(side)), 0.6)
		assert_eq(world.ledger.validate(), PackedStringArray())


func test_host_can_compare_with_the_previous_layout_without_mixing_records() -> void:
	party.host().classic_stages = true
	await party.join(1)
	party.host().enter_stage(ID)
	await party.until(func() -> bool: return party.directors[1].stage_id == ID, "classic")
	assert_true(party.directors[1].classic_stages)
	assert_eq(party.world(1).def.variant.record_key(), "")
	assert_false(party.world(1).entity_ids.has("extra"))
	assert_true(DirectorHandover.layout_of(party.host().export_state()).classic)


func test_cross_layout_snapshot_and_handover_are_rejected_before_mutation() -> void:
	var host := party.host()
	host.enter_stage(ID)
	var solo := WorldSnapshot.capture(host.world)
	await party.join(1)
	host.request_restart()
	var multi := host.world
	assert_false(WorldSnapshot.matches(multi, solo))
	multi.player.global_position = Vector3(-2.5, 0.0, 1.5)
	WorldSnapshot.apply(multi, solo)
	assert_eq(multi.player.global_position, Vector3(-2.5, 0.0, 1.5))
	var state := host.export_state().duplicate(true)
	assert_eq(DirectorHandover.layout_of(state).mode(), StageVariant.Mode.MULTI)
	var start := (state["snapshots"] as Dictionary)[PartyLifecycle.STAGE_START] as Dictionary
	start["world"] = solo
	assert_eq(DirectorHandover.layout_of(state), null)
	host.adopt_state(state)
	assert_eq(host.world, multi)
	var layout := multi.def.variant.identity(ID)
	layout["revision"] = -1
	assert_eq(StageCatalog.decode_layout(ID, layout), null)
	assert_eq(StageCatalog.decode_layout(ID, StageVariant.new().identity(ID)), null)


## 同じ島に再入場するとIDや座標が同じ。前のrunから遅れて届いたフレームだけを無視する。
func test_late_world_frame_does_not_move_the_new_run() -> void:
	await party.join_all()
	await party.enter(ID)
	var previous := party.host().stage_run_id
	var old_world := party.host().world
	party.host().enter_stage(ID)
	assert_false(old_world.is_inside_tree(), "old colliders already left the physics space")
	var current := party.host().stage_run_id
	assert_ne(current, previous)
	await party.until(
		func() -> bool: return party.directors[1].stage_run_id == current, "entered again"
	)
	var receiver := party.nets[1]
	var world := party.world(1)
	var initial := world.nature.clock
	var sample := {"run_id": previous, "nature": initial + 9.0}
	receiver._frame(sample)
	assert_eq(world.nature.clock, initial, "ignore frames from the previous run")
	sample["run_id"] = current
	receiver._frame(sample)
	assert_eq(world.nature.clock, initial + 9.0, "apply the current run")


## 通知は届いたが位置フレームはまだ来ない間、石や動物が原点へ吸われない。
func test_client_keeps_authored_positions_while_waiting_for_the_first_frame() -> void:
	await party.join_all()
	party.nets[0].set_physics_process(false)
	party.host().enter_stage(StageCatalog.HILL_ID)
	await party.until(
		func() -> bool: return party.directors[1].stage_id == StageCatalog.HILL_ID, "replica ready"
	)
	await wait_physics_frames(12)
	var replica := party.world(1)
	for spec in replica.def.blocks:
		var block := replica.blocks[int(replica.entity_ids[spec.key])]
		assert_lt(
			block.global_position.distance_to(RuleBlock.cell_center(spec.cell)), 0.03, spec.key
		)
	for spec in replica.def.creatures:
		var animal := replica.creatures[int(replica.entity_ids[spec.key])]
		assert_lt(animal.global_position.distance_to(spec.position), 0.03, spec.key)
	party.nets[0].set_physics_process(true)
