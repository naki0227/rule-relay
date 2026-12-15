class_name GardenLayouts
extends RefCounted
## W5: 外した禁止の預け先、通常重量と4人板、氷上の停止位置を読み分ける。
## 禁止を仲間へ直接渡せない標準ルールのまま、物を介した中継にする。

const J := RuleAction.Kind.JUMP
const T := RuleAction.Kind.THROW
const H := RuleAction.Kind.HEAVY


## 5-1: 札を外した後も預け先が残る。鐘は鳴りやんだ後も上の庭をつなぐ。
static func first(stage: StageDef) -> void:
	stage.inlays = [Vector3i(-5, -1, -4), Vector3i(8, -1, 4)]
	LayoutTerrain.cut(stage, -12, -14, 12, -11)
	VariantKit.latched_bridge(
		stage, "terrace_path", Vector2i(-1, -14), Vector2i(3, 4), 2, ["terrace_bell"]
	)
	CampaignKit.stone(stage, "sign_post", Vector3i(7, 0, 3))
	CampaignKit.stone(stage, "high_post", Vector3i(-3, 2, -7))
	VariantKit.plate(stage, "walk_plate", Vector3i(6, 0, 1))
	VariantKit.support(stage, ["walk_plate"], "手前の板に重さを残す")
	LayoutTerrain.cut(stage, -12, -3, 12, 0)
	CampaignKit.bridge(stage, "lower_path", Vector2i(3, -3), Vector2i(3, 4), 0, ["walk_plate"])
	if VariantKit.coop(stage):
		# Bは西の庭。札を外すと、1マスしかない台の手前にも乗り場が出る。
		LayoutTerrain.shelf(stage, -11, -3, -8, -1, 0, "grass")
		VariantKit.banks(stage, Vector3(4.5, 0, 5.5), Vector3(-9.5, 0, -2.5))
		stage.loadouts = [VariantKit.moves([T]), VariantKit.moves([J]), VariantKit.moves()]
		VariantKit.latched_bridge(
			stage, "landing", Vector2i(-7, -3), Vector2i(3, 2), 0, ["walk_plate"]
		)
		VariantKit.hint(stage, Vector3(-8.5, 0, -2.5), "recall", "F", "台の禁止を外し、向こうの仲間を上げよう")
	else:
		LayoutTerrain.shelf(stage, -7, -3, -5, -3, 0, "sand")
		VariantKit.hint(stage, Vector3(5.5, 0, 4.5), "recall", "F", "石の禁止を脇に預けたら、Wで一つだけ押そう")


## 5-2: 二枚は範囲、単発二回、足で仮押さえのどれでもよい。出口は三枚すべて。
static func range_signs(stage: StageDef) -> void:
	LayoutTerrain.cut(stage, -8, -10, -5, 10)
	var way := VariantKit.latched_bridge(
		stage, "animal_path", Vector2i(-8, -3), Vector2i(4, 2), 0, ["plate_west", "plate_east"]
	)
	way.require_all = true
	VariantKit.support(stage, ["plate_west"], "西の板を支える")
	VariantKit.support(stage, ["plate_east"], "東の板を支える")
	if VariantKit.coop(stage):
		LayoutTerrain.cut(stage, -12, 0, -9, 4)
		VariantKit.banks(stage, Vector3(0.5, 0, 2.5), Vector3(-10.5, 0, 6.5))
		stage.loadouts = [VariantKit.moves([J, T]), VariantKit.moves([J]), VariantKit.moves()]
		var garden := VariantKit.latched_bridge(
			stage, "mound_path", Vector2i(-11, 0), Vector2i(2, 5), 0, ["plate_west", "plate_east"]
		)
		garden.require_all = true
		VariantKit.latched_bridge(
			stage, "return", Vector2i(-8, -6), Vector2i(4, 2), 0, ["plate_mound"]
		)
		VariantKit.hint(stage, Vector3(-10.5, 0, 5.5), "plate", "移動", "二つそろったら、子ひつじを小山へ")
	else:
		LayoutTerrain.shelf(stage, -9, -3, -9, -2, 0, "sand")
		VariantKit.hint(stage, Vector3(0.5, 0, 1.5), "range", "右クリック", "二つの石を前へ。板を押したままにしよう")


