extends RefCounted
## 氷の温室（O3-1）のソロ配置: 丸屋根の大温室。考え方と解き方は docs/stage-redesign/o3-1-o3-1.md。
##
## 芯: 上下に重なった二枚の氷。下の池は前の配置の七手の盤面のまま。上の氷の棚は南のへりが開いていて、
## すべり出た箱は真下の列へまっすぐ落ちる。二枚目の板は、池の柱の頭に載っている。
##
## 段: 22 = 旗の台と西の足場、14 = 氷の棚、11 = 回廊（出発）、5 = 植え込みの庭、0 = 氷の池と地下の通路。

const FLAG := 22
const SHELF := 14
const RING := 11
const BED := 5
const TURN := 42.35
const TOWER := Vector2i(0, -17)
## 池（7 × 7）の柱。前の配置と同じ並び。左上の角が CORNER。
const CORNER := Vector2i(-3, -3)
const ROCKS: Array[Vector2i] = [
	Vector2i(0, 3), Vector2i(0, 5), Vector2i(1, 6), Vector2i(2, 3), Vector2i(4, 6), Vector2i(5, 4)
]
## 池の北の縁の、頭の平らな低い柱（片方に板）。
const STUMPS: Array[Vector2i] = [Vector2i(4, 0), Vector2i(6, 0)]
const STUMP_TOP := 3
## 棚（7 × 6）の柱。左上の角が SHELF_CORNER。
const SHELF_CORNER := Vector2i(-3, -9)
const SHELF_ROCKS: Array[Vector2i] = [
	Vector2i(0, 2), Vector2i(2, 2), Vector2i(5, 1), Vector2i(6, 2), Vector2i(6, 3)
]

const GUIDE := "上の氷と下の氷は、同じ列どうしで重なっている"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_floor()
	_tower()
	_shelf()
	_ring()
	_pond(stage)
	_garden(stage)
	_mechanisms(stage)
	m.dress(-30, -5, -30, 30, SHELF * 2, 30, "terra")
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.5, RING, 17.0))
	stage.checkpoints = [Vector3(-10.5, BED, 18.5), Vector3(5.5, SHELF, -7.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-1, FLAG - 0.1, -19), Vector3(3, 3, 3)), {}
	)
	VariantKit.support(stage, ["pond_plate", "stump_plate"], "氷の上と柱の上の板を支える")
	stage.target_minutes = 25


# --- 地形 -------------------------------------------------------------------


## 丸い庭の土台と、池・通路の穴。
func _floor() -> void:
	m.column(0, 0, 26, -3, BED - 1, "terra")
	m.column(0, 0, 25, BED - 1, BED - 1, "tile")
	m.carve(-3, 0, -3, 3, MazeKit.SKY, 3)
	# 池の岸と、水路の向こうの通路
	m.carve(-6, 0, 1, -4, 3, 5)
	m.carve(-17, 0, 1, -9, 3, 5)
	m.carve(-8, 0, 1, -7, 3, 5)
	m.paint(-17, 1, -4, 5, -1, "tile")
	# 通路から庭へ上がる階段
	m.stairs(Vector2i(-14, 6), Vector2i(0, 1), 3, 0, BED, 2, -1)
	for i in 5:
		m.carve(-14, i + 1, 6 + i * 2, -12, MazeKit.SKY, 7 + i * 2)
	# 塔の根もとへ続く北の通路
	m.carve(-17, 0, -18, -15, 3, 0)
	m.carve(-17, 0, -18, -4, 3, -16)
	m.paint(-17, -18, -4, 0, -1, "tile")


