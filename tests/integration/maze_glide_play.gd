extends "res://tests/integration/maze_side_play.gd"
## 浮く（風船）で滑空する立体迷路の共通部品（ファイル名が test_ で始まらないので、これ自体は実行されない）。

const FLOAT := RuleAction.Kind.FLOAT


## edge から跳んで target へ向かい、床に着くか below より下へ落ちるまで操作し続ける。着いた所を返す。
func _glide(edge: Vector3, target: Vector3, below := -14.0, frames := 1500) -> Vector3:
	if not await _walk_to(edge, 0.25):
		return _me().global_position
	var jumped := false
	for i in frames:
		var at := _me().global_position
		var flat := Vector2(target.x - at.x, target.z - at.z)
		_me().move_intent = _steer(target) if flat.length() > 0.3 else Vector2.ZERO
		if not jumped and i > 3:
			w.press_action(JUMP)
			jumped = true
		elif jumped and i > 12 and _me().is_on_floor():
			break
		if at.y < below:
			break
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	return _me().global_position


func _lands(edge: Vector3, target: Vector3, reach := 3.0) -> void:
	var at := await _glide(edge, target)
	assert_almost(at.y, target.y, 0.6, "height of the landing (at %s)" % at)
	assert_lt(Vector2(at.x - target.x, at.z - target.z).length(), reach, "landed at %s" % at)
	await wait_physics_frames(10)


## いま立っている所から、能力を選び直さずに中心 middle のらせんを上る・下る。
func _spiral_way(
	middle: Vector3, radius: float, at: float, turn: float, from: int, to: int, base: int
) -> void:
	for h: int in range(from, to + signi(to - from), signi(to - from)):
		var angle := deg_to_rad(at + turn * (h - base))
		var spot := middle + Vector3(cos(angle), 0, sin(angle)) * radius
		await _walk_to(Vector3(spot.x, h, spot.z), 0.5)
