extends TestCase
## 洞くつに歩いて入ると地図が開き、地図で選んだステージに入る。閉じたステージは入らない。広場へ戻ると、
## 入ったステージのワールドの洞くつの口の外に、口に背を向けて立つ（クリア・メニューの「このステージから出る」・
## 次の起動）。戻ってすぐは地図が開かない。ステージの目的の一覧は鐘・どうぶつ・ゴールで埋まる
## （docs/adr/0020・0027）。2 人の協力は test_cave_entry_net.gd、地図の画面は test_world_map.gd。

const PROFILE := "zz_test_cave_entry"
const ROLLING := "w2_rolling_shots"
const PEAK := "w6_warp_stones"

var director: PartyDirector
var opened: PackedStringArray = PackedStringArray()


func before_each() -> void:
	ProgressStore.new().delete(PROFILE)
	director = _make_director()
	director.enter_stage(StageCatalog.HUB_ID)
	await wait_physics_frames(5)


func after_each() -> void:
	if is_instance_valid(director):
		director.queue_free()
	await tree.process_frame
	ProgressStore.new().delete(PROFILE)


func _make_director() -> PartyDirector:
	var made := PartyDirector.new()
	made.profile = PROFILE
	tree.root.add_child(made)
	made.world_changed.connect(_watch)
	return made


func _watch(world: StageWorld) -> void:
	world.cave_entered.connect(func(id: String) -> void: opened.append(id))


## そのステージをクリアしたことにする（ホストが配る報酬イベントと同じ形で、自分の進行に入れる）。
func _clear(stage_id: String) -> void:
	var rewards := StageRunRewards.new(stage_id, stage_id + "#cave-test")
	var statuses: Dictionary[String, int] = {"1": StageRunRewards.Status.ACTIVE}
	rewards.settle(statuses, RunMetrics.new(), 1_790_000_000)
	director.progress.apply_reward_event(rewards.event_for("1"), director.table)


func _player() -> PlayerAvatar:
	return director.world.player


func _cave(world_id: String) -> OverworldLayout.CaveSpec:
	return director.world.def.overworld.cave(world_id)


func _put(at: Vector3) -> void:
	_player().global_position = at
	_player().velocity = Vector3.ZERO
	await wait_physics_frames(4)


## 洞くつの口の外から、奥（地図が開く箱）まで歩く（ゲームと同じ入り方。ボタンは押さない）。
func _walk_into(world_id: String) -> void:
	var cave := _cave(world_id)
	var ahead := Basis(Vector3.UP, cave.facing) * Vector3.FORWARD
	await _put(cave.position + ahead * 2.0 + Vector3(0.0, 0.1, 0.0))
	await wait_physics_frames(int(CaveReturn.GRACE * 60.0) + 2)
	_player().move_intent = Vector2(0.0, 1.0)
	_player().view_yaw = cave.facing + PI
	for i in 120:
		await tree.physics_frame
		if opened.has(world_id):
			break
	_player().move_intent = Vector2.ZERO


## 地図で選ぶ（ゲームでは WorldMap.chosen が PartyDirector.choose_stage を呼ぶ）。
func _enter_from_map(stage_id: String) -> void:
	var world_id := CampaignPlan.slot(stage_id).world_id
	await _walk_into(world_id)
	assert_true(opened.has(world_id), "walking in opened the %s map" % world_id)
	director.choose_stage(stage_id)
	await wait_physics_frames(5)


## 戻った直後: 自分（プレイヤー 1）は洞くつの口の外の 1 番目の立ち位置で、口に背を向けている。
func _assert_outside(world_id: String) -> void:
	assert_false(director.in_stage(), "back in the overworld")
	var cave := _cave(world_id)
	var at := _player().global_position
	var spot := cave.returns[0]
	assert_lt(Vector2(at.x - spot.x, at.z - spot.z).length(), 0.3, "outside the %s cave" % world_id)
	assert_eq(director.world.def.overworld.cave_at(at), "", "not inside any cave")
	assert_almost(director.world.camera_rig.yaw, cave.return_view_yaw, 0.01, "looks out")
	assert_almost(_player().facing(), cave.return_view_yaw, 0.01, "the body faces out too")


func test_walking_into_a_cave_opens_its_map_and_choosing_enters_the_stage() -> void:
	assert_eq(director.world.def.overworld.cave_at(_player().global_position), "", "spawn is out")
	await _enter_from_map(StageCatalog.INTRO_ID)
	assert_true(director.in_stage())
	assert_eq(director.stage_id, StageCatalog.INTRO_ID)
	assert_true(director.world.ledger.player_can(RuleAction.Kind.JUMP), "intro starts with jump")


