extends "res://tests/integration/maze_glide_play.gd"
## 空の大渦（ソロ）の立体迷路。渦に乗って低いほうへ回り、薄い所から目の灯台へ入る。

const EYE := Vector3(0.5, 0, 0.5)


## 箱から重いを抜き、重くなって橋を渡る。北で風船とダッシュを取り、動物を帰す。
func _through_the_north() -> void:
	await _enter("o2_5")
	await _climb_out()
	await _walk_to(Vector3(22.5, 16, 2.6), 0.4)
	await _recall_all_from("anchor")
	await _push_block("anchor", RIGHT)
	assert_true(await _until_cell("anchor", Vector3i(23, 16, -9)), "drifted onto the mooring")
	assert_true(await _wait_door("cage", false), "the cage is open")
	_unbag(HEAVY)
	await _onto_the_bridge()
	await _walk_to(Vector3(22.5, 16, -20.5), 0.4)
	await _route([Vector3(8.4, 12, -20.5), Vector3(4.5, 12, -22.5)])
	await _pick_to_bag(Vector3(3.5, 13, -24.5), FLOAT)
	await _pick_to_bag(Vector3(5.5, 13, -24.5), DASH)
	await _walk_to(Vector3(2.0, 12, -21.8), 0.5)
	await _give_creature("elder", [_slot_of(RIGHT), _slot_of(JUMP)])
	assert_true(await _wait_wish("elder"), "the elder is home")
	await _walk_to(Vector3(-1.0, 12, -23.5), 0.5)
	await _recall_creature("elder")


## 渦の流れに乗って西の島へ。重いを箱に移して、板へ押す。
func _load_the_ballast() -> void:
	_bag(HEAVY)
	_unbag(FLOAT)
	await _lands(Vector3(-8.5, 12, -20.0), Vector3(-19.5, 8, -5.5), 5.0)
	await _route([Vector3(-18.5, 8, -4.5), Vector3(-15.8, 8, -2.0), Vector3(-15.8, 8, 2.0)])
	await _walk_to(Vector3(-20.5, 8, 2.4), 0.5)
	for i in 4:
		await _push_block("ballast", RIGHT)
	assert_true(await _until_cell("ballast", Vector3i(-18, 8, 0)), "on the plate")
	_unbag(HEAVY)
	_lend(_block("ballast"), _slot_of(HEAVY), TriggerMode.Kind.NONE)
	assert_true(await _wait_door("eye_gate", false), "the eye opens")
	_unbag(DASH)


func _up_the_lighthouse() -> void:
	await _route([Vector3(0.5, 2, 8.3), Vector3(0.5, 2, 5.2)])
	await _spiral_way(EYE, 4.8, 112, 36, 3, 12, 3)
	await _walk_into_goal()
	assert_true(await _cleared())


## 解き方 1: 南の島まで流されてから、低い所の薄い幕を抜ける。
func test_down_the_whole_whirl() -> void:
	await _through_the_north()
	await _load_the_ballast()
	await _lands(Vector3(-17.0, 8, 7.4), Vector3(-7.5, 6, 16.0), 4.5)
	await _walk_to(Vector3(0.5, 6, 16.0), 0.5)
	var at := await _dash_glide(Vector3(0.5, 6, 14.5), Vector3(0.5, 2, 8.6), 12.4)
	assert_almost(at.y, 2.0, 0.4, "through the thin curtain (%s)" % at)
	await _up_the_lighthouse()


## 解き方 2: 西の島から、幕の薄い高さまで沈んで、まっすぐ目へ。灯台の足もとを回って扉へ。
func test_straight_in_from_the_west() -> void:
	await _through_the_north()
	await _load_the_ballast()
	var at := await _dash_east(Vector3(-15.6, 8, 2.0), Vector3(-7.8, 2, 2.0), -11.6)
	assert_almost(at.y, 2.0, 0.4, "through the west curtain (%s)" % at)
	await _route([Vector3(-6.5, 2, 5.5), Vector3(-3.5, 2, 8.0)])
	await _up_the_lighthouse()


## 関所: 北の島の高さからでは、幕が厚くてダッシュ 1 回では抜けられない。
func test_the_curtain_is_thick_up_high() -> void:
	await _through_the_north()
	_bag(HEAVY)
	_unbag(FLOAT)
	_unbag(DASH)
	var at := await _dash_south(Vector3(0.5, 12, -18.4), Vector3(0.5, 12, -6.0), -14.6)
	assert_gt(Vector2(at.x, at.z).length(), 12.0, "blown back out (%s)" % at)


## 関所: 重くないと、橋の角から外へはじかれる。
func test_the_bridge_throws_the_light_away() -> void:
	await _enter("o2_5")
	await _climb_out()
	await _onto_the_bridge()
	assert_false(await _try_walk_to(Vector3(22.5, 16, -20.5), 0.5, 300), "thrown off the bridge")


## 島の下の回廊から、階段で東の島の上へ。
func _climb_out() -> void:
	await _route([Vector3(20.5, 8, 14.5), Vector3(25.0, 8, 13.2)])
	await _walk_to(Vector3(25.0, 16, 3.0), 0.5)
	await _walk_to(Vector3(22.5, 16, 3.5), 0.5)


func _onto_the_bridge() -> void:
	await _route([Vector3(20.3, 16, 2.0), Vector3(20.6, 16, -5.0), Vector3(22.5, 16, -9.0)])


func _dash_east(edge: Vector3, target: Vector3, at_x: float) -> Vector3:
	return await _dash_when(edge, target, func(p: Vector3) -> bool: return p.x > at_x)


func _dash_south(edge: Vector3, target: Vector3, at_z: float) -> Vector3:
	return await _dash_when(edge, target, func(p: Vector3) -> bool: return p.z > at_z)
