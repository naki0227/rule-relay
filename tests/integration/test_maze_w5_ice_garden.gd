extends "res://tests/integration/maze_play.gd"
## 氷の庭（5-4・ソロ）の立体迷路。札を付け替えて二つの石をすべらせる道と、石を岸へ跳び上げて運ぶ道を、
## 操作だけで通す。力は岸から投げて貸す。

const SIGNED := "ice_stone"
const PLAIN := "second_slider"
const TOWER := Vector3(0.5, 0, -15.5)
const TURN := 42.35


func _down_to_the_cellar() -> void:
	await _enter(World5Stages.ICE_ID)
	await _route([Vector3(0.5, 18, 22.0), Vector3(0.5, 18, 14.5), Vector3(-17.5, 18, 14.8)])
	await _route([Vector3(-17.5, 18, 17.0)])
	await _route([Vector3(-17.5, 10, 0.5), Vector3(-12.5, 10, 0.5), Vector3(-12.5, 10, -20.5)])
	await _route([Vector3(-17.5, 10, -20.5), Vector3(-17.5, 1, 0.0), Vector3(-7.5, 1, 0.5)])


## 岸から石へ力を投げ、氷のマス（0〜10）の at に止まるまで待つ。
func _slide_until(key: String, action: RuleAction.Kind, at: Vector2i) -> void:
	var cell := Vector3i(at.x - 5, 0, at.y - 5)
	await _throw_lend(_block(key), _slot_of(action), SHOT)
	w.press_action(action)
	for i in 300:
		if _block(key).cell() == cell and not _block(key).is_moving_horizontally():
			break
		await tree.physics_frame
	await wait_physics_frames(20)
	assert_eq(_block(key).cell(), cell, "%s slid" % key)


func _swap_the_sign(from: String, to: String) -> void:
	await _walk_to_the_bank_by(from)
	await _take_sign(from)
	await _throw_lend(_block(to), _ban_slot(RIGHT), TriggerMode.Kind.NONE)
	assert_false(w.ledger.player_prohibited(RIGHT, _me().player_id))


## 岸づたいに、石へ手の届く所へ行く。
func _walk_to_the_bank_by(key: String) -> void:
	var at := _block(key).global_position
	if _me().global_position.z < 6.5:
		await _walk_to(Vector3(-7.5, 1, 7.5))
	await _walk_to(Vector3(clampf(at.x, -7.0, 8.0), 1, 7.5))


func _up_the_tower() -> void:
	assert_true(await _wait_door("frost_gate", false), "both plates are down")
	if _me().global_position.z > 0.0:
		await _route([Vector3(-7.5, 1, 7.5), Vector3(-7.5, 1, -7.5)])
	await _walk_to(Vector3(0.5, 1, -7.8))
	await _walk_to(Vector3(0.5, 1, -12.0))
	await _climb_spiral(TOWER, 3.0, 90.0 + TURN, TURN, Vector2i(2, 8))
	await _route([Vector3(5.5, 8, -14.5), Vector3(12.5, 8, -14.5), Vector3(12.5, 8, 4.0)])
	await _ring("ice_bell")
	await _route([Vector3(12.5, 8, 4.0), Vector3(12.5, 8, -14.5), Vector3(5.5, 8, -14.5)])
	await _climb_spiral(TOWER, 3.0, 90.0 + TURN * 7, TURN, Vector2i(8, 18))
	await _walk_to(Vector3(0.5, 18, -11.0))
	await _walk_into_goal()
	assert_true(await _cleared())


func test_each_stone_stops_the_other() -> void:
	await _down_to_the_cellar()
	await _slide_until(SIGNED, BACK, Vector2i(1, 10))
	await _slide_until(PLAIN, BACK, Vector2i(5, 10))
	await _swap_the_sign(SIGNED, PLAIN)
	await _slide_until(SIGNED, RIGHT, Vector2i(4, 10))
	await _slide_until(SIGNED, FORWARD, Vector2i(4, 5))
	await _swap_the_sign(PLAIN, SIGNED)
	await _slide_until(PLAIN, RIGHT, Vector2i(10, 10))
	await _slide_until(PLAIN, FORWARD, Vector2i(10, 7))
	await _slide_until(PLAIN, LEFT, Vector2i(8, 7))
	await _slide_until(PLAIN, FORWARD, Vector2i(8, 6))
	await _up_the_tower()


## 氷を使わない道: 石を北の岸へ跳び上げ、岸の上で列をそろえてから、板のある列へ落とす。
func test_lift_the_stones_onto_the_bank() -> void:
	await _down_to_the_cellar()
	await _route([Vector3(-7.5, 1, -7.5), Vector3(0.5, 1, -7.6)])
	await _onto_the_north_bank(PLAIN)
	await _shove(PLAIN, RIGHT, 3, Vector3(0.0, -0.5, -1.5))
	await _push_block(PLAIN, BACK)
	await _until_still(PLAIN, Vector3i(3, 0, -5))
	await _slide_until(PLAIN, BACK, Vector2i(8, 6))
	assert_true(_door_closed("frost_gate"), "one plate is not enough")
	await _walk_to(Vector3(-3.5, 1, -7.6))
	await _onto_the_north_bank(SIGNED)
	await _take_sign(SIGNED)
	await _throw_lend(_block(PLAIN), _ban_slot(RIGHT), TriggerMode.Kind.NONE)
	await _shove(SIGNED, RIGHT, 3, Vector3(0.0, -0.5, -1.5))
	await _push_block(SIGNED, BACK)
	await _until_still(SIGNED, Vector3i(-1, 0, -5))
	await _slide_until(SIGNED, BACK, Vector2i(4, 5))
	await _up_the_tower()


func _onto_the_north_bank(key: String) -> void:
	await _throw_lend(_block(key), _slot_of(FORWARD), SHOT)
	await _fire(FORWARD)
	await _until_still(key, Vector3i(_block(key).cell().x, 0, -5))
	await _hop_block(key, FORWARD)
	assert_eq(_block(key).cell().y, 1, "%s is on the bank" % key)


func _until_still(key: String, cell: Vector3i) -> void:
	for i in 240:
		if _block(key).cell() == cell and not _block(key).is_moving_horizontally():
			break
		await tree.physics_frame
	await wait_physics_frames(20)
	assert_eq(_block(key).cell(), cell)


## 関所: 岸へ上げた石に乗って跳ねても、東の廊下の窓（敷居の上は 9 m）には届かない。
func test_the_gallery_windows_are_out_of_reach() -> void:
	await _down_to_the_cellar()
	await _route([Vector3(-7.5, 1, -7.5), Vector3(0.5, 1, -7.6)])
	await _onto_the_north_bank(PLAIN)
	await _walk_to(_block(PLAIN).global_position + Vector3(0, 0.5, 0), 0.25)
	assert_lt(await _ride_height(PLAIN), 8.5)
