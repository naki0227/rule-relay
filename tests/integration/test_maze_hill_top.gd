extends "res://tests/integration/maze_play.gd"
## 丘の上の旗（1-5 ソロ）: 段々畑の丘と粉ひきの塔。石を下から連れて上がる道、地下の粉倉から上の石を使う道、
## 橋そのものを昇降機にする道。

const HILL := "hill_top"
const EAST := Vector3(1.4, -0.5, 0)


## 石に乗って 2 段上の畑へ。
func _hop_up(key: String, onto: Vector3) -> void:
	await _climb_on(key)
	await _walk_to(onto)


## 下の原っぱの石を、足場にしては引き上げて、三段めの畑まで連れていく。
func _bring_the_field_stone() -> void:
	await _shove("field_stone", FORWARD, 3, Vector3(1.2, -0.5, 1.2))
	await _hop_up("field_stone", Vector3(-6.5, 2, 0.4))
	await _hop_block("field_stone", FORWARD)
	assert_eq(_block("field_stone").cell(), Vector3i(-7, 2, 1), "the stone follows")
	await _shove("field_stone", FORWARD, 3, EAST)
	await _shove("field_stone", LEFT, 3, EAST)
	await _walk_to(_block("field_stone").global_position + Vector3(0, -0.5, 1.8), 0.4)
	await _slide("field_stone", FORWARD)
	print("    crossing at ", _block("field_stone").cell())
	await _hop_up("field_stone", Vector3(-9.5, 4, -8.0))
	await _hop_block("field_stone", FORWARD)
	assert_eq(_block("field_stone").cell(), Vector3i(-10, 4, -7), "up at the crossing")
	await _push_block("field_stone", FORWARD)
	await _slide("field_stone", RIGHT)
	assert_eq(_block("field_stone").cell(), Vector3i(-6, 4, -8), "it stops at the stepping rock")
	await _hop_block("field_stone", RIGHT)
	assert_eq(_block("field_stone").cell(), Vector3i(-5, 5, -8), "on the stepping rock")
	await _over([Vector2(-6.2, -6.2), Vector2(-3.4, -6.2)], 4)
	await _walk_to(Vector3(-3.4, 5, -7.6), 0.3)
	await _push_block("field_stone", FORWARD)
	await _push_block("field_stone", FORWARD)
	await _push_block("field_stone", RIGHT)
	assert_eq(_block("field_stone").cell(), Vector3i(-4, 5, -10))
	await _hop_up("field_stone", Vector3(-3.5, 7, -12.0))
	await _walk_to(Vector3(-2.2, 7, -11.6))
	await _hop_block("field_stone", FORWARD)
	assert_eq(_block("field_stone").cell(), Vector3i(-4, 7, -11), "in the third field")


func test_bring_the_stone_up_with_you() -> void:
	await _enter(HILL)
	await _bring_the_field_stone()
	await _slide("field_stone", FORWARD)
	assert_eq(_block("field_stone").cell(), Vector3i(-4, 7, -16))
	await _hop_up("field_stone", Vector3(-3.5, 9, -17.5))
	await _walk_to(Vector3(-2.0, 9, -17.5))
	await _hop_block("field_stone", FORWARD)
	await _shove("field_stone", FORWARD, 1, EAST)
	await _slide("field_stone", LEFT)
	assert_true(_rests_on("mill_plate"))
	assert_true(await _wait_door("mill_bridge", true))
	await _up_the_mill()
	await _route([Vector3(8.5, 17, -25.5), Vector3(16, 17, -26)])
	await _walk_into_goal()
	assert_true(await _cleared())


func _out_of_the_cellar() -> void:
	await _over([Vector2(8, 8.5), Vector2(10.5, 8.5), Vector2(10.5, 2.5)], -3)
	await _route([Vector3(10.5, -3, -13.5), Vector3(3.5, -3, -16.0), Vector3(3.5, -3, -21)])
	await _over([Vector2(-3, -20.8), Vector2(-10.6, -20.0), Vector2(-10.6, -18.8)], 2)
	await _leap_from("cellar_lift", Vector3(-10.5, 7, -17.0))


func _upper_stone_to_the_plate() -> void:
	await _over([Vector2(-6, -13.5), Vector2(8.2, -13.7)], 7)
	await _hop_block("upper_stone", LEFT)
	assert_eq(_block("upper_stone").cell(), Vector3i(8, 7, -16))
	await _shove("upper_stone", LEFT, 5, EAST)
	await _hop_up("upper_stone", Vector3(3.5, 9, -17.6))
	await _hop_block("upper_stone", FORWARD)
	await _shove("upper_stone", FORWARD, 1, Vector3(-1.4, -0.5, 0))


func _up_the_mill() -> void:
	await _route([Vector3(0.5, 9, -17.5), Vector3(0.5, 9, -24.5)])
	await _leap_from("mill_lift", Vector3(0.5, 14, -29.5))
	await _over([Vector2(-1.5, -30), Vector2(-4.5, -30), Vector2(-3.5, -32.2)], 17)
	await _route([Vector3(3.5, 17, -32.2), Vector3(5.5, 17, -25.5)])


func test_through_the_cellar_to_the_upper_stone() -> void:
	await _enter(HILL)
	await _out_of_the_cellar()
	await _upper_stone_to_the_plate()
	await _slide("upper_stone", LEFT)
	assert_true(_rests_on("mill_plate"))
	assert_true(await _wait_door("mill_bridge", true))
	await _up_the_mill()
	await _route([Vector3(8.5, 17, -25.5), Vector3(16, 17, -26)])
	await _walk_into_goal()
	assert_true(await _cleared())


## 自分が板に立つと橋は上がるが、離れると沈む。頂の床から石で跳ねても、塔の上（17）には届かない。
func test_own_weight_and_a_ride_are_not_enough() -> void:
	await _enter(HILL)
	await _out_of_the_cellar()
	await _upper_stone_to_the_plate()
	await _walk_to(Vector3(-4.5, 9, -17.5), 0.2)
	assert_true(await _wait_door("mill_bridge", true), "standing there raises the bridge")
	await _walk_to(Vector3(0.5, 9, -17.5))
	assert_true(await _wait_door("mill_bridge", false), "and it sinks again")
	assert_lt(await _ride_height("upper_stone"), 16.4)


## 石を置いて一段めへ上がると、次の段は登れない。上から前へ跳ばせば、石はあとから来られる。
func test_without_the_stone_the_second_field_is_out_of_reach() -> void:
	await _enter(HILL)
	await _shove("field_stone", FORWARD, 3, Vector3(1.2, -0.5, 1.2))
	await _hop_up("field_stone", Vector3(-6.5, 2, 0.4))
	await _walk_to(Vector3(-6.5, 2, -3.6))
	assert_false(await _try_walk_to(Vector3(-6.5, 4, -8), 0.35, 200), "two steps high")
	await _walk_to(Vector3(-6.5, 2, 0.2))
	await _hop_block("field_stone", FORWARD)
	assert_eq(_block("field_stone").cell(), Vector3i(-7, 2, 1))
