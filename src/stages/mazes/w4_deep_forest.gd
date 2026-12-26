extends RefCounted
## 森の奥（5-6）のソロ配置: 毒の沼に立つ 4 本の枯れ木。枝の道と、沼の下をくぐる洞くつでつながる。
## 考え方と解き方は docs/stage-redesign/w4-6-w4-deep-forest.md。
##
## 芯: 鐘が鳴っている 8 秒だけ、沼から根がせり上がる。鳴らしてから動物を呼んだのでは遅い。先に力を渡して
## 枝の先で待たせておけば、根が出たとたんに自分で渡り、台に乗って上の橋を支える。
##
## 段: -7 = 沼の下の洞くつ、0 = 木の根もと、8 = 枝の道、11 = 沼のまんなかの切り株、14 = 上の橋、20 = 旗の枝。

const DEEP := -7
const LIMB := 8
const STUMP := 11
const HIGH := 14
const FLAG := 20
const START_TREE := Vector2i(-16, 16)
const NUT_TREE := Vector2i(-16, -14)
const FLAG_TREE := Vector2i(16, -14)
const BEAST_TREE := Vector2i(17, 16)

const GUIDE := "鐘が鳴っている間だけ、沼のどこが変わるか見る"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_swamp(stage)
	_start_tree()
	_nut_tree()
	_beast_tree()
	_underway()
	_stump()
	_flag_tree()
	_actors(stage)
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-15.0, 0, 28.5))
	stage.checkpoints = [Vector3(-10.5, LIMB, -5.5), Vector3(24.5, 0, 22.5)]
	stage.clear_condition = (
		CampaignKit
		. clear_with(
			AABB(Vector3(4, FLAG - 0.1, -16), Vector3(4, 3, 4)),
			{
				"forest_wish": AABB(Vector3(3, STUMP + 0.5, 1), Vector3(2, 2, 2)),
				"kit": AABB(Vector3(-8, LIMB + 1.5, -11), Vector3(2, 2, 2)),
			}
		)
	)
	stage.target_minutes = 22


# --- 地形 -------------------------------------------------------------------


func _swamp(stage: StageDef) -> void:
	m.column(0, 0, 25, DEEP - 2, -1)
	m.column(START_TREE.x, START_TREE.y, 8, DEEP - 2, -1)
	m.fill(-20, -1, 22, -11, -1, 31, "grass")
	m.column(BEAST_TREE.x, BEAST_TREE.y, 10, DEEP - 2, -1)
	for part: Array in [
		[-20, -20, 20, 6],
		[-20, 7, 20, 7],
		[-8, 8, 9, 10],
		[-8, 11, -5, 21],
		[5, 11, 9, 21],
	]:
		m.hazard(stage, Vector3i(part[0], -2, part[1]), Vector3i(part[2], -1, part[3]), &"poison")


## はじめの木。空洞が沼の下まで続き、壁の棚が上へも下へも巻いている。
func _start_tree() -> void:
	var at := START_TREE
	m.column(at.x, at.y, 7, 0, 17, "wood")
	m.column(at.x - 1, at.y + 1, 5, 18, 21, "wood")
	m.shaft(at.x, at.y, 5, DEEP, 19)
	m.shaft(at.x - 1, at.y + 1, 2, 20, MazeKit.SKY)
	m.spiral(at, Vector2(2.0, 5.8), 260, -25, Vector2i(DEEP + 1, LIMB), "wood")
	m.carve(-18, 0, 21, -14, 3, 24)
	m.carve(-18, LIMB, 7, -15, LIMB + 3, 12)
	m.fill(-18, LIMB - 2, -7, -15, LIMB - 1, 10, "wood")


## 木の実の子の木。外の樹皮に棚が巻き、南の枝先に子の岩こぶ。
func _nut_tree() -> void:
	var at := NUT_TREE
	m.column(at.x, at.y, 5, 0, 24, "wood")
	m.column(at.x, at.y, 7, 0, 2, "wood")
	m.spiral(at, Vector2(5.0, 8.8), 90, 36, Vector2i(LIMB, HIGH), "wood")
	m.fill(-14, LIMB - 2, -9, -7, LIMB - 1, -3, "wood")
	m.fill(-8, LIMB, -9, -7, LIMB, -8, "wood")
	m.fill(-8, LIMB - 1, -11, -7, LIMB + 1, -10, "wood")
	m.fill(-13, HIGH - 2, -22, -8, HIGH - 1, -18, "wood")
	m.carve(-13, HIGH, -22, -8, HIGH + 3, -18)
	# 鐘の枯れ株と、発射台の枯れ株
	m.column(-1, -10, 1, -2, LIMB, "wood")
	m.column(-2, -3, 1, -2, LIMB + 1, "wood")


