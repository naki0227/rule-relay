extends RefCounted
## 札の苗床（O3-3）のソロ配置: ガラスのピラミッドの、乾いた温室。考え方と解き方は docs/stage-redesign/o3-3-o3-3.md。
##
## 芯: 跳ぶ力は 1 つ、「跳ぶな」の札は 1 枚。力を返してもらっても、生き物は高い所に残って重しになる。
## 札は床や谷には置けない。持っている間は自分が跳べない。誰に持たせておくかを、先の手まで読む。
##
## 段: 15 = 旗、10 = 上の庭、9 = 巣、5 = 西の台地と谷の東の岸、0 = 砂の庭と、台地の下の部屋。

const TERRACE := 5
const UPPER := 10
const TOP := 15
const NEST := Vector3i(-19, 9, -15)

const GUIDE := "高い所へ上がった生き物は、力を返してもらってもそこにいる"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(
		stage,
		[
			RuleAction.Kind.FORWARD,
			RuleAction.Kind.LEFT,
			RuleAction.Kind.RIGHT,
			RuleAction.Kind.THROW
		]
	)
	_mesa()
	_rooms()
	_towers()
	_garden(stage)
	_mechanisms(stage)
	m.dress(-40, -5, -40, 40, 40, 40, "strata")
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(2.5, 0, 19.0))
	stage.checkpoints = [Vector3(-16.5, TERRACE, 2.0), Vector3(-4.5, TERRACE, 1.0)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(0, TOP - 0.1, -14), Vector3(4, 3, 3)),
		{"kit": AABB(Vector3(NEST) - Vector3(0, 0.5, 0), Vector3(2, 2, 2))}
	)
	VariantKit.support(stage, ["crown_plate"], "砂の庭の、いちばん高い台の上にモグラ")
	stage.target_minutes = 28


# --- 地形 -------------------------------------------------------------------


## 砂の庭と、その北に重なる三段の砂岩の台地。西の台地は、幅 2 の谷で切り離す。
func _mesa() -> void:
	m.fill(-24, -3, -24, 24, -1, 24, "dune")
	m.fill(-22, 0, -20, 12, TERRACE - 1, 3, "strata")
	m.fill(-8, TERRACE, -20, 12, UPPER - 1, -2, "strata")
	m.fill(-3, UPPER, -19, 7, TOP - 1, -11, "strata")
	m.carve(-14, 0, -20, -13, MazeKit.SKY, 4)
	# 上の庭から旗の台へ
	m.stairs(Vector2i(7, -10), Vector2i(-1, 0), 2, UPPER, TOP, 2, UPPER)
	# 台地のかど: 砂だまり
	for at: Vector2i in [Vector2i(-20, 18), Vector2i(-13, 21), Vector2i(19, -18), Vector2i(21, -8)]:
		m.fill(at.x - 3, 0, at.y - 2, at.x + 3, 0, at.y + 2, "dune")
		m.fill(at.x - 1, 1, at.y - 1, at.x + 2, 1, at.y + 1, "dune")


func _rooms() -> void:
	# 南に開いた回廊と、その奥の涼しい広間
	m.carve(-11, 0, 0, 11, 3, 1)
	for x: int in [-10, -5, 0, 5]:
		m.arch(x, 2, x + 3, 3, 0, 4, false, "strata")
	m.carve(-6, 0, -13, 9, 3, -1)
	for x: int in [-3, 6]:
		for z: int in [-10, -4]:
			m.fill(x, 0, z, x, 3, z, "girder")
	m.paint(-6, -13, 9, -1, -1, "tile")
	# 西の台地の下: 谷の途中に口がある、もぐらの穴
	m.carve(-21, 0, -7, -15, 3, 2)
	m.fill(-18, 0, -2, -18, 3, -2, "girder")
	# 上の庭へ続く、東の岸の石段
	m.carve(-8, TERRACE, -8, -7, TERRACE + 3, -7)
	m.stairs(Vector2i(-6, -8), Vector2i(1, 0), 2, TERRACE, UPPER, 2, TERRACE)
	m.carve(4, UPPER, -8, 12, MazeKit.SKY, -7)