## 北の塔: ガラスの壁の中に、らせん階段。上の平らな所が旗の台。
func _tower() -> void:
	m.fill(-6, BED, -22, 6, FLAG - 1, -12, "pane")
	m.fill(-6, FLAG - 1, -22, 6, FLAG - 1, -12, "tile")
	for x: int in [-6, 6]:
		for z: int in [-22, -12]:
			m.fill(x, BED, z, x, FLAG - 1, z, "girder")
	for y: int in [SHELF - 1, FLAG - 1]:
		m.fill(-6, y, -12, 6, y, -12, "girder")
	m.shaft(TOWER.x, TOWER.y, 4, 0, FLAG - 4)
	m.column(TOWER.x, TOWER.y, 1, 0, FLAG - 4, "girder")
	m.spiral(TOWER, Vector2(1.3, 4.6), 172.1 + TURN, TURN, Vector2i(1, SHELF), "girder")
	m.carve(-17, 0, -18, -4, 3, -16)


## 氷の棚。三方はガラスの壁、南のへりは開いている。東に、箱を出し入れできる乾いた床。
func _shelf() -> void:
	m.fill(-4, SHELF - 2, -11, 12, SHELF - 1, -7, "girder")
	# 池の中の箱まで見下ろせる、張り出しの露台
	m.fill(8, SHELF - 2, -6, 12, SHELF - 1, 1, "girder")
	m.paint(8, -6, 12, 1, SHELF - 1, "tile")
	m.fill(-4, SHELF - 2, -10, 4, SHELF - 1, -4, "girder")
	m.fill(-4, SHELF, -10, 4, SHELF + 4, -10, "pane")
	m.fill(-4, SHELF, -9, -4, SHELF + 4, -4, "pane")
	m.fill(4, SHELF, -6, 4, SHELF + 4, -4, "pane")
	m.fill(5, SHELF, -6, 7, SHELF + 4, -6, "pane")
	m.fill(5, SHELF - 2, -6, 7, SHELF - 1, -6, "girder")
	m.fill(3, SHELF, -13, 7, SHELF + 4, -10, "pane")
	m.carve(4, SHELF, -14, 6, SHELF + 3, -7)
	m.carve(4, SHELF, -9, 7, MazeKit.SKY, -7)
	m.paint(-3, -9, 3, -4, SHELF - 1, "ice")
	m.paint(4, -14, 12, -7, SHELF - 1, "tile")
	for at in SHELF_ROCKS:
		var cell := SHELF_CORNER + at
		m.fill(cell.x, SHELF, cell.y, cell.x, SHELF + 4, cell.y, "girder")
	# 棚を支える鉄の柱
	for at: Vector2i in [Vector2i(-4, -4), Vector2i(4, -4), Vector2i(-4, -10), Vector2i(12, -9)]:
		m.fill(at.x, BED, at.y, at.x, SHELF - 3, at.y, "girder")


## 回廊（東から南を回って西まで）と、旗の高さの足場へ上る西の階段。
func _ring() -> void:
	var walk := m.arc(Vector2i.ZERO, Vector2(14.6, 19.4), -36.0, 180.0)
	m.arc_fill(walk, RING - 2, RING - 1, "girder")
	for at in walk:
		m.paint(at.x, at.y, at.x, at.y, RING - 1, "tile")
	for angle: float in [-30.0, 0.0, 30.0, 60.0, 90.0, 120.0, 150.0]:
		var at := Vector2.from_angle(deg_to_rad(angle)) * 17.0
		m.fill(roundi(at.x), BED, roundi(at.y), roundi(at.x), RING - 3, roundi(at.y), "girder")
	# 見晴らし台: 棚の上まで物を投げられる
	m.fill(-4, RING - 2, 9, 4, RING - 1, 15, "girder")
	m.paint(-4, 9, 4, 14, RING - 1, "tile")
	# 庭への階段
	m.stairs(Vector2i(11, 0), Vector2i(0, 1), 4, BED, RING, 2, BED)
	m.fill(11, BED, 12, 14, RING - 1, 13, "girder")
	# 西の階段と足場
	m.stairs(Vector2i(-19, 9), Vector2i(0, -1), 3, RING, FLAG, 2, BED)
	m.fill(-19, RING - 2, 10, -14, RING - 1, 13, "girder")
	m.fill(-21, FLAG - 2, -18, -17, FLAG - 1, -13, "tile")
	for at: Vector2i in [Vector2i(-21, -18), Vector2i(-17, -18), Vector2i(-21, -13)]:
		m.fill(at.x, BED, at.y, at.x, FLAG - 3, at.y, "girder")


