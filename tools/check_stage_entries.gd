extends SceneTree
## 57面×1〜4人を、ホストの通常の入場経路から順に起動する。解法の通しプレイではない。
## godot --headless --fixed-fps 60 --script res://tools/check_stage_entries.gd [-- --players=4]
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
		await party.close()
		print("Checked %d stage entries for %d player(s)" % [StageCatalog.layouts.size(), count])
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
