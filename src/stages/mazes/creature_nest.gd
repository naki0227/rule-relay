extends RefCounted
## 高い巣（5-2）のソロ配置: 大木の根が抱える丘と、丘の真ん中に落ちこんだ泉。考え方と解き方は
## docs/stage-redesign/w4-3-creature-nest.md。
##
## 芯: 泉の柱は 1 本で三役。沈むと水面の飛び石、上がると木の根へ渡る橋、上に載せた物を泉の底の高さまで
## 下ろす昇降台。同じ柱を下げて、上げて、もう一度下げる。
##
## 段: 0 = 泉のほとりと根の下の洞くつ、6 = 丘の上、8 = 泉へ張り出した根、11 = 幹の中、17 = 巣、21 = 旗の枝。

const HILL := 6
const ROOT := 8
const DOOR := 11
const NEST := 17
const BRANCH := 21
const TREE := Vector2i(0, -19)

const GUIDE := "泉の柱が上がった時と沈んだ時を、岸から見比べる"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_hill()
	_spring(stage)
	_caves()
	_tree()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(7.0, 0, 31.5))
	stage.checkpoints = [Vector3(-4.5, HILL, 21.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-2, BRANCH - 0.1, 2), Vector3(4, 3, 4)),
		{"kit": AABB(Vector3(-6, NEST - 0.5, -24), Vector3(4, 2, 4))}
	)
	stage.target_minutes = 18


# --- 地形 -------------------------------------------------------------------


func _hill() -> void:
	m.column(-2, 4, 25, -1, -1, "grass")
	m.column(0, -19, 14, -1, -1, "grass")
	m.fill(1, -1, 26, 13, -1, 34, "grass")
	m.column(-2, 8, 19, 0, HILL - 1)
	m.carve(-26, 0, -14, 26, MazeKit.SKY, -2)
	# 丘の上の起伏と、小さな木
	m.column(-15, 14, 4, HILL, HILL + 2)
	m.column(12, 10, 4, HILL, HILL + 1)
	m.column(5, 21, 3, HILL, HILL + 1)
	for tree: Array in [[-16, 15, 2, 14, 5], [13, 11, 2, 16, 6], [-19, -8, 2, 10, 5]]:
		m.column(tree[0], tree[1], tree[2], 0, tree[3], "wood")
		m.canopy(tree[0], tree[3] + 2, tree[1], tree[4])


## 丘の真ん中の泉。西の岸から、壁に巻いた段で丘の上へ。東の岩屋の小島に子ども。
func _spring(stage: StageDef) -> void:
	m.shaft(0, 4, 8, 0, MazeKit.SKY)
	for x in range(-15, 13):
		for z in range(-8, 19):
			var at := Vector2(x, z - 4)
			var angle := wrapf(rad_to_deg(atan2(at.y, at.x)), 0.0, 360.0)
			if at.length() >= 8.0 and at.length() <= 11.6 and angle > 96.0 and angle < 200.0:
				m.carve(x, 0, z, x, MazeKit.SKY, z)
			elif x < -2 and z in range(4, 14) and at.length() <= 14.5 and at.length() > 11.0:
				m.fill(x, HILL, z, x, HILL, z, "wood")  # 段の終わりから根の先へ続く、もり上がった根
	m.spiral(Vector2i(0, 4), Vector2(8.2, 11.6), 163, -15, Vector2i(3, HILL))
	# 岸と小島を残して、まわりだけを水にする
	for part: Array in [[-7, -3, 8, 2], [-2, 3, 1, 7], [2, 7, 8, 7], [-7, 8, 8, 10]]:
		m.pool(stage, part[0], part[1], part[2], part[3], 0)
	m.fill(-8, -1, 3, -3, -1, 7)
	# 小島から見える高さまで岸を上げる（子どもは 8 マス先までの、一番高い所をめざす）
	m.fill(-8, 0, 3, -3, 0, 6)
	m.fill(-7, 1, 3, -4, 1, 7)
	m.fill(2, -1, 3, 8, -1, 6)
	m.carve(2, 0, 2, 8, 3, 7)
	m.fill(2, 4, 0, 8, HILL - 1, 8)
	m.fill(9, -1, -2, 11, HILL - 1, 9)
	# 丘の背に浮き出た大きな根。先が泉へ張り出している
	m.fill(-14, HILL, 4, -3, ROOT - 1, 6, "wood")
	m.fill(-6, HILL - 1, 4, -3, HILL - 1, 6, "wood")
	# 根のこぶ。中の低いうろに石（子どもが上に乗って止まらないように、天井を付ける）
	m.fill(-7, HILL, 7, -5, ROOT + 2, 9, "wood")
	m.carve(-6, ROOT, 7, -6, ROOT, 8)


