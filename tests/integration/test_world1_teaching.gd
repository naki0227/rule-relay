extends "res://tests/integration/island_playthrough.gd"
## 操作ガイドが出て、学習した入力の案内が消えることを確かめる。
## 座標依存のUI見本には旧配置を使う。通常W1の通しは test_maze_*.gd（ソロ）と test_meadow_progression_coop.gd。

const RELAY := StageCatalog.RELAY_ID
const BACK := RuleAction.Kind.BACK

var hud: Hud


func after_each() -> void:
	if hud != null:
		hud.queue_free()
		hud = null
	await super.after_each()


## このステージの画面（案内を選ぶ HUD）を、いまの島につなぐ。
func _attach_hud() -> void:
	hud = Hud.new()
	hud.world = w
	tree.root.add_child(hud)
	await wait_physics_frames(2)
	for key: String in ["move", "look", "jump"]:
		_learn(key)


func _learn(key: String) -> void:
	for i in HintMemory.LEARN_AFTER:
		hud.hints.used(key)


func _shown(target: Node3D = null) -> PackedStringArray:
	var in_reach := target != null and w.is_within_reach(target)
	hud.update_context(target, in_reach, false)
	return hud.context_actions()


# --- 1-2 みんなで回す: F で取り戻す ------------------------------------------------


## 立体迷路の配置でも、はねる台のそばで「取れる」と出て、F で取ると持て、慣れたら消える
## （取らずに上がれないことは test_maze_relay_carry）。
func test_relay_maze_teaches_taking_the_jump() -> void:
	director.classic_stages = false
	await _enter(RELAY)
	await _attach_hud()
	assert_false(w.ledger.player_can(JUMP, _me().player_id), "nobody starts with a jump")
	await _walk_to(Vector3(-0.5, 0, 2))
	assert_eq(_shown(), PackedStringArray(), "quiet on the way")
	await _walk_to(Vector3(-4.5, 0, -13.5))
	assert_eq(_shown(), PackedStringArray(["はねる台から一つだけの跳ぶ力を取れる"]))
	assert_eq(hud.context_keys(), PackedStringArray(["F"]))
	await _recall_all_from("bouncer")
	assert_true(w.ledger.player_can(JUMP, _me().player_id), "took the jump with F")
	_learn("recall")
	assert_false(_shown().has("はねる台から一つだけの跳ぶ力を取れる"), "gone once learned")


## 台のジャンプを F で取ると、その枠が選ばれる。空になった台を狙っても「W を渡す」とは出ない
## （2026-11-23。はじめての 10 分の通しで、取った直後も W のままで、W を台へ返しそうになった）。
func test_relay_the_jump_taken_from_the_post_is_selected() -> void:
	await _enter(RELAY)
	await _attach_hud()
	w.select_slot(0)
	await _take_the_post_jump()
	_learn("recall")
	var post := _block("jump_post")
	var shown := _shown(post)
	assert_false(shown.has("Wを渡す"), str(shown))


## 案内: 台のそばで「台を見て取る」、狙うと「取る」。取ると数え、ジャンプを渡したブロックでは「取り戻す」。
func test_relay_hints_teach_taking_back() -> void:
	await _enter(RELAY)
	await _attach_hud()
	var post := _block("jump_post")
	await _walk_to(post.global_position + Vector3(0.0, -0.5, 1.4), 0.4)
	assert_eq(_shown(), PackedStringArray(["台を見て取る"]), "the stage's spot near the post")
	assert_eq(_shown(post), PackedStringArray(["取る"]), "aiming at it")
	assert_eq(hud.context_keys(), PackedStringArray(["F"]))
	w.interact(post)
	hud.hints.used("recall")  # ゲームでは PlayerInput が数える（test_first_timer）
	await wait_physics_frames(2)
	assert_false(_shown(post).has("取る"), "nothing left on the post")
	w.select_slot(_slot_of(JUMP))
	assert_eq(w.lend_to(post, false), RuleLedger.LendResult.OK)
	_learn("fire")
	assert_eq(_shown(post), PackedStringArray(["取り戻す"]), "my own lent jump")
	_learn("recall")
	assert_eq(_shown(post), PackedStringArray(), "gone once learned")


