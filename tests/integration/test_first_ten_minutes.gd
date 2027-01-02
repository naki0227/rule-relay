extends TestCase
## はじめての 10 分の通し（docs/reports/2026-11-22-first-ten-minutes.md）で見つけて直した、画面の文の不具合。
## ひとりで遊ぶ人に「全員」「チーム」と見せない・何もしていないのに断らない・内部の ID や仮の言い方を出さない。

const PROFILE := "zz_test_first_ten"
const JUMP := RuleAction.Kind.JUMP

var director: PartyDirector
var told: PackedStringArray = PackedStringArray()


func before_each() -> void:
	ProgressStore.new().delete(PROFILE)
	director = PartyDirector.new()
	director.profile = PROFILE
	tree.root.add_child(director)
	director.world_changed.connect(_listen)
	director.enter_stage(StageCatalog.INTRO_ID)
	_listen(director.world)
	await wait_physics_frames(5)


func after_each() -> void:
	director.queue_free()
	await tree.process_frame
	ProgressStore.new().delete(PROFILE)


func _listen(world: StageWorld) -> void:
	if not world.message_posted.is_connected(_note):
		world.message_posted.connect(_note)


func _note(text: String) -> void:
	told.append(InputMode.resolve(text))


func _w() -> StageWorld:
	return director.world


func _lift() -> RuleBlock:
	return _w().blocks[int(_w().entity_ids["lift"])]


func _stand_on_the_pad() -> void:
	_w().player.global_position = _w().def.checkpoints[0] + Vector3(0.0, 0.1, 0.0)
	_w().player.velocity = Vector3.ZERO
	await wait_physics_frames(8)


func test_solo_banner_has_no_vote_line() -> void:
	var banner := PartyBanner.describe(director)
	assert_eq(banner, _w().def.display_name, "solo: just the stage name")
	assert_false(banner.contains("全員"), banner)


func test_solo_checkpoint_toast_and_no_refusal_after_lending_on_the_pad() -> void:
	await _stand_on_the_pad()
	assert_ne(director.lifecycle.latest_checkpoint(), PartyLifecycle.STAGE_START, "activated")
	var joined := " ".join(told)
	assert_true(joined.contains("落ちたらここから"), joined)
	assert_false(joined.contains("全員"), "solo: no team words")
	# 台座の上から、窪みのブロックにジャンプを貸す（チェックポイントはもう有効）
	_w().select_slot(4)
	assert_eq(_w().lend_to(_lift(), false), RuleLedger.LendResult.OK)
	await wait_physics_frames(8)
	joined = " ".join(told)
	assert_false(joined.contains("できません"), "not refused for something I did not try: " + joined)
	assert_true(joined.contains("ジャンプを渡しました"), "the same verb as the hint: " + joined)
	assert_false(joined.contains("付与"), joined)
	assert_false(joined.contains("能力["), joined)
	# F で戻すと、案内（「取り戻す」）と同じ言い方
	_w().interact(_lift())
	await wait_physics_frames(2)
	assert_true(" ".join(told).contains("ジャンプを取り戻しました"), " ".join(told))


func test_coop_checkpoint_toast_still_names_the_team() -> void:
	var text := InputMode.resolve(CheckpointWatch.activated_text(2))
	assert_true(text.contains("チーム共通"), text)


func test_a_short_jump_suggests_the_lift_once_without_lending() -> void:
	var garden := _w().get_node("IntroMeadow") as IntroMeadow
	var lift := _lift()
	_w().player.global_position = lift.global_position + Vector3(0.0, 0.6, 0.0)
	await wait_physics_frames(6)
	assert_false(garden._clue_shown)
	assert_eq(garden._bunny.current, RigAnimator.LOOK)
	assert_true(garden._guest.find_children("*", "CollisionObject3D", true, false).is_empty())
	_w().press_action(JUMP)
	await wait_physics_frames(55)
	assert_true(garden._clue_shown)
	assert_eq(garden._bunny.current, RigAnimator.HOP)
	var sign := lift.get_child(-1) as Sprite3D
	assert_true(is_instance_valid(sign))
	if is_instance_valid(sign):
		assert_gt(absf(sign.position.x), 0.5, "the clue clears the rider")
	assert_false(garden._celebrated)
	assert_true(_w().ledger.player_can(JUMP))
	assert_true(_w().ledger.tokens_on(lift.entity_id).is_empty())
	await wait_physics_frames(60)
	var count := lift.get_child_count()
	_w().press_action(JUMP)
	await wait_physics_frames(55)
	assert_eq(lift.get_child_count(), count)


