extends "res://tools/capture_w2_w3_audit.gd"
## ワールドごとの見た目（docs/world-variety-plan.md の 3）を、ステージの出現地点から撮って比べる。道具は
## capture_w2_w3_audit.gd と同じ（ゲームと同じ入力・瞬間移動しない・1280×720・--fixed-fps 60）:
##   ... --script res://tools/capture_world_looks.gd -- <出力のフォルダ>
## 撮るもの: W1（朝の草原）・W2（火山のふもと）と、まだ見た目を作っていない W3（既定の見た目）。

const STAGES: Array[Array] = [
	["hill_top", "w1-meadow-morning"],
	["bell_valley", "w2-volcano-foothills"],
	["three_bells", "w2-three-bells"],
	["w3_dash_beach", "w3-default-look"],
]


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0] if not args.is_empty() else "docs/images/world-looks"
	DirAccess.make_dir_recursive_absolute(out_dir)
	_clean()
	game = (load("res://scenes/prototype_island.tscn") as PackedScene).instantiate() as GameRoot
	root.add_child(game)
	await _wait(40)
	RenderingServer.render_loop_enabled = false
	await _title()
	await _seconds(1.0)
	for entry in STAGES:
		game.director.enter_stage(String(entry[0]))
		await _wait(20)
		_prelearn()
		await _seconds(3.5)  # 目的の札が大きく出ている間は待つ
		await _cap(String(entry[1]), "%s from the spawn" % entry[0])
	_finish()
