extends "res://tests/integration/maze_glide_play.gd"
## 雲の筏（ソロ）の立体迷路。1 つしかない「重い」を、箱と自分とでどう使い回すか。

const STERN := Vector3(3.5, 0, 14.5)
const BOW := Vector3(0.5, 0, -7.5)
const BOAT := Vector3(17.5, 0, 15.5)


## 屋根のある通り道の西（開いている側）へ回りこみ、箱の横に立つ。
func _to_the_gutter() -> void:
	await _route([Vector3(11.5, 12, 7.5), Vector3(5.0, 12, 7.0), Vector3(-0.8, 12, 5.0)])
	await _route([Vector3(-1.0, 12, 3.6), Vector3(-7.5, 12, 3.5), Vector3(-7.5, 12, 7.0)])
	await _walk_to(Vector3(-7.4, 12, 16.5), 0.4)


## 板の南（開いている側）へ戻る。
func _back_to_the_plate() -> void:
	await _route([Vector3(-7.5, 12, 7.0), Vector3(-7.5, 12, 3.5), Vector3(-1.0, 12, 3.6)])
	await _route([Vector3(-0.8, 12, 6.5), Vector3(-2.6, 12, 7.2)])


## 箱から重いを抜き、風に運ばれた箱を板へ押しこむ。
func _send_the_anchor() -> void:
	await _enter("o2_2")
	await _to_the_gutter()
	await _recall_all_from("anchor")
	_unbag(HEAVY)
	assert_true(await _until_cell("anchor", Vector3i(-6, 12, 5)), "the wind took the box")
	await _back_to_the_plate()
	for i in 3:
		await _push_block("anchor", RIGHT)
	assert_true(await _until_cell("anchor", Vector3i(-3, 12, 5)), "on the plate")
	assert_false(await _wait_door("bulkhead", false, 60), "the box alone is too light")


## 重くなって横風の帆桁を渡り、風船をかばんに入れる。
func _fetch_the_balloon() -> void:
	await _walk_to(Vector3(-0.3, 12, 14.5), 0.5)
	await _spiral_way(STERN, 3.3, 45, 45, 11, 1, 1)
	await _route([Vector3(8.0, 0, 15.0), Vector3(7.0, 0, 11.5)])
	await _route([Vector3(1.5, 0, 10.6), Vector3(1.5, 0, 6.0), Vector3(1.5, 0, -3.5)])
	await _walk_to(Vector3(3.8, 0, -5.5), 0.5)
	await _pick_to_bag(Vector3(3.5, 0, -9.5), FLOAT)
	await _walk_to(Vector3(3.8, 0, -5.5), 0.5)


## 箱に重いを返し、羊を帰して、舳先の窓から 2 回に分けて滑空する。
func _weigh_down_and_leave() -> void:
	await _walk_to(Vector3(-2.6, 12, 8.0), 0.5)
	_lend(_block("anchor"), _slot_of(HEAVY), TriggerMode.Kind.NONE)
	assert_true(await _wait_door("bulkhead", false), "heavy enough")
	await _route([Vector3(5.0, 12, 7.5), Vector3(7.5, 12, 11.0), Vector3(7.9, 17, 18.5)])
	await _walk_to(Vector3(-4.5, 17, 18.5), 0.4)
	await _give_creature("lamb", [_slot_of(RIGHT), _slot_of(JUMP)])
	assert_true(await _wait_wish("lamb"), "the lamb is home")
	await _walk_to(Vector3(5.0, 17, 18.5), 0.4)
	await _recall_creature("lamb")
	await _route([Vector3(7.9, 17, 18.5), Vector3(7.5, 12, 11.0), Vector3(5.0, 12, 7.5)])
	await _route([Vector3(0.5, 12, 6.5), Vector3(0.5, 12, 0.3), Vector3(-6.5, 12, 0.3)])
	await _route([Vector3(-6.7, 17, -5.5), Vector3(-5.0, 17, -9.5), Vector3(-3.5, 17, -14.0)])
	_unbag(FLOAT)
	await _lands(Vector3(0.5, 17, -17.5), Vector3(0.5, 12, -27.5))
	await _lands(Vector3(0.5, 12, -28.5), Vector3(0.5, 7, -41.0), 4.5)
	await _walk_into_goal()
	assert_true(await _cleared())