## けものの木。根もとから外の棚が巻き、北の枝先が沼のまんなかを向く。
func _beast_tree() -> void:
	var at := BEAST_TREE
	m.column(at.x, at.y, 6, 0, 19, "wood")
	m.shaft(at.x, at.y, 4, DEEP, 3)
	m.spiral(at, Vector2(1.4, 4.8), 180, 30, Vector2i(DEEP + 1, 0), "wood")
	m.carve(at.x + 3, 0, at.y - 1, at.x + 9, 3, at.y + 1)
	m.spiral(at, Vector2(6.0, 9.6), 60, 28, Vector2i(1, LIMB), "wood")
	m.fill(15, LIMB - 1, 3, 18, LIMB, 8, "wood")
	m.carve(15, LIMB + 1, 3, 18, LIMB + 5, 8)
	m.fill(14, LIMB, 0, 18, LIMB + 1, 3, "wood")


## 沼の下の洞くつ。まんなかは空へ抜けた穴で、沼の中の小さな輪の島になっている。
func _underway() -> void:
	m.carve(-12, DEEP, 15, 12, DEEP + 3, 17)
	m.shaft(0, 16, 3, DEEP, MazeKit.SKY)
	# 沼のふちを歩いて回れないように、倒れた幹でふさぐ
	m.fill(-9, 0, 22, 9, 5, 25, "wood")
	m.fill(-9, 6, 23, 9, 6, 24, "wood")
	m.fill(3, 0, -25, 7, 6, -21, "wood")


func _stump() -> void:
	m.column(4, 2, 4, -2, STUMP - 1, "wood")
	m.fill(3, STUMP, 1, 4, STUMP, 2, "wood")


## 旗の木。上の橋から幹の中へ入り、巻いて登る。
func _flag_tree() -> void:
	var at := FLAG_TREE
	m.column(at.x, at.y, 7, 0, 25, "wood")
	m.shaft(at.x, at.y, 5, HIGH, 24)
	m.carve(9, HIGH, -20, 13, HIGH + 3, -18)
	m.fill(8, HIGH - 2, -20, 13, HIGH - 1, -18, "wood")
	m.spiral(at, Vector2(2.0, 5.8), 285, 51, Vector2i(HIGH + 1, FLAG), "wood")
	m.carve(4, FLAG, -16, 13, FLAG + 3, -13)
	m.fill(4, FLAG - 2, -16, 12, FLAG - 1, -13, "wood")
	# 折れてねじれた枯れ木の先
	for tip: Array in [
		[17, -15, 26, 5], [18, -16, 29, 3], [-17, -15, 25, 3], [18, 17, 20, 4], [19, 18, 23, 2]
	]:
		m.column(tip[0], tip[1], tip[3], tip[2], tip[2] + 2, "wood")
	for limb: Array in [[21, -11, 1], [19, -19, 1], [-20, -11, -1], [-19, -17, -1], [21, 13, 1]]:
		for i in 6:
			m.fill(
				limb[0] + i * limb[2] / 2,
				13 + i,
				limb[1],
				limb[0] + i * limb[2] / 2,
				14 + i,
				limb[1],
				"wood"
			)


# --- 仕掛け -------------------------------------------------------------------


func _actors(stage: StageDef) -> void:
	VariantKit.launcher(stage, "launcher", Vector3i(-3, LIMB + 2, -3), Vector3i.FORWARD)
	var kit := CampaignKit.wish_creature(
		stage, "kit", Vector3(-11.5, LIMB, -7.5), Creature.MODEL_KIT, [RuleAction.Kind.JUMP], "木の実"
	)
	kit.nest_throw_direction = Vector2i.RIGHT
	kit.wish_text = "枝のこぶに登ってから木の実を投げたい"
	CampaignKit.wish_creature(stage, "forest_wish", Vector3(24.5, 0, 18.5))


func _mechanisms(stage: StageDef) -> void:
	stage.mechanisms.timed_bells = [
		MechanismSpecs.TimedBellSpec.new("cage_bell", Vector3(-1.5, LIMB + 1, -9.5), 8.0)
	]
	VariantKit.plate(stage, "dais_plate", Vector3i(3, STUMP + 1, 1), 1, Vector2i(2, 2))
	MazeKit.riser(stage, "swamp_root", Vector3i(9, -2, 0), Vector3i(5, 12, 3), ["cage_bell"])
	MazeKit.riser(stage, "forest_bridge", Vector3i(-7, 0, -20), Vector3i(15, 14, 3), ["dais_plate"])
