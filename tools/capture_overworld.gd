extends SceneTree
## 広場（オーバーワールド）のスクリーンショット（docs/images/overworld/）。撮り方は capture_models.gd と同じ
## （lavapipe ＋ xvfb で Forward+）:
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" \
##     godot --rendering-driver vulkan --resolution 1280x720 \
##     --script res://tools/capture_overworld.gd -- <state> <view> out.png
## state: first（製品版の初めて: 何もクリアしていない・地方は閉じている）/ all（全部開けて全部クリア）
## view: spawn（出現地点の後ろから）/ aerial（上から全体）/ meadow（草原を斜め上から）/ portal（門の近く）/
##       village（クリアで建った建物と住む生き物）/ puzzle（草原の西の高台と札の門）
## 置き場所の見直し（docs/images/hub-layout/。docs/adr/0025）の画面は、ポータルと建物の位置から構図を決めるので、
## 地方の形が変わっても同じ場所を撮れる: islet（O2 の小島）/ plaza（W1 の門の弧）/ developed（育った W1 の
## 建物と住む生き物。state は all）/ overview（全体を斜め上から）

const MAX_STEP_FRAMES := 90


func _initialize() -> void:
	_capture.call_deferred()


func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	var state_name := args[0] if not args.is_empty() else "first"
	var view := args[1] if args.size() > 1 else "spawn"
	var out := args[2] if args.size() > 2 else "overworld.png"
	var state := (
		OverworldState.first_visit() if state_name == "first" else OverworldState.everything(true)
	)
	var world := StageWorld.new()
	world.setup(Overworld.build(state))
	root.add_child(world)
	for i in 30:
		await process_frame
	var camera := Camera3D.new()
	world.add_child(camera)
	match view:
		"aerial":
			_look(camera, Vector3(2.0, 92.0, 62.0), Vector3(2.0, 0.0, -26.0), 50.0)
			for node in world.find_children("*", "WorldEnvironment", false, false):
				(node as WorldEnvironment).environment.fog_enabled = false  # 遠くまで見せる
		"meadow":
			_look(camera, Vector3(16.0, 20.0, 30.0), Vector3(0.0, 0.0, -2.0), 55.0)
		"portal":
			world.player.global_position = Vector3(-1.0, 0.0, 7.5)
			_look(camera, Vector3(3.0, 3.2, 13.0), Vector3(1.5, 1.4, 4.0), 50.0)
		"village":
			_look(camera, Vector3(-9.0, 5.5, 9.5), Vector3(1.0, 1.0, -3.0), 52.0)
		"puzzle":
			_look(camera, Vector3(-2.0, 13.0, 26.0), Vector3(-14.0, 1.0, 11.0), 55.0)
		"islet":
			var islet := _middle(world, "o2")
			_look(camera, islet + Vector3(-15.0, 11.0, 12.0), islet, 55.0)
		"plaza":
			var plaza := _middle(world, "w1")
			_look(camera, plaza + Vector3(0.0, 9.0, 22.0), plaza + Vector3(0.0, 0.0, 2.0), 60.0)
		"developed":
			# 出現地点にいちばん近い草原の建物 2 つ（クリアで建った建物と、そのまわりの住む生き物）
			var spawn := world.def.spawn_point(0)
			var near: Array = []
			for b in world.def.overworld.buildings():
				if is_zero_approx(b.position.y):
					near.append(b.position)
			near.sort_custom(
				func(a: Vector3, b: Vector3) -> bool:
					return a.distance_to(spawn) < b.distance_to(spawn)
			)
			var target := ((near[0] as Vector3) + (near[1] as Vector3)) * 0.5
			_look(camera, target + Vector3(-4.0, 8.0, 15.0), target, 62.0)
		"overview":
			_look(camera, Vector3(14.0, 70.0, 95.0), Vector3(14.0, 0.0, -18.0), 60.0)
			for node in world.find_children("*", "WorldEnvironment", false, false):
				(node as WorldEnvironment).environment.fog_enabled = false
		_:
			camera.queue_free()
			world.camera_rig.yaw = 0.0
			world.camera_rig.pitch = deg_to_rad(-14.0)
	for i in MAX_STEP_FRAMES:
		await physics_frame
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()


## そのワールドのポータルの真ん中。
func _middle(world: StageWorld, world_id: String) -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	for p in world.def.overworld.portals:
		if CampaignPlan.slot(p.stage_id).world_id == world_id:
			sum += p.position
			count += 1
	return sum / maxf(count, 1.0)


func _look(camera: Camera3D, from: Vector3, at: Vector3, fov: float) -> void:
	camera.fov = fov
	camera.far = 400.0
	camera.global_position = from
	camera.look_at(at)
	camera.current = true
