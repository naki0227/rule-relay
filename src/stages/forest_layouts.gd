class_name ForestLayouts
extends RefCounted
## W4: ひとりなら回収して次へ。協力なら相手の足場を開き、到達した動物から借り直せる。

const J := RuleAction.Kind.JUMP
const T := RuleAction.Kind.THROW
const H := RuleAction.Kind.HEAVY


## 4-1: 届くのは投げるだけ。対岸の子が切り株に着くことは、発射台を選んでも必要。
static func nut(stage: StageDef) -> void:
	LayoutTerrain.cut(stage, -7, 0, -2, 1)
	VariantKit.latched_bridge(stage, "nut_link", Vector2i(-6, 0), Vector2i(3, 2), 0, ["nut_bell"])
	if VariantKit.coop(stage):
		LayoutTerrain.shelf(stage, 4, -9, 7, -6, 1)
		VariantKit.banks(stage, Vector3(-2.5, 0, -1.5), Vector3(5.5, 1, -7.5))
		stage.loadouts = [VariantKit.moves([J, T]), VariantKit.moves([T]), VariantKit.moves([J])]
		CampaignKit.stone(stage, "rescue", Vector3i(-2, 1, 3))
		VariantKit.plate(stage, "rescue_plate", Vector3i(-2, 1, 4))
		VariantKit.latched_bridge(
			stage, "aim_return", Vector2i(5, -5), Vector2i(2, 3), 0, ["rescue_plate"]
		)
		VariantKit.hint(stage, Vector3(-2.5, 1, 4.5), "push", "S", "石を板に寄せて射撃棚に道を戻そう")
	else:
		LayoutTerrain.shelf(stage, -5, -4, -3, -3, 0)
		VariantKit.hint(stage, Vector3(-2.5, 0, -1.5), "throw", "C", "切り株へ登るため、まず移動を投げよう")


## 4-2: グローブを取りにいく道と、石を寄せる道はどちらも残す。
static func ladder(stage: StageDef) -> void:
	stage.block("ladder_stone").cell = Vector3i(-3, 0, -3)
	LayoutTerrain.shelf(stage, -8, -4, -8, -2, 1)
	_ladder_crown(stage)
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-3.5, 0, 3.5), Vector3(6.5, 2, -3.5))
		stage.loadouts = [VariantKit.moves([J]), VariantKit.moves([T]), VariantKit.moves()]
		CampaignKit.stone(stage, "bench", Vector3i(4, 2, -4))
		# 追加席は登る手を持たず、東の1個を頂上から投げ戻すこともできない。
		for n in range(3, 5):
			stage.helpers[n] = []
			for i in range(2, n):
				var glove := StageDef.PlacementSpec.in_world(
					RuleAction.Kind.CLIMB, stage.spawn_points[i] + Vector3.RIGHT
				)
				glove.part = RuleVessel.Part.HANDS
				glove.item_name = StageLoadout.equipment_name(glove.action)
				stage.helpers[n].append(glove)
		LayoutTerrain.shelf(stage, 2, -5, 2, -3, 1)
		# 草原の板の上でなく、橋を渡った先の平場。4人の復帰点が重ならない。
		stage.checkpoints.append(Vector3(-6.0, 5, -13.0))
		VariantKit.hint(stage, Vector3(5.5, 2, -4.5), "push", "A", "西へ落とせば仲間の登り口になる")
	else:
		CampaignKit.stone(stage, "summit_spare", Vector3i(-4, 3, -6))
		VariantKit.hint(stage, Vector3(-4.5, 0, -1.5), "recall", "F", "段を作るか、手袋を貸して先回りしよう")


## 東の岩庇をくぐり左へ渡るか、うさぎが西の棚を出したら回り込む。
## グローブを使うのが自分か相手かで、登り口も、まだ手に残る力も違う。
static func _ladder_crown(stage: StageDef) -> void:
	var meadow := stage.clear_condition.carry_area("bunny")
	LayoutTerrain.shelf(stage, 4, -6, 8, -3, 2)
	LayoutTerrain.cut(stage, 0, -6, 3, -3)
	LayoutTerrain.cut(stage, 0, -8, 8, -7)
	var top := IslandMap.blank(Vector2i(-9, -16), 19, 11)
	top.fill(0, -15, 8, -7, 9)
	top.fill(-7, -9, -5, -9, 4)
	top.fill(-7, -14, -5, -13, 5)
	top.fill(-4, -14, -3, -12, 6)
	top.fill(-2, -14, -1, -12, 7)
	CampaignKit.lift(stage, top, Vector2i(-1, -13), "crown_lift")
	var goal := OpenIslands.goal_hollow(top, 4, -14, 7, -12)
	stage.clear_condition = CampaignKit.clear_with(goal, {"bunny": meadow})
	stage.terrain_boxes.append_array(top.boxes())
	stage.terrain_boxes.append([Vector3i(4, 7, -6), Vector3i(8, 8, -5), "rock"])
	VariantKit.plate(stage, "meadow", Vector3i(-8, 3, -8), 1, Vector2i(5, 4))
	VariantKit.latched_bridge(stage, "crown_walk", Vector2i(-7, -12), Vector2i(3, 3), 4, ["meadow"])
	VariantKit.hint(stage, Vector3(6.5, 2, -3.5), "equip", "移動", "ひさしの下から左へ。手袋を貸すなら西の草原へ")


