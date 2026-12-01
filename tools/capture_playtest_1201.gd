extends "res://tools/capture_w2_w3_audit.gd"
## 2026-12-01 の試遊の直し（docs/adr/0024-playtest-1201-fixes.md）を、人の速さの通しで撮る。道具は
## capture_w2_w3_audit.gd と同じ（ゲームと同じ入力・瞬間移動しない・1280×720・--fixed-fps 60）:
##   ... --script res://tools/capture_playtest_1201.gd -- <出力のフォルダ>
## 撮るもの: 方式の印の下のキー（Q・C）。手伝いの生き物の一文と、信号の台を F で取れないことはテストで確かめる
## （test_creature_wishes・test_rule_ledger）。


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0] if not args.is_empty() else "docs/images/playtest-1201"
	DirAccess.make_dir_recursive_absolute(out_dir)
	_clean()
	game = (load("res://scenes/prototype_island.tscn") as PackedScene).instantiate() as GameRoot
	root.add_child(game)
	await _wait(40)
	RenderingServer.render_loop_enabled = false
	await _title()
	await _seconds(1.0)
	game.director.enter_stage("three_bells")
	await _wait(20)
	_prelearn()
	await _seconds(3.5)
	await _cap("mode-badge-keys", "the mode badge shows the keys under its glyphs (Q, C)")
	_finish()
