extends "res://tests/integration/island_playthrough.gd"
## 光の柱（LightColumn）の決まり（2026-11-30 本人の判断「全部おすすめでいい」。報告書 F13・F14）:
## - 鳴らすことが目的の鐘には、巣とは別の色（青緑。夕日・赤ではない）の柱が立ち、鳴ったら消える。どのステージでも
## - 巣の柱・鐘の柱・広場の「つぎはここ」の柱は、カメラ（肩越しの目）が柱の中かすぐそばなら描かない
## - 3-5 でレバーのそばから西を向いても、肩越しの目が見張り岩の中に入らない（画面が一色にならない）


func _beams() -> Array[BellBeam]:
	var found: Array[BellBeam] = []
	for child in w.get_children():
		if child is BellBeam:
			found.append(child as BellBeam)
	return found


## 色が夕日（橙）・赤のあたりではない（色相 0〜0.14 と 0.92〜1 は選択と巣で使う）。
func _not_red_or_orange(c: Color) -> bool:
	return c.h > 0.2 and c.h < 0.85


func test_objective_bells_get_a_teal_column_until_they_ring() -> void:
	await _enter(StageCatalog.THREE_BELLS_ID)
	var beams := _beams()
	assert_eq(beams.size(), 3, "one column per bell to ring")
	assert_true(_not_red_or_orange(BellBeam.TINT), "not red or orange: %s" % BellBeam.TINT)
	for tint: Color in WishMarker.TINTS:
		assert_gt(absf(tint.h - BellBeam.TINT.h), 0.05, "unlike the nest colour %s" % tint)
	for beam in beams:
		assert_true(beam.column.shown, "%s shows before it rings" % beam.key)
		assert_gt(
			beam.column.global_position.y - beam.bell.global_position.y, 2.0, "above the label"
		)
	var west := w.bells_by_key["west_bell"]
	west.ring()
	await wait_physics_frames(2)
	for beam in beams:
		assert_eq(
			beam.column.shown, beam.key != "west_bell", "%s after the west bell rang" % beam.key
		)


## 目的の鐘があるステージには、全部その数だけ柱が立つ（2-3 だけでなく）。目的でない鐘（2-2 の信号の鐘）には立たない。
func test_every_stage_with_bells_to_ring_gets_the_columns() -> void:
	for stage_id: String in [
		StageCatalog.BELL_ID, StageCatalog.FLOATING_ID, "w2_rolling_shots", "w2_echo_bells"
	]:
		await _enter(stage_id)
		var keys := w.def.clear_condition.activate_keys()
		assert_eq(_beams().size(), keys.size(), "%s: columns for %s" % [stage_id, keys])
		director.enter_stage(StageCatalog.HUB_ID)
		await wait_physics_frames(4)


func test_a_choice_extinguishes_both_columns_but_only_one_bell_rings() -> void:
	director.classic_stages = false
	# 「どちらかの鐘」で済む、立体迷路より前の「霧の段丘」の配置を、検査用のステージとして開く
	StageCatalog.test_stages["either_bell"] = World6Stages.misty_terraces
	StageCatalog.layouts["either_bell"] = RidgeLayouts.mist
	await _enter("either_bell")
	StageCatalog.test_stages.erase("either_bell")
	StageCatalog.layouts.erase("either_bell")
	assert_eq(_beams().size(), 2)
	for beam in _beams():
		assert_true(beam.column.shown)
	w.bells_by_key["shelf_bell"].ring()
	await wait_physics_frames(3)
	assert_true(w.activated.has("shelf_bell"))
	assert_false(w.activated.has("mist_bell"))
	for beam in _beams():
		assert_false(beam.column.shown, "one is enough: " + beam.key)


## カメラの目が柱の中かすぐそばなら、柱は描かない（巣の柱・鐘の柱・広場の「つぎはここ」）。離れれば戻る。
func test_columns_vanish_with_the_camera_inside() -> void:
	var columns: Array[LightColumn] = []
	await _enter(StageCatalog.HUB_ID)
	for node in w.find_children("NextBeam", "LightColumn", true, false):
		columns.append(node as LightColumn)
	assert_eq(columns.size(), 1, "the hub's next-cave column")
	await _check_columns(columns)
	await _enter(World3Stages.GAP_RELAY_ID)
	columns.assign(w.find_children("Beam", "LightColumn", true, false))
	assert_eq(columns.size(), 1, "3-5's nest column")
	await _check_columns(columns)
	await _enter(StageCatalog.THREE_BELLS_ID)
	columns.assign(w.find_children("Column", "LightColumn", true, false))
	assert_eq(columns.size(), 3, "2-3's bell columns")
	await _check_columns(columns)


func _check_columns(columns: Array[LightColumn]) -> void:
	var cam := Camera3D.new()
	w.add_child(cam)
	for column in columns:
		var axis := column.global_position
		for at: Vector3 in [
			axis,
			axis + Vector3(column.radius + 1.0, 0.0, 0.0),
			axis - Vector3(0.0, column.height * 0.5, 0.0)
		]:
			cam.global_position = at
			column.refresh(cam)
			assert_false(
				column.visible, "%s hidden with the camera at %s" % [column.get_path(), at]
			)
		cam.global_position = axis + Vector3(20.0, 0.0, 0.0)
		column.refresh(cam)
		assert_true(column.visible, "%s back from afar" % column.get_path())
	cam.queue_free()


## 3-5: レバーのそばから西を向くと、前は肩越しの目が見張り岩の中に入っていた（画面全体が黄色。報告書 F13 の原因）。
## いまは肩越しのずれを岩の手前で縮めるので、目は岩の外にあり、照準は画面の真ん中のまま。
func test_gap_relay_camera_by_the_lever_stays_out_of_the_lookout_rock() -> void:
	await _enter(World3Stages.GAP_RELAY_ID)
	_me().global_position = Vector3(-2.35, 0.0, -10.6)
	_me().velocity = Vector3.ZERO
	w.camera_rig.yaw = 1.547
	w.camera_rig.pitch = 0.127
	await wait_physics_frames(8)
	var cam := w.camera_rig.camera()
	var eye := LightColumn.eye_of(cam)
	var query := PhysicsPointQueryParameters3D.new()
	query.position = eye
	query.collision_mask = Tuning.LAYER_TERRAIN
	var inside := not w.get_world_3d().direct_space_state.intersect_point(query, 1).is_empty()
	assert_false(inside, "the shoulder eye %s is outside the rock" % eye)
	assert_lt(cam.h_offset, CameraRig.SHOULDER, "the shoulder offset shrank by the rock")
	# 開けた所では肩越しのずれは元のまま
	_me().global_position = Vector3(0.5, 0.0, 4.5)
	w.camera_rig.yaw = 0.0
	await wait_physics_frames(8)
	assert_almost(cam.h_offset, CameraRig.SHOULDER, 0.001, "full shoulder offset in the open")