func _take_the_post_jump() -> void:
	var post := _block("jump_post")
	await _walk_to(post.global_position + Vector3(0.0, -0.5, 1.4), 0.4)
	w.interact(post)
	await wait_physics_frames(2)
	assert_true(w.ledger.player_can(JUMP, _me().player_id), "took the jump with F")
	assert_ne(_slot_of(JUMP), -1, "it went straight to the hotbar (no bag to open)")
	assert_eq(w.selected_slot, _slot_of(JUMP), "the jump just taken is selected")


# --- 1-3 持ち上げ台の段々: ブロックの W/A/S/D --------------------------------------


## 浜で石 1 の真下に来ると「石にSを渡す」。単発の S を押すと数え、3 回で消える。
func test_lift_steps_spot_teaches_pushing_the_stone() -> void:
	await _enter("w1_lift_steps")
	await _attach_hud()
	await _walk_to(Vector3(-3.5, 0.0, 0.6), 0.3)
	assert_eq(_shown(), PackedStringArray(["石にSを渡す"]))
	_lend(_block("stone_low"), _slot_of(BACK), TriggerMode.Kind.SINGLE_SHOT)
	assert_eq(_shown(), PackedStringArray(["貸したSを使う"]), "then the key that fires it")
	assert_eq(hud.context_keys(), PackedStringArray(["S"]))
	for i in HintMemory.LEARN_AFTER:
		hud.hints.used("push")
	_learn("fire")
	w.press_action(BACK)
	await wait_physics_frames(40)
	assert_eq(_shown(), PackedStringArray(), "quiet once learned")


## 立体迷路の配置でも、動物のそばで「借りられる」、石のそばで「押せる」と出て、慣れたら消える。
func test_lift_steps_maze_teaches_borrowing_and_pushing() -> void:
	director.classic_stages = false
	await _enter("w1_lift_steps")
	await _attach_hud()
	await _walk_to(Vector3(-8.0, 0, 1.0))
	assert_eq(_shown(), PackedStringArray(["どうぶつから跳ぶ力を借りられる。巣へ行くときは返そう"]))
	_learn("recall")
	assert_eq(_shown(), PackedStringArray(), "gone once learned")
	await _walk_to(Vector3(-4.5, 0, -0.5))
	assert_eq(_shown(), PackedStringArray(["石に動く力を渡すと、その向きへ押せる"]))
	_learn("push")
	assert_eq(_shown(), PackedStringArray(), "gone once learned")


## ブロックにジャンプと W/A/S/D の単発を両方渡すと「跳んでから進む」（Space → W の予約）。
func test_jump_then_move_hint_when_a_block_holds_both() -> void:
	await _enter("w1_push_path")
	await _attach_hud()
	var lift := _block("meadow_lift")
	await _walk_to(lift.global_position + Vector3(1.4, 0.5, 0.0), 0.4)
	_lend(lift, _slot_of(JUMP), TriggerMode.Kind.SINGLE_SHOT)
	_lend(lift, _slot_of(RuleAction.Kind.FORWARD), TriggerMode.Kind.SINGLE_SHOT)
	assert_eq(_shown(), PackedStringArray(["跳んでから進む"]))
	assert_eq(hud.context_keys(), PackedStringArray(["Space→W"]))
	_learn("jump_then_move")
	assert_eq(_shown(), PackedStringArray(["貸したWを使う"]), "then the plain fire hint")


# --- 1-4 押し石の小道: 金縁のブロックを押そう -----------------------------------------------


## 段のふちの下で「金縁のブロックを押そう」。地面に渡すと数える。投げるは、まだ持っていない。
func test_push_path_spot_teaches_lending_to_the_ground() -> void:
	await _enter("w1_push_path")
	assert_eq(_slot_of(RuleAction.Kind.THROW), -1, "throw is taught in chapter three")
	await _attach_hud()
	await _walk_to(Vector3(-2.5, 0.0, 1.0), 0.4)
	assert_eq(_shown(), PackedStringArray(["金縁のブロックを押そう"]))
	assert_eq(hud.context_keys(), PackedStringArray(["左クリック"]))
	_learn("ground")
	assert_eq(_shown(), PackedStringArray(), "gone once learned")


