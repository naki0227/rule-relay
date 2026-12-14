extends SceneTree
## tools/relay.py の専用ランナー。ライブのプレイヤーには接続しない。

var game: GameRoot
var config: Dictionary
var history: Array[Dictionary] = []
var fault := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var path := OS.get_cmdline_user_args()[0]
	config = JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
	if config.command == "catalog":
		_finish({"stages": _catalog(OverworldState.first_visit())})
		return
	RenderingServer.render_loop_enabled = false
	game = GameRoot.new()
	root.add_child(game)
	var settings := GameSettings.get_current()
	settings.set_scale_step(int(config.scale))
	settings.apply(self)
	var menu := game.get_node("Title") as TitleMenu
	menu._profile.text = str(config.profile)
	await _wait(3)
	for step: String in config.steps:
		await _step(step)
		var state := _state()
		state["step"] = step
		history.append(state)
		if fault != "":
			break
	paused = false
	game.shutdown()
	game.queue_free()
	await process_frame
	_finish({"history": history})


func _finish(result: Dictionary) -> void:
	result["ok"] = fault == ""
	result["error"] = fault
	print("RELAY_RESULT ", JSON.stringify(result))
	quit()


func _catalog(state: OverworldState) -> Array[Dictionary]:
	var stages: Array[Dictionary] = []
	for w in CampaignPlan.worlds():
		for e in WorldMap.entries_for(state, w.id):
			stages.append(
				{
					"id": e.stage_id,
					"label": e.label,
					"title": e.title,
					"world": w.id,
					"open": e.open,
					"reason": e.lock_reason,
					"hard": e.hard
				}
			)
	return stages


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _step(step: String) -> void:
	var parts := step.split(":")
	var op := parts[0]
	var arg := parts[1] if parts.size() > 1 else ""
	var title := game.get_node_or_null("Title") as TitleMenu
	var hud := game.current_hud()
	if op in ["room", "settings", "back", "hub", "intro", "sandbox"] and title == null:
		fault = "requires title: " + step
		return
	if op in ["map", "pause", "look", "expect"] and hud == null:
		fault = "start a game first: " + step
		return
	match op:
		"room":
			title.toggle_room()
		"settings":
			title.open_settings()
		"back":
			title.settings_menu.close()
		"hub":
			game.start_solo(str(config.profile))
		"intro":
			game.start_intro(str(config.profile))
		"sandbox":
			if not CampaignPlan.stage_exists(arg):
				fault = "unknown stage: " + arg
				return
			game.start_solo(str(config.profile))
			game.director.enter_stage(arg)
		"map":
			if game.director.in_stage() or CampaignPlan.world(arg) == null:
				fault = "map requires hub and valid world"
				return
			game.open_world_map(arg)
		"pause":
			if hud.pause_menu.is_open():
				hud.pause_menu.close()
			else:
				hud.pause_menu.open()
		"look":
			if parts.size() != 3 or not arg.is_valid_float() or not parts[2].is_valid_float():
				fault = "look:yaw:pitch in degrees"
				return
			game.director.world.camera_rig.yaw = deg_to_rad(float(arg))
			game.director.world.camera_rig.pitch = deg_to_rad(clampf(float(parts[2]), -70, 30))
		"tap", "hold":
			await _press(parts)
		"wait", "snap":
			await _sample(op, arg)
		"expect":
			if game.director.stage_id != arg:
				fault = "expected " + arg + ", got " + game.director.stage_id
		_:
			fault = "unknown step: " + step
	if op not in ["tap", "hold", "wait", "snap", "expect"]:
		await _wait(3)


func _press(parts: PackedStringArray) -> void:
	var op := parts[0]
	var arg := parts[1] if parts.size() > 1 else ""
	if not InputMap.has_action(arg) or (op == "hold" and parts.size() != 3):
		fault = "unknown input or missing duration: " + ":".join(parts)
		return
	var frames := 1 if op == "tap" else int(parts[2])
	if frames < 1 or frames > 3600:
		fault = "duration must be 1..3600 frames"
		return
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = StringName(arg)
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _wait(frames if pressed else 1)


func _sample(op: String, arg: String) -> void:
	match op:
		"wait":
			if not arg.is_valid_int() or int(arg) < 1 or int(arg) > 3600:
				fault = "duration must be 1..3600 frames"
				return
			await _wait(int(arg))
			return
		"snap":
			if not arg.is_valid_identifier():
				fault = "use an identifier for snap"
				return
			await _wait(15)
			if config.capture != "":
				RenderingServer.render_loop_enabled = true
			await _wait(3)
			if config.capture != "":
				var path := str(config.capture).path_join(arg + ".png")
				if root.get_texture().get_image().save_png(path) != OK:
					fault = "cannot save " + path
				RenderingServer.render_loop_enabled = false
			return


func _state() -> Dictionary:
	var hud := game.current_hud()
	var focus := root.gui_get_focus_owner() as Button
	var state := {"focus": focus.text if focus != null else "", "paused": paused}
	if hud == null:
		var title := game.get_node("Title") as TitleMenu
		state["screen"] = (
			"settings"
			if title.is_settings_open()
			else ("room" if title.is_room_open() else "title")
		)
		return state
	var d := game.director
	var w := d.world
	var pos := w.player.global_position
	state.merge(
		{
			"screen": "world",
			"stage": d.stage_id,
			"position": [pos.x, pos.y, pos.z],
			"grounded": w.player.is_on_floor(),
			"selected": w.selected_slot + 1,
			"hotbar": hud.hotbar_descriptions(),
			"actions": hud.context_actions(),
			"keys": hud.context_keys(),
			"target": hud.context_target_name(),
			"clear": d.last_clear_text,
			"objectives": StageObjectives.describe_all(d.objectives),
			"messages": hud.toasts.messages(),
			"loan_count": d.tracker.abilities_used
		}
	)
	if hud.is_world_map_open():
		state["screen"] = "map"
		var entries := hud.world_map.entries
		if not entries.is_empty():
			var entry := entries[hud.world_map.selected]
			state.merge({"choice": entry.stage_id, "open": entry.open, "lock": entry.lock_reason})
	elif hud.is_inventory_open():
		state["screen"] = "inventory"
		state["bag"] = hud.inventory.bag_vessel_ids()
		state["held"] = hud.inventory.held_vessel_id()
	elif hud.pause_menu.is_open():
		state["screen"] = "pause"
	return state