## 5-3: 東の鐘とは別に、社への渡り橋を両岸どちらからでも支える。
static func garden(stage: StageDef) -> void:
	stage.inlays = [Vector3i(2, -1, 3), Vector3i(5, 1, -15), Vector3i(2, 1, -11)]
	if not VariantKit.coop(stage):
		stage.inlays.append(Vector3i(0, -1, -3))
	VariantKit.latched_bridge(stage, "east_path", Vector2i(15, 1), Vector2i(4, 2), 0, ["east_bell"])
	CampaignKit.stone(stage, "post", Vector3i(12, 0, 2))
	var jumper := CampaignKit.stone(stage, "bouncer", Vector3i(6, 0, -7))
	jumper.tokens.append(StageDef.TokenSpec.new(J, false, TriggerMode.Kind.REPEAT))
	# 東の鐘だけでは架からない。飛んで先に社へ行けても、帰り道を残す。
	LayoutTerrain.cut(stage, -14, -14, 14, -12)
	stage.checkpoints[1] = Vector3(0.5, 2, -10.5)
	VariantKit.plate(stage, "shrine_near", Vector3i(-3, 2, -10))
	VariantKit.plate(stage, "shrine_far", Vector3i(3, 4, -19))
	CampaignKit.stone(stage, "shrine_near_stone", Vector3i(-3, 2, -9))
	CampaignKit.stone(stage, "shrine_far_stone", Vector3i(4, 4, -19))
	var supports := PackedStringArray(["shrine_near", "shrine_far"])
	var bridge := CampaignKit.bridge(
		stage, "shrine_walkway", Vector2i(-1, -14), Vector2i(5, 3), 2, supports
	)
	# 収納時に底へ着地して詰まないよう、橋の天面を落下判定より下まで下げる。
	bridge.cell.y = floori(Tuning.FALL_LIMIT_Y) - 1
	bridge.size.y = 2 - bridge.cell.y
	VariantKit.support(stage, supports, "社への橋を支える")
	VariantKit.hint(stage, Vector3(-2.5, 2, -8.5), "shrine_near", "W", "石を板に残すと、社への橋が出る")
	VariantKit.hint(stage, Vector3(2.5, 2, -10.0), "shrine_jump", "Space", "金縁の上で跳ばせ、力が戻ったらもう一度")
	VariantKit.hint(stage, Vector3(4.5, 4, -17.5), "shrine_far", "A", "先に渡れたら、こちらの板でも同じ橋を支えられる")
	if VariantKit.coop(stage):
		LayoutTerrain.cut(stage, -14, -6, 14, -3)
		VariantKit.latched_bridge(
			stage, "shrine_path", Vector2i(5, -6), Vector2i(3, 4), 0, ["east_bell"]
		)
		VariantKit.banks(stage, Vector3(11.5, 0, 3.5), Vector3(-8.5, 0, -1.5))
		stage.loadouts = [VariantKit.moves([J, T]), VariantKit.moves([J]), VariantKit.moves()]
		stage.world_items[0].position = Vector3(-10.5, 0, -0.5)
		VariantKit.hint(stage, Vector3(6.5, 0, -1.5), "ban", "左クリック", "跳ねる台にジャンプ禁止を預けると足場になる")
	else:
		LayoutTerrain.shelf(stage, -12, -10, -10, -8, 3, "grass")
		VariantKit.hint(stage, Vector3(11.5, 0, 2.5), "recall", "F", "投げる禁止を脇の石へ。発射台で東を狙おう")


