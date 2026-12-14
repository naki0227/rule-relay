extends "res://tests/integration/world_playing.gd"
## 狙いにくかった所の、照準が合う向きの数（2026-11-30 本人の判断「全部おすすめでいい」。
## docs/reports/2026-11-24-w2-w3-audit.md の F11・F12・F18）。
## 向きの試し方（396 通り）: 相手への向きから左右に ±0.35 rad（0.02 刻みの 36 通り）× 見上げ -20〜+30 度
## （5 度刻みの 11 通り。+30 度は見上げの上限）。向きごとに 2 フレーム待ってから、照準（GameWorld.aimed_block）が
## 相手に合い、いまの届き方で届くかを数える。人がマウスで探す範囲をまんべんなく試す数え方で、
## 2026-11-24 の通しの数え方（スクリプトは残っていない）と同じ 396 通りにそろえた。
## 位置へは瞬間移動で置く（通しプレイではなく、狙える向きの数を測るテスト）。

const SWEEP_YAWS := 36
const SWEEP_YAW_STEP := 0.02
const SWEEP_PITCHES := 11

var _last_pitches := PackedInt32Array()


func _put(at: Vector3) -> void:
	_me().global_position = at
	_me().velocity = Vector3.ZERO
	await wait_physics_frames(6)


## toward（Vector3）の方を基準に 396 の向きを試し、hit.call(aimed) が true だった数（_last_pitches に、合った
## 見上げの角度（度）を入れる）。
func _sweep(toward: Vector3, hit: Callable, lowest: int = -20) -> int:
	var me := _me().global_position
	var base := atan2(-(toward.x - me.x), -(toward.z - me.z))
	var count := 0
	_last_pitches = PackedInt32Array()
	for p in SWEEP_PITCHES:
		var degrees := lowest + p * 5
		for k in SWEEP_YAWS:
			w.camera_rig.yaw = base + (k - (SWEEP_YAWS - 1) * 0.5) * SWEEP_YAW_STEP
			w.camera_rig.pitch = deg_to_rad(degrees)
			await wait_physics_frames(2)
			if hit.call(w.aimed_block()):
				count += 1
				if not _last_pitches.has(degrees):
					_last_pitches.append(degrees)
	return count


## 直前の _sweep で照準が合った見上げの角度の範囲（"10〜15°" の形。無ければ "-"）。
func _pitch_span() -> String:
	if _last_pitches.is_empty():
		return "-"
	return "%d〜%d°" % [_last_pitches[0], _last_pitches[-1]]


func _sweep_target(target: Node3D) -> int:
	var center := AimAssist.aim_point(target)
	return await _sweep(
		center, func(aimed: Node3D) -> bool: return aimed == target and w.is_within_reach(target)
	)


## 段の縁の上のセル（高さ y・南の面 z の行）を狙えた数。
func _sweep_edge(toward: Vector3, y: int, z: int) -> int:
	return await _sweep(
		toward,
		func(aimed: Node3D) -> bool:
			return (
				aimed is TerrainCell
				and (aimed as TerrainCell).cell.y == y
				and (aimed as TerrainCell).cell.z == z
			)
	)


# --- 3-1 ダッシュの浜: 砂丘の上のうさぎからジャンプを取り戻す（F12） ---------------


func test_dash_beach_bunny_on_the_dune_is_aimable_from_its_foot() -> void:
	await _enter(World3Stages.DASH_BEACH_ID)
	await _walk_to(Vector3(-1.0, 0.0, 2.5), 0.4)
	await _give_creature("bunny", [_slot_of(RIGHT), _slot_of(JUMP)])
	assert_true(await _wait_wish("bunny"), "the bunny hopped to the top of its dune")
	var bunny := _creature("bunny")
	var counts := PackedStringArray()
	var worst := 999
	var highest := -99
	for foot: Vector3 in [
		Vector3(-2.5, 0.0, 0.5), Vector3(-2.5, 0.0, -0.5), Vector3(-3.5, 0.0, -0.5)
	]:
		await _put(foot)
		var n := await _sweep_target(bunny)
		counts.append("%s: %d/396 (%s)" % [foot, n, _pitch_span()])
		worst = mini(worst, n)
		highest = maxi(highest, _last_pitches[-1] if not _last_pitches.is_empty() else 99)
	print("    3-1 bunny on the dune (F to take the jump back): %s" % ", ".join(counts))
	# 高さ 3 のときは 22〜33 の向きで、合うのは見上げ 15〜25 度（上限 30 度の近く）だった
	assert_gt(worst, 20, "aimable from every spot at the dune's foot: %s" % ", ".join(counts))
	assert_lt(
		highest, 20, "within ordinary look angles, not near the limit: %s" % ", ".join(counts)
	)


# --- 3-6 雲の回廊: 高い岩の上の動物へ「投げる」を投げ渡す（F18） --------------------


