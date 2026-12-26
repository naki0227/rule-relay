extends "res://tests/integration/maze_play.gd"
## 跳ぶ力を貸す（1-1 ソロ）: 風穴の丘。外の輪を回る道と、台から続けて跳ぶ近道を、操作だけで通す。


func _into_the_hole() -> void:
	await _walk_to(Vector3(0.5, 1, 0))
	await _lift_up("lift", Vector3(0.5, 0, -3), Vector3(0.5, 2, -6.8))
	await _route([Vector3(0.5, 2, -20), Vector3(4.5, 2, -25)])


func _ring_stone_to_the_flag(west: bool) -> void:
	await _route([Vector3(-4.5, 7, -33.5), Vector3(0.5, 7, -33.6), Vector3(0.5, 7, -35.4)])
	await _ride_up("ring_stone", Vector3(0.5, 10, -38.5))
	var side := -1.0 if west else 1.0
	await _route(
		[
			Vector3(0.5 + side * 9, 11, -35.5),
			Vector3(0.5 + side * 12, 13, -26.5),
			Vector3(0.5 + side * 8.5, 14, -17.5)
		]
	)
	await _walk_into_goal()
	assert_true(await _cleared())


func test_round_the_outer_ring_and_over_the_hole() -> void:
	await _enter(StageCatalog.INTRO_ID)
	await _into_the_hole()
	await _lift_up("relay_lift", Vector3(5, 2, -26.5), Vector3(8.5, 4, -26.5))
	await _route([Vector3(17.5, 5, -26.5), Vector3(13, 6, -14), Vector3(0.5, 7, -9.5)])
	await _route([Vector3(0.5, 7, -18.5), Vector3(-5.5, 7, -21), Vector3(-7.7, 7, -26.5)])
	await _ring_stone_to_the_flag(true)


func test_jump_again_from_the_rising_lift_to_the_middle_ring() -> void:
	await _enter(StageCatalog.INTRO_ID)
	await _into_the_hole()
	await _leap_from("relay_lift", Vector3(7.5, 7, -23.5))
	await _route(
		[
			Vector3(5.7, 7, -20.7),
			Vector3(0.5, 7, -18.5),
			Vector3(-5.5, 7, -21),
			Vector3(-7.7, 7, -26.5)
		]
	)
	await _ring_stone_to_the_flag(false)


## 関所: 前の原っぱの台からも、穴の底の台からも、頂の輪へは跳べない。
func test_the_ridge_needs_the_ring_stone() -> void:
	await _enter(StageCatalog.INTRO_ID)
	await _into_the_hole()
	assert_lt(await _ride_height("relay_lift"), 9.0, "the hole to the ridge")
	await _enter(StageCatalog.INTRO_ID)
	await _walk_to(Vector3(0.5, 1, 0))
	assert_lt(await _ride_height("lift"), 6.6, "the lawn to the outer ring")


## 落ちても、丘のすそを回って原っぱへ歩いて戻れる。
func test_the_foot_of_the_hill_leads_back_to_the_lawn() -> void:
	await _enter(StageCatalog.INTRO_ID)
	await _into_the_hole()
	await _lift_up("relay_lift", Vector3(5, 2, -26.5), Vector3(8.5, 4, -26.5))
	await _route([Vector3(17.5, 5, -26.5), Vector3(21.3, 0, -26.5), Vector3(17.5, 0, -14)])
	await _route([Vector3(12.5, 0, -7), Vector3(12.3, 0, -1), Vector3(7, 0, 1), Vector3(4, 0, 2)])


## 石をどの向きへ押しても、くぼみの縁で止まる（なくして詰まない）。
func test_the_ring_stone_stays_in_its_hollow() -> void:
	await _enter(StageCatalog.INTRO_ID)
	await _into_the_hole()
	await _leap_from("relay_lift", Vector3(7.5, 7, -23.5))
	await _route(
		[
			Vector3(5.7, 7, -20.7),
			Vector3(0.5, 7, -18.5),
			Vector3(-5.5, 7, -21),
			Vector3(-7.7, 7, -26.5)
		]
	)
	await _route([Vector3(-4.5, 7, -33.5), Vector3(0.5, 7, -33.6), Vector3(0.5, 7, -35.4)])
	for action: RuleAction.Kind in [BACK, BACK, LEFT, LEFT, FORWARD, FORWARD, RIGHT, RIGHT, RIGHT]:
		await _push_block("ring_stone", action)
		assert_eq(_block("ring_stone").cell().y, 7, "still on the middle ring")
