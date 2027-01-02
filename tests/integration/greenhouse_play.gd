extends "res://tests/integration/maze_play.gd"
## ひみつの温室（O3・ソロ）の立体迷路を操作だけで通すテストの共通部品（これ自体は実行されない）。

const FLOAT := RuleAction.Kind.FLOAT
const SWIM := RuleAction.Kind.SWIM


## 「前」が禁じられ「後ろ」も手もとに無いときは、横を向いて「右」で歩く。
func _back_off_to(target: Vector3, tolerance: float = 0.35, frames: int = 600) -> bool:
	if w.ledger.player_can(BACK, _me().player_id):
		return await super._back_off_to(target, tolerance, frames)
	var stuck := 0
	for i in frames:
		var flat := _face(target)
		if flat.length() <= tolerance and absf(_me().global_position.y - target.y) < 0.7:
			_me().move_intent = Vector2.ZERO
			return true
		_me().view_yaw += PI / 2.0
		_me().move_intent = Vector2(1.0, 0.0)
		stuck = 0 if Vector2(_me().velocity.x, _me().velocity.z).length() > 0.5 else stuck + 1
		if stuck > 6 and _me().is_on_floor():
			w.press_action(JUMP)
			stuck = 0
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	fail("could not sidestep to %s (at %s)" % [target, _me().global_position])
	return false


## 池のふちの stands を順にまわり、箱が見える所から力を投げて貸す。貸せたら true。
func _lend_from_rim(
	target: Node3D, slot: int, mode: TriggerMode.Kind, stands: Array[Vector3]
) -> bool:
	for at in stands:
		if not await _walk_to(at, 0.3):
			return false
		await wait_physics_frames(6)
		_face(target.global_position)
		w.toggle_reach()
		w.select_slot(slot)
		w.set_lend_mode(mode)
		var had := w.ledger.tokens_on(w.entity_ids[_key_of(target)]).size()
		var result := w.lend_to(target, false)
		if result == RuleLedger.LendResult.OK:
			await wait_throws(w)
		if w.throw_mode:
			w.toggle_reach()
		if w.ledger.tokens_on(w.entity_ids[_key_of(target)]).size() > had:
			return true
	return false


func _key_of(target: Node3D) -> String:
	for key: String in w.entity_ids:
		if (
			w.blocks.get(int(w.entity_ids[key])) == target
			or w.creatures.get(int(w.entity_ids[key])) == target
		):
			return key
	return ""


## 箱がどこかで止まるまで待ち、cell にいるか確かめる。
func _stops_at(key: String, cell: Vector3i, frames := 420) -> void:
	var still := 0
	for i in frames:
		var stone := _block(key)
		still = still + 1 if stone.is_settled() else 0
		if still > 24:
			break
		await tree.physics_frame
	assert_eq(_block(key).cell(), cell, "%s stopped" % key)


## 氷の上を、すべりすぎないように小刻みに歩く。
func _over_ice(at: Vector3) -> void:
	for i in 900:
		var flat := _face(at)
		if flat.length() < 0.5:
			break
		_me().move_intent = Vector2(0, 1) if _me().velocity.length() < 2.0 else Vector2.ZERO
		if i % 40 == 39 and _me().velocity.length() < 0.3:
			w.press_action(JUMP)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	await wait_physics_frames(10)


## 立つ所を順にまわり、見えたら投げて押す。cell で止まるか確かめる。
func _slide_box(
	key: String, action: RuleAction.Kind, cell: Vector3i, stands: Array[Vector3]
) -> void:
	assert_true(
		await _lend_from_rim(_block(key), _slot_of(action), SHOT, _along(stands)), "saw %s" % key
	)
	w.press_action(action)
	await wait_physics_frames(10)
	await _stops_at(key, cell)


func _fired(key: String, action: RuleAction.Kind, cell: Vector3i) -> void:
	w.press_action(action)
	await wait_physics_frames(10)
	await _stops_at(key, cell)


## ふち ring（一筆書き）を、いまいる所の近くから終わりまで行き、始めまで戻る順。
func _along(ring: Array[Vector3]) -> Array[Vector3]:
	var here := 0
	for i in ring.size():
		if (
			_me().global_position.distance_to(ring[i])
			< _me().global_position.distance_to(ring[here])
		):
			here = i
	var tour := ring.slice(here)
	for i in range(ring.size() - 2, -1, -1):
		tour.append(ring[i])
	return tour


func _load(key: String, action: RuleAction.Kind, stands: Array[Vector3]) -> void:
	assert_true(
		await _lend_from_rim(_block(key), _slot_of(action), SHOT, _along(stands)), "saw %s" % key
	)
