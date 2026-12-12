extends SceneTree
## 町と洞くつの広場のスクリーンショット（docs/images/hub-town/。docs/adr/0027）。撮り方は capture_overworld.gd と同じ
## （lavapipe ＋ xvfb で Forward+）:
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" \
##     godot --rendering-driver vulkan --resolution 1280x720 \
##     --script res://tools/capture_hub_town.gd -- <state> <view> out.png
## state: first（製品版の初めて）/ w1two（1-1 と 1-2 をクリア）/ mid（W1 と W2 の半分をクリア）/
##        late（W1〜W4 と W5 の 2 つをクリア）/ all（全部開けて全部クリア）。first 以外の途中の状態は製品版の開き方
## view: spawn（出現地点から町の広場。ゲームの画面）/ overview（全体を斜め上から）/ cave-<ワールド>（その洞くつの口。
##       ゲームのカメラに近い高さ）/ map-<ワールド>（その洞くつに入って開いた地図。HUD つき）/
##       return-<ワールド>（そのワールドのステージから戻った直後のゲームの画面）

const MAX_STEP_FRAMES := 90


func _initialize() -> void:
	_capture.call_deferred()


func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	var state_name := args[0] if not args.is_empty() else "first"
	var view := args[1] if args.size() > 1 else "spawn"
	var out := args[2] if args.size() > 2 else "hub.png"
	var state := _state(state_name)
	var world := StageWorld.new()
	world.setup(Overworld.build(state))
	root.add_child(world)
	for i in 30:
		await process_frame
	var camera := Camera3D.new()
	world.add_child(camera)
	if view == "overview":
		_look(camera, Vector3(14.0, 70.0, 95.0), Vector3(14.0, 0.0, -18.0), 60.0)
		for node in world.find_children("*", "WorldEnvironment", false, false):
			(node as WorldEnvironment).environment.fog_enabled = false
	elif view.begins_with("cave-"):
		var cave := world.def.overworld.cave(view.trim_prefix("cave-"))
		var ahead := Basis(Vector3.UP, cave.facing) * Vector3.FORWARD
		var side := Basis(Vector3.UP, cave.facing) * Vector3.RIGHT
		var eye := cave.position + ahead * 9.5 + side * 3.0 + Vector3(0.0, 3.4, 0.0)
		world.player.global_position = cave.position + ahead * 3.2 + side * 1.0
		_look(camera, eye, cave.position + Vector3(0.0, 1.8, 0.0), 58.0)
	elif view.begins_with("return-"):
		camera.queue_free()
		var cave := world.def.overworld.cave(view.trim_prefix("return-"))
		world.player.global_position = cave.returns[0]
		CaveReturn.face(world, cave.return_view_yaw)
		world.camera_rig.pitch = deg_to_rad(-12.0)
	elif view.begins_with("map-"):
		camera.queue_free()
		await _open_map(world, view.trim_prefix("map-"), state)
	else:
		camera.queue_free()
		world.camera_rig.yaw = 0.0
		world.camera_rig.pitch = deg_to_rad(-12.0)
	for i in MAX_STEP_FRAMES:
		await physics_frame
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()


func _state(state_name: String) -> OverworldState:
	match state_name:
		"first":
			return OverworldState.first_visit()
		"w1two":
			return _cleared({"w1": 2})
		"mid":
			return _cleared({"w1": 6, "w2": 3})
		"late":
			return _cleared({"w1": 6, "w2": 6, "w3": 6, "w4": 6, "w5": 2})
	return OverworldState.everything(true)


## ワールド → 前からいくつクリアしたか、の進み具合（製品版の開き方）。
func _cleared(counts: Dictionary) -> OverworldState:
	var cleared := PackedStringArray()
	for world_id: String in counts:
		var slots := CampaignPlan.built_slots(CampaignPlan.world(world_id))
		for s: CampaignPlan.Slot in slots.slice(0, int(counts[world_id])):
			cleared.append(s.stage_id)
	return OverworldState.of(cleared, false, false, false)


## 洞くつの口の前に立って地図を開く（HUD と地図は GameRoot と同じつなぎ方。進み具合は state から）。
func _open_map(world: StageWorld, world_id: String, state: OverworldState) -> void:
	var cave := world.def.overworld.cave(world_id)
	world.player.global_position = cave.returns[0]
	CaveReturn.face(world, cave.facing + PI)
	var hud := Hud.new()
	hud.world = world
	root.add_child(hud)
	await process_frame
	var entries := WorldMap.entries_for(state, world_id)  # PartyDirector.map_entries と同じ
	hud.world_map.open(world_id, CampaignPlan.world(world_id).display_name, entries)


func _look(camera: Camera3D, from: Vector3, at: Vector3, fov: float) -> void:
	camera.fov = fov
	camera.far = 400.0
	camera.global_position = from
	camera.look_at(at)
	camera.current = true