## 立体迷路の配置に金縁は無い。溝のそばで「向こう岸の下まで押す」と出て、慣れたら消える。
func test_push_path_maze_teaches_pushing_to_the_far_bank() -> void:
	director.classic_stages = false
	await _enter("w1_push_path")
	await _attach_hud()
	await _walk_to(Vector3(-12.0, 0, 3.0))
	assert_eq(_shown(), PackedStringArray(), "quiet on the way")
	await _walk_to(Vector3(-12.0, 0, -2.5))
	assert_eq(_shown(), PackedStringArray(["溝の石を、向こう岸の下まで押そう"]))
	_learn("push")
	assert_eq(_shown(), PackedStringArray(), "gone once learned")


# --- 1-5 丘の上の旗: 投げる ---------------------------------------------------------


## 小島の生き物は、触る届き方では届かず、幅 14 の空は走って跳んでも、重ね跳び（約 8.4 m）に
## ダッシュ（3 マス）を足しても越えない。だから「投げる」が要る。
func test_hill_islet_critter_needs_a_throw() -> void:
	await _enter(StageCatalog.HILL_ID)
	var critter := _creature("islet_critter")
	var slot := await _take_the_spare_s()
	await _walk_to(Vector3(9.3, 0.0, 5.5), 0.3)
	assert_false(w.is_within_reach(critter), "out of touch reach from the beach's edge")
	w.select_slot(slot)
	assert_ne(w.lend_to(critter, false), RuleLedger.LendResult.OK, "touch cannot give it")
	var gap := float(OpenIslands.HILL_ISLET_X0 - 10)
	assert_gt(gap, 8.4 + Tuning.DASH_CELLS + 1.0, "no jump-and-dash crosses the gap")
	assert_false(await _try_walk_to(critter.global_position, 0.6, 200), "cannot walk over")
	assert_false(critter.can_walk(), "the critter still waits")


## 浜の東の端の近くで「投げると遠くへ届く」、生き物を狙うと「[C] 投げるで届く」。投げると数える。
func test_hill_spot_and_aim_teach_throwing() -> void:
	await _enter(StageCatalog.HILL_ID)
	await _attach_hud()
	await _walk_to(Vector3(8.5, 0.0, 6.2), 0.3)
	assert_eq(_shown(), PackedStringArray(["投げると遠くへ届く"]))
	assert_eq(hud.context_keys(), PackedStringArray(["C"]))
	var critter := _creature("islet_critter")
	assert_eq(_shown(critter), PackedStringArray(["投げるで届く"]), "aiming beats the spot")
	_learn("throw")
	assert_eq(_shown(), PackedStringArray(), "gone once learned")


## 装備を拾うと「[E] そうびする」。身につけたら消える（ホットバー・かばんの装備は効かない）。
func test_hill_equipment_hint_until_worn() -> void:
	await _enter(StageCatalog.HILL_ID)
	await _attach_hud()
	_learn("throw")
	await _walk_to(Vector3(8.5, 0.0, 3.5), 0.6)
	await _walk_to(Vector3(8.5, 1.0, 1.5))
	await _walk_to(Vector3(8.5, 2.0, -0.5))
	await _walk_to(Vector3(8.5, 3.0, -3.5))
	await _walk_to(Vector3(7.5, 3.0, -5.0), 0.6)
	w.interact(null)
	await wait_physics_frames(2)
	await _walk_to(Vector3(8.5, 3.0, -3.5), 0.4)
	assert_eq(_shown(), PackedStringArray(["そうびする"]))
	assert_eq(hud.context_keys(), PackedStringArray(["E"]))
	# 拾ったブーツは身につけずにホットバーへ入っている（2026-11-23。ADR 0021）
	for v in carried(w.ledger, _me().player_id):
		if v.part == RuleVessel.Part.FEET:
			assert_eq(v.location, RuleVessel.Location.HOTBAR, "the boots sit on the hotbar")
			assert_true(w.ledger_actions.equip(v.id), "wear the boots")
	assert_eq(_shown(), PackedStringArray(), "worn: the hint is learned")
	assert_false(hud.hints.should_show("equip"))


