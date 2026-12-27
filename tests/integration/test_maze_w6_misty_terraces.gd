extends "res://tests/integration/maze_play.gd"
## 霧の段丘（6-2・ソロ）の立体迷路。鐘が鳴っている間に、落ちて戸をくぐり、ワープで戻る道。戸に石をはさむ道。木の実の道。

const ID := World6Stages.MIST_ID
const TERRACE := "terrace_stone"
const COURT := "court_stone"


## 岩山から降りて、段々を回り、石に乗って跳んで中の段へ、回廊の高さまで。
func _up_the_terraces() -> void:
	await _route([Vector3(17.5, 10, 31.5), Vector3(16.5, 5, 27.0), Vector3(17.0, 5, 20.0)])
	await _up_from_the_low_terrace()


func _up_from_the_low_terrace() -> void:
	await _route([Vector3(26.5, 5, 14.0), Vector3(29.5, 5, 7.0), Vector3(30.5, 5, 1.5)])
	assert_true(await _ride_leap(TERRACE, Vector3(28.0, 9, -0.5)), "leapt up a terrace")
	await _route([Vector3(24.5, 9, -7.0), Vector3(23.0, 9, -13.0), Vector3(22.8, 9, -16.5)])
	await _route([Vector3(16.5, 14, -16.5), Vector3(19.0, 14, -10.0), Vector3(19.5, 14, -6.5)])


func _rush_into_the_gate() -> void:
	await _ring("mist_bell")
	await _walk_to(Vector3(5.0, 0, -6.0), 0.6)


func _up_inside_and_ring_the_shelf_bell() -> void:
	await _climb_spiral(Vector3(0.5, 0, -6.5), 11.1, 213.75, 33.75, Vector2i(2, 9))
	await _ring("shelf_bell")


func _warp_and_up_to_the_flag() -> void:
	assert_true(await _step_warp(Vector3(2.5, 9, 3.5)), "the warp is the fast way up")
	await _up_from_the_crown_gate()


func _up_from_the_crown_gate() -> void:
	await _route([Vector3(-9.5, 14, -6.5), Vector3(-13.0, 14, -6.8)])
	await _climb_spiral(Vector3(0.5, 0, -6.5), 14.0, 195.0, 17.0, Vector2i(15, 22))
	await _route([Vector3(12.5, 22, -4.0), Vector3(9.0, 22, 2.0), Vector3(-3.0, 22, 6.0)])
	await _ring("crown_bell")
	await _walk_into_goal()
	assert_true(await _cleared())


## 上の鐘を鳴らして竪穴へ飛びこむ。落ちるのがいちばん早い。
func test_fall_through_the_first_gate_and_warp_to_the_second() -> void:
	await _enter(ID)
	await _up_the_terraces()
	await _route([Vector3(10.5, 14, -6.8), Vector3(8.8, 14, -8.5)])
	await _rush_into_the_gate()
	await _route([Vector3(-6.5, 0, -7.0), Vector3(-10.3, 1, -6.5)])
	await _up_inside_and_ring_the_shelf_bell()
	await _warp_and_up_to_the_flag()


## 先に力を貸した石が、戸が開いたとたんにはさまる。あとは急がなくてよい。
func test_wedge_the_gate_with_a_lent_stone() -> void:
	await _enter(ID)
	await _route([Vector3(6.0, 5, 27.5), Vector3(0.5, 0, 20.0), Vector3(-1.5, 0, -3.5)])
	await _drive(COURT, LEFT, Vector3(0, -0.5, 1.4), func(at: Vector3i) -> bool: return at.x == -8)
	await _lend(_block(COURT), _slot_of(LEFT), REPEAT)
	assert_eq(_block(COURT).cell().x, -8, "waits at the gate")
	await _route([Vector3(2.4, 0, -4.0), Vector3(0.5, 0, 24.5)])
	await _route([Vector3(8.5, 5, 24.3), Vector3(12.0, 5, 22.5), Vector3(17.0, 5, 20.0)])
	await _up_from_the_low_terrace()
	await _route([Vector3(10.5, 14, -6.8), Vector3(8.8, 14, -8.5)])
	await _ring("mist_bell")
	await wait_physics_frames(700)
	assert_eq(_block(COURT).cell().x, -9, "stepped into the doorway")
	assert_false(_door_closed("deep_gate"), "the stone keeps the gate open")
	await _route([Vector3(5.0, 0, -6.0), Vector3(-7.4, 0, -5.7)])
	await _recall_all_from(COURT)
	await _walk_to(Vector3(-10.3, 1, -5.6))
	await _up_inside_and_ring_the_shelf_bell()
	await _warp_and_up_to_the_flag()


## 岩だなの子へ「投げる」を投げ渡すと、木の実が岩だなの鐘を鳴らす。回廊から戸へ走る。
func test_the_bunny_rings_the_shelf_bell_from_across() -> void:
	await _enter(ID)
	await _up_the_terraces()
	await _route([Vector3(10.5, 14, -6.8), Vector3(7.3, 14, -11.8)])
	await _lend_by_throwing(_creature("mist_bunny"), _slot_of(THROW))
	await _route([Vector3(4.6, 14, -15.2), Vector3(0.5, 14, -16.1), Vector3(-3.6, 14, -15.2)])
	await _route([Vector3(-7.4, 14, -12.0), Vector3(-9.6, 14, -7.5)])
	assert_true(await _wait_door("crown_gate", false), "the nut rang the shelf bell")
	await _up_from_the_crown_gate()


## 関所: 鳴らしてから段々を降りて回ると間に合わない。底の石に乗って跳んでも岩だなへ届かない。
func test_the_long_way_is_too_slow_and_the_shelf_is_too_high() -> void:
	await _enter(ID)
	await _up_the_terraces()
	await _route([Vector3(10.5, 14, -6.8), Vector3(8.8, 14, -8.5)])
	await _ring("mist_bell")
	await _route([Vector3(19.0, 14, -6.5), Vector3(24.5, 9, 0.0), Vector3(30.0, 5, 5.0)])
	await _route(
		[
			Vector3(26.5, 5, 14.0),
			Vector3(17.0, 5, 20.0),
			Vector3(9.0, 5, 24.5),
			Vector3(0.5, 0, 22.0)
		]
	)
	assert_true(_door_closed("deep_gate"), "outrun by the bell")
	await _route([Vector3(0.5, 0, 0.0)])
	await _drive(COURT, BACK, Vector3(1.3, -0.5, 0), func(at: Vector3i) -> bool: return at.z == -3)
	assert_false(await _ride_leap(COURT, Vector3(0.5, 9, 2.5)), "leapt to the shelf")
	assert_lt(_me().global_position.y, 1.5, "back at the bottom")
