extends RefCounted
## 重さの板（5-3）のソロ配置: 川の谷に渡った、中が空洞の大きな倒木。考え方と解き方は
## docs/stage-redesign/w4-4-w4-weight-plates.md。
##
## 芯: 倒木の折れ目を埋める岩の柱が、上がると上の道をつなぎ、同時に中の道をふさぐ。子羊が台に座った後では、
## 石は中を通れない。石を先に向こうへ送ってから座らせるか、石に上の道を行かせる。
##
## 段: 0 = 川べり、8 = 両岸と倒木の中、10 = 子羊の台、14 = 倒木の上と幹の広間、22 = 旗の張り出し。

const BANK := 8
const DAIS := 10
const TOP := 14
const CROWN := 22

const GUIDE := "倒木は、中と上の両方に道がある"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.THROW]))
	_banks()
	_fallen_log()
	_far_tree()
	_river(stage)
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-20.0, BANK, 11.5))
	stage.checkpoints = [Vector3(-16.5, BANK, 8.5), Vector3(11.5, BANK, 9.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(4, CROWN - 0.1, -2), Vector3(4, 3, 4)),
		{"lamb": AABB(Vector3(-14, DAIS - 0.5, 8), Vector3(2, 2, 2))}
	)
	stage.target_minutes = 12


# --- 地形 -------------------------------------------------------------------


func _banks() -> void:
	m.column(0, 0, 21, -1, -1, "grass")
	m.column(-19, 2, 13, -1, BANK - 1)
	m.column(-17, -9, 9, -1, BANK - 1)
	m.column(19, 0, 13, -1, BANK - 1)
	m.column(17, 10, 8, -1, BANK - 1)
	m.carve(-9, 0, -30, 9, MazeKit.SKY, 30)
	# 岸のがけの足もと。段々の岩で、まっすぐな壁に見せない
	for foot: Array in [[-10, 9, 3, 4], [-9, -8, 3, 5], [10, 8, 3, 5], [9, -9, 3, 3]]:
		m.column(foot[0], foot[1], foot[2], 0, foot[3])
	for tree: Array in [
		[-24, -8, 2, 20, 7], [-27, 8, 2, 17, 5], [-14, -14, 2, 15, 5], [18, 15, 2, 17, 6]
	]:
		m.column(tree[0], tree[1], tree[2], BANK, tree[3], "wood")
		m.canopy(tree[0], tree[3] + 2, tree[1], tree[4])
	# 子羊の台。二段上がった切り株
	m.fill(-15, BANK, 7, -11, BANK, 11, "wood")
	m.fill(-14, BANK, 8, -13, DAIS - 1, 9, "wood")


## 東西に渡る倒木。中は幅 5・高さ 4 の道、上は平らな道。まんなかで折れて、5 マス抜けている。
func _fallen_log() -> void:
	var half := [2, 3, 4, 4, 4, 4, 4, 3]
	for i in half.size():
		var y := 6 + i
		var side: int = half[i]
		m.fill(-16, y, -side, 12, y, side, "wood")
	m.carve(-13, BANK, -2, 14, BANK + 3, 2)
	m.carve(-2, 0, -4, 2, MazeKit.SKY, 4)
	m.fill(-2, 0, -2, 2, 1, 2)
	# 西の口は横の裂け目。西の端は根の段に埋まっていて、そこから上の道へ登る
	m.carve(-13, BANK, 3, -10, BANK + 3, 5)
	for i in TOP - BANK:
		m.fill(-28 + i * 2, BANK, -2, -17, BANK + i, 1, "wood")
	# 上の道の天窓。中の板の手前に落ちる
	m.carve(5, TOP - 2, 0, 7, TOP - 1, 0)


## 向こう岸の大木。下は倒木の中とつながる部屋、上は倒木の上から戸をくぐる広間。
func _far_tree() -> void:
	m.column(19, 0, 8, BANK, 28, "wood")
	m.shaft(19, 0, 5, BANK, BANK + 3)
	m.carve(11, BANK, -2, 15, BANK + 3, 2)
	m.carve(18, BANK, 4, 20, BANK + 3, 9)
	m.shaft(19, 0, 5, TOP, 26)
	m.carve(9, TOP, -1, 15, TOP + 3, 1)
	m.spiral(Vector2i(19, 0), Vector2(2.4, 5.8), 135, -40, Vector2i(TOP + 1, CROWN), "wood")
	m.carve(4, CROWN, -2, 15, CROWN + 3, 2)
	m.fill(3, CROWN - 2, -2, 14, CROWN - 1, 2, "wood")
	for leaf: Array in [[14, 30, -7, 7], [24, 31, -4, 7], [22, 29, 8, 7]]:
		m.canopy(leaf[0], leaf[1], leaf[2], leaf[3])


func _river(stage: StageDef) -> void:
	m.pool(stage, -7, -22, -3, 22, 0)
	m.pool(stage, 3, -22, 6, 22, 0)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.stone(stage, "log_stone", Vector3i(-5, BANK, 0))
	CampaignKit.stone(stage, "bank_stone", Vector3i(-30, BANK, 0))
	CampaignKit.wish_creature(
		stage, "lamb", Vector3(-20.5, BANK, 7.5), Creature.MODEL_WISH, [RuleAction.Kind.JUMP]
	)
	VariantKit.plate(stage, "dais", Vector3i(-14, DAIS, 8), 1, Vector2i(2, 2))
	VariantKit.plate(stage, "log_plate", Vector3i(8, BANK, 0))
	MazeKit.riser(stage, "log_pillar", Vector3i(-2, BANK, -3), Vector3i(5, 6, 7), ["dais"])
	MazeKit.pillar(stage, "tree_gate", Vector3i(11, TOP, -1), Vector3i(2, 4, 3), ["log_plate"])
