extends "res://tests/integration/maze_play.gd"
## 火の山（W7）の立体迷路を通すテストの共通部品（これ自体は実行されない）。泳ぐ・滑空・筏・重いの持ち替え。

const SWIM := RuleAction.Kind.SWIM
const FLOAT := RuleAction.Kind.FLOAT
const NONE := TriggerMode.Kind.NONE


## target の方へ泳ぐ（岸に着けば跳んで上がる）。立てたら true。
func _try_swim(target: Vector3, frames := 900, near := 0.6) -> bool:
	if not get_failures().is_empty():
		return false
	for i in frames:
		var flat := _face(target)
		var y := _me().global_position.y
		if flat.length() <= near and absf(y - target.y) < 0.7:
			_me().move_intent = Vector2.ZERO
			return true
		_me().move_intent = Vector2(0.0, 1.0)
		if target.y > y + 0.2 and i % 15 == 0:
			w.press_action(JUMP)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	print("    swim to %s stopped at %s" % [target, _me().global_position])
	return false


func _swim(target: Vector3, frames := 900) -> void:
	assert_true(await _try_swim(target, frames), "swam to %s" % target)


## 拾った能力の枠を返す（ホットバーへ入る）。
func _take(at: Vector3, action: RuleAction.Kind) -> int:
	return await _pick_to_hotbar(at, action)


func _bag(action: RuleAction.Kind) -> void:
	for slot in _slots_holding(action):
		var vessel := w.ledger.hotbar_vessel(slot, _me().player_id)
		assert_true(w.ledger_actions.move_to_inventory(vessel.id), "%s to the bag" % action)
		return
	fail("no %s on the hotbar" % action)


func _unbag(action: RuleAction.Kind) -> void:
	for vessel in w.ledger.inventory_vessels(_me().player_id):
		if w.ledger.token(vessel.token_id).action == action:
			assert_true(w.ledger_actions.move_to_hotbar(vessel.id, _free_slot()), "out of the bag")
			return
	fail("no %s in the bag" % action)


## edge から走って跳び、land の真上まで空中を進んで降りる（浮く・追い風）。立てた高さが land と同じなら true。
func _glide_across(edge: Vector3, land: Vector3, frames := 900) -> bool:
	if not get_failures().is_empty():
		return false
	await _walk_to(edge, 0.3)
	_face(land)
	_me().move_intent = Vector2(0.0, 1.0)
	await wait_physics_frames(3)
	w.press_action(JUMP)
	await wait_physics_frames(10)
	for i in frames:
		var flat := _face(land)
		_me().move_intent = Vector2(0.0, 1.0) if flat.length() > 0.35 else Vector2.ZERO
		await tree.physics_frame
		if _me().is_on_floor() or _me().afloat:
			break
		if _me().global_position.y < land.y - 3.0:
			break
	_me().move_intent = Vector2.ZERO
	var at := _me().global_position
	print("    glide %s -> %s ended at %s" % [edge, land, at])
	return absf(at.y - land.y) < 0.6 and Vector2(at.x - land.x, at.z - land.z).length() < 1.5


## 遠くの石に移動を投げ渡し、1 マス動かす。
func _toss_and_push(key: String, action: RuleAction.Kind) -> void:
	await _throw_lend(_block(key), _slot_of(action), SHOT)
	w.press_action(action)
	await wait_physics_frames(45)


## 石が at の範囲に入るまで待つ（流れに運ばれているとき）。
func _drifts_to(key: String, x: float, z: float, frames := 2400) -> bool:
	for i in frames:
		var at := _block(key).global_position
		if absf(at.x - x) < 0.2 and absf(at.z - z) < 0.2:
			return true
		await tree.physics_frame
	print("    %s is at %s" % [key, _block(key).global_position])
	return false
