extends "res://tests/integration/sky_play.gd"
## 谷越えリレー（ソロ）の立体迷路。石を対岸へ運ぶ道と、発射台そのものを重しにする道。

const ID := World3Stages.GAP_RELAY_ID
const PLATE := Vector3i(12, 7, 4)


## 谷ごしに発射台へ「投げる」を渡し、橋を渡って東の棚へ。
func _over_the_first_bridge() -> void:
	await _enter(ID)
	await _walk_to(Vector3(-5.6, 8, 4.6))
	await _lend_by_throwing(_block("launcher"), _slot_of(THROW))
	assert_true(await _wait_until_rung("first_bell"), "the launcher rang the bell")
	assert_true(await _wait_door("first_bridge", true), "the bridge rose")
	await _route([Vector3(-5.5, 8, 1.6), Vector3(4.4, 8, 1.6), Vector3(6.8, 7, 2.4)])


## 岩の中の段で東の崖の上へ出て、レバーで 2 本目の橋を架け、西へ渡る。
func _up_and_over_the_second() -> void:
	assert_true(await _wait_door("stair_door", false), "the plate opened the stairs")
	await _route([Vector3(12.5, 7, 0.5), Vector3(16.5, 7, -0.5)])
	for i in 8:
		await _walk_to(Vector3(16.5, 8 + i, -1.5 - i))
	await _route([Vector3(16.0, 15, -11.0), Vector3(7.9, 15, -9.6)])
	await _pull_the_lever()
	await _route([Vector3(5.5, 15, -10.5), Vector3(-6.5, 15, -10.0)])


func _pull_the_lever() -> void:
	if get_failures().is_empty():
		w.interact(null)
		assert_true(await _wait_door("second_bridge", true), "the lever keeps the bridge up")


func _up_and_over_the_third() -> void:
	await _route([Vector3(-13.5, 15, -5.5), Vector3(-16.5, 15, -5.0)])
	for i in 7:
		await _walk_to(Vector3(-16.5, 16 + i, -3.5 + i))
	await _route([Vector3(-15.5, 22, 5.0), Vector3(-6.0, 22, 5.5)])
	assert_true(_door_closed("third_bridge"), "the third bridge is up")
	await _walk_to(Vector3(6.5, 22, 5.5))
	await _walk_into_goal()
	assert_true(await _cleared())


func test_relay_the_stone_and_keep_the_launcher_shooting() -> void:
	await _over_the_first_bridge()
	# 発射台が撃っているあいだに戻って、石を対岸へ
	await _route([Vector3(4.4, 8, 1.6), Vector3(-6.0, 8, 1.6), Vector3(-10.5, 8, 5.0)])
	await _shove("west_stone", FORWARD, 1, Vector3(0, -0.5, 1.6))
	await _shove("west_stone", RIGHT, 17, Vector3(-1.6, -0.5, 0))
	await _walk_to(Vector3(6.6, 7, 3.6), 0.5)
	await _shove("west_stone", RIGHT, 6, Vector3(0, -0.5, 1.6))
	await _shove("west_stone", BACK, 2, Vector3(1.4, -0.5, 0.6))
	assert_eq(_block("west_stone").cell(), PLATE, "the stone crossed the valley")
	# 発射台は岩屋の縁へ。奥の鐘を鳴らし続ける
	await _walk_to(Vector3(8.6, 7, 1.6), 0.5)
	await _disarm("launcher")
	await _shove("launcher", RIGHT, 4, Vector3(0, -0.5, 1.6))
	await _shove("launcher", FORWARD, 5, Vector3(0, -0.5, 1.6))
	assert_eq(_block("launcher").cell(), Vector3i(11, 7, -5), "at the very edge")
	await _arm("launcher")
	assert_true(await _wait_until_rung("cave_bell"), "the ball reached the far bell")
	await _up_and_over_the_second()
	await _give_creature("lamb", [_slot_of(LEFT)])
	assert_true(await _wait_wish("lamb"), "the lamb is on its rock")
	await _up_and_over_the_third()


func test_the_launcher_is_a_weight_too() -> void:
	await _over_the_first_bridge()
	await _walk_to(Vector3(8.6, 7, 1.6), 0.5)
	await _disarm("launcher")
	await _shove("launcher", RIGHT, 5, Vector3(0, -0.5, -1.6))
	await _shove("launcher", BACK, 4, Vector3(0, -0.5, -1.6))
	assert_eq(_block("launcher").cell(), PLATE, "on the plate")
	await _up_and_over_the_second()
	await _give_creature("lamb", [_slot_of(LEFT)])
	assert_true(await _wait_wish("lamb"), "the lamb is on its rock")
	await _walk_to(Vector3(-13.0, 15, -7.0))
	await _lend_by_throwing(_creature("lamb"), _slot_of(THROW))
	assert_true(await _wait_until_rung("nut_bell"), "the nut rang the bell")
	await _up_and_over_the_third()


