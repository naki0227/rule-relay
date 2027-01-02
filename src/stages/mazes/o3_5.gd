extends RefCounted
## 大温室（O3-5）のソロ配置: らせんの塔。考え方と解き方は docs/stage-redesign/o3-5-o3-5.md。
##
## 芯: 塔のまん中の氷の池。箱は二つ、おもりと「浮く」は 1 つずつ。重い板 → 水門の板 → 重い板と、
## 片方の箱を行き来させながら、もう片方を水門から水路へ出して、生き物の橋にする。
##
## 段: 20 = 風の筒の上、15 = 北の踊り場、11 = 東の踊り場、10 = 池のふち、13 = 旗の台、7 = 三つの床、6 = 氷と水路、0 = 庭と堀。

const ICE := 6
const DECK := 7
const RIM := 10
const EAST := 11
const NORTH := 15
const NEST := Vector3i(-10, 17, -11)
const TOP := 20
const FLAG := 13

const ROCKS: Array[Vector2i] = [Vector2i(-3, 0), Vector2i(0, -3), Vector2i(1, 1), Vector2i(1, 2)]

const GUIDE := "塔の上から、池と三つの床をよく見下ろそう"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_base(stage)
	_pond()
	_decks()
	_spiral()
	_flag_way()
	_canals(stage)
	_mechanisms(stage)
	_garden(stage)
	m.dress(-40, -9, -40, 40, 40, 40, "girder")
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.5, 0, 42.5))
	stage.checkpoints = [Vector3(12.0, 0, 9.5), Vector3(-7.5, DECK, 4.5), Vector3(8.0, EAST, -7.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-12, FLAG + 0.9, 5), Vector3(4, 3, 3)),
		{"elder": AABB(Vector3(NEST) - Vector3(0, 0.5, 0), Vector3(2, 2, 2))}
	)
	VariantKit.support(stage, ["weight_plate"], "重い板に、おもりの箱をのせておく")
	stage.target_minutes = 35


# --- 地形 -------------------------------------------------------------------


## 四角い庭と、まわりをめぐる堀。堀の流れは塔を一周する。
func _base(stage: StageDef) -> void:
	m.fill(-20, -4, -20, 20, -1, 20, "girder")
	m.fill(-13, -6, -13, 13, -1, 13, "terra")
	m.fill(-13, -1, -13, 13, -1, 13, "tile")
	m.fill(-9, -7, 20, 10, -1, 45, "terra")
	m.fill(-9, -1, 20, 10, -1, 45, "tile")
	m.pool(stage, -19, 14, 13, 19, 0, Vector3i.RIGHT)
	m.pool(stage, 14, -13, 19, 19, 0, Vector3i.FORWARD)
	m.pool(stage, -13, -19, 19, -14, 0, Vector3i.LEFT)
	m.pool(stage, -19, -19, -14, 13, 0, Vector3i.BACK)
	# 東西の岸の低い船着き場。風が押し上げるので、跳べなくても堀から上がれる
	for x: int in [-13, 13]:
		m.carve(x, -1, 4, x, -1, 9)
		stage.nature.add_wind(Vector3i(x, -1, 4), Vector3i(x, 0, 9), Vector3i.UP)


## 塔のまん中の、深くくぼんだ氷の池。盤の (0, 0) は x = -3, z = -3。
func _pond() -> void:
	m.fill(-4, 0, -6, 3, RIM - 1, 4, "pane")
	for at: Vector2i in [Vector2i(-4, -6), Vector2i(3, -6), Vector2i(-4, 4), Vector2i(3, 4)]:
		m.fill(at.x, 0, at.y, at.x, RIM - 1, at.y, "girder")
	m.carve(-3, ICE, -3, 2, RIM, 2)
	m.paint(-3, -3, 2, 2, ICE - 1, "ice")
	for at in ROCKS:
		m.fill(at.x, ICE, at.y, at.x, ICE, at.y, "terra")
	# 水門の板のくぼみ（南の壁）
	m.carve(0, ICE, 3, 0, RIM, 3)
	m.paint(0, 3, 0, 3, ICE - 1, "ice")
	# 東の水門と、いつも開いている西の口
	m.carve(3, ICE, 1, 3, RIM - 2, 1)
	m.paint(3, 1, 3, 1, ICE - 1, "ice")
	m.carve(-4, ICE, -3, -4, RIM - 2, -3)
	m.paint(-4, -3, -4, -3, ICE - 1, "ice")


