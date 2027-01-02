extends RefCounted
## 流れの上の鐘（7-5）のソロ配置: 水の谷を、溶岩の流れる岩の橋がまたぐ。
## 考え方と解き方は docs/stage-redesign/w7-4-w7-summit-4.md。
##
## 芯: 2 つの流れ。水は人が泳げる。溶岩は浮いた石だけが行ける。どちらも、着く先は流れが決める。
##
## 段: 0 = 谷の両岸と鐘の小島、2 = 溶岩の下の洞くつ、8 = 溶岩の流れとその岸、12 = 頂（旗）。

const FLOW := 8
const TOP := 12
const F := RuleAction.Kind.FLOAT
const SWIM := RuleAction.Kind.SWIM
const NORTH := Vector3i(0, 0, -1)
const EAST := Vector3i(1, 0, 0)

const GUIDE := "水の流れと溶岩の流れ。どちらに何を送るか"

var m := VolcanoKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_south()
	_north()
	_aqueduct()
	m.skirt(Vector4i(-20, -28, 25, 29), 4, 3, -3, -6)
	_river(stage)
	_cave()
	_lava(stage)
	_things(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-9.0, 0, 26.0))
	stage.checkpoints = [Vector3(-3.5, 0, 12.5), Vector3(4.5, FLOW, 19.5), Vector3(1.5, 0, -7.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-10, TOP - 0.1, -14), Vector3(4, 3, 3)), {}, ["river_bell"]
	)
	stage.target_minutes = 18


# --- 地形 -------------------------------------------------------------------


## 南の岸（0）と、溶岩の湧く南の丘（8）。
func _south() -> void:
	m.fill(-20, -6, 7, 26, -1, 22)
	m.fill(-17, -6, 23, 16, -1, 29)
	m.fill(2, 0, 9, 15, FLOW - 1, 24)
	m.fill(14, 0, 8, 19, 5, 21)
	m.fill(17, 0, 10, 23, 2, 19)
	m.fill(4, FLOW, 22, 16, FLOW + 5, 26)
	m.fill(6, 0, 25, 14, FLOW + 2, 28)
	m.fill(6, FLOW + 6, 23, 14, FLOW + 7, 25)
	for i in FLOW:
		m.fill(-14 + i * 2, 0, 18, -13 + i * 2, i, 20)
	m.fill(-20, 0, 9, -16, 8, 16)
	m.fill(-20, 9, 10, -17, 10, 14)
	m.mound(-16, 27, 1, 2, 0)


## 北の岸（0）と、頂（12）の塔、溶岩の着く北の丘（8）。
func _north() -> void:
	m.fill(-22, -6, -28, 26, -1, -5)
	m.fill(2, 0, -28, 15, FLOW - 1, -11)
	m.fill(-14, 0, -27, 1, TOP - 1, -11)
	m.fill(-12, TOP, -26, -2, TOP + 2, -20)
	m.fill(-10, TOP + 3, -25, -5, TOP + 6, -22)
	m.fill(2, FLOW, -28, 15, TOP + 1, -22)
	m.fill(-22, 0, -24, -15, 6, -10)
	m.fill(-20, 7, -22, -15, 9, -14)
	m.fill(16, 0, -28, 22, 5, -18)
	m.fill(21, 0, -17, 26, 2, -11)
	# 扉の奥の、頂へ折り返して上がる段。8 の段で北の丘ともつながる
	m.carve(-2, 0, -15, 0, 3, -11)
	m.carve(-12, 0, -18, 0, MazeKit.SKY, -16)
	for i in 6:
		m.fill(-2 - i * 2, 0, -18, -1 - i * 2, i, -16)
	m.fill(0, 0, -18, 0, -1, -16)
	m.fill(-13, 0, -19, -13, TOP - 1, -16)
	m.carve(-13, 6, -21, -12, MazeKit.SKY, -16)
	m.carve(-13, 6, -21, 1, MazeKit.SKY, -19)
	for i in 6:
		m.fill(-12 + i * 2, 0, -21, -11 + i * 2, 6 + mini(i, 1), -19)
	m.fill(0, 0, -21, 1, FLOW - 1, -19)


## 水の谷をまたぐ、溶岩の岩の橋。真ん中の縁は崩れて、溶岩が谷へこぼれる。
func _aqueduct() -> void:
	m.fill(7, 1, -10, 13, FLOW - 1, 8)
	m.carve(7, 1, -3, 13, 4, 3)
	m.carve(7, 5, -2, 7, MazeKit.SKY, 4)
	m.carve(13, 5, -2, 13, MazeKit.SKY, 4)


## 谷の水。西の滝から東へ流れ、鐘の小島を両側からはさむ。
func _river(stage: StageDef) -> void:
	for box: Array in [[-22, -4, 16, 6], [23, -4, 26, 6], [17, 1, 22, 6], [17, -4, 22, -3]]:
		_water(stage, box[0], box[1], box[2], box[3])
	m.carve(27, -6, -5, 30, MazeKit.SKY, 7)
	m.fill(-26, -6, -7, -23, 7, 8)
	m.fill(-25, 8, -4, -23, 9, 6)
	stage.nature.add_fall(Vector3(-21.8, 7.0, 1.5), 6.0, -0.2, EAST, 0.0)
	stage.nature.add_fall(Vector3(26.8, -0.2, 1.5), 10.0, -14.0, EAST, 0.0)
	m.fill(17, -7, -2, 22, -1, 0)
	m.column(19, -1, 1, -9, -8)
	m.fill(21, 0, -2, 22, 0, 0)


