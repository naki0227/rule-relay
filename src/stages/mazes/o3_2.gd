extends RefCounted
## 水路の花壇（O3-2）のソロ配置: かまぼこ屋根の水の温室。考え方と解き方は docs/stage-redesign/o3-2-o3-2.md。
##
## 芯: 風船（浮く）は 1 つ。自分が持てば自分が水に浮いて流され、箱に貸せば箱が筏や橋になる。
## 手持ちに「後ろ」が無いので、箱を南へ運べるのは流れだけ。
##
## 段: 15 = 巣、12 = 上の花壇と水路、6 = 湖をのぞく中の階、1 = 南の花壇・湖・地下の船着き場。

const DECK := 12
const HALL := 6
const LAKE := 1
const NEST := Vector3i(11, 15, -21)

const GUIDE := "風船は一つ。自分が浮くか、箱が浮くか"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	(
		MazeKit
		. clear(
			stage,
			[
				RuleAction.Kind.FORWARD,
				RuleAction.Kind.LEFT,
				RuleAction.Kind.RIGHT,
				RuleAction.Kind.JUMP,
			]
		)
	)
	_north_block()
	_deck()
	_south()
	_water(stage)
	_garden(stage)
	_mechanisms(stage)
	m.dress(-40, -5, -40, 40, 40, 40, "terra")
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.5, LAKE, 24.0))
	stage.checkpoints = [Vector3(5.5, DECK, -11.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-1, LAKE + 1.9, 5), Vector3(3, 3, 3)),
		{"lamb": AABB(Vector3(NEST) - Vector3(0, 0.5, 0), Vector3(2, 2, 2))}
	)
	VariantKit.support(stage, ["berth"], "南の岸の船着き場に、箱を浮かべておく")
	stage.target_minutes = 28


# --- 地形 -------------------------------------------------------------------


## 北の大きな棚。湖に向いた面はガラスと鉄骨。中に船着き場と、上へ続く階段。
func _north_block() -> void:
	m.fill(-20, -3, -34, 20, DECK - 1, -7, "terra")
	m.fill(-19, 2, -33, 19, DECK - 2, -8, "girder")
	m.fill(-20, 1, -7, 20, DECK - 2, -7, "pane")
	m.fill(-20, DECK - 1, -7, 20, DECK - 1, -7, "girder")
	for x: int in [-20, -14, -10, -4, 2, 8, 14, 20]:
		m.fill(x, -3, -7, x, DECK - 1, -7, "girder")
	m.fill(-20, DECK - 1, -34, 20, DECK - 1, -8, "tile")
	# 船着き場から、奥の廊下を東へ回って、湖をのぞく中の階へ
	m.carve(-19, LAKE, -33, -14, LAKE + 4, -21)
	m.paint(-19, -33, -14, -21, LAKE - 1, "tile")
	m.stairs(Vector2i(-13, -33), Vector2i(1, 0), 3, LAKE, HALL, 2, LAKE - 1)
	m.carve(-3, HALL, -33, 18, HALL + 3, -31)
	m.carve(16, HALL, -33, 18, HALL + 3, -10)
	m.carve(-8, HALL, -15, 18, HALL + 3, -10)
	m.paint(-8, -33, 18, -10, HALL - 1, "tile")
	# 湖に向いた窓
	for x: int in [-8, -2, 4, 10]:
		m.arch(x, -9, x + 3, -7, HALL, 4, false, "girder")
	# 中の階から上の花壇の南の庭へ
	m.stairs(Vector2i(12, -10), Vector2i(-1, 0), 2, HALL, DECK, 2, HALL)


