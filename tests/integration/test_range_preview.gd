extends TestCase
## 旧範囲付与は起動せず、円形 UI は二方式だけを選ぶ。

const JUMP_SLOT := 4

var island: PrototypeIsland


func before_each() -> void:
	island = PrototypeIsland.new()
	tree.root.add_child(island)
	await wait_physics_frames(10)
	island.player.global_position = Vector3(4.5, 0.0, -2.5)
	await wait_physics_frames(5)
	island.select_slot(JUMP_SLOT)


func after_each() -> void:
	island.queue_free()
	await tree.process_frame


func test_old_range_preview_is_inactive_and_cannot_lend() -> void:
	var saved := island.ledger.snapshot()
	island.begin_range_preview()
	assert_false(island.is_range_preview_active())
	assert_true(island.update_range_preview(island.row[0]).is_empty())
	assert_eq(
		island.commit_range_preview(island.row[0]), RuleLedger.LendResult.RANGE_LENDING_REMOVED
	)
	assert_eq(island.ledger.snapshot(), saved)
	assert_true(island.promoted.is_empty(), "old command does not change the terrain")


func test_only_two_player_modes_can_be_selected() -> void:
	assert_false(island.set_lend_mode(TriggerMode.Kind.SIGNAL))
	assert_eq(island.lend_mode, TriggerMode.Kind.SINGLE_SHOT)
	assert_true(island.set_lend_mode(TriggerMode.Kind.REPEAT))
	assert_eq(island.lend_mode, TriggerMode.Kind.REPEAT)
	island.cycle_mode()
	assert_eq(island.lend_mode, TriggerMode.Kind.SINGLE_SHOT, "Q: repeat -> single shot")
	island.cycle_mode()
	assert_eq(island.lend_mode, TriggerMode.Kind.REPEAT, "Q: single shot -> repeat")


func test_radial_menu_drag_selects_mode() -> void:
	var menu := RadialMenu.new()
	tree.root.add_child(menu)
	menu.open(TriggerMode.Kind.SINGLE_SHOT)
	menu.drag(Vector2(20, 10))
	assert_eq(menu.picked_index(), -1, "inside the dead zone nothing is picked")
	menu.drag(Vector2(60, 40))
	assert_eq(RadialSelector.MODES[menu.picked_index()], TriggerMode.Kind.REPEAT)
	menu.drag(Vector2(0, -900))
	assert_eq(menu.offset.length(), RadialMenu.MAX_DRAG, "drag is clamped")
	menu.queue_free()