func _water(stage: StageDef, x0: int, z0: int, x1: int, z1: int) -> void:
	for cell: Vector3i in m.cells_in(x0, z0, x1, z1):
		if cell.y < 0:
			m.carve(cell.x, cell.y, cell.z, cell.x, cell.y, cell.z)
	stage.nature.add_current(Vector3i(x0, -3, z0), Vector3i(x1, -1, z1), EAST)


## 溶岩の流れの真下の洞くつ。橋の中まで続き、谷の上で途切れる。
func _cave() -> void:
	m.carve(3, 2, 10, 12, 4, 20)
	for x: int in [5, 10]:
		for z: int in [13, 17]:
			m.fill(x, 2, z, x + 1, 4, z)
	m.carve(9, 2, 4, 11, 4, 9)
	m.carve(9, 0, -10, 11, 4, -4)
	m.carve(7, 0, -8, 13, 3, -6)
	m.carve(1, 0, 11, 2, 4, 13)
	m.fill(2, 0, 11, 2, 0, 13)
	m.carve(9, 0, -12, 11, 4, -11)
	m.carve(12, 0, -12, 15, 2, -11)


func _lava(stage: StageDef) -> void:
	m.hazard(stage, Vector3i(8, FLOW - 2, -11), Vector3i(12, FLOW - 1, 21), &"lava", NORTH)
	m.hazard(stage, Vector3i(8, FLOW - 5, -17), Vector3i(12, FLOW - 1, -12), &"lava", NORTH)
	# 石は下をくぐれるが、乗った人は岸へ降りて上をまたぐ、岩のアーチ
	for z: int in [11, -9]:
		m.fill(7, FLOW + 1, z, 13, FLOW + 1, z + 1)
		for x: int in [7, 13]:
			m.fill(x, FLOW, z - 1, x, FLOW, z + 2)
	# 流れの終わりの乾いた溝
	m.carve(8, FLOW - 1, -18, 12, MazeKit.SKY, -18)
	m.carve(2, FLOW, -21, 15, MazeKit.SKY, -11)
	# 北の丘から頂へ
	for i in 4:
		m.fill(2, FLOW, -18 + i * 2, 4, FLOW + i, -17 + i * 2)
	VolcanoKit.lava_fall(stage, Vector3(10.5, FLOW + 5.6, 21.8), 4.6, FLOW - 0.2, NORTH, 2.0)
	VolcanoKit.lava_fall(stage, Vector3(13.2, FLOW - 0.2, 1.5), 6.0, -0.4, EAST, 1.0)
	VolcanoKit.lava_fall(stage, Vector3(7.8, FLOW - 0.2, 1.5), 6.0, -0.4, Vector3i(-1, 0, 0), 1.0)
	# 西の岩から出発点の方へ落ちる、大きな溶岩の滝
	m.hazard(stage, Vector3i(-20, -2, 17), Vector3i(-17, -1, 20), &"lava")
	VolcanoKit.lava_fall(stage, Vector3(-18.0, 8.7, 17.1), 4.2, -0.2, Vector3i(0, 0, 1))
	# 南の丘からも、2 段で落ちて溜まる溶岩
	m.hazard(
		stage, Vector3i(2, FLOW - 2, 22), Vector3i(3, FLOW - 1, 24), &"lava", Vector3i(-1, 0, 0)
	)
	VolcanoKit.lava_fall(
		stage, Vector3(3.9, FLOW + 5.4, 23.5), 3.0, FLOW - 0.2, Vector3i(-1, 0, 0), 1.0
	)
	VolcanoKit.lava_fall(stage, Vector3(1.9, FLOW - 0.15, 23.5), 3.6, -0.2, Vector3i(-1, 0, 0))
	m.hazard(stage, Vector3i(-4, -2, 22), Vector3i(1, -1, 24), &"lava", Vector3i(-1, 0, 0))
	m.hazard(stage, Vector3i(17, -2, -17), Vector3i(20, -1, -10), &"lava")
	VolcanoKit.lava_fall(stage, Vector3(16.0, FLOW, -14.0), 4.0, -0.2, EAST, 3.0)


# --- 仕掛け -------------------------------------------------------------------


func _things(stage: StageDef) -> void:
	CampaignKit.item(stage, F, Vector3(3.5, FLOW, 17.5), RuleVessel.Part.NONE, "風船")
	CampaignKit.item(stage, SWIM, Vector3(10.5, 2, 6.5), RuleVessel.Part.NONE, "足ひれ")
	CampaignKit.stone(stage, "flow_stone", Vector3i(5, FLOW, 15))
	VariantKit.plate(stage, "flow_plate", Vector3i(8, FLOW - 1, -18), 1, Vector2i(5, 1))
	MazeKit.pillar(stage, "summit_gate", Vector3i(-2, 0, -12), Vector3i(3, 4, 1), ["flow_plate"])
	stage.bells = [StageDef.BellSpec.new("river_bell", Vector3(18.5, 0, -0.5))]
	VariantKit.hint(stage, Vector3(10.5, 2, 5.5), "swim", "", "足ひれで泳げるのは、水だけ")
