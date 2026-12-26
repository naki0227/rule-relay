extends RefCounted
## 三つの鐘の島（2-3）のソロ配置: 三本の鐘つき塔と、真ん中の岩（docs/stage-redesign/w2-3-three-bells.md）。
##
## 段: 0 = 谷底、2 = 囲い庭、8 = 塔の中腹と真ん中の岩、10 = 東の棚、16 = 塔の頂と旗。
## 石は 1 つで役が 3 つ。乗って西の段々を上がる足場・真ん中への橋の重し・旗への橋の重し。
## 橋を支えている石は動かせない。別の上がり口を開ければ、石が空く。

const J := RuleAction.Kind.JUMP
const YARD := 2
const MID := 8
const TOP := 16

const GUIDE := "その石は、いまもそこに要るだろうか"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([J]))
	m.grass_from = MID
	_ground()
	_middle()
	_west_tower()
	_north_tower()
	_east_tower()
	_yard()
	# 塔の頭を欠けさせる（部屋の天井より下は削らない）
	m.crumble(-25, -12, -20, -4, 3, 13, 2)
	m.crumble(-7, -40, 1, -36, 3, 13, 2)
	m.crumble(24, -20, 26, -2, 3, 12, 2)
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, 0, 20.5))
	stage.checkpoints = [
		Vector3(-17.5, MID, 0.5),
		Vector3(4.5, MID, -9.5),
		Vector3(-4.5, TOP, -27.5),
		Vector3(-12.5, YARD, -16.5),
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-2, TOP - 0.1, -12), Vector3(5, 3, 5)), {}, VariantKit.all_bells(stage)
	)
	stage.target_minutes = 18


# --- 地形 -------------------------------------------------------------------


func _ground() -> void:
	for x in range(-28, 29):
		for z in range(-42, 26):
			var far := pow(x / 27.5, 2) + pow((z + 8) / 33.0, 2)
			if far < 1.05:
				m.fill(x, -2, z, x, -1, z, "rock")
	# 谷底のふちに残った岩（塔の近くには置かない。石を載せて跳ぶ足場になる）
	m.fill(12, 0, 14, 16, 2, 17, "rock")
	m.fill(-12, 0, 17, -9, 1, 19, "rock")
	m.fill(20, 0, 3, 24, 5, 8, "rock")
	m.fill(9, 0, 3, 11, 1, 6, "rock")
	# 登れない石柱。谷のふちを囲み、塔のあいだの見通しを切る
	for at: Array in [[17, -29, 3, 12], [21, 13, 2, 9], [-15, 16, 2, 8], [-22, -29, 2, 10]]:
		m.column(at[0], at[1], at[2], 0, at[3] - 1)
		m.column(at[0], at[1], at[2] - 1, at[3], at[3] + 1)


## 真ん中の岩（8）と、その上の旗の柱（16）。南へのびた尾の中に、谷底からの階段。
func _middle() -> void:
	m.column(0, -10, 5, 0, MID - 1)
	m.column(0, -10, 2, MID, TOP - 1)
	m.column(0, -10, 3, TOP - 2, TOP - 1)
	m.fill(-3, TOP - 2, -14, -1, TOP - 1, -13, "rock")
	m.fill(-3, 0, -5, 3, MID + 3, 12, "rock")
	m.fill(-2, MID + 4, -2, 2, MID + 5, 6, "rock")
	m.fill(-4, 0, 3, 4, MID, 9, "rock")
	m.carve(-1, 0, 11, 1, 4, 12)
	m.stairs(Vector2i(-1, 10), Vector2i(0, -1), 3, 0, MID)
	m.carve(-1, MID, -6, 1, MID + 3, -4)
	m.carve(2, 9, -1, 3, 10, 0)  # 階段の明かり取り


## 西: 2 段ずつの崖（石に乗って上がる）と、中腹の広場、鐘の小部屋。
func _west_tower() -> void:
	m.fill(-25, 0, -12, -15, MID - 1, 3, "rock")
	for i in 3:
		m.fill(-22, 0, 4 + i, -17, 5 - i * 2, 4 + i, "rock")
	m.fill(-25, MID, -12, -20, TOP - 1, -4, "rock")
	m.fill(-24, TOP, -11, -21, TOP + 1, -6, "rock")
	m.fill(-25, MID, -3, -23, MID + 2, 3, "rock")
	m.carve(-25, 12, -12, -24, 40, -11)
	m.carve(-20, 13, -5, -20, 40, -4)
	m.carve(-24, MID, -10, -20, MID + 3, -7)
	m.fill(-20, MID, -4, -18, MID + 2, -2, "rock")
	m.carve(-19, MID, -2, -19, 40, -2)
	# 谷側の低い縁。橋の口と、北の囲い庭の側だけ開いている
	m.fill(-15, MID, -8, -15, MID, 3, "rock")
	m.fill(-22, 0, 10, -20, 1, 12, "rock")


