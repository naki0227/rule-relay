extends "res://tests/integration/world7_playthrough.gd"
## ワールド 7「空の頂」を、ひとりで最初から最後まで自動で遊ぶ（通しプレイ。ひとりの道を 2 通りずつ）。
## 操作はプレイヤーと同じ（移動の入力・向き・キー・F・渡す）で、瞬間移動はしない。
## 協力の道は test_world7_coop.gd、関所と詰みの試遊は test_world7_probes.gd。

## 雲の野原から西の尾根を歩いて、ふもとの段へ。
const SUMMIT_1_RIDGE: Array[Vector3] = [
	Vector3(-8.5, 1.0, 2.5),
	Vector3(-13.5, 1.0, 2.5),
	Vector3(-13.5, 1.0, -11.5),
	Vector3(-13.5, 0.0, -13.5),
]

## 塔の段の東の端から、突風の棚を登って上の段へ（重いを持っていれば一気に）。
const SUMMIT_3_LEDGE: Array[Vector3] = [
	Vector3(10.5, 2.0, -9.5),
	Vector3(10.5, 3.0, -11.5),
	Vector3(10.5, 3.0, -18.5),
	Vector3(8.5, 4.0, -18.5),
	Vector3(4.5, 4.0, -18.5),
]

## 頂の扉を抜けて石段を上がる。
const SUMMIT_3_GATE: Array[Vector3] = [
	Vector3(-0.5, 4.0, -22.5), Vector3(-0.5, 5.0, -23.5), Vector3(-0.5, 6.0, -25.5)
]


func before_each() -> void:
	super()
	director.classic_stages = false


# --- 7-1 頂のふもと ------------------------------------------------------------


func _foot_send_box_on_the_wind() -> void:
	await _walk_to(Vector3(-12.5, 0, -15.4))
	await _recall_all_from("wind_box")
	await wait_physics_frames(84)
	assert_eq(_block("wind_box").cell(), Vector3i(-12, 0, -15), "out of the wind while unweighted")
	_lend(_block("wind_box"), _slot_of(BACK), TriggerMode.Kind.SINGLE_SHOT)
	w.press_action(BACK)
	assert_true(await _wait_block_at("wind_box", Vector3i(-7, 0, -14), 900))
	await wait_physics_frames(30)
	assert_true(MechanismSet.of(w).is_source_active("wind_weight"))


func _foot_move_the_other_ballast() -> void:
	await _walk_to(Vector3(4.2, 0, -13.55))
	await wait_physics_frames(22)
	_lend(_block("lee_box"), _slot_of(LEFT), TriggerMode.Kind.SINGLE_SHOT)
	w.press_action(LEFT)
	assert_true(await _wait_block_at("lee_box", Vector3i(2, 0, -16)))
	_lend(_block("lee_box"), _slot_of(BACK), TriggerMode.Kind.SINGLE_SHOT)
	w.press_action(BACK)
	assert_true(await _wait_block_at("lee_box", Vector3i(2, 0, -15)))
	await wait_physics_frames(30)
	assert_true(MechanismSet.of(w).is_source_active("lee_weight"))


func _foot_cross_ballast_span() -> void:
	await _walk_route([Vector3(-7.5, 0, -15.5), Vector3(-7.5, 0, -21.6)])


## ひとりの道 1: 風船（浮く）で追い風の通り道を渡り、生き物に「投げる」を投げ渡して鐘、窪みのブロックで台へ。
func test_summit_1_float_on_the_tailwind_and_the_creature() -> void:
	await _enter(World7Stages.SUMMIT_1)
	await _pick_to_hotbar(Vector3(4.5, 1.0, 4.5), FLOAT)
	assert_true(
		await _run_and_jump(
			Vector3(0.5, 1.0, 3.5), Vector3(0.5, 1.0, 0.3), Vector3(0.5, 0.0, -14.5)
		),
		"glided over the sky gap on the tailwind"
	)
	await _foot_move_the_other_ballast()
	# Leave room between the boulder and the gap while walking to the restored span.
	await _walk_to(Vector3(-7.5, 0, -13.2))
	await _foot_cross_ballast_span()
	await _walk_to(Vector3(-1.5, 0.0, -21.5))
	await _lend_by_throwing(_creature("foot_creature"), _slot_of(THROW))
	assert_true(await _wait_until_rung("foot_bell"), "the creature's nut rang the bell")
	await _lift_up("foot_lift", Vector3(3.5, 0.0, -22.5), Vector3(2.5, 2.0, -26.5))
	await _walk_into_goal()
	assert_true(await _cleared(), "the bell and everyone at the goal")


