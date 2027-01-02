extends "res://tests/integration/sky_play.gd"
## 雲の回廊（ソロ）の立体迷路。発射台を連れて歩く道と、木の実と石で渡る道。

const ID := CloudCorridor.ID


## 舟が z に着くまで乗っていく。鐘のそばを通るたびに鳴らす。
func _ride_north(key: String, z: int) -> void:
	var boat := _block(key)
	for i in 4800:
		if boat.cell().z <= z and not boat.is_moving_horizontally():
			break
		if not get_failures().is_empty():
			break
		var ahead := _me().global_position.z + 1.5
		for bell_key: String in ["dock_bell", "south_bell", "middle_bell", "north_bell"]:
			var bell := w.bells_by_key[bell_key]
			if i % 60 == 0 and w._within_touch(bell) and bell.global_position.z < ahead:
				w.interact(bell)
		await tree.physics_frame
	assert_eq(boat.cell().z, z, "the bells carried the boat")
	assert_lt(absf(_me().global_position.z - boat.global_position.z), 0.9, "still aboard")


func _board_at_the_dock(key: String) -> void:
	await _enter(ID)
	assert_eq(_slot_of(JUMP), -1, "no jump on the clouds")
	await _walk_to(_block(key).global_position + Vector3(0, 0.5, 0), 0.2)
	w.interact(w.bells_by_key["dock_bell"])


## 水路の枝の前で「右」を貸し、脇の船着き場でジャンプを拾う。
func _steer_for_the_jump() -> void:
	await _board_at_the_dock("boat_b")
	await _ride_north("boat_b", -4)
	for i in 5:
		await _lend(_block("boat_b"), _slot_of(RIGHT), SHOT)
		await _fire(RIGHT)
	await _pick(Vector3(11.5, 4, -3.5), JUMP)
	# ジャンプがあれば、水路のわきへ上がって歩ける
	await _route([Vector3(7.8, 4, -5.4), Vector3(5.6, 5, -5.6)])


func _to_the_roof() -> void:
	await _route([Vector3(4.5, 5, -6.5), Vector3(2.8, 5, -12.5)])
	await _route([Vector3(2.9, 4, -15.5), Vector3(2.9, 4, -20.5), Vector3(-5.8, 4, -22.2)])
	await _climb_the_hall()


func _climb_the_hall() -> void:
	await _climb_bell_steps(
		"hall_bell", Vector3(-5.5, 4, -24.5), Vector3.RIGHT, 4, Vector3(-3.5, 4, -22.2)
	)
	await _walk_to(Vector3(2.0, 12, -22.6), 0.5)


func _child_up() -> void:
	await _give_creature("cloud_wish", [_slot_of(JUMP), _slot_of(LEFT)])
	assert_true(await _wait_wish("cloud_wish"), "it climbed its lookout")


## 解き方 1: 発射台は北の橋を架けっぱなしにする。南は、子から取り戻したジャンプと石で跳び越える。
func test_leave_the_launcher_and_vault_the_second_gap() -> void:
	await _steer_for_the_jump()
	await _to_the_roof()
	await _child_up()
	await _shove("launcher", RIGHT, 5, Vector3(0, -0.5, 1.6))
	await _shove("launcher", FORWARD, 2, Vector3(1.6, -0.5, 0))
	await _arm("launcher")
	assert_true(await _wait_until_rung("north_bell"), "14 m back, the ball drops on the bell")
	assert_true(await _wait_door("north_bridge", true), "the bridge rose")
	await _walk_to(Vector3(3.5, 12, -22.8), 0.4)
	await _recall_creature("cloud_wish")
	await _route([Vector3(5.5, 12, -18.5), Vector3(5.5, 12, -8.0), Vector3(-3.5, 12, -7.0)])
	await _shove("deck_stone", BACK, 4, Vector3(-1.6, -0.5, 0))
	await _walk_to(_block("deck_stone").global_position + Vector3(-1.6, -0.5, 0), 0.4)
	w.press_action(JUMP)
	await _walk_to(_block("deck_stone").global_position + Vector3(0, 0.5, 0), 0.25)
	assert_true(await _vault_reaches("deck_stone", Vector3(-1.5, 12, 5.6), 6.5), "vaulted")
	await _walk_into_goal()
	assert_true(await _cleared())


