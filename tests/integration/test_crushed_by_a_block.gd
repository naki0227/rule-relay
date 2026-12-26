extends TestCase
## 石に壁へ押しつけられても、体が地形の中へ入らない（2026-12-27。1-5 の通しで 1 回起きた）。
## 試しの置き場所: 床 y = 0、東の壁 x = 4（高さ 3）、北は開いている。solid の一体の当たりでも確かめる。

const EAST := Vector3i(1, 0, 0)

var world: GameWorld


func _build(low_ceiling: bool) -> void:
	world = GameWorld.new()
	tree.root.add_child(world)
	var boxes: Array = [
		[Vector3i(-4, -1, -3), Vector3i(6, -1, 3), "grass"],
		[Vector3i(4, 0, -3), Vector3i(6, 1, 3), "rock"],
	]
	if low_ceiling:
		boxes.append([Vector3i(-4, 2, -3), Vector3i(6, 2, 3), "rock"])
	world.build_terrain(boxes)
	world.spawn_player(Vector3(3.5, 0.0, 0.5))
	await wait_physics_frames(5)


func after_each() -> void:
	if world != null:
		world.queue_free()
		world = null
		await tree.process_frame


func _free() -> bool:
	var at := world.player.global_position
	return (
		SqueezeOut
		. _hits(
			world.player,
			at + Vector3.UP * 0.03,
			PlayerAvatar.RADIUS - 0.03,
			PlayerAvatar.HEIGHT - 0.1
		)
		. is_empty()
	)


func _squeeze(low_ceiling: bool) -> void:
	for x: float in [3.2, 3.5, 3.65]:
		for z: float in [0.2, 0.5, 0.8]:
			await _build(low_ceiling)
			world.player.global_position = Vector3(x, 0.0, z)
			var stone := world.add_block(Vector3i(2, 0, 0))
			await wait_physics_frames(5)
			assert_true(stone.push(EAST), "the stone starts moving")
			await wait_physics_frames(60)
			assert_eq(stone.cell(), Vector3i(3, 0, 0), "the stone still goes all the way")
			var at := world.player.global_position
			assert_true(_free(), "not stuck at %s (from x %.2f z %.2f)" % [at, x, z])
			assert_true(at.y > -0.1, "above the floor %s" % at)
			await after_each()


func test_a_squeezed_player_ends_up_on_the_stone() -> void:
	await _squeeze(false)


func test_under_a_low_ceiling_the_player_slips_past() -> void:
	await _squeeze(true)


## ふつうに壁へ歩く・石に乗るだけでは、出されない。
func test_walking_into_a_wall_does_not_move_the_player_away() -> void:
	await _build(false)
	world.ledger.give_player_item(RuleAction.Kind.RIGHT, false, 0)
	world.player.view_yaw = 0.0
	world.player.move_intent = Vector2(1.0, 0.0)
	await wait_physics_frames(60)
	assert_almost(world.player.global_position.x, 4.0 - PlayerAvatar.RADIUS, 0.05)
	assert_almost(world.player.global_position.y, 0.0, 0.05)
