class_name MeadowLayouts
extends RefCounted
## W1: 貸す → 帰ってくる → もう一度使う。協力では相手の道を先に作る。
## 1〜4は投げるを使わず、各操作を手の届く位置で行える配置にする。

const J := RuleAction.Kind.JUMP
const R := TriggerMode.Kind.REPEAT


## 1-1: 最初の地形・案内は残し、二枚目の同高台で単発の自動返却を利用する。
static func intro(stage: StageDef) -> void:
	var m := IslandMap.blank(Vector2i(-6, -16), 13, 24)
	m.fill(-5, -5, 5, 6, 0)
	m.fill(-5, -10, 5, -6, 2)
	m.fill(-5, -16, 5, -11, 4)
	stage.blocks.clear()
	if VariantKit.coop(stage):
		m.fill(0, -5, 0, 6, -1)
		VariantKit.banks(stage, Vector3(-0.5, 0, 2.5), Vector3(1.5, 0, 2.5))
		stage.loadouts = [VariantKit.moves([J]), VariantKit.moves()]
		CampaignKit.lift(stage, m, Vector2i(1, -5), "lift")
		# Sで南へ1マス押す。支持床へ落ちて西の0→1→2をつなぐ。
		CampaignKit.stone(stage, "west_step", Vector3i(-2, 2, -6))
		stage.checkpoints = [Vector3(-2.5, 2, -7.5)]
		VariantKit.hint(stage, Vector3(-0.5, 0, -4.5), "lend", "左クリック", "向こうの台で仲間を上げよう")
		VariantKit.hint(stage, Vector3(-1.5, 2, -6.5), "push", "左クリック", "石にSを渡して道を作ろう")
	else:
		m.fill(-2, -1, 2, 0, 1)
		CampaignKit.lift(stage, m, Vector2i(0, -5), "lift")
		stage.checkpoints.append(Vector3(-2.5, 2, -7.5))
	CampaignKit.lift(stage, m, Vector2i(0, -10), "relay_lift")
	var goal := OpenIslands.goal_hollow(m, -2, -15, 2, -14)
	stage.terrain_boxes = m.boxes()
	stage.clear_condition = ClearCondition.all_at_goal(goal)
	VariantKit.hint(stage, Vector3(0.5, 2, -8.5), "lend", "左クリック", "戻ったジャンプを次の台へ")


## 1-2: どちらもJは2個。協力側は両岸とも地面から台に乗れる。
static func relay(stage: StageDef) -> void:
	var m := IslandMap.blank(Vector2i(-7, -15), 15, 24)
	stage.blocks.clear()
	stage.hint_spots.clear()
	m.fill(-6, -1, 6, 7, 0)
	if VariantKit.coop(stage):
		m.fill(-6, -4, 6, -2, 0)
		m.fill(0, -8, 0, 7, -1)
		m.fill(-6, -8, -1, -5, 2)
		m.fill(1, -8, 6, -5, 2)
		m.fill(-6, -14, 6, -9, 4)
		VariantKit.banks(stage, Vector3(-1.5, 0, 4.5), Vector3(2.5, 0, 4.5))
		_post(stage, "jump_post", Vector3i(-1, 0, 0))
		_post(stage, "east_post", Vector3i(1, 0, 0))
		CampaignKit.lift(stage, m, Vector2i(-1, -4), "west_lift")
		CampaignKit.lift(stage, m, Vector2i(1, -4), "bouncer")
		CampaignKit.lift(stage, m, Vector2i(-1, -8), "west_return")
		CampaignKit.lift(stage, m, Vector2i(1, -8), "east_return")
		stage.checkpoints = [Vector3(-3.5, 0, 2.5), Vector3(2.5, 2, -6.5)]
		VariantKit.hint(stage, Vector3(1.5, 0, 0.5), "recall", "F", "二つのジャンプを分けよう")
	else:
		m.fill(-6, -6, 6, -2, 1)
		m.fill(0, -13, 6, -7, 3)
		m.fill(-6, -14, -1, -7, 5)
		_post(stage, "jump_post", Vector3i(0, 0, 2))
		var bouncer := CampaignKit.lift(stage, m, Vector2i(2, -6), "bouncer")
		bouncer.tokens.append(StageDef.TokenSpec.new(J, false, R))
		CampaignKit.lift(stage, m, Vector2i(0, -9), "turn_lift")
		stage.checkpoints = [Vector3(-2.5, 1, -3.5), Vector3(3.5, 3, -8.5)]
		VariantKit.hint(stage, Vector3(2.5, 3, -6.5), "recall", "F", "繰り返しのジャンプを回収")
	VariantKit.hint(stage, Vector3(0.5, 0, 2.5), "recall", "F", "台を見て取る")
	stage.hint_spots[-1].while_holding = "jump_post"
	var left := -2 if VariantKit.coop(stage) else -5
	var goal := OpenIslands.goal_hollow(m, left, -13, left + 3, -12)
	stage.terrain_boxes = m.boxes()
	stage.clear_condition = ClearCondition.all_at_goal(goal)


