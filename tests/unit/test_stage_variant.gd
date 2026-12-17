extends TestCase
## 配置は入場時の名簿から決まる。記録は分けても、進行と初回報酬は共有。


func test_wire_identity_is_bound_to_layout_stage_and_seat_order() -> void:
	var ids := PackedInt32Array([2, 4])
	var layout := StageVariant.new(ids)
	ids.clear()
	assert_eq(layout.mode(), StageVariant.Mode.MULTI)
	for count: int in [2, 3, 4]:
		var seats := PackedInt32Array([1, 2, 3, 4]).slice(0, count)
		assert_eq(StageVariant.new(seats).record_key(), layout.record_key())
	assert_ne(StageVariant.new([1]).record_key(), layout.record_key())
	var data := layout.identity("isle")
	assert_true(layout.matches("isle", data))
	assert_false(layout.matches("other", data))
	assert_false(StageVariant.new([4, 2]).matches("isle", data))
	data["revision"] = StageVariant.REVISION + 1
	assert_false(layout.matches("isle", data))
	assert_false(StageVariant.valid_seats([1, 1]))
	assert_false(StageVariant.valid_seats([0, 2]))
	assert_false(StageVariant.valid_seats([1, 2, 3, 4, 5]))
	assert_eq(DirectorReset._seat(layout, [2, 3, 4], 3), 2)
	assert_eq(DirectorReset._seat(layout, [1, 4], 1), 0)


func test_solo_reset_keeps_new_arrivals_waiting_across_migration() -> void:
	var lifecycle := PartyLifecycle.new()
	lifecycle.start_stage([1])
	lifecycle.join_on_reset = false
	lifecycle.join(2)
	var restored := PartyLifecycle.from_dict(lifecycle.to_dict())
	assert_false(restored.join_on_reset)
	restored.die(1)
	var reset := restored.take_pending_reset()
	assert_eq(reset.active_player_ids, PackedInt32Array([1]))
	assert_eq(reset.joined_player_ids, PackedInt32Array())
	assert_eq(restored.state_of(2), PartyLifecycle.State.WAITING_SPECTATOR)


func test_latched_bridge_stays_up_on_the_second_ring_and_restores_both_sides() -> void:
	var spec := MechanismSpecs.DoorSpec.new("bridge", Vector3i.ZERO, ["bell"])
	spec.mode = MechanismSpecs.DoorMode.LATCH
	spec.inverted = true
	var door := SwitchDoor.new()
	door.setup(spec)
	assert_true(door.wants_open(false), "initially sunk")
	var start := door.capture_state()
	assert_false(door.wants_open(true))
	var checkpoint := door.capture_state()
	assert_false(door.wants_open(false), "the bell expired")
	assert_false(door.wants_open(true), "a second shot cannot drop a teammate")
	door.restore_state(start)
	assert_true(door.wants_open(false))
	door.restore_state(checkpoint)
	assert_false(door.wants_open(false))
	door.free()


func test_fresh_and_old_runs_keep_separate_bests_but_share_progress() -> void:
	var stage := "prototype_island"
	var table := RewardTable.provisional()
	var progress := PlayerProgress.new()
	var keys := ["", StageVariant.new([1]).record_key(), StageVariant.new([1, 3]).record_key()]
	for i in keys.size():
		var run := StageRunRewards.new(stage, "run-%d" % i)
		var metrics := RunMetrics.create(20.0 + i, 3, 1)
		metrics.layout = keys[i]
		var statuses: Dictionary[String, int] = {"p": StageRunRewards.Status.ACTIVE}
		assert_true(run.settle(statuses, metrics, 100 + i))
		var restored := StageRunRewards.from_dict(run.to_dict())
		var event := restored.event_for("p")
		if i == 0:
			(event["metrics"] as Dictionary).erase("layout")
		var result := progress.apply_reward_event(event, table)
		assert_eq(result.first_clear, i == 0)
		assert_eq(
			progress.apply_reward_event(event, table).outcome, PlayerProgress.Outcome.DUPLICATE
		)
		var save := progress.to_dict()
		if i == 0:
			var old_stage := (save["stages"] as Dictionary)[stage] as Dictionary
			old_stage.erase("variant_records")
		progress = PlayerProgress.from_dict(JSON.parse_string(JSON.stringify(save)) as Dictionary)
	assert_eq(progress.clear_count(stage), 3)
	assert_eq(progress.first_clear_time(stage), 100)
	for i in keys.size():
		var best := progress.record(stage, PlayerProgress.AXIS_FASTEST, keys[i])
		assert_eq(best["value"], 20.0 + i)


func test_only_reworked_maps_reject_v054_layouts_and_use_a_new_record_key() -> void:
	var seats := PackedInt32Array([1, 2])
	for id: String in [StageCatalog.INTRO_ID, StageCatalog.RELAY_ID, "w7_summit_6"]:
		var before := StageVariant.new(seats)
		var today := StageCatalog.layout_for(id, seats)
		var rebuilt := StageCatalog.by_id(id, today).variant
		assert_eq(today.record_key(), rebuilt.record_key(), id)
		assert_true(rebuilt.matches(id, today.identity(id)), id)
		var changed := id == StageCatalog.RELAY_ID
		assert_eq(rebuilt.matches(id, before.identity(id)), not changed, id)
		assert_eq(StageCatalog.decode_layout(id, before.identity(id)) == null, changed, id)
		assert_eq(today.record_key() != before.record_key(), changed, id)
	assert_eq(
		StageCatalog.decode_layout(StageCatalog.HUB_ID, StageVariant.new().identity("hub")), null
	)
