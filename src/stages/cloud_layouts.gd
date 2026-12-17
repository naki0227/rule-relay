class_name CloudLayouts
extends RefCounted
## 寄り道 O2 さかさ雲。浮く・ダッシュは対岸へ返せないので、必要数を離陸前に配置する。
## 風向き・空中ダッシュの再使用・転送先が空いていることには特例を作らない。

const W := RuleAction.Kind.FORWARD
const D := RuleAction.Kind.RIGHT
const J := RuleAction.Kind.JUMP
const F := RuleAction.Kind.FLOAT
const DASH := RuleAction.Kind.DASH


## O2-1: 東側の跳べる台と西の風船。後続は対岸から出してもらった棚に着地できる。
static func vane(stage: StageDef) -> void:
	stage.inlays = [Vector3i(10, 1, 0)]
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-2.5, 0, 5.5), Vector3(6.5, 0, 3.5))
		LayoutTerrain.shelf(stage, 7, 2, 7, 5, -1)
		CampaignKit.stone(stage, "east_lift", Vector3i(7, -1, 3))
		VariantKit.copies(stage, F, Vector3(8.5, 2, 4.5), Vector3.RIGHT, false)
		stage.loadouts = [[W, J], [W, J, D], [W, J]]
		VariantKit.plate(stage, "far_call", Vector3i(10, 0, -37), 1, Vector2i(2, 1))
		VariantKit.latched_bridge(
			stage, "cloud_relay", Vector2i(8, -20), Vector2i(5, 4), 2, ["far_call"]
		)
		VariantKit.hint(stage, Vector3(10.5, 0, -37.5), "plate", "移動", "着いたら板へ。あとの人が一息つける雲を出そう")
	else:
		LayoutTerrain.shelf(stage, 12, 3, 13, 5, 2)
		VariantKit.hint(stage, Vector3(-4.5, 6, 1.5), "wind", "移動", "風船を東の追い風まで運ぼう")


## O2-2: 箱から横風橋へ重いを渡して往復。箱へ返した後は段を人で支えなくてよい。
static func raft(stage: StageDef) -> void:
	VariantKit.support(stage, ["cloud_plate"], "中継の橋を支える")
	stage.inlays = [Vector3i(2, 5, -20)]
	# 上の雲の段と別に、同じ板が下の乗り口を上げる。重さの判断は残し、速い押し直しは選択制。
	var approach := CampaignKit.bridge(
		stage, "cloud_approach", Vector2i(0, -52), Vector2i(5, 13), 2, ["cloud_plate"]
	)
	approach.cell.y = floori(Tuning.FALL_LIMIT_Y) - 1
	approach.size.y = 2 - approach.cell.y
	# Lower approach air, not a boost along the upper trajectory all the way to the goal.
	stage.nature.add_wind(Vector3i(0, 2, -44), Vector3i(4, 5, -23), Vector3i(0, 0, -1), 2.5)
	VariantKit.hint(stage, Vector3(2.5, 6, -19.0), "wind", "移動", "浮くを出して中央の追い風へ。下の中継橋はふつうに跳んで届く")
	VariantKit.hint(stage, Vector3(2.5, 6, -17.5), "lend", "左クリック", "上へ直接飛びたいなら、金縁で跳ぶ力を重ねられる")
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(0.5, 0, -3.5), Vector3(-5.5, 0, -1.5))
		VariantKit.copies(stage, F, stage.world_items[0].position, Vector3.RIGHT, false)
		LayoutTerrain.shelf(stage, -6, -4, -4, -3, 0, "sand")
		LayoutTerrain.shelf(stage, -1, -55, 0, -53, 3)
		LayoutTerrain.shelf(stage, 4, -55, 5, -53, 3)
		VariantKit.hint(stage, Vector3(-4.5, 0, -1.5), "bag", "かばん", "風船はしまって戻る。見晴らしで一人一つずつ")
	else:
		LayoutTerrain.shelf(stage, -21, 2, -18, 2, 0)
		VariantKit.hint(stage, Vector3(6.5, 0, -4.5), "plate", "左クリック", "箱に重いを戻したら、見晴らしの子も高い段へ")