static func _post(stage: StageDef, key: String, cell: Vector3i) -> void:
	var post := CampaignKit.stone(stage, key, cell)
	post.color = Color(0.85, 0.65, 0.35)
	post.tokens.append(StageDef.TokenSpec.new(J))


## 1-3: ソロは動物から借りたJで先回り。協力は上の操作担当が初めから中段にいる。
static func steps(stage: StageDef) -> void:
	stage.inlays = [Vector3i(-1, 1, -7)]
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-5.5, 2, -2.5), Vector3(-1.5, 0, 4.5))
		stage.world_items.clear()
		stage.block("terrace_lift").tokens.append(StageDef.TokenSpec.new(J))
		stage.block("stone_low").cell = Vector3i(-4, 2, -1)
		stage.block("stone_high").cell = Vector3i(-4, 4, -8)
		stage.inlays = [Vector3i(-3, 1, -7)]
		# 上の棚からSで落とす操作口と、下の動物を待たせる平場。
		stage.terrain_boxes.append([Vector3i(-9, -1, -4), Vector3i(-9, 1, -1), "rock"])
		stage.checkpoints = [Vector3(-1.5, 2, -3.5), Vector3(2.5, 4, -10.5)]
		VariantKit.hint(stage, Vector3(-3.5, 2, -2.5), "push", "左クリック", "南へ石を落とし、仲間の道に")
	else:
		stage.block("stone_low").cell = Vector3i(-4, 2, -2)
		stage.block("stone_high").cell = Vector3i(-4, 4, -9)
		VariantKit.hint(stage, Vector3(-3.5, 0, 4.5), "recall", "F", "ジャンプを借りて先に上がろう")


## 1-4: 動物の通る中央と、動かしても石が落ち切らない支持床を分離する。
static func path(stage: StageDef) -> void:
	if not VariantKit.coop(stage):
		stage.inlays = [
			Vector3i(-2, 1, -1),
			Vector3i(-1, 1, -1),
			Vector3i(5, 1, -1),
			Vector3i(0, 1, -6),
			Vector3i(5, 2, -8)
		]
		VariantKit.hint(stage, Vector3(-0.5, 2, -4.5), "push", "左クリック", "溝の底に石をひとつ")
		return
	var m := IslandMap.blank(Vector2i(-10, -16), 21, 25)
	m.fill(-3, 0, 3, 7, 0)
	m.fill(-3, -6, 3, -1, 2)
	m.fill(-3, -7, 3, -7, 1)
	m.fill(-3, -15, 3, -8, 3)
	m.fill(-1, -14, 0, -13, 4)
	m.fill(-8, -5, -4, 4, 2)
	m.fill(4, -6, 8, -2, 2)
	m.fill(4, -1, 8, 5, 0)
	m.fill(-4, 1, -4, 3, 0)
	var goal := OpenIslands.goal_hollow(m, 4, -5, 7, -4)
	stage.blocks.clear()
	stage.inlays = [Vector3i(-3, 1, -1), Vector3i(3, 1, -1), Vector3i(1, 1, -6), Vector3i(2, 2, -8)]
	stage.terrain_boxes = m.boxes()
	VariantKit.banks(stage, Vector3(-6.5, 2, 1.5), Vector3(5.5, 0, 3.5))
	stage.checkpoints = [Vector3(-2.5, 0, 2.5), Vector3(0.5, 2, -3.5)]
	stage.clear_condition = CampaignKit.clear_with(goal, {"kit": OpenIslandsW1.PATH_NEST})
	stage.hint_spots.clear()
	VariantKit.hint(stage, Vector3(-3.5, 2, -0.5), "push", "左クリック", "石を南へ押して一段ずつ")
	VariantKit.hint(stage, Vector3(2.5, 2, -5.5), "ground", "左クリック", "北の溝を埋めよう")