## 製品版の開き方: 閉じたステージは地図で選んでも入らず、閉じている理由を知らせる。最初のステージは入れる。
func test_locked_stages_refuse() -> void:
	director.all_stages_open = false
	director.all_regions_open = false
	var said: PackedStringArray = []
	director.world.message_posted.connect(func(text: String) -> void: said.append(text))
	var entries := director.map_entries("w1")
	assert_true(entries[0].open, "1-1 is open")
	assert_false(entries[1].open, "1-2 is locked")
	assert_ne(entries[1].lock_reason, "", "the map can say why")
	assert_true(entries[0].next, "1-1 is the next stage")
	director.choose_stage(StageCatalog.RELAY_ID)
	await wait_physics_frames(5)
	assert_eq(director.stage_id, StageCatalog.HUB_ID, "the second stage is locked")
	assert_true(said.has(entries[1].lock_reason), "told why")
	director.choose_stage(StageCatalog.BELL_ID)
	await wait_physics_frames(5)
	assert_eq(director.stage_id, StageCatalog.HUB_ID, "a closed world refuses too")
	director.choose_stage(StageCatalog.INTRO_ID)
	await wait_physics_frames(5)
	assert_eq(director.stage_id, StageCatalog.INTRO_ID, "the first stage is always open")


func test_clearing_a_stage_returns_to_its_cave() -> void:
	await _enter_from_map(StageCatalog.INTRO_ID)
	var goal := director.world.def.clear_condition.goal_area()
	await _put(Vector3(goal.get_center().x, goal.position.y + 0.2, goal.get_center().z))
	await wait_physics_frames(5)
	assert_ne(director.last_clear_text, "", "cleared")
	assert_true(director.in_stage(), "the celebration stays on the stage first")
	await wait_physics_frames(int(PartyDirector.RETURN_DELAY * 60.0) + 10)
	_assert_outside("w1")


## W1 を全部クリアして戻ると、ゲームのカメラの画面に次の洞くつ（W2。光の柱）が写る（2026-11-23 本人の判断
## 「次のポータルに向ける」を洞くつに読み替えた）。カメラは口と山の外のまま。
func test_after_the_last_w1_stage_the_camera_shows_the_next_cave() -> void:
	director.all_regions_open = false
	for s in CampaignPlan.built_slots(CampaignPlan.world("w1")):
		_clear(s.stage_id)
	director.enter_stage(CampaignPlan.built_slots(CampaignPlan.world("w1"))[-1].stage_id)
	await wait_physics_frames(3)
	director.request_leave_stage()
	await wait_physics_frames(10)
	_assert_outside("w1")
	var next := director.world.def.overworld.recommended()
	assert_eq(next.world_id, "w2", "W2 is next")
	var cam := director.world.camera_rig.camera()
	var size := cam.get_viewport().get_visible_rect().size
	for h: float in [0.5, 2.0, 4.0]:
		var point := next.position + Vector3(0.0, h, 0.0)
		assert_false(cam.is_position_behind(point), "in front of the camera")
		var on_screen := cam.unproject_position(point)
		assert_true(Rect2(Vector2.ZERO, size).has_point(on_screen), "on screen: %s" % on_screen)
	assert_true(
		CaveSpots.camera_clear_of_mouths(cam.global_position, director.world.def.overworld),
		"the camera stays out of the cave mouths"
	)


func test_leaving_from_the_menu_returns_to_its_cave() -> void:
	director.enter_stage(ROLLING)
	await wait_physics_frames(3)
	director.request_leave_stage()
	await wait_physics_frames(5)
	_assert_outside("w2")


## 高い地方（霧の峰、高さ 4）の洞くつでも、口の外の地面に立つ（落ちない）。
func test_a_cave_on_a_raised_region_keeps_its_height() -> void:
	director.enter_stage(PEAK)
	await wait_physics_frames(5)
	director.request_leave_stage()
	await wait_physics_frames(60)
	_assert_outside("w6")
	assert_almost(_player().global_position.y, 4.0, 0.2, "standing on the plateau")
	assert_true(_player().is_on_floor())