## 立体迷路の配置では、上の畑のふちで「両方貸すと 2 段上まで跳べる」と出て、慣れたら消える。
func test_hill_maze_teaches_jump_then_move_at_the_edge() -> void:
	director.classic_stages = false
	await _enter(StageCatalog.HILL_ID)
	await _attach_hud()
	assert_eq(_shown(), PackedStringArray(), "quiet at the start")
	await _walk_to(Vector3(-6.0, 0, 4.0))
	await _walk_to(Vector3(-6.0, 0, 2.4))
	assert_eq(_shown(), PackedStringArray(["石に跳ぶ力と前へを両方貸すと、2 段上まで跳べる"]))
	_learn("jump_then_move")
	assert_eq(_shown(), PackedStringArray(), "gone once learned")


# --- 1-6 採石場: 禁止（上に立つ人にも効く） -----------------------------------------


## 底の石のジャンプ禁止は、その上に立つ人にも効く。F で取ると自分に効き、手放すと跳べる。
func test_quarry_banned_stone_stops_the_rider_until_the_ban_is_handed_off() -> void:
	await _enter(StageCatalog.QUARRY_ID)
	await _attach_hud()
	_learn("throw")  # 1-5 で覚えた（遠くの石を狙っても「投げるで届く」を出さない）
	var stone := _block("stone_a")
	await _walk_to(stone.global_position + Vector3(0.0, -0.5, 1.4), 0.4)
	await _walk_to(stone.global_position + Vector3(0.0, 0.5, 0.0), 0.3)
	await wait_physics_frames(30)
	assert_gt(_me().global_position.y, 0.9, "standing on the stone")
	assert_eq(_shown(), PackedStringArray(["下を見て禁止を取る"]), "the ban under my feet")
	assert_false(_me().can(JUMP), "the ban on the stone applies to its rider")
	var before := _me().global_position.y
	w.press_action(JUMP)
	await wait_physics_frames(20)
	assert_almost(_me().global_position.y, before, 0.05, "no jump on the banned stone")
	assert_eq(_shown(stone), PackedStringArray(["禁止を取る"]), "aiming at it")
	w.interact(stone)
	await wait_physics_frames(2)
	assert_false(w.ledger.player_can(JUMP, _me().player_id), "now the ban is in my hand")
	assert_eq(_shown(stone), PackedStringArray(["禁止をえらぶ"]), "how to let go: pick the ban")
	var other := _block("stone_b")
	await _walk_to(other.global_position + Vector3(-1.4, -0.5, 0.0), 0.4)
	assert_eq(_shown(other), PackedStringArray(["禁止を取る"]), "the other stone has its own ban")
	w.select_slot(_ban_slot(JUMP))
	_learn("lend")
	_hand_off_ban(JUMP, other)
	await _walk_to(stone.global_position + Vector3(0.0, 0.5, 0.0), 0.3)
	await wait_physics_frames(30)
	assert_true(_me().can(JUMP), "the freed stone lets its rider jump")


# --- 教える順番の全体 ---------------------------------------------------------------


## 広場: 次に遊ぶステージの洞くつにだけ光の柱（はじめは W1。地図ではそのステージに「つぎはここ」）。
func test_hub_beam_points_at_the_next_w1_cave_and_the_map_highlights_the_stage() -> void:
	var first := Overworld.build(OverworldState.first_visit())
	var nexts := first.overworld.caves.filter(
		func(c: OverworldLayout.CaveSpec) -> bool: return c.next
	)
	assert_eq(nexts.size(), 1, "one beam")
	assert_eq((nexts[0] as OverworldLayout.CaveSpec).world_id, "w1")
	assert_eq(
		OverworldLayout.recommended_stage(OverworldState.first_visit()), StageCatalog.INTRO_ID
	)
	var state := OverworldState.first_visit()
	state.cleared.append(StageCatalog.INTRO_ID)
	var later := Overworld.build(state)
	assert_true(later.overworld.cave("w1").next, "after the intro, the W1 cave still glows")
