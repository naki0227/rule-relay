extends "res://tests/integration/maze_play.gd"
## 鐘の谷（2-1・ソロ）の立体迷路。踏み台の石を上へ呼ぶ道と、石と一緒に上がる道を、操作だけで通す。

const LEDGE_STEP := Vector3(8.5, 10, -11.5)


## 谷底 → 鐘つき塔 → 岩戸 → 階段 → 西の棚 → 岩の橋 → 東の棚。
func _to_the_east_shelf() -> void:
	await _enter(StageCatalog.BELL_ID)
	await _route([Vector3(0.5, 0, 10), Vector3(0.0, 0, -8), Vector3(-0.5, 0, -17)])
	await _route([Vector3(4.5, 0, -25.5), Vector3(4.0, 3, -30.5), Vector3(1.5, 4, -30.5)])
	await _ring("valley_bell")
	assert_true(await _wait_door("bell_gate", false))
	await _route([Vector3(-0.5, 4, -27.5), Vector3(-5.5, 0, -29.5), Vector3(-15.5, 0, -29.5)])
	await _route([Vector3(-15.5, 8, -9.5), Vector3(-8.5, 8, -10.5), Vector3(-8.5, 8, -18.5)])
	await _route([Vector3(7.0, 8, -18.5)])


func _over_the_span() -> void:
	assert_true(await _wait_door("flag_span", true))
	await _route([Vector3(14.5, 10, -8.5), Vector3(14.5, 16, 6.5), Vector3(10.5, 16, 6.5)])
	await _route([Vector3(10.5, 16, 1.5)])
	await _walk_into_goal([Vector3(-1.5, 16, 1.5)])
	assert_true(await _cleared())


## 踏み台にして上がり、上の棚から「跳ぶ」と「南へ」を貸して呼び寄せる。
func test_call_the_step_up_after_using_it() -> void:
	await _to_the_east_shelf()
	await _shove("step_stone", BACK, 3, Vector3(-1.6, -0.5, 0))
	assert_eq(_block("step_stone").cell(), Vector3i(8, 8, -13))
	await _walk_to(Vector3(8.5, 8, -15.2))
	await _route([Vector3(8.5, 9, -12.5), LEDGE_STEP])
	await _hop_block("step_stone", BACK)
	assert_eq(_block("step_stone").cell(), Vector3i(8, 10, -12))
	await _shove("step_stone", BACK, 5, Vector3(1.6, -0.5, 0))
	await _over_the_span()


## 石に乗ったまま、石ごと上がる。
func test_ride_the_stone_up_the_step() -> void:
	await _to_the_east_shelf()
	await _shove("step_stone", BACK, 3, Vector3(-1.6, -0.5, 0))
	await _walk_to(Vector3(8.5, 8, -15.2))
	await _walk_to(Vector3(8.5, 9, -12.5), 0.2)
	await _hop_block("step_stone", BACK)
	assert_eq(_block("step_stone").cell(), Vector3i(8, 10, -12))
	assert_gt(_me().global_position.y, 9.9, "came up with the stone")
	await _shove("step_stone", BACK, 5, Vector3(1.6, -0.5, 0))
	await _over_the_span()


## 関所: 石が無いと上の棚へ上がれず、石に乗って跳んでも尾根の端から旗へは届かない。
func test_the_ledge_needs_a_step_and_the_flag_needs_the_span() -> void:
	await _to_the_east_shelf()
	assert_lt(await _jump_against(Vector3(10.5, 8, -14.5), Vector3(10.5, 10, -10.5)), 9.9)
	# 出発の置き直し（尾根の端から旗へだけを測る）
	_block("step_stone").teleport(Vector3(9.5, 16.5, 1.5), 0.0)
	_me().global_position = Vector3(12.5, 16.1, 1.5)
	await wait_physics_frames(10)
	assert_false(await _ride_leap("step_stone", Vector3(-3.0, 16, 1.5)), "10 is too far")
