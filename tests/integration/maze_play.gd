extends "res://tests/integration/world_playing.gd"
## 立体迷路のステージ（src/stages/mazes/）を操作だけで通すテストの共通部品（これ自体は実行されない）。
## 1 ステージ 1 ファイル test_maze_<stage_id>.gd で使う。瞬間移動・状態の書き換えはしない。

const SHOT := TriggerMode.Kind.SINGLE_SHOT
const REPEAT := TriggerMode.Kind.REPEAT


func before_each() -> void:
	super.before_each()
	director.classic_stages = false


## 一度つまずいたら、その先を歩き続けて時間を使わない。
func _walk_to(target: Vector3, tolerance: float = 0.35, frames: int = 600) -> bool:
	return get_failures().is_empty() and await super._walk_to(target, tolerance, frames)


## 同じ能力を 2 つ持ち、片方を貸している間は、手もとに残っているほうの枠を選ぶ。
func _slot_of(action: RuleAction.Kind) -> int:
	for slot in RuleLedger.HOTBAR_SIZE:
		var v := w.ledger.hotbar_vessel(slot, _me().player_id)
		var t := w.ledger.token(v.token_id) if v != null else null
		if t != null and t.action == action and not t.is_prohibition and t.holder_ids.is_empty():
			return slot
	return super._slot_of(action)


func _route(points: Array[Vector3]) -> void:
	for at in points:
		await _walk_to(at)


## ブロックに能力を単発で貸し、その場で 1 回動かす（貸した能力は動くと手もとへ戻る）。
func _push_block(key: String, action: RuleAction.Kind) -> void:
	await _lend(_block(key), _slot_of(action), SHOT)
	await _fire(action)
	await wait_physics_frames(20)


## ブロックのそば（ブロックの中心からの差）へ歩いては押す、を times 回。
func _shove(key: String, action: RuleAction.Kind, times: int, beside: Vector3) -> void:
	for i in times:
		await _walk_to(_block(key).global_position + beside, 0.4)
		await _push_block(key, action)


## 離れてから動かすために、能力を貸すだけ（あとで _fire(action)）。
func _leave_with(key: String, action: RuleAction.Kind, mode := SHOT) -> void:
	await _lend(_block(key), _slot_of(action), mode)


func _rests_on(key: String) -> bool:
	var ids := PackedInt32Array([1])
	return (w.clear_snapshot(ids, ids).supported as PackedStringArray).has(key)


## いまいる石に乗り、貸したジャンプと自分のジャンプを重ねて、足もとがどこまで上がるか（関所の検査）。
func _ride_height(key: String) -> float:
	var stone := _block(key)
	if _me().global_position.y < stone.global_position.y:
		await _walk_to(stone.global_position + Vector3(0, -0.5, 1.6), 0.4)
	w.press_action(JUMP)
	await _try_walk_to(stone.global_position + Vector3(0, 0.5, 0), 0.25, 240)
	assert_gt(_me().global_position.y, stone.global_position.y + 0.3, "on the stone")
	await _lend(stone, _slot_of(JUMP), SHOT)
	w.press_action(JUMP)
	var peak := 0.0
	for i in 120:
		peak = maxf(peak, _me().global_position.y)
		if i == 12:
			w.press_action(JUMP)
		await tree.physics_frame
	print("    ride peak %s %.2f" % [key, peak])
	return peak


## 台（石）に単発のジャンプを貸して乗り、昇りながら自分も跳んで、onto（ふつうの乗り方では届かない段・対岸）へ移る。
func _leap_from(key: String, onto: Vector3) -> void:
	if not await _try_leap_from(key, onto):
		fail("could not leap from %s to %s (at %s)" % [key, onto, _me().global_position])


func _try_leap_from(key: String, onto: Vector3) -> bool:
	if not get_failures().is_empty():
		return false
	await _climb_on(key)
	await _lend(_block(key), _slot_of(JUMP), SHOT)
	_face(onto)
	w.press_action(JUMP)
	for i in 180:
		if i == 12:
			w.press_action(JUMP)
		var flat := _face(onto)
		if i > 20 and _me().is_on_floor() and absf(_me().global_position.y - onto.y) < 0.6:
			_me().move_intent = Vector2.ZERO
			return true
		var wall := onto.y - _me().global_position.y
		var go := i > 12 and flat.length() > 0.3 and (wall < 0.2 or flat.length() > 1.6)
		_me().move_intent = Vector2(0, 1) if go else Vector2.ZERO
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	return false


## 床の上の石へ、自分で跳んで乗る（先に貸すと、乗るために跳んだときに石だけが跳ねる）。
func _climb_on(key: String) -> void:
	await _walk_to(_block(key).global_position + Vector3(0, 0.5, 0), 0.2)
	await wait_physics_frames(12)


## 床の上の石に乗ってから単発のジャンプを貸し、乗ったまま上の段 onto へ移る。
func _ride_up(key: String, onto: Vector3) -> void:
	if not get_failures().is_empty():
		return
	await _climb_on(key)
	await _lend(_block(key), _slot_of(JUMP), SHOT)
	w.press_action(JUMP)
	for i in 180:
		var flat := _face(onto)
		if flat.length() < 0.4 and _me().is_on_floor():
			break
		_me().move_intent = (
			Vector2(0, 1) if _me().global_position.y > onto.y - 0.1 else Vector2.ZERO
		)
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_gt(_me().global_position.y, onto.y - 0.3, "rode %s up onto %s" % [key, onto])


## 高さを決めずに、x・z の点を順に歩く（らせんや斜面のように、1 段ずつ高さの変わる道）。最後に高さ y を確かめる。
func _over(points: Array[Vector2], y: float) -> void:
	for at in points:
		var arrived := false
		for i in 40:
			if not get_failures().is_empty():
				return
			var here := Vector3(at.x, _me().global_position.y, at.y)
			if await _try_walk_to(here, 0.35, 30):
				arrived = true
				break
		if not arrived:
			fail("could not walk over to %s (at %s)" % [at, _me().global_position])
	for i in 60:
		if _me().is_on_floor():
			break
		await tree.physics_frame
	assert_almost(_me().global_position.y, y, 0.6, "height at the end of the path")


## 石が cell に止まるまで待つ（繰り返しの移動で滑らせたとき）。
func _until_cell(key: String, cell: Vector3i, frames := 1500) -> bool:
	var stone := _block(key)
	for i in frames:
		if stone.cell() == cell and stone.is_grounded() and not stone.is_moving_horizontally():
			return true
		await tree.physics_frame
	print("    %s is at %s" % [key, stone.cell()])
	return false


## 石にジャンプと移動を両方貸し、跳んでいる間に動かす（1 マス先の、2 段まで高い所へ移る）。
func _hop_block(key: String, action: RuleAction.Kind) -> void:
	await _lend(_block(key), _slot_of(JUMP), SHOT)
	await _lend(_block(key), _slot_of(action), SHOT)
	w.press_action(JUMP)
	await wait_physics_frames(14)
	w.press_action(action)
	await wait_physics_frames(90)
