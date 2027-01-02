extends "res://tests/integration/maze_play.gd"
## W を貸したままでも、残っている A・S・D のどれかで視点を回して歩く（ファイル名が test_ で始まらないので、
## これ自体は実行されない）。寄り道の立体迷路は、W を箱に預けて歩く所が多い。


func _axis() -> Vector2:
	var me := _me().player_id
	for pair: Array in [
		[FORWARD, Vector2(0, 1)],
		[RIGHT, Vector2(1, 0)],
		[LEFT, Vector2(-1, 0)],
		[BACK, Vector2(0, -1)]
	]:
		if w.ledger.player_can(pair[0] as RuleAction.Kind, me):
			return pair[1] as Vector2
	return Vector2.ZERO


## 残っている移動の向きが target を向くように視点を回し、その入力を返す。
func _steer(target: Vector3) -> Vector2:
	var axis := _axis()
	var flat := target - _me().global_position
	_me().view_yaw = atan2(-flat.x, -flat.z) + atan2(axis.x, axis.y)
	return axis


func _try_walk_to(target: Vector3, tolerance: float = 0.35, frames: int = 1200) -> bool:
	var stuck := 0
	for i in frames:
		var flat := target - _me().global_position
		if Vector2(flat.x, flat.z).length() <= tolerance and absf(flat.y) < 0.7:
			_me().move_intent = Vector2.ZERO
			return true
		_me().move_intent = _steer(target)
		var moving := Vector2(_me().velocity.x, _me().velocity.z).length() > 0.5
		stuck = 0 if moving else stuck + 1
		if stuck > 8 and _me().is_on_floor():
			w.press_action(JUMP)
			stuck = 0
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	return false


## 残っている向きで歩く（_steer）ので、「前」が無くても後ろ向きの歩き方には替えない。
func _back_off_to(target: Vector3, tolerance: float = 0.35, frames: int = 600) -> bool:
	if await _try_walk_to(target, tolerance, frames):
		return true
	fail("could not walk to %s (at %s)" % [target, _me().global_position])
	return false


func _jump_across(edge: Vector3, land: Vector3) -> void:
	await _walk_to(edge, 0.3)
	_me().move_intent = _steer(land)
	await wait_physics_frames(6)
	w.press_action(JUMP)
	await _walk_to(land, 0.6, 240)