## ひとりの道 2: おもり（重い）を持って西の尾根の横風を歩いて渡り、窪みのブロックで台へ上がって鐘に触る。
func test_summit_1_heavy_over_the_windy_ridge() -> void:
	await _enter(World7Stages.SUMMIT_1)
	await _pick_to_hotbar(Vector3(-5.5, 1.0, 5.5), HEAVY)
	await _walk_route(SUMMIT_1_RIDGE)
	await _foot_send_box_on_the_wind()
	await _foot_cross_ballast_span()
	await _lift_up("foot_lift", Vector3(3.5, 0.0, -22.5), Vector3(2.5, 2.0, -26.5))
	await _ring("foot_bell")
	await _walk_into_goal()
	assert_true(await _cleared(), "the bell and everyone at the goal")


## ひとりの道 3（おもり無し）: 横風のやむ間に尾根を進み、途中の岩の張り出しで次のやむ間を待つ。
func test_summit_1_ridge_between_the_gusts() -> void:
	await _enter(World7Stages.SUMMIT_1)
	await _walk_route([Vector3(-8.5, 1.0, 2.5), Vector3(-13.5, 1.0, 2.5), Vector3(-13.5, 1.0, 0.5)])
	await _wait_for_calm(2)
	await _walk_route([Vector3(-13.5, 1.0, -4.5), Vector3(-14.5, 1.0, -5.5)])
	await _wait_for_calm(1)
	await _walk_route([Vector3(-13.5, 1.0, -7.5), Vector3(-13.5, 0.0, -13.5)])
	assert_gt(_me().global_position.y, -0.5, "made it over the ridge on foot")
	await _foot_send_box_on_the_wind()
	await _foot_cross_ballast_span()
	await _lift_up("foot_lift", Vector3(3.5, 0.0, -22.5), Vector3(2.5, 2.0, -26.5))
	await _ring("foot_bell")
	await _walk_into_goal()
	assert_true(await _cleared(), "the bell and everyone at the goal")


## 以前の西端コース。風も橋も触らず本人は渡れるが、資材の通り道はできない。
func test_summit_1_old_west_edge_crossing_does_not_clear_without_the_ballast() -> void:
	await _enter(World7Stages.SUMMIT_1)
	await _walk_route([Vector3(-8.5, 1, 2.5), Vector3(-13.83, 1, 2.5), Vector3(-14.08, 1, 0.5)])
	await _walk_to(Vector3(-14.09, 1, -5.5), 0.16)
	await _walk_to(Vector3(-15.48, 1, -5.75), 0.20)
	assert_true(
		await _run_and_jump(
			Vector3(-15.48, 1, -5.85), Vector3(-15.48, 1, -6.95), Vector3(-15.48, 0, -12.05), 165
		),
		"old outer ridge still reaches the landing"
	)
	assert_true(
		await _run_and_jump(
			Vector3(-10.5, 0, -14.95), Vector3(-10.5, 0, -16.035), Vector3(-10.5, 0, -21.0), 160
		),
		"strong movement may cross the span without restoring it"
	)
	await _walk_to(Vector3(-3.5, 0, -21.4), 0.34)
	await _walk_to(Vector3(-3.5, 1, -22.48), 0.30)
	await wait_physics_frames(36)
	assert_true(_me().is_on_floor(), "settled on the old static step")
	var on_top := await _run_and_jump(
		Vector3(-3.5, 1, -22.5), Vector3(-3.5, 1, -22.92), Vector3(-3.5, 2, -25.75), 160
	)
	if not on_top:
		on_top = await _try_walk_to(Vector3(-3.5, 2, -25.5), 0.3, 170)
	assert_true(on_top, "old static step can still bypass the lift")
	await _ring("foot_bell")
	await _walk_into_goal()
	assert_true(w.activated.has("foot_bell"))
	assert_false(MechanismSet.of(w).is_source_active("wind_weight"))
	assert_false(MechanismSet.of(w).is_source_active("lee_weight"))
	assert_false(await _cleared(75), "a player at the exit is not a supported bridge")


