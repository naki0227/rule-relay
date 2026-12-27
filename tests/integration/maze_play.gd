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


## 石に乗り、貸したジャンプで昇りながら自分も跳んで、onto へ移る（測った上限は石の床から 6.94 m）。
func _leap_from(key: String, onto: Vector3) -> void:
	var stone := _block(key)
	w.press_action(JUMP)
	await _try_walk_to(stone.global_position + Vector3(0, 0.5, 0), 0.25, 240)
	assert_gt(_me().global_position.y, stone.global_position.y + 0.3, "on the stone")
	await _lend(stone, _slot_of(JUMP), SHOT)
	w.press_action(JUMP)
	for i in 150:
		if i == 12:
			w.press_action(JUMP)
		var high := _me().global_position.y > onto.y - 0.1
		var flat := _face(onto)
		_me().move_intent = Vector2(0.0, 1.0) if high and flat.length() > 0.3 else Vector2.ZERO
		if _me().is_on_floor() and i > 30:
			break
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_gt(_me().global_position.y, onto.y - 0.4, "leapt from %s to %s" % [key, onto])


## MazeKit.spiral の棚を、1 段ずつ歩いて上がる（引数は同じ。radius は歩く半径）。
func _climb_spiral(middle: Vector3, radius: float, at: float, turn: float, steps: Vector2i) -> void:
	for i in steps.y - steps.x + 1:
		var angle := deg_to_rad(at + turn * i)
		var spot := middle + Vector3(cos(angle), 0, sin(angle)) * radius
		await _walk_to(Vector3(spot.x, steps.x + i, spot.z), 0.5)


## 同じ能力を 2 つ持てる面で、いま手もとにある方の番号（_slot_of は貸した後の空の器も返す）。
func _slot_at_hand(action: RuleAction.Kind) -> int:
	for slot in RuleLedger.HOTBAR_SIZE:
		var vessel := w.ledger.hotbar_vessel(slot, _me().player_id)
		if vessel == null:
			continue
		var token := w.ledger.token(vessel.token_id)
		if token.action == action and token.is_in_vessel():
			return slot
	return -1


## 石に「跳ぶ」と横の移動を単発で貸し、跳んでいる間に進ませて、段を上げる（人が乗ったままでもよい）。
func _hop_block(key: String, action: RuleAction.Kind) -> void:
	await _lend(_block(key), _slot_of(JUMP), SHOT)
	await _lend(_block(key), _slot_of(action), SHOT)
	w.press_action(JUMP)
	await wait_physics_frames(20)
	w.press_action(action)
	await wait_physics_frames(70)


## 石に乗って跳ね、昇りながら自分も跳んで、同じ高さか下の land へ届くか（関所の検査）。
func _ride_leap(key: String, land: Vector3) -> bool:
	var stone := _block(key)
	var beside := stone.global_position - (land - stone.global_position).normalized() * 1.6
	await _walk_to(Vector3(beside.x, stone.global_position.y - 0.5, beside.z), 0.4)
	w.press_action(JUMP)
	await _try_walk_to(stone.global_position + Vector3(0, 0.5, 0), 0.25, 240)
	await _lend(stone, _slot_of(JUMP), SHOT)
	w.press_action(JUMP)
	for i in 240:
		_face(land)
		_me().move_intent = Vector2(0.0, 1.0) if i > 8 else Vector2.ZERO
		if i == 12:
			w.press_action(JUMP)
		await tree.physics_frame
		if i > 20 and _me().is_on_floor():
			break
	_me().move_intent = Vector2.ZERO
	print("    ride leap %s ended at %s" % [key, _me().global_position])
	return _me().global_position.y > land.y - 0.3 and absf(_me().global_position.x - land.x) < 2.0


