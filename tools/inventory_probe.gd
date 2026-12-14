extends SceneTree
## 持ち物の位置ずれを、描画の有無にかかわらず同じ入力で測る。通常の記録には触れない。


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var output := args[0] if not args.is_empty() and args[0] != "-" else ""
	if args.size() > 1:
		var settings := GameSettings.get_current()
		settings.set_scale_step(int(args[1]))
		root.content_scale_factor = settings.ui_scale()
	var ledger := RuleLedger.new()
	ledger.register_entity(90, EntityKind.Kind.BLOCK)
	for i in 9:
		var v := ledger.give_player_item(RuleAction.ALL[i], false, i)
		if i < 4:
			ledger.lend(v.id, PackedInt32Array([90]), TriggerMode.Kind.REPEAT)
	for i in 126:
		ledger.give_player_item(RuleAction.ALL[i % RuleAction.ALL.size()], i % 7 == 0)
	var panel := InventoryPanel.new()
	panel.theme = UiTheme.get_theme()
	panel.ledger = ledger
	panel.visible = false
	root.add_child(panel)
	await process_frame
	panel.open()
	var scroll := panel._grid.get_parent() as ScrollContainer
	var samples: Array[Dictionary] = []
	var last := Time.get_ticks_usec()
	for frame in 72:
		var phase := "open"
		var start := Time.get_ticks_usec()
		if frame >= 16:
			phase = "hover"
			var index := (frame / 3) % 25
			panel.hover(panel._grid.entries[index].vessel_id)
		if frame == 28:
			panel.select_vessel(panel._grid.entries[0].vessel_id)
			scroll.scroll_vertical = 420
		if frame == 48:
			panel.pick(panel._grid.entries[35].vessel_id)
		if frame >= 29:
			phase = "refresh" if frame < 48 else "hold"
			if frame % 3 == 0:
				panel.refresh()
		var cost := Time.get_ticks_usec() - start
		await process_frame
		var stamp := Time.get_ticks_usec()
		var rect := panel._book.get_global_rect()
		samples.append(
			{
				"frame": frame,
				"phase": phase,
				"frame_us": stamp - last,
				"action_us": cost,
				"x": rect.position.x,
				"y": rect.position.y,
				"width": rect.size.x,
				"height": rect.size.y,
				"scroll": scroll.scroll_vertical,
				"rows": panel._lent_list.get_child_count(),
				"holding": panel.is_holding(),
				"slot_y": panel._hotbar_slots[0].get_global_rect().position.y
			}
		)
		last = stamp
		if output != "":
			var path := output.path_join("%03d.png" % frame)
			if root.get_texture().get_image().save_png(path) != OK:
				push_error("cannot save " + path)
				quit(2)
				return
			last = Time.get_ticks_usec()
	print("RELAY_RESULT ", JSON.stringify({"samples": samples}))
	panel.queue_free()
	await process_frame
	quit()