# --- 7-2 雲の階段 --------------------------------------------------------------


## ひとりの道 1: ダッシュと風船を拾い、跳んで頂点で空中ダッシュ、浮いて谷を越える。窪みのブロックで頂の島へ。
func test_summit_2_dash_then_float_over_the_gap() -> void:
	await _enter(World7Stages.SUMMIT_2)
	var dash_slot := await _pick_to_hotbar(Vector3(3.5, 1.0, 5.5), DASH)
	await _pick_to_hotbar(Vector3(1.5, 1.0, 2.5), FLOAT)
	assert_true(
		await _dash_glide(Vector3(0.5, 1.0, 3.5), 0.3, Vector3(0.5, 0.0, -14.5), dash_slot),
		"dash at the top of the jump, then float down onto the middle isle"
	)
	var ids := PackedInt32Array([1])
	var early := w.clear_snapshot(ids, ids)
	early.positions = {1: _goal().get_center()}
	early.grounded = ids
	early.activated = PackedStringArray(["cloud_bell"])
	assert_false(w.def.clear_condition.is_met(early), "flight and bell alone leave a missing span")
	_lend(_block("cloud_box"), _slot_of(RIGHT), TriggerMode.Kind.SINGLE_SHOT)
	w.press_action(RIGHT)
	assert_true(await _wait_block_at("cloud_box", Vector3i(2, 0, -14)))
	await wait_physics_frames(35)
	await _walk_to(Vector3(0.5, 0, -19.5))
	await _lift_up("cloud_lift", Vector3(1.5, 0.0, -20.5), Vector3(0.5, 2.0, -24.5))
	await _ring("cloud_bell")
	await _walk_into_goal()
	assert_true(await _cleared(), "the bell and everyone at the goal")


## ひとりの道 2: 生き物に移動とジャンプを渡して小山の板に乗せ、開いた扉の奥のワープの石で中の島へ。
func test_summit_2_creature_holds_the_gate_for_the_warp() -> void:
	await _enter(World7Stages.SUMMIT_2)
	var critter := _creature("knoll_creature")
	await _walk_to(Vector3(-2.5, 1.0, 5.5))
	_lend(critter, _slot_of(RIGHT), TriggerMode.Kind.NONE)
	_lend(critter, _slot_of(JUMP), TriggerMode.Kind.NONE)
	assert_true(
		await _wait_creature_in("knoll_creature", AABB(Vector3(-5, 1.9, 6), Vector3(1, 1, 1))),
		"the creature hopped onto the knoll"
	)
	assert_true(await _wait_door_open("nook_gate"), "its weight opens the gate")
	await _walk_to(Vector3(-3.5, 1.0, 5.0))
	await _recall_creature("knoll_creature")
	assert_true(w.ledger.player_can(JUMP, _me().player_id), "my jump is back")
	await wait_physics_frames(30)
	assert_true(await _wait_door_open("nook_gate"), "the creature stays on the plate")
	await _walk_to(Vector3(-5.5, 1.0, 3.5))
	await _walk_to(Vector3(-7.5, 1.0, 3.5))
	assert_true(
		await _step_onto_warp(Vector3(-8.5, 1.0, 3.5), Vector3(-5.5, 0.0, -13.5)),
		"warped to the middle isle"
	)
	await _walk_to(Vector3(-4.5, 0.0, -14.5))
	await _walk_to(Vector3(-0.5, 0, -14.5))
	await _walk_to(Vector3(-0.5, 0, -19.5))
	await _lift_up("cloud_lift", Vector3(1.5, 0.0, -20.5), Vector3(0.5, 2.0, -24.5))
	await _ring("cloud_bell")
	await _walk_into_goal()
	assert_true(await _cleared(), "the bell and everyone at the goal")


