extends "res://tests/integration/maze_glide_play.gd"
## さかさまの塔（ソロ）の立体迷路。風の幕は 2 枚、ダッシュは床に着くまで 1 回。


## 南の城を地下まで降りてダッシュを取り、広間の窓から 1 枚目の幕を抜けて西の灯ろうへ。
func _to_the_first_lamp() -> void:
	await _enter("o2_4")
	await _to_the_dash()
	await _route([Vector3(-6.0, 0, 12.0), Vector3(1.5, 0, 10.0), Vector3(11.0, 8, 10.0)])
	await _route([Vector3(11.5, 8, 12.5), Vector3(-12.5, 8, 12.0)])
	var at := await _dash_glide(Vector3(-12.5, 8, 8.5), Vector3(-13.0, 0, 0.0), 6.5)
	assert_almost(at.y, 0.0, 0.3, "on the first lamp (%s)" % at)


## 2 枚目の幕を抜けて北の城の西の間へ。D を取る。
func _into_the_west_hall() -> void:
	var at := await _dash_glide(Vector3(-13.0, 0, -2.4), Vector3(-12.5, -6, -10.5), -3.6)
	assert_almost(at.y, -6.0, 0.3, "through the second curtain (%s)" % at)
	await _pick(Vector3(-16.5, -6, -10.5), RIGHT)


## 東の間で箱を板へ走らせ、動物を帰し、裏の大階段で旗のある地面へ。
func _open_the_stairs_and_finish() -> void:
	await _route([Vector3(0.5, -6, -12.4), Vector3(2.8, -6, -11.6)])
	_lend(_block("weight"), _slot_of(RIGHT), REPEAT)
	assert_true(await _until_cell("weight", Vector3i(10, -6, -10)), "on the plate")
	assert_true(await _wait_door("stair_gate", false))
	await _route([Vector3(3.5, -6, -11.6), Vector3(8.5, -6, -11.6)])
	await _recall_all_from("weight")
	_unbag(RIGHT)
	await _route([Vector3(3.5, -6, -11.6)])
	await _give_creature("wish", [_slot_of(RIGHT), _slot_of(JUMP)])
	assert_true(await _wait_wish("wish"), "the wish is home")
	await _walk_to(Vector3(5.5, -6, -11.6), 0.5)
	await _recall_creature("wish")
	await _route([Vector3(10.0, -6, -11.8), Vector3(17.5, -6, -12.0), Vector3(17.5, -6, -17.5)])
	await _route(
		[
			Vector3(8.0, 2, -17.5),
			Vector3(0.0, 8, -17.5),
			Vector3(0.0, 8, -14.8),
			Vector3(9.0, 16, -14.8)
		]
	)
	await _route(
		[
			Vector3(19.0, 24, -14.8),
			Vector3(19.0, 24, -17.6),
			Vector3(0.0, 24, -17.6),
			Vector3(-4.0, 24, -13.0)
		]
	)
	await _walk_into_goal()
	assert_true(await _cleared())


## 解き方 1: 北の城の中で、ぬけ落ちた床 8 マスを、風船とダッシュで跳び越える。
func test_over_the_broken_floor() -> void:
	await _to_the_first_lamp()
	await _into_the_west_hall()
	await _walk_to(Vector3(-12.0, -6, -10.7), 0.4)
	var over := await _dash_jump_across(Vector3(-9.0, -6, -10.7), Vector3(0.5, -6, -10.8))
	assert_true(over, "over the hole (%s)" % _me().global_position)
	await _open_the_stairs_and_finish()


## 解き方 2: 奥の段から上の窓へ出て（幕は南へ押すだけ）西の灯ろうへ戻り、東への風で 2 つ目の灯ろうへ渡って、東の窓から入る。
func test_back_out_and_down_the_channel() -> void:
	await _to_the_first_lamp()
	await _into_the_west_hall()
	await _route([Vector3(-12.0, -6, -10.8), Vector3(-8.5, -6, -10.7), Vector3(-8.5, -6, -12.0)])
	await _route([Vector3(-17.0, 2, -12.0), Vector3(-17.0, 2, -10.0)])
	var back := await _glide_down_to(Vector3(-16.5, 2, -8.6), Vector3(-13.5, 0, 0.0))
	assert_almost(back.y, 0.0, 0.3, "carried back to the lamp (%s)" % back)
	await _lamp_to_lamp()
	await _in_at_the_east_window()
	await _open_the_stairs_and_finish()


## 関所: 地面の上から旗へまっすぐは、ダッシュ 1 回では 2 枚目の幕で押し戻される。
func test_one_dash_does_not_cross_two_curtains() -> void:
	await _enter("o2_4")
	await _to_the_dash()
	await _route([Vector3(-6.0, 0, 12.0), Vector3(1.5, 0, 10.0), Vector3(11.0, 8, 10.0)])
	await _route([Vector3(11.5, 8, 12.5), Vector3(-1.5, 8, 13.0), Vector3(-1.0, 8, 17.5)])
	await _route(
		[
			Vector3(9.5, 17, 17.5),
			Vector3(17.5, 24, 17.5),
			Vector3(17.0, 24, 12.0),
			Vector3(-3.5, 24, 10.0)
		]
	)
	var at := await _dash_glide(Vector3(-3.5, 24, 7.6), Vector3(-7.5, 24, -13.0), 6.5, 8.0)
	assert_lt(at.y, 20.0, "the second curtain holds (%s)" % at)


func _to_the_dash() -> void:
	await _route([Vector3(17.5, 24, 14.5), Vector3(17.5, 24, 17.5), Vector3(-1.0, 8, 17.5)])
	await _route([Vector3(-1.5, 8, 13.0), Vector3(11.5, 8, 12.5), Vector3(11.0, 8, 10.0)])
	await _route([Vector3(1.5, 0, 10.0), Vector3(-6.0, 0, 12.0)])
	await _pick(Vector3(-15.5, 0, 12.5), RuleAction.Kind.DASH)


func _lamp_to_lamp() -> void:
	await _lands(Vector3(-10.6, 0, 1.0), Vector3(13.0, -3, 0.5), 4.0)


func _in_at_the_east_window() -> void:
	var at := await _dash_glide(Vector3(12.0, -3, -2.4), Vector3(12.5, -6, -10.5), -3.6)
	assert_almost(at.y, -6.0, 0.3, "in at the east window (%s)" % at)