## 上の花壇: 水路をはさんで南北二つの庭。西に、滝へ続く屋根つきの水路。
func _deck() -> void:
	m.carve(-9, DECK, -30, 14, MazeKit.SKY, -8)
	for i in 6:
		m.carve(11 - i * 2, HALL + i + 1, -10, 12 - i * 2, MazeKit.SKY, -9)
	# まわりのガラスの壁
	m.fill(-10, DECK, -34, -10, DECK + 5, -8, "pane")
	m.fill(-10, DECK, -34, 15, DECK + 5, -31, "pane")
	m.fill(15, DECK, -34, 15, DECK + 5, -7, "pane")
	for z: int in [-34, -26, -17, -8]:
		m.fill(-10, DECK, z, -10, DECK + 5, z, "girder")
		m.fill(15, DECK, z, 15, DECK + 5, z, "girder")
	m.fill(-10, DECK, -7, 15, DECK, -7, "girder")
	# 屋根つきの水路の上
	m.fill(-15, DECK, -25, -14, DECK + 5, -7, "pane")
	m.fill(-15, DECK, -26, -10, DECK + 5, -25, "pane")
	m.fill(-13, DECK + 4, -24, -11, DECK + 5, -7, "pane")
	m.carve(-10, DECK, -15, -10, DECK + 3, -13)
	# 東の戸口と、湖のわきを下る階段
	m.carve(15, DECK, -14, 15, DECK + 3, -12)
	m.carve(16, DECK, -14, 19, MazeKit.SKY, -8)
	m.fill(20, DECK, -14, 20, DECK, -7, "girder")
	m.fill(16, -3, -8, 19, DECK - 1, -7, "terra")
	for i in 11:
		m.step(16, -6 + i * 2, 19, -5 + i * 2, DECK - 1 - i, -3)
		m.fill(20, -3, -6 + i * 2, 20, DECK - 1 - i, -5 + i * 2, "girder")
	m.fill(16, -3, 16, 20, LAKE - 1, 17, "tile")
	# 巣の段（水路の東の端の石垣が、浮いた箱を止める）
	m.fill(9, DECK, -17, 14, DECK + 2, -17, "terra")
	m.fill(10, DECK, -19, 14, DECK, -18, "terra")
	m.fill(10, DECK, -20, 10, DECK + 1, -20, "terra")
	m.fill(11, DECK, -21, 14, DECK + 1, -19, "terra")
	m.fill(11, DECK, -21, 12, DECK + 2, -20, "terra")
	# 北の庭の止め木
	m.fill(0, DECK, -22, 0, DECK, -22, "terra")


## 南の花壇と、湖のまんなかの島。
func _south() -> void:
	m.fill(-20, -3, 18, 20, LAKE - 1, 29, "terra")
	m.fill(-20, LAKE - 1, 18, 20, LAKE - 1, 29, "tile")
	m.fill(-20, -3, -6, -19, LAKE, 17, "terra")
	m.fill(-15, -3, -6, -15, LAKE, 17, "terra")
	m.fill(15, -3, -6, 15, LAKE, 17, "terra")
	m.fill(-3, -3, 3, 3, LAKE, 9, "terra")
	m.paint(-3, 3, 3, 9, LAKE, "tile")
	m.fill(-2, LAKE + 1, 4, 2, LAKE + 1, 8, "tile")


