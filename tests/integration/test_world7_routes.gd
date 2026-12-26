extends "res://tests/integration/world7_playthrough.gd"
## ワールド 7「空の頂」を、ひとりで最初から最後まで自動で遊ぶ（通しプレイ。ひとりの道を 2 通りずつ）。
## 操作はプレイヤーと同じ（移動の入力・向き・キー・F・渡す）で、瞬間移動はしない。
## 協力の道は test_world7_coop.gd、関所と詰みの試遊は test_world7_probes.gd。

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


## ひとりの道 1: 西石から W を回収して東石へ貸し直す。二つの板は石が押し続ける。
func test_summit_5_slides_both_stones_onto_the_plates_one_at_a_time() -> void:
	await _enter(World7Finale.SUMMIT_5)
	await _slide_north("west_stone", Vector3(-1.5, 1.0, 7.8), World7Finale.WEST_PLATE)
	await _slide_north("east_stone", Vector3(2.5, 1.0, 7.8), World7Finale.EAST_PLATE)
	assert_eq(
		_block("west_stone").cell(), World7Finale.WEST_PLATE, "west stone stayed on the plate"
	)
	assert_eq(
		_block("east_stone").cell(), World7Finale.EAST_PLATE, "east stone stayed on the plate"
	)
	assert_true(await _wait_door_open("twin_gate"), "both plates down")
	await _back_to(Vector3(0.5, 1.0, 3.6))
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