## 5-4: 氷、乾いた一マス、北の桟橋。最初の石は二つ目を止める壁にもなる。
static func ice(stage: StageDef) -> void:
	stage.inlays = [Vector3i(-7, -1, 7)]
	LayoutTerrain.shelf(stage, 4, 0, 4, 0, 0, "sand")
	CampaignKit.stone(stage, "second_slider", Vector3i(8, 0, 0))
	CampaignKit.stone(stage, "ice_post", Vector3i(-7, 0, 5))
	# 一段目から木の実の射線までを歩かせる。先に投げても実を失わない。
	LayoutTerrain.shelf(stage, -7, -10, -5, -9, 2, "grass")
	stage.creatures[0].position = Vector3(-5.5, 2, -9.5)
	stage.creatures[0].nest_throw_direction = Vector2i.UP
	stage.creatures[0].wish_text = "氷を渡って、上の棚から鐘を鳴らしたい"
	VariantKit.require_result(
		stage, ClearCondition.carry_object("ice_bunny", CampaignKit.perch_box(Vector2i(-6, -11), 3))
	)
	if VariantKit.coop(stage):
		LayoutTerrain.shelf(stage, 9, -2, 10, 1, 0, "grass")
		VariantKit.banks(stage, Vector3(-4.5, 0, 6.5), Vector3(9.5, 0, -0.5))
		stage.loadouts = [VariantKit.moves([J, T]), VariantKit.moves([J]), VariantKit.moves()]
		stage.world_items[0].position = Vector3(10.5, 0, -1.5)
		VariantKit.hint(stage, Vector3(9.5, 0, 0.5), "push", "A", "乾いたマスに石が来たら、横から当てて北へ")
	else:
		stage.checkpoints.append(Vector3(6.5, 3, -9.5))
		VariantKit.hint(stage, Vector3(-4.5, 0, 5.5), "push", "D", "札を外して右→前。乾いた所で止まるよ")


## 5-5: 島が軽くなると逆扉が開き、庭が重くなると最後の階段が開く。
static func relay(stage: StageDef) -> void:
	VariantKit.support(stage, ["mound_plate"], "小山に４人分の重さを残す")
	CampaignKit.stone(stage, "garden_post", Vector3i(-7, 0, 7))
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(-7.5, 0, 8.5), Vector3(18.5, 0, 5.5))
		stage.loadouts = [VariantKit.moves([J, T]), VariantKit.moves([T]), VariantKit.moves([J])]
		# 岸の縁から双方3.5m以内。禁止を仲間に直接渡す必要はない。
		LayoutTerrain.shelf(stage, 15, 4, 15, 4, 0)
		CampaignKit.stone(stage, "mid_post", Vector3i(15, 0, 4))
		VariantKit.latched_bridge(
			stage, "island_return", Vector2i(13, 5), Vector2i(5, 2), 0, ["mound_plate"]
		)
		VariantKit.hint(stage, Vector3(11.5, 0, 4.5), "ban", "左クリック", "禁止は中継石に預けると、向こうからも取れる")
	else:
		LayoutTerrain.shelf(stage, 12, 3, 13, 5, 0)
		VariantKit.hint(stage, Vector3(11.5, 0, 4.5), "throw", "C", "重い禁止を島へ。自分で島から回収してもいい")


## 5-6: 礎の3×3と要石の位置条件は変えない。行き過ぎても低い壁に当たる。
static func fort(stage: StageDef) -> void:
	LayoutTerrain.cut(stage, 6, -5, 12, -3)
	VariantKit.latched_bridge(stage, "course", Vector2i(9, -5), Vector2i(3, 3), 0, ["keep_bell"])
	if VariantKit.coop(stage):
		VariantKit.banks(stage, Vector3(6.5, 2, -15.5), Vector3(10.5, 0, 1.5))
		stage.loadouts = [VariantKit.moves([T]), VariantKit.moves([J, T]), VariantKit.moves([J])]
		LayoutTerrain.shelf(stage, 8, -6, 8, -6, 1)
		# 下郭から届く合図でも下段を復旧。最後は上の櫓に全員そろう。
		stage.bells.append(StageDef.BellSpec.new("court_bell", Vector3(12.5, 0, 0.5)))
		stage.mechanisms.doors[-1].sources.append("court_bell")
		CampaignKit.stone(stage, "catch", Vector3i(11, 0, 1))
		CampaignKit.stone(stage, "keep_step", Vector3i(5, 2, -10))
		VariantKit.hint(stage, Vector3(10.5, 0, 0.5), "bell", "F", "下の鐘で足場を支え、角の石で要石を受け止めよう")
	else:
		LayoutTerrain.shelf(stage, -12, -6, -10, -6, 1)
		LayoutTerrain.shelf(stage, -5, -11, -5, -10, 3)
		VariantKit.hint(stage, Vector3(8.5, 2, -14.5), "push", "D", "東の切れ目に合わせ、櫓の鐘で下を支えよう")