## 石にくり返しの力を貸し、そばを歩いて付いていき、done(マス) になったら取り戻す（W を貸すと歩けないので使えない）。
func _drive(key: String, action: RuleAction.Kind, beside: Vector3, done: Callable) -> void:
	var stone := _block(key)
	await _walk_to(stone.global_position + beside, 0.4)
	await _lend(stone, _slot_of(action), REPEAT)
	for i in 3600:
		if done.call(stone.cell()) and not stone.is_moving_horizontally():
			break
		var flat := _face(stone.global_position + beside)
		_me().move_intent = Vector2(0.0, 1.0) if flat.length() > 0.5 else Vector2.ZERO
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	assert_true(done.call(stone.cell()), "%s driven to %s" % [key, stone.cell()])
	await _recall_lent(key, action)


## 投げて貸し、離れた所から単発で動かす。
func _throw_push(key: String, action: RuleAction.Kind, times := 1) -> void:
	for i in times:
		await _throw_lend(_block(key), _slot_of(action), SHOT)
		await _fire(action)
		await wait_physics_frames(20)


## ワープの石へ歩いて乗り、移るのを待つ（出口がふさがっていれば移らず false）。
func _step_warp(at: Vector3, frames: int = 600) -> bool:
	var near := false
	var stood := 0
	for i in frames:
		var flat := _face(at)
		if near and flat.length() > 3.0 or near and absf(_me().global_position.y - at.y) > 3.0:
			_me().move_intent = Vector2.ZERO
			await wait_physics_frames(10)
			return true
		near = near or flat.length() < 1.2
		stood = stood + 1 if flat.length() < 0.25 else 0
		if stood > 90:
			break
		_me().move_intent = Vector2(0.0, 1.0) if flat.length() > 0.2 else Vector2.ZERO
		await tree.physics_frame
	_me().move_intent = Vector2.ZERO
	return false


## グローブで壁を登る。foot まで歩き、toward へ押しつけたまま top の高さまで。着いた高さを返す。
func _scale(foot: Vector3, toward: Vector3, top: float, frames: int = 900) -> float:
	await _walk_to(foot, 0.3)
	for i in frames:
		_face(foot + toward * 30.0)
		_me().move_intent = Vector2(0.0, 1.0)
		await tree.physics_frame
		if _me().global_position.y >= top:
			break
	_me().move_intent = Vector2.ZERO
	return _me().global_position.y


## 縁から to へ向かって歩いて離れ（浮く力があれば滑空し）、足が着くまで進む。着いた所を返す。
func _glide(to: Vector3, frames: int = 900) -> Vector3:
	for i in frames:
		var flat := _face(to)
		_me().move_intent = Vector2(0.0, 1.0) if flat.length() > 0.3 else Vector2.ZERO
		await tree.physics_frame
		if flat.length() < 0.6 and _me().is_on_floor():
			break
	_me().move_intent = Vector2.ZERO
	await wait_physics_frames(5)
	return _me().global_position


## 自分が貸した力だけを取り戻す（石にはじめから付いている力は残る）。
func _recall_lent(key: String, action: RuleAction.Kind) -> void:
	for i in 600:
		if _slot_at_hand(action) >= 0:
			return
		if w.is_within_reach(_block(key)):
			w.interact(_block(key))
		await tree.physics_frame
	fail("could not take %s back from %s" % [RuleAction.Kind.keys()[action], key])


## かばんの中の力をホットバーの空きへ出す。
func _to_hotbar(action: RuleAction.Kind) -> void:
	for v in w.ledger.inventory_vessels(_me().player_id):
		if w.ledger.token(v.token_id).action == action:
			assert_true(w.ledger_actions.move_to_hotbar(v.id, _free_slot()), "in hand")


## ホットバーの力をかばんへしまう（重い・浮くなど、手にあると自分に効く力を休ませる）。
func _to_inventory(action: RuleAction.Kind) -> void:
	var v := w.ledger.hotbar_vessel(_slot_of(action), _me().player_id)
	assert_true(w.ledger_actions.move_to_inventory(v.id), "in the bag")
