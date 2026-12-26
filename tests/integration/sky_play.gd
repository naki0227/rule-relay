extends "res://tests/integration/maze_play.gd"
## 空と風（W3）の立体迷路を操作だけで通すテストの共通部品（これ自体は実行されない）。

## W1・W2 で教え終わっている操作（案内の検査で、慣れたことにする）。
const LEARNED: PackedStringArray = [
	"move",
	"look",
	"jump",
	"select",
	"lend",
	"fire",
	"recall",
	"push",
	"jump_then_move",
	"ground",
	"creature_move",
	"ban",
	"equip",
	"save",
]

var hud: Hud


func after_each() -> void:
	if hud != null:
		hud.queue_free()
		hud = null
	await super.after_each()


## 画面の案内を、いまの島につなぐ。
func _attach_hud() -> void:
	hud = Hud.new()
	hud.world = w
	tree.root.add_child(hud)
	await wait_physics_frames(2)
	for key in LEARNED:
		for i in HintMemory.LEARN_AFTER:
			hud.hints.used(key)


func _shown() -> PackedStringArray:
	hud.update_context(null, false, false)
	return hud.context_actions()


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
## 鐘が台から遠いときは、ring_from（鳴らしに立つ所）を渡す。
func _climb_bell_steps(
	bell: String, at: Vector3, dir: Vector3, levels: int, ring_from := Vector3.INF
) -> void:
	await _walk_to(at if ring_from == Vector3.INF else ring_from, 0.25)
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
		from, target.global_position + Vector3(0, 0.6, 0), Tuning.LAYER_TERRAIN
	)
	return w.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## らせんの道（SkyKit.helix）を、向き start から高さ from → to まで歩く。段は自分のジャンプで上がる。
func _climb_helix(center: Vector3, radius: float, start: float, from: float, to: float) -> void:
	for i in range(0, int(to - from) + 1):
		var a := start + TAU * i / 8.0
		await _walk_to(center + Vector3(cos(a) * radius, from + i, sin(a) * radius), 0.6, 240)


## 発射台に「投げる」を貸す・取り戻す。
func _arm(key: String) -> void:
	await _lend(_block(key), _slot_of(THROW), TriggerMode.Kind.NONE)


func _disarm(key: String) -> void:
	var target := _block(key)
	assert_true(w._within_touch(target), "%s is within reach %s" % [key, _me().global_position])
	w.interact(target)
	await wait_physics_frames(2)
	assert_true(w.ledger.player_can(THROW, _me().player_id), "the throw is back")


## 石に乗り、貸したジャンプと自分のジャンプを重ねて、onto（石の床から 6.9 m まで）へ跳び移る。
func _vault(key: String, onto: Vector3) -> void:
	if get_failures().is_empty():
		var landed := await _vault_reaches(key, onto)
		assert_true(landed, "vaulted from %s to %s, %s" % [key, onto, _me().global_position])


## early は、onto より何 m 低いうちから横へ動き出すか（遠くへ跳ぶとき）。
func _vault_reaches(key: String, onto: Vector3, early := 0.05) -> bool:
	var stone := _block(key)
	if _me().global_position.y < stone.global_position.y + 0.3:
		await _walk_to(stone.global_position + Vector3(0, -0.5, 1.6), 0.4)
		w.press_action(JUMP)
	await _try_walk_to(stone.global_position + Vector3(0, 0.5, 0), 0.25, 240)
	assert_gt(_me().global_position.y, stone.global_position.y + 0.3, "on the stone")
	await _lend(stone, _slot_of(JUMP), SHOT)
	w.press_action(JUMP)
	for i in 240:
		var flat := _face(onto)
		if flat.length() < 0.5 and _me().is_on_floor():
			break
		if i == 12:
			w.press_action(JUMP)
		var high := _me().global_position.y > onto.y - early
		_me().move_intent = Vector2(0, 1) if high else Vector2.ZERO
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	return _me().is_on_floor() and _me().global_position.y > onto.y - 0.3


## 石に action をくり返しで貸し、ついて歩いて、cell の手前で取り戻して止める。
func _send(key: String, action: RuleAction.Kind, cell: Vector3i) -> void:
	if not get_failures().is_empty():
		return
	var stone := _block(key)
	var dir := Vector3(cell - stone.cell()).normalized()
	await _walk_to(stone.global_position + Vector3(0, -0.5, 0) - dir * 1.8, 0.4)
	await _lend(stone, _slot_of(action), REPEAT)
	for i in 3600:
		if stone.cell() == cell:
			break
		var flat := _face(stone.global_position - dir * 1.8)
		_me().move_intent = Vector2.ZERO
		if flat.dot(dir) > 0.3:
			# W を貸しているあいだは前へ歩けないので、横を向いて D で歩く
			var sideways := action == FORWARD
			_me().view_yaw += PI / 2.0 if sideways else 0.0
			_me().move_intent = Vector2(1, 0) if sideways else Vector2(0, 1)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	w.interact(stone)
	await wait_physics_frames(20)
	assert_eq(stone.cell(), cell, "%s sent %s" % [key, action])


## 縁から跳び、すぐ空中ダッシュで land へ。
func _fly(edge: Vector3, land: Vector3) -> void:
	if get_failures().is_empty():
		var landed := await _dash_jump_across(edge, land)
		assert_true(landed, "flew %s to %s, at %s" % [edge, land, _me().global_position])


## 石で跳ね、いちばん高い所の手前で横へ出て、空中ダッシュで onto へ。
func _vault_dash(key: String, onto: Vector3) -> bool:
	var stone := _block(key)
	if _me().global_position.y < stone.global_position.y + 0.3:
		await _walk_to(stone.global_position + Vector3(0, -0.5, 1.6), 0.4)
		w.press_action(JUMP)
	await _try_walk_to(stone.global_position + Vector3(0, 0.5, 0), 0.25, 240)
	await _lend(stone, _slot_of(JUMP), SHOT)
	w.press_action(JUMP)
	for i in 300:
		var flat := _face(onto)
		if flat.length() < 0.6 and _me().is_on_floor():
			break
		if i == 12:
			w.press_action(JUMP)
		if i > 12 and _me().velocity.y < 1.0 and _me().global_position.y > onto.y - 1.0:
			w.press_action(DASH)
		_me().move_intent = Vector2(0, 1) if _me().velocity.y < 8.0 and i > 20 else Vector2.ZERO
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	return _me().is_on_floor() and _me().global_position.y > onto.y - 0.3
