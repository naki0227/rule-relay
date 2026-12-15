class_name WorkshopLayouts
extends RefCounted
## O1 からくり工房。向きとWだけで移動する課題を保ち、二人は送出と受入を分ける。
## 高さ9の関所を越える足場を脇に置かない。作業用の追加棚はすべて土手の端側に戻す。

const W := RuleAction.Kind.FORWARD
const A := RuleAction.Kind.LEFT
const D := RuleAction.Kind.RIGHT
const J := RuleAction.Kind.JUMP


## O1-1: Wを付けた箱だけが転送できる。小島の帰りの石は箱を板に乗せて空ける。
static func cog(stage: StageDef) -> void:
	VariantKit.support(stage, ["gate_plate"], "小島の門に重さを残す")
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(1.5, 0, 8.5), Vector3(14.5, 0, -0.5))
		stage.loadouts = [[W, J], [W, J, D], [W, J]]
		stage.world_items[0].position = Vector3(2.5, 0, 9.5)
		LayoutTerrain.shelf(stage, 5, -19, 6, -19, 0)
		CampaignKit.stone(stage, "last_step", Vector3i(5, 0, -18))
		VariantKit.hint(stage, Vector3(14.5, 0, -0.5), "push", "W", "板に乗せたら、空いた石から帰ろう")
	else:
		LayoutTerrain.shelf(stage, -3, -3, -2, -2, 0)
		stage.checkpoints.append(Vector3(-1.5, 0, -2.5))
		VariantKit.hint(stage, Vector3(2.5, 0, 8.5), "push", "D", "箱に先にWを渡してから東のワープへ")


## O1-2: Aの鐘がBの受け場を作る。戸口と奥の箱を順に二人板へ残す。
static func clock(stage: StageDef) -> void:
	VariantKit.support(stage, ["scale"], "奥の天秤につり合う重さを残す")
	if VariantKit.coop(stage):
		LayoutTerrain.shelf(stage, 14, -9, 17, -5, 0)
		VariantKit.banks(stage, Vector3(-3.5, 0, 10.5), Vector3(14.5, 0, -7.5))
		VariantKit.latched_bridge(
			stage, "clock_link", Vector2i(9, -8), Vector2i(5, 2), 0, ["clock_a"]
		)
		stage.loadouts = [[W, J], [W, J, A], [W, J]]
		VariantKit.hint(stage, Vector3(14.5, 0, -6.5), "bell", "F", "鐘で道が出たら奥の箱を先に送ろう")
	else:
		LayoutTerrain.shelf(stage, -3, -4, -2, -2, 0)
		VariantKit.hint(stage, Vector3(-0.5, 0, 4.5), "push", "W", "鐘の前に箱へ前進を。戸口でいったん止めよう")


## O1-3: 切り替え板で受入担当を迎え、最後の重りは人でなく箱に残す。
static func scale(stage: StageDef) -> void:
	VariantKit.support(stage, ["plate_2"], "北の重りを支える")
	if VariantKit.coop(stage):
		LayoutTerrain.shelf(stage, 13, 4, 16, 7, 0)
		VariantKit.banks(stage, Vector3(-4.5, 0, 9.5), Vector3(13.5, 0, 4.5))
		VariantKit.latched_bridge(
			stage, "scale_link", Vector2i(8, 4), Vector2i(5, 2), 0, ["plate_1"]
		)
		stage.loadouts = [[W, J], [W, J, A], [W, J]]
		stage.world_items[1].position = Vector3(4.5, 0, -7.5)
		VariantKit.hint(stage, Vector3(3.5, 0, -8.5), "throw", "左クリック", "射手が台を受け、もう一人は空き枠から重いを箱へ")
	else:
		LayoutTerrain.shelf(stage, -17, -13, -17, -10, 0)
		VariantKit.hint(stage, Vector3(3.5, 0, -10.5), "warp", "移動", "西の発射台を転送しよう。鐘と重い箱の両方が必要")


## O1-4: 反復するジャンプを止めることが一枚目の札の仕事。残りの札は別々に預かる。
static func signs(stage: StageDef) -> void:
	VariantKit.support(stage, ["plate_2"], "奥の板に重さを残す")
	CampaignKit.stone(stage, "sign_post", Vector3i(5, 0, -9))
	if VariantKit.coop(stage):
		LayoutTerrain.shelf(stage, 14, -10, 16, -7, 0)
		VariantKit.banks(stage, Vector3(1.5, 0, 6.5), Vector3(14.5, 0, -9.5))
		CampaignKit.bridge(
			stage, "hopper_link", Vector2i(9, -10), Vector2i(5, 2), 0, ["plate_1", "plate_2"]
		)
		CampaignKit.stone(stage, "south_post", Vector3i(-3, 0, 6))
		CampaignKit.stone(stage, "east_post", Vector3i(15, 0, -8))
		CampaignKit.stone(stage, "north_post", Vector3i(5, 0, -11))
		VariantKit.hint(stage, Vector3(14.5, 0, -9.5), "ban", "F", "跳ね箱が止まったら渡り、奥の箱から前進禁止を外そう")
	else:
		LayoutTerrain.shelf(stage, -3, -5, -2, -4, 0)
		VariantKit.hint(stage, Vector3(1.5, 0, 5.5), "ban", "左クリック", "戸が開いた瞬間に跳ね箱へ禁止を預けよう")


## O1-5: 西のレバー・東の板・中央の発射台を全部動かしたまま、動物のワープを空ける。
static func grand(stage: StageDef) -> void:
	VariantKit.support(stage, ["east_plate"], "東の門に重さを残す")
	CampaignKit.stone(stage, "silence_post", Vector3i(7, 0, -5))
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-5.5, 0, 3.5), Vector3(16.5, 0, 1.5))
		VariantKit.latched_bridge(
			stage, "handover", Vector2i(8, 1), Vector2i(5, 2), 0, ["west_lever"]
		)
		LayoutTerrain.shelf(stage, 13, -5, 15, -5, 0)
		OptionalWorlds.door(
			stage, "east_lock", Vector3i(14, 0, -3), Vector3i(1, 3, 1), ["west_lever"]
		)
		VariantKit.hint(stage, Vector3(6.5, 0, 1.5), "plate", "移動", "西のレバーで東に道。重いと投げるを交換しよう")
	else:
		LayoutTerrain.shelf(stage, -20, -6, -18, -5, 0)
		VariantKit.hint(stage, Vector3(-6.5, 0, 0.5), "push", "A", "西の戸口を箱で止め、レバーと重いを確保しよう")