## 関所: 橋が無ければ谷は越えられず、谷底から石で跳んでも東の棚に届かない。落ちた人は段で戻れる。
func test_gate_the_valley_floor_leads_only_back() -> void:
	await _enter(ID)
	await _shove("west_stone", FORWARD, 1, Vector3(0, -0.5, 1.6))
	await _shove("west_stone", RIGHT, 7, Vector3(-1.6, -0.5, 0))
	await wait_physics_frames(90)
	assert_lt(_block("west_stone").cell().y, 1, "the stone fell into the valley")
	await _walk_to(Vector3(-4.4, 8, 4.4), 0.4)
	await _walk_to(Vector3(-0.5, -1, 5.5), 0.6)
	assert_lt(await _ride_height("west_stone"), 6.7, "the east shelf is at 7")


## 案内: 東の崖のレバーのそばで「レバー」。倒すと 2 本目の橋が架かったままになる。
func test_the_lever_is_taught_beside_it() -> void:
	await _over_the_first_bridge()
	await _walk_to(Vector3(8.6, 7, 1.6), 0.5)
	await _disarm("launcher")
	await _shove("launcher", RIGHT, 5, Vector3(0, -0.5, -1.6))
	await _shove("launcher", BACK, 4, Vector3(0, -0.5, -1.6))
	assert_true(await _wait_door("stair_door", false), "the plate opened the stairs")
	await _route([Vector3(12.5, 7, 0.5), Vector3(16.5, 7, -0.5)])
	for i in 8:
		await _walk_to(Vector3(16.5, 8 + i, -1.5 - i))
	await _route([Vector3(16.0, 15, -11.0), Vector3(7.9, 15, -9.6)])
	await _attach_hud()
	assert_true(_shown().has("レバー"), str(_shown()))
	await _pull_the_lever()


## 関所: 西の棚の石で跳んでも、2 本目の橋の段（15）には上がれない。
func test_gate_the_middle_shelf_is_just_out_of_reach() -> void:
	await _enter(ID)
	await _shove("west_stone", FORWARD, 2, Vector3(0, -0.5, 1.6))
	await _shove("west_stone", RIGHT, 6, Vector3(-1.6, -0.5, 0))
	assert_eq(_block("west_stone").cell(), Vector3i(-5, 8, 1), "at the north edge")
	assert_false(await _vault_reaches("west_stone", Vector3(-5.8, 15, -4.6), 6.0), "too high")


## せり上がった橋の北へ落ちても、岩の根もとをくぐって西の棚へ戻れる。
func test_a_fall_behind_the_bridge_is_not_a_trap() -> void:
	await _over_the_first_bridge()
	await _route([Vector3(5.6, 8, -1.0), Vector3(2.0, -1, -1.5), Vector3(-5.5, -1, -1.2)])
	await _route(
		[
			Vector3(-5.5, -1, 4.5),
			Vector3(0.0, -1, 5.0),
			Vector3(0.0, -1, 14.8),
			Vector3(-2.0, -1, 14.8)
		]
	)
	for i in 3:
		await _walk_to(Vector3(-2.0, i, 13.5 - i))
	await _walk_to(Vector3(-3.5, 2, 11.5), 0.3)
	await _walk_to(Vector3(-3.5, 3, 10.5), 0.4)
	for i in 5:
		await _walk_to(Vector3(-3.5, 4 + i, 9.5 - i), 0.4)
	await _walk_to(Vector3(-6.5, 8, 5.5))


## 詰み防止: 発射台を西へ押しても、谷側のふちで止まる。人はふちを跳んで越えられる。
func test_the_launcher_cannot_be_lost_in_the_valley() -> void:
	await _over_the_first_bridge()
	await _walk_to(Vector3(8.6, 7, 1.6), 0.5)
	await _disarm("launcher")
	await _shove("launcher", LEFT, 4, Vector3(0, -0.5, 1.6))
	assert_eq(_block("launcher").cell(), Vector3i(6, 7, 0), "the rim stops it beside the bell")
	await _shove("launcher", BACK, 2, Vector3(1.6, -0.5, 0))
	await _shove("launcher", LEFT, 2, Vector3(1.6, -0.5, 0))
	assert_eq(_block("launcher").cell(), Vector3i(6, 7, 2), "and where the bridge lands")
