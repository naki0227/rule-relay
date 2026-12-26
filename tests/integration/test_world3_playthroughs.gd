extends "res://tests/integration/world_playing.gd"
## ワールド 3「ふわふわ浮島」の新しいステージを、ひとりで最初から最後まで自動で遊ぶ（通しプレイ）。
## どのステージも、ひとりの道を 2 通り通す（協力の道は test_world34_coop.gd、関所と詰みは
## test_world3_probes.gd）。操作はプレイヤーと同じで、瞬間移動しない。部品は world_playing.gd。


func before_each() -> void:
	super()
	director.classic_stages = false


# --- 3-5 谷越えリレー -------------------------------------------------------------


func _relay_goal() -> void:
	await _walk_into_goal(
		[Vector3(-4.5, 0.0, -12.5), Vector3(-4.5, 1.0, -13.5), Vector3(-4.5, 2.0, -15.5)]
	)
	assert_true(await _cleared(), "the lamb is on its rock and everyone is at the goal")


## 道 1: 東の小島の発射台へ「投げる」を投げ渡す → 鐘が鳴り続け、橋が架かったまま → 渡ってひつじに D。
func test_gap_relay_launcher_keeps_the_bridge_up() -> void:
	await _enter(World3Stages.GAP_RELAY_ID)
	assert_false(_door_closed("relay_bridge"), "no bridge yet")
	await _walk_to(Vector3(5.5, 0.0, 0.5), 0.3)
	await _lend_by_throwing(_block("launcher"), _slot_of(THROW))
	assert_true(await _wait_until_rung("bridge_bell"), "the launcher rang the bell")
	assert_true(await _wait_door("relay_bridge", true), "the bridge rose")
	await _walk_to(Vector3(0.0, 0.0, 0.5), 0.3)
	await _walk_to(Vector3(0.0, 0.0, -10.5), 0.35, 400)
	await _walk_to(Vector3(-0.5, 0.0, -13.5), 0.4)
	await _give_creature("lamb", [_slot_of(RIGHT)])
	assert_true(await _wait_wish("lamb"), "the lamb climbed its rock")
	await _relay_goal()


## 道 2: ひつじに D を投げ渡して見張り岩へ上げ、東を向いたら「投げる」を投げ渡す → 木の実で鐘 → 6 秒の橋。
func test_gap_relay_the_lambs_nut_rings_the_bell() -> void:
	await _enter(World3Stages.GAP_RELAY_ID)
	await _walk_to(Vector3(0.0, 0.0, 0.5), 0.3)
	await _give_creature("lamb", [_slot_of(RIGHT)], true)
	assert_true(await _wait_wish("lamb"), "the lamb climbed its rock")
	await _give_creature("lamb", [_slot_of(THROW)], true)
	assert_true(await _wait_until_rung("bridge_bell"), "the lamb's nut rang the bell")
	assert_true(await _wait_door("relay_bridge", true), "the bridge rose")
	await _walk_to(Vector3(0.0, 0.0, -10.5), 0.35, 400)
	await _walk_to(Vector3(-1.5, 0, -11.5))
	await wait_physics_frames(410)
	assert_false(_door_closed("relay_bridge"), "the nut does not sustain the return trip")
	var ids := PackedInt32Array([1])
	var early := w.clear_snapshot(ids, ids)
	early.positions = {1: _goal().get_center()}
	early.grounded = ids
	assert_false(
		w.def.clear_condition.is_met(early), "the lamb and past bell alone do not leave a path"
	)
	w.interact(null)
	assert_true(await _wait_door("relay_bridge", true), "the lever can replace the bell")
	await _relay_goal()
