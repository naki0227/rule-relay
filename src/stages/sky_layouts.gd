class_name SkyLayouts
extends RefCounted
## W3: 離れた島では、投げ渡し・合流後の受け渡し・再使用できる助けのいずれかを残す。

const J := RuleAction.Kind.JUMP
const T := RuleAction.Kind.THROW
const R := RuleAction.Kind.DASH
const F := RuleAction.Kind.FORWARD
const B := RuleAction.Kind.BACK
const S := TriggerMode.Kind.SIGNAL


## 3-1: 砂丘を登った子からジャンプを回収。第一走者が島に着いたら、着地用の石を押す。
static func beach(stage: StageDef) -> void:
	stage.creatures[0].tokens.append(StageDef.TokenSpec.new(J))
	stage.loadouts = [VariantKit.moves([T]), VariantKit.moves()]
	stage.terrain_boxes.append([Vector3i(-7, -1, -10), Vector3i(-7, -1, -8), "sand"])
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-3.5, 0, 4.5), Vector3(1.5, 0, 4.5))
		stage.loadouts = [VariantKit.moves([T]), VariantKit.moves([T]), VariantKit.moves()]
		LayoutTerrain.shelf(stage, -5, -6, -5, -5, 0, "sand")
		CampaignKit.stone(stage, "landing", Vector3i(-4, 0, -8))
		VariantKit.plate(stage, "runway", Vector3i(-3, 0, -8))
		VariantKit.latched_bridge(
			stage, "first_net", Vector2i(-4, -6), Vector2i(2, 5), 0, ["runway"]
		)
		VariantKit.plate(stage, "east_pad", Vector3i(4, 0, -9))
		VariantKit.latched_bridge(
			stage, "last_net", Vector2i(-1, -10), Vector2i(5, 2), 0, ["east_pad"]
		)
		VariantKit.hint(stage, Vector3(-4.5, 0, -8.5), "push", "D", "石を右へ。次の人の着地を広げよう")
	else:
		VariantKit.hint(stage, Vector3(-3.5, 0, 2.5), "recall", "F", "砂丘に登った子からジャンプを借りよう")


## 3-2: 谷底には既存の二マスレール。中央の鐘で対岸からもう一度呼べる。
static func cove(stage: StageDef) -> void:
	CampaignKit.stone(stage, "pier_rock", Vector3i(-4, 1, -1))
	stage.terrain_boxes.append([Vector3i(-7, -1, -4), Vector3i(-7, 0, -2), "rock"])
	if not VariantKit.coop(stage):
		VariantKit.hint(stage, Vector3(-3.5, 1, 2.5), "push", "A", "乗り場の石を横へ押そう")
		return
	VariantKit.banks(stage, Vector3(-4.5, 1, 4.5), Vector3(3.5, 1, -10.5), Vector3.LEFT)
	stage.terrain_boxes.append([Vector3i(-3, -1, -7), Vector3i(-2, 0, -6), "rock"])
	for key: String in ["north_shuttle", "twin_south", "twin_north"]:
		var pad := stage.block(key)
		pad.color = CampaignKit.SIGNAL_COLOR
		for token in pad.tokens:
			token.mode = S
	stage.bells = [
		StageDef.BellSpec.new("twin_call", Vector3(-1.5, 1, -4.5)),
		StageDef.BellSpec.new("pier_call", Vector3(-4.5, 1, -2.5)),
		StageDef.BellSpec.new("far_call", Vector3(1.5, 1, -10.5)),
		StageDef.BellSpec.new("shore_call", Vector3(-2.5, 1, 2.5))
	]
	VariantKit.plate(stage, "moor", Vector3i(-5, 1, -1))
	VariantKit.latched_bridge(stage, "boarding", Vector2i(-5, 0), Vector2i(1, 2), 1, ["moor"])
	VariantKit.hint(stage, Vector3(-4.5, 1, -2.5), "signal", "F", "石をずらしたら仲間の台を呼ぼう")


## 3-3: 東の発射台と西の木の実は別々の橋を開く。北へは中継台も使える。
static func floating(stage: StageDef) -> void:
	VariantKit.latched_bridge(
		stage, "west_return", Vector2i(-15, 1), Vector2i(9, 2), 0, ["east_bell"]
	)
	VariantKit.latched_bridge(
		stage, "east_return", Vector2i(7, 1), Vector2i(5, 2), 0, ["west_bell"]
	)
	stage.terrain_boxes.append([Vector3i(-4, -1, -8), Vector3i(-3, 1, -7), "rock"])
	CampaignKit.stone(stage, "north_riser", Vector3i(-3, 2, -7))
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(4.5, 0, 2.5), Vector3(-4.5, 0, 2.5))
		stage.loadouts = [VariantKit.moves([J, T]), VariantKit.moves([T]), VariantKit.moves()]
		stage.world_items[0].position = Vector3(4.5, 0, 4.5)
		stage.world_items[1].position = Vector3(2.5, 0, 4.5)
		stage.world_items[2].position = Vector3(-2.5, 0, 4.5)
		stage.terrain_boxes.append([Vector3i(-1, -1, 7), Vector3i(1, -1, 8), "rock"])
		VariantKit.plate(stage, "summit_call", Vector3i(-4, 2, -7))
		VariantKit.latched_bridge(
			stage, "summit_return", Vector2i(-4, -9), Vector2i(2, 1), 2, ["summit_call"]
		)
		VariantKit.hint(stage, Vector3(-4.5, 0, 1.5), "throw", "C", "西の子に投げるを渡して東の橋を架けよう")
	else:
		VariantKit.hint(stage, Vector3(4.5, 0, 0.5), "launcher", "左クリック", "東の鐘で西の橋が残る")


