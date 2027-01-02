extends "res://tests/integration/maze_play.gd"
## 峰の鐘（6-3・ソロ）の立体迷路。跳ねる石の道と、石にグローブを貸して昇降機にする道。張り出しと谷の関所も試す。

const ID := World6Stages.PEAK_ID
const ECHO := "echo_stone"
const CLIFF := Vector3(0, 0, -1)
const EAST := Vector3(1, 0, 0)
const WEST := Vector3(-1, 0, 0)
const NORTH_EDGE := Vector3(-9.0, 24, -14.6)
const SPIRE := Vector3(-14.5, 15, -3.5)


## 棚の壁を、下から上へ登って横へ移る（sideways は壁を向いたときの右 = 1、左 = -1）。
func _up_through_the_gap(foot: Vector3, wall: Vector3, top: float, sideways: float) -> void:
	assert_gt(await _scale(foot, wall, top + 0.3), top, "through the gap at %s" % top)
	_me().move_intent = Vector2(sideways, 0.0)
	await wait_physics_frames(50)
	_me().move_intent = Vector2.ZERO
	await wait_physics_frames(20)
	assert_almost(_me().global_position.y, top, 0.2, "stands on the shelf")


## 東のかさの下で石に乗り、自分で鐘を鳴らすと、石が自分をのせて跳ねる。
func _east_by_the_echo() -> void:
	await _route([Vector3(8.5, 0, 0.5)])
	await _drive(ECHO, RIGHT, Vector3(0, -0.5, 1.4), func(at: Vector3i) -> bool: return at.x == 14)
	assert_gt(await _scale(Vector3(12.7, 0, -1.5), EAST, 1.0), 0.9, "up on the stone")
	await _walk_to(_block(ECHO).global_position + Vector3(0, 0.5, 0), 0.25)
	w.interact(w.bells_by_key["echo_bell"])
	for i in 600:
		_face(Vector3(40, 0, -1.5))
		_me().move_intent = Vector2(0.0, 1.0) if _me().global_position.y > 2.6 else Vector2.ZERO
		await tree.physics_frame
		if _me().global_position.y > 5.0:
			break
	assert_gt(_me().global_position.y, 4.9, "held on to the outside of the brim")
	await _scale(_me().global_position, EAST, 17.9)


func _dash_and_bell() -> void:
	await _walk_to(Vector3(21.5, 18, -1.2))
	await _pick_to_hotbar(Vector3(21.5, 18, 0.5), DASH)
	await _ring("east_bell")


func _up_half_the_chimney() -> void:
	await _route([Vector3(1.0, 0, -8.0), Vector3(1.0, 0, -22.0), Vector3(-4.5, 0, -26.0)])
	await _up_through_the_gap(Vector3(-4.5, 0, -27.0), CLIFF, 7.0, 1.0)
	await _route([Vector3(4.8, 7, -26.9), Vector3(4.8, 7, -20.0)])
	await _up_through_the_gap(Vector3(5.0, 7, -18.5), EAST, 14.0, -1.0)


func _on_up_the_chimney() -> void:
	await _route([Vector3(4.8, 14, -26.9), Vector3(-4.8, 14, -26.9), Vector3(-4.9, 14, -20.0)])
	await _up_through_the_gap(Vector3(-5.0, 14, -17.5), WEST, 20.0, 1.0)
	await _scale(Vector3(-4.9, 20, -22.0), WEST, 23.9)
	await _walk_to(Vector3(-8.0, 24, -21.5))


## 縁から歩いて落ち、fall フレーム後に空中で駆けて、向こうの壁か床へ取りつく。壁なら top まで登る。
func _fall_and_dash(edge: Vector3, to: Vector3, fall: int, top: float) -> float:
	await _walk_to(edge, 0.25)
	for i in 120:
		_face(to)
		_me().move_intent = Vector2(0.0, 1.0)
		await tree.physics_frame
		if not _me().is_on_floor():
			break
	await wait_physics_frames(fall)
	w.press_action(DASH)
	for i in 700:
		var flat := _face(to)
		_me().move_intent = Vector2(0.0, 1.0) if flat.length() > 0.3 else Vector2.ZERO
		await tree.physics_frame
		if _me().is_on_floor() and _me().global_position.y > top - 0.2:
			break
		if _me().is_on_floor() and _me().global_position.y < 0.5:
			break
	await wait_physics_frames(10)
	_me().move_intent = Vector2.ZERO
	return _me().global_position.y


