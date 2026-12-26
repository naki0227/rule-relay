extends "res://tests/integration/maze_side_play.gd"
## 重さくらべの秤（ソロ）の立体迷路。西の皿の重さで、渡れる腕が入れかわる。

const WEST_DROP: Array[Vector3] = [Vector3(-18.0, 15, 0.5), Vector3(-22.4, 8, 0.5)]
const TO_THE_WEST_SHELF: Array[Vector3] = [
	Vector3(0.5, 15, 8.0), Vector3(-6.0, 15, 6.0), Vector3(-7.8, 15, 0.5), Vector3(-15.8, 15, 0.5)
]


## 西の棚で A を取り、皿へ降りて「重い」を拾う。
func _down_to_the_west_pan() -> void:
	await _route(TO_THE_WEST_SHELF)
	await _pick(Vector3(-17.5, 15, 2.5), LEFT)
	await _route(WEST_DROP)
	await _pick(Vector3(-20.5, 8, 4.5), HEAVY)


## 皿の箱を板へ送り、いまある力を回収する。
func _box_onto_the_plate(key: String, x: float) -> void:
	await _walk_to(Vector3(x, 8, 4.0), 0.4)
	for i in 3:
		await _push_block(key, FORWARD)
	await _walk_to(_block(key).global_position + Vector3(0, -0.5, 1.8), 0.4)


func _load(key: String) -> void:
	await _lend(_block(key), _slot_of(HEAVY), TriggerMode.Kind.NONE)
	await wait_physics_frames(60)


## 西の皿 → 低い腕 → 柱の中のらせん → 上の輪。
func _low_way_up() -> void:
	await _route([Vector3(-14.6, 8, 1.4), Vector3(-7.8, 8, 0.5), Vector3(-6.0, 8, -6.0)])
	await _climb_the_mast()


func _climb_the_mast() -> void:
	await _route([Vector3(0.5, 8, -7.5), Vector3(0.5, 8, -3.0)])
	await _climb_spiral(Vector3(0.5, 0, 0.5), 3.3, 270, 25.714, Vector2i(8, 15))
	await _route([Vector3(0.5, 15, 7.8)])


## 高くなった東の腕を渡り、棚で「投げる」を取る。
func _to_the_east_shelf() -> void:
	await _route([Vector3(6.5, 15, 5.0), Vector3(8.0, 15, 0.5), Vector3(16.0, 15, 0.5)])
	await _pick(Vector3(17.5, 15, 2.5), RuleAction.Kind.THROW)
	await _walk_to(Vector3(19.5, 15, -0.6), 0.3)


func _back_to_the_ring() -> void:
	await _route([Vector3(16.0, 15, 0.5), Vector3(8.0, 15, 0.5)])


## 西の皿へ戻り、箱の「重い」を取り返して、自分の重さで腕を下げて出る。
func _fetch_the_weight() -> void:
	await _route([Vector3(6.0, 15, 6.0), Vector3(0.5, 15, 8.0), Vector3(0.5, 15, 3.4)])
	await _down_the_mast()
	await _route([Vector3(-6.0, 8, -6.0), Vector3(-7.8, 8, 0.5), Vector3(-14.6, 8, 0.9)])
	await _recall_all_from("west_box")
	await _walk_to(Vector3(-14.7, 8, 0.7), 0.3)


func _down_the_mast() -> void:
	for i in 8:
		var angle := deg_to_rad(90 - 25.714 * i)
		await _walk_to(Vector3(0.5 + cos(angle) * 3.3, 15 - i, 0.5 + sin(angle) * 3.3), 0.5)
	await _route([Vector3(0.5, 8, -7.5)])


## 低い輪を東へ回り、低い腕で東の皿へ。
func _into_the_east_pan() -> void:
	await _route([Vector3(6.0, 8, -6.0), Vector3(7.8, 8, 0.5), Vector3(14.6, 8, 1.5)])


func _the_kid_and_the_flag() -> void:
	await _route([Vector3(-6.0, 15, 6.0), Vector3(-7.8, 15, 0.5), Vector3(-6.0, 15, -6.0)])
	await _route([Vector3(0.5, 15, -8.0)])
	assert_true(await _wait_door("chime_gate", false), "the gate is held open")
	await _route([Vector3(0.5, 15, -15.5)])
	await _give_creature("kid", [_slot_of(LEFT), _slot_of(JUMP)])
	assert_true(await _wait_wish("kid"), "the kid is home")
	await _walk_to(Vector3(-4.5, 15, -16.6), 0.4)
	await _recall_creature("kid")
	await _route([Vector3(0.5, 15, -17.0), Vector3(0.5, 15, -21.0)])
	await _climb_spiral(Vector3(0.5, 0, -23.5), 3.3, 141.43, 51.43, Vector2i(16, 22))
	await _route([Vector3(0.5, 22, -19.0), Vector3(0.5, 22, -6.0), Vector3(3.5, 22, -4.5)])
	await _walk_into_goal()
	assert_true(await _cleared())