## O2-3: 降りる人と下で受ける人。風を抜けた人が西の無風側から登り口を延ばす。
static func falling(stage: StageDef) -> void:
	stage.inlays = [Vector3i(-4, 5, -25)]
	if not VariantKit.coop(stage):
		stage.inlays.append(Vector3i(4, 1, -22))
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(2.5, 8, 2.5), Vector3(4.5, 2, -14.5))
		LayoutTerrain.shelf(stage, 4, -22, 4, -22, 1)
		CampaignKit.stone(stage, "cloud_lift", Vector3i(4, 1, -22))
		LayoutTerrain.shelf(stage, 2, -22, 2, -20, 3)
		LayoutTerrain.shelf(stage, 0, -22, 1, -20, 4)
		CampaignKit.stone(stage, "wind_stop", Vector3i(-4, 6, -24))
		VariantKit.plate(stage, "wind_stop_plate", Vector3i(-3, 6, -24))
		VariantKit.latched_bridge(
			stage, "return_ledge", Vector2i(-3, -22), Vector2i(3, 3), 5, ["wind_stop_plate"]
		)
		VariantKit.hint(stage, Vector3(-2.5, 6, -24.5), "push", "D", "石を右へ。低い雲から登れる段を作ろう")
	else:
		LayoutTerrain.shelf(stage, 6, -16, 6, -12, 2)
		VariantKit.hint(stage, Vector3(4.5, 2, -15.5), "bag", "かばん", "横風は重い。西へ行く前にもう一度浮くと交換")


## O2-4: 風壁は二枚。雲に降り、ダッシュが戻ってから離陸する。
static func upside(stage: StageDef) -> void:
	stage.inlays = [Vector3i(0, 1, -20)]
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-2.5, 9, 1.5), Vector3(2.5, 9, 1.5))
		VariantKit.copies(stage, DASH, stage.world_items[0].position, Vector3.RIGHT, false)
		LayoutTerrain.shelf(stage, -4, -20, -3, -16, 2)
		VariantKit.plate(stage, "mid_call", Vector3i(-2, 2, -18), 1, Vector2i(2, 1))
		VariantKit.latched_bridge(
			stage, "east_cloud", Vector2i(3, -20), Vector2i(4, 5), 2, ["mid_call"]
		)
		CampaignKit.stone(stage, "cloud_brake", Vector3i(2, 2, -18))
		VariantKit.plate(stage, "brake_plate", Vector3i(2, 2, -19))
		CampaignKit.bridge(stage, "run_up", Vector2i(-2, -22), Vector2i(5, 2), 2, ["brake_plate"])
		VariantKit.hint(stage, Vector3(1.5, 2, -17.5), "push", "W", "石に板を任せて二枚目へ。着地してダッシュを戻そう")
	else:
		LayoutTerrain.shelf(stage, -3, -19, -3, -17, 2)
		VariantKit.hint(stage, Vector3(0.5, 2, -18.5), "dash", "移動", "ここに降りてから、もう一度ダッシュしよう")


## O2-5: 装備は全員分を西で集める。塔を出た後に道具を投げ返さない。
static func vortex(stage: StageDef) -> void:
	VariantKit.support(stage, ["sky_plate"], "渦の足場を支える")
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(0.5, 0, -0.5), Vector3(-5.5, 0, 1.5))
		VariantKit.copies(stage, F, stage.world_items[0].position, Vector3.RIGHT, false)
		VariantKit.copies(stage, DASH, stage.world_items[1].position, Vector3.LEFT, false)
		LayoutTerrain.shelf(stage, -22, -2, -21, 4, 0)
		LayoutTerrain.shelf(stage, 8, -12, 9, -10, 9)
		VariantKit.latched_bridge(
			stage, "tower_ready", Vector2i(15, -14), Vector2i(3, 4), 9, ["sky_plate"]
		)
		VariantKit.hint(stage, Vector3(-5.5, 0, 1.5), "bag", "かばん", "全員分を西から運ぶ。箱に重いを戻してから塔へ")
	else:
		LayoutTerrain.shelf(stage, -6, 0, -4, 0, 0, "sand")
		VariantKit.hint(stage, Vector3(4.5, 0, 5.5), "warp", "移動", "板を確認。風壁の先の雲からもう一度ワープ")
