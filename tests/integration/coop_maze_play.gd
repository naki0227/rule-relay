extends "res://tests/integration/coop_stage_route.gd"
## 協力の立体迷路を、2〜4 人のオンラインの操作だけで通す部品（これ自体は実行されない）。
## 1 ステージ 1 ファイル test_maze_<stage_id>_coop.gd で使う。人の番号 i は 0 がホスト。
## 瞬間移動・状態の書き換えはしない。仕掛けの状態はホストの画面で見る。
## 書き方は docs/stage-redesign/maze-guide.md の「協力の作り方」。

const FORWARD := RuleAction.Kind.FORWARD
const LEFT := RuleAction.Kind.LEFT
const BACK := RuleAction.Kind.BACK
const RIGHT := RuleAction.Kind.RIGHT
const SHOT := TriggerMode.Kind.SINGLE_SHOT


## 一度つまずいたら、その先を続けて時間を使わない。
func _ok() -> bool:
	return get_failures().is_empty()


func _enter(stage_id: String, players: int) -> void:
	await _start(stage_id, 0, players, false)
	assert_eq(_w(0).def.variant.seats.size(), players, "the co-op layout")


func _walk(i: int, target: Vector3, tolerance: float = 0.35) -> void:
	if _ok():
		await super._walk(i, target, tolerance)


func _go(i: int, route: Array[Vector3]) -> void:
	await _walk_route(i, route)


## 着けないはずの所へ歩いてみる（関所の検査。着けなくても失敗にしない）。
func _try(i: int, target: Vector3, frames := 240) -> bool:
	var me := _w(i).player
	for f in frames:
		var flat := _face(i, target)
		if flat.length() < 0.35 and absf(me.global_position.y - target.y) < 0.7:
			me.move_intent = Vector2.ZERO
			return true
		me.move_intent = Vector2(0, 1)
		if f % 40 == 39 and me.is_on_floor():
			_w(i).press_action(JUMP)
		await tree.physics_frame
	me.move_intent = Vector2.ZERO
	return false


func _face(i: int, target: Vector3) -> Vector3:
	var me := _w(i).player
	var flat := target - me.global_position
	flat.y = 0.0
	me.view_yaw = atan2(-flat.x, -flat.z)
	return flat


## 仲間から受け取った力は自分の器に無いので、空き枠を選んで貸す。
func _lend(i: int, target: Node3D, action: RuleAction.Kind, mode: TriggerMode.Kind) -> void:
	if not _ok():
		return
	if _slot(i, action) != -1:
		await super._lend(i, target, action, mode)
		return
	await party.settle(i)
	var w := _w(i)
	w.select_slot(_free_slot(i))
	w.set_lend_mode(mode)
	var before := party.ledger_digest(i)
	assert_eq(w.lend_to(target, false), RuleLedger.LendResult.OK, "side %d lends on" % i)
	await party.until(func() -> bool: return party.ledger_digest(i) != before, "lend arrives", 180)
	await party.until(party.converged, "after lending on")


func _give(i: int, j: int, action: RuleAction.Kind) -> void:
	if _ok():
		await super._give(i, j, action)


func _has(i: int, action: RuleAction.Kind) -> bool:
	return _w(i).ledger.ability_count(action, party.pid(i)) > 0


## 石や台に付いている力を F で取る。
func _take(i: int, key: String, action: RuleAction.Kind) -> void:
	if not _ok():
		return
	await party.settle(i)
	_w(i).interact(_block(i, key))
	await party.until(func() -> bool: return _has(i, action), "side %d takes it" % i, 180)
	await party.until(party.converged, "after taking")


## 扉・柱・橋（key）が、箱の位置にある（closed）／ない状態で落ち着くまで待つ。
func _door(key: String, closed: bool) -> void:
	if _ok():
		await party.until(
			func() -> bool: return _is_closed(key) == closed, "%s closed %s" % [key, closed], 300
		)
		await wait_physics_frames(12)  # 参加者の画面にも届く


func _is_closed(key: String) -> bool:
	for door in MechanismSet.of(_w(0)).doors:
		if door.spec.key == key:
			return door.is_closed()
	fail("no door %s" % key)
	return false


## 石のそば（中心からの差 beside）へ歩いては、単発で 1 マス押す、を times 回。
func _shove(i: int, key: String, action: RuleAction.Kind, times: int, beside: Vector3) -> void:
	for n in times:
		if not _ok():
			return
		await _walk(i, _block(i, key).global_position + beside, 0.45)
		await _push(i, _block(i, key), action)
		await _settle_block(i, key)


## lender が台に跳ぶ力を貸し、rider が乗って持ち上がり、上の段 onto へ移る（乗る人は跳ばない）。
func _lift_friend(lender: int, rider: int, key: String, onto: Vector3) -> void:
	if not _ok():
		return
	await _walk(rider, _block(rider, key).global_position + Vector3(0, 0.5, 0), 0.2)
	await party.settle(rider)
	await _lend(lender, _block(lender, key), JUMP, SHOT)
	_w(lender).press_action(JUMP)
	await _ride_up(rider, onto)
	await _walk(rider, onto, 0.4)


## 台に貸して自分が乗り、昇りながら自分でも跳んで onto へ移る（跳ぶ力を持っている人）。
func _leap_from(i: int, key: String, onto: Vector3) -> void:
	if not _ok():
		return
	await _walk(i, _block(i, key).global_position + Vector3(0, 0.5, 0), 0.2)
	await _lend(i, _block(i, key), JUMP, SHOT)
	var me := _w(i).player
	_w(i).press_action(JUMP)
	for f in 200:
		if f in [12, 18, 24]:
			_w(i).press_action(JUMP)
		var flat := _face(i, onto)
		if f > 30 and me.is_on_floor() and absf(me.global_position.y - onto.y) < 0.6:
			break
		var go := f > 14 and flat.length() > 0.3 and me.global_position.y > onto.y - 0.2
		me.move_intent = Vector2(0, 1) if go else Vector2.ZERO
		await tree.physics_frame
	me.move_intent = Vector2.ZERO
	assert_gt(me.global_position.y, onto.y - 0.3, "side %d leaps from %s" % [i, key])
	await _walk(i, onto, 0.4)