## 解き方 1: 重いまま、来た帆桁を戻る（風船はかばんの中）。
func test_heavy_both_ways() -> void:
	await _send_the_anchor()
	await _fetch_the_balloon()
	await _route([Vector3(1.5, 0, -3.5), Vector3(1.5, 0, 6.0), Vector3(1.5, 0, 9.5)])
	await _route([Vector3(7.0, 0, 11.5), Vector3(8.0, 0, 15.0)])
	await _spiral_way(STERN, 3.3, 45, 45, 1, 12, 1)
	await _weigh_down_and_leave()


## 解き方 2: 重いをかばんへしまい、風船で横風に乗って船の下を抜け、ボートの真下へ降りる。
func test_riding_the_gale_back_to_the_boat() -> void:
	await _send_the_anchor()
	await _fetch_the_balloon()
	_bag(HEAVY)
	_unbag(FLOAT)
	await _lands(Vector3(3.8, 0, -4.6), Vector3(15.5, -6, 7.0), 5.0)
	_bag(FLOAT)
	await _walk_to(Vector3(15.2, -6, 10.2), 0.5)
	await _spiral_way(BOAT, 3.3, 225, 45, -5, 12, -5)
	await _route([Vector3(14.0, 12, 10.0), Vector3(12.0, 12, 7.5), Vector3(5.0, 12, 7.5)])
	_unbag(HEAVY)
	await _weigh_down_and_leave()


## 関所: 重くないと帆桁は渡れない。
func test_the_gale_and_the_long_gap() -> void:
	await _enter("o2_2")
	await _route(
		[
			Vector3(11.5, 12, 7.5),
			Vector3(5.0, 12, 7.5),
			Vector3(-2.8, 12, 9.5),
			Vector3(-0.3, 12, 14.5)
		]
	)
	await _spiral_way(STERN, 3.3, 45, 45, 11, 1, 1)
	await _route([Vector3(8.0, 0, 15.0), Vector3(7.0, 0, 11.5)])
	await _walk_to(Vector3(1.5, 0, 10.6), 0.4)
	assert_false(await _try_walk_to(Vector3(1.5, 0, -3.5), 0.5, 300), "blown off the yard")


## 関所: 雲の段が無いと、舳先の窓から旗の月へは届かない。
func test_one_glide_is_not_enough() -> void:
	await _send_the_anchor()
	await _fetch_the_balloon()
	_bag(HEAVY)
	await _spiral_way(BOW, 3.3, 130, 45, 1, 12, 1)
	await _route(
		[
			Vector3(5.5, 12, -11.5),
			Vector3(5.8, 12, 0.3),
			Vector3(-6.5, 12, 0.3),
			Vector3(-6.7, 17, -5.5)
		]
	)
	await _route([Vector3(-5.0, 17, -9.5), Vector3(-3.5, 17, -14.0)])
	_unbag(FLOAT)
	var at := await _glide_down_to(Vector3(0.5, 17, -17.5), Vector3(0.5, 7, -41.0), 2.0)
	assert_lt(at.y, 6.0, "the head wind is too long (%s)" % at)


## 詰まない: 箱に右とジャンプを渡し続けても、低い屋根で浮けず、ふちを越えない。いつもの手順で板へ運べる。
func test_a_jumping_anchor_stays_in_its_gutter() -> void:
	await _enter("o2_2")
	await _to_the_gutter()
	await _hop_and_press_right(240)
	await _recall_all_from("anchor")
	assert_true(await _until_cell("anchor", Vector3i(-5, 12, 5)), "the wind still takes it")
	await _back_to_the_plate()
	await _hop_and_press_right(300)
	assert_true(await _until_cell("anchor", Vector3i(-3, 12, 5)), "it stops on the plate")
	await _recall_all_from("anchor")
	_unbag(HEAVY)
	_lend(_block("anchor"), _slot_of(HEAVY), TriggerMode.Kind.NONE)
	assert_true(await _wait_door("bulkhead", false), "and still opens the bulkhead")


## 箱に右とジャンプを繰り返しで渡し、frames のあいだ見張る。
func _hop_and_press_right(frames: int) -> void:
	var box := _block("anchor")
	_lend(box, _slot_of(RIGHT), TriggerMode.Kind.REPEAT)
	_lend(box, _slot_of(JUMP), TriggerMode.Kind.REPEAT)
	var highest := box.global_position.y
	for i in frames:
		highest = maxf(highest, box.global_position.y)
		await tree.physics_frame
	assert_lt(highest, 12.9, "the low roof holds it down")