func test_cloud_corridor_creature_on_the_rock_is_aimable_from_the_bridge_foot() -> void:
	await _enter(CloudCorridor.ID)
	var critter := _creature("cloud_wish")
	await _put(Vector3(-4.5, 1.0, -12.4))
	w.ledger.give_player_item(RuleAction.Kind.CLIMB, false, 7, _me().player_id)
	await _give_creature("cloud_wish", [7, _slot_of(RIGHT)])
	assert_true(await _wait_wish("cloud_wish"), "it climbed its tall rock")
	w.toggle_reach()
	assert_true(w.throw_mode, "throw reach")
	var counts := PackedStringArray()
	var at_foot := 0
	for stand: Vector3 in [
		Vector3(2.0, 1.0, -13.6),
		Vector3(2.0, 1.0, -12.5),
		Vector3(2.5, 1.0, -11.0),
		Vector3(2.0, 1.0, -9.4)
	]:
		await _put(stand)
		var n := await _sweep_target(critter)
		counts.append("%s: %d/396 (%s)" % [stand, n, _pitch_span()])
		if stand.z < -12.0:
			at_foot = maxi(at_foot, n)
	print("    3-6 creature on the tall rock (throw reach): %s" % ", ".join(counts))
	assert_gt(at_foot, 20, "aimable from the bridge foot or right by it: %s" % ", ".join(counts))


# --- 1-4・2-6: 段の足もとから縁のセル（F11） ------------------------------------------


## 1-4 押し石の小道: 高さ 2 の段の足もとから、段の縁の上のセル（高さ 1 の行）を狙える。
func test_push_path_edge_cells_are_aimable_from_below() -> void:
	await _enter("w1_push_path")
	var counts := PackedStringArray()
	var worst := 999
	for stand: Vector3 in [
		Vector3(-1.5, 0.0, 0.6), Vector3(-1.5, 0.0, 2.5), Vector3(5.5, 0.0, 1.5)
	]:
		await _put(stand)
		var n := await _sweep_edge(Vector3(stand.x, 1.5, -0.5), 1, -1)
		counts.append("%s: %d/396 (%s)" % [stand, n, _pitch_span()])
		worst = mini(worst, n)
	print("    1-4 upper edge cells from below: %s" % ", ".join(counts))
	assert_gt(worst, 20, "the edge cell is aimable from the foot: %s" % ", ".join(counts))


## 足もとを見下ろす回収は -45〜+5 度。実際に F が効く角度だけを数える。
func _recall_angles(target: Node3D) -> void:
	var count := await _sweep(
		AimAssist.aim_point(target),
		func(hit: Node3D) -> bool: return hit == target and w.can_interact_with(hit),
		-45
	)
	print("    %s recall: %d/396 (%s)" % [w.def.stage_id, count, _pitch_span()])
	assert_gt(count, 15, "not a single pixel target")
	assert_gt(_last_pitches.size(), 1, "several pitches allow recall")


func test_grand_launcher_sign_can_be_taken_from_the_warp_side() -> void:
	await _enter("o1_5")
	await _put(Vector3(6.5, 0.0, -4.5))
	await _recall_angles(_block("launcher"))


func test_herd_can_be_targeted_for_recall_from_beside_the_scale() -> void:
	await _enter(World4Stages.HERD_ID)
	var gifts: Array[RuleAction.Kind] = [LEFT, BACK, RIGHT]
	for i in World4Stages.HERD.size():
		var key := World4Stages.HERD[i]
		await _walk_to(_creature(key).global_position + Vector3(0, 0, 1.6), 0.4)
		await _give_creature(key, [_slot_of(gifts[i])])
	await _walk_to(Vector3(7.5, 1, 4.5), 0.2)
	for key in World4Stages.HERD:
		assert_true(await _wait_wish(key))
	await _put(Vector3(-2.0, 1, -3.5))
	await wait_physics_frames(240)
	var seats := {}
	for c: Creature in w.creatures.values():
		seats[c.cell()] = true
	assert_eq(seats.size(), 3, "each sheep has its own space")
	var count := await _sweep(
		Vector3(-2, 2, -5),
		func(hit: Node3D) -> bool: return hit is Creature and w.can_interact_with(hit),
		-40
	)
	print("    herd recall: %d/396 (%s)" % [count, _pitch_span()])
	assert_gt(count, 15, "can recall from the herd")
	assert_gt(_last_pitches.size(), 1, "several pitches allow recall")
	# 同じ場所から照準で１匹を選び、実際に F で取り戻す。
	w.camera_rig.yaw = 0.0
	w.camera_rig.pitch = deg_to_rad(-15.0)
	await wait_physics_frames(3)
	var target := w.aimed_block() as Creature
	assert_true(target != null, "a sheep is selectable from the front")
	if target != null:
		w.interact(target)
		assert_true(w.ledger.tokens_on(target.entity_id).is_empty(), "took back the abilities")
		await wait_physics_frames(120)
		assert_true(_plate_pressed("scale_plate"), "recalling does not drop the bridge")
