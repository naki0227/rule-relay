class_name BellLayouts
extends RefCounted
## W2: 鳴り終わっても残る道と、音を維持する必要のある道を分ける。
## 鐘の局所信号は6mのまま。橋・扉の明示接続はキーで指定する。

const J := RuleAction.Kind.JUMP
const T := RuleAction.Kind.THROW
const S := TriggerMode.Kind.SIGNAL
const D := RuleAction.Kind.RIGHT


## 2-1: 投げるは1個。発射台で鐘を鳴らしたら回収し、遠くの青い石にWを貸す。
static func valley(stage: StageDef) -> void:
	var m := IslandMap.blank(Vector2i(-6, -5), 26, 16)
	m.fill(-5, -3, 1, 5, 0)
	m.fill(5, -3, 8, 1, 0)
	m.fill(13, -3, 18, 3, 0)
	stage.loadouts = [VariantKit.moves([T]), VariantKit.moves()]
	if VariantKit.coop(stage):
		m.fill(4, 5, 9, 9, 0)
		VariantKit.banks(stage, Vector3(-2.5, 0, 2.5), Vector3(6.5, 0, 7.5))
		VariantKit.latched_bridge(
			stage, "south_link", Vector2i(6, 2), Vector2i(2, 3), 0, ["valley_bell"]
		)
		CampaignKit.stone(stage, "return_stone", Vector3i(5, 0, 1))
		VariantKit.plate(stage, "return_socket", Vector3i(5, 0, 0))
		VariantKit.latched_bridge(
			stage, "west_link", Vector2i(2, -2), Vector2i(3, 2), 0, ["return_socket"]
		)
		VariantKit.hint(stage, Vector3(5.5, 0, 1.5), "push", "左クリック", "石を北へ。仲間の橋を架けよう")
	else:
		VariantKit.latched_bridge(
			stage, "west_link", Vector2i(2, -2), Vector2i(3, 2), 0, ["valley_bell"]
		)
	stage.terrain_boxes = m.boxes()
	CampaignKit.stone(stage, "east_stone", Vector3i(14, 0, 1))
	VariantKit.plate(stage, "east_socket", Vector3i(14, 0, 0))
	CampaignKit.bridge(stage, "east_link", Vector2i(9, -2), Vector2i(4, 2), 0, ["east_socket"])
	stage.checkpoints.append(Vector3(7.5, 0, -2.5))
	VariantKit.hint(stage, Vector3(7.5, 0, -1.5), "throw", "C", "向こうの石にWを投げ渡そう")
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(16, -0.1, -3), Vector3(3, 3, 3)), {}, ["valley_bell"]
	)
	CampaignKit.stone(stage, "north_stone", Vector3i(15, 0, 0))
	VariantKit.support(stage, ["east_socket"], "東の橋を支える")


## 2-2: 西の二つ目の信号石は範囲の外から右へ押して鐘に合わせる。
static func echo(stage: StageDef) -> void:
	stage.inlays = [Vector3i(-1, 1, -7)]
	if not VariantKit.coop(stage):
		stage.inlays.append(Vector3i(-1, -1, 0))
	stage.block("echo_stone_2").cell = Vector3i(-5, 4, -11)
	VariantKit.hint(stage, Vector3(-3.5, 4, -9.5), "signal", "D", "石を一つ右へ。鐘の輪に戻そう")
	if VariantKit.coop(stage):
		# 1人目は鐘の側、2人目は台の側。もう一人が鳴らせば台が上がる。
		stage.terrain_boxes.append([Vector3i(-1, 0, 0), Vector3i(0, 0, 4), "rock"])
		VariantKit.banks(stage, Vector3(-0.5, 1, 1.5), Vector3(2.5, 0, 4.5))
		stage.loadouts = [VariantKit.moves([T]), VariantKit.moves([J]), VariantKit.moves()]
		stage.bells[0].position = Vector3(0.5, 2, -1.5)
		stage.block("echo_stone_2").cell = Vector3i(-6, 4, -11)
		VariantKit.hint(stage, Vector3(-0.5, 1, 0.5), "signal", "F", "仲間が台に乗ったら鐘を鳴らそう")
	else:
		stage.terrain_boxes.append([Vector3i(7, 0, 5), Vector3i(7, 0, 7), "rock"])
	# 既存の巣・集合範囲は再度縮めず、そのまま鐘2個と組み合わせる。
	stage.clear_condition = ClearCondition.all_of(
		[
			stage.clear_condition,
			ClearCondition.activate("echo_bell_1"),
			ClearCondition.activate("echo_bell_2")
		]
	)


