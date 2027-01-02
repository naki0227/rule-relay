extends SceneTree
## W/A/S/D を渡すときの向きの矢印（MoveCompass）を、ゲーム本体の画面（HUD 入り）で撮る。描画できる環境で:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver vulkan --resolution 1280x720 \
##     --script res://tools/capture_aim_arrows.gd -- <ステージ> <ブロックの名前> <カメラの向き（度）> out.png
## ブロックから 3 m 離れて立ち、照準をブロックに合わせる。


func _initialize() -> void:
	_capture.call_deferred()


func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	var game := (load("res://scenes/prototype_island.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	game.call(&"start_solo", "zz_capture")
	var director := game.get("director") as PartyDirector
	director.enter_stage(args[0])
	for i in 20:
		await physics_frame
	var w := director.world
	var block := w.blocks[int(w.entity_ids[args[1]])] as RuleBlock
	var moves: Array[RuleAction.Kind] = [
		RuleAction.Kind.FORWARD, RuleAction.Kind.LEFT, RuleAction.Kind.BACK, RuleAction.Kind.RIGHT
	]
	for i in moves.size():
		if w.ledger.hotbar_vessel(i, w.acting_id()) == null:
			w.ledger.give_player_item(moves[i], false, i, w.acting_id())
	for slot in RuleLedger.HOTBAR_SIZE:
		var v := w.ledger.hotbar_vessel(slot, w.acting_id())
		if v != null and w.ledger.token(v.token_id).action == RuleAction.Kind.FORWARD:
			w.select_slot(slot)
	var yaw := deg_to_rad(float(args[2]))
	var back := Vector3.BACK.rotated(Vector3.UP, yaw)
	var right := Vector3.RIGHT.rotated(Vector3.UP, yaw)
	var feet := block.global_position - Vector3.UP * 0.5 + back * 2.2 - right * 0.6
	for i in 40:
		w.player.global_position = feet
		w.player.velocity = Vector3.ZERO
		w.camera_rig.yaw = yaw
		w.camera_rig.pitch = deg_to_rad(-22.0)
		await physics_frame
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(args[3])
	ProgressStore.new().delete("zz_capture")
	quit()