## 北の峰の縁から西の塔の壁へ、塔から旗の机へ、二度落ちながら駆ける。
func _dive_home() -> void:
	assert_almost(await _fall_and_dash(NORTH_EDGE, SPIRE, 40, 15.0), 15.0, 0.3, "on the spire")
	await _ring("spire_bell")
	var desk := await _fall_and_dash(Vector3(-13.0, 15, -2.6), Vector3(-1.5, 8, 3.0), 32, 8.0)
	assert_almost(desk, 8.0, 0.3, "landed by the flag")
	await _walk_into_goal()
	assert_true(await _cleared())


func test_echo_stone_then_the_chimney_then_two_dives() -> void:
	await _enter(ID)
	await _east_by_the_echo()
	await _dash_and_bell()
	await _glide(Vector3(5.0, 0, -6.0))
	await _up_half_the_chimney()
	await _on_up_the_chimney()
	await _ring("north_bell")
	await _dive_home()


## 石を使わず、先に北の峰の中を半分登る。窓の外の尾根から、東の峰のかさの上へ飛び降りる。
func test_out_of_the_window_and_down_onto_the_brim() -> void:
	await _enter(ID)
	await _route([Vector3(-6.0, 0, 6.0)])
	await _up_half_the_chimney()
	await _route([Vector3(4.8, 14, -22.5), Vector3(14.5, 14, -22.5), Vector3(16.8, 14, -13.0)])
	var brim := await _glide(Vector3(20.5, 5, -7.2))
	assert_almost(brim.y, 5.0, 0.3, "landed on the brim")
	await _scale(Vector3(21.0, 5, -7.3), Vector3(0, 0, 1), 17.9)
	await _dash_and_bell()
	var ridge := await _fall_and_dash(Vector3(19.5, 18, -3.8), Vector3(15.9, 14, -14.0), 18, 14.0)
	assert_almost(ridge, 14.0, 0.3, "back to the ridge")
	await _route([Vector3(15.5, 14, -22.0), Vector3(4.8, 14, -22.5)])
	await _on_up_the_chimney()
	await _ring("north_bell")
	# 谷へ落ちても、鐘を鳴らした後はふもとの近道で頂へ戻れる
	await _walk_to(Vector3(-4.0, 24, -12.5))
	await _glide(Vector3(8.0, 0, -4.0))
	await _walk_to(Vector3(6.5, 0, -7.5))
	assert_true(await _step_warp(Vector3(6.5, 0, -11.5)), "the short way up")
	await _dive_home()


## 関所: 庇の下で止まる。塔にも机の上へも登れない。
func test_the_brims_hold() -> void:
	await _enter(ID)
	var tops: Array[float] = []
	for foot: Array in [
		[Vector3(0.5, 0, 8.0), CLIFF],
		[Vector3(-6.5, 0, -8.0), CLIFF],
		[Vector3(16.5, 0, -1.5), EAST],
		[Vector3(-14.5, 0, 0.6), CLIFF],
	]:
		tops.append(await _scale(foot[0], foot[1], 30.0, 420))
	assert_lt(tops[0], 5.0, "the table")
	assert_lt(tops[1], 9.0, "the north peak")
	assert_lt(tops[2], 3.0, "the east peak")
	assert_lt(tops[3], 9.0, "the spire")


## 関所: 駆ける力があっても、東の峰から北の峰の外側をつたって頂へは出られず、旗の机へも届かない。
func test_the_dash_does_not_skip_the_chimney() -> void:
	await _enter(ID)
	await _east_by_the_echo()
	await _dash_and_bell()
	await _fall_and_dash(Vector3(18.6, 18, -3.0), Vector3(3.0, 20, -16.0), 25, 23.8)
	assert_lt(_me().global_position.y, 21.0, "stopped by the upper brim")


## 関所: 北の頂から、駆けずに歩いて落ちても塔へは届かない。
func test_walking_off_the_north_edge_misses_the_spire() -> void:
	await _enter(ID)
	await _route([Vector3(-6.0, 0, 6.0)])
	await _up_half_the_chimney()
	await _on_up_the_chimney()
	await _walk_to(NORTH_EDGE, 0.25)
	assert_lt((await _glide(SPIRE, 400)).y, 12.0, "too far to just walk off")