## 2-3: 互いの進路を開く。南の二つの鐘はいずれも、まだ橋のない時点で操作できる。
static func three(stage: StageDef) -> void:
	var m := IslandMap.blank(Vector2i(-12, -28), 34, 40)
	m.fill(-10, -4, -3, 9, 0)
	m.fill(2, -4, 12, 9, 0)
	m.fill(17, -2, 19, 2, 0)
	m.fill(-9, -16, 8, -10, 0)
	m.fill(-1, -21, -1, -21, 0)
	m.fill(4, -26, 8, -21, 0)
	m.fill(4, -16, 4, -16, 1)
	stage.blocks.clear()
	stage.world_items.clear()
	stage.loadouts = [VariantKit.moves([T]), VariantKit.moves()]
	VariantKit.launcher(stage, "launcher", Vector3i(11, 0, 0), Vector3i.RIGHT)
	stage.bells[0].position = Vector3(-7.5, 0, -2.5)
	stage.bells[1].position = Vector3(-0.5, 0, -20.5)
	stage.creatures[0].position = Vector3(-0.5, 0, -15.5)
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(7.5, 0, 5.5), Vector3(-6.5, 0, 5.5))
		VariantKit.latched_bridge(
			stage, "east_pass", Vector2i(4, -9), Vector2i(3, 5), 0, ["west_bell"]
		)
	else:
		m.fill(-2, 5, 1, 8, 0)
		stage.spawn_points = CampaignKit.spawns(Vector3(6, 0, 6.5))
		VariantKit.latched_bridge(
			stage, "east_pass", Vector2i(4, -9), Vector2i(3, 5), 0, ["west_bell"]
		)
	stage.terrain_boxes = m.boxes()
	VariantKit.latched_bridge(
		stage, "west_pass", Vector2i(-7, -9), Vector2i(3, 5), 0, ["east_bell"]
	)
	var stop := CampaignKit.stone(stage, "nut_step", Vector3i(2, 0, -16))
	stop.tokens.append(StageDef.TokenSpec.new(D, false, S))
	VariantKit.plate(stage, "nut_socket", Vector3i(3, 0, -16))
	VariantKit.latched_bridge(
		stage, "north_pass", Vector2i(6, -20), Vector2i(2, 4), 0, ["nut_socket"]
	)
	stage.checkpoints = [Vector3(10.5, 0, 3.5), Vector3(0.5, 0, -12.5)]
	VariantKit.hint(stage, Vector3(-0.5, 0, -14.5), "throw", "左クリック", "木の実を持った子に投げるを渡そう")
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(4, -0.1, -25), Vector3(5, 3, 3)), {}, VariantKit.all_bells(stage)
	)


## 2-4: 直線で撃てる位置からは始めない。東向きのまま北へ、それから東へ押す。
static func rolling(stage: StageDef) -> void:
	stage.inlays = [Vector3i(-4, 1, -5)]
	stage.block("launcher").cell = Vector3i(1, 0, 4)
	stage.checkpoints[1] = Vector3(-6.5, 2, -6.5)
	stage.terrain_boxes.append([Vector3i(3, 0, 0), Vector3i(6, 0, 4), "rock"])
	stage.terrain_boxes.append([Vector3i(7, -1, -2), Vector3i(7, 0, -2), "rock"])
	if VariantKit.coop(stage):
		# 対岸の2個目を台に貸し、石にSを渡して帰りの橋を作る。
		VariantKit.banks(stage, Vector3(0.5, 0, 6.5), Vector3(-15.5, 0, 3.5))
		stage.loadouts = [VariantKit.moves([T]), VariantKit.moves([J]), VariantKit.moves()]
		CampaignKit.stone(stage, "return_rock", Vector3i(-9, 0, 2))
		VariantKit.plate(stage, "return_pad", Vector3i(-9, 0, 3))
		VariantKit.latched_bridge(
			stage, "return_ledge", Vector2i(-14, 3), Vector2i(4, 2), 0, ["return_pad"]
		)
		stage.terrain_boxes.append([Vector3i(-18, -1, 1), Vector3i(-15, -1, 6), "rock"])
		stage.world_items[0].position = Vector3(-17.5, 0, 3.5)
		VariantKit.hint(stage, Vector3(-16.5, 0, 3.5), "throw", "F", "もう一つの投げるを拾って発射台へ")
	else:
		VariantKit.hint(stage, Vector3(0.5, 0, 4.5), "push", "W", "先に北へ。角で右に押そう")


