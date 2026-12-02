extends TestCase
## 2 人の協力: 参加者が洞くつに歩いて入ると、参加者の画面で地図が開く。地図で選ぶと投票になり（ホストの画面にも
## 選ばれたステージが出る）、ホストが選ぶとすぐ全員で入る。参加者も同じ目的の一覧と進み具合を見る（ホストが数えて
## 配る）。「このステージから出る」はホストなら全員で、参加者なら投票。戻ると 2 人とも洞くつの口の外に、出現地点と
## 同じ並びで外を向いて立つ。クリアの後も同じ。「このステージを最初から」も同じ決め方（docs/adr/0020・0027）。
## 部屋の組み立ては net_party.gd。

const NetParty := preload("res://tests/integration/net_party.gd")
const ROLLING := "w2_rolling_shots"

var party: NetParty


func before_each() -> void:
	party = NetParty.new(self, 2, "zz_test_cave_entry_net")


func after_each() -> void:
	await party.close()


func _lines(i: int) -> PackedStringArray:
	return StageObjectives.describe_all(party.directors[i].objectives)


func _in_hub_at_cave(stage_id: String) -> bool:
	var world_id := CampaignPlan.slot(stage_id).world_id
	for i in party.count():
		var d := party.directors[i]
		if d.stage_id != StageCatalog.HUB_ID or d.world.def.overworld == null:
			return false
		var spot := d.world.def.overworld.cave(world_id).returns[i]
		var at := d.world.player.global_position
		if Vector2(at.x - spot.x, at.z - spot.z).length() > 0.3:
			return false
	return true


func _assert_spread_and_facing(stage_id: String) -> void:
	var client := party.directors[1]
	var cave := client.world.def.overworld.cave(CampaignPlan.slot(stage_id).world_id)
	var host_at := party.world(0).player.global_position
	var client_at := party.world(1).player.global_position
	assert_gt(host_at.distance_to(client_at), 0.8, "spread like the spawn points")
	assert_almost(party.world(1).camera_rig.yaw, cave.return_view_yaw, 0.01, "the client looks out")
	for i in party.count():
		var w := party.world(i)
		assert_eq(w.def.overworld.cave_at(w.player.global_position), "", "side %d is outside" % i)


## 参加者が W1 の洞くつの奥へ歩いて入ると、参加者の画面だけで地図が開く。地図で 1-2 を選ぶと投票が開き
## （ホストが数え、2 人の画面に選ばれたステージと 1 / 2 が出る）、ステージにはまだ入らない。ホストが地図で同じ
## ステージを選ぶと、全員で入る。
func test_a_client_walks_into_a_cave_and_the_vote_flow_works() -> void:
	await party.open(StageCatalog.HUB_ID, 40600)
	await party.join_all()
	var opened: Array[String] = []
	var host_opened: Array[String] = []
	party.world(1).cave_entered.connect(func(id: String) -> void: opened.append(id))
	party.world(0).cave_entered.connect(func(id: String) -> void: host_opened.append(id))
	var cave := party.world(1).def.overworld.cave("w1")
	var ahead := Basis(Vector3.UP, cave.facing) * Vector3.FORWARD
	await party.place(1, cave.position + ahead * 2.0 + Vector3(0.0, 0.1, 0.0))
	await wait_physics_frames(int(CaveReturn.GRACE * 60.0) + 2)
	var me := party.world(1).player
	me.view_yaw = cave.facing + PI
	me.move_intent = Vector2(0.0, 1.0)
	await party.until(func() -> bool: return opened.has("w1"), "the client opened the W1 map")
	me.move_intent = Vector2.ZERO
	assert_true(host_opened.is_empty(), "the host's screen does not open a map")
	var entries := party.directors[1].map_entries("w1")
	assert_eq(entries.size(), 6, "the client's map lists W1")
	party.directors[1].choose_stage(StageCatalog.RELAY_ID)
	await party.until(func() -> bool: return party.host().hub_vote.is_open(), "the host counts it")
	assert_eq(party.host().hub_vote.stage_id, StageCatalog.RELAY_ID)
	await party.until(
		func() -> bool:
			return String(party.directors[1].hub_pick.get("stage", "")) == StageCatalog.RELAY_ID,
		"the client sees the chosen stage"
	)
	assert_eq(int(party.directors[1].hub_pick["yes"]), 1)
	assert_eq(int(party.directors[1].hub_pick["need"]), 2)
	assert_eq(String(party.host().hub_pick.get("stage", "")), StageCatalog.RELAY_ID, "host too")
	await wait_physics_frames(10)
	assert_eq(party.host().stage_id, StageCatalog.HUB_ID, "one vote of two is not enough")
	party.host().choose_stage(StageCatalog.RELAY_ID)
	await party.until(
		func() -> bool:
			return (
				party.directors[1].stage_id == StageCatalog.RELAY_ID
				and party.host().stage_id == StageCatalog.RELAY_ID
			),
		"both entered 1-2"
	)
	assert_true(party.directors[1].hub_pick.is_empty(), "the vote is gone on the client")


