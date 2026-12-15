class_name RidgeLayouts
extends RefCounted
## W6: 転送先の空き・風下の退避・泳ぐ人と筏の分業。合流を待つ橋だけは時間制限なし。

const J := RuleAction.Kind.JUMP
const T := RuleAction.Kind.THROW
const V := RuleAction.Kind.SWIM
const F := RuleAction.Kind.FLOAT


## 6-1: 北の秤は二列。広場、東の折り返し、どちらから転送した石でも岩の段と橋になる。
static func warp(stage: StageDef) -> void:
	stage.checkpoints[1] = Vector3(-0.5, 0, -10.5)
	VariantKit.plate(stage, "foothold", Vector3i(-5, 0, -11), 1, Vector2i(1, 2))
	# 東へ飛んだ人も行き止まりにならない。折り返しには広場と別の出口を使う。
	CampaignKit.stone(stage, "return_crate", Vector3i(18, 2, 0))
	stage.mechanisms.warps.append(
		MechanismSpecs.WarpSpec.new("return_warp", Vector3i(20, 2, 0), "return_exit")
	)
	stage.mechanisms.warps.append(MechanismSpecs.WarpSpec.new("return_exit", Vector3i(-6, 0, -11)))
	LayoutTerrain.cut(stage, 14, -6, 22, -5)
	CampaignKit.bridge(stage, "terrace_link", Vector2i(16, -6), Vector2i(5, 2), 2, ["foothold"])
	VariantKit.support(stage, ["foothold"], "北の岩の横で橋を支える")
	VariantKit.hint(stage, Vector3(19.5, 2, 1.5), "push", "D", "北の秤は２列。こちらから石を送り返してもいい")
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-5.5, 0, 6.5), Vector3(-5.5, 0, -11.5))
		# 受け手は風船を空中で使う。送り手は石一段＋片道ワープでも東へ行ける。
		for x in range(5):
			LayoutTerrain.shelf(stage, x, -11, x, -10, x + 1)
		LayoutTerrain.shelf(stage, 5, -11, 6, -10, 5)
		LayoutTerrain.shelf(stage, 12, -9, 13, -5, 2)
		VariantKit.latched_bridge(
			stage, "plaza_path", Vector2i(-8, -8), Vector2i(2, 6), 0, ["foothold"]
		)
		VariantKit.hint(stage, Vector3(-5.5, 0, -11.5), "push", "D", "出口の箱を岩の足元へ。仲間の着地点を空けよう")
	else:
		LayoutTerrain.shelf(stage, 6, -3, 7, -2, 5)
		VariantKit.hint(stage, Vector3(-6.5, 0, 5.5), "push", "D", "箱を先に送ろう。出口がふさがったら横から押そう")


## 6-2: 最初の箱を動かすまで出口は使えない。協力の門の内側だけに保持板。
static func mist(stage: StageDef) -> void:
	stage.clear_condition = ClearCondition.all_of(
		[
			stage.clear_condition,
			ClearCondition.one_bell(["mist_bell", "shelf_bell"], "どちらかの鐘で霧を晴らす")
		]
	)
	CampaignKit.stone(stage, "mist_box", Vector3i(3, 0, -1))
	VariantKit.hint(stage, Vector3(3.5, 0, 1.5), "push", "D", "転送先から箱をどけて鐘の人に知らせよう")
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-19.5, 0, 9.5), Vector3(4.5, 0, 1.5))
		VariantKit.plate(stage, "inside", Vector3i(2, 0, -5), 1, Vector2i(3, 1))
		stage.mechanisms.doors[0].sources.append("inside")
		LayoutTerrain.shelf(stage, 2, -6, 3, -6, 0)
		LayoutTerrain.shelf(stage, 5, -6, 6, -5, 1)
		CampaignKit.stone(stage, "inner_step", Vector3i(5, 1, -6))
		VariantKit.hint(stage, Vector3(3.5, 0, -5.5), "plate", "移動", "内側の板で門を支え、最後の仲間を待とう")
	else:
		LayoutTerrain.shelf(stage, -22, 3, -21, 5, 1, "sand")
		stage.checkpoints.append(Vector3(-18.5, 0, 7.5))


