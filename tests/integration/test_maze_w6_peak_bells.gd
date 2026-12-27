extends "res://tests/integration/maze_play.gd"
## 峰の鐘（6-3・ソロ）の立体迷路。跳ねる石の道と、石にグローブを貸して昇降機にする道。張り出しと谷の関所も試す。

const ID := World6Stages.PEAK_ID
const ECHO := "echo_stone"
const CLIFF := Vector3(0, 0, -1)
const EAST := Vector3(1, 0, 0)
const WEST := Vector3(-1, 0, 0)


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


func _balloon_and_bell() -> void:
	await _walk_to(Vector3(21.5, 18, -1.2))
	await _pick_to_hotbar(Vector3(21.5, 18, 0.5), RuleAction.Kind.FLOAT)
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


## 北の峰の縁から西の塔へ、塔から旗の机へ、二度滑空する。
func _glide_home() -> void:
	await _walk_to(Vector3(-8.5, 24, -14.5))
	var spire := await _glide(Vector3(-27.0, 15, -6.0))
	assert_almost(spire.y, 15.0, 0.3, "landed on the spire")
	await _ring("spire_bell")
	await _walk_to(Vector3(-26.0, 15, -4.5))
	var flag := await _glide(Vector3(0.5, 8, 3.5))
	assert_almost(flag.y, 8.0, 0.3, "landed by the flag")
	assert_true(await _cleared())


func test_echo_stone_then_the_chimney_then_two_glides() -> void:
	await _enter(ID)
	await _east_by_the_echo()
	await _balloon_and_bell()
	await _glide(Vector3(5.0, 0, -6.0))
	await _up_half_the_chimney()
	await _on_up_the_chimney()
	await _ring("north_bell")
	await _glide_home()


## 石を使わず、先に北の峰の中を半分登る。窓の外の尾根から、東の峰のかさの上へ飛び降りる。
func test_out_of_the_window_and_down_onto_the_brim() -> void:
	await _enter(ID)
	await _route([Vector3(-6.0, 0, 6.0)])
	await _up_half_the_chimney()
	await _route([Vector3(4.8, 14, -22.5), Vector3(14.5, 14, -22.5), Vector3(16.8, 14, -13.0)])
	var brim := await _glide(Vector3(20.5, 5, -7.2))
	assert_almost(brim.y, 5.0, 0.3, "landed on the brim")
	await _scale(Vector3(21.0, 5, -7.3), Vector3(0, 0, 1), 17.9)
	await _balloon_and_bell()
	var ridge := await _glide(Vector3(16.0, 14, -14.0))
	assert_almost(ridge.y, 14.0, 0.3, "back to the ridge, floating")
	await _route([Vector3(15.5, 14, -22.0), Vector3(4.8, 14, -22.5)])
	await _on_up_the_chimney()
	await _ring("north_bell")
	# 谷へ落ちても、鐘を鳴らした後はふもとの近道で頂へ戻れる
	await _walk_to(Vector3(-4.0, 24, -12.5))
	await _glide(Vector3(8.0, 0, -4.0))
	await _walk_to(Vector3(6.5, 0, -7.5))
	assert_true(await _step_warp(Vector3(6.5, 0, -11.5)), "the short way up")
	await _glide_home()


## 関所: 庇の下で止まる。谷は風船なしでは越えられず、机の上へも登れない。
func test_the_brims_and_the_gap_hold() -> void:
	await _enter(ID)
	var tops: Array[float] = []
	for foot: Array in [
		[Vector3(0.5, 0, 8.0), CLIFF],
		[Vector3(-6.5, 0, -8.0), CLIFF],
		[Vector3(16.5, 0, -1.5), EAST],
	]:
		tops.append(await _scale(foot[0], foot[1], 30.0, 420))
	assert_lt(tops[0], 5.0, "the table")
	assert_lt(tops[1], 9.0, "the north peak")
	assert_lt(tops[2], 3.0, "the east peak")


## 関所: 風船があっても、東の峰から北の峰の外側をつたって頂へは出られない（上にも庇がある）。
func test_the_balloon_does_not_skip_the_chimney() -> void:
	await _enter(ID)
	await _east_by_the_echo()
	await _balloon_and_bell()
	await _walk_to(Vector3(19.0, 18, -3.5))
	var best := 0.0
	for i in 900:
		_face(Vector3(4.0, 0, -20.0))
		_me().move_intent = Vector2(0.0, 1.0)
		await tree.physics_frame
		if _me().climbing:
			best = maxf(best, _me().global_position.y)
	_me().move_intent = Vector2.ZERO
	assert_gt(best, 14.0, "caught the ice wall")
	assert_lt(best, 21.0, "stopped by the upper brim")