## 2-5: 固定島に待てば時間切れで全員落ちることはない。2個目の発射台も反復可能。
static func timed(stage: StageDef) -> void:
	stage.inlays = [Vector3i(8, -1, 1), Vector3i(10, -1, 1)]
	stage.mechanisms.doors[1].cell.z = -7
	stage.mechanisms.doors[1].size.z = 2
	stage.terrain_boxes.append([Vector3i(-3, -1, -10), Vector3i(4, 2, -8), "rock"])
	var final_source := OpenIslandsW2.RINGING_BELL
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(8.5, 2, -1.5), Vector3(-3.5, 0, 5.5))
		stage.loadouts = [VariantKit.moves([T]), VariantKit.moves([J]), VariantKit.moves()]
		final_source = "island_bell"
		stage.terrain_boxes.append([Vector3i(-7, -1, -10), Vector3i(-6, 2, -8), "rock"])
		stage.mechanisms.timed_bells.append(
			MechanismSpecs.TimedBellSpec.new(final_source, Vector3(-6.5, 3, -8.5), 5.0)
		)
		VariantKit.launcher(stage, "island_launcher", Vector3i(2, 3, -9), Vector3i.LEFT)
		CampaignKit.item(stage, T, Vector3(3.5, 3, -9.5))
		CampaignKit.bridge(
			stage, "return_span", Vector2i(-3, -7), Vector2i(2, 4), 2, [final_source]
		)
		VariantKit.hint(stage, Vector3(1.5, 3, -8.5), "launcher", "左クリック", "島の台へ投げるを残そう")
	else:
		VariantKit.hint(stage, Vector3(9.5, 2, -1.5), "launcher", "左クリック", "鐘を鳴らし続ければ、橋も残る")
	CampaignKit.bridge(stage, "far_bridge", Vector2i(0, -13), Vector2i(2, 3), 3, [final_source])
	stage.checkpoints.append(Vector3(-1.5, 3, -8.5))
	VariantKit.require_result(stage, ClearCondition.activate(final_source))


## 2-6: 前半は普通の鐘と禁止。後半は装備を集めても、石で最後の鞍部を開ける。
static func ridge(stage: StageDef) -> void:
	stage.inlays = [Vector3i(-5, 3, -15)]
	if not VariantKit.coop(stage):
		stage.inlays.append(Vector3i(0, -1, -6))
	var m := IslandMap.blank(Vector2i(-14, -34), 29, 44)
	m.fill(-12, -6, 12, 8, 0)
	m.fill(-12, -13, 12, -7, 2)
	m.fill(-10, -20, 2, -14, 4)
	m.fill(-6, -25, 2, -21, 6)
	m.fill(3, -25, 12, -14, 2)
	m.fill(-5, -33, 2, -30, 6)
	var goal := OpenIslands.goal_hollow(m, -4, -32, 0, -31)
	stage.blocks.clear()
	var rusty := CampaignKit.lift(stage, m, Vector2i(1, -6), "rusty_lift")
	rusty.tokens.append(StageDef.TokenSpec.new(J, true))
	if VariantKit.coop(stage):
		m.fill(0, -6, 0, 8, -1)
		VariantKit.banks(stage, Vector3(1.5, 0, 3.5), Vector3(-2.5, 0, 3.5))
		stage.loadouts = [VariantKit.moves([J]), VariantKit.moves([T]), VariantKit.moves()]
		var back := CampaignKit.lift(stage, m, Vector2i(-2, -6), "back_lift")
		back.tokens.append(StageDef.TokenSpec.new(J, false, S))
		stage.bells[0].position = Vector3(2.5, 0, -4.5)
		stage.bells.append(StageDef.BellSpec.new("ridge_bell", Vector3(-5.5, 2, -10.5)))
		VariantKit.hint(stage, Vector3(2.5, 0, -3.5), "signal", "F", "反対の棚の台を上げよう")
	else:
		stage.bells[0].position = Vector3(-5.5, 2, -10.5)
	var middle := CampaignKit.lift(stage, m, Vector2i(-7, -13), "wind_lift_a")
	middle.tokens.append(StageDef.TokenSpec.new(J, false, S))
	CampaignKit.lift(stage, m, Vector2i(-4, -13), "wind_lift_b")
	CampaignKit.lift(stage, m, Vector2i(-2, -20), "summit_lift")
	CampaignKit.lift(stage, m, Vector2i(3, -23), "gust_lift")
	stage.world_items[0].position = Vector3(-8.5, 2, -8.5)
	stage.world_items[1].position = Vector3(8.5, 2, -11.5)
	stage.terrain_boxes = m.boxes()
	stage.fixed_cells = m.cliff_cells()
	CampaignKit.stone(stage, "saddle", Vector3i(1, 6, -24))
	VariantKit.plate(stage, "ridge_socket", Vector3i(0, 6, -24))
	CampaignKit.stone(stage, "saddle_west", Vector3i(-1, 6, -24))
	CampaignKit.bridge(
		stage, "saddle_bridge", Vector2i(-3, -29), Vector2i(3, 4), 6, ["ridge_socket"]
	)
	stage.clear_condition = CampaignKit.clear_with(goal, {}, VariantKit.all_bells(stage))
	VariantKit.support(stage, ["ridge_socket"], "尾根の橋を支える")
	VariantKit.hint(stage, Vector3(0.5, 6, -22.5), "push", "移動", "岩を左右どちらからでも、鞍部の板に残そう")