func test_clear_text_and_first_clear_toast_have_no_internal_ids() -> void:
	await _ride_at(_lift(), 2.0, -7.0)
	assert_eq(director.last_clear_text, "", "one loan is only the first terrace")
	var garden := _w().get_node("IntroMeadow") as IntroMeadow
	assert_true(garden._celebrated, "rode the lift to the ledge")
	assert_true(garden._petals.visible)
	assert_eq(garden._bunny.current, RigAnimator.HAPPY)
	var last_lift := _w().blocks[int(_w().entity_ids["relay_lift"])]
	_w().player.global_position = last_lift.global_position + Vector3(-1.4, 0.6, 0.0)
	await wait_physics_frames(4)
	_w().select_slot(4)
	assert_eq(_w().lend_to(last_lift, false), RuleLedger.LendResult.OK)
	assert_eq(director.last_clear_text, "", "the flag is still far above")
	# 旗までの道のりは test_maze_intro_jump_lend が歩き通す。ここではクリアの文だけを見る
	_w().player.global_position = _w().def.clear_condition.goal_area().get_center()
	await wait_physics_frames(60)
	await wait_physics_frames(5)  # 着地を全員集合として判定する次のフレームまで待つ。
	assert_ne(director.last_clear_text, "", "cleared")
	assert_false(director.last_clear_text.contains("付与"), director.last_clear_text)
	await wait_physics_frames(5)
	var joined := " ".join(told)
	assert_true(joined.contains(PartyDirector.FIRST_CLEAR_TEXT), joined)
	assert_false(joined.contains("tmp_"), "no reward IDs on screen: " + joined)
	assert_false(PartyBanner.describe(director).contains("クリア"), "the banner stays short")


func _ride_at(lift: RuleBlock, height: float, stop: float) -> void:
	_w().player.global_position = lift.global_position + Vector3(0.0, 0.6, 1.4)
	await wait_physics_frames(4)
	_w().select_slot(4)
	assert_eq(_w().lend_to(lift, false), RuleLedger.LendResult.OK)
	_w().player.global_position = lift.global_position + Vector3(0.0, 0.6, 0.0)
	await wait_physics_frames(4)
	_w().press_action(JUMP)
	for i in 300:
		if director.last_clear_text != "":
			break
		var at := _w().player.global_position
		if at.z < stop and _w().player.is_on_floor():
			break
		var go := (
			at.y > height + 0.05 or (at.y > height - 1.5 and at.z < lift.global_position.z - 0.75)
		)
		_w().player.move_intent = Vector2(0.0, 1.0) if go else Vector2.ZERO
		_w().player.view_yaw = 0.0
		await tree.physics_frame
	_w().player.move_intent = Vector2.ZERO


func test_token_names_match_the_hotbar() -> void:
	var t := RuleToken.new()
	t.action = JUMP
	assert_eq(t.describe(), "ジャンプ")
	t.is_prohibition = true
	assert_eq(t.describe(), "ジャンプ禁止")


## 落ちている器を拾うと、ホットバーに空きがあればそこへ入り、その枠が選ばれる（2026-11-23 本人の判断
## 「ホットバーに入れる」。比較用配置の頂のジャンプ）。知らせは「ホットバー」で、かばんの案内は出ない。
func test_a_picked_up_jump_lands_on_the_hotbar_and_is_selected() -> void:
	var game := await _solo_game_at_the_summit()
	var w := game.director.world
	var hud := game.current_hud()
	w.interact(null)
	await wait_physics_frames(3)
	assert_false(hud.needs_bag_prompt(), "nothing went into the bag")
	var slot := w.selected_slot
	var v := w.ledger.hotbar_vessel(slot, w.acting_id())
	assert_true(v != null and w.ledger.token(v.token_id).action == JUMP, "the new jump is selected")
	var joined := " ".join(hud.toasts.messages())
	assert_true(joined.contains("ホットバー %d へ" % (slot + 1)), joined)
	assert_false(joined.contains("かばん"), "no bag words when it did not go to the bag: " + joined)
	await _close(game)