## 解き方 1: 発射台に「投げる」を持たせてから送り出し、重りを手で東の皿へ運ぶ。
func test_the_launcher_leaves_with_its_shot() -> void:
	await _enter("o1_3")
	await _down_to_the_west_pan()
	await _box_onto_the_plate("west_box", -15.5)
	await _load("west_box")
	await _low_way_up()
	await _to_the_east_shelf()
	await _lend(_block("launcher"), _slot_of(RuleAction.Kind.THROW), REPEAT)
	await _push_block("launcher", FORWARD)
	assert_true(await _until_cell("launcher", Vector3i(13, 15, -17)))
	assert_true(await _wait_until_rung("chime"), "its shots reach the bell")
	await _back_to_the_ring()
	await _fetch_the_weight()
	await _route([Vector3(-7.8, 8, 0.5), Vector3(-6.0, 8, -6.0), Vector3(0.5, 8, -7.8)])
	await _into_the_east_pan()
	await _box_onto_the_plate("east_box", 16.5)
	await _load("east_box")
	await _route([Vector3(14.6, 8, 1.5), Vector3(7.8, 8, 0.5), Vector3(6.0, 8, -6.0)])
	await _climb_the_mast()
	await _the_kid_and_the_flag()


## 解き方 2: 東の箱を先に板へ載せておき、重りも「投げる」も輪の上から投げて渡す。
func test_everything_is_thrown_from_the_ring() -> void:
	await _enter("o1_3")
	await _route([Vector3(0.5, 15, 8.0), Vector3(0.5, 15, 3.4)])
	await _down_the_mast()
	await _into_the_east_pan()
	await _box_onto_the_plate("east_box", 16.5)
	await _route([Vector3(14.6, 8, 1.5), Vector3(7.8, 8, 0.5), Vector3(6.0, 8, -6.0)])
	await _climb_the_mast()
	await _down_to_the_west_pan()
	await _box_onto_the_plate("west_box", -15.5)
	await _load("west_box")
	await _low_way_up()
	await _to_the_east_shelf()
	await _push_block("launcher", FORWARD)
	assert_true(await _until_cell("launcher", Vector3i(13, 15, -17)))
	await _back_to_the_ring()
	await _fetch_the_weight()
	await _route([Vector3(-7.8, 8, 0.5), Vector3(-6.0, 8, -6.0), Vector3(0.5, 8, -7.8)])
	await _route([Vector3(6.0, 8, -6.0), Vector3(8.0, 8, -0.5)])
	await _lend_by_throwing(_block("east_box"), _slot_of(HEAVY))
	await _route([Vector3(6.0, 8, -6.0)])
	await _climb_the_mast()
	await _route([Vector3(6.5, 15, 5.0), Vector3(8.0, 15, 0.5), Vector3(7.5, 15, -5.5)])
	await _lend_by_throwing(_block("launcher"), _slot_of(RuleAction.Kind.THROW))
	assert_true(await _wait_until_rung("chime"), "a launcher armed from afar")
	await _route([Vector3(8.0, 15, 0.5), Vector3(6.0, 15, 6.0), Vector3(0.5, 15, 8.0)])
	await _the_kid_and_the_flag()


## 関所: 東の棚へは西が重いときしか渡れない。軽い箱では傾かず、落ちても柱の足もとへ戻れる。
func test_the_beam_asks_for_real_weight() -> void:
	await _enter("o1_3")
	await _route([Vector3(0.5, 15, 8.0), Vector3(6.5, 15, 5.0), Vector3(8.6, 15, 0.5)])
	_me().move_intent = _steer(Vector3(15.5, 15, 0.5))
	await wait_physics_frames(4)
	w.press_action(JUMP)
	await _try_walk_to(Vector3(15.5, 15, 0.5), 0.4, 120)
	assert_lt(_me().global_position.y, 14.0, "the shelf is too far")
	await _walk_to(Vector3(14.6, 8, 1.5), 0.5)
	await _box_onto_the_plate("east_box", 16.5)
	assert_true(_door_closed("chime_gate"), "one crate is not four people")
	await _walk_to(Vector3(20.5, 8, 5.6), 0.4)
	await _walk_to(Vector3(20.5, 4, 8.5), 0.5)
	await _route([Vector3(0.5, 4, 8.5), Vector3(0.5, 4, 3.4)])
