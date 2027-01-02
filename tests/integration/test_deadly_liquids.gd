extends TestCase
## 毒の沼・溶岩（NatureLayout.WaterSpec.liquid）: 人と生き物は泳ぐ・浮くを持っていても落ちたのと同じ。
## 石は水と同じで、浮くを貸せば浮いて足場になる。底があり、その下の洞くつは安全。
##
## 試しの置き場所: x -6〜-1 が岸（上面 y = 0）、x 0〜4 が液体（深さ 3）、その下に高さ 3 の洞くつ（床 y = -8）。

const FLOAT := RuleAction.Kind.FLOAT
const SWIM := RuleAction.Kind.SWIM

var world: GameWorld


func _build(liquid: StringName) -> void:
	var layout := NatureLayout.new()
	layout.add_water(Vector3i(0, -3, -2), Vector3i(4, -1, 2)).liquid = liquid
	var boxes: Array = [
		[Vector3i(-6, -1, -2), Vector3i(-1, -1, 2), "grass"],
		[Vector3i(-6, -5, -2), Vector3i(4, -4, 2), "rock"],
		[Vector3i(-6, -9, -2), Vector3i(4, -9, 2), "rock"],
	]
	assert_true(layout.problems(boxes).is_empty(), "a pool with a floor is allowed")
	world = GameWorld.new()
	tree.root.add_child(world)
	world.build_terrain(boxes)
	NatureBuilder.build(world, layout)
	world.spawn_player(Vector3(-3.5, 0.0, 0.5))
	await wait_physics_frames(5)


func after_each() -> void:
	if world == null:
		return
	world.queue_free()
	world = null
	await tree.process_frame


func test_swimming_and_floating_do_not_help_a_player() -> void:
	for liquid: StringName in [&"lava", &"poison"]:
		await _build(liquid)
		world.networked = true  # ひとりの自動のやり直しを止めて、沈んだ所を見る
		world.ledger.give_player_item(SWIM, false, 0)
		world.ledger.give_player_item(FLOAT, false, 1)
		assert_false(world.has_fallen(world.player.global_position))
		world.player.global_position = Vector3(2.5, 0.5, 0.5)
		await wait_physics_frames(60)
		assert_true(world.has_fallen(world.player.global_position), "lost in %s" % liquid)
		await after_each()


func test_a_floating_stone_is_a_safe_raft() -> void:
	await _build(&"lava")
	var stone := world.add_block(Vector3i(2, 0, 0))
	world.ledger.place_on_entity(FLOAT, false, stone.entity_id)
	await wait_physics_frames(60)
	assert_true(stone.afloat, "the stone floats")
	world.player.global_position = Vector3(2.5, 0.3, 0.5)
	await wait_physics_frames(60)
	assert_false(world.has_fallen(world.player.global_position), "standing on the raft")
	assert_false(world.has_fallen(stone.global_position))


func test_a_plain_stone_sinks_and_comes_home() -> void:
	await _build(&"lava")
	var stone := world.add_block(Vector3i(-2, 0, 0))
	stone.teleport(RuleBlock.cell_center(Vector3i(2, 0, 0)), 0.0)
	await wait_physics_frames(10)
	assert_eq(stone.cell().x, 2, "in the lava")
	await wait_physics_frames(80)
	assert_eq(stone.cell(), Vector3i(-2, 0, 0), "back on the shore")


func test_the_cave_under_the_lava_is_safe() -> void:
	await _build(&"lava")
	world.player.global_position = Vector3(2.5, -8.0, 0.5)
	await wait_physics_frames(30)
	assert_false(world.has_fallen(world.player.global_position))
	assert_true(world.nature.water_at(world.player.global_position) == null)