func _pond(stage: StageDef) -> void:
	m.paint(-3, -3, 3, 3, -1, "ice")
	for at in ROCKS:
		var cell := CORNER + at
		m.fill(cell.x, 0, cell.y, cell.x, BED, cell.y, "girder")
	for at in STUMPS:
		var cell := CORNER + at
		m.fill(cell.x, 0, cell.y, cell.x, STUMP_TOP - 1, cell.y, "terra")
	m.pool(stage, -8, 1, -7, 5, 0)
	m.fill(-8, 4, 1, -7, 4, 5, "tile")


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	var seed_box := CampaignKit.stone(stage, "seed_box", Vector3i(2, 0, -2))
	StageParts.sign(seed_box.tokens, RuleAction.Kind.LEFT)
	CampaignKit.stone(stage, "bulb_box", Vector3i(-1, SHELF, -5))
	VariantKit.plate(stage, "pond_plate", Vector3i(1, 0, -2))
	VariantKit.plate(stage, "stump_plate", Vector3i(1, STUMP_TOP, -3))
	MazeKit.pillar(stage, "root_gate", Vector3i(-17, 0, -8), Vector3i(3, 4, 1), ["pond_plate"])
	for i in 2:
		var step := MazeKit.riser(
			stage,
			"sky_step_%d" % i,
			Vector3i(-14 + i * 4, BED, -14),
			Vector3i(2, FLAG - BED, 3),
			["pond_plate", "stump_plate"]
		)
		step.require_all = true


## ガラスのおおいと植物。
func _garden(stage: StageDef) -> void:
	Glasshouse.dome(stage, Vector3(0.5, BED, 0.5), 28.0, 13.0, 17.0)
	var ferns := PackedStringArray(["decor_fern", "decor_bloom", "decor_flower_bush"])
	var palms := PackedStringArray(["decor_palm", "decor_fern", "decor_palm"])
	Glasshouse.bed(m, stage, Vector3i(6, BED, -4), Vector3i(8, BED + 1, 3), ferns)
	Glasshouse.bed(m, stage, Vector3i(-11, BED, -11), Vector3i(-6, BED + 1, -2), ferns, 1.2)
	Glasshouse.bed(m, stage, Vector3i(9, BED, -22), Vector3i(15, BED + 2, -14), palms, 1.8, 3)
	Glasshouse.bed(m, stage, Vector3i(-10, BED, 7), Vector3i(-5, BED, 12), ferns, 0.9)
	Glasshouse.bed(m, stage, Vector3i(4, BED, 7), Vector3i(8, BED, 12), ferns, 0.9)
	Glasshouse.bed(m, stage, Vector3i(20, BED, -8), Vector3i(24, BED + 3, 8), palms, 1.8, 3)
	Glasshouse.bed(m, stage, Vector3i(-24, BED, -9), Vector3i(-21, BED + 5, 9), palms, 1.8, 3)
	Glasshouse.bed(m, stage, Vector3i(-7, BED, 21), Vector3i(7, BED + 4, 24), palms, 1.7, 3)
	Glasshouse.giant_plant(stage, Vector3(-8.0, BED + 2, -6.0), 11.0)
	Glasshouse.giant_plant(stage, Vector3(12.5, BED + 3, -17.5), 13.0, 11)
	for at: Vector3 in [Vector3(-2.5, 11.4, -7), Vector3(2.5, 11.4, -5), Vector3(9.5, 11.4, -8)]:
		Glasshouse.hanging_pot(stage, at, 1.0)