## 解き方 2: 北の橋は木の実の 16 秒。そのあいだに発射台ごと渡り、南の橋を架けっぱなしにする。
func test_carry_the_launcher_over_on_one_nut() -> void:
	await _steer_for_the_jump()
	await _to_the_roof()
	await _child_up()
	await _shove("launcher", RIGHT, 8, Vector3(0, -0.5, 1.6))
	await _shove("launcher", BACK, 2, Vector3(-1.6, -0.5, 0))
	await _walk_to(Vector3(3.5, 12, -22.8), 0.4)
	await _lend(_creature("cloud_wish"), _slot_of(THROW), TriggerMode.Kind.NONE)
	assert_true(await _wait_until_rung("north_bell"), "the nut fell onto the bell below")
	await _recall_creature("cloud_wish")
	assert_true(await _wait_door("north_bridge", true), "the bridge rose")
	await _send("launcher", BACK, Vector3i(5, 12, -9))
	await _shove("launcher", LEFT, 3, Vector3(0, -0.5, 1.6))
	await _arm("launcher")
	assert_true(await _wait_door("south_bridge", true), "14 m back again")
	await _route([Vector3(5.5, 12, -3.0), Vector3(5.5, 12, 5.5)])
	await _walk_into_goal()
	assert_true(await _cleared())


## 関所: 北の穴は、発射台を石の代わりにして跳んでも越えられない。
func test_gate_the_north_gap_is_too_wide_even_for_a_vault() -> void:
	await _steer_for_the_jump()
	await _to_the_roof()
	await _shove("launcher", BACK, 2, Vector3(1.6, -0.5, 0))
	await _walk_to(_block("launcher").global_position + Vector3(1.6, -0.5, 0), 0.4)
	w.press_action(JUMP)
	await _walk_to(_block("launcher").global_position + Vector3(0, 0.5, 0), 0.25)
	assert_false(await _vault_reaches("launcher", Vector3(-2.5, 12, -8.0), 7.0), "too wide")


## 関所: 南の穴（幅 5）は、自分のジャンプだけでは越えられない。
func test_gate_the_south_gap_needs_more_than_a_jump() -> void:
	await _steer_for_the_jump()
	await _to_the_roof()
	await _child_up()
	await _walk_to(Vector3(3.5, 12, -22.8), 0.4)
	await _lend(_creature("cloud_wish"), _slot_of(THROW), TriggerMode.Kind.NONE)
	assert_true(await _wait_door("north_bridge", true), "the bridge rose")
	await _recall_creature("cloud_wish")
	await _route([Vector3(5.5, 12, -18.5), Vector3(5.5, 12, -7.0)])
	assert_false(
		await _run_and_jump(Vector3(5.5, 12, -4.0), Vector3(5.5, 12, -0.3), Vector3(5.5, 12, 6.0)),
		"too wide to jump"
	)


## 下の雲へ落ちても、鐘で跳ねる段で広場へ戻れる（ジャンプはまだ無い）。
func test_a_fall_to_the_lowest_cloud_leads_back() -> void:
	await _enter(ID)
	await _route([Vector3(-6.0, 4, 18.3), Vector3(-9.0, 0, 18.6), Vector3(-10.5, 0, 17.0)])
	await _climb_bell_steps("cloud_bell", Vector3(-10.5, 0, 14.5), Vector3.RIGHT, 2)
	await _walk_to(Vector3(-3.0, 4, 15.0))


## 別の舟（西の列）でも、北の広間まで行ける。先に広間を見てから戻ってもよい。
func test_the_west_boat_reaches_the_hall() -> void:
	await _board_at_the_dock("boat_a")
	await _ride_north("boat_a", -14)
	await _route([Vector3(-2.0, 4, -14.5), Vector3(-4.5, 4, -20.0)])


## 関所: 橋はせり上がるが、人を乗せては動かない（下から上の階へは運ばれない）。
func test_gate_nobody_rides_the_bridge_up() -> void:
	await _steer_for_the_jump()
	await _route([Vector3(3.5, 5, -7.0), Vector3(4.4, 5, -9.8)])
	w.interact(w.bells_by_key["north_bell"])
	await wait_physics_frames(200)
	assert_lt(_me().global_position.y, 7.0, "the bridge is not a lift")


## 詰み防止: 発射台を北の穴へ落としても、広間の舟の落ち口へ押しこめば屋上の元の場所へ戻る。
func test_a_dropped_launcher_comes_back_through_the_chute() -> void:
	await _steer_for_the_jump()
	await _to_the_roof()
	await _shove("launcher", RIGHT, 5, Vector3(0, -0.5, 1.6))
	await _shove("launcher", BACK, 3, Vector3(1.6, -0.5, 0))
	await wait_physics_frames(120)
	assert_eq(_block("launcher").cell(), Vector3i(2, 4, -18), "it fell to the hall")
	await _route([Vector3(4.0, 12, -18.5), Vector3(4.0, 5, -16.5), Vector3(2.5, 4, -16.3)])
	await _shove("launcher", LEFT, 1, Vector3(0, -0.5, 1.6))
	await wait_physics_frames(300)
	assert_eq(_block("launcher").cell(), Vector3i(-3, 12, -21), "back on the roof")