## 南の入口から東の岸の窓へ。途中で西へ折れ、明かり穴の下を通って西の岸へ回る。
func _caves() -> void:
	m.carve(5, 0, 11, 8, 3, 28)
	m.carve(-14, 0, 17, 4, 3, 19)
	m.carve(-14, 0, 4, -12, 3, 19)
	m.carve(-12, 0, 4, -9, 3, 6)
	m.shaft(-3, 18, 1, 0, MazeKit.SKY)


## 大木。根の橋は幹へ向かって少しずつ高くなる。壁の段が 1 か所、2 段ぶん切れている。
func _tree() -> void:
	m.column(TREE.x, TREE.y, 9, 0, 26, "wood")
	for root: Array in [
		[-9, -13, 3, 4], [9, -14, 3, 5], [-10, -24, 3, 3], [9, -25, 3, 4], [0, -29, 2, 3]
	]:
		m.column(root[0], root[1], root[2], 0, root[3], "wood")
	m.shaft(TREE.x, TREE.y, 6, DOOR, 24)
	m.shaft(TREE.x, TREE.y, 3, 25, MazeKit.SKY)
	m.fill(-2, ROOT - 1, 0, 1, ROOT, 3, "wood")
	m.fill(-2, ROOT - 1, -5, 1, ROOT + 1, -1, "wood")
	m.fill(-2, ROOT, -11, 1, DOOR - 1, -6, "wood")
	m.carve(-2, DOOR, -14, 1, DOOR + 3, -9)
	m.spiral(TREE, Vector2(2.6, 6.8), 45, -36, Vector2i(DOOR + 1, DOOR + 2), "wood")
	m.spiral(TREE, Vector2(2.6, 6.8), -70, -36, Vector2i(DOOR + 4, BRANCH), "wood")
	m.fill(-2, BRANCH - 2, -13, 1, BRANCH - 1, 5, "wood")
	m.carve(-2, BRANCH, -14, 1, BRANCH + 3, 6)
	# 根の下の洞くつ。丘の外を東西に抜ける
	m.carve(-14, 0, -20, 14, 3, -18)
	for leaf: Array in [[-9, 28, -24, 8], [8, 29, -25, 8], [9, 27, -12, 6], [-9, 26, -11, 6]]:
		m.canopy(leaf[0], leaf[1], leaf[2], leaf[3])


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.stone(stage, "cave_stone", Vector3i(6, 0, 16))
	CampaignKit.stone(stage, "root_stone", Vector3i(-6, ROOT, 8))
	CampaignKit.wish_creature(
		stage, "kit", Vector3(6.5, 0, 5.5), Creature.MODEL_KIT, [RuleAction.Kind.JUMP]
	)
	VariantKit.plate(stage, "shore_plate", Vector3i(6, 0, 12))
	VariantKit.plate(stage, "islet_plate", Vector3i(4, 0, 5))
	MazeKit.pillar(stage, "spring_pillar", Vector3i(-2, 0, 4), Vector3i(4, 8, 3), ["shore_plate"])
	MazeKit.riser(stage, "tree_step", Vector3i(3, DOOR, -23), Vector3i(4, 3, 4), ["islet_plate"])