## 4-3: 二段の溝にはどちらも受け床がある。中央を動物に空けて、両脇から押す。
static func nest(stage: StageDef) -> void:
	LayoutTerrain.shelf(stage, -10, -10, -9, -10, 2)
	CampaignKit.stone(stage, "second_stone", Vector3i(-7, 4, -11))
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(8.5, 0, 5.5), Vector3(-7.5, 0, 4.5))
		stage.loadouts = [VariantKit.moves([T]), VariantKit.moves([J, T]), VariantKit.moves()]
		stage.block("step_stone").cell = Vector3i(-7, 2, -6)
		LayoutTerrain.shelf(stage, -11, -11, -11, -6, 4)
		LayoutTerrain.shelf(stage, -4, -10, -4, -7, 3)
		stage.checkpoints.append(Vector3(-5.5, 2, -8.5))
		VariantKit.hint(stage, Vector3(-6.5, 2, -6.5), "push", "S", "上から南へ。溝に足場を落とそう")
	else:
		stage.world_items[0].position = Vector3(6.5, 0, 1.5)
		LayoutTerrain.shelf(stage, -11, -10, -11, -9, 3)
		VariantKit.hint(stage, Vector3(-6.5, 2, -8.5), "recall", "F", "踊り場でジャンプを借り直せる")


## 4-4: 重いは常に一つ。ひつじの台から中継島まで、回収の届く短い橋にする。
static func weight(stage: StageDef) -> void:
	stage.set_loadout_for_all(VariantKit.moves([T]))
	stage.creatures[0].tokens.append(StageDef.TokenSpec.new(J))
	stage.mechanisms.doors.clear()
	VariantKit.support(stage, ["ground_plate", "far_plate"], "奥の橋に重さを残す")
	var first: PackedStringArray = ["dais_plate", "ground_plate"]
	LayoutTerrain.shelf(stage, 3, -5, 7, -2, 1)
	stage.mechanisms.plates[1].cell = Vector3i(5, 1, -4)
	stage.block("weight_stone").cell = Vector3i(4, 1, -4)
	stage.checkpoints.append(Vector3(3.5, 1, -3.5))
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(3.5, 1, 4.5), Vector3(5.5, 1, -3.5))
		LayoutTerrain.shelf(stage, 8, -4, 9, -2, 1)
		VariantKit.plate(stage, "relay_plate", Vector3i(7, 1, -2))
		first.append("relay_plate")
		stage.world_items[0].position = Vector3(4.5, 1, 3.5)
		VariantKit.hint(stage, Vector3(6.5, 1, -2.5), "plate", "移動", "板で重いを受け取り、空き枠から石へ")
	else:
		VariantKit.hint(stage, Vector3(5.5, 1, -1.5), "recall", "F", "中継島からひつじの重いを回収")
	CampaignKit.bridge(stage, "plate_bridge", Vector2i(4, -1), Vector2i(3, 1), 1, first)
	CampaignKit.bridge(
		stage, "long_bridge", Vector2i(4, -9), Vector2i(2, 4), 1, ["ground_plate", "far_plate"]
	)


## 4-5: 三匹が牧場に着き、板が押されないと最後の橋が出ない。
static func herd(stage: StageDef) -> void:
	stage.block("gate_stone").cell = Vector3i(7, 1, 6)
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(5.5, 1, 4.5), Vector3(-3.5, 1, 4.5))
		stage.loadouts = [VariantKit.moves([T]), VariantKit.moves([J, T]), VariantKit.moves()]
		LayoutTerrain.shelf(stage, -6, -1, -6, -1, 1)
		LayoutTerrain.shelf(stage, -5, 0, -5, 4, 3)
		VariantKit.plate(stage, "west_open", Vector3i(-4, 1, -2), 1, Vector2i(2, 1))
		var west := MechanismSpecs.DoorSpec.new("west_gate", Vector3i(-6, 1, -1), ["west_open"])
		west.mode = MechanismSpecs.DoorMode.LATCH
		west.size.y = 3
		stage.mechanisms.doors.append(west)
		stage.creatures[0].position = Vector3(-5.5, 1, 3.5)
		stage.creatures[1].position = Vector3(-3.5, 1, 2.5)
		VariantKit.hint(stage, Vector3(-3.5, 1, 1.5), "plate", "移動", "一匹目を奥へ。西の門も開く")
	else:
		LayoutTerrain.shelf(stage, 8, 3, 8, 3, 2)
		VariantKit.hint(stage, Vector3(6.5, 1, 5.5), "push", "W", "門を開けたら三匹を順に牧場へ")


## 4-6: 対岸で踏んだ板が射撃担当の退路に。動物の願いは石経由でも省略できない。
static func deep(stage: StageDef) -> void:
	VariantKit.require_result(stage, ClearCondition.activate("cage_bell"))
	VariantKit.support(stage, ["dais_plate", "stone_plate", "far_plate"], "森の橋を支える")
	var bridge := stage.mechanisms.doors[1]
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-3.5, 1, 4.5), Vector3(4.5, 1, 3.5))
		stage.loadouts = [VariantKit.moves([T]), VariantKit.moves([J, T]), VariantKit.moves()]
		LayoutTerrain.shelf(stage, -4, -2, -2, -1, 1)
		stage.mechanisms.plates[2].cell = Vector3i(19, 1, 6)
		VariantKit.plate(stage, "forest_hold", Vector3i(20, 1, 5))
		bridge.sources.append("forest_hold")
		stage.checkpoints.append(Vector3(-2.5, 1, -0.5))
		VariantKit.hint(stage, Vector3(19.5, 1, 6.5), "plate", "移動", "岸の板で最後の人を待とう")
	else:
		LayoutTerrain.shelf(stage, 9, 2, 10, 3, 1)
		stage.block("weight_stone").cell = Vector3i(0, 1, 6)
		VariantKit.hint(stage, Vector3(-3.5, 1, 2.5), "throw", "C", "檻の鐘は8秒。発射台を合わせておこう")
