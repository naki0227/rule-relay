extends TestCase
## 空中の操作（Tuning.PLAYER_AIR_ACCEL）: 助走したジャンプの距離は変えず、止まったまま跳んでから
## 空中で進むことと、空中での切り返しだけを難しくする
## （地上の速さは一瞬で最高になるので、W とジャンプを同時に押せば全速で跳べる）（2026-12-01 本人「ジャンプと W さえあれば簡単に越えられる。シビアでない」）。
## 谷の幅の関所（越えられる 3・縁ぎりぎりの 4・越えられない 5）は test_island_probes*.gd が確かめる。

var world: StageWorld


## 平らな草地だけの島（北へ 30 マス）。
static func flat_stage() -> StageDef:
	var def := StageDef.new()
	def.stage_id = "zz_air_control"
	def.display_name = "空中の操作の試し"
	def.terrain_boxes = [[Vector3i(-3, -1, -30), Vector3i(3, -1, 3), "grass"]]
	def.spawn_points = [Vector3(0.5, 0.0, 1.5)]
	var moves: Array[RuleAction.Kind] = [
		RuleAction.Kind.FORWARD,
		RuleAction.Kind.BACK,
		RuleAction.Kind.JUMP,
	]
	def.set_loadout_for_all(moves)
	def.clear_condition = ClearCondition.all_at_goal(
		AABB(Vector3(-3.0, -0.1, -30.0), Vector3(7.0, 3.0, 2.0))
	)
	return def


func before_each() -> void:
	world = StageWorld.new()
	world.setup(flat_stage())
	tree.root.add_child(world)
	var loadout := StageLoadout.new(world.def, world.entity_ids)
	loadout.apply(world.ledger, PackedInt32Array([RuleLedger.PLAYER_ID]))
	world.player.view_yaw = 0.0  # 北（-z）を向く
	await wait_physics_frames(10)


func after_each() -> void:
	world.queue_free()
	await tree.process_frame


## 跳んでから着地するまでの、北への距離（m）。run_frames が 0 なら止まったまま跳び、浮いてから前へ入れる。
## turn_back なら跳んだ直後から後ろへ入れる。
func _jump_distance(run_frames: int, turn_back: bool = false) -> float:
	var p := world.player
	p.move_intent = Vector2(0.0, 1.0) if run_frames > 0 else Vector2.ZERO
	await wait_physics_frames(run_frames)
	var start := p.global_position.z
	world.press_action(RuleAction.Kind.JUMP)
	await wait_physics_frames(3)
	assert_false(p.is_on_floor(), "in the air")
	p.move_intent = Vector2(0.0, -1.0) if turn_back else Vector2(0.0, 1.0)
	for i in 120:
		if p.is_on_floor():
			break
		await tree.physics_frame
	p.move_intent = Vector2.ZERO
	return start - p.global_position.z


func test_a_running_jump_keeps_its_full_distance() -> void:
	var d := await _jump_distance(30)
	assert_gt(d, 3.4, "running jump still carries about 3.6 m (gap-3 routes stay open): %.2f" % d)


## 前は空中でも一瞬で全速になり、止まって跳んでから W を入れても 3.4 m ほど進めた。
func test_jumping_in_place_then_pressing_forward_goes_only_a_little() -> void:
	var d := await _jump_distance(0)
	assert_lt(d, 2.3, "speed builds slowly in the air: %.2f" % d)
	assert_gt(d, 0.8, "but it still moves forward: %.2f" % d)


## 前は空中でも一瞬で逆向きの全速になり、3.2 m 戻れた。いまは止まるのは早いが、戻る速さはゆっくりしか付かない。
func test_turning_back_in_mid_air_only_goes_back_a_little() -> void:
	var d := await _jump_distance(30, true)
	assert_gt(d, -1.6, "pulling back stops you, but you drift back only a little: %.2f" % d)


## 空中の勢いの寄せ方（PlayerAvatar.air_momentum_step）の単体の確かめ。
func test_air_momentum_brakes_fast_and_builds_slowly() -> void:
	var dt := 1.0 / 60.0
	var m := PlayerAvatar.air_momentum_step(Vector2(0, -5), Vector2.ZERO, dt)
	assert_almost(m.length(), 5.0 - Tuning.PLAYER_AIR_BRAKE * dt, 0.001, "letting go brakes fast")
	m = PlayerAvatar.air_momentum_step(Vector2.ZERO, Vector2(0, -5), dt)
	assert_almost(m.length(), Tuning.PLAYER_AIR_ACCEL * dt, 0.001, "pressing W builds slowly")
	m = PlayerAvatar.air_momentum_step(Vector2(0, -5), Vector2(-5, 0), dt)
	assert_almost(m.y, -5.0 + Tuning.PLAYER_AIR_BRAKE * dt, 0.001, "the old direction fades fast")
	assert_almost(m.x, -Tuning.PLAYER_AIR_ACCEL * dt, 0.001, "the new direction builds slowly")