## 3-4: 風に渡すまでは箱が勝手に動かない。北の二段目がストッパー。
static func wind(stage: StageDef) -> void:
	LayoutTerrain.shelf(stage, 4, -12, 4, -12, 0)
	CampaignKit.stone(stage, "wind_box", Vector3i(4, 0, -7))
	VariantKit.plate(stage, "wind_stop", Vector3i(4, 0, -12))
	VariantKit.support(stage, ["wind_stop"], "風下の段に重さを残す")
	stage.nature.add_pulsing_wind(
		Vector3i(4, 0, -12), Vector3i(4, 1, -8), Vector3i.FORWARD, 4.0, 2.0
	)
	LayoutTerrain.shelf(stage, 4, -13, 4, -13, 1)
	if VariantKit.coop(stage):
		LayoutTerrain.shelf(stage, -4, 0, -1, 4, 1, "sand")
		VariantKit.banks(stage, Vector3(-1.5, 1, 2.5), Vector3(4.5, 0, 3.5))
		stage.loadouts = [VariantKit.moves([J]), VariantKit.moves([T]), VariantKit.moves([J])]
		CampaignKit.stone(stage, "catch", Vector3i(-3, 0, -7))
		VariantKit.plate(stage, "catch_slot", Vector3i(-4, 0, -7))
		VariantKit.latched_bridge(
			stage, "downwind", Vector2i(3, -5), Vector2i(2, 5), 0, ["catch_slot"]
		)
		VariantKit.hint(stage, Vector3(4.5, 0, 1.5), "throw", "C", "箱を北へ投げ押して風に乗せよう")
	else:
		LayoutTerrain.shelf(stage, -5, -4, -4, -3, 0, "sand")
		VariantKit.hint(stage, Vector3(4.5, 0, -6.5), "push", "W", "風に箱を送って動物の一段目に")


## 3-5: 木の実の一撃と反復射撃の両方を残す。対岸のレバーが帰り道も支える。
static func gap(stage: StageDef) -> void:
	VariantKit.require_result(stage, ClearCondition.activate("relay_bridge").titled("谷に帰り道を残す"))
	stage.loadouts = [VariantKit.moves([J, T]), VariantKit.moves([J]), VariantKit.moves()]
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(10.5, 3, -13.5), Vector3(0.5, 0, 3.5))
		stage.loadouts = [VariantKit.moves([T]), VariantKit.moves([J, T]), VariantKit.moves()]
		VariantKit.latched_bridge(
			stage, "shooter_return", Vector2i(7, -13), Vector2i(2, 2), 3, ["bridge_lever"]
		)
		LayoutTerrain.shelf(stage, 5, -13, 6, -12, 3)
		CampaignKit.stone(stage, "handover", Vector3i(5, 0, -11))
		VariantKit.hint(stage, Vector3(-2.5, 0, -11.5), "lever", "F", "橋を残し発射台の仲間を迎えよう")
	else:
		LayoutTerrain.shelf(stage, 1, -7, 2, -5, 0)
		stage.checkpoints.append(Vector3(1.5, 0, -5.5))
		VariantKit.hint(stage, Vector3(-0.5, 0, 1.5), "throw", "C", "遠くの羊か発射台に投げるを貸そう")
		VariantKit.hint(stage, Vector3(-2.5, 0, -11.5), "lever", "F", "鐘が止んでも、レバーで道を残せるよ")


## 3-6: ダッシュと信号台の二通り。港の往復台は中央の雲からも呼べる。
static func corridor(stage: StageDef) -> void:
	VariantKit.require_result(
		stage, ClearCondition.one_bell(["sky_bell", "far_bell"], "橋を動かす鐘を一つ鳴らす")
	)
	LayoutTerrain.shelf(stage, 3, -21, 4, -19, 1)
	stage.checkpoints.append(Vector3(3.5, 1, -19.5))
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-3.5, 1, 6.5), Vector3(2.5, 1, 5.5))
		stage.loadouts = [VariantKit.moves([T]), VariantKit.moves([T]), VariantKit.moves()]
		stage.world_items[1].position = Vector3(0.5, 1, -4.5)
		stage.block("launcher").cell = Vector3i(5, 1, -14)
		stage.bells.append(StageDef.BellSpec.new("harbor_return", Vector3(-2.5, 1, -1.5)))
		LayoutTerrain.shelf(stage, -5, -9, -4, -6, 1)
		VariantKit.hint(stage, Vector3(4.5, 1, -13.5), "push", "S", "二つ手前に寄せて鐘と一直線に")
	else:
		VariantKit.hint(stage, Vector3(-4.5, 1, -3.5), "equip", "F", "グローブを雲の子に貸そう")