## 参加者が閉じたステージを選んでも、投票は開かず、参加者の画面に閉じている理由が出る。
func test_a_client_choosing_a_locked_stage_is_refused() -> void:
	party.host().all_stages_open = false
	party.host().all_regions_open = false
	await party.open(StageCatalog.HUB_ID, 40700)
	await party.join_all()
	var messages: Array[String] = []
	party.world(1).message_posted.connect(func(text: String) -> void: messages.append(text))
	party.directors[1].choose_stage(StageCatalog.BELL_ID)
	await party.until(
		func() -> bool: return messages.any(func(m: String) -> bool: return m.contains("クリアすると")),
		"the client is told why"
	)
	assert_false(party.host().hub_vote.is_open(), "no vote for a locked stage")
	assert_eq(party.host().stage_id, StageCatalog.HUB_ID)


func test_the_client_sees_the_same_objectives_and_live_progress() -> void:
	await party.open(StageCatalog.HUB_ID, 39000)
	await party.join_all()
	await party.enter(ROLLING)
	assert_eq(_lines(1), _lines(0), "same list on both screens")
	assert_eq(_lines(1)[2], "[ ] 全員でゴールへ 0/2", "two players are needed at the goal")
	party.world(0).bells_by_key["isle_bell"].ring()
	await party.until(
		func() -> bool: return _lines(1)[1] == "[x] 鐘を鳴らす", "the client sees the bell ring"
	)
	var goal := party.host().world.def.clear_condition.goal_area()
	await party.place(0, Vector3(goal.get_center().x, goal.position.y + 0.2, goal.get_center().z))
	await party.until(
		func() -> bool: return _lines(1)[2] == "[ ] 全員でゴールへ 1/2", "the client sees 1/2"
	)
	assert_eq(party.host().last_clear_text, "", "the kit is not home yet")


## ホストが「このステージから出る」を選ぶと、投票なしで全員が洞くつの前へ戻る。
func test_the_host_leaving_takes_everyone_to_the_cave() -> void:
	await party.open(StageCatalog.HUB_ID, 39500)
	await party.join_all()
	await party.enter(ROLLING)
	party.host().request_leave_stage()
	await party.until(func() -> bool: return _in_hub_at_cave(ROLLING), "both at the cave")
	_assert_spread_and_facing(ROLLING)


## 参加者が選ぶと投票が開くだけ（ステージに残る）。ホストもえらぶと全員で出る。
func test_a_client_leaving_opens_a_vote() -> void:
	await party.open(StageCatalog.HUB_ID, 40300)
	await party.join_all()
	await party.enter(ROLLING)
	var messages: Array[String] = []
	party.world(1).message_posted.connect(func(text: String) -> void: messages.append(text))
	party.directors[1].request_leave_stage()
	await party.until(
		func() -> bool: return party.host().leave_vote.is_open(), "the host counts the vote"
	)
	assert_eq(party.host().leave_vote.counts(PackedInt32Array([1, 2])), Vector2i(1, 2))
	assert_eq(party.host().leave_vote.action, StageLeaveVote.Action.LEAVE)
	await party.until(
		func() -> bool:
			return messages.any(func(m: String) -> bool: return m.begins_with("このステージから出る投票 1 / 2")),
		"the client is told about the vote"
	)
	await wait_physics_frames(10)
	assert_eq(party.host().stage_id, ROLLING, "one vote of two is not enough")
	party.host().request_leave_stage()
	await party.until(func() -> bool: return _in_hub_at_cave(ROLLING), "both at the cave")


## 参加者の「このステージを最初から」も投票。ホストがえらぶと全員で、新しい回として作り直す。
func test_a_client_restart_is_a_vote_and_the_host_restarts_for_everyone() -> void:
	await party.open(StageCatalog.HUB_ID, 40400)
	await party.join_all()
	await party.enter(ROLLING)
	var first_run := party.host().stage_run_id
	party.world(0).bells_by_key["isle_bell"].ring()
	await party.until(func() -> bool: return _lines(1)[1] == "[x] 鐘を鳴らす", "rang")
	party.world(1).restart_island()
	await party.until(
		func() -> bool: return party.host().leave_vote.is_open(), "the host counts the vote"
	)
	assert_eq(party.host().leave_vote.action, StageLeaveVote.Action.RESTART)
	assert_eq(party.host().stage_run_id, first_run, "not yet")
	party.world(0).restart_island()
	await party.until(
		func() -> bool:
			return (
				party.directors[1].stage_run_id != first_run
				and party.directors[1].stage_id == ROLLING
				and _lines(1)[1] == "[ ] 鐘を鳴らす"
			),
		"both restarted the stage"
	)
	assert_false(party.host().leave_vote.is_open())


func test_after_a_clear_everyone_returns_to_the_cave() -> void:
	await party.open(StageCatalog.HUB_ID, 40000)
	await party.join_all()
	await party.enter(StageCatalog.INTRO_ID)
	var goal := party.host().world.def.clear_condition.goal_area()
	var center := Vector3(goal.get_center().x, goal.position.y + 0.2, goal.get_center().z)
	await party.place(1, center + Vector3(0.5, 0.0, 0.0))
	await party.place(0, center - Vector3(0.5, 0.0, 0.0))
	await party.until(func() -> bool: return party.host().last_clear_text != "", "cleared")
	await party.until(
		func() -> bool: return _in_hub_at_cave(StageCatalog.INTRO_ID),
		"both outside the W1 cave",
		int(PartyDirector.RETURN_DELAY * 60.0) + 300
	)
	_assert_spread_and_facing(StageCatalog.INTRO_ID)
