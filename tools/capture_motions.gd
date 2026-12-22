extends SceneTree
## 主人公の動きを、実際の操作でゲームの中で撮る（登る・走る・跳ぶ・突進・泳ぐ・投げる）。
## 撮り方は capture_models.gd と同じ:
##   --script res://tools/capture_motions.gd -- <climb|run|jump|dash|throw> out.png
## 1 枚に 6 コマを左から並べる。描画の遅い環境でもコマがずれないよう --fixed-fps 60 を付ける。

const FRAMES: int = 6
const SIZE := Vector2i(426, 480)

var _world: GameWorld
var _camera: Camera3D


func _initialize() -> void:
	_capture.call_deferred()


func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[0] if not args.is_empty() else "climb"
	var out := args[1] if args.size() > 1 else "motions.png"
	_build()
	for i in 20:
		await physics_frame
	var gap := 5
	var aside := Vector3(4.3, 0.7, -0.8)
	var p := _world.player
	match mode:
		"climb":
			_world.ledger.give_player_item(RuleAction.Kind.CLIMB, false, 6)
			p.global_position = Vector3(0.5, 0.0, 0.31)
			p.move_intent = Vector2(0.0, 1.0)
			aside = Vector3(4.2, 0.5, 1.5)
			await _wait(22)
		"run":
			p.move_intent = Vector2(0.0, 1.0)
			await _wait(20)
			gap = 4
		"jump":
			_world.press_action(RuleAction.Kind.JUMP)
			await _wait(3)
			gap = 9
		"dash":
			_world.ledger.give_player_item(RuleAction.Kind.DASH, false, 6)
			p.move_intent = Vector2(0.0, 1.0)
			await _wait(10)
			_world.press_action(RuleAction.Kind.DASH)
			gap = 3
		"throw":
			p.play_throw(Vector3.FORWARD)
			gap = 6
	var sheet := Image.create(SIZE.x * FRAMES, SIZE.y, false, Image.FORMAT_RGB8)
	for i in FRAMES:
		var at := p.global_position + Vector3(0.0, 0.85, 0.0)
		_camera.global_position = at + aside
		_camera.look_at(at)
		await process_frame
		await process_frame
		var shot := root.get_viewport().get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		var from := (shot.get_size() - SIZE) / 2
		sheet.blit_rect(shot, Rect2i(from, SIZE), Vector2i(SIZE.x * i, 0))
		print("%s %d: %s at %s" % [mode, i, p.animation_state(), p.global_position])
		await _wait(gap)
	sheet.save_png(out)
	quit()


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _build() -> void:
	_world = GameWorld.new()
	root.add_child(_world)
	TerrainBuilder.add_box(_world, Vector3i(-9, -1, -30), Vector3i(9, -1, 5), Color("#8fbf74"))
	if "climb" in OS.get_cmdline_user_args():
		TerrainBuilder.add_box(_world, Vector3i(-2, 0, -3), Vector3i(2, 5, -1), Color("#c9a77c"))
	for action: RuleAction.Kind in RuleAction.BASIC:
		_world.ledger.give_player_item(action, false, int(action))
	_world.spawn_player(Vector3(0.5, 0.0, 2.5))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 40.0, 0.0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#a9d3e8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	_camera = Camera3D.new()
	_camera.fov = 45.0
	root.add_child(_camera)
	_camera.make_current()