## 6-3: 石を転送してから鳴らせる局所鐘。尖塔の鐘は、峰の脇の帰路を保持。
static func peak(stage: StageDef) -> void:
	stage.bells.append(StageDef.BellSpec.new("stone_call", Vector3(21.5, 0, 1.5)))
	# 現行の三鐘だけをクリア対象に残す。
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(6.5, 0, 10.5), Vector3(20.5, 0, 2.5))
		LayoutTerrain.shelf(stage, 19, -6, 21, -5, 1)
		VariantKit.latched_bridge(
			stage, "echo_ramp", Vector2i(19, -11), Vector2i(3, 5), 2, ["echo_bell"]
		)
		LayoutTerrain.shelf(stage, 17, -11, 18, -10, 3)
		VariantKit.latched_bridge(
			stage, "spire_link", Vector2i(9, -11), Vector2i(8, 2), 4, ["spire_bell"]
		)
		VariantKit.hint(stage, Vector3(20.5, 0, 0.5), "signal", "F", "石を寄せたら近くの鐘。高台の風船を渡せるよ")
	else:
		LayoutTerrain.shelf(stage, -15, -16, -15, -14, 1)
		VariantKit.hint(stage, Vector3(5.5, 0, 10.5), "push", "D", "石を東へ送り、転送先の鐘で跳ねさせよう")


## 6-4: 川を下る筏は回収前に全員が降りられる。3・4人目は上流で泳ぐ班へ。
static func river(stage: StageDef) -> void:
	LayoutTerrain.cut(stage, 8, -7, 12, -6)
	CampaignKit.stone(stage, "dock_stop", Vector3i(9, 0, -4))
	# 水から上がる手段は自由。岸で支柱をどちらかの受けにかけ、階段を架けておく。
	var moorings: PackedStringArray = ["dock_plate", "inner_mooring"]
	VariantKit.plate(stage, "dock_plate", Vector3i(10, 0, -4))
	VariantKit.plate(stage, "inner_mooring", Vector3i(8, 0, -4))
	CampaignKit.bridge(stage, "gangway", Vector2i(8, -7), Vector2i(5, 2), 1, moorings)
	VariantKit.support(stage, moorings, "東岸の桟橋を支える")
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-8.5, 0, 7.5), Vector3(-3.5, 0, 4.5))
		VariantKit.latched_bridge(
			stage, "dock", Vector2i(12, -2), Vector2i(1, 2), 0, ["dock_plate"]
		)
		# 泳ぐ班の最後の人も流れの中で装備を渡さなくてよい。
		for n in range(3, 5):
			stage.helpers[n] = []
			for i in range(2, n):
				var fins := StageDef.PlacementSpec.in_world(V, Vector3(-8.5 + i, 0, 6.5))
				fins.item_name = "足ひれ"
				stage.helpers[n].append(fins)
		LayoutTerrain.shelf(stage, 7, -6, 7, -3, 0)
		CampaignKit.stone(stage, "landing_raft", Vector3i(7, 0, -5))
		VariantKit.hint(stage, Vector3(10.5, 0, -3.5), "push", "D", "石を寄せて船着場を作ろう。浮くを取るのは下船後")
	else:
		VariantKit.hint(stage, Vector3(-4.5, 0, 5.5), "push", "W", "筏を漕ぐか上流から泳いで、東の船着場へ")
		VariantKit.hint(stage, Vector3(9.5, 0, -3.5), "push", "移動", "岸の石はどちらの板でも桟橋を支えられる")


