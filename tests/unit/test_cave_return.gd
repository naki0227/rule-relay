extends TestCase
## 広場へ戻ったときの立ち位置（CaveSpots・CaveReturn。docs/adr/0020・0027）と、メニューの「広場へもどる」・
## 洞くつの地図の投票の数え方（StageLeaveVote・StagePickVote）。


func _states() -> Array[OverworldState]:
	var states: Array[OverworldState] = [
		OverworldState.first_visit(),
		OverworldState.everything(false),
		OverworldState.everything(true),
	]
	for cleared in _progress():
		states.append(OverworldState.of(cleared, false, false, false))
	return states


## 本編のステージの順（W1 から）。
func _main_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for w in CampaignPlan.main_worlds():
		for slot in CampaignPlan.built_slots(w):
			ids.append(slot.stage_id)
	return ids


## 本編を順にクリアした進み具合（W1 の途中・W1 を終えた・W2 の途中・…）。
func _progress() -> Array[PackedStringArray]:
	var ids := _main_ids()
	var result: Array[PackedStringArray] = []
	for k: int in [1, 3, 6, 9, 12, 20, 30]:
		result.append(ids.slice(0, k))
	return result


## カメラ（camera_point）から point が画面に入っているか（CaveSpots.VISIBLE_ANGLE の中）。
func _on_screen(spot: Vector3, yaw: float, point: Vector3) -> bool:
	var cam := CaveSpots.camera_point(spot, yaw)
	var look := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	var to := Vector2(point.x - cam.x, point.z - cam.z)
	return absf(Vector2(look.x, look.z).angle_to(to)) <= CaveSpots.VISIBLE_ANGLE + 0.001


## どの洞くつにも 4 人分の立ち位置があり、どれも口と同じ高さで、口の外（口に背を向ける側）にあり、
## どのくぼみ（地図が開く箱を含む）の外。
func test_every_cave_has_four_spots_outside_its_mouth() -> void:
	for state in _states():
		var def := Overworld.build(state)
		for c in def.overworld.caves:
			assert_eq(c.returns.size(), StageDef.MAX_PLAYERS, "%s has return spots" % c.world_id)
			var ahead := Basis(Vector3.UP, c.facing) * Vector3.FORWARD
			for spot in c.returns:
				assert_almost(spot.y, c.position.y, 0.01, "%s: same height" % c.world_id)
				assert_gt((spot - c.position).dot(ahead), 2.0, "%s: outside the mouth" % c.world_id)
				for other in def.overworld.caves:
					var inside := other.alcove.grow(0.35).has_point(spot + Vector3(0.0, 0.1, 0.0))
					assert_false(inside, "%s: spot %s in %s" % [c.world_id, spot, other.world_id])
					assert_eq(def.overworld.cave_at(spot), "", "no map opens on arrival")
			for i in range(1, c.returns.size()):
				assert_gt(c.returns[i].distance_to(c.returns[i - 1]), 0.6, "spread out")


## 戻った直後のカメラ（人の 5.5 m 後ろ）が、どの口にも入り込まず、山（高い地形）の中にも無く、カメラから人への
## 視線も口を横切らない（ADR 0020・0021 のカメラの決まりを洞くつの口に）。
func test_the_camera_after_a_return_stays_out_of_the_mountain_and_the_mouth() -> void:
	for state in _states():
		var def := Overworld.build(state)
		var tops := _tops(def)
		for c in def.overworld.caves:
			var center := Vector2(c.position.x, c.position.z)
			for spot in c.returns:
				var cam := CaveSpots.camera_point(spot, c.return_view_yaw)
				assert_true(
					CaveSpots.camera_clear_of_mouths(cam, def.overworld),
					"%s: camera clear of the mouths" % c.world_id
				)
				var below := int(tops.get(Vector2i(floori(cam.x), floori(cam.z)), -100))
				assert_lt(float(below), spot.y + 2.5, "%s: camera not inside the hill" % c.world_id)
				var sight := Geometry2D.get_closest_point_to_segment(
					center, Vector2(cam.x, cam.z), Vector2(spot.x, spot.z)
				)
				assert_gt(sight.distance_to(center), CaveSpots.SIGHT_CLEAR - 0.01, c.world_id)


## 地形の列の上面（地図の箱から。浮いた天井は見ない）。
static func _tops(def: StageDef) -> Dictionary:
	var tops := {}
	for box: Array in def.terrain_boxes:
		var lo := box[0] as Vector3i
		var hi := box[1] as Vector3i
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var key := Vector2i(x, z)
				if lo.y <= int(tops.get(key, -100)) or not tops.has(key) or lo.y <= 0:
					tops[key] = maxi(int(tops.get(key, -100)), hi.y + 1)
	return tops


