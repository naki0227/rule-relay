extends "res://tests/integration/island_playthrough.gd"
## 育った広場（W1 を全部クリアして、建物と住む生き物がそろった）を、プレイヤーと同じ歩き方で回る
## （docs/adr/0025）。建物・木・ポータルの柱に当たり判定が付いても、出現地点から W1 のどの門・鐘・札の門・
## 高台の台・ほかの地方への橋へも歩いて行ける。建物は当たり判定があって通り抜けられない。
## 格子で道を探す確かめ（全部の進み具合・全部の門）は test_hub_layout.gd。


func _clear(stage_id: String) -> void:
	var rewards := StageRunRewards.new(stage_id, stage_id + "#hub-walk-test")
	var statuses: Dictionary[String, int] = {"1": StageRunRewards.Status.ACTIVE}
	rewards.settle(statuses, RunMetrics.new(), 1_790_000_000)
	var result := director.progress.apply_reward_event(rewards.event_for("1"), director.table)
	assert_eq(result.outcome, PlayerProgress.Outcome.APPLIED, "cleared %s" % stage_id)


func _developed() -> void:
	for s in CampaignPlan.built_slots(CampaignPlan.world("w1")):
		_clear(s.stage_id)
	await _enter(StageCatalog.HUB_ID)
	assert_eq(w.def.overworld.buildings().size(), 2, "both W1 plots are built")


func test_every_w1_portal_and_puzzle_is_a_walk_away_in_a_developed_hub() -> void:
	await _developed()
	var plaza := HubPlan.region("w1").plaza
	var center := Vector3(plaza.x, 0.0, plaza.y)
	assert_true(await _walk_to(center, 0.5), "from the spawn to the plaza")
	for s in CampaignPlan.built_slots(CampaignPlan.world("w1")):
		var portal := w.def.overworld.portal(s.stage_id)
		var ahead := Basis(Vector3.UP, portal.facing) * Vector3.FORWARD
		assert_true(
			await _walk_to(portal.position + ahead * 2.0, 0.4), "in front of %s" % s.stage_id
		)
		assert_true(await _walk_to(portal.position, 0.4, 240), "into %s" % s.stage_id)
		assert_eq(w.entrance_at(_me().global_position), s.stage_id, "standing in %s" % s.stage_id)
		assert_true(await _walk_to(portal.position + ahead * 3.0, 0.5), "back out")
		assert_true(await _walk_to(center, 0.6), "back to the plaza")
	for via: Array in [
		[Vector3(8.5, 0.0, -6.0), Overworld.BELL_AT + Vector3(-1.2, 0.0, 0.8)],
		[Vector3(-14.0, 0.0, 12.5)],
		[Vector3(Overworld.LEDGE_LIFT.x - 1.0, 0.0, Overworld.LEDGE_LIFT.y + 0.5)],
		[Vector3(21.5, 0.0, 5.5)],
		[Vector3(-18.5, 0.0, 0.5)],
		[Vector3(2.5, 0.0, -15.5)],
	]:
		for point: Vector3 in via:
			assert_true(await _walk_to(point, 0.5), "walked to %s" % point)
		assert_true(await _walk_to(center, 0.6), "and back")


## 建物は当たり判定があり、まっすぐ歩いても通り抜けられない（2026-12-02 本人「無駄に当たり判定もない」）。
func test_a_building_is_solid() -> void:
	await _developed()
	var building := w.def.overworld.buildings()[1]  # 見晴らし台（高さ 4 の箱）
	var plot := HubPlan.plots("w1")[1] as Array
	var ahead := Basis(Vector3.UP, float(plot[1])) * Vector3.FORWARD
	await _walk_to(building.position + ahead * 3.0, 0.4)
	var behind := building.position - ahead * 3.0
	assert_false(await _try_walk_to(behind, 0.4, 150), "cannot walk through the building")
	var gap := Vector2(_me().global_position.x - building.position.x, 0.0)
	gap.y = _me().global_position.z - building.position.z
	assert_gt(gap.length(), 1.0, "stopped outside its walls")
