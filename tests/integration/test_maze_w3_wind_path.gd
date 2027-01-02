extends "res://tests/integration/sky_play.gd"
## 風の通り道（ソロ）の立体迷路。石を手前の板で止めて中から上がる道と、石で跳んで風に乗る道。

const ID := World3Stages.WIND_PATH_ID
const GUST := Vector3(-15.5, 4.5, 4.5)
const VALLEY := Vector3(-8.0, 5.0, -1.5)
const CREST := Vector3(1.5, 13.0, -9.5)
const NEAR := Vector3i(-3, 4, -8)
const FAR := Vector3i(17, 4, -8)


## 風が吹き始めるのを待って、縁から跳ぶ。
func _with_the_wind(probe: Vector3, from: Vector3, edge: Vector3, land: Vector3) -> void:
	await _walk_to(from, 0.25)
	if not get_failures().is_empty():
		return
	assert_true(await _wait_wind(probe, false), "calm")
	assert_true(await _wait_wind(probe, true), "the gust starts")
	assert_true(
		await _run_and_jump(from, edge, land), "carried over, at %s" % _me().global_position
	)


func _to_the_foot() -> void:
	await _enter(ID)
	await _with_the_wind(
		GUST, Vector3(-15.5, 4, 9.6), Vector3(-15.5, 4, 7.3), Vector3(-15.5, 4, 0.5)
	)


## 石を横道へ押し入れて、風にまかせる。
func _give_it_to_the_wind(rests: Vector3i) -> void:
	await _shove("wind_stone", FORWARD, 5, Vector3(0, -0.5, 1.6))
	await _stone_rests(rests)


func _stone_rests(cell: Vector3i) -> void:
	for i in 4200:
		if _block("wind_stone").cell() == cell:
			break
		await tree.physics_frame
	assert_eq(_block("wind_stone").cell(), cell, "the wind carried the stone")


func _up_the_inside() -> void:
	await _route([Vector3(-15.5, 4, -8.5), Vector3(-19.5, 4, -8.5), Vector3(-19.5, 4, -14.5)])
	for i in 8:
		await _walk_to(Vector3(-17.5 + i, 5 + i, -14.5))
	await _route([Vector3(-9.0, 12, -14.5), Vector3(-8.5, 12, -10.5)])


## 石に乗って待ち、谷の風が吹いている（または止んでいる）ときに跳ぶ。
func _vault_to_the_ledge(windy: bool) -> bool:
	await _shove("wind_stone", RIGHT, 4, Vector3(0, -0.5, 1.6))
	await _walk_to(_block("wind_stone").global_position + Vector3(0, -0.5, 1.6), 0.4)
	assert_true(await _wait_wind(VALLEY, not windy), "before the change")
	assert_true(await _wait_wind(VALLEY, windy), "now")
	return await _vault_reaches("wind_stone", Vector3(-4.2, 10, -3.0), 8.0)


## 尾根の上: うさぎに A とジャンプを渡して見晴らしへ。乗ると風止めが沈む。
func _bunny_up() -> void:
	await _walk_to(Vector3(-10.4, 12, -10.2), 0.4)
	await _give_creature("bunny", [_slot_of(LEFT), _slot_of(JUMP)])
	assert_true(await _wait_wish("bunny"), "the bunny is on its lookout")
	await _walk_to(Vector3(-14.5, 12, -9.6), 0.4)
	await _recall_creature("bunny")
	assert_true(await _wait_door("wind_stop", false), "the wind stop sank")


func _over_the_crest_and_up() -> void:
	await _with_the_wind(
		CREST, Vector3(-4.5, 12, -9.5), Vector3(-1.4, 12, -9.5), Vector3(5.0, 12, -9.5)
	)
	assert_true(await _wait_door("lookout_door", false), "the far plate holds the door open")
	await _walk_to(Vector3(8.4, 12, -9.5), 0.4)
	await _climb_helix(Vector3(12.5, 0, -9.5), 3.4, PI, 12, 18)
	await _walk_into_goal()
	assert_true(await _cleared())


func test_stop_the_stone_then_let_it_go() -> void:
	await _to_the_foot()
	await _shove("wind_stone", RIGHT, 2, Vector3(-0.4, -0.5, 1.6))
	await _give_it_to_the_wind(NEAR)
	assert_true(await _wait_door("stair_door", false), "the near plate opened the stairs")
	await _up_the_inside()
	await _bunny_up()
	await _stone_rests(FAR)
	await _over_the_crest_and_up()


func test_vault_into_the_wind_first() -> void:
	await _to_the_foot()
	assert_true(await _vault_to_the_ledge(true), "on the ledge")
	await _route([Vector3(-3.0, 11, -5.4), Vector3(-4.5, 12, -8.0)])
	await _bunny_up()
	# 風止めは沈んだまま。すそへ飛び降りて、石を風に渡すと奥の板まで行く
	await _route([Vector3(-17.0, 12, -6.5), Vector3(-17.0, 4, -2.5)])
	await _shove("wind_stone", LEFT, 1, Vector3(0, -0.5, 1.6))
	await _give_it_to_the_wind(FAR)
	await _up_the_inside()
	await _over_the_crest_and_up()


## 関所: 風が無ければ、石で跳んでも岩棚に届かない。
func test_gate_the_ledge_needs_the_wind() -> void:
	await _to_the_foot()
	assert_false(await _vault_to_the_ledge(false), "short of the ledge")


## 関所: 風が止んでいるあいだは、岩棚へも、尾根の切れ目の向こうへも届かない。
func test_gate_nothing_crosses_in_the_calm() -> void:
	await _enter(ID)
	await _walk_to(Vector3(-15.5, 4, 9.6), 0.25)
	assert_true(await _wait_wind(GUST, true), "a gust")
	assert_true(await _wait_wind(GUST, false), "calm")
	var over := await _run_and_jump(
		Vector3(-15.5, 4, 9.6), Vector3(-15.5, 4, 7.3), Vector3(-15.5, 4, 0.5)
	)
	assert_false(over, "5 is too far in the calm")
	assert_lt(_me().global_position.y, 1.0, "caught by the low isle")
	await _route([Vector3(-11.5, 0, 4.5), Vector3(-4.0, 0, 6.5), Vector3(-3.5, 0, 10.5)])
	await _route([Vector3(-9.5, 4, 10.5), Vector3(-15.5, 4, 10.5)])


## 案内: 追い風の空の手前で「風が吹いたら跳ぶ」。風の中を跳んだら消える。
func test_the_first_gap_teaches_the_wind() -> void:
	await _enter(ID)
	await _attach_hud()
	await _walk_to(Vector3(-15.5, 4, 8.6), 0.3)
	assert_eq(_shown(), PackedStringArray(["風が吹いたら跳ぶ"]))
	assert_true(await _wait_wind(GUST, false), "calm")
	assert_true(await _wait_wind(GUST, true), "the gust starts")
	_face(Vector3(-15.5, 4, 0.5))
	_me().move_intent = Vector2(0, 1)
	for i in 120:
		_shown()
		if _me().is_on_floor() and _me().global_position.z < 7.4:
			w.press_action(JUMP)
		if _me().global_position.z < 1.5:
			break
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_false(hud.hints.should_show("wind"), "learned by jumping in the wind")
