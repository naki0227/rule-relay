extends "res://tests/integration/coop_maze_play.gd"
## 採石場（1-6）の協力配置（src/stages/mazes/quarry_coop.gd）を、2〜4 人の操作だけで通す。

const ID := StageCatalog.QUARRY_ID

# --- 道の部品（i は誰でもよい） -------------------------------------------------


## a が下（掘り場）、b が上（東の回廊）へ。先に b を通し、b が中から a の門を開ける。
func _split(a: int, b: int) -> void:
	await _walk(a, Vector3(-7.5, 9, 8.5))
	await _door("east_gate", false)
	await _go(b, [Vector3(12.5, 9, 7), Vector3(12.5, 9, -0.5)])
	await _door("west_gate", false)
	await _go(a, [Vector3(-7.5, 9, 4), Vector3(-7.5, 0, 0.5)])


## 上の人は壁の上を渡って見張り台へ。下の人はその下の切り通しへ。
func _cross(a: Array[int], b: int) -> void:
	await _go(b, [Vector3(12.5, 9, -14), Vector3(11.5, 9, -17.5), Vector3(2, 9, -17.5)])
	await _go(b, [Vector3(-11.5, 9, -17.5), Vector3(-11.5, 9, -12.5)])
	await _door("cutting_pillar", false)
	for i in a:
		await _go(i, [Vector3(-5.5, 0, -11), Vector3(6.5, 0, -11.5), Vector3(6.5 + i, 0, -23)])


func _take_jump(i: int) -> void:
	await _go(i, [Vector3(8, 0, -31), Vector3(12, 0, -31.5)])
	await _take(i, "quarry_jump", JUMP)


## a が切り場の板で上の門を開け、b が石置き場へ。
func _open_road(a: int, b: int) -> void:
	await _go(a, [Vector3(4, 0, -23), Vector3(-4.5, 0, -22.5)])
	await _door("road_gate", false)
	await _go(b, [Vector3(-12.5, 9, -17), Vector3(-12.5, 9, -22.5), Vector3(-13.3, 9, -30)])


## b が石を欠け目（z）から落とす。
func _drop_stone(b: int, down: int) -> void:
	await _shove(b, "yard_stone", BACK, down, Vector3(-1.6, -0.5, 0))
	await _shove(b, "yard_stone", RIGHT, 3, Vector3(-1.6, -0.5, 0))


## a が、板のある溝の中で石を受け取って押す。
func _seat_stone(a: int) -> void:
	await _go(a, [Vector3(-4.5, 0, -28.5), Vector3(-6.5, 0, -30), Vector3(-6.5, 0, -33.5)])
	await _shove(a, "yard_stone", RIGHT, 4, Vector3(0.9, -0.5, -1.0))
	await _door("lift_door", false)


func _into_the_lift_room(i: int) -> void:
	await _go(i, [Vector3(5.5, 0, -36.5), Vector3(5.5, 0, -41), Vector3(2.5, 0, -44.5)])


## 台の部屋: first（跳ぶ力を持つ人）が残りを中の棚へ上げてから自分が上がり、順に手渡して全員が上へ。
func _everyone_up(first: int, others: Array[int]) -> void:
	for n in others.size():
		await _walk(first, Vector3(0.5, 0, -44.0))
		await _lift_friend(first, others[n], "room_lift", Vector3(-3.6, 2, -42.5))
		await _walk(others[n], Vector3(-4.4, 2, -40.6 - n))
	var top := first
	await _leap_from(first, "room_lift", Vector3(-0.5, 4, -41.2))
	for i in others:
		await _walk(top, Vector3(-1.6, 4, -41.2))
		await _walk(i, Vector3(-3.4, 2, -41.2))
		await _give(top, i, JUMP)
		await _go(top, [Vector3(0, 4, -40.5), Vector3(0.5, 4, -34)])
		await _go(i, [Vector3(-3.5, 2, -43.6), Vector3(-1.5, 0, -44.5)])
		await _leap_from(i, "room_lift", Vector3(-0.5, 4, -41.2))
		top = i


