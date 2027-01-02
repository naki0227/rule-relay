extends "res://tests/integration/maze_play.gd"
## 立体迷路に作り替えた全ステージに共通の決まり（docs/stage-redesign/maze-guide.md）。
## 解けることは、それぞれの test_maze_<stage_id>.gd が操作だけで確かめる。

const MIN_SPAN := 45
const MIN_HEIGHT := 14
const MIN_STACKED := 150
const MAX_NODES := 1000
const MAX_SURFACES := 400


func _maze_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for slot in CampaignPlan.slots():
		if StageMazes.has_maze(slot.stage_id, true):
			ids.append(slot.stage_id)
	return ids


## 協力の配置も立体迷路にした面（const COOP）。
func _coop_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for id in _maze_ids():
		if StageMazes.has_maze(id, false):
			ids.append(id)
	return ids


func _stage(id: String) -> StageDef:
	return StageCatalog.by_id(id, StageCatalog.layout_for(id, PackedInt32Array([1])))


func test_every_maze_is_wide_layered_and_needs_its_mechanisms() -> void:
	for id in _maze_ids():
		var stage := _stage(id)
		assert_true(stage.problems().is_empty(), "%s %s" % [id, stage.problems()])
		assert_ne(StageMazes.guide(id), "", id + " has a guide line")
		var found := MazeAudit.measure(stage)
		print("    ", id, " ", found)
		var size := found["size"] as Vector3i
		assert_true(maxi(size.x, size.z) >= MIN_SPAN, "%s is wide enough %s" % [id, size])
		assert_true(size.y >= MIN_HEIGHT, "%s is tall enough %s" % [id, size])
		assert_true(int(found["stacked_columns"]) >= MIN_STACKED, "%s paths overlap" % id)
		assert_false(bool(found["goal_without_mechanisms"]), id + " cannot be walked to the flag")


func test_every_maze_stays_in_the_budget() -> void:
	for id in _maze_ids():
		director.enter_stage(id)
		await wait_physics_frames(3)
		var counts := PerfCounts.of(director.world)
		assert_lt(counts["nodes"], MAX_NODES, "%s %s" % [id, counts])
		assert_lt(counts["surfaces"], MAX_SURFACES, "%s %s" % [id, counts])


## 協力の配置も同じ大きさと予算。解けることと関所は test_maze_<stage_id>_coop.gd が、操作だけで確かめる
## （MazeAudit は跳べる人の歩きで調べるので、跳ぶ力を分け合う協力の関所には使えない）。
func test_every_coop_maze_is_as_big_and_stays_in_the_budget() -> void:
	for id in _coop_ids():
		for count in range(2, StageDef.MAX_PLAYERS + 1):
			var seats := PackedInt32Array(range(1, count + 1))
			var stage := StageCatalog.by_id(id, StageCatalog.layout_for(id, seats))
			var label := "%s x%d" % [id, count]
			assert_true(stage.problems().is_empty(), "%s %s" % [label, stage.problems()])
			var found := MazeAudit.measure(stage)
			var size := found["size"] as Vector3i
			assert_true(maxi(size.x, size.z) >= MIN_SPAN, "%s is wide enough %s" % [label, size])
			assert_true(size.y >= MIN_HEIGHT, "%s is tall enough %s" % [label, size])
			assert_true(int(found["stacked_columns"]) >= MIN_STACKED, "%s paths overlap" % label)
			StageCatalog.test_stages["zz_coop_maze"] = func() -> StageDef: return stage
			director.enter_stage("zz_coop_maze")
			await wait_physics_frames(3)
			var counts := PerfCounts.of(director.world)
			StageCatalog.test_stages.erase("zz_coop_maze")
			print("    ", label, " ", size, " ", counts["nodes"], " ", counts["surfaces"])
			assert_lt(counts["nodes"], MAX_NODES, "%s %s" % [label, counts])
			assert_lt(counts["surfaces"], MAX_SURFACES, "%s %s" % [label, counts])


## 天井の下の動物は、天井の上ではなく、自分のいる段の床を見る。
func test_a_creature_in_a_cave_sees_its_own_floor() -> void:
	director.enter_stage(StageCatalog.QUARRY_ID)
	w = director.world
	await wait_physics_frames(3)
	var here := Vector2i(0, -25)
	assert_eq(w.survey_heights(here, 1, 0.0).get(here), 0.0, "the cave floor, not the mountain top")
	assert_eq(w.survey_heights(here, 0, 11.0).get(here), 11.0, "the tower path above it")


## 沈みきった柱も床として残るので、水の上では動物の飛び石になる。
func test_a_creature_sees_a_sunken_pillar_over_water_as_a_step() -> void:
	director.enter_stage(StageCatalog.NEST_ID)
	w = director.world
	await wait_physics_frames(3)
	var on_the_pillar := Vector2i(0, 5)
	assert_eq(w.survey_heights(on_the_pillar, 0, 8.0).get(on_the_pillar), 8.0, "raised: a bridge")
	for door in MechanismSet.of(w).doors:
		if door.spec.key == "spring_pillar":
			door.open_amount = 1.0
	assert_eq(w.survey_heights(on_the_pillar, 0, 0.0).get(on_the_pillar), 0.0, "sunken: a step")
