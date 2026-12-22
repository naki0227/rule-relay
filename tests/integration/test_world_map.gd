extends TestCase
## 洞くつの中で開くワールドの地図（WorldMap。docs/adr/0027）: 丸の並び・状態（クリア済み・あいている・とじている・
## ★・願いの動物・つぎはここ）・キーボード／パッド／マウスで選ぶ・とじている丸は入らない・もどると閉じる。
## 歩いて入ると開いて地図からステージに入る通しは test_first_timer.gd（ゲームの入力）と test_cave_entry.gd。

var _map: WorldMap
var _chosen: PackedStringArray = PackedStringArray()
var _canceled: int = 0


func before_each() -> void:
	InputMap.load_from_project_settings()
	_chosen.clear()
	_canceled = 0
	_map = WorldMap.new()
	tree.root.add_child(_map)
	_map.chosen.connect(func(id: String) -> void: _chosen.append(id))
	_map.canceled.connect(func() -> void: _canceled += 1)
	await tree.process_frame


func after_each() -> void:
	if is_instance_valid(_map):
		_map.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await tree.process_frame


func _w1_after_two() -> Array[WorldMap.Entry]:
	var cleared := PackedStringArray([StageCatalog.INTRO_ID, StageCatalog.RELAY_ID])
	return WorldMap.entries_for(OverworldState.of(cleared, false, false, false), "w1")


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await tree.process_frame


func test_entries_show_cleared_open_locked_hard_wish_animal_and_next() -> void:
	var entries := _w1_after_two()
	assert_eq(entries.size(), 6, "the six W1 stages in order")
	assert_eq(entries[0].label, "1-1")
	assert_true(entries[0].cleared and entries[1].cleared, "two cleared")
	assert_true(entries[2].open and not entries[2].cleared, "1-3 is open")
	assert_true(entries[2].next, "and it is the next one")
	assert_true(entries[2].hard, "1-3 is a hard stage (★)")
	assert_eq(entries[2].species, CampaignPlan.slot("w1_lift_steps").species, "its wish animal")
	assert_false(entries[3].open, "1-4 is locked")
	assert_ne(entries[3].lock_reason, "", "with a reason")
	for e in entries:
		assert_true(WorldCast.MODELS.has(e.species), "%s has an animal model" % e.label)


func test_opening_selects_the_next_stage_and_keys_move_and_choose() -> void:
	_map.open("w1", "はじまりの草原", _w1_after_two())
	await tree.process_frame
	assert_true(_map.is_open())
	assert_eq(_map.selected, 2, "the next stage is picked when the map opens")
	await _press(&"ui_left")
	assert_eq(_map.selected, 1, "← moves left")
	await _press(&"move_right")
	assert_eq(_map.selected, 2, "D (and the left stick) moves right")
	await _press(&"ui_accept")
	assert_eq(_chosen, PackedStringArray(["w1_lift_steps"]), "Enter (and pad A) chooses")
	await _press(&"interact")
	assert_eq(_chosen.size(), 2, "F chooses too")


func test_a_locked_stage_refuses_and_says_why() -> void:
	var entries := _w1_after_two()
	_map.open("w1", "はじまりの草原", entries)
	_map.select_index(3)
	assert_false(_map.confirm(), "a locked stage does not enter")
	assert_true(_chosen.is_empty())
	assert_true(_map._detail_text().contains(entries[3].lock_reason), "the card says why")
	_map.select_index(0)
	assert_true(_map.confirm(), "a cleared stage can be played again")
	assert_eq(_chosen, PackedStringArray([StageCatalog.INTRO_ID]))


func test_the_mouse_picks_a_node_and_escape_steps_back() -> void:
	_map.open("w1", "はじまりの草原", _w1_after_two())
	await tree.process_frame
	var card := _map.get_node("Card") as Control
	var at := card.position + _map.node_center(1) * card.scale.x
	assert_eq(_map.node_at(at), 1, "the second node is under the mouse")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = at
	_map.get_viewport().push_input(click, true)
	await tree.process_frame
	assert_eq(_chosen, PackedStringArray([StageCatalog.RELAY_ID]), "a click chooses the node")
	await _press(&"ui_cancel")
	assert_eq(_canceled, 1, "Esc (and pad B) steps back out")
	assert_false(_map.is_open())


func test_a_vote_in_progress_shows_on_the_map() -> void:
	_map.open("w1", "はじまりの草原", _w1_after_two())
	_map.set_pick({"stage": "w1_lift_steps", "yes": 1, "need": 2})
	assert_true(_map._banner_text().contains("1-3"), _map._banner_text())
	assert_true(_map._banner_text().contains("1 / 2"))
	_map.set_pick({})
	assert_eq(_map._banner_text(), "")


func test_a_later_world_uses_its_own_theme_and_stages() -> void:
	var entries := WorldMap.entries_for(OverworldState.everything(true), "w6")
	_map.open("w6", "霧の峰", entries)
	assert_eq(entries.size(), 4)
	assert_true(entries.all(func(e: WorldMap.Entry) -> bool: return e.cleared), "all cleared")
	assert_eq(_map._style, Biome.style(Biome.Id.SNOW), "the snow theme")
	assert_eq(_map._title_label.text, "霧の峰")
	assert_eq(_map._progress.text, "クリア　4 / 4")
	var final_entries := WorldMap.entries_for(OverworldState.everything(true), "w8")
	_map.open("w8", "空の頂", final_entries)
	assert_eq(final_entries.size(), 3)
	assert_eq(final_entries[-1].stage_id, "w7_summit_6")
	assert_eq(_map._style, Biome.style(Biome.Id.CLOUD_RAINBOW))
	assert_eq(_map._progress.text, "クリア　3 / 3")


## 箱庭（MapIsland）: どのワールドでも、台が画面の丸の真下にあり、選んだ台まで旅人が歩く。
func test_every_world_builds_a_map_island_with_pads_under_the_nodes() -> void:
	for w in CampaignPlan.worlds():
		var entries := WorldMap.entries_for(OverworldState.everything(true), w.id)
		if entries.is_empty():
			continue
		_map.open(w.id, w.display_name, entries)
		var island := _map.make_island()
		tree.root.add_child(island)
		await tree.process_frame
		assert_eq(island.pads.size(), entries.size(), "%s: one pad per stage" % w.id)
		var camera := island.get_child(0) as Camera3D
		for i in entries.size():
			var local := camera.global_transform.affine_inverse() * island.pads[i]
			var at := Vector2(local.x, -local.y) * MapIsland.PIXELS_PER_METER
			at += WorldMap.PICTURE.size * 0.5 + WorldMap.PICTURE.position
			assert_lt(at.distance_to(_map.node_center(i)), 1.0, "%s pad %d" % [w.id, i])
		island.select(0, true)
		var last := entries.size() - 1
		island.select(last)
		for k in 200:
			island._process(0.01)
		var traveler := island.get_node("Traveler") as Node3D
		assert_lt(traveler.position.distance_to(island.stand(last)), 0.01, "walked to the pad")
		island.free()
		_map.close()
