extends "res://tests/integration/island_playthrough.gd"
## 画面を揺らさない（CameraRig。2027-01-02 本人の試遊「天井とかがあると画面がガクガクする。酔いそう」）。
## 腕がばねで一気に縮み、一気に戻っていたのを、ならして動かすことを、天井・柱・段で確かめる。

const PATH := "w1_push_path"

var _rig: CameraRig


func _roof(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Tuning.LAYER_TERRAIN
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	w.add_child(body)
	body.global_position = at
	return body


## 本物の人の代わりに、決めた速さで動く目印をカメラに追わせる。
func _follow() -> Node3D:
	await _enter(PATH)
	var walker := Node3D.new()
	w.add_child(walker)
	walker.global_position = Vector3(0.0, 60.0, 0.0)
	_rig = CameraRig.new()
	_rig.target = walker
	w.add_child(_rig)
	_rig.pitch = deg_to_rad(-35.0)
	await wait_physics_frames(5)
	return walker


## walker を動かしながら、腕の長さの 1 コマごとの変化と、向きが変わった回数を測る。
func _ride(walker: Node3D, velocity: Vector3, frames: int) -> Dictionary:
	var last := _rig.arm_length()
	var worst := 0.0
	var shortest := last
	var turns := 0
	var way := 0.0
	for i in frames:
		walker.global_position += velocity / 60.0
		await tree.physics_frame
		var now := _rig.arm_length()
		var change := now - last
		last = now
		worst = maxf(worst, absf(change))
		shortest = minf(shortest, now)
		if absf(change) > 0.01:
			turns += int(way != 0.0 and signf(change) != way)
			way = signf(change)
	return {"worst": worst, "shortest": shortest, "turns": turns}


func test_going_under_a_roof_moves_the_camera_smoothly() -> void:
	var walker := await _follow()
	_roof(Vector3(8.0, 1.0, 8.0), Vector3(0.0, 63.0, -10.0))
	var seen := await _ride(walker, Vector3(0.0, 0.0, -5.0), 330)
	assert_lt(float(seen["shortest"]), 4.5, "the roof does shorten the arm")
	assert_lt(float(seen["worst"]), 0.24, "but never in one jump")
	assert_eq(seen["turns"], 1, "in once, and out once")


## すき間のある梁が続く天井: 前は、梁ごとに縮んで戻るのをくり返していた。
func test_a_row_of_beams_does_not_pump_the_camera() -> void:
	var walker := await _follow()
	for i in 6:
		_roof(Vector3(8.0, 0.6, 0.6), Vector3(0.0, 62.6, -2.0 - 2.0 * i))
	var seen := await _ride(walker, Vector3(0.0, 0.0, -5.0), 150)
	assert_lt(float(seen["shortest"]), 4.5, "the beams do shorten the arm")
	assert_lt(float(seen["worst"]), 0.24, "never in one jump")
	assert_lt(int(seen["turns"]), 4, "it does not pump at every beam")


## 立ち止まっていれば、天井の下でもカメラは止まっている。
func test_standing_still_under_a_roof_is_still() -> void:
	var walker := await _follow()
	_roof(Vector3(8.0, 1.0, 8.0), Vector3(0.0, 63.0, 1.0))
	await _ride(walker, Vector3.ZERO, 120)
	var seen := await _ride(walker, Vector3.ZERO, 120)
	assert_lt(float(seen["worst"]), 0.002, "no trembling")
	assert_lt(_rig.arm_length(), CameraRig.DISTANCE - 0.5, "kept in front of the roof")


## 段に乗り上げて足もとが 1 コマで上がっても、画面はなめらかに上がる。
func test_a_step_up_is_eased() -> void:
	var walker := await _follow()
	await _ride(walker, Vector3.ZERO, 10)
	var before := _rig.global_position.y
	walker.global_position.y += 0.5
	await tree.physics_frame
	await tree.physics_frame
	assert_lt(_rig.global_position.y - before, 0.25, "not the whole step at once")
	await wait_physics_frames(40)
	assert_almost(_rig.global_position.y - before, 0.5, 0.02, "and it catches up")


## やり直し・ワープのように遠くへ移ったときは、途中を流さずその場で合わせる。
func test_a_teleport_is_followed_at_once() -> void:
	var walker := await _follow()
	_roof(Vector3(8.0, 1.0, 8.0), Vector3(30.0, 63.0, 1.0))
	await wait_physics_frames(3)
	walker.global_position = Vector3(30.0, 60.0, 0.0)
	await wait_physics_frames(2)
	assert_lt(_rig.arm_length(), 4.5, "already short under the roof")


## 縮むのが間に合わず目が岩の中にある間は、人との間の岩を描かない（画面が岩だけで埋まらない）。人は切らない。
func test_rock_between_the_eye_and_the_person_is_not_drawn() -> void:
	var walker := await _follow()
	assert_almost(_rig.camera().near, CameraRig.NEAR, 0.001, "nothing is cut in the open")
	_roof(Vector3(8.0, 1.0, 8.0), Vector3(0.0, 63.0, 3.0))  # 人の後ろに、急に天井が現れる
	await wait_physics_frames(3)
	var cut := _rig.camera().near
	assert_gt(cut, 0.3, "the roof in front of the eye is cut away")
	assert_lt(cut, _rig.arm_length() - CameraRig.KEEP_NEAR + 0.01, "the person is not")
	await _ride(walker, Vector3.ZERO, 120)
	assert_lt(_rig.camera().near, 0.1, "back to normal once the arm is short enough")
