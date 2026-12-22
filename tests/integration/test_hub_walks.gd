extends "res://tests/integration/island_playthrough.gd"
## 育った町（W1 を全部クリアして、建物と住む生き物がそろった）を、プレイヤーと同じ歩き方で回る
## （docs/adr/0025・0027）。建物・木・噴水に当たり判定が付いても、出現地点から W1 の洞くつの奥・鐘・札の門・
## 高台の台・ほかの地方への橋へも歩いて行ける。洞くつの奥に歩いて入ると地図が開く。建物は通り抜けられない。
## 格子で道を探す確かめ（全部の進み具合・全部の洞くつ）は test_hub_layout.gd。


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
	assert_eq(w.def.overworld.buildings().size(), 1, "the W1 plot in the town is built")


func test_the_w1_cave_and_every_puzzle_are_a_walk_away_in_a_developed_town() -> void:
	await _developed()
	var opened: PackedStringArray = []
	w.cave_entered.connect(func(id: String) -> void: opened.append(id))
	var plaza := HubPlan.region("w1").plaza
	var center := Vector3(plaza.x, 0.0, plaza.y + HubPlan.PLAZA_RING + 0.8)
	assert_true(await _walk_to(center, 0.5), "from the spawn to the plaza")
	var cave := w.def.overworld.cave("w1")
	var ahead := Basis(Vector3.UP, cave.facing) * Vector3.FORWARD
	assert_true(await _walk_to(cave.position + ahead * 2.0, 0.4), "in front of the W1 cave")
	assert_true(await _walk_to(cave.trigger.get_center() - Vector3(0, 1.2, 0), 0.4, 240), "inside")
	assert_eq(opened, PackedStringArray(["w1"]), "walking in opened the map once")
	assert_true(await _walk_to(cave.position + ahead * 3.0, 0.5), "back out")
	assert_true(await _walk_to(center, 0.6), "back to the plaza")
	for via: Array in [
		[Vector3(2.5, 0.0, -9.0), Overworld.BELL_AT + Vector3(-1.2, 0.0, 0.8)],
		[Vector3(-14.0, 0.0, 12.5)],
		[Vector3(Overworld.LEDGE_LIFT.x - 1.0, 0.0, Overworld.LEDGE_LIFT.y + 0.5)],
		[Vector3(21.5, 0.0, 5.5)],
		[Vector3(-18.5, 0.0, 0.5)],
		[Vector3(2.5, 0.0, -15.5)],
	]:
		for point: Vector3 in via:
			assert_true(await _walk_to(point, 0.5), "walked to %s" % point)
		assert_true(await _walk_to(center, 0.6), "and back")


## 町の家は当たり判定があり、まっすぐ歩いても通り抜けられない（2026-12-02 本人「無駄に当たり判定もない」）。
## 高跳びのブーツ（1-5）を持つと屋根に跳び乗れるので、ブーツの無い初めの町で確かめる。
func test_a_building_is_solid() -> void:
	await _enter(StageCatalog.HUB_ID)
	var house: OverworldLayout.PropSpec = null
	for p in w.def.overworld.props:
		if p.model == "ow_house" and not p.building:
			house = p
			break
	var ahead := Basis(Vector3.UP, house.yaw) * Vector3.FORWARD
	await _walk_to(house.position + ahead * 3.0, 0.4)
	var behind := house.position - ahead * 3.0
	assert_false(await _try_walk_to(behind, 0.4, 150), "cannot walk through the house")
	var gap := Vector2(_me().global_position.x - house.position.x, 0.0)
	gap.y = _me().global_position.z - house.position.z
	assert_gt(gap.length(), 1.0, "stopped outside its walls")


func test_the_eighth_cave_is_a_walk_from_the_w7_bridge_after_the_river() -> void:
	director.all_regions_open = false
	director.all_stages_open = false
	for world in CampaignPlan.main_worlds():
		if world.id == "w8":
			break
		for stage in world.slots:
			_clear(stage.stage_id)
	await _enter(StageCatalog.HUB_ID)
	var opened: PackedStringArray = []
	w.cave_entered.connect(func(id: String) -> void: opened.append(id))
	for point: Vector3 in [
		Vector3(2.0, 0, 8.3),
		Vector3(4.8, 0, 1.5),
		Vector3(3.1, 0, -11.5),
		Vector3(2.5, 0, -16.0),
		Vector3(2.5, 4, -24.0),
		Vector3(2.5, 4, -41.0),
		Vector3(2.5, 4, -53.0),
		Vector3(2.5, 7, -66.0),
		Vector3(12.5, 7, -71.5),
		Vector3(18.5, 7, -72.0),
		Vector3(25.5, 7, -72.0),
		Vector3(34.5, 9, -72.0),
	]:
		assert_true(await _walk_to(point, 0.5, 480), "walk to the new cave via %s" % point)
	var cave := w.def.overworld.cave("w8")
	assert_true(cave.open)
	var ahead := Basis(Vector3.UP, cave.facing) * Vector3.FORWARD
	await _walk_to(cave.position + ahead * 2.0)
	assert_true(await _walk_to(cave.trigger.get_center() - Vector3(0, 1.2, 0), 0.4))
	assert_eq(
		opened, PackedStringArray(["w8"]), "the campaign opens the eighth map, not the seventh"
	)