## 北: 真ん中の岩から渡り、外の階段が塔に巻きついて頂へ。
func _north_tower() -> void:
	m.fill(-7, 0, -40, 7, TOP - 1, -24, "rock")
	m.fill(1, MID - 2, -23, 3, MID - 1, -14, "rock")
	m.carve(-3, MID, -28, 7, MID + 3, -24)
	m.fill(8, MID - 2, -28, 10, MID - 1, -24, "rock")
	m.carve(-3, MID + 1, -27, -7, MID + 3, -25)
	m.carve(-7, MID + 1, -27, -4, MID + 2, -25)  # 囲い庭を見おろす窓
	m.stairs(Vector2i(8, -29), Vector2i(0, -1), 3, MID, 13, 2, 4)
	m.stairs(Vector2i(8, -41), Vector2i(-1, 0), 3, 13, TOP, 2, 4)
	m.fill(8, 9, -41, 10, 12, -39, "rock")
	m.carve(3, TOP, -41, 7, 40, -39)
	for x: int in [-2, 2]:
		m.fill(x, TOP, -34, x, TOP + 3, -34, "rock")
		m.fill(x, TOP, -30, x, TOP + 3, -30, "rock")
	m.fill(-3, TOP + 4, -35, 3, TOP + 4, -29, "rock")
	m.fill(-1, TOP + 5, -33, 1, TOP + 6, -31, "rock")
	m.fill(-6, TOP, -39, -4, TOP + 1, -36, "rock")
	m.carve(-7, 13, -40, -6, 40, -38)
	m.carve(-7, 10, -40, -7, 40, -39)
	m.carve(-7, 14, -25, -6, 40, -24)


## 東: 中腹の広場、跳ねる台で上がる棚、岩の切り通しの階段、頂の鐘。
func _east_tower() -> void:
	m.fill(14, 0, -20, 26, MID - 1, -4, "rock")
	m.fill(6, MID - 2, -11, 13, MID - 1, -9, "rock")
	m.fill(14, MID, -20, 20, 9, -15, "rock")
	m.fill(20, MID, -20, 26, TOP - 1, -2, "rock")
	m.fill(20, 0, -3, 26, MID - 1, -2, "rock")
	m.fill(24, TOP, -18, 26, TOP + 2, -9, "rock")
	m.stairs(Vector2i(21, -18), Vector2i(0, 1), 3, 10, TOP, 2, 8)
	for i in 6:
		m.carve(21, 11 + i, i * 2 - 18, 23, 40, i * 2 - 17)
	m.carve(20, 10, -18, 20, 40, -16)
	m.fill(14, MID, -8, 14, MID, -5, "rock")
	m.carve(25, 11, -20, 26, 40, -19)
	m.carve(26, 13, -4, 26, 40, -2)


## 西と北の塔のあいだの囲い庭（2）。東に岩戸、南に低い切れ目（出るだけ）。
func _yard() -> void:
	m.fill(-21, 0, -25, -7, 5, -13, "rock")
	m.fill(-14, 0, -12, -7, 4, -12, "rock")
	m.fill(-6, 0, -23, -6, 5, -15, "rock")
	m.carve(-20, YARD, -22, -8, 40, -13)
	m.fill(-20, YARD, -15, -18, YARD + 1, -13, "rock")
	m.carve(-11, 3, -12, -10, 40, -12)
	m.carve(-7, YARD, -20, -6, 4, -18)
	m.fill(-5, 0, -20, -4, 0, -18, "rock")
	m.carve(-17, YARD, -24, -15, 5, -23)
	m.fill(-17, YARD, -24, -17, 5, -24, "rock")
	m.fill(-15, YARD, -24, -15, 5, -24, "rock")


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	stage.bells = [
		StageDef.BellSpec.new("west_bell", Vector3(-22.5, MID, -8.5)),
		StageDef.BellSpec.new("north_bell", Vector3(0.5, TOP, -31.5)),
		StageDef.BellSpec.new("east_bell", Vector3(22.5, TOP, -3.5)),
	]
	_latch(stage, "yard_gate", Vector3i(-7, YARD, -20), Vector3i(2, 3, 3), "west_bell")
	_latch(stage, "stair_gate", Vector3i(-1, 0, 12), Vector3i(3, 5, 1), "north_bell")
	_latch(stage, "plate_lid", Vector3i(-17, YARD, -23), Vector3i(3, 4, 1), "east_bell")
	VariantKit.plate(stage, "west_plate", Vector3i(-19, MID, -2))
	VariantKit.plate(stage, "yard_plate", Vector3i(-16, YARD, -24))
	m.socket(
		MazeKit.riser(
			stage, "west_bridge", Vector3i(-14, 0, -11), Vector3i(9, MID, 3), ["west_plate"]
		)
	)
	m.socket(
		MazeKit.riser(stage, "flag_span", Vector3i(-3, 0, -23), Vector3i(3, TOP, 9), ["yard_plate"])
	)
	CampaignKit.stone(stage, "nut_step", Vector3i(-12, 0, 9))
	m.lift(stage, "east_lift", 17, -14, MID)


## 鐘を一度鳴らすと沈んだままになる岩戸。
func _latch(stage: StageDef, key: String, cell: Vector3i, size: Vector3i, bell: String) -> void:
	MazeKit.pillar(stage, key, cell, size, [bell]).mode = MechanismSpecs.DoorMode.LATCH