## 戻ってすぐ（CaveReturn.GRACE の間）は、口の奥へ入っても地図は開かない。そのあとは開く。地図を閉じると
## 口の外へ一歩出て、出るまで開き直さない。
func test_no_instant_map_right_after_returning_and_cancel_steps_out() -> void:
	director.enter_stage(ROLLING)
	await wait_physics_frames(3)
	director.request_leave_stage()
	await wait_physics_frames(3)
	var cave := _cave("w2")
	await _put(cave.trigger.get_center() + Vector3(0.0, -cave.trigger.size.y * 0.5 + 0.1, 0.0))
	assert_false(opened.has("w2"), "the grace keeps the map shut")
	await wait_physics_frames(int(CaveReturn.GRACE * 60.0) + 5)
	assert_false(opened.has("w2"), "standing still inside does not open it either")
	director.world.step_out_of_cave("w2")
	await wait_physics_frames(3)
	assert_eq(director.world.def.overworld.cave_at(_player().global_position), "", "stepped out")
	var ahead := Basis(Vector3.UP, cave.facing) * Vector3.FORWARD
	assert_almost(_player().facing(), cave.facing, 0.01, "facing out of the cave")
	assert_gt((_player().global_position - cave.position).dot(ahead), 1.0, "out of the mouth")
	await _walk_into("w2")
	assert_true(opened.has("w2"), "walking in again opens it")


## 広場の中で作り直す（ステージから来ていない）ときは、これまでどおり出現地点（町の広場）。
func test_reentering_the_hub_from_the_hub_uses_the_spawn() -> void:
	director.enter_stage(ROLLING)
	await wait_physics_frames(3)
	director.request_leave_stage()
	await wait_physics_frames(3)
	director.enter_stage(StageCatalog.HUB_ID)
	await wait_physics_frames(3)
	var spawn := director.world.spawn_for(RuleLedger.PLAYER_ID)
	assert_lt(_player().global_position.distance_to(spawn), 0.5, "the usual spawn point")
	assert_eq(OverworldLayout.region_of(spawn), "w1", "the spawn is in the town")


## 最後に入ったワールドを保存し、次の起動もその洞くつの前から始める。
func test_the_next_session_starts_at_the_last_world() -> void:
	director.enter_stage(StageCatalog.BELL_ID)
	await wait_physics_frames(3)
	assert_eq(ProgressStore.new().load_progress(PROFILE).progress.last_world(), "w2")
	director.queue_free()
	await tree.process_frame
	director = _make_director()
	director.enter_stage(StageCatalog.HUB_ID)
	await wait_physics_frames(5)
	_assert_outside("w2")


func test_objectives_fill_as_the_bell_rings_the_animal_arrives_and_the_player_reaches_the_goal(
) -> void:
	# どうぶつ・重し・鐘・旗の 4 つがそろう、立体迷路より前の「転がる玉」の配置で確かめる
	StageCatalog.test_stages["four_objectives"] = OpenIslandsW2.rolling_shots
	StageCatalog.layouts["four_objectives"] = BellLayouts.rolling
	director.enter_stage("four_objectives")
	await wait_physics_frames(5)
	StageCatalog.test_stages.erase("four_objectives")
	StageCatalog.layouts.erase("four_objectives")
	var w := director.world
	assert_eq(
		StageObjectives.describe_all(director.objectives),
		PackedStringArray(["[ ] どうぶつを巣へ", "[ ] 鐘の島への橋を支える", "[ ] 鐘を鳴らす", "[ ] ゴールへ"])
	)
	w.bells_by_key["isle_bell"].ring()
	await wait_physics_frames(3)
	assert_eq(director.objectives[2].describe(), "[x] 鐘を鳴らす", "the bell rang")
	var kit: Creature = w.creatures[int(w.entity_ids["kit"])]
	kit.global_position = OpenIslandsW2.ROLLING_NEST.get_center()
	await wait_physics_frames(3)
	assert_eq(director.objectives[0].describe(), "[ ] どうぶつを巣へ", "the kit is still in the air")
	await wait_physics_frames(35)
	assert_true(kit.is_on_floor(), "the kit has landed")
	assert_eq(director.objectives[0].describe(), "[x] どうぶつを巣へ", "the kit is home")
	assert_eq(director.last_clear_text, "", "not cleared before the goal")
	var goal := w.def.clear_condition.goal_area()
	await _put(Vector3(goal.get_center().x, goal.position.y + 0.2, goal.get_center().z))
	await wait_physics_frames(3)
	assert_eq(director.objectives[3].describe(), "[x] ゴールへ", "at the goal")
	assert_eq(director.objectives[1].describe(), "[ ] 鐘の島への橋を支える")
	assert_eq(director.last_clear_text, "", "a bell and an animal do not replace the bridge")
	# 表示だけを分離するテスト。ソロの道は test_maze_<stage_id> で実際に歩く。
	var stone: RuleBlock = w.blocks[int(w.entity_ids["rolling_rock"])]
	stone.teleport(Vector3(7.5, 0.05, -0.5), 0.0)
	await wait_physics_frames(15)
	assert_eq(director.objectives[1].describe(), "[x] 鐘の島への橋を支える")
	assert_ne(director.last_clear_text, "", "and that clears the stage")
