extends TestCase
## 2 人の広場（オーバーワールド）: 協力中の広場はホストの進行で決まる（参加者の自分の進行ではない）。
## 参加者はホストと同じ地形・洞くつ・住む生き物を見て、自分の出現地点に立ち、ホストが洞くつの地図でステージを
## 選ぶと一緒にステージへ行く。部屋の組み立ては net_party.gd（docs/adr/0013・0027）。

const NetParty := preload("res://tests/integration/net_party.gd")

var party: NetParty


func before_each() -> void:
	party = NetParty.new(self, 2, "zz_test_overworld_net")


func after_each() -> void:
	await party.close()


func _clear_on_host(stage_id: String) -> void:
	var rewards := StageRunRewards.new(stage_id, stage_id + "#net-test")
	var statuses: Dictionary[String, int] = {"1": StageRunRewards.Status.ACTIVE}
	rewards.settle(statuses, RunMetrics.new(), 1_790_000_000)
	party.host().progress.apply_reward_event(rewards.event_for("1"), party.host().table)


func _has_bridge(def: StageDef) -> bool:
	for box: Array in def.terrain_boxes:
		var lo := box[0] as Vector3i
		var hi := box[1] as Vector3i
		if lo.x <= 25 and hi.x >= 25 and lo.z <= 5 and hi.z >= 5:
			return true
	return false


func test_two_players_share_the_hosts_overworld_and_enter_a_stage_together() -> void:
	party.host().all_stages_open = false
	party.host().all_regions_open = false
	_clear_on_host(StageCatalog.QUARRY_ID)
	await party.open(StageCatalog.HUB_ID, 38000)
	await party.join_all()
	var client := party.directors[1]
	var seen := client.world.def
	assert_false(client.progress.has_cleared(StageCatalog.QUARRY_ID), "the client never cleared it")
	assert_true(_has_bridge(seen), "the client sees the bridge opened by the host's clear")
	assert_true(seen.overworld.cave("w2").open, "same open caves as the host")
	assert_false(seen.overworld.cave("w3").open)
	var entries := client.map_entries("w2")
	assert_true(entries[0].open, "the client's map opens the same stages as the host's")
	assert_false(entries[1].open)
	assert_ne(seen.overworld.resident(StageCatalog.QUARRY_ID), null, "same residents as the host")
	var spawn := client.world.spawn_for(party.pid(1))
	assert_lt(client.world.player.global_position.distance_to(spawn), 1.0, "own spawn point")
	# ホストが地図で導入を選ぶと、2 人とも導入へ（ホストが決める）
	party.host().choose_stage(StageCatalog.INTRO_ID)
	await party.until(
		func() -> bool: return client.stage_id == StageCatalog.INTRO_ID, "the client follows"
	)
	assert_eq(party.host().lifecycle.formal_participants().size(), 2)