# --- 7-3 風と札の塔 ------------------------------------------------------------


## ひとりの道 1: 木箱の重いを回収して風に運ばせ、板の上で重いを渡し直して扉を開ける。扉の内側から重いを取り戻し、
## 突風の棚を流されずに登る。頂の扉は、生き物に「投げる」を投げ渡して時の鐘を鳴らしてもらう。
func test_summit_3_crate_on_the_wind_heavy_ledge_and_the_creature() -> void:
	await _enter(World7Stages.SUMMIT_3)
	await _walk_route(
		[Vector3(-7.5, 0.0, 1.5), Vector3(-10.5, 0.0, -1.5), Vector3(-17.5, 0.0, -1.5)]
	)
	await _recall_all_from("crate")
	assert_true(
		await _wait_block_at("crate", World7Stages.CRATE_PLATE), "the wind carried the crate"
	)
	assert_lt(_door_open_amount("stair_gate"), 0.05, "the crate alone is too light")
	await _walk_route([Vector3(-9.5, 0.0, -1.5), Vector3(-6.5, 0.0, 0.5)])
	_lend(_block("crate"), _bag_to_hotbar(HEAVY), TriggerMode.Kind.NONE)
	assert_true(await _wait_door_open("stair_gate"), "the heavy crate opens the stair gate")
	await _walk_route([Vector3(-6.5, 0.0, -1.5), Vector3(-6.5, 1.0, -2.6)])
	await _recall_all_from("crate")
	await _walk_to(Vector3(-6.5, 2.0, -4.5))
	assert_ne(_slot_of(HEAVY), -1, "carrying the heavy weight")
	await _walk_to(Vector3(3.5, 2, -5.5))
	await _walk_to(Vector3(3.5, 2, -8.5))
	await _walk_route(SUMMIT_3_LEDGE)
	await _walk_to(Vector3(-0.5, 4.0, -21.5))
	await _lend_by_throwing(_creature("chime_creature"), _slot_of(THROW))
	assert_true(await _wait_until_rung("summit_chime"), "the creature's nut rang the chime")
	assert_true(await _wait_door_open("summit_gate"), "the chime opens the summit gate")
	await _walk_route(SUMMIT_3_GATE)
	await _walk_into_goal()
	assert_true(await _cleared(), "the chime and everyone at the goal")


## ひとりの道 2: 札付きの台の札を手放して乗り、突風のやむ間に棚を登り、自分で時の鐘を鳴らして扉まで走る。
func test_summit_3_signed_lift_gust_timing_and_a_run_to_the_gate() -> void:
	await _enter(World7Stages.SUMMIT_3)
	await _walk_to(Vector3(4.5, 0.0, 0.8))
	w.interact(_block("signed_lift"))
	await wait_physics_frames(2)
	assert_true(w.ledger.player_prohibited(JUMP, _me().player_id), "the sign is on me")
	_hand_off_ban(JUMP, w.terrain_target(Vector3i(6, -1, 2)))
	await _lift_up("signed_lift", Vector3(4.5, 0.0, 0.8), Vector3(4.5, 2.0, -2.5))
	await _walk_to(Vector3(4.5, 2, -8.5))
	await _walk_to(Vector3(10.5, 2.0, -9.5))
	await _wait_for_calm(1)
	await _walk_route([Vector3(10.5, 3.0, -11.5), Vector3(10.5, 3.0, -14.5)])
	await _wait_for_calm(2)
	await _walk_route([Vector3(10.5, 3.0, -18.5), Vector3(8.5, 4.0, -18.5)])
	assert_gt(_me().global_position.y, 3.5, "up on the upper step")
	await _ring("summit_chime")
	await _walk_route(SUMMIT_3_GATE)
	assert_gt(_me().global_position.y, 5.5, "ran through the gate while the chime rang")
	await _walk_into_goal()
	assert_true(await _cleared(), "the chime and everyone at the goal")


