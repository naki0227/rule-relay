extends TestCase
## 高い壁ほど長く登る。1歩が1.2秒を超えるだけで塞がり扱いにならないこと。

var w: GameWorld


func before_each() -> void:
	w = GameWorld.new()
	tree.root.add_child(w)
	w.build_terrain(
		[
			[Vector3i(-2, -1, 0), Vector3i(0, -1, 3), "grass"],
			[Vector3i(-2, -1, -3), Vector3i(0, 3, -1), "rock"]
		]
	)
	w.spawn_player(Vector3(-1.5, 0, 2.5))


func after_each() -> void:
	w.queue_free()
	await tree.process_frame


func test_climbing_a_four_metre_ledge_does_not_ban_the_only_upward_step() -> void:
	var c := w.add_creature(Vector3(-0.5, 0, 1.5))
	c.wish_box = AABB(Vector3(-1, 3.8, -3), Vector3(1, 1, 2))
	w.ledger.place_on_entity(RuleAction.Kind.FORWARD, false, c.entity_id)
	await wait_physics_frames(150)
	assert_lt(c.global_position.y, 0.1, "the wall is impassable on foot")
	w.ledger.place_on_entity(RuleAction.Kind.CLIMB, false, c.entity_id)
	for i in 540:
		if c.is_wish_met():
			break
		await tree.physics_frame
	assert_true(c.is_wish_met(), "climb kept making progress: %s" % c.global_position)
	assert_eq(w.ledger.validate(), PackedStringArray())
