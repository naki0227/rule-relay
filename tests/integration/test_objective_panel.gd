extends TestCase
## 画面の目的の一覧（ObjectivePanel。docs/adr/0020）: ステージに入ると大きく出て、少しすると右上の隅へ縮む。
## 目的を見るキー・一時停止のメニューでもう一度大きく出る。メニューの「このステージから出る」でポータルの前へ戻る。
## 広場では出さない。

const PROFILE := "zz_test_objective_panel"
const ROLLING := "w2_rolling_shots"

var game: GameRoot


func before_each() -> void:
	ProgressStore.new().delete(PROFILE)
	InputMap.load_from_project_settings()
	game = GameRoot.new()
	tree.root.add_child(game)
	game.start_solo(PROFILE)
	await wait_physics_frames(5)


func after_each() -> void:
	tree.paused = false
	game.shutdown()
	game.queue_free()
	await tree.process_frame
	ProgressStore.new().delete(PROFILE)


func _panel() -> ObjectivePanel:
	return game.current_hud().get_node("Objectives") as ObjectivePanel


func _wait_seconds(seconds: float) -> void:
	await wait_physics_frames(int(seconds * 60.0))


func test_hidden_in_the_overworld() -> void:
	await wait_physics_frames(3)
	assert_false(_panel().visible, "no objectives in the overworld")
	assert_false(game.current_hud().pause_menu.leave_request.is_valid(), "no leave item there")


func test_entering_a_stage_shows_the_objectives_big_then_in_the_corner() -> void:
	# 目的が 4 つ並ぶ、立体迷路より前の「転がる玉」の配置を、検査用のステージとして開く
	StageCatalog.test_stages["four_objectives"] = OpenIslandsW2.rolling_shots
	StageCatalog.layouts["four_objectives"] = BellLayouts.rolling
	game.director.enter_stage("four_objectives")
	await wait_physics_frames(3)
	StageCatalog.test_stages.erase("four_objectives")
	StageCatalog.layouts.erase("four_objectives")
	var panel := _panel()
	assert_true(panel.visible)
	assert_true(panel.is_big(), "big right after entering")
	assert_eq(panel.lines().size(), 4, str(panel.lines()))
	await _wait_seconds(ObjectivePanel.BIG_SECONDS + 1.2)
	assert_false(panel.is_big(), "shrunk after a few seconds")
	assert_true(panel.is_corner_shown(), "kept small in the corner")
	# 目的を見るキーで、もう一度大きく
	var press := InputEventAction.new()
	press.action = &"show_objectives"
	press.pressed = true
	Input.parse_input_event(press)
	await wait_physics_frames(3)
	assert_true(panel.is_big(), "the key shows them again")


func test_the_pause_menu_shows_them_and_can_leave_the_stage() -> void:
	game.director.enter_stage(ROLLING)
	await wait_physics_frames(3)
	await _wait_seconds(ObjectivePanel.BIG_SECONDS + 1.2)
	var menu := game.current_hud().pause_menu
	menu.open()
	await tree.process_frame
	await tree.process_frame
	assert_true(_panel().is_big(), "shown next to the pause menu")
	assert_true(menu.leave_request.is_valid(), "the leave item is there in a stage")
	menu.choose("leave")
	assert_true(menu.is_open(), "leaving needs a second press")
	var old_input := game.current_input()
	var old_hud := game.current_hud()
	menu.choose("leave")
	assert_false(old_input.can_process(), "retired input cannot aim at a detached camera")
	assert_false(old_hud.can_process(), "retired HUD cannot project detached creatures")
	await wait_physics_frames(5)
	assert_false(tree.paused)
	assert_eq(game.director.stage_id, StageCatalog.HUB_ID, "left the stage")
	var portal := game.director.world.def.overworld.cave(CampaignPlan.slot(ROLLING).world_id)
	var at := game.director.world.player.global_position
	assert_lt(Vector2(at.x - portal.returns[0].x, at.z - portal.returns[0].z).length(), 0.3)


func test_checks_fill_live_on_screen() -> void:
	game.director.enter_stage(ROLLING)
	await wait_physics_frames(3)
	game.director.world.bells_by_key["isle_bell"].ring()
	await wait_physics_frames(3)
	assert_true(_panel().lines().has("[x] 鐘を鳴らす"), str(_panel().lines()))


func test_grand_gate_reports_missing_inputs_live_without_changing_clear_rules() -> void:
	game.director.enter_stage("o1_5")
	await wait_physics_frames(3)
	var panel := _panel()
	var m := MechanismSet.of(game.director.world)
	assert_eq(panel.lines().size(), 2, "the three inputs are not clear conditions")
	assert_true(panel.mechanism_status().contains("西のレバー"))
	assert_true(panel.mechanism_status().contains("東の板"))
	assert_true(panel.mechanism_status().contains("北の時の鐘"))
	m.levers[0].toggle()
	await wait_physics_frames(2)
	assert_false(panel.mechanism_status().contains("西のレバー"))
	assert_true(panel.mechanism_status().contains("東の板"))
	m.levers[0].toggle()
	assert_true(panel.mechanism_status().contains("西のレバー"))
	var elder: Creature = game.director.world.creatures.values()[0]
	var start := elder.global_position
	elder.global_position = Vector3(elder.warp_entry.x + 0.5, start.y, elder.warp_entry.y + 0.5)
	assert_true(panel.mechanism_status().contains("向こうのワープの石を空けよう"))
	elder.global_position = start
	assert_true(panel.mechanism_status().contains("西のレバー"))
