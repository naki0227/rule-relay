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
