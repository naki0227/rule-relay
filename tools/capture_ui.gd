extends SceneTree
## 画面（UI）だけを、本物の部品で 1 枚ずつ撮る。
##   … godot --rendering-driver vulkan --resolution 1280x720 \
##       --script res://tools/capture_ui.gd -- <画面> <出力.png>
## 画面: title / friends / settings / map-<ワールド>[-<選ぶ番号>][-new]（new は最初の進み具合。無ければ全部クリアの手前）


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var view := args[0] if not args.is_empty() else "title"
	var out := args[1] if args.size() > 1 else "ui.png"
	if view.begins_with("map-"):
		var parts := view.split("-")
		var back := ColorRect.new()
		back.color = Color("#7fae8a")
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(back)
		var map := WorldMap.new()
		root.add_child(map)
		await process_frame
		var w := CampaignPlan.world(parts[1])
		map.open(parts[1], w.display_name, WorldMap.entries_for(_state(parts), parts[1]))
		if parts.size() > 2 and parts[2].is_valid_int():
			map.select_index(int(parts[2]))
	else:
		var title := TitleMenu.new()
		root.add_child(title)
		await process_frame
		if view == "friends":
			title.toggle_room()
		elif view == "settings":
			title.open_settings()
	await create_timer(1.2).timeout
	for i in 4:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out)
	quit()


## そのワールドの前半だけクリアした進み具合（クリア済み・次・とじている、の 3 つが並ぶ）。
func _state(parts: PackedStringArray) -> OverworldState:
	if parts.has("new"):
		return OverworldState.first_visit()
	var cleared := PackedStringArray()
	for w in CampaignPlan.worlds():
		var slots := CampaignPlan.built_slots(w)
		for s: CampaignPlan.Slot in slots.slice(0, 2 if w.id == parts[1] else slots.size()):
			cleared.append(s.stage_id)
		if w.id == parts[1]:
			break
	return OverworldState.of(cleared, false, false, false)