## 高さ 7 の三つの床。西・中・東は、二本の水路で切れている。
func _decks() -> void:
	m.fill(-12, DECK - 1, 0, -6, DECK - 1, 8, "tile")
	m.fill(-4, DECK - 1, 5, 3, DECK - 1, 8, "tile")
	m.fill(5, DECK - 1, 3, 12, DECK - 1, 8, "tile")
	m.fill(-6, 0, -4, -6, DECK - 1, 8, "pane")
	m.fill(-5, 0, -4, -5, DECK - 1, -4, "pane")
	m.fill(-4, 0, 5, -4, DECK - 2, 8, "pane")
	m.fill(3, 0, 5, 3, DECK - 2, 8, "pane")
	m.fill(5, 0, 0, 5, DECK - 1, 8, "pane")
	m.fill(4, 0, 0, 4, DECK - 1, 0, "pane")
	m.fill(4, 0, 8, 4, DECK + 1, 8, "girder")  # 筏の止まる柱。生き物が渡れないよう 2 段高くする
	# 中の床から、池のふちへ
	m.fill(2, DECK, 5, 3, DECK, 5, "girder")
	m.fill(0, DECK, 5, 1, DECK + 1, 5, "girder")
	m.fill(-2, DECK, 5, -1, DECK + 2, 5, "girder")
	# 庭から西の床へ、塔の正面をのぼる石段
	m.stairs(Vector2i(10, 10), Vector2i(-1, 0), 3, 0, DECK, 2, 0)
	m.dress(-4, 0, 10, 10, DECK, 12, "terra")
	m.fill(-12, DECK - 1, 9, -6, DECK - 1, 12, "tile")
	m.fill(-6, DECK - 1, 10, -4, DECK - 1, 12, "tile")
	for at: Vector2i in [Vector2i(-12, 0), Vector2i(-12, 12), Vector2i(12, 8), Vector2i(12, 3)]:
		m.fill(at.x, 0, at.y, at.x, DECK - 2, at.y, "girder")


## 東の床から北の踊り場まで、塔の内がわを巻き上がる。
func _spiral() -> void:
	m.stairs(Vector2i(9, 2), Vector2i(0, -1), 4, DECK, EAST, 2, DECK - 1)
	m.dress(9, DECK - 1, -5, 12, EAST, 2, "terra")
	m.fill(6, EAST - 1, -12, 12, EAST - 1, -6, "tile")
	m.stairs(Vector2i(7, -11), Vector2i(-1, 0), 3, EAST, NORTH, 2, EAST - 1)
	m.dress(0, EAST - 1, -11, 7, NORTH, -9, "terra")
	m.fill(-6, NORTH - 1, -12, -1, NORTH - 1, -8, "tile")
	# 「浮く」のガラスの小部屋
	m.fill(8, EAST, -12, 8, EAST + 3, -9, "pane")
	m.fill(8, EAST, -9, 12, EAST + 3, -9, "pane")
	for x: int in [8, 12]:
		m.fill(x, EAST, -9, x, EAST + 3, -9, "girder")
	m.carve(10, EAST, -9, 11, EAST + 2, -9)
	# 巣
	m.fill(-8, NORTH - 1, -12, -7, NORTH, -10, "terra")
	m.fill(-10, NORTH - 1, -12, -9, NORTH + 1, -10, "terra")
	for at: Vector2i in [
		Vector2i(12, -12), Vector2i(12, -6), Vector2i(6, -6), Vector2i(6, -12), Vector2i(-1, -8)
	]:
		m.fill(at.x, 0, at.y, at.x, EAST - 2, at.y, "girder")
	m.fill(-1, 0, -8, -1, NORTH - 2, -8, "girder")
	m.fill(-6, 0, -8, -6, NORTH - 2, -8, "girder")


