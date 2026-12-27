extends "res://tests/integration/maze_side_play.gd"
## 浮く（風船）で滑空する立体迷路の共通部品（ファイル名が test_ で始まらないので、これ自体は実行されない）。

const FLOAT := RuleAction.Kind.FLOAT


## edge から跳んで target へ向かい、床に着くか below より下へ落ちるまで操作し続ける。着いた所を返す。
func _glide_down_to(edge: Vector3, target: Vector3, below := -14.0, frames := 1500) -> Vector3:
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
	var at := await _glide_down_to(edge, target)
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


## 拾ってかばんに入れたままにする（ホットバーにある能力だけが効く）。
func _pick_to_bag(at: Vector3, action: RuleAction.Kind) -> void:
	assert_true(await _try_walk_to(at, 0.6), "reached the item at %s" % at)
	w.interact(null)
	await wait_physics_frames(3)
	_bag(action)


## ホットバーの能力をかばんへ（無ければ何もしない）。
func _bag(action: RuleAction.Kind) -> void:
	var slot := _slot_of(action)
	if slot != -1:
		var vessel := w.ledger.hotbar_vessel(slot, _me().player_id)
		assert_true(w.ledger_actions.move_to_inventory(vessel.id), "%d to the bag" % action)


## かばんの能力をホットバーの空きへ（もうホットバーにあれば何もしない）。
func _unbag(action: RuleAction.Kind) -> void:
	if _slot_of(action) != -1:
		return
	for v in w.ledger.inventory_vessels(_me().player_id):
		var t := w.ledger.token(v.token_id)
		if t != null and t.action == action and not t.is_prohibition:
			for slot in RuleLedger.HOTBAR_SIZE:
				var held := w.ledger.hotbar_vessel(slot, _me().player_id)
				if held == null and w.ledger_actions.move_to_hotbar(v.id, slot):
					return
	fail("no %d in the bag" % action)


## edge から跳び、dash_z より北へ出たら 1 回だけダッシュして、target へ滑空する。着いた所を返す。
func _dash_glide(edge: Vector3, target: Vector3, dash_z: float, below := -14.0) -> Vector3:
	return await _dash_when(edge, target, func(p: Vector3) -> bool: return p.z < dash_z, below)


## 同じく、ready(いまの位置) が真になったら target のほうへダッシュする。
func _dash_when(edge: Vector3, target: Vector3, ready: Callable, below := -14.0) -> Vector3:
	if not await _walk_to(edge, 0.25):
		return _me().global_position
	var dashed := false
	for i in 1500:
		var at := _me().global_position
		var flat := Vector2(target.x - at.x, target.z - at.z)
		_me().move_intent = _steer(target) if flat.length() > 0.3 else Vector2.ZERO
		if i == 4:
			w.press_action(JUMP)
		elif i > 4 and not dashed and ready.call(at):
			_face(Vector3(target.x, at.y, target.z))
			w.press_action(RuleAction.Kind.DASH)
			dashed = true
		elif i > 16 and _me().is_on_floor():
			break
		if at.y < below:
			break
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	await wait_physics_frames(10)
	return _me().global_position
