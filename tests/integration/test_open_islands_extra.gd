extends "res://tests/integration/island_playthrough.gd"
## 「けものの巣」と「札の庭」を、ひとりで最初から最後まで自動で遊ぶ（通しプレイ。docs/adr/0011）。
## 操作はプレイヤーと同じ（歩く・段差で跳ぶ・渡す・乗る・拾う・装備する・回収する・鐘を鳴らす）で、
## 瞬間移動はしない。どちらの島も、ひとりの道 2 通りと協力の近道 1 通りを通す。
## 部品は island_playthrough.gd。関所と詰みの試遊は test_island_probes_extra.gd。

const BACK := RuleAction.Kind.BACK
const RIGHT := RuleAction.Kind.RIGHT
const CLIMB := RuleAction.Kind.CLIMB
const DASH := RuleAction.Kind.DASH

# --- けものの巣 ----------------------------------------------------------------


## 生き物の近く（浜の西）へ歩いて、能力を触って渡す（生き物は発動方式を持たない）。
func _give_kit(slots: Array[int]) -> void:
	var critter := _creature("kit")
	await _walk_to(critter.global_position + Vector3(1.6, 0.0, 0.0), 0.4)
	for slot in slots:
		_lend(critter, slot, TriggerMode.Kind.NONE)


## 浜の窪みのブロックで段へ、段の窪みのブロックで台地へ上がる。
func _lifts_to_the_plateau() -> void:
	await _lift_up("shore_lift", Vector3(4.5, 0.0, -3.5), Vector3(3.5, 2.0, -7.5))
	await _lift_up("terrace_lift", Vector3(4.5, 2.0, -8.5), Vector3(3.5, 4.0, -12.5))


## 協力の近道: 仲間のジャンプがもう 1 つあれば、1 個を生き物に渡しても、もう 1 個で自分も
## 石と瓦礫の段を上がれる（グローブを取りに行かない）。
func test_creature_nest_coop_two_jumps_share_the_stone_steps() -> void:
	await _enter(StageCatalog.NEST_ID)
	_gift_from_teammate(JUMP)
	await _slide_stone("step_stone", Vector3(-4.4, 0.0, -2.5), LEFT, Vector3i(-10, 0, -3))
	await _give_kit([_slot_of(JUMP), _slot_of(RIGHT)])
	assert_true(w.ledger.player_can(JUMP, _me().player_id), "still one jump left")
	await _walk_to(Vector3(-9.5, 1.0, -2.5))
	await _walk_to(Vector3(-11.5, 2.0, -3.5))
	await _walk_to(Vector3(-10.5, 2.0, -8.5))
	await _walk_to(Vector3(-9.5, 3.0, -9.5))
	await _walk_to(Vector3(-9.5, 4.0, -11.5))
	assert_true(await _wait_creature_in("kit", OpenIslandsExtra.NEST), "the kit reached its nest")
	await _walk_into_goal([Vector3(0.5, 4.0, -13.5)])
	assert_true(await _cleared(), "shared the jumps with the kit")


# --- 札の庭 --------------------------------------------------------------------


## 協力の近道: 決まりを手放してから、仲間のジャンプでジャンプ×2 にすれば、段差 2 を直接跳べる
## （窪みのブロックも札付きの台も要らない）。
func test_ban_garden_coop_double_jump_skips_the_signed_lift() -> void:
	await _enter(StageCatalog.GARDEN_ID)
	await _walk_to(Vector3(0.5, 0.0, -4.5))
	_hand_off_ban(JUMP, w.terrain_target(Vector3i(0, -1, -3)))
	_gift_from_teammate(JUMP)
	await _walk_to(Vector3(0.5, 2.0, -9.5))
	await _walk_to(Vector3(-1.5, 2.0, -14.5))
	await _walk_to(Vector3(-1.5, 4.0, -17.5))
	await _ring("shrine_bell")
	assert_true(w.ledger.tokens_on(_block("shrine_lift").entity_id).size() == 1, "sign untouched")