## 橋: keeper が窓の部屋で支え、先に渡った人が旗の板で迎える。
func _to_the_flag(keeper: int, others: Array[int]) -> void:
	for i in others:
		await _go(i, [Vector3(0, 4, -38), Vector3(0, 4, -21), Vector3(1.5, 4, -17.5)])
	await _door("window_gate", false)
	await _go(keeper, [Vector3(0, 4, -38), Vector3(0, 4, -21), Vector3(-1, 4, -16.7)])
	await _go(keeper, [Vector3(-6, 4, -16.7), Vector3(-7.5, 4, -16.5)])
	await _door("flag_bridge", true)
	# 支えた人が自分で走っても、着くころには沈んでいる
	await _go(keeper, [Vector3(-6, 4, -16.7), Vector3(-1, 4, -16.7)])
	assert_false(_is_closed("flag_bridge"), "the bridge sank behind its keeper")
	await _go(keeper, [Vector3(-6, 4, -16.7), Vector3(-7.5, 4, -16.5)])
	await _door("flag_bridge", true)
	for n in others.size():
		await _go(others[n], [Vector3(0.5, 4, -16), Vector3(0.5, 4, -9)])
		await _walk(others[n], Vector3(0.5 + n * 0.6, 4, -3.5 - n * 1.2))
	await _door("window_gate", false)
	await _go(keeper, [Vector3(-6, 4, -16.7), Vector3(-1, 4, -16.7), Vector3(0.5, 4, -16)])
	await _go(keeper, [Vector3(0.5, 4, -9), Vector3(-1, 4, -5.5)])
	await _assert_cleared_by_everyone(ID)


# --- 通し ---------------------------------------------------------------------


func test_two_split_high_and_low_then_hand_the_jump_down() -> void:
	await _enter(ID, 2)
	await _split(0, 1)
	await _cross([0], 1)
	await _take_jump(0)
	await _open_road(0, 1)
	await _drop_stone(1, 2)
	await _seat_stone(0)
	await _go(1, [Vector3(-11.5, 9, -35.5), Vector3(-8.5, 0, -35.8), Vector3(-2.8, 0, -36)])
	await _into_the_lift_room(1)
	await _go(0, [Vector3(-6.5, 0, -30.5), Vector3(-2.8, 0, -30), Vector3(3.5, 0, -30)])
	await _into_the_lift_room(0)
	await _everyone_up(0, [1])
	await _to_the_flag(1, [0])


## 別の解き方: 門の下に立って 2 人とも掘り場へ降り、横穴を開け合い、跳ぶ力を持った人が階段で上へ回る。
func test_two_go_down_together_and_one_climbs_back_up() -> void:
	await _enter(ID, 2)
	await _walk(0, Vector3(12.5, 9, 8.5))
	await _door("west_gate", false)
	await _go(1, [Vector3(-7.5, 9, 7), Vector3(-7.5, 9, 4.2)])
	await _go(0, [Vector3(-7.0, 9, 7), Vector3(-7.0, 9, 4.2), Vector3(-7.5, 0, 0.5)])
	await _walk(1, Vector3(-8.5, 0, -1))
	await _go(
		0, [Vector3(-5, 0, -11), Vector3(7, 0, -10.5), Vector3(13, 0, -7), Vector3(13.5, 0, -3.5)]
	)
	await _door("low_gate", false)
	await _go(1, [Vector3(-6.5, 0, -13), Vector3(-6.5, 0, -22.5), Vector3(3.5, 0, -23)])
	await _go(1, [Vector3(8.5, 0, -27), Vector3(13.5, 0, -26.5)])
	await _door("low_gate", false)
	await _go(0, [Vector3(13, 0, -7), Vector3(7, 0, -10.5), Vector3(-6.5, 0, -11.5)])
	await _go(0, [Vector3(-6.5, 0, -21.5), Vector3(-4.5, 0, -22.5)])
	await _walk(1, Vector3(12, 0, -31.5))
	await _take(1, "quarry_jump", JUMP)
	await _go(1, [Vector3(8, 0, -28.5), Vector3(-8, 0, -26.5), Vector3(-17.5, 0, -26.5)])
	await _go(1, [Vector3(-17.5, 9, -7.5), Vector3(-13.5, 9, -7.5), Vector3(-13.5, 9, -17)])
	await _door("road_gate", false)
	await _go(1, [Vector3(-12.5, 9, -22.5), Vector3(-13.3, 9, -30)])
	await _drop_stone(1, 5)
	# 板の無い溝に落ちた石を、仕切りの切れ目から通す
	await _walk(0, Vector3(-4.5, 0, -28.5))
	await _shove(0, "yard_stone", RIGHT, 2, Vector3(0.2, -0.5, 1.5))
	await _shove(0, "yard_stone", FORWARD, 3, Vector3(0.2, -0.5, 1.6))
	await _shove(0, "yard_stone", RIGHT, 2, Vector3(0.2, -0.5, 1.6))
	await _door("lift_door", false)
	await _go(1, [Vector3(-11.5, 9, -29.5), Vector3(-8.5, 0, -29.5), Vector3(3.5, 0, -29.5)])
	await _go(0, [Vector3(-6.5, 0, -30.5), Vector3(3.5, 0, -30.5)])
	await _into_the_lift_room(0)
	await _into_the_lift_room(1)
	await _everyone_up(1, [0])
	await _to_the_flag(0, [1])