## ステージをクリアして広場へ戻ると、次に遊ぶステージの洞くつ（光の柱）が 4 人どのカメラの画面にも入る向きで
## 立つ（2026-11-23 本人の判断「次のポータルに向ける」を洞くつに読み替えた）。戻った洞くつが次の洞くつなら、
## 外を向いたまま（口が横に見える）。
func test_returning_faces_the_next_cave() -> void:
	var ids := _main_ids()
	for cleared in _progress():
		var state := OverworldState.of(cleared, false, false, false)
		var def := Overworld.build(state)
		var next := def.overworld.recommended()
		var expected := CampaignPlan.slot(ids[cleared.size()]).world_id
		assert_true(next != null and next.world_id == expected, "next cave is %s" % expected)
		assert_true(next.next, "the cave with the orange column")
		var back := CaveReturn.new()
		back.world = CampaignPlan.slot(cleared[cleared.size() - 1]).world_id
		back.choose(def, true, false)
		if back.world == next.world_id:
			continue
		var shown := 0
		for spot in back.spots:
			shown += 1 if _on_screen(spot, back.yaw, next.position) else 0
		assert_eq(shown, StageDef.MAX_PLAYERS, "%s -> %s" % [back.world, expected])


## 次に遊ぶステージは、本編の順で開いていてまだクリアしていない最初のステージ（光の柱はその洞くつに 1 つだけ）。
func test_only_the_next_cave_carries_the_beam() -> void:
	var def := Overworld.build(OverworldState.first_visit())
	var beams := def.overworld.caves.filter(
		func(c: OverworldLayout.CaveSpec) -> bool: return c.next
	)
	assert_eq(beams.size(), 1, "one beam")
	assert_eq((beams[0] as OverworldLayout.CaveSpec).world_id, "w1", "the first visit points at W1")
	var w1 := PackedStringArray()
	for s in CampaignPlan.built_slots(CampaignPlan.world("w1")):
		w1.append(s.stage_id)
	var after := Overworld.build(OverworldState.of(w1, false, false, false))
	assert_eq(after.overworld.recommended().world_id, "w2", "after W1 the beam moves to W2")
	var everything := Overworld.build(OverworldState.everything(true))
	assert_eq(everything.overworld.recommended(), null, "nothing left: no beam")


## 広場が育っても（クリアで建物・住む生き物が増えても）、立ち位置は洞くつの前のまま。
func test_spots_stay_put_when_the_overworld_grows() -> void:
	var before := Overworld.build(OverworldState.everything(false))
	var after := Overworld.build(OverworldState.everything(true))
	assert_gt(after.overworld.buildings().size(), 0.0, "buildings went up")
	for c in before.overworld.caves:
		assert_eq(after.overworld.cave(c.world_id).returns, c.returns, c.world_id)


func test_choose_puts_the_party_outside_the_cave_of_the_stage_it_left() -> void:
	var def := Overworld.build(OverworldState.everything(false))
	var cave := def.overworld.cave("w2")
	var back := CaveReturn.new()
	assert_true(back.remember(StageCatalog.BELL_ID, PlayerProgress.new()), "remembers the world")
	assert_eq(back.world, "w2", "the bell valley is in W2")
	back.choose(def, true, false)
	assert_eq(back.spots, cave.returns)
	assert_almost(back.yaw, cave.return_view_yaw, 0.001, "faces out of the cave")
	assert_eq(back.spot_for(3, Vector3.ZERO), cave.returns[2], "same order as the spawn points")
	# 広場の中で作り直した（ステージから来ていない）ときは出現地点
	back.choose(def, false, false)
	assert_true(back.spots.is_empty())
	assert_eq(back.spot_for(1, Vector3(9, 9, 9)), Vector3(9, 9, 9))


func test_first_visit_uses_the_saved_world_only_when_it_is_open() -> void:
	var locked := Overworld.build(OverworldState.first_visit())
	var back := CaveReturn.new()
	back.world = "w2"
	back.choose(locked, false, true)
	assert_true(back.spots.is_empty(), "a closed region is not a start point")
	back.world = "w1"
	back.choose(locked, false, true)
	assert_eq(back.spots, locked.overworld.cave("w1").returns)


## 最後に入ったワールドは進行に保存する。前の保存（最後に入ったステージ "last_portal"）は、そのステージの
## ワールドとして読む（保存の版は上げない）。
func test_the_last_world_is_saved_and_old_saves_still_load() -> void:
	var progress := PlayerProgress.new()
	assert_eq(progress.last_world(), "")
	assert_true(progress.set_last_world("w2"))
	assert_false(progress.set_last_world("w2"), "unchanged")
	var data := progress.to_dict()
	assert_false(data.has("last_portal"), "the old key is not written any more")
	assert_eq(PlayerProgress.from_dict(data).last_world(), "w2")
	var old := PlayerProgress.from_dict({"stages": {}})
	assert_eq(old.last_world(), "", "old saves without a last stage")
	var portal_save := PlayerProgress.from_dict({"stages": {}, "last_portal": StageCatalog.BELL_ID})
	assert_eq(portal_save.last_world(), "w2", "the last portal becomes the last world")
	var unknown := PlayerProgress.from_dict({"stages": {}, "last_portal": "no_such_stage"})
	assert_eq(unknown.last_world(), "", "an unknown stage starts at the spawn")


