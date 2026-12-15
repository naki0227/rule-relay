extends "res://tests/integration/island_playthrough.gd"
## 通常のW1-5。出現→移動→装備→投擲→巣と頂上まで。同じ順序や道具は要求しない。

const GLOVE := RuleAction.Kind.CLIMB
const HANDS := RuleVessel.Part.HANDS
const FEET := RuleVessel.Part.FEET
const GLOVES := Vector3(-6.5, 0, 3.5)
const BOOTS := Vector3(8.5, 0, 3.5)
const LOOKOUT := Vector3(10.5, 7, -10.5)
const WEST := Vector3(-6.5, 0, 1.0)
const CHILD := "islet_critter"


func _hill() -> void:
	director.classic_stages = false
	await _enter(StageCatalog.HILL_ID)


func _wall() -> void:
	await _pick_and_wear(GLOVES, HANDS)
	await _walk_to(WEST)
	_me().view_yaw = 0
	_me().move_intent = Vector2(0, 1)
	await wait_physics_frames(130)
	assert_true(_me().climbing, "grabbing the west face")
	assert_gt(_me().position.y, 2.5)
	assert_lt(_me().position.y, 3.6, "the lip stops a straight ascent")
	_me().move_intent = Vector2(0, -1)
	await wait_physics_frames(17)
	var grip := _me().position
	assert_lt(grip.y, 3.0, "controlled descent")
	_me().move_intent = Vector2.RIGHT
	await wait_physics_frames(78)
	assert_true(_me().climbing, "still gripping over empty space: %s" % _me().position)
	assert_lt(absf(_me().position.y - grip.y), 0.15, "pure lateral input holds altitude")
	assert_gt(_me().position.x - grip.x, 5.5, "traverse to the opening")
	_me().move_intent = Vector2.LEFT
	await wait_physics_frames(8)
	assert_lt(_me().position.x - grip.x, 6.1)
	await _walk_to(Vector3(_me().position.x, 7, -1.5), 0.35, 210)
	await _walk_to(Vector3(1.5, 7, -10.5))
	await _walk_to(LOOKOUT)


func _boots() -> void:
	await _pick_and_wear(BOOTS, FEET)
	await _walk_to(Vector3(9.5, 0, 3.0))
	await _walk_to(Vector3(9.5, 2, 1.6))
	await _jump_across(Vector3(9.5, 2, 0.5), Vector3(9.5, 3, -3.5))
	await _walk_to(Vector3(9.5, 5, -7.5))
	await _walk_to(LOOKOUT)


func _send(action: RuleAction.Kind) -> void:
	var child := _creature(CHILD)
	_face(child.global_position)
	assert_false(w.is_within_reach(child), "cannot touch across the sea")
	await _lend_by_throwing(child, _slot_of(action))
	assert_true(w.ledger.entity_has_ability(child.entity_id, action), "the child caught it")


func _home() -> bool:
	return await _wait_creature_in(CHILD, w.def.clear_condition.carry_area(CHILD), 900)


func test_player_traverses_the_wall_then_lends_jump_and_climbs_without_it() -> void:
	await _hill()
	await _wall()
	await _send(JUMP)
	assert_false(_me().can(JUMP), "no duplicate jump while lent")
	await _send(RuleAction.Kind.BACK)
	assert_true(await _home())
	await _walk_into_goal([Vector3(-3.5, 7, -11.5), Vector3(-3.5, 9, -14.5)])
	assert_true(await _cleared())


func test_boots_can_take_the_long_route_and_give_the_unworn_gloves() -> void:
	await _hill()
	await _pick_to_hotbar(GLOVES, GLOVE)
	await _boots()
	await _send(GLOVE)
	await _send(LEFT)
	assert_true(await _home())
	assert_false(_me().can(GLOVE))
	await _walk_into_goal([Vector3(-3.5, 7, -11.5), Vector3(-3.5, 9, -14.5)])
	assert_true(await _cleared())


func test_raw_boots_cannot_scale_the_overhang_or_clear_with_only_a_walk_gift() -> void:
	await _hill()
	await _pick_and_wear(BOOTS, FEET)
	await _walk_to(Vector3(-6.5, 0, 4.5))
	await _walk_to(WEST)
	assert_false(await _try_walk_to(Vector3(-6.5, 7, -1.5), 0.3, 180))
	assert_lt(_me().position.y, 2.5)
	await _walk_to(Vector3(-6.5, 0, 4.5))
	await _walk_to(Vector3(9.5, 0, 4.5))
	assert_true(_me().can(RuleAction.Kind.HIGH_JUMP))
	w.toggle_reach()
	assert_false(w.is_within_reach(_creature(CHILD)), "the beach is too far away")
	w.toggle_reach()
	await _walk_to(Vector3(9.5, 2, 1.6))
	await _jump_across(Vector3(9.5, 2, 0.5), Vector3(9.5, 3, -3.5))
	await _walk_to(Vector3(9.5, 5, -7.5))
	await _walk_to(LOOKOUT)
	await _send(RuleAction.Kind.BACK)
	await _walk_into_goal([Vector3(-3.5, 7, -11.5), Vector3(-3.5, 9, -14.5)])
	assert_false(await _cleared(240))
	assert_false(_creature(CHILD).is_wish_met())
	assert_eq(w.ledger.validate(), PackedStringArray())