## 1-5: 7mの張り出しの裏は足場がない。西の岩陰を伝うか、東の飛び石を折り返す。
## 投げられるのは高い棚から。手袋を渡せば自分は台やブーツ、跳ぶ力を渡せば壁や予備の力。
static func hill(stage: StageDef) -> void:
	var m := IslandMap.blank(Vector2i(-12, -22), 44, 33)
	var multi := VariantKit.coop(stage)
	m.fill(-10, 2, 10, 8, 0)
	m.fill(-9, 0, -6, 1, 0)
	m.fill(-10, -12, 4, -1, 7)
	m.fill(5, -12, 11, -9, 7)
	m.fill(-8, -19, 1, -13, 9)
	var goal := OpenIslands.goal_hollow(m, -6, -18, -2, -16)
	# 東ルートの幅2の谷。登りの勢いだけで全ての足場には乗れない。
	m.fill(7, 0, 10, 1, 2)
	m.fill(8, -5, 11, -3, 3)
	m.fill(8, -8, 11, -6, 5)
	# 幅13の海の先。二段の直登と一段ずつの折返しの両方を動物が選べる。
	m.fill(25, -14, 29, -10, 5)
	m.fill(25, -18, 29, -15, 7)
	m.fill(28, -15, 29, -14, 6)
	var animal := stage.creatures[0]
	animal.position = Vector3(26.5, 5, -11.5)
	animal.wish_text = "あの岩の上に巣があるよ。ひとりじゃ歩けない…"
	var nest := CampaignKit.perch_box(Vector2i(25, -18), 7, Vector2i(3, 2))
	stage.clear_condition = CampaignKit.clear_with(goal, {animal.key: nest})
	stage.blocks.clear()
	stage.world_items.clear()
	stage.hint_spots.clear()
	StageParts.gloves(stage, Vector3(-6.5, 0, 3.5))
	StageParts.boots(stage, Vector3(8.5, 0, 3.5))
	CampaignKit.lift(stage, m, Vector2i(0, -12), "lift")
	var spare := CampaignKit.stone(stage, "spare_post", Vector3i(7, 7, -10))
	spare.tokens.append(StageDef.TokenSpec.new(RuleAction.Kind.BACK))
	stage.checkpoints = [Vector3(-3.5, 7, -5.5), Vector3(6.5, 7, -10.5)]
	if multi:
		# 最初は谷を挟んで別々。西の手袋・東のJ・上の投げるを合流させる。
		m.fill(-2, 2, 2, 8, -1)
		m.fill(4, -8, 6, -6, 7)
		VariantKit.banks(stage, Vector3(7.5, 0, 5.5), Vector3(-6.5, 0, 5.5))
		stage.loadouts = [
			VariantKit.moves([J]), VariantKit.moves(), VariantKit.moves([J]), VariantKit.moves()
		]
		for n in range(3, 5):
			stage.helpers[n] = [_gear(RuleAction.Kind.HIGH_JUMP, Vector3(6.5, 0, 3.5))]
		stage.helpers[4].append(_gear(RuleAction.Kind.CLIMB, Vector3(-8.5, 0, 3.5)))
		CampaignKit.item(stage, RuleAction.Kind.THROW, Vector3(-1.5, 7, -5.5))
		CampaignKit.stone(stage, "meeting_step", Vector3i(-3, 9, -13))
		VariantKit.hint(stage, Vector3(-3.5, 9, -14.5), "push", "S", "落とす石が最後の仲間の一段目に")
	else:
		_post(stage, "high_post", Vector3i(-8, 7, -8))
		stage.spawn_points = CampaignKit.spawns(Vector3(0, 0, 5.5))
	stage.terrain_boxes = m.boxes()
	stage.terrain_boxes.append([Vector3i(-9, 5, 0), Vector3i(-6, 6, 1), "rock"])
	VariantKit.hint(stage, Vector3(-6.5, 0, 1.5), "equip", "移動", "手袋で壁へ。横だけ押せば高さを保てる")
	VariantKit.hint(stage, Vector3(9.5, 7, -10.5), "throw", "C", "何を東の子に貸して、何を頂上まで残す？")


