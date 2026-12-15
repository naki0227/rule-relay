class_name GreenhouseLayouts
extends RefCounted
## O3 ひみつの温室。氷盤・柱・滑走順を保ち、操作岸と動物の道を別に用意。
## 対岸からの投げ返しに頼らない。浮くを外す位置は流れの外の固定岸。

const W := RuleAction.Kind.FORWARD
const A := RuleAction.Kind.LEFT
const D := RuleAction.Kind.RIGHT
const J := RuleAction.Kind.JUMP
const F := RuleAction.Kind.FLOAT
const V := RuleAction.Kind.SWIM


## O3-1: 七手の苗箱。北東へは板で横断路を出し、対岸から最後の停止を調整できる。
static func seeds(stage: StageDef) -> void:
	VariantKit.support(stage, ["pond_plate"], "氷上の板を支える")
	CampaignKit.stone(stage, "seed_post", Vector3i(9, 1, -9))
	if VariantKit.coop(stage):
		LayoutTerrain.shelf(stage, 20, -10, 23, -6, 1)
		VariantKit.banks(stage, Vector3(6.5, 1, 3.5), Vector3(21.5, 1, -8.5))
		CampaignKit.stone(stage, "stopper", Vector3i(8, 1, 0))
		VariantKit.plate(stage, "rim", Vector3i(9, 1, 0))
		VariantKit.latched_bridge(stage, "boardwalk", Vector2i(15, -9), Vector2i(5, 2), 1, ["rim"])
		LayoutTerrain.cut(stage, -8, -9, -4, -5)
		VariantKit.latched_bridge(
			stage, "west_path", Vector2i(-7, -9), Vector2i(2, 5), 1, ["pond_plate"]
		)
		VariantKit.hint(stage, Vector3(7.5, 1, 1.5), "push", "D", "石を東へ。苗箱の札は北東の石に預けよう")
	else:
		LayoutTerrain.shelf(stage, 8, -12, 10, -12, 1)
		VariantKit.hint(stage, Vector3(8.5, 1, -8.5), "ban", "F", "西への禁止を外し、柱で止まる位置を読もう")


## O3-2: 一つの浮くを南の植木箱から北の水路へ。固定岸を使う人は筏に同乗しなくてよい。
static func canal(stage: StageDef) -> void:
	VariantKit.plate(stage, "canal_stop", Vector3i(4, -1, -13))
	VariantKit.support(stage, ["canal_stop"], "北の水路に足場を残す")
	if VariantKit.coop(stage):
		LayoutTerrain.shelf(stage, 10, -12, 13, 2, 0)
		LayoutTerrain.shelf(stage, 9, 0, 9, 1, 0)
		VariantKit.banks(stage, Vector3(-5.5, 0, 2.5), Vector3(11.5, 0, -1.5))
		stage.world_items.clear()
		stage.block("planter").tokens.append(StageDef.TokenSpec.new(F))
		CampaignKit.stone(stage, "mooring", Vector3i(11, 0, -4))
		VariantKit.plate(stage, "mooring_plate", Vector3i(10, 0, -4))
		VariantKit.latched_bridge(
			stage, "planter_dock", Vector2i(7, -5), Vector2i(3, 1), 0, ["mooring_plate"]
		)
		VariantKit.latched_bridge(
			stage, "canal_link", Vector2i(9, -12), Vector2i(1, 4), 0, ["canal_stop"]
		)
		CampaignKit.stone(stage, "north_post", Vector3i(-6, 0, -11))
		VariantKit.hint(stage, Vector3(11.5, 0, -2.5), "push", "A", "石を西へ。筏から全員降りたら浮くを北の箱に使おう")
	else:
		LayoutTerrain.shelf(stage, -11, -10, -11, -7, 0)
		VariantKit.hint(stage, Vector3(-5.5, 0, 1.5), "push", "W", "植木箱に浮くを貸し、乗ってから一歩ずつ漕ごう")


