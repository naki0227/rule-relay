extends "res://tests/integration/maze_play.gd"
## 高い巣（ソロ）の立体迷路。自分が岸の板に乗って柱を動かす道と、洞くつの石を重しにする道を、操作だけで通す。

const KIT := "kit"
const PLATE := Vector3(6.5, 0, 12.5)


func _to_the_shore() -> void:
	await _enter("creature_nest")
	await _route([Vector3(8.2, 0, 27), Vector3(8.2, 0, 13.5)])


## 岸の洞くつから西の岸へ回り、泉の壁の段で丘の上へ。
func _shore_to_the_root() -> void:
	await _route([Vector3(8.2, 0, 18.5), Vector3(-12.5, 0, 18.5), Vector3(-12.5, 0, 5.5)])
	await _route([Vector3(-7.5, 1, 5.5), Vector3(-6.4, 2, 5.5), Vector3(-6.4, 2, 7.4)])
	await _walk_to(Vector3(-9.5, 3, 7.7))
	await _climb_spiral(Vector3(0.5, 0, 4.5), 9.8, 148, -15, Vector2i(4, 6))
	await _route(
		[
			Vector3(-4.5, 6, 15.6),
			Vector3(-9.0, 6, 15.6),
			Vector3(-10.3, 7, 12.6),
			Vector3(-12.3, 7, 8.0)
		]
	)
	await _walk_to(Vector3(-11.0, 8, 4.6))


func _root_to_the_shore() -> void:
	await _route([Vector3(-12.3, 7, 8.0), Vector3(-10.3, 7, 12.6), Vector3(-9.0, 6, 15.6)])
	await _route([Vector3(-2.5, 0, 18.5), Vector3(8.2, 0, 18.5)])  # 明かり穴から洞くつへ飛び下りる
	await _walk_to(Vector3(8.2, 0, 13.5))


## うろの石を、上がっている柱の上（泉の真ん中）まで押す。
func _push_the_stone_onto_the_pillar() -> void:
	await _shove("root_stone", FORWARD, 3, Vector3(1.7, 0, -2.0))
	await _shove("root_stone", RIGHT, 6, Vector3(-1.6, 0, 0))
	assert_eq(_block("root_stone").cell(), Vector3i(0, 8, 5), "the stone is on the pillar")


## 柱が沈んでいるあいだに、石を小島の板まで投げ押しする。
func _throw_the_stone_across() -> void:
	assert_true(await _wait_door("spring_pillar", false), "the pillar sank")
	await wait_physics_frames(60)
	assert_eq(_block("root_stone").cell(), Vector3i(0, 0, 5), "came down with it")
	for i in 4:
		await _throw_lend(_block("root_stone"), _slot_of(RIGHT), SHOT)
		await _fire(RIGHT)
		await wait_physics_frames(20)
	assert_true(await _wait_door("tree_step", true), "the step in the tree rose")


func _wait_kit_west(x: float, frames: int = 1500) -> bool:
	for i in frames:
		if _creature(KIT).global_position.x < x:
			return true
		await tree.physics_frame
	return false


func _climb_the_tree_to_the_flag() -> void:
	await _route([Vector3(-4.5, 8, 4.8), Vector3(0.5, 8, 5.5), Vector3(0.5, 11, -11)])
	await _walk_to(Vector3(0.5, 11, -13.5))
	await _climb_spiral(Vector3(0.5, 0, -18.5), 4.8, 45, -36, Vector2i(12, 13))
	await _route([Vector3(5.0, 14, -21.5)])
	await _climb_spiral(Vector3(0.5, 0, -18.5), 4.8, -70, -36, Vector2i(15, 16))


func _with_the_kit_home() -> void:
	assert_true(await _wait_wish(KIT, 2400), "the kit reached its nest")
	await _recall_creature(KIT)
	await _climb_spiral(Vector3(0.5, 0, -18.5), 4.8, -142, -36, Vector2i(17, 21))
	await _walk_into_goal([Vector3(0.5, 21, -12), Vector3(0.5, 21, -2)])
	assert_true(await _cleared())