func test_leave_vote_needs_a_majority() -> void:
	var vote := StageLeaveVote.new()
	var solo := PackedInt32Array([1])
	assert_eq(vote.cast(1, solo, 30.0), StageLeaveVote.Result.PASSED, "solo leaves at once")
	var three := PackedInt32Array([1, 2, 3])
	assert_eq(vote.cast(4, three, 30.0), StageLeaveVote.Result.IGNORED, "not a voter")
	assert_eq(vote.cast(1, three, 30.0), StageLeaveVote.Result.OPENED)
	assert_eq(vote.counts(three), Vector2i(1, 2))
	assert_false(vote.tick(10.0))
	assert_eq(vote.cast(3, three, 30.0), StageLeaveVote.Result.PASSED, "2 of 3")
	assert_eq(vote.cast(2, three, 30.0), StageLeaveVote.Result.OPENED, "a new vote")
	assert_true(vote.tick(31.0), "times out")
	assert_eq(vote.counts(three), Vector2i.ZERO)


## 「最初から」の投票が開いているときに「出る」をえらぶと、新しい「出る」の投票に置き換わる（足し合わせない）。
func test_a_vote_for_the_other_action_starts_over() -> void:
	var vote := StageLeaveVote.new()
	var three := PackedInt32Array([1, 2, 3])
	var restart := StageLeaveVote.Action.RESTART
	var leave := StageLeaveVote.Action.LEAVE
	assert_eq(vote.cast(2, three, 30.0, restart), StageLeaveVote.Result.OPENED)
	assert_eq(vote.action, restart)
	assert_eq(vote.cast(3, three, 30.0, leave), StageLeaveVote.Result.OPENED, "replaced")
	assert_eq(vote.action, leave)
	assert_eq(vote.counts(three), Vector2i(1, 2), "the restart vote is not carried over")
	assert_eq(vote.cast(2, three, 30.0, leave), StageLeaveVote.Result.PASSED)


## 洞くつの地図の投票: 同じステージを選ぶと賛成、違うステージは新しい投票、過半数で決まる、時間切れで閉じる。
func test_the_stage_pick_vote_counts_the_same_stage() -> void:
	var vote := StagePickVote.new()
	var three := PackedInt32Array([1, 2, 3])
	var intro := StageCatalog.INTRO_ID
	var relay := StageCatalog.RELAY_ID
	assert_eq(vote.cast(4, three, 30.0, intro), StagePickVote.Result.IGNORED, "not a voter")
	assert_eq(vote.cast(2, three, 30.0, intro), StagePickVote.Result.OPENED)
	assert_eq(vote.stage_id, intro)
	assert_eq(vote.proposer, 2)
	assert_eq(vote.counts(three), Vector2i(1, 2))
	assert_eq(vote.cast(3, three, 30.0, relay), StagePickVote.Result.OPENED, "another stage")
	assert_eq(vote.stage_id, relay)
	assert_eq(vote.counts(three), Vector2i(1, 2), "the first vote is not carried over")
	assert_eq(vote.cast(2, three, 30.0, relay), StagePickVote.Result.PASSED, "2 of 3")
	assert_false(vote.is_open())
	assert_eq(vote.cast(2, three, 30.0, intro), StagePickVote.Result.OPENED)
	assert_true(vote.tick(31.0), "times out")
	assert_false(vote.is_open())
	assert_eq(StagePickVote.stage_label(intro), "1-1 " + CampaignPlan.stage_name(intro))


## 立て札の文字は、カメラが近いと画面で大きくなりすぎず（KeyLabel3D.FULL_AT より近いと画面での大きさを止め、
## すぐそばでは薄くして消す）、遠すぎる立て札は消す（HubLabels）。
func test_hub_signs_do_not_grow_huge_up_close_or_litter_the_distance() -> void:
	var label := KeyLabel3D.new()
	label.fit(20.0)
	assert_almost(label.scale.x, 1.0, 0.001, "full size from mid range")
	assert_almost(label.modulate.a, 1.0, 0.001)
	for near: float in [6.0, 4.0]:
		label.fit(near)
		assert_almost(label.scale.x / near, 1.0 / KeyLabel3D.FULL_AT, 0.001, "same size on screen")
	label.fit(1.0)
	assert_false(label.visible, "gone right next to the camera")
	label.free()
