extends "res://tests/integration/maze_glide_play.gd"
## 風見の段々（ソロ）の立体迷路。高さで変わる風を読み、低い所まで沈んでから渡る。

const SOUTH := Vector3(0.5, 0, 18.5)
const NORTH := Vector3(-7.5, 0, -17.5)


## 箱を張り出しの穴から先の板へ落とし、開いた窓で風船を取る。
func _take_the_balloon() -> void:
	await _walk_to(Vector3(1.2, 14, 10.5), 0.3)
	await _push_block("drop_box", FORWARD)
	await _push_block("drop_box", FORWARD)
	assert_true(await _until_cell("drop_box", Vector3i(3, 4, 9)), "down the hole onto the plate")
	assert_true(await _wait_door("attic_gate", false))
	await _route([Vector3(0.5, 14, 10.5), Vector3(0.5, 14, 14.5)])
	await _spiral_way(SOUTH, 3.3, 225, 45, 14, 22, 5)
	await _route([Vector3(0.5, 22, 13.5), Vector3(0.5, 22, 10.5)])
	await _pick(Vector3(0.5, 22, 8.5), FLOAT)


func _down_to_the_tip() -> void:
	await _route([Vector3(0.5, 22, 10.5), Vector3(0.5, 22, 14.5)])
	await _spiral_way(SOUTH, 3.3, 225, 45, 21, 5, 5)
	await _route([Vector3(-3.0, 4, 18.5), Vector3(-8.0, 4, 18.5), Vector3(-6.5, 4, 12.5)])


## 底から箱でとぎれた段へ乗り、東の窓で D を取って動物を帰す。
func _up_the_north_tower() -> void:
	await _route([Vector3(-7.5, -3, -10.0), Vector3(-7.5, -3, -14.6)])
	await _leap_from("moon_lift", Vector3(-4.2, 2, -17.5))
	await _spiral_way(NORTH, 3.3, 0, 45, 3, 18, 2)
	await _route([Vector3(-1.0, 18, -17.5), Vector3(0.5, 18, -14.5)])
	await _pick(Vector3(1.5, 18, -13.5), RIGHT)
	await _walk_to(Vector3(1.5, 18, -15.6), 0.4)
	await _give_creature("bunny", [_slot_of(RIGHT), _slot_of(JUMP)])
	assert_true(await _wait_wish("bunny"), "the bunny is home")
	await _walk_to(Vector3(1.6, 18, -20.5), 0.4)
	await _recall_creature("bunny")


func _to_the_flag() -> void:
	await _lands(Vector3(2.5, 18, -17.5), Vector3(15.5, 10, -16.5), 5.0)
	await _walk_into_goal()
	assert_true(await _cleared())


## 解き方 1: 塔の先まで降りて、低い所の追い風で渡る。
func test_the_low_wind_carries_over() -> void:
	await _enter("o2_1")
	await _take_the_balloon()
	await _down_to_the_tip()
	await _lands(Vector3(-5.5, 4, 9.6), Vector3(-7.5, -3, -9.0))
	await _up_the_north_tower()
	await _to_the_flag()


## 解き方 2: 高い窓から塔にそって沈み、追い風の高さに入ってから北へ向かう。
func test_sinking_past_the_gale_works_too() -> void:
	await _enter("o2_1")
	await _take_the_balloon()
	await _lands(Vector3(0.5, 22, 7.4), Vector3(-7.5, -3, -9.0))
	await _up_the_north_tower()
	await _to_the_flag()


## 関所: 出発の張り出しから旗へも北の窓へも向かい風で届かない。箱が無いと段のとぎれは越えられない。
func test_the_gale_guards_the_high_road() -> void:
	await _enter("o2_1")
	await _take_the_balloon()
	var at := await _glide_down_to(Vector3(2.5, 22, 7.4), Vector3(15.5, 10, -16.5), 6.0)
	assert_lt(at.y, 9.0, "the gale stops the straight way (at %s)" % at)
