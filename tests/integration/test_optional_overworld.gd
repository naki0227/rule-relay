extends "res://tests/integration/optional_playthrough.gd"
## 寄り道のワールドの入口（広場の秘密の場所）を能力で見つけると、進行に保存されて、その庭・小島の洞くつの地図の
## ステージが開く（docs/campaign-plan.md「寄り道のワールドの開き方」・docs/adr/0027）。製品版の開き方（--campaign）で
## 確かめる。歩く・鐘を鳴らす・洞くつに歩いて入るは、プレイヤーと同じ操作だけ（地図で選ぶのは choose_stage）。


func _clear(stage_id: String) -> void:
	var rewards := StageRunRewards.new(stage_id, stage_id + "#optional-overworld-test")
	var statuses: Dictionary[String, int] = {"1": StageRunRewards.Status.ACTIVE}
	rewards.settle(statuses, RunMetrics.new(), 1_790_000_000)
	var result := director.progress.apply_reward_event(rewards.event_for("1"), director.table)
	assert_eq(result.outcome, PlayerProgress.Outcome.APPLIED, "cleared %s" % stage_id)


func _campaign() -> void:
	director.all_stages_open = false
	director.all_regions_open = false


func _mouth(world_id: String) -> CaveMouth:
	return w.get_node("OverworldDressing/Cave_%s" % world_id) as CaveMouth


func _open(stage_id: String) -> bool:
	var slot := CampaignPlan.slot(stage_id)
	for e in director.map_entries(slot.world_id):
		if e.stage_id == stage_id:
			return e.open
	return false


## 鐘の扉を鐘で開けて庭に入ると、寄り道 O1 の入口を見つけたことが保存され、庭の洞くつが開いて明かりがともる。
## 洞くつの奥へ歩いて入ると地図が開き、1 つ目のステージに入れる。
func test_the_bell_yard_secret_opens_the_workshop_and_is_saved() -> void:
	_campaign()
	_clear(CampaignPlan.required_stage(CampaignPlan.world("o1")))
	await _enter(StageCatalog.HUB_ID)
	assert_false(w.def.overworld.cave("o1").open, "sealed before the secret is found")
	assert_false(_mouth("o1").has_glow(), "a dark mouth")
	assert_false(_open("o1_1"))
	await _walk_to(Overworld.BELL_AT + Vector3(-1.2, 0.0, 0.8), 0.4)
	w.interact(w.bells_by_key["ow_bell"])
	await wait_physics_frames(240)
	await _walk_to(Vector3(16.5, 0.0, -12.5), 0.3)
	assert_true(await _walk_to(Vector3(21.5, 0.0, -12.5), 0.5, 600), "walked into the yard")
	assert_true(director.progress.found_secrets().has("o1"), "the secret entrance is recorded")
	var saved := ProgressStore.new().load_progress(PROFILE).progress
	assert_true(saved.found_secrets().has("o1"), "and saved to the profile")
	assert_true(_mouth("o1").has_glow(), "the workshop cave lit up right away")
	assert_true(_open("o1_1"), "the first workshop stage opened")
	assert_false(_open("o1_2"), "the second waits for the first clear")
	var opened: PackedStringArray = []
	w.cave_entered.connect(func(id: String) -> void: opened.append(id))
	var cave := w.def.overworld.cave("o1")
	var ahead := Basis(Vector3.UP, cave.facing) * Vector3.FORWARD
	await _walk_to(cave.position + ahead * 2.5, 0.4)
	await _walk_to(cave.trigger.get_center() - Vector3(0.0, 1.2, 0.0), 0.4, 300)
	assert_eq(opened, PackedStringArray(["o1"]), "walking in opened the workshop map")
	director.choose_stage("o1_1")
	await wait_physics_frames(5)
	assert_eq(director.stage_id, "o1_1", "entered the first optional stage")


## 入口を見つけても、opened_by のステージをクリアするまでは開かない（見つけた記録は残る）。
func test_the_secret_alone_does_not_open_before_the_required_clear() -> void:
	_campaign()
	await _enter(StageCatalog.HUB_ID)
	await _walk_to(Overworld.BELL_AT + Vector3(-1.2, 0.0, 0.8), 0.4)
	w.interact(w.bells_by_key["ow_bell"])
	await wait_physics_frames(240)
	await _walk_to(Vector3(16.5, 0.0, -12.5), 0.3)
	await _walk_to(Vector3(21.5, 0.0, -12.5), 0.5, 600)
	assert_true(director.progress.found_secrets().has("o1"), "found")
	assert_false(_open("o1_1"), "still sealed until the required clear")
	director.choose_stage("o1_1")
	await wait_physics_frames(5)
	assert_eq(director.stage_id, StageCatalog.HUB_ID, "the map refuses a sealed stage")
	_clear(CampaignPlan.required_stage(CampaignPlan.world("o1")))
	await _enter(StageCatalog.HUB_ID)
	assert_true(_open("o1_1"), "opens after the clear (the find was kept)")
	assert_true(w.def.overworld.cave("o1").open)


## 試遊の版（全部開ける）は、入口を見つけなくても寄り道のステージが開いている。
func test_the_trial_build_opens_every_optional_stage() -> void:
	await _enter(StageCatalog.HUB_ID)
	for id in OptionalWorldPlan.IDS:
		assert_true(_mouth(id).has_glow(), "%s cave is lit" % id)
		for s in CampaignPlan.world(id).slots:
			assert_true(_open(s.stage_id), "%s is open in the trial build" % s.stage_id)
