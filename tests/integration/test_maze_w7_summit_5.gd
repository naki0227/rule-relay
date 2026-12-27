extends "res://tests/integration/maze_play.gd"
## みんなの橋（8-2・ソロ）の立体迷路。渡り終えた橋の重しを、転送の石で先へ呼ぶ。

const ID := World7Finale.SUMMIT_5
const WEST := "west_stone"
const EAST := "east_stone"
const NORTH_SIDE := Vector3(0.0, -0.5, 1.6)


func _down_to_the_first_room() -> void:
	await _route([Vector3(0.5, 12, 12.0), Vector3(-4.0, 12, 8.5), Vector3(-8.5, 12, 7.5)])
	await _route([Vector3(-8.5, 4, -1.5), Vector3(-4.0, 4, -0.5)])


func _onto_the_plate(key: String) -> void:
	await _shove(key, FORWARD, 3, NORTH_SIDE)


## 部屋から橋の上へ戻り、上がった橋（x）を渡って、丸い橋脚の部屋へ降りる。
func _over_to_the_round_pier(x: float) -> void:
	await _route([Vector3(-4.0, 4, 0.5), Vector3(-4.0, 4, -0.8), Vector3(-8.5, 4, -1.5)])
	await _route([Vector3(-8.5, 12, 7.5), Vector3(x, 12, 5.0), Vector3(x, 12, -14.0)])
	await _down_to_the_round_room()


func _down_to_the_round_room() -> void:
	await _route([Vector3(5.5, 12, -17.5), Vector3(9.5, 12, -17.5), Vector3(9.5, 6, -24.5)])
	await _route([Vector3(3.5, 6, -24.5)])


## 南の窓から、向こうの石に横の移動を繰り返しで投げる。転送の石を抜けてこちらの板 rest に来たら取り戻す。
func _call_over(key: String, action: RuleAction.Kind, rest: Vector3i) -> void:
	var side := 1.0 if action == LEFT else -1.0
	await _walk_to(Vector3(side * 3.0, 6, -14.2))
	await _throw_lend(_block(key), _slot_of(action), REPEAT)
	await _walk_to(Vector3(rest.x + 0.5, 6, -17.4))
	assert_true(await _wait_cell(key, rest, 1200), "%s rests on the plate" % key)
	await _recall_lent(key, action)


func _wait_cell(key: String, cell: Vector3i, frames := 300) -> bool:
	for i in frames:
		if _block(key).cell() == cell and not _block(key).is_moving_horizontally():
			return true
		await tree.physics_frame
	return false


## 門の前から、東の板の石を呼び寄せて、まぐさ石へ跳ぶ。
func _call_the_step_and_leap() -> void:
	await _route([Vector3(-1.6, 6, -17.4), Vector3(-1.6, 6, -22.6)])
	await _route([Vector3(-0.5, 6, -23.5), Vector3(4.5, 6, -24.5), Vector3(9.5, 6, -24.5)])
	await _route([Vector3(9.5, 12, -17.5), Vector3(5.5, 12, -18.5), Vector3(0.5, 12, -24.0)])
	assert_true(await _wait_door("last_span", true), "the last span is up")
	await _route([Vector3(0.5, 12, -39.5), Vector3(3.3, 13, -37.6)])
	await _throw_lend(_block(WEST), _slot_of(RIGHT), REPEAT)
	await _walk_to(Vector3(0.5, 12, -40.4))
	assert_true(await _wait_cell(WEST, Vector3i(0, 12, -39), 1500), "the step arrives")
	await _recall_lent(WEST, RIGHT)
	assert_true(await _ride_leap(WEST, Vector3(0.5, 18, -41.5)), "onto the lintel")
	await _ring("bridge_bell")
	await _walk_into_goal()
	assert_true(await _cleared())


func test_call_the_stones_across() -> void:
	await _enter(ID)
	await _down_to_the_first_room()
	await _onto_the_plate(WEST)
	await _onto_the_plate(EAST)
	assert_true(await _wait_door("pair_span", true), "two stones raise the span")
	await _over_to_the_round_pier(-1.5)
	await _call_over(WEST, RIGHT, Vector3i(3, 6, -20))
	await _call_over(EAST, LEFT, Vector3i(-3, 6, -20))
	await _call_the_step_and_leap()


## 東の石を先に送っておき、動物に高い板へ乗ってもらって渡る。残りの石は一つだけ呼べばよい。
func test_the_creature_holds_the_other_span() -> void:
	await _enter(ID)
	await _down_to_the_first_room()
	await _onto_the_plate(EAST)
	await _shove(EAST, LEFT, 1, Vector3(0.0, -0.5, 1.6))
	await _walk_to(Vector3(3.5, 4, 2.5))
	await _push_block(EAST, LEFT)
	assert_true(await _wait_cell(EAST, Vector3i(0, 6, -20)), "sent ahead")
	await _onto_the_plate(WEST)
	await _walk_to(Vector3(2.5, 4, 5.5))
	var critter := _creature("knoll_creature")
	await _lend(critter, _slot_of(RIGHT), TriggerMode.Kind.NONE)
	await _lend(critter, _slot_of(JUMP), TriggerMode.Kind.NONE)
	assert_true(
		await _wait_creature_in("knoll_creature", AABB(Vector3(5, 4.8, 6), Vector3(1, 1, 1))),
		"the creature hops onto the knoll"
	)
	for i in 300:
		if w.ledger.tokens_on(critter.entity_id).is_empty():
			break
		w.interact(critter)
		await tree.physics_frame
	assert_true(await _wait_door("wish_span", true), "the creature and the stone raise it")
	await _route([Vector3(3.5, 4, 0.5)])
	await _over_to_the_round_pier(2.5)
	await _route([Vector3(-0.5, 6, -23.5), Vector3(-3.5, 6, -22.0), Vector3(-4.4, 6, -19.5)])
	await _throw_lend(_block(EAST), _slot_of(LEFT), REPEAT)
	await _walk_to(Vector3(-2.5, 6, -17.4))
	assert_true(await _wait_cell(EAST, Vector3i(-3, 6, -20), 900), "the east stone moves over")
	await _recall_lent(EAST, LEFT)
	await _call_over(WEST, RIGHT, Vector3i(3, 6, -20))
	await _call_the_step_and_leap()


## 関所: 石だけの転送の石は人を運ばない。石に乗って跳んでも、部屋から向こうの橋脚へは届かない。
func test_people_cannot_take_the_stones_way() -> void:
	await _enter(ID)
	await _down_to_the_first_room()
	await _route([Vector3(-2.5, 4, 2.5), Vector3(0.5, 4, 2.5)])
	await wait_physics_frames(120)
	assert_gt(_me().global_position.z, 0.0, "the warp leaves me here")
	await _route([Vector3(-2.5, 4, 2.5), Vector3(-3.5, 4, 4.0)])
	await _shove(WEST, FORWARD, 7, NORTH_SIDE)
	assert_eq(_block(WEST).cell(), Vector3i(-2, 4, -2), "at the brink")
	await _ride_leap(WEST, Vector3(-2.0, 6, -14.0))
	assert_gt(_me().global_position.z, -11.0, "short of the round pier")