## O3-3: もぐらから回収した一つのジャンプを渡し、子どもが切替板を先に踏む。
static func nursery(stage: StageDef) -> void:
	VariantKit.support(stage, ["knoll_plate"], "小山の板を支える")
	CampaignKit.stone(stage, "kit_post", Vector3i(2, 0, -17))
	if VariantKit.coop(stage):
		LayoutTerrain.shelf(stage, 14, -18, 16, -14, 0)
		VariantKit.banks(stage, Vector3(1.5, 0, 5.5), Vector3(14.5, 0, -16.5))
		stage.loadouts = [[W, A, D, J], [W, A, D]]
		VariantKit.latched_bridge(
			stage, "kit_path", Vector2i(9, -17), Vector2i(5, 2), 0, ["knoll_plate"]
		)
		LayoutTerrain.shelf(stage, -4, -22, -2, -20, 0)
		VariantKit.latched_bridge(
			stage, "wait_here", Vector2i(-4, -23), Vector2i(3, 1), 0, ["path_plate"]
		)
		VariantKit.hint(stage, Vector3(-2.5, 0, -20.5), "plate", "移動", "先に子どもを通そう。板を踏み直さず横で待てる")
	else:
		LayoutTerrain.shelf(stage, -3, -20, -2, -20, 0, "sand")
		VariantKit.hint(stage, Vector3(3.5, 0, 6.5), "recall", "F", "もぐらから回収し、次の子の札を石に預けよう")


## O3-4: 足ひれは南に全員分。水中から操作しないでよいよう北に停止石を置く。
static func frost(stage: StageDef) -> void:
	VariantKit.support(stage, ["frost_plate"], "氷上の重りを支える")
	if VariantKit.coop(stage):
		_swimmers(stage)
		CampaignKit.stone(stage, "frost_stop", Vector3i(-6, 1, -7))
		VariantKit.plate(stage, "frost_dock", Vector3i(-5, 1, -7))
		VariantKit.latched_bridge(
			stage, "frost_landing", Vector2i(4, -6), Vector2i(3, 2), 1, ["frost_dock"]
		)
		LayoutTerrain.shelf(stage, 5, -28, 6, -28, 1)
		CampaignKit.stone(stage, "dry_step", Vector3i(5, 1, -27))
		VariantKit.hint(stage, Vector3(5.5, 1, -26.5), "push", "W", "最後は乾いた石を北へ寄せて段にしよう")
	else:
		LayoutTerrain.shelf(stage, -9, -13, -9, -9, 1)
		VariantKit.hint(stage, Vector3(-4.5, 1, -9.5), "ban", "F", "南への禁止を外す。重いを渡すのは川を泳いだ後")


## O3-5: 鉄箱の板から氷の操作棚、下流の壁から筏の橋、最後はみんなで回収して庭へ。
static func greenhouse(stage: StageDef) -> void:
	VariantKit.support(stage, ["anvil_plate"], "温室の入口を支える")
	VariantKit.plate(stage, "downstream_berth", Vector3i(6, 0, -9))
	VariantKit.support(stage, ["downstream_berth"], "下流に足場を残す")
	if VariantKit.coop(stage):
		_swimmers(stage)
		LayoutTerrain.cut(stage, -8, -15, -2, -14)
		VariantKit.latched_bridge(
			stage, "ice_path", Vector2i(-7, -15), Vector2i(3, 2), 1, ["anvil_plate"]
		)
		LayoutTerrain.shelf(stage, 6, -8, 6, -8, 0)
		CampaignKit.stone(stage, "downstream", Vector3i(5, 1, -8))
		VariantKit.plate(stage, "downstream_plate", Vector3i(6, 0, -8))
		VariantKit.latched_bridge(
			stage, "rim_dock", Vector2i(-3, -15), Vector2i(2, 2), 1, ["downstream_plate"]
		)
		CampaignKit.stone(stage, "light_post", Vector3i(-2, 1, -18))
		VariantKit.hint(stage, Vector3(4.5, 1, -8.5), "push", "D", "先に下流の石を右へ。灯りの筏を巣の手前で止めよう")
	else:
		LayoutTerrain.shelf(stage, -9, -21, -9, -16, 1)
		VariantKit.hint(stage, Vector3(-5.5, 1, -10.5), "plate", "W", "鉄箱は重い板へ。灯りの箱には浮くを残しておこう")


static func _swimmers(stage: StageDef) -> void:
	VariantKit.banks(stage, Vector3(-5.5, 1, 8.5), Vector3(5.5, 1, 8.5))
	VariantKit.copies(stage, V, Vector3(1.5, 1, 6.5), Vector3.RIGHT, false)
