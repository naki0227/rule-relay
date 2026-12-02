extends SceneTree
## ワールドごとの見た目（バイオーム。docs/adr/0026）の見比べの画面（docs/images/biomes/）。
## 撮り方（lavapipe ＋ xvfb で Forward+）:
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" \
##     godot --rendering-driver vulkan --resolution 1280x720 \
##     --script res://tools/capture_biomes.gd -- stage <stage_id> <出力.png> [gpu]
##   … -- hub <地方の id（w1〜w7・o1〜o3）> <出力.png> [gpu]
## stage は出現地点の後ろの高い所から、島とまわりの景色が入るように撮る。hub は全部クリアした広場で、
## 人をその地方の広場の中心に立たせ（空・霧・日の光がその地方に移る）、門の弧の外から撮る。
## 「gpu」を付けると、撮った画像だけ明るさ・コントラスト・彩度を少し上げる（tools/capture_quality.gd の
## GPU_GRADE と同じ。lavapipe は色が淡く飛ぶので、ふつうの GPU の見え方に寄せる。ゲームの色は変えない）。

const GPU_GRADE := Vector3(0.97, 1.12, 1.18)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[0] if not args.is_empty() else "stage"
	var target := args[1] if args.size() > 1 else "intro_jump_lend"
	var out := args[2] if args.size() > 2 else "biome.png"
	if mode == "decor":
		await _decor_lineup(out)
		return
	var world := StageWorld.new()
	var hub := mode == "hub"
	world.setup(
		Overworld.build(OverworldState.everything(true)) if hub else StageCatalog.by_id(target)
	)
	root.add_child(world)
	await _frames(20)
	var camera := Camera3D.new()
	camera.fov = 62.0
	camera.far = 600.0
	world.add_child(camera)
	if hub:
		var region := HubPlan.region(target)
		var plaza := Vector3(region.plaza.x, float(region.height), region.plaza.y)
		world.player.global_position = plaza + Vector3(0.0, 0.2, 0.0)
		# 地方の広場の手前から、その地方の洞くつの山と地方の縁を入れる
		var cave := world.def.overworld.cave(target)
		var toward := Vector3(cave.position.x - plaza.x, 0.0, cave.position.z - plaza.z)
		toward = toward.normalized() if toward.length() > 1.0 else Vector3.FORWARD
		var reach := 14.0
		camera.look_at_from_position(
			plaza - toward * (reach * 0.9) + Vector3(0.0, reach * 0.62, 0.0),
			plaza + toward * (reach * 0.45),
			Vector3.UP
		)
	else:
		var spawn := world.def.spawn_point(0)
		var bounds := _bounds(world.def)
		var center := bounds.get_center()
		var dir := Vector3(center.x - spawn.x, 0.0, center.z - spawn.z)
		dir = dir.normalized() if dir.length() > 1.0 else Vector3.FORWARD
		camera.look_at_from_position(
			spawn - dir * 11.0 + Vector3(0.0, 7.5, 0.0) + dir.cross(Vector3.UP) * 3.0,
			spawn + dir * 9.0 + Vector3(0.0, -0.5, 0.0),
			Vector3.UP
		)
	camera.make_current()
	await _physics(90)
	await _frames(6)
	var image := root.get_viewport().get_texture().get_image()
	if args.size() > 3 and args[3] == "gpu":
		image.adjust_bcs(GPU_GRADE.x, GPU_GRADE.y, GPU_GRADE.z)
	image.save_png(out)
	quit()


## 飾りの並び（BiomeDecor の全部のモデル。ワールドの順に、左から 1 列ずつ。広場の草原の広場に並べる）。
func _decor_lineup(out: String) -> void:
	var world := StageWorld.new()
	world.setup(Overworld.build(OverworldState.first_visit()))
	root.add_child(world)
	await _frames(20)
	world.player.visible = false
	var row := 0
	for id: int in BiomeDecor.SETS:
		var models: Array = BiomeDecor.solid_models(id) + BiomeDecor.clutter_models(id)
		for k in models.size():
			var model := ModelLibrary.instantiate(String(models[k]))
			model.position = Vector3(-9.0 + row * 2.3, 0.0, 12.0 - k * 2.4)
			world.add_child(model)
		row += 1
	var camera := Camera3D.new()
	camera.fov = 55.0
	world.add_child(camera)
	camera.look_at_from_position(Vector3(1.5, 9.0, 24.0), Vector3(1.5, 0.0, 6.0), Vector3.UP)
	camera.make_current()
	await _frames(30)
	var image := root.get_viewport().get_texture().get_image()
	image.adjust_bcs(GPU_GRADE.x, GPU_GRADE.y, GPU_GRADE.z)
	image.save_png(out)
	quit()


static func _bounds(def: StageDef) -> AABB:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for box: Array in def.terrain_boxes:
		lo = lo.min(Vector3(box[0] as Vector3i))
		hi = hi.max(Vector3(box[1] as Vector3i) + Vector3.ONE)
	return AABB(lo, hi - lo)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _physics(count: int) -> void:
	for i in count:
		await physics_frame