func test_lower_raise_and_lower_the_same_pillar() -> void:
	await _to_the_shore()
	await _shore_to_the_root()
	await _push_the_stone_onto_the_pillar()
	await _root_to_the_shore()
	await _walk_to(PLATE, 0.2)
	await _throw_the_stone_across()
	await _throw_lend(_creature(KIT), _slot_of(LEFT), TriggerMode.Kind.NONE)
	assert_true(await _wait_kit_west(-4.0), "walked over the sunken pillar")
	await _walk_to(Vector3(8.2, 0, 13.8), 0.2)
	assert_true(await _wait_door("spring_pillar", true), "the pillar is a bridge again")
	await _shore_to_the_root()
	await _climb_the_tree_to_the_flag()
	await _with_the_kit_home()


func test_leave_the_cave_stone_on_the_plate_and_go_down_yourself() -> void:
	await _enter("creature_nest")
	await _route([Vector3(8.2, 0, 27), Vector3(6.5, 0, 18.5)])
	await _shove("cave_stone", FORWARD, 4, Vector3(0, -0.5, 1.6))
	assert_true(await _wait_door("spring_pillar", false), "the stone holds the plate")
	await _walk_to(Vector3(8.2, 0, 13.5))
	await _throw_lend(_creature(KIT), _slot_of(LEFT), TriggerMode.Kind.NONE)
	assert_true(await _wait_kit_west(-4.0), "walked over the sunken pillar")
	await _shore_to_the_root()
	await _shove("root_stone", FORWARD, 3, Vector3(1.7, 0, -2.0))
	await _shove("root_stone", RIGHT, 4, Vector3(-1.6, 0, 0))
	await wait_physics_frames(90)
	assert_eq(_block("root_stone").cell(), Vector3i(-2, 0, 5), "fell onto the sunken pillar")
	await _walk_to(Vector3(-1.5, 0, 6.5), 0.6)
	await _shove("root_stone", RIGHT, 6, Vector3(0, -0.5, 1.2))
	assert_true(_plate_pressed("islet_plate"))
	await _walk_to(Vector3(-5.5, 2, 5.5))
	await _throw_lend(_block("cave_stone"), _slot_of(BACK), SHOT)
	await _fire(BACK)
	assert_true(await _wait_door("spring_pillar", true), "the pillar is a bridge again")
	await _route([Vector3(-6.4, 2, 7.4), Vector3(-9.5, 3, 7.7)])
	await _climb_spiral(Vector3(0.5, 0, 4.5), 9.8, 148, -15, Vector2i(4, 6))
	await _route(
		[
			Vector3(-4.5, 6, 15.6),
			Vector3(-9.0, 6, 15.6),
			Vector3(-10.3, 7, 12.6),
			Vector3(-12.3, 7, 8.0)
		]
	)
	await _walk_to(Vector3(-11.0, 8, 4.6))
	await _climb_the_tree_to_the_flag()
	await _with_the_kit_home()


## 関所: 柱が上がったままなら子どもは小島を出られない。沈んだままなら木へ渡れない。
func test_the_pillar_must_be_both_down_and_up() -> void:
	await _to_the_shore()
	await _throw_lend(_creature(KIT), _slot_of(LEFT), TriggerMode.Kind.NONE)
	assert_false(await _wait_kit_west(1.0, 600), "the raised pillar is a wall")
	await _walk_to(PLATE, 0.2)
	assert_true(await _wait_kit_west(-4.0), "walked over the sunken pillar")
	await wait_physics_frames(1500)
	var at := _creature(KIT).global_position
	assert_gt(at.y, 7.5, "went up to the great root by itself")
	assert_gt(at.z, 3.0, "waits for the bridge")