## 3 人: 2 人が下、1 人が上。台の部屋では、上げてもらった順に跳ぶ力が渡っていく。
func test_three_pass_the_jump_from_ledge_to_ledge() -> void:
	await _enter(ID, 3)
	await _walk(2, Vector3(-4.5, 9, 9.5))
	await _split(0, 1)
	# 残った 1 人の門は、上の人が中の板で開けたまま待つ
	await _go(2, [Vector3(-7.5, 9, 4), Vector3(-6.5, 0, -2)])
	await _cross([0, 2], 1)
	await _take_jump(2)
	await _open_road(0, 1)
	await _drop_stone(1, 2)
	await _seat_stone(0)
	await _go(1, [Vector3(-11.5, 9, -35.5), Vector3(-8.5, 0, -35.8), Vector3(-2.8, 0, -36)])
	await _go(0, [Vector3(-6.5, 0, -30.5), Vector3(-2.8, 0, -30), Vector3(3.5, 0, -30)])
	for i: int in [1, 0, 2]:
		await _into_the_lift_room(i)
	await _everyone_up(2, [0, 1])
	await _to_the_flag(2, [1, 0])


## 4 人: 2 人ずつ。上の組は 1 人が見張り台に残り、もう 1 人が先へ進む。
func test_four_in_pairs() -> void:
	await _enter(ID, 4)
	await _go(2, [Vector3(-4.5, 9, 9.5)])
	await _go(3, [Vector3(9.5, 9, 9.5)])
	await _walk(0, Vector3(-7.5, 9, 8.5))
	await _door("east_gate", false)
	await _go(3, [Vector3(11.8, 9, 7), Vector3(11.8, 9, -4), Vector3(12.5, 9, -14)])
	await _split(0, 1)
	await _go(2, [Vector3(-7.5, 9, 4), Vector3(-6.5, 0, -2)])
	await _go(3, [Vector3(11.5, 9, -17.5), Vector3(2, 9, -17.5), Vector3(-12.5, 9, -18)])
	await _cross([0, 2], 1)
	await _take_jump(2)
	await _walk(1, Vector3(-11.5, 9, -14.5))
	await _open_road(0, 3)
	await _walk(1, Vector3(-12.5, 9, -17))
	await _go(1, [Vector3(-12.5, 9, -22.5), Vector3(-12.0, 9, -29)])
	await _drop_stone(3, 2)
	await _seat_stone(0)
	for i: int in [1, 3]:
		await _go(i, [Vector3(-11.5, 9, -35.5), Vector3(-8.5, 0, -35.8), Vector3(-2.8, 0, -36)])
	await _go(0, [Vector3(-6.5, 0, -30.5), Vector3(-2.8, 0, -30), Vector3(3.5, 0, -30)])
	for i: int in [1, 3, 0, 2]:
		await _into_the_lift_room(i)
	await _everyone_up(2, [0, 1, 3])
	await _to_the_flag(3, [2, 1, 0])


# --- 関所 ---------------------------------------------------------------------


## 1 人では前庭から出られない。もう 1 人の移動をぜんぶ借りて倍の速さで走っても、門が先に閉まる。
func test_one_cannot_leave_the_forecourt_even_with_everyones_moves() -> void:
	await _enter(ID, 4)
	for from: int in [1, 2, 3]:
		await _walk(from, Vector3(-3.5 + from * 1.2, 9, 9.0))
	await _walk(0, Vector3(-1, 9, 8.0))
	for from: int in [1, 2, 3]:
		await _give(from, 0, FORWARD)
	assert_eq(_w(0).ledger.ability_count(FORWARD, 1), 4)
	for run: Array in [
		[Vector3(-7.5, 9, 8.5), "east_gate", Vector3(12.5, 9, 7), Vector3(12.5, 9, 0)],
		[Vector3(12.5, 9, 8.5), "west_gate", Vector3(-7.5, 9, 7), Vector3(-7.5, 0, 0)],
	]:
		await _walk(0, run[0] as Vector3, 0.45)
		await _door(run[1] as String, false)
		await _try(0, run[2] as Vector3, 60)
		assert_false(await _try(0, run[3] as Vector3, 120), "%s shut in time" % run[1])
		assert_gt(_w(0).player.global_position.z, 4.9, "still outside")


