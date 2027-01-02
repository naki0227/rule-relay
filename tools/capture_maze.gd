extends SceneTree
## 立体迷路のステージを撮る（人が見るため。CI では使わない）。描画できる環境で:
##   xvfb-run -a -s "-screen 0 960x540x24" godot --rendering-driver vulkan --resolution 960x540 \
##   xvfb-run -a -s "-screen 0 960x540x24" godot --rendering-driver vulkan \
##     --resolution 960x540 --script res://tools/capture_maze.gd -- --stage=quarry --out=/tmp/shots
## 協力の配置は --party=2（通信なしで形だけを撮る）。


func _initialize() -> void:
	_run.call_deferred()


func _arg(key: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % key):
			return arg.trim_prefix("--%s=" % key)
	return ""


func _run() -> void:
	var id := _arg("stage")
	var director := PartyDirector.new()
	director.profile = "zz_capture"
	root.add_child(director)
	var party := maxi(1, int(_arg("party")))
	if party > 1:
		var seats := PackedInt32Array(range(1, party + 1))
		var multi := StageCatalog.by_id(id, StageCatalog.layout_for(id, seats))
		id = "zz_capture_party"
		StageCatalog.test_stages[id] = func() -> StageDef: return multi
	director.enter_stage(id)
	for i in 30:
		await physics_frame
	var world: StageWorld = director.world
	print(id, " ", MazeAudit.measure(world.def))
	var low := Vector3.INF
	var high := -Vector3.INF
	for box: Array in world.def.terrain_boxes:
		low = low.min(Vector3(box[0] as Vector3i))
		high = high.max(Vector3(box[1] as Vector3i) + Vector3.ONE)
	var mid := (low + high) * 0.5
	var span := maxf(high.x - low.x, high.z - low.z)
	var camera := Camera3D.new()
	camera.fov = 55.0
	world.add_child(camera)
	camera.make_current()
	var views: Array[Array] = [
		[mid + Vector3(0.62, 0.75, 0.85) * span, mid],
		[mid + Vector3(-0.62, 0.75, -0.85) * span, mid],
		[mid + Vector3(0.0, 1.25, 0.02) * span, mid],
	]
	var eyes: Array[Array] = [[world.def.spawn_point(0), rad_to_deg(world.camera_rig.yaw)]]
	for at in world.def.checkpoints:
		eyes.append([at, 0.0])
	for text in _arg("eyes").split(";", false):
		var n := text.split_floats(",")
		eyes.append([Vector3(n[0], n[1], n[2]), n[3]])
	for eye in eyes:
		var back := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(float(eye[1])))
		var head := (eye[0] as Vector3) + Vector3(0, 1.6, 0)
		views.append([head + back * 2.5 + Vector3(0, 0.9, 0), head - back * 3.0])
	for i in views.size():
		camera.fov = 55.0 if i < 3 else 70.0  # 人の目の高さは、遊ぶときのカメラと同じ画角
		camera.position = views[i][0]
		camera.look_at(views[i][1])
		for k in 4:
			await process_frame
		root.get_texture().get_image().save_png("%s/shot-%02d.png" % [_arg("out"), i])
	quit()