## ホットバーがいっぱいのときだけ、拾った能力はかばんへ。知らせは「かばんへ」。ホットバーに空きができたら、
## 何も狙っていなければ照準の下に「E かばんの能力をホットバーへ」を出す。
func test_a_picked_up_jump_goes_to_the_bag_only_when_the_hotbar_is_full() -> void:
	var game := await _solo_game_at_the_summit()
	var w := game.director.world
	var hud := game.current_hud()
	var me := w.acting_id()
	for slot in RuleLedger.HOTBAR_SIZE:
		if w.ledger.hotbar_vessel(slot, me) == null:
			w.ledger.give_player_item(RuleAction.Kind.DASH, false, slot, me)
	w.interact(null)
	await wait_physics_frames(3)
	var joined := " ".join(hud.toasts.messages())
	assert_true(joined.contains("かばんへ"), joined)
	assert_false(joined.contains("通常インベントリ"), "the inventory screen says かばん: " + joined)
	assert_false(hud.needs_bag_prompt(), "no free slot to move it to")
	w.ledger.move_to_inventory(w.ledger.hotbar_vessel(8, me).id)
	await wait_physics_frames(2)
	assert_true(hud.needs_bag_prompt(), "a slot is free and the jump is really in the bag")
	# 入った直後の目的の札が大きい間は案内を出さない（TeachHints）。縮むまで待つ
	await wait_physics_frames(int((ObjectivePanel.BIG_SECONDS + 0.5) * 60.0))
	game.current_input().set_process(false)  # 照準の先によらず、何も狙っていないときの案内を見る
	hud.update_context(null, false, false)
	assert_true(hud.context_actions().has("かばんの能力をホットバーへ"), str(hud.context_actions()))
	game.current_input().set_process(true)
	await _close(game)


## 落ちている能力の隣に立ち、拾う UI を分離する。通常の W1 に予備のジャンプは置かない。
func _solo_game_at_the_summit() -> GameRoot:
	var game := GameRoot.new()
	tree.root.add_child(game)
	game.start_solo(PROFILE)
	await wait_physics_frames(5)
	game.director.classic_stages = true
	game.director.enter_stage("w1_lift_steps")
	await wait_physics_frames(5)
	var w := game.director.world
	var hud := game.current_hud()
	for i in 3:
		hud.hints.used("move")
	assert_false(hud.needs_bag_prompt(), "nothing in the bag yet")
	w.player.global_position = Vector3(4.5, 4.1, -11.5)
	w.player.velocity = Vector3.ZERO
	await wait_physics_frames(4)
	return game


func _close(game: GameRoot) -> void:
	game.shutdown()
	game.queue_free()
	await tree.process_frame
	for path: String in ["user://hints/%s.json" % PROFILE, "user://hints/%s.json.tmp" % PROFILE]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## 同じ能力が 2 枠にあるとき、「×2」はその能力の最初の枠にだけ出す（両方に出すと 4 つあるように見えた）。
func test_two_jumps_show_one_times_two() -> void:
	_w().ledger.give_player_item(JUMP, false, 5, _w().acting_id())
	var hud := Hud.new()
	hud.world = _w()
	tree.root.add_child(hud)
	await tree.process_frame
	hud.refresh()
	var stacks := hud.hotbar_stacks()
	assert_eq(stacks[4], 2, "the first jump slot says x2")
	assert_eq(stacks[5], 0, "the second one does not repeat it")
	hud.queue_free()


## クリアした後（広場へ戻るのを待つ間）は、照準の下に案内を出さない（ゴールの窪みで「Space ジャンプ」が出ていた）。
func test_no_hint_after_the_clear() -> void:
	var hud := Hud.new()
	hud.world = _w()
	tree.root.add_child(hud)
	var objectives := ObjectivePanel.new()
	objectives.name = "Objectives"
	objectives.director = director
	objectives.hud = hud
	hud.add_child(objectives)
	await wait_physics_frames(int((ObjectivePanel.BIG_SECONDS + 0.5) * 60.0))
	hud.update_context(null, false, false)
	assert_false(hud.context_actions().is_empty(), "a first-step hint before the clear")
	director.last_clear_text = "クリア！"
	hud.update_context(null, false, false)
	assert_true(hud.context_actions().is_empty(), str(hud.context_actions()))
	hud.queue_free()


func test_replay_clock_and_record_are_personal() -> void:
	assert_eq(ReplayTime.clock(59.999), "1:00.00")
	assert_false(PartyBanner.describe(director).contains("自己ベスト"))
	director.tracker.seconds = 65.25
	director._on_clear()
	assert_eq(director.map_entries("w1")[0].personal_best, "1:05.25（1人）")
	director.enter_stage(StageCatalog.INTRO_ID)
	assert_true(PartyBanner.describe(director).contains("自己ベスト 1:05.25"))
	var records := PackedStringArray()
	_w().personal_best.connect(func(value: String) -> void: records.append(value))
	director.tracker.seconds = 58.5
	director._on_clear()
	assert_eq(records, PackedStringArray(["0:58.50（1人）"]))
	assert_false(PartyBanner.describe(director).contains("自己ベスト"))
	director.enter_stage(StageCatalog.INTRO_ID)
	_w().personal_best.connect(func(value: String) -> void: records.append(value))
	director.tracker.seconds = 60.0
	director._on_clear()
	assert_eq(records.size(), 1)
