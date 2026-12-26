extends "res://tests/integration/maze_play.gd"
## 遠征（6-4・ソロ）の立体迷路。四つの地方を違う順で回る二つの道と、巻き道の切れ目の関所。

const RAFT := "raft"
const SIGNED := "lookout_lift"
const FLOAT := RuleAction.Kind.FLOAT
const TREE := Vector3(-18.5, 0, 22.5)


func _board_the_raft() -> void:
	await _route([Vector3(-16.4, 0, 6.0), Vector3(-16.0, 0, 3.6)])
	await _shove(RAFT, LEFT, 2, Vector3(1.5, -0.5, 0))
	await wait_physics_frames(40)
	await _walk_to(Vector3(-18.4, 0, 3.5), 0.3)
	w.press_action(JUMP)
	await _walk_to(_block(RAFT).global_position + Vector3(0, 0.5, 0), 0.25)


func _wait_raft(done: Callable) -> void:
	for i in 4500:
		if done.call(_block(RAFT).cell()) and not _block(RAFT).is_moving_horizontally():
			break
		await tree.physics_frame
	assert_true(done.call(_block(RAFT).cell()), "sailed to %s" % _block(RAFT).cell())


## かばんに入った力を、空いた枠へ出して使えるようにする。
func _to_hotbar(action: RuleAction.Kind) -> void:
	for v in w.ledger.inventory_vessels(_me().player_id):
		if w.ledger.token(v.token_id).action == action:
			assert_true(w.ledger_actions.move_to_hotbar(v.id, _free_slot()), "in hand")


func _west() -> void:
	await _board_the_raft()
	# 左と前を両方貸すと、岩山にそって角を曲がる
	await _lend(_block(RAFT), _slot_of(LEFT), REPEAT)
	await _lend(_block(RAFT), _slot_of(FORWARD), REPEAT)
	await _wait_raft(func(at: Vector3i) -> bool: return at.z <= -7)
	# 前は貸しているので、後ろ向きに跳んで岸へ下りる
	_me().view_yaw = PI
	_me().move_intent = Vector2(0.0, -1.0)
	w.press_action(JUMP)
	await wait_physics_frames(28)
	_me().move_intent = Vector2.ZERO
	assert_lt(_me().global_position.z, -7.2, "ashore")
	await _recall_all_from(RAFT)
	_to_hotbar(FLOAT)
	await _ring("west_bell")
	assert_true(await _wait_door("lake_gate", false))
	await _route([Vector3(-20.0, 0, -9.5), Vector3(-15.5, 0, -9.5)])


## 出発の岩山へ裏から登り直し、浮いて谷の小島へ。
func _east() -> void:
	await _route([Vector3(-9.0, 0, 18.0), Vector3(-10.5, 0, 24.5), Vector3(-14.0, 0, 29.5)])
	await _route([Vector3(-3.0, 9, 30.5), Vector3(5.0, 9, 28.5)])
	var isle := await _glide(Vector3(26.0, 0, 18.5))
	assert_almost(isle.y, 0.0, 0.2, "landed on the isle")
	await _ring("east_bell")
	assert_true(await _step_warp(Vector3(25.5, 0, 19.5)), "home by the stone")


func _forest() -> void:
	await _route([Vector3(-28.0, 0, 22.5), Vector3(-18.5, 0, 25.2)])
	await _lend_by_throwing(_creature("forest_creature"), _slot_of(THROW))
	assert_true(await _wait_until_rung("forest_bell"), "the nut rang the bell")


func _lookout() -> void:
	await _walk_to(Vector3(14.6, 0, -25.5))
	await _recall_all_from(SIGNED)
	await _walk_to(Vector3(13.5, 0, -28.0))
	await _hand_off_ban(JUMP, _block("spare_stone"))
	await _walk_to(Vector3(14.6, 0, -25.5))
	assert_true(await _ride_leap(SIGNED, Vector3(19.0, 6, -25.5)), "up the lookout")
	await _ring("lookout_bell")


func _up_the_winding_road() -> void:
	await _route([Vector3(0.5, 0, 14.5), Vector3(5.5, 1, 7.6), Vector3(9.6, 2, 4.6)])
	await _route([Vector3(12.6, 3, 0.4), Vector3(13.6, 4, -4.5), Vector3(12.7, 5, -9.8)])
	await _route([Vector3(9.8, 6, -14.0), Vector3(5.2, 7, -16.8), Vector3(0.5, 8, -18.0)])
	await _route([Vector3(-5.0, 9, -17.6), Vector3(-9.0, 10, -15.3), Vector3(-13.0, 11, -11.0)])
	await _route([Vector3(-12.7, 12, -4.5), Vector3(-11.6, 13, 0.4), Vector3(-8.8, 14, 4.6)])
	await _route([Vector3(-4.0, 15, 7.5), Vector3(-2.5, 16, 2.5)])
	await _walk_into_goal()
	assert_true(await _cleared())