func _water(stage: StageDef) -> void:
	# 西の細い水路: 南の花壇から、北の船着き場へ
	m.pool(stage, -18, -20, -16, 17, LAKE, Vector3i.FORWARD)
	m.carve(-18, LAKE, -20, -16, LAKE + 4, -7)
	# 上の水路: 滝へ
	m.pool(stage, -13, -24, -11, -7, DECK, Vector3i.BACK)
	m.fill(-13, DECK + 4, -24, -11, DECK + 5, -7, "pane")
	# 花壇を分ける細い水路と、北の溝
	m.pool(stage, -9, -17, 8, -17, DECK, Vector3i.RIGHT)
	m.pool(stage, -9, -29, 14, -29, DECK, Vector3i.RIGHT)
	# 湖: 島の北だけ東へ、あとは南へ
	m.pool(stage, -3, -6, 3, 2, LAKE, Vector3i.RIGHT)
	m.pool(stage, -14, -6, -4, 17, LAKE, Vector3i.BACK)
	m.pool(stage, 4, -6, 14, 17, LAKE, Vector3i.BACK)
	m.pool(stage, -3, 10, 3, 17, LAKE, Vector3i.BACK)
	stage.nature.add_fall(Vector3(-11.5, DECK - 0.2, -7.0), 3.0, LAKE, Vector3i.BACK, 2.0)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.item(
		stage, RuleAction.Kind.FLOAT, Vector3(3.5, LAKE, 21.5), RuleVessel.Part.NONE, "風船"
	)
	var planter := CampaignKit.stone(stage, "planter", Vector3i(-4, DECK, -14))
	StageParts.sign(planter.tokens, RuleAction.Kind.FORWARD)
	CampaignKit.stone(stage, "urn", Vector3i(4, DECK, -13))
	CampaignKit.wish_creature(stage, "lamb", Vector3(6.5, DECK, -14.5))
	VariantKit.plate(stage, "nest_plate", NEST, 1, Vector2i(2, 2))
	VariantKit.plate(stage, "bed_plate", Vector3i(1, DECK, -22))
	VariantKit.plate(stage, "berth", Vector3i(-5, LAKE - 1, 17))
	var gates := {"lamb_sluice": ["nest_plate", -11], "stone_sluice": ["bed_plate", -10]}
	for key: String in gates:
		MazeKit.pillar(
			stage,
			key,
			Vector3i(-13, DECK - 2, int(gates[key][1])),
			Vector3i(3, 6, 1),
			[gates[key][0]]
		)
	# 上の花壇へ行く人が必ず踏む敷板。東の戸口が開いたままになり、階段で行き来できる
	VariantKit.plate(stage, "door_mat", Vector3i(3, HALL, -33), 1, Vector2i(5, 3))
	var door := MazeKit.pillar(
		stage, "garden_door", Vector3i(15, DECK, -14), Vector3i(1, 4, 3), ["door_mat"]
	)
	door.mode = MechanismSpecs.DoorMode.LATCH
	for i in 2:
		MazeKit.riser(
			stage, "lily_%d" % i, Vector3i(-1, LAKE - 9, 14 - i * 4), Vector3i(3, 9, 2), ["berth"]
		)


# --- 見た目 -------------------------------------------------------------------


func _garden(stage: StageDef) -> void:
	var rows: Array[PackedVector3Array] = []
	for i in 13:
		var z := -35.5 + i * 5.5
		var arch := PackedVector3Array([Vector3(-21.5, -1, z), Vector3(-21.5, 13, z)])
		for k in range(1, 8):
			var turn := PI * k / 8.0
			arch.append(Vector3(-21.5 * cos(turn), 13 + 14 * sin(turn), z))
		arch.append_array([Vector3(21.5, 13, z), Vector3(21.5, -1, z)])
		rows.append(arch)
	Glasshouse.shell(stage, rows)
	var ferns := PackedStringArray(["decor_fern", "decor_bloom", "decor_flower_bush"])
	var palms := PackedStringArray(["decor_palm", "decor_fern"])
	Glasshouse.bed(m, stage, Vector3i(-14, LAKE, 24), Vector3i(-7, LAKE + 1, 28), palms, 1.6, 3)
	Glasshouse.bed(m, stage, Vector3i(8, LAKE, 24), Vector3i(15, LAKE + 1, 28), palms, 1.6, 3)
	Glasshouse.bed(m, stage, Vector3i(-3, DECK, -26), Vector3i(1, DECK + 1, -24), ferns)
	Glasshouse.bed(m, stage, Vector3i(-7, DECK, -11), Vector3i(-3, DECK + 1, -9), ferns)
	Glasshouse.bed(m, stage, Vector3i(16, DECK, -33), Vector3i(20, DECK + 2, -16), palms, 1.5, 3)
	Glasshouse.bed(m, stage, Vector3i(-20, DECK, -33), Vector3i(-16, DECK + 2, -8), palms, 1.5, 3)
	Glasshouse.giant_plant(stage, Vector3(-17.5, DECK + 3, -10.0), 9.0)
	Glasshouse.giant_plant(stage, Vector3(18.0, DECK + 3, -20.0), 10.0)