## 北の踊り場の西の戸 → ガラスの風の筒 → 石段を下って、塔の正面の旗の台。
func _flag_way() -> void:
	m.fill(-9, NORTH - 1, -9, -7, NORTH - 1, -7, "tile")
	m.fill(-13, NORTH - 2, -9, -10, TOP - 1, -6, "pane")
	for at: Vector2i in [
		Vector2i(-13, -9), Vector2i(-10, -9), Vector2i(-13, -6), Vector2i(-10, -6)
	]:
		m.fill(at.x, 0, at.y, at.x, TOP - 1, at.y, "girder")
	m.carve(-12, NORTH, -8, -11, TOP, -7)
	m.carve(-10, NORTH, -8, -10, NORTH + 2, -7)
	m.fill(-12, TOP - 1, -6, -9, TOP - 1, -4, "tile")
	for i in TOP - FLAG - 1:
		m.fill(-12, TOP - 3 - i, i - 3, -9, TOP - 2 - i, i - 3, "terra")
	m.fill(-12, FLAG - 1, 3, -9, FLAG - 1, 8, "tile")
	m.fill(-12, FLAG, 5, -9, FLAG, 7, "terra")
	m.fill(-12, DECK, 8, -12, FLAG - 2, 8, "girder")
	# 庭から北の踊り場へ吹き上がる風の抜け穴（跳べないときも、ここから上がれる）
	m.carve(-5, NORTH - 1, -11, -4, NORTH - 1, -10)


func _canals(stage: StageDef) -> void:
	m.pool(stage, 4, 1, 4, 7, ICE, Vector3i.BACK)
	m.pool(stage, -5, -3, -5, 8, ICE, Vector3i.BACK)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.item(
		stage, RuleAction.Kind.SWIM, Vector3(-3.5, 0, 24.5), RuleVessel.Part.NONE, "足ひれ"
	)
	CampaignKit.item(
		stage, RuleAction.Kind.HEAVY, Vector3(4.5, 0, 24.5), RuleVessel.Part.NONE, "おもり"
	)
	CampaignKit.item(
		stage, RuleAction.Kind.FLOAT, Vector3(10.5, EAST, -11.5), RuleVessel.Part.NONE, "ふうせん"
	)
	CampaignKit.stone(stage, "anvil", Vector3i(-3, ICE, 1))
	var lantern := CampaignKit.stone(stage, "lantern", Vector3i(-3, ICE, -1))
	StageParts.sign(lantern.tokens, RuleAction.Kind.RIGHT)
	VariantKit.plate(stage, "weight_plate", Vector3i(-3, ICE, -2), 4)
	VariantKit.plate(stage, "sluice_plate", Vector3i(0, ICE, 3), 4)
	MazeKit.pillar(stage, "sluice", Vector3i(3, ICE, 1), Vector3i(1, 3, 1), ["sluice_plate"])
	MazeKit.pillar(stage, "float_gate", Vector3i(10, EAST, -9), Vector3i(2, 3, 1), ["weight_plate"])
	MazeKit.pillar(
		stage, "flag_gate", Vector3i(-10, NORTH, -8), Vector3i(1, 3, 2), ["weight_plate"]
	)
	stage.nature.add_wind(Vector3i(-12, NORTH, -8), Vector3i(-11, TOP, -7), Vector3i.UP)
	stage.nature.add_wind(Vector3i(-5, 0, -11), Vector3i(-4, NORTH, -10), Vector3i.UP)
	var elder := CampaignKit.wish_creature(stage, "elder", Vector3(0.5, DECK, 7.5))
	StageParts.sign(elder.tokens, RuleAction.Kind.JUMP)


