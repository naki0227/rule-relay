extends TestCase
## W1-5をGameRootから開き、キーの押し直し・スティックの中立をPlayerInputに通す。
## 視点の向きと持ち物での装備だけ直接指定。位置・速度・move_intent・接触は操作しない。

const PROFILE := "zz_test_wall_input"
const HANDS := RuleVessel.Part.HANDS

var game: GameRoot
var w: StageWorld
var me: PlayerAvatar
var pad: bool = false


func before_each() -> void:
	_clean()
	game = GameRoot.new()
	tree.root.add_child(game)
	InputMap.load_from_project_settings()
	game.start_solo(PROFILE)
	await wait_physics_frames(10)
	game.director.enter_stage(StageCatalog.HILL_ID)
	await wait_physics_frames(15)
	w = game.director.world
	me = w.player
	assert_eq(w.def.variant.mode(), StageVariant.Mode.SOLO)


func after_each() -> void:
	for key: Key in [KEY_W, KEY_S, KEY_D, KEY_A, KEY_F]:
		_press(key, false)
	InputMode.using_pad = false
	InputMap.load_from_project_settings()
	game.shutdown()
	game.queue_free()
	await tree.process_frame
	_clean()


func _clean() -> void:
	ProgressStore.new().delete(PROFILE)
	for suffix: String in [".json", ".json.tmp"]:
		var path := "user://hints/" + PROFILE + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _press(k: Key, down: bool) -> void:
	if not pad:
		var key := InputEventKey.new()
		key.physical_keycode = k
		key.keycode = k
		key.pressed = down
		Input.parse_input_event(key)
	elif k == KEY_F:
		var button := InputEventJoypadButton.new()
		button.button_index = JOY_BUTTON_X
		button.pressed = down
		Input.parse_input_event(button)
	else:
		var stick := InputEventJoypadMotion.new()
		stick.axis = JOY_AXIS_LEFT_X if k in [KEY_A, KEY_D] else JOY_AXIS_LEFT_Y
		stick.axis_value = (-1.0 if k in [KEY_W, KEY_A] else 1.0) if down else 0.0
		Input.parse_input_event(stick)
	Input.flush_buffered_events()


func _approach(x: float, z: float) -> void:
	_press(KEY_W, true)
	for i in 180:
		var offset := Vector3(x, 0.0, z) - me.global_position
		if Vector2(offset.x, offset.z).length() < 0.15:
			break
		w.camera_rig.yaw = atan2(-offset.x, -offset.z)
		await tree.physics_frame
	_press(KEY_W, false)
	await wait_physics_frames(4)


func _grab() -> void:
	await _approach(-6.5, 3.5)
	_press(KEY_F, true)
	await wait_physics_frames(1)
	_press(KEY_F, false)
	await wait_physics_frames(2)
	for v in carried(w.ledger, me.player_id):
		if v.part == HANDS:
			assert_true(w.ledger_actions.equip(v.id))
	assert_true(me.can(RuleAction.Kind.CLIMB))
	await _approach(-6.5, 1.0)
	w.camera_rig.yaw = 0.0
	_press(KEY_W, true)
	await wait_physics_frames(130)
	assert_true(me.climbing)
	assert_gt(me.global_position.y, 2.5)
	assert_lt(me.global_position.y, 3.6)


func _turn(key: Key, next: Key, frames: int) -> void:
	_press(key, false)
	await wait_physics_frames(5 if pad else 3)
	assert_true(me.climbing, "hold during the change of direction")
	_press(next, true)
	await wait_physics_frames(frames)


func _traverse() -> void:
	await _grab()
	var lip := me.global_position
	await _turn(KEY_W, KEY_S, 17)
	var grip := me.global_position
	assert_lt(grip.y, lip.y - 0.2)
	await _turn(KEY_S, KEY_D, 78)
	var right := me.global_position
	assert_true(me.climbing)
	assert_gt(right.x - grip.x, 5.5)
	assert_lt(absf(right.y - grip.y), 0.15)
	await _turn(KEY_D, KEY_A, 8)
	assert_lt(me.global_position.x, right.x - 0.3)
	await _turn(KEY_A, KEY_W, 120)
	_press(KEY_W, false)
	await wait_physics_frames(6)
	assert_true(me.is_on_floor())
	assert_gt(me.global_position.y, 6.5, "landed on the upper shelf")


func test_wasd_with_fifty_ms_between_keys() -> void:
	await _traverse()


func test_left_stick_with_five_neutral_frames() -> void:
	pad = true
	await _traverse()


func test_letting_go_drops_the_player_and_sideways_alone_cannot_grab() -> void:
	await _grab()
	var lip := me.global_position
	_press(KEY_W, false)
	await wait_physics_frames(18)
	assert_false(me.climbing)
	assert_lt(me.global_position.y, lip.y - 0.1)
	_press(KEY_D, true)
	await wait_physics_frames(3)
	assert_false(me.climbing)


func test_removing_the_gloves_cuts_the_grace_short() -> void:
	await _grab()
	_press(KEY_W, false)
	await wait_physics_frames(3)
	assert_true(me.climbing)
	var gloves := w.ledger.equipped_vessel(HANDS, me.player_id)
	if gloves == null:
		fail("missing gloves")
		return
	assert_true(w.ledger_actions.unequip(gloves.id))
	await tree.physics_frame
	assert_false(me.can(RuleAction.Kind.CLIMB))
	assert_false(me.climbing)


func test_forbidden_right_is_not_a_neutral_turn() -> void:
	await _grab()
	_press(KEY_W, false)
	await wait_physics_frames(3)
	assert_true(me.climbing)
	w.ledger.give_player_item(RuleAction.Kind.RIGHT, true, -1, me.player_id)
	_press(KEY_D, true)
	await wait_physics_frames(2)
	assert_false(me.can(RuleAction.Kind.RIGHT))
	assert_false(me.climbing)
