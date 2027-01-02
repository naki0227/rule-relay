extends "res://tests/integration/maze_play.gd"
## 風と札の塔（8-1・ソロ）の立体迷路。重い力で石を風の中に止める道と、風船で風に乗る道。

const ID := World7Stages.SUMMIT_3
const FLOAT := RuleAction.Kind.FLOAT
const KITE := "wind_stone"
const SIGNED := "signed_lift"


func _down_to_the_hall() -> void:
	await _route([Vector3(9.5, 12, 32.0), Vector3(9.5, 0, 16.0), Vector3(9.5, 0, 9.0)])


func _over_the_first_bridge() -> void:
	await _route([Vector3(15.5, 0, 8.5), Vector3(15.5, 0, 2.5)])
	await _pick_to_hotbar(Vector3(7.5, 0, 1.5), HEAVY)
	await _route([Vector3(15.5, 0, 2.5), Vector3(15.6, 0, 5.5), Vector3(8.0, 5, 5.5)])
	await _route([Vector3(-7.0, 5, 5.5)])


func _up_the_southwest() -> void:
	await _route([Vector3(-6.6, 5, 7.0), Vector3(-7.0, 5, 9.0), Vector3(-13.5, 10, 9.0)])


## 風に運ばれてきた石が板へ乗ったところで、重い力を投げて止める。
func _catch_the_stone_on_the_plate() -> void:
	await _route([Vector3(-14.0, 10, 2.0), Vector3(-14.0, 10, -0.4), Vector3(-15.8, 10, -0.5)])
	_to_inventory(HEAVY)
	await _shove(KITE, RIGHT, 2, Vector3(0.3, -0.5, 1.4))
	_to_hotbar(HEAVY)
	await _walk_to(Vector3(-10.5, 10, -0.4))
	for i in 900:
		if _block(KITE).cell().x >= -9:
			break
		await tree.physics_frame
	await _throw_lend(_block(KITE), _slot_of(HEAVY), TriggerMode.Kind.NONE)
	assert_true(await _wait_door("wind_bridge", true), "the heavy stone holds the bridge")


func _cross_to_the_northwest() -> void:
	await _route([Vector3(-13.6, 10, -2.6), Vector3(-11.5, 10, -4.6), Vector3(-11.5, 10, -13.0)])


## 突風の切れ間に、三つめの橋を走る。
func _up_and_over_between_the_gusts() -> void:
	await _route([Vector3(-15.0, 10, -20.5), Vector3(-14.5, 11, -22.0), Vector3(-6.0, 15, -22.0)])
	await _walk_to(Vector3(-5.3, 15, -18.5), 0.25)
	await _wait_lull(Vector3(0, 15.5, -18.5))
	await _walk_to(Vector3(5.5, 15, -18.5))


func _wait_lull(at: Vector3) -> void:
	for i in 600:
		if w.nature.wind_at(at).length() > 0.1:
			break
		await tree.physics_frame
	for i in 600:
		if w.nature.wind_at(at).length() < 0.1:
			break
		await tree.physics_frame


## 札を、跳ねてほしくない石へ移す。台は跳ねるようになり、踏み石は止まる。
func _move_the_sign() -> void:
	await _walk_to(Vector3(9.4, 15, -20.0))
	await _walk_to(Vector3(9.3, 15, -20.8))
	await _recall_all_from(SIGNED)
	await _walk_to(Vector3(11.8, 15, -18.0))
	await _hand_off_ban(JUMP, _block("hopper"))


func _ring_and_run_home() -> void:
	await _walk_to(Vector3(8.5, 15, -21.5))
	assert_true(await _ride_leap(SIGNED, Vector3(12.5, 18, -21.5)), "up the lift")
	await _ring("tower_bell")
	await _walk_to(Vector3(9.0, 15, -20.0))
	await _ring("summit_chime")
	assert_true(await _ride_leap(SIGNED, Vector3(12.5, 18, -21.5)), "up again")
	await _jump_across(Vector3(13.5, 18, -20.8), Vector3(13.5, 18, -16.5))
	await _route([Vector3(13.5, 18, -14.5), Vector3(10.5, 20, -11.0), Vector3(10.5, 20, 0.0)])
	await _walk_into_goal()
	assert_true(await _cleared())