## 道の途中の門も、同じ人は開けて通れない。跳ぶ力の無い人は 1 段の縁を越えない。
func test_the_paths_need_each_other() -> void:
	await _enter(ID, 2)
	await _split(0, 1)
	assert_false(await _try(0, Vector3(6.5, 0, -23)), "the pillar stands in the cutting")
	await _walk(1, Vector3(12.5, 9, -3))
	assert_false(await _try(1, Vector3(8.5, 0, -3)), "no jump: the curb holds")
	await _walk(1, Vector3(12.5, 9, -0.5))
	await _cross([0], 1)
	assert_false(await _try(1, Vector3(-12.5, 9, -29)), "the road gate needs the yard plate")
	await _take_jump(0)
	assert_false(await _try(0, Vector3(5.5, 0, -41)), "the lift room needs a stone left behind")


## 手分けをやめて 2 人とも掘り場に落ちても（跳ぶ力がまだ無くても）、横穴を開け合って先へ行ける。
func test_both_in_the_pit_can_still_go_on() -> void:
	await _enter(ID, 2)
	await _split(0, 1)
	await _walk(0, Vector3(-6, 0, -9))
	# 上の人は、回廊の欠けた所からいつでも降りられる
	await _go(1, [Vector3(12, 9, -5.5), Vector3(8.5, 0, -5.5), Vector3(7, 0, -10.5)])
	await _go(1, [Vector3(13, 0, -7), Vector3(13.5, 0, -3.5)])
	await _door("low_gate", false)
	await _go(0, [Vector3(-6.5, 0, -13), Vector3(-6.5, 0, -22.5), Vector3(3.5, 0, -23)])
	await _go(0, [Vector3(8.5, 0, -27), Vector3(13.5, 0, -26.5)])
	await _door("low_gate", false)
	await _go(1, [Vector3(13, 0, -7), Vector3(7, 0, -10.5), Vector3(-6.5, 0, -11.5)])
	await _go(1, [Vector3(-6.5, 0, -22), Vector3(0, 0, -29)])


# --- 人数が減ったとき ----------------------------------------------------------


## 3 人のうち、跳ぶ力を持った人が部屋を出る。力はその場に残り、2 人で拾って続けられる。
func test_the_jump_stays_when_its_holder_leaves() -> void:
	await _enter(ID, 3)
	await _walk(2, Vector3(-4.5, 9, 9.5))
	await _split(0, 1)
	await _go(2, [Vector3(-7.5, 9, 4), Vector3(-6.5, 0, -2)])
	await _cross([0, 2], 1)
	await _take_jump(2)
	await _walk(2, Vector3(8, 0, -30))
	await party.settle(2)
	assert_true(party.directors[2].leave_room())
	await party.until(func() -> bool: return _w(0).ledger.players().size() == 2, "two remain")
	await _walk(0, Vector3(8, 0, -29.6))
	# 残した物（移動 4 つと跳ぶ力）が重なって落ちている。F で 1 つずつ拾う
	for n in 5:
		if not _has(0, JUMP):
			_w(0).interact(null)
			await wait_physics_frames(20)
	assert_true(_has(0, JUMP), "picked up the jump")
	await _open_road(0, 1)


## 2 人のうち 1 人の通信が切れたら、残った人は「最初から」でソロの配置に入り直せる。
func test_the_last_one_restarts_in_the_solo_layout() -> void:
	await _enter(ID, 2)
	await _split(0, 1)
	party.nets[1].close()
	var host := party.host()
	await party.until(func() -> bool: return host.connected_players().size() == 1, "disconnected")
	host.request_restart()
	await wait_physics_frames(20)
	assert_eq(host.stage_id, ID)
	assert_eq(host.world.def.variant.mode(), StageVariant.Mode.SOLO)
	assert_lt(host.world.player.global_position.distance_to(host.world.spawn_for(1)), 1.0)
