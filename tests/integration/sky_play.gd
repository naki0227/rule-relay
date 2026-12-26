extends "res://tests/integration/maze_play.gd"
## 空と風（W3）の立体迷路を操作だけで通すテストの共通部品（これ自体は実行されない）。


## 同じ能力を 2 つ持っているときは、まだ貸していないほうの枠を選ぶ。
func _slot_of(action: RuleAction.Kind) -> int:
	for slot in _slots_holding(action):
		if w.ledger.token(w.ledger.hotbar_vessel(slot, _me().player_id).token_id).is_in_vessel():
			return slot
	return super._slot_of(action)


## 舟（といの中の石）に action をくり返しで貸し、cell に着くまで待つ。乗っていてもよい。
## 手が届くなら最後に取り戻す。
func _sail(key: String, action: RuleAction.Kind, cell: Vector3i, frames := 2400) -> void:
	if not get_failures().is_empty():
		return
	var boat := _block(key)
	if w.is_within_reach(boat):
		await _lend(boat, _slot_of(action), REPEAT)
	else:
		await _throw_lend(boat, _slot_of(action), REPEAT)
	for i in frames:
		if boat.cell() == cell and not boat.is_moving_horizontally():
			break
		await tree.physics_frame
	assert_eq(boat.cell(), cell, "%s sailed %s" % [key, action])
	if w._within_touch(boat):
		w.interact(boat)
		await wait_physics_frames(2)


## 舟が cell で止まるのを待って、その上に立つ。
func _board(key: String, cell: Vector3i) -> void:
	assert_true(await _wait_shuttle_at(key, cell), "%s is at the dock" % key)
	await _walk_to(RuleBlock.cell_center(cell) + Vector3(0, 0.5, 0), 0.25, 200)


## 鐘で跳ねる段（SkyKit.bell_steps）を levels 段上がる。at は最初の台の上、dir は進む向き。
func _climb_bell_steps(bell: String, at: Vector3, dir: Vector3, levels: int) -> void:
	await _walk_to(at, 0.25)
	if not get_failures().is_empty():
		return
	_face(w.bells_by_key[bell].global_position)
	w.interact(w.bells_by_key[bell])
	for i in levels:
		var pad := at + dir * 2.0 * i + Vector3(0, 2.0 * i, 0)
		await _walk_to(pad, 0.25)
		await _hop_to(pad + dir * 1.1 + Vector3(0, 2, 0))
	assert_gt(_me().global_position.y, at.y + 2.0 * levels - 0.3, "climbed the bell steps")


## 跳ねる台に乗ったまま待ち、onto の高さを越えたらそこへ歩く。
func _hop_to(onto: Vector3, frames := 700) -> void:
	for i in frames:
		var flat := _face(onto)
		if flat.length() < 0.45 and _me().is_on_floor() and _me().global_position.y > onto.y - 0.2:
			break
		var high := _me().global_position.y > onto.y - 0.05
		_me().move_intent = Vector2(0, 1) if high else Vector2.ZERO
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO


## 鐘で戸・橋が動く前に、戸の向こうが見えているか（ずるをしていないか）を確かめるため、
## 渡す相手まで地形にさえぎられていないことを調べる。
func _sees(target: Node3D) -> bool:
	var from := _me().global_position + Vector3(0, 1.5, 0)
	var query := PhysicsRayQueryParameters3D.create(
		from, target.global_position, Tuning.LAYER_TERRAIN
	)
	return w.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