# --- 7-4 流れの上の鐘 ----------------------------------------------------------


func _summit_4_use_bank_mooring() -> void:
	await _walk_to(Vector3(15.5, 1, -13.5))
	for step: Array in [
		[LEFT, Vector3i(13, 1, -13)],
		[LEFT, Vector3i(12, 1, -13)],
		[FORWARD, Vector3i(12, 1, -14)],
		[FORWARD, Vector3i(12, 1, -15)],
	]:
		_lend(_block("dock_box"), _slot_of(step[0]), TriggerMode.Kind.SINGLE_SHOT)
		w.press_action(step[0])
		assert_true(await _wait_block_at("dock_box", step[1]))
		if step[0] == LEFT:
			await _walk_to(Vector3(14.6, 1, -12.6))
	await wait_physics_frames(35)
	assert_true(MechanismSet.of(w).is_source_active("dock_board"))


## 北の岸から窪みのブロックで高台へ上がり、ゴールへ。
func _summit_4_north_bank_to_goal(from: Vector3, wall := false) -> void:
	await _walk_route([from, Vector3(1.5, 1.0, -14.8), Vector3(1.5, 1.0, -19.5)])
	await _lift_up("terrace_lift", Vector3(1.5, 1.0, -18.5), Vector3(0.5, 3.0, -21.5))
	if wall:
		await _pick_and_wear(Vector3(5.5, 3, -22.5), RuleVessel.Part.HANDS)
		await _river_overhang()
	else:
		await _walk_to(Vector3(-3.0, 3, -22.5))
		await _recall_all_from("throat_spring")
		assert_eq(w.ledger.ability_count(JUMP, _me().player_id), 2)
		await _river_switchback()
	await _walk_into_goal()
	assert_true(await _cleared(), "the river bell and everyone at the goal")


## ひとりの道 1: 生き物に「投げる」を投げ渡して鐘を鳴らし、風船を持って川に入り、浮いて船着き場まで流される。
func test_summit_4_creature_rings_and_the_float_drifts_to_the_landing() -> void:
	await _enter(World7Finale.SUMMIT_4)
	await _walk_to(Vector3(0.5, 1.0, 1.0))
	await _lend_by_throwing(_creature("river_creature"), _slot_of(THROW))
	assert_true(await _wait_until_rung("river_bell"), "the creature's nut rang the river bell")
	await _pick_to_hotbar(Vector3(-4.5, 1.0, 5.5), FLOAT)
	await _walk_to(Vector3(6.5, 1.0, 0.5))
	assert_true(
		await _drift_until(14.4, Vector3(17.2, 1.0, -0.6)),
		"floated down to the landing and hopped out"
	)
	await _walk_to(Vector3(17.5, 1, -12.5))
	await _summit_4_use_bank_mooring()
	await _summit_4_north_bank_to_goal(Vector3(13.5, 1.0, -12.5), true)


## ひとりの道 2: 足ひれで小島へ泳いで上がって鐘に触り、北の岸へ泳ぐ。
func test_summit_4_swim_to_the_islet_and_across() -> void:
	await _enter(World7Finale.SUMMIT_4)
	await _pick_to_hotbar(Vector3(6.5, 1.0, 4.5), SWIM)
	await _walk_to(Vector3(-4.5, 1.0, 0.5))
	assert_true(await _swim_to(Vector3(0.0, 1.0, -4.0)), "swam onto the islet")
	await _ring("river_bell")
	await _walk_to(Vector3(-0.5, 1.0, -7.5))
	assert_true(await _swim_to(Vector3(4.5, 1.0, -12.5)), "swam over to the north bank")
	await _walk_to(Vector3(15.5, 1, -12.5))
	await _summit_4_use_bank_mooring()
	await _summit_4_north_bank_to_goal(Vector3(13.5, 1.0, -12.5))