## 詰み防止: 橋の途中で落ちて水路のわきに残った発射台も、水路を通せば同じ落ち口へ戻せる。
func test_the_canal_carries_a_stranded_launcher_back() -> void:
	await _steer_for_the_jump()
	await _to_the_roof()
	await _child_up()
	await _shove("launcher", RIGHT, 8, Vector3(0, -0.5, 1.6))
	await _shove("launcher", BACK, 2, Vector3(-1.6, -0.5, 0))
	await _walk_to(Vector3(3.5, 12, -22.8), 0.4)
	await _lend(_creature("cloud_wish"), _slot_of(THROW), TriggerMode.Kind.NONE)
	assert_true(await _wait_until_rung("north_bell"), "the nut rang it")
	await _recall_creature("cloud_wish")
	assert_true(await _wait_door("north_bridge", true), "the bridge rose")
	await _send("launcher", BACK, Vector3i(5, 12, -14))
	assert_true(await _wait_door("north_bridge", false, 1500), "the bell fell silent")
	await wait_physics_frames(120)
	assert_eq(_block("launcher").cell(), Vector3i(5, 5, -14), "stranded beside the canal")
	await _walk_to(Vector3(5.5, 5, -15.2), 0.4)
	await _shove("launcher", LEFT, 4, Vector3(0, -0.5, -1.6))
	await _shove("launcher", FORWARD, 4, Vector3(1.6, 0.5, 0))
	await wait_physics_frames(300)
	assert_eq(_block("launcher").cell(), Vector3i(-3, 12, -21), "back on the roof")


## 詰み防止: 木の実を使いきり、発射台を中央の床に残して自分だけ下へ落ちても、屋上から「前」を投げ渡して
## 北の穴へ落とし、水路から元の場所へ戻せる。戻したら北の鐘をまた鳴らせる。
func test_a_launcher_left_on_the_middle_deck_can_be_called_back() -> void:
	await _steer_for_the_jump()
	await _to_the_roof()
	await _child_up()
	await _shove("launcher", RIGHT, 8, Vector3(0, -0.5, 1.6))
	await _shove("launcher", BACK, 2, Vector3(-1.6, -0.5, 0))
	await _walk_to(Vector3(3.5, 12, -22.8), 0.4)
	await _lend(_creature("cloud_wish"), _slot_of(THROW), TriggerMode.Kind.NONE)
	assert_true(await _wait_until_rung("north_bell"), "the nut rang it")
	await _recall_creature("cloud_wish")
	assert_true(await _wait_door("north_bridge", true), "the bridge rose")
	await _send("launcher", BACK, Vector3i(5, 12, -8))
	assert_eq(_creature("cloud_wish").held_item, "", "the only nut is spent")
	await _route([Vector3(2.8, 5, -12.0)])
	assert_true(await _wait_door("north_bridge", false, 1500), "the bell fell silent")
	await _route([Vector3(2.9, 4, -15.5), Vector3(2.9, 4, -20.5)])
	await _climb_the_hall()
	await _walk_to(Vector3(5.0, 12, -19.5), 0.4)
	for i in 2:
		await _throw_lend(_block("launcher"), _slot_of(FORWARD), SHOT)
		await _fire(FORWARD)
		await wait_physics_frames(60)
	assert_eq(_block("launcher").cell(), Vector3i(5, 5, -10), "it dropped beside the canal")
	await _route([Vector3(3.0, 12, -18.6), Vector3(3.0, 4, -15.5)])
	await _shove("launcher", LEFT, 4, Vector3(0, -0.5, -1.6))
	# 水路のわき（5）から押し、広間（4）に下りて落ち口まで
	await _shove("launcher", FORWARD, 4, Vector3(1.6, 1.5, 0))
	await _shove("launcher", FORWARD, 4, Vector3(1.6, 0.5, 0))
	await wait_physics_frames(300)
	assert_eq(_block("launcher").cell(), Vector3i(-3, 12, -21), "back on the roof")
	await _route([Vector3(2.9, 4, -20.5)])
	await _climb_the_hall()
	await _shove("launcher", RIGHT, 5, Vector3(0, -0.5, 1.6))
	await _shove("launcher", FORWARD, 2, Vector3(1.6, -0.5, 0))
	await _arm("launcher")
	assert_true(await _wait_door("north_bridge", true), "the way is open again")
