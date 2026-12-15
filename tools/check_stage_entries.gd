extends SceneTree
## 57面×1〜4人を、ホストの通常の入場経路から順に起動する。解法の通しプレイではない。
## godot --headless --fixed-fps 60 --script res://tools/check_stage_entries.gd [-- --players=4]
## 4人の回では全チェックポイントへの復帰位置も調べる。
## 重いので通常のテストに上乗せせず、公開ビルド前・大量の配置変更時に別に実行する。

const NetParty := preload("res://tests/integration/net_party.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var test := TestCase.new()
	test.tree = self
	var players := 0
	for arg in OS.get_cmdline_user_args():
		if arg not in ["--players=1", "--players=2", "--players=3", "--players=4"]:
			printerr("Expected --players=1..4 or no argument")
			quit(2)
			return
		players = int(arg.trim_prefix("--players="))
	test.assert_eq(StageCatalog.layouts.size(), 57)
	var entries := 0
	var returns := 0
	for count in range(1, StageDef.MAX_PLAYERS + 1):
		if players != 0 and count != players:
			continue
		var party := NetParty.new(test, count, "zz_stage_entries_%d" % count)
		await party.open()
		await party.join_all()
		for key: String in StageCatalog.layouts:
			await party.enter(key)
			_check(test, party, key, count)
			entries += 1
			if count == StageDef.MAX_PLAYERS:
				returns += await _check_returns(test, party, key)
		await party.close()
		print("Checked %d stage entries for %d player(s)" % [StageCatalog.layouts.size(), count])
	if returns > 0:
		print("Checked %d checkpoint landings" % returns)
	for failure in test.get_failures():
		printerr(failure)
	print("%d entries; %d failure(s)" % [entries, test.get_failures().size()])
	quit(0 if test.get_failures().is_empty() else 1)


func _check(test: TestCase, party: NetParty, key: String, count: int) -> void:
	var mode := StageVariant.Mode.SOLO if count == 1 else StageVariant.Mode.MULTI
	for i in count:
		var world := party.world(i)
		var label := "%s x%d (seat %d)" % [key, count, i]
		test.assert_eq(world.def.stage_id, key, label)
		test.assert_eq(world.def.variant.seats.size(), count, label)
		test.assert_eq(world.def.variant.mode(), mode, label)
		test.assert_eq(world.entity_ids, party.world(0).entity_ids, label)
		test.assert_eq(world.def.spawn_points, party.world(0).def.spawn_points, label)
		test.assert_eq(world.ledger.validate(), PackedStringArray(), label)
		var at := world.player.global_position
		test.assert_lt(at.distance_to(world.def.spawn_points[i]), 0.5, label + " at " + str(at))
	test.assert_true(party.converged(), key)
	# 操作の証明とは別に、実物の物体・鐘・橋をそのままにして位置だけをゴールに置く。
	var world := party.world(0)
	var ids := PackedInt32Array()
	for i in count:
		ids.append(party.pid(i))
	var snapshot := world.clear_snapshot(ids, ids)
	for id in ids:
		snapshot.positions[id] = world.def.clear_condition.goal_area().get_center()
	snapshot.grounded = ids
	var terrain_only := key in ["intro_jump_lend", "relay_carry"]
	test.assert_eq(
		world.def.clear_condition.is_met(snapshot),
		terrain_only,
		"%s x%d arrival alone" % [key, count]
	)


## 4人が同じ台座に戻る場合も、誰も壁・谷・別の仕掛けへ出ないことを実際の足元で確認する。
## ここでは配置だけを調べる。投票・復活・遅延パケットの手順は test_checkpoint_return。
func _check_returns(test: TestCase, party: NetParty, key: String) -> int:
	var world := party.host().world
	for i in world.def.checkpoints.size():
		var cp := "cp%d" % i
		var points := DirectorReset.checkpoint_targets(world, cp)
		for j in party.count():
			party.host()._teleport(party.pid(j), points[j])
		await test.wait_physics_frames(35)
		for j in party.count():
			var actor := party.world(j).player
			var at := actor.global_position
			var label := "%s %s seat %d at %s" % [key, cp, j, at]
			test.assert_eq(points.count(points[j]), 1, label)
			test.assert_true(actor.is_on_floor(), label)
			test.assert_false(party.directors[j].is_spectating(), label)
			test.assert_eq(world.checkpoint_at(at), cp, label)
			test.assert_lt(absf(at.y - world.def.checkpoints[i].y), 0.1, label)
			test.assert_lt(at.distance_to(points[j]), 0.45, label)
	return world.def.checkpoints.size() * party.count()