## 6-5: 風に備える重いと水を渡る道具は別の岸。足ひれは入水前に受け渡せる。
static func ridge(stage: StageDef) -> void:
	# 池の二つの係留所は同じ発進台のカウンターウェイト。筏を動かすか、風船を渡して
	# 岸の石を浮かべるかを選べる。先に泳いでも、対岸から移動を投げ戻せる距離。
	var moorings: PackedStringArray = ["pond_west", "pond_east"]
	VariantKit.plate(stage, "pond_west", Vector3i(-2, -1, 4), 1, Vector2i(2, 1))
	VariantKit.plate(stage, "pond_east", Vector3i(2, -1, 4), 1, Vector2i(2, 3))
	CampaignKit.stone(stage, "shore_ballast", Vector3i(2, 0, 8))
	LayoutTerrain.cut(stage, -5, -4, 5, -3)
	CampaignKit.bridge(stage, "takeoff", Vector2i(-3, -4), Vector2i(7, 2), 3, moorings)
	VariantKit.support(stage, moorings, "池の左右どちらかに浮き台をつなぐ")
	VariantKit.hint(stage, Vector3(0.5, 0, 1.5), "throw", "C", "池の板はどちらでも。浮かべた石もおもりになる")
	if VariantKit.coop(stage):
		LayoutTerrain.shelf(stage, 9, 8, 12, 12, 0)
		VariantKit.banks(stage, Vector3(-3.5, 0, 35.5), Vector3(10.5, 0, 10.5))
		stage.world_items[1].position = Vector3(10.5, 0, 9.5)
		stage.world_items[2].position = Vector3(11.5, 0, 8.5)
		CampaignKit.stone(stage, "wind_box", Vector3i(0, 0, 11))
		VariantKit.plate(stage, "wind_plate", Vector3i(1, 0, 11))
		VariantKit.latched_bridge(
			stage, "water_access", Vector2i(6, 9), Vector2i(3, 2), 0, ["wind_plate"]
		)
		for n in range(3, 5):
			var spare := StageDef.PlacementSpec.in_world(F, Vector3(9.5, 0, 8.5))
			spare.item_name = "風船"
			stage.helpers[n] = [spare]
		LayoutTerrain.shelf(stage, 6, 0, 7, 2, 0)
		LayoutTerrain.shelf(stage, -7, -14, -5, -12, 0)
		VariantKit.hint(stage, Vector3(1.5, 0, 11.5), "push", "D", "石を寄せて水辺を開く。重いはかばんへ")
	else:
		LayoutTerrain.shelf(stage, -3, 21, -2, 22, 0)
		VariantKit.hint(stage, Vector3(2.5, 0, 9.5), "bag", "かばん", "泳ぐ前に重いをしまおう。筏を使ってもいい")


## 6-6: 西の鐘→岬、東の鐘→森林、木の実→頂上の合流。四つの鐘は全て必要。
static func expedition(stage: StageDef) -> void:
	stage.inlays = [Vector3i(8, 4, -35)]
	VariantKit.latched_bridge(stage, "cape", Vector2i(13, -9), Vector2i(5, 2), 0, ["west_bell"])
	LayoutTerrain.cut(stage, -12, -18, 12, -16)
	VariantKit.latched_bridge(
		stage, "forest_path", Vector2i(4, -18), Vector2i(4, 3), 0, ["east_bell"]
	)
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-19.5, 1, -12.5), Vector3(10.5, 0, -7.5))
		stage.loadouts = [VariantKit.moves([J]), VariantKit.moves([J, T]), VariantKit.moves([J])]
		LayoutTerrain.cut(stage, -10, -34, 10, -32)
		VariantKit.latched_bridge(
			stage, "ridge_path", Vector2i(-4, -34), Vector2i(4, 3), 5, ["forest_bell"]
		)
		CampaignKit.stone(stage, "summit_step", Vector3i(-2, 7, -43))
		VariantKit.plate(stage, "summit_plate", Vector3i(-2, 5, -42))
		VariantKit.latched_bridge(
			stage, "summit_return", Vector2i(3, -42), Vector2i(3, 1), 6, ["summit_plate"]
		)
		VariantKit.hint(stage, Vector3(10.5, 5, -38.5), "recall", "F", "札を外して片方を上へ。上の石を南に落とせば迎えられる")
	else:
		LayoutTerrain.shelf(stage, -12, -30, -11, -30, 4)
		stage.checkpoints.append(Vector3(3.5, 5, -40.5))
		VariantKit.hint(stage, Vector3(7.5, 0, -13.5), "bell", "F", "西と東の鐘で森へ。木の実は森の鐘に使おう")
