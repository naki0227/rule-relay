extends SceneTree
## 見た目の仕上げ（docs/quality/research.md）の前後を同じ場面で撮り、描画の重さを測る。
## 撮り方（lavapipe ＋ xvfb で Forward+。数値は CPU で描く lavapipe のものなので、効果どうしの比べ方にだけ使う）:
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" \
##     godot --rendering-driver vulkan --resolution 1280x720 \
##     --script res://tools/capture_quality.gd -- shot <場面> <出力.png> [低|中|高]
##   … -- measure [場面,場面,…] [枚数]   効果ごとのフレーム時間を表にして出す。lavapipe は 1280×720 で
##   1 枚 1 秒ほどかかるので、--resolution 480x270 と 12 枚くらいで測る（比べ方は同じ）
## 場面: hub（広場の出現地点）/ w1（1-1 跳ぶ力を貸す）/ w4（4 森の奥）/ w6（6 霧の段丘）/
##       expedition（遠征。いちばん大きい）/ summit（7-6 頂の祭り）/ lend（能力を渡した直後）/ clear（クリアの瞬間）/
##       hub_wide（広場を高い所から広く）/ cliff（広場の南の崖の縁を外から）/ w2（2 こだまの鐘。砂岩の谷）/
##       aim（1-1 で足もとの地面のセルを狙った所。狙ったセルの枠が見えるか）
## 4 つ目に「gpu」を付けると、撮った画像だけ明るさ・コントラスト・彩度を少し上げる（GPU_GRADE。lavapipe は
## 色が淡く飛んで見えるので、ふつうの GPU の見え方に寄せる。ゲームの色は変えない。前と後に同じだけ掛ける）。

const SCENES := {
	"hub": "",
	"w1": "intro_jump_lend",
	"w4": "w4_deep_forest",
	"w6": "w6_misty_terraces",
	"expedition": "long_expedition",
	"summit": "w7_summit_6",
	"hub_wide": "",
	"cliff": "",
	"w2": "w2_echo_bells",
	"aim": "intro_jump_lend",
}
## 決まった視点で撮る場面: [カメラの位置, 見る点]（広場の座標。プレイヤーの後ろのカメラを使わない）。
const FIXED_VIEWS := {
	"hub_wide": [Vector3(2.0, 17.0, 38.0), Vector3(2.0, 0.0, -6.0)],
	"cliff": [Vector3(17.0, 2.5, 37.0), Vector3(0.0, -3.0, 19.0)],
}
## 撮った画像だけに掛ける色の補正（明るさ, コントラスト, 彩度）。lavapipe の淡さを GPU の見え方に寄せる。
const GPU_GRADE := Vector3(0.97, 1.12, 1.18)
const WARMUP_FRAMES := 4

var _world: GameWorld
var _hud: Hud


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[0] if not args.is_empty() else "shot"
	if mode == "measure":
		var names := (args[1] if args.size() > 1 else "hub,expedition,summit").split(",")
		await _measure(names, int(args[2]) if args.size() > 2 else 12)
		quit()
		return
	var scene := args[1] if args.size() > 1 else "hub"
	var out := args[2] if args.size() > 2 else "quality.png"
	if args.size() > 3:
		_set_quality(args[3])
	await _open(scene)
	await _stage_moment(scene)
	await _frames(4)
	var image := root.get_viewport().get_texture().get_image()
	if args.size() > 4 and args[4] == "gpu":
		image.adjust_bcs(GPU_GRADE.x, GPU_GRADE.y, GPU_GRADE.z)
	image.save_png(out)
	quit()


func _set_quality(text: String) -> void:
	var settings := GameSettings.get_current()
	var index := ["低", "中", "高"].find(text)
	if index >= 0 and settings.has_method(&"set_visual_quality"):
		settings.call(&"set_visual_quality", index)


func _open(scene: String) -> void:
	if _world != null:
		_world.queue_free()
		if _hud != null:
			_hud.queue_free()
		await _frames(2)
	if scene in ["lend", "clear"]:
		_world = PrototypeIsland.new()
	else:
		var stage := StageWorld.new()
		var stage_id := String(SCENES.get(scene, ""))
		stage.setup(
			(
				Overworld.build(OverworldState.everything(true))
				if stage_id == ""
				else StageCatalog.by_id(stage_id)
			)
		)
		_world = stage
	root.add_child(_world)
	_hud = Hud.new()
	_hud.world = _world
	root.add_child(_hud)
	await _frames(30)
	if _world.camera_rig != null:
		_world.camera_rig.pitch = deg_to_rad(-22.0)
	if FIXED_VIEWS.has(scene):
		var view := FIXED_VIEWS[scene] as Array
		var camera := Camera3D.new()
		camera.fov = 60.0
		camera.far = 400.0
		_world.add_child(camera)
		camera.look_at_from_position(view[0] as Vector3, view[1] as Vector3)
		camera.make_current()
	await _physics(60)


func _stage_moment(scene: String) -> void:
	if scene == "aim" and _world.camera_rig != null:
		_world.camera_rig.pitch = deg_to_rad(-40.0)
		await _physics(20)
		_world.update_highlight(_world.aimed_block())
	var island := _world as PrototypeIsland
	if scene == "lend" and island != null:
		island.camera_rig.yaw = deg_to_rad(8.0)
		island.camera_rig.pitch = deg_to_rad(-24.0)
		island.player.global_position = Vector3(2.4, 0.0, -2.0)
		await _physics(30)
		island.select_slot(4)
		island.lend_to(island.row[0], false)
		await _physics(4)
	elif scene == "clear" and island != null:
		island.player.global_position = Vector3(5.0, 3.0, -8.5)
		island.camera_rig.yaw = deg_to_rad(10.0)
		await _physics(40)
		island.goal_reached.emit()
		await _physics(30)


## 効果ごとの重さ。同じ場面・同じ視点で、設定だけを変えて count 枚の平均を取る。
func _measure(names: PackedStringArray, count: int) -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var configs := VisualQuality.measure_configs()
	var lines := PackedStringArray()
	lines.append("| 場面 | 設定 | フレーム（ms） | CPU 描画（ms） | GPU 描画（ms） |")
	lines.append("|---|---|---|---|---|")
	for scene in names:
		await _open(scene)
		for config: Array in configs:
			VisualQuality.override(config[1], self)
			await _frames(WARMUP_FRAMES)
			var cpu := 0.0
			var gpu := 0.0
			var started := Time.get_ticks_usec()
			for i in count:
				await process_frame
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(
					root.get_viewport_rid()
				)
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(
					root.get_viewport_rid()
				)
			var frame := float(Time.get_ticks_usec() - started) / 1000.0 / count
			lines.append(
				(
					"| %s | %s | %.1f | %.1f | %.1f |"
					% [scene, config[0], frame, cpu / count, gpu / count]
				)
			)
			print(lines[lines.size() - 1])
	VisualQuality.override({}, self)
	print("\n".join(lines))


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _physics(count: int) -> void:
	for i in count:
		await physics_frame