## ひとりの道 3: 筏に乗って W を単発で渡し、川へ押し出して船着き場まで流される（鐘は生き物で）。
func test_summit_4_raft_ride_to_the_landing() -> void:
	await _enter(World7Finale.SUMMIT_4)
	await _walk_to(Vector3(0.5, 1.0, 1.0))
	await _lend_by_throwing(_creature("river_creature"), _slot_of(THROW))
	assert_true(await _wait_until_rung("river_bell"), "the creature's nut rang the river bell")
	var raft := _block("raft")
	await _walk_to(Vector3(-6.5, 1.0, 0.6), 0.22)
	# Aim at the side of the raft while on the shore. W is now lent, but S still boards it.
	_lend(raft, _slot_of(FORWARD), TriggerMode.Kind.SINGLE_SHOT)
	w.press_action(JUMP)
	await _back_to(raft.global_position, 0.25, 180)
	await wait_physics_frames(32)
	assert_gt(_me().global_position.y, 1.8, "boarded with W still lent")
	w.press_action(FORWARD)
	assert_true(
		await _wait_block_at("raft", Vector3i(15, 0, -1), 2400), "the current took the raft"
	)
	assert_gt(_me().global_position.y, 0.6, "rode it all the way")
	await _walk_to(Vector3(17.2, 1, -0.65))
	for row: int in [-2, -3]:
		# Once alongside the dock, steer from the dry bank instead of clicking beneath the rider.
		await _walk_to(Vector3(16.7, 1, float(row) + 1.45))
		await wait_physics_frames(20)
		_lend(raft, _slot_of(FORWARD), TriggerMode.Kind.SINGLE_SHOT)
		w.press_action(FORWARD)
		assert_true(await _wait_block_at("raft", Vector3i(15, 0, row)))
	await wait_physics_frames(40)
	assert_true(MechanismSet.of(w).is_source_active("raft_moor"))
	assert_false(MechanismSet.of(w).is_source_active("dock_board"))
	await _walk_to(Vector3(17.5, 1.0, -3.5))
	await _summit_4_north_bank_to_goal(Vector3(17.5, 1.0, -12.5))


## 以前の川コース。道具なしの二段跳びと手で鐘は今も可能。北岸だけでは橋は沈んだまま。
func test_summit_4_old_dry_jumps_and_manual_bell_without_mooring() -> void:
	await _enter(World7Finale.SUMMIT_4)
	assert_true(
		await _run_and_jump(
			Vector3(-0.66, 1, 1.3), Vector3(-0.66, 1, 0.19), Vector3(-0.66, 1, -3.85), 160
		)
	)
	await _ring("river_bell")
	assert_true(
		await _run_and_jump(
			Vector3(-0.66, 1, -7.0), Vector3(-0.66, 1, -7.8), Vector3(-0.66, 1, -12.55), 160
		)
	)
	assert_true(w.activated.has("river_bell"))
	assert_false(MechanismSet.of(w).is_source_active("raft_moor"))
	assert_false(MechanismSet.of(w).is_source_active("dock_board"))
	assert_gt(_door_open_amount("sluice_path"), 0.95, "bell did not raise the sluice")
	await _walk_to(Vector3(4.5, 1, -14.8))
	assert_false(
		await _try_walk_to(Vector3(4.5, 1, -17.6), 0.25, 155), "the former walk ends at the new gap"
	)
	assert_false(await _cleared(75))


# --- 7-5 みんなの橋 ------------------------------------------------------------