static func _gear(action: RuleAction.Kind, at: Vector3) -> StageDef.PlacementSpec:
	var item := StageDef.PlacementSpec.in_world(action, at)
	item.part = StageLoadout.equipment_part(action)
	item.item_name = StageLoadout.equipment_name(action)
	return item


## 1-6: 装備は必ず最初の段の向こう。禁止は台から安全な預け先へ移す。
static func quarry(stage: StageDef) -> void:
	stage.world_items[0].position = Vector3(-6.5, 2, -3.5)
	var still := CampaignKit.stone(stage, "spring", Vector3i(1, 0, -5))
	still.tokens.append(StageDef.TokenSpec.new(J, false, R))
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-2.5, 0, 3.5), Vector3(2.5, 0, 3.5))
		stage.set_loadout_for_all(VariantKit.moves())
		# 東口: 1mの踏み段から停止台へ歩ける。上段にあるJを西口の台へ返す。
		var m := IslandMap.blank(Vector2i(-11, -14), 23, 26)
		m.fill(-11, -11, 11, 11, 5)
		m.fill(-4, -14, 4, -12, 5)
		m.fill(-8, -8, 8, 8, 2)
		m.fill(-5, -5, 5, 5, 0)
		m.fill(-2, -8, 2, -7, 3)
		m.fill(0, 8, 1, 8, 3)
		m.fill(2, -5, 4, -4, 1)
		m.pit(0, -7)
		m.pit(1, 8)
		var goal := OpenIslands.goal_hollow(m, -3, -13, 3, -11)
		CampaignKit.lift(stage, m, Vector2i(-2, -5), "west_lift")
		stage.terrain_boxes = m.boxes()
		stage.clear_condition = ClearCondition.all_at_goal(goal)
		stage.block("stone_a").cell = Vector3i(-1, 0, -4)
		stage.block("stone_b").cell = Vector3i(1, 2, -6)
		_post(stage, "upper_jump", Vector3i(-1, 2, -6))
		stage.loadouts = [VariantKit.moves(), VariantKit.moves([J]), VariantKit.moves()]
		stage.checkpoints = [Vector3(-3.5, 0, -2.5), Vector3(4.5, 2, -6.5)]
		VariantKit.hint(stage, Vector3(-1.5, 0, -3.5), "recall", "F", "禁止をはねる石に預けよう")
	else:
		# 北の金縁を削ると足場が一段低くなる。切り出した石を秤に載せてもいい。
		stage.inlays.append(Vector3i(0, 1, -6))
		stage.block("stone_b").cell = Vector3i(2, 0, -4)
		VariantKit.hint(stage, Vector3(2.5, 0, -3.5), "recall", "F", "禁止を外して台を止めよう")
	# 掘った石を残して採石場の北端をつなぐ。上段の装備を取った人も下の人の足場を作れる。
	VariantKit.plate(stage, "quarry_scale", Vector3i(0, 0, -4))
	VariantKit.support(stage, ["quarry_scale"], "底の板に重さを残す")
	LayoutTerrain.cut(stage, -3, -10, 3, -9)
	CampaignKit.bridge(stage, "quarry_rim", Vector2i(-1, -10), Vector2i(3, 2), 5, ["quarry_scale"])
	VariantKit.hint(stage, Vector3(-0.5, 0, -2.5), "plate", "移動", "底の板が支えるのは上の橋。跳ぶ力と札をどこに移す？")