## 生き物の登る台。一段ずつの柱がせり上がらないと、2 段の壁が残る。
func _towers() -> void:
	# 砂の庭
	m.fill(10, 0, 14, 10, 0, 14, "terra")
	m.fill(11, 0, 14, 12, 1, 15, "terra")
	m.fill(13, 0, 14, 13, 0, 14, "terra")
	m.fill(14, 0, 13, 15, 3, 14, "terra")
	# 西の台地
	m.fill(-19, 5, -11, -18, 6, -10, "terra")
	m.fill(-18, 5, -12, -18, 5, -12, "terra")
	m.fill(-18, 5, -13, -18, 8, -13, "terra")
	m.fill(-19, 5, -15, -18, 8, -14, "terra")
	# 谷の東の岸の、北の見張り台
	m.fill(-12, 5, -16, -10, 6, -14, "terra")


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.item(
		stage, RuleAction.Kind.JUMP, Vector3(1.5, 0, -11.5), RuleVessel.Part.NONE, "跳ぶ力"
	)
	CampaignKit.wish_creature(stage, "mole", Vector3(8.5, 0, 12.5), "creature_mole")
	var kit := CampaignKit.wish_creature(
		stage, "kit", Vector3(-16.5, TERRACE, -5.5), Creature.MODEL_KIT
	)
	StageParts.sign(kit.tokens, RuleAction.Kind.JUMP)
	# 砂の庭の台。低い板か高い板のどちらかで、もぐらの穴の戸が開く
	VariantKit.plate(stage, "knoll_plate", Vector3i(11, 2, 14), 1, Vector2i(2, 2))
	VariantKit.plate(stage, "crown_plate", Vector3i(14, 4, 13), 1, Vector2i(2, 2))
	MazeKit.pillar(
		stage, "burrow", Vector3i(-15, 0, -5), Vector3i(1, 4, 3), ["knoll_plate", "crown_plate"]
	)
	stage.mechanisms.warps.append(
		MechanismSpecs.WarpSpec.new("hole_low", Vector3i(-20, 0, 0), "hole_high")
	)
	stage.mechanisms.warps.append(
		MechanismSpecs.WarpSpec.new("hole_high", Vector3i(-20, TERRACE, 0))
	)
	# 西の台地の台と、谷の東の岸の踏み板
	VariantKit.plate(stage, "bank_plate", Vector3i(-12, TERRACE, -4), 1, Vector2i(2, 2))
	VariantKit.plate(stage, "shoulder_plate", Vector3i(-19, 7, -11), 1, Vector2i(2, 2))
	VariantKit.plate(stage, "watch_plate", Vector3i(-12, 7, -16), 1, Vector2i(3, 3))
	VariantKit.plate(stage, "path_plate", Vector3i(-18, 9, -13))
	var steps := {
		"kit_step": [Vector3i(-18, TERRACE, -9), "bank_plate"],
		"mole_step": [Vector3i(13, 2, 14), "shoulder_plate"],
		"watch_step": [Vector3i(-11, TERRACE, -13), "crown_plate"],
		"nest_step": [Vector3i(-18, 7, -12), "watch_plate"],
	}
	for key: String in steps:
		var at := steps[key][0] as Vector3i
		m.socket(MazeKit.riser(stage, key, at, Vector3i.ONE, [steps[key][1]]))
	var gate := MazeKit.pillar(
		stage, "stair_gate", Vector3i(-8, TERRACE, -8), Vector3i(1, 4, 2), ["path_plate"]
	)
	gate.mode = MechanismSpecs.DoorMode.LATCH


# --- 見た目 -------------------------------------------------------------------


func _garden(stage: StageDef) -> void:
	# ガラスのピラミッド: まっすぐな低い壁の上に、四角い尖り屋根
	var rows: Array[PackedVector3Array] = []
	for ring: Vector2 in [
		Vector2(-1, 27),
		Vector2(7, 27),
		Vector2(14, 21),
		Vector2(21, 14),
		Vector2(28, 7),
		Vector2(35, 0.3)
	]:
		var row := PackedVector3Array()
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI * 0.5)
			for k in 6:
				row.append(turn * Vector3(ring.y * (k / 3.0 - 1.0), ring.x, ring.y))
		rows.append(row)
	Glasshouse.shell(stage, rows, true, 0.42)
	for spot: Array in [
		[-21, 0, 12, 2.4],
		[-16, 0, 16, 1.7],
		[-7, 0, 19, 1.5],
		[21, 0, 20, 2.6],
		[20, 0, 4, 2.1],
		[17, 0, -4, 1.6],
		[-23, 0, -22, 2.6],
		[22, 0, -22, 2.4],
		[3, 5, 1, 1.4],
		[9, 5, 1, 1.8],
		[11, 10, -18, 2.2],
		[-6, 10, -18, 2.0],
		[11, 10, -4, 1.7],
		[-6, 10, -4, 1.4],
		[-21, 5, -18, 1.8],
		[-21, 5, 2, 1.3],
		[6, 0, 21, 1.2],
		[-19, 0, 7, 1.4]
	]:
		var at := Vector3(spot[0] + 0.5, spot[1], spot[2] + 0.5)
		SpatialLandmarks.model(stage, "decor_cactus", at, Vector3.ONE * float(spot[3]))
		SpatialLandmarks.model(
			stage, "decor_dry_shrub", at + Vector3(1.3, 0, 0.8), Vector3.ONE * 1.1
		)
	for x: int in [-3, 8]:
		SpatialLandmarks.model(stage, "decor_sand_pillar", Vector3(x, 0, 7.5), Vector3.ONE * 1.6)
	Glasshouse.giant_plant(stage, Vector3(20.5, 0, -14.5), 11.0, 7)