## 囲いの扉（x）を抜けてワープの石で北の島へ渡り、窪みのブロックで高台、鐘、ゴール。
func _summit_5_through_the_cage(door_x: float) -> void:
	await _walk_route(
		[Vector3(door_x, 1.0, -1.5), Vector3(door_x, 1.0, -4.5), Vector3(0.5, 1.0, -5.5)]
	)
	assert_true(
		await _step_onto_warp(Vector3(0.5, 1.0, -6.5), Vector3(0.5, 1.0, -21.5)), "warped north"
	)
	await _walk_to(Vector3(1.5, 1.0, -24.5))
	await _lift_up("isle_lift", Vector3(1.5, 1.0, -28.5), Vector3(0.5, 3.0, -31.5))
	await _ring("bridge_bell")
	await _walk_into_goal()
	assert_true(await _cleared(), "the bridge bell and everyone at the goal")


## ゴールまで飛べても足場の支えが無ければ終わらない。片側だけの支持も未完成。
func test_summit_5_bell_and_arrival_without_a_supported_link_are_not_enough() -> void:
	await _enter(World7Finale.SUMMIT_5)
	var ids := PackedInt32Array([1])
	var snap := w.clear_snapshot(ids, ids)
	snap.positions = {1: w.def.clear_condition.goal_area().get_center()}
	snap.grounded = ids
	snap.activated = PackedStringArray(["bridge_bell"])
	assert_false(w.def.clear_condition.is_met(snap))
	await _slide_north("east_stone", Vector3(2.5, 1.0, 7.8), World7Finale.EAST_PLATE)
	await wait_physics_frames(10)
	snap.supported = w.clear_snapshot(ids, ids).supported
	assert_eq((snap.supported as PackedStringArray).size(), 1)
	assert_false(w.def.clear_condition.is_met(snap))


## ひとりの道 1: 2 つの石に範囲で W を繰り返しで渡し、2 枚の板に一度に乗せる（二つ板の扉）。
func test_summit_5_range_slides_both_stones_onto_the_plates() -> void:
	await _enter(World7Finale.SUMMIT_5)
	await _walk_to(Vector3(0.5, 1.0, 7.8), 0.3)
	w.select_slot(_slot_of(FORWARD))
	w.set_lend_mode(TriggerMode.Kind.REPEAT)
	assert_eq(w.lend_to(_block("west_stone"), true), RuleLedger.LendResult.OK, "range lend")
	assert_true(await _wait_block_at("west_stone", World7Finale.WEST_PLATE), "west stone slid")
	assert_true(await _wait_block_at("east_stone", World7Finale.EAST_PLATE), "east stone slid")
	assert_true(await _wait_door_open("twin_gate"), "both plates down")
	await _back_to(Vector3(0.5, 1.0, 3.6))
	for i in 120:
		if w.ledger.player_can(FORWARD, _me().player_id):
			break
		if i % 10 == 0:
			w.interact(_block("west_stone"))
		await tree.physics_frame
	assert_true(w.ledger.player_can(FORWARD, _me().player_id), "my W is back")
	await _summit_5_through_the_cage(-0.5)


## ひとりの道 2: 生き物を小山の板に乗せ、東の石だけを東の板へすべらせる（小山の扉）。
func test_summit_5_creature_on_the_knoll_and_one_stone() -> void:
	await _enter(World7Finale.SUMMIT_5)
	var critter := _creature("knoll_creature")
	await _walk_to(Vector3(-4.5, 1.0, 3.5))
	_lend(critter, _slot_of(RIGHT), TriggerMode.Kind.NONE)
	_lend(critter, _slot_of(JUMP), TriggerMode.Kind.NONE)
	assert_true(
		await _wait_creature_in("knoll_creature", AABB(Vector3(-7, 1.9, 1), Vector3(1, 1, 1))),
		"the creature hopped onto the knoll"
	)
	await _recall_creature("knoll_creature")
	await _slide_north("east_stone", Vector3(2.5, 1.0, 7.8), World7Finale.EAST_PLATE)
	assert_true(await _wait_door_open("knoll_gate"), "the knoll and the east plate are down")
	assert_lt(_door_open_amount("twin_gate"), 0.05, "the twin gate stays shut")
	await _summit_5_through_the_cage(0.5)