func test_west_first_then_the_raft_carries_me_east() -> void:
	await _enter(StageCatalog.EXPEDITION_ID)
	await _route(
		[
			Vector3(-4.0, 9, 30.0),
			Vector3(-13.5, 0, 29.5),
			Vector3(-10.5, 0, 24.5),
			Vector3(-9.0, 0, 16.0)
		]
	)
	await _west()
	await _route([Vector3(-16.5, 0, 8.0), Vector3(-10.5, 0, 16.0)])
	await _east()
	await _route([Vector3(-9.0, 0, 16.0), Vector3(-13.0, 0, 14.0), Vector3(-28.5, 0, 13.0)])
	await _forest()
	await _route([Vector3(-28.5, 0, 22.5), Vector3(-28.5, 0, 13.0), Vector3(-13.0, 0, 13.5)])
	await _route([Vector3(0.5, 0, 13.0), Vector3(0.5, 0, -4.0), Vector3(17.0, 0, -22.5)])
	await _lookout()
	await _walk_to(Vector3(17.0, 6, -25.0))
	await _route([Vector3(14.0, 0, -20.0), Vector3(0.5, 0, -4.0)])
	await _up_the_winding_road()


## 先に見張り台で手袋を取る。池の岩壁も大木も、外から登って鳴らせる。いかだの力だけ借りて谷へ飛ぶ。
func test_lookout_first_then_the_gloves_climb_everything() -> void:
	await _enter(StageCatalog.EXPEDITION_ID)
	await _route([Vector3(1.0, 9, 25.0), Vector3(0.5, 0, 17.0), Vector3(0.5, 0, -4.0)])
	await _route([Vector3(17.0, 0, -22.5)])
	await _lookout()
	await _pick_and_wear(Vector3(20.5, 6, -23.5), RuleVessel.Part.HANDS)
	await _route([Vector3(17.0, 6, -25.0), Vector3(14.0, 0, -20.0), Vector3(0.5, 0, -4.0)])
	await _route([Vector3(-14.0, 0, -5.5), Vector3(-16.5, 0, -10.0)])
	await _scale(Vector3(-16.6, 0, -13.5), Vector3(-1, 0, 0), 3.9)
	await _route([Vector3(-19.0, 4, -13.5), Vector3(-21.8, 0, -10.8)])
	await _ring("west_bell")
	assert_true(await _wait_door("lake_gate", false))
	await _route([Vector3(-20.0, 0, -9.5), Vector3(-15.0, 0, -9.5), Vector3(-16.4, 0, 2.0)])
	await _recall_all_from(RAFT)
	_to_hotbar(FLOAT)
	await _route([Vector3(-15.0, 0, 9.0), Vector3(-9.0, 0, 16.0), Vector3(-10.5, 0, 22.5)])
	await _scale(Vector3(-11.5, 0, 22.5), Vector3(-1, 0, 0), 9.0)
	await _walk_to(Vector3(-17.0, 9, 21.6))
	await _ring("forest_bell")
	await _route([Vector3(-11.0, 0, 22.5)])
	await _east()
	await _route([Vector3(2.5, 0, 16.0)])
	await _up_the_winding_road()


## 関所: 鐘を鳴らす前の切れ目は跳び越せない。札の付いた石は跳ねず、谷の小島へは走って跳んでも届かない。
func test_the_gaps_the_sign_and_the_abyss_hold() -> void:
	await _enter(StageCatalog.EXPEDITION_ID)
	await _route([Vector3(1.0, 9, 25.0), Vector3(0.5, 0, 15.5)])
	await _route([Vector3(5.5, 1, 7.6), Vector3(9.6, 2, 4.6), Vector3(12.8, 3, 1.0)])
	_face(Vector3(13.5, 5, -9.0))
	_me().move_intent = Vector2(0.0, 1.0)
	await wait_physics_frames(18)
	w.press_action(JUMP)
	await wait_physics_frames(90)
	_me().move_intent = Vector2.ZERO
	assert_lt(_me().global_position.y, 1.0, "fell into the gap")
	await _route([Vector3(17.0, 0, -5.0), Vector3(17.0, 0, -22.5), Vector3(14.6, 0, -25.5)])
	assert_false(await _ride_leap(SIGNED, Vector3(19.0, 6, -25.5)), "the sign keeps it down")
