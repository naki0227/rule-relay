extends "res://tests/integration/timed_bells_play.gd"
## 「鳴りつづける鐘」（2-5。時の鐘の初出）を、ひとりで最初から最後まで自動で遊ぶ（通しプレイ）と、
## ゴールの窪みの見通し。ひとりの道は 2 通り（F で鳴らし直して最後は走って渡る／発射台に鳴らしつづけさせて
## 石は手で押す）。移動はプレイヤーと同じ入力（move_intent・view_yaw・press_action）と画面の操作（渡す・鐘の F）
## だけで、瞬間移動はしない。協力の道は test_world2_timed_bells_coop.gd、関所と詰みは
## test_world2_timed_bells_probes.gd。部品は timed_bells_play.gd。

## [登り口の下に立つ人の足もと（いくつか）, ゴールの外の縁に立つ人の足もと（最初の人が見える）]
const BELOW: Array[Vector3] = [
	Vector3(0.5, 2.0, -2.5), Vector3(-5.5, 2.0, -1.5), Vector3(0.5, 0.0, 4.5)
]
const GOAL_EDGE := Vector3(2.5, 4.0, -20.7)
const CHEST := Vector3(0.0, 1.0, 0.0)

# --- ひとりの道 -------------------------------------------------------------------


func test_goal_hollow_hides_the_climbers_below() -> void:
	await _enter(STAGE_ID)
	var goal := _goal()
	assert_true(goal.has_volume(), "has a goal")
	for from in _points_in(goal):
		for base in BELOW:
			assert_true(
				_blocked(from + CHEST, base + CHEST),
				"terrain hides %s from %s in the goal" % [base, from]
			)
	assert_false(goal.has_point(GOAL_EDGE), "the edge is outside the goal")
	assert_false(
		_blocked(GOAL_EDGE + CHEST, BELOW[0] + CHEST), "from the edge the bridge foot is in sight"
	)


## ゴールの箱の中の、足もとの点（真ん中と四隅。test_goal_sightlines.gd と同じ）。
func _points_in(goal: AABB) -> Array[Vector3]:
	var y := goal.position.y + 0.1
	var lo := Vector3(goal.position.x, y, goal.position.z)
	var hi := Vector3(goal.end.x, y, goal.end.z)
	var center := goal.get_center()
	return [
		Vector3(center.x, y, center.z),
		lo,
		Vector3(hi.x, y, lo.z),
		Vector3(lo.x, y, hi.z),
		hi,
	]


func _blocked(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, Tuning.LAYER_TERRAIN)
	return not w.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
