extends "res://tests/integration/maze_play.gd"
## ひみつの温室（O3・ソロ）の立体迷路を操作だけで通すテストの共通部品（これ自体は実行されない）。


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