# --- 見た目 -------------------------------------------------------------------


func _garden(stage: StageDef) -> void:
	_glass_tower(stage)
	var tropic := PackedStringArray(["decor_potted_plant", "decor_fern", "decor_flower_bush"])
	var bloom := PackedStringArray(["decor_bloom", "decor_flower_bush"])
	Glasshouse.bed(m, stage, Vector3i(-9, 0, 30), Vector3i(-6, 0, 45), tropic, 1.4)
	Glasshouse.bed(m, stage, Vector3i(7, 0, 30), Vector3i(10, 0, 45), tropic, 1.4)
	Glasshouse.bed(m, stage, Vector3i(-12, 0, -5), Vector3i(-8, 0, -1), tropic, 1.4)
	Glasshouse.bed(m, stage, Vector3i(8, 0, -4), Vector3i(12, 0, 1), tropic, 1.4)
	Glasshouse.bed(m, stage, Vector3i(-12, DECK, 0), Vector3i(-10, DECK, 5), bloom, 1.3)
	Glasshouse.bed(m, stage, Vector3i(10, DECK, 6), Vector3i(12, DECK, 8), bloom, 1.3)
	Glasshouse.giant_plant(stage, Vector3(-10.0, 1, -2.8), 8.5)
	Glasshouse.giant_plant(stage, Vector3(10.5, 1, -1.5), 5.5, 7)
	Glasshouse.giant_plant(stage, Vector3(11.5, 0, 6.0), 6.0, 7)
	for at: Vector3 in [Vector3(-9.5, FLAG - 1, 8.5), Vector3(-11.0, FLAG - 1, 8.5)]:
		Glasshouse.hanging_pot(stage, at, 1.0)
	# 旗の台と風の筒から垂れる、大きなつる
	for spot: Array in [
		[-10.3, FLAG, 9.1, 4.0], [-7.9, FLAG + 3, 0.5, 3.0], [-8.7, TOP, -5.0, 7.0]
	]:
		_vine(stage, Vector3(spot[0], spot[1], spot[2]), spot[3] as float)


## 段の縁から垂れるつる: 茎と、左右に互いちがいの大きな葉。
func _vine(stage: StageDef, from: Vector3, drop: float) -> void:
	Glasshouse.beam(stage, from, from + Vector3.DOWN * drop, 0.16, "giant_leaf")
	for i in int(drop):
		var at := from + Vector3.DOWN * (i + 0.6)
		var side := Vector3(0.9 if i % 2 == 0 else -0.9, -0.5, 0.25)
		Glasshouse.beam(stage, at, at + side, 0.5, "giant_leaf")


## 上ほど細く、段ごとに少しずつ回したガラスの塔。鉄骨がらせんに見える。
func _glass_tower(stage: StageDef) -> void:
	var rows: Array[PackedVector3Array] = []
	for i in 7:
		var row := PackedVector3Array()
		var radius := 20.5 - 0.7 * i
		for j in 10:
			var turn := TAU * (j + 0.5 + i * 0.25) / 10.0
			row.append(Vector3(0.5 + cos(turn) * radius, -1.0 + 4.3 * i, 0.5 + sin(turn) * radius))
		rows.append(row)
	for i in 4:
		var row := PackedVector3Array()
		var radius := 16.3 * cos(PI * 0.5 * (i + 1) / 4.2)
		var y := 24.8 + 9.0 * sin(PI * 0.5 * (i + 1) / 4.2)
		for j in 10:
			var turn := TAU * (j + 0.5 + (i + 7) * 0.25) / 10.0
			row.append(Vector3(0.5 + cos(turn) * radius, y, 0.5 + sin(turn) * radius))
		rows.append(row)
	Glasshouse.shell(stage, rows, true, 0.4, "pane_clear", "frame_green")