func test_hold_the_stone_in_the_wind_then_move_the_sign() -> void:
	await _enter(ID)
	await _down_to_the_hall()
	await _over_the_first_bridge()
	await _up_the_southwest()
	await _catch_the_stone_on_the_plate()
	await _cross_to_the_northwest()
	await _up_and_over_between_the_gusts()
	await _move_the_sign()
	await _ring_and_run_home()


## 屋根の風船を取り、橋を使わずに風に乗って北の塔へ。石にも板にも触らない。
func test_ride_the_wind_with_the_balloon() -> void:
	await _enter(ID)
	await _down_to_the_hall()
	await _over_the_first_bridge()
	await _up_the_southwest()
	await _route([Vector3(-13.8, 10, 4.0), Vector3(-12.5, 11, 4.0), Vector3(-7.0, 15, 4.0)])
	await _pick_to_hotbar(Vector3(-15.5, 15, 9.5), FLOAT)
	await _walk_to(Vector3(-6.0, 15, 1.5))
	_to_inventory(HEAVY)
	var at := await _ride_the_wind()
	assert_gt(at.y, 9.5, "landed on the ledge")
	await _route([Vector3(-9.0, 10, -14.0)])
	_to_inventory(FLOAT)
	await _up_and_over_between_the_gusts()
	await _walk_to(Vector3(8.5, 15, -21.5))
	assert_false(await _ride_leap(SIGNED, Vector3(12.5, 18, -21.5)), "the sign holds it down")
	await _move_the_sign()
	await _ring_and_run_home()


## 東へ踏み出して風の帯に入り、北へ流されながら、北西の塔の張り出しに降りる。
func _ride_the_wind() -> Vector3:
	for i in 600:
		_face(Vector3(-0.5, 10, -9.0))
		_me().move_intent = Vector2(0.0, 1.0)
		await tree.physics_frame
		if _me().global_position.z < -7.0:
			break
	return await _glide(Vector3(-5.5, 10, -14.5))


## 関所: 風船なしでは風に乗っても棚に届かない。重い石が無ければ橋は出ない。札の付いた台は跳ねない。
func test_the_winds_and_the_plate_hold() -> void:
	await _enter(ID)
	await _down_to_the_hall()
	# 手ぶらでは、一つめの橋の風に押し出される
	await _route([Vector3(15.5, 0, 8.5), Vector3(15.6, 0, 5.5), Vector3(5.5, 5, 5.5)])
	await _try_walk_to(Vector3(-7.0, 5, 5.5), 0.4, 240)
	assert_gt(_me().global_position.distance_to(Vector3(-7.0, 5, 5.5)), 5.0, "blown off")
	await wait_physics_frames(200)
	await _down_to_the_hall()
	await _over_the_first_bridge()
	await _up_the_southwest()
	await _route([Vector3(-14.0, 10, 2.0), Vector3(-14.0, 10, -0.4), Vector3(-15.8, 10, -0.5)])
	_to_inventory(HEAVY)
	# 軽いままの石は、風で板の上を通り過ぎるだけ
	await _shove(KITE, RIGHT, 2, Vector3(0.3, -0.5, 1.4))
	await wait_physics_frames(900)
	assert_false(_door_closed("wind_bridge"), "a light stone blows past the plate")
	# 屋根から風に飛び込んでも、浮く力が無ければ沈む
	await _route([Vector3(-13.8, 10, 4.0), Vector3(-12.5, 11, 4.0), Vector3(-7.0, 15, 4.0)])
	await _walk_to(Vector3(-6.0, 15, 1.5))
	var at := await _ride_the_wind()
	assert_false(at.y > 9.5 and at.z < -9.0, "no balloon, no ledge: %s" % at)
