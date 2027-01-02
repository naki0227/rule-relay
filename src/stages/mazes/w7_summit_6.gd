extends RefCounted
## 頂の祭り（8-3）のソロ配置: 雲の湖をかこむ円形の祭り場（docs/stage-redesign/w7-6-w7-summit-6.md）。
##
## 祭りの石を一つ、南の客席（12）から、湖 → 西の岸 → 北の段（16）→ まんなかの舞台（16）の祭壇まで
## 送り届ける。これまでの仕掛けが 1 回ずつ、こんどは「石を運ぶ役」で戻ってくる。
## 落とす・浮く・流れ・木の実の鐘と水門・石のワープ・向かい風と重い・重さの板・時の鐘の橋。

const SEAT := 12
const WEST := 6
const NORTH := 16
const STAGE := 16
const RIM := 33.0
## 湖の流れが石を 1 マス運ぶ間（秒）。長い湖を 20 秒ほどで下る
const CARRY_WAIT := 0.12

const GUIDE := "きょうの主役は石。きみは、その付き人"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	stage.festival = true
	_stage_tower()
	_south_seats()
	_west_bank()
	_north_seats()
	_east_seats()
	_lake(stage)
	_voyage(stage)
	_parade(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.0, SEAT + 2, 30.5))
	stage.checkpoints = [
		Vector3(-5.5, SEAT, 27.5),
		Vector3(5.5, 0, 23.5),
		Vector3(-20.5, 0, 6.5),
		Vector3(-17.5, WEST, -13.5),
		Vector3(9.5, NORTH, -26.5),
		Vector3(6.5, STAGE, 0.5),
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-2, STAGE - 1.1, -8), Vector3(5, 3, 2)), {}
	)
	VariantKit.support(stage, ["altar"], "祭りの石を、舞台の祭壇へ")
	stage.target_minutes = 40


# --- 地形 -------------------------------------------------------------------


## まるい祭り場の輪かくの内側だけを埋める。
func _arc(x0: int, z0: int, x1: int, z1: int, top: int, base := -5) -> void:
	for z in range(z0, z1 + 1):
		var half := sqrt(maxf(0.0, RIM * RIM - (z + 0.5) * (z + 0.5)))
		var a := maxi(x0, ceili(-half))
		var b := mini(x1, floori(half) - 1)
		if a <= b:
			m.fill(a, base, z, b, top - 1, z, "rock")


## まんなかの舞台（16）。西の足もとに、鐘と動物のいる小部屋。
func _stage_tower() -> void:
	m.column(0, 0, 12, -5, -1)
	m.column(0, 0, 8, -10, -6)
	m.column(0, 0, 9, 0, STAGE - 1)
	m.carve(-10, 1, -2, -7, 4, 2)
	# 橋のたもと
	m.fill(5, STAGE - 3, -7, 7, STAGE - 1, -5, "rock")
	m.carve(-2, STAGE - 1, -8, 2, STAGE - 1, -7)


func _south_seats() -> void:
	_arc(-12, 22, 26, 25, 0)
	_arc(-12, 26, 12, 32, SEAT)
	m.fill(-10, SEAT, 29, 10, SEAT, 29, "rock")
	m.fill(-9, SEAT, 30, 9, SEAT + 1, 32, "rock")
	m.stairs(Vector2i(24, 26), Vector2i(-1, 0), 3, 0, SEAT, 1, -5)
	_arc(-20, 22, -13, 27, 4)
	# 客席の下の楽屋（柱がならび、湖の岸へ開いている）
	m.carve(-10, 0, 26, 10, 5, 30)
	for x: int in [-7, -2, 6]:
		m.fill(x, 0, 26, x + 1, 5, 27, "rock")
	m.fill(-8, -9, 24, 8, -6, 29, "rock")


## 湖の西岸（0）と、北西の段への石段。
func _west_bank() -> void:
	_arc(-23, -8, -17, 15, 0)
	_arc(-23, 16, -17, 21, 4)
	_arc(-27, -9, -24, 18, 8)
	_arc(-33, -7, -28, 13, 11)
	m.stairs(Vector2i(-23, -3), Vector2i(0, -1), 4, 0, WEST, 1, -5)
	m.fill(-28, -9, -6, -18, -6, 8, "rock")


## 北の段（16）。下は、北西の段から入る倉（6）。
func _north_seats() -> void:
	_arc(-27, -28, -14, -10, WEST)
	_arc(-19, -9, -12, -9, WEST)
	_arc(-13, -19, -12, -10, WEST)
	_arc(-13, -32, 12, -20, NORTH)
	m.carve(-13, WEST, -30, 10, WEST + 5, -22)
	for x: int in [-9, -2, 5]:
		m.fill(x, WEST, -28, x + 1, WEST + 5, -27, "rock")
		m.fill(x, WEST, -24, x + 1, WEST + 5, -23, "rock")
	m.stairs(Vector2i(-23, -31), Vector2i(1, 0), 3, WEST, NORTH, 1, -5)
	m.fill(-26, WEST - 6, -31, -24, WEST - 1, -25, "rock")
	m.fill(-26, WEST - 6, -28, -17, WEST - 1, -23, "rock")
	m.fill(-12, NORTH, -25, -12, NORTH + 2, -23, "rock")
	for x: int in [3, 9]:
		m.fill(x - 1, NORTH, -21, x + 1, NORTH + 3, -20, "rock")
	m.fill(-9, -9, -28, 9, -6, -22, "rock")


## 東の客席（渡れない。祭り場の輪を閉じる）。
func _east_seats() -> void:
	_arc(21, -16, 24, 13, 5)
	_arc(25, -18, 28, 14, 9)
	_arc(29, -13, 32, 13, 13)
	m.fill(23, -9, -8, 28, -6, 8, "rock")


func _lake(stage: StageDef) -> void:
	for spec: NatureLayout.WaterSpec in [
		m.pool(stage, -15, 12, 12, 21, 0, Vector3i(-1, 0, 0)),
		m.pool(stage, -16, 12, -16, 21, 0, Vector3i(0, 0, -1)),
		m.pool(stage, -16, -8, -13, 11, 0, Vector3i(0, 0, -1)),
	]:
		spec.carry_wait = CARRY_WAIT


# --- 仕掛け -------------------------------------------------------------------


## 南の客席から、湖を渡って北西の段へ。
func _voyage(stage: StageDef) -> void:
	var guest := CampaignKit.stone(stage, "festival_stone", Vector3i(2, SEAT, 26))
	guest.tokens.append(StageDef.TokenSpec.new(RuleAction.Kind.JUMP, true))
	# 北の段に上げてから落としたら、湖からでなく、着いた所からやり直せる
	guest.rests = [Vector3i(-9, NORTH, -24), Vector3i(6, NORTH, -24)]
	CampaignKit.item(
		stage, RuleAction.Kind.FLOAT, Vector3(5.5, SEAT, 27.5), RuleVessel.Part.NONE, "風船"
	)
	CampaignKit.item(
		stage, RuleAction.Kind.SWIM, Vector3(8.5, 0, 28.5), RuleVessel.Part.NONE, "足ひれ"
	)
	CampaignKit.wish_creature(
		stage, "river_creature", Vector3(-8.5, 1, 1.5), Creature.MODEL_WISH, [], "木の実"
	)
	stage.mechanisms.timed_bells = [
		MechanismSpecs.TimedBellSpec.new("river_bell", Vector3(-8.5, 1, -1.5), 14.0),
		MechanismSpecs.TimedBellSpec.new("summit_chime", Vector3(0.5, NORTH, -21.5), 30.0),
	]
	MazeKit.pillar(stage, "sluice", Vector3i(-16, -3, 0), Vector3i(4, 5, 2), ["river_bell"])
	VariantKit.hint(stage, Vector3(3.5, SEAT, 28.5), "push", "", "祭りの石を、舞台の祭壇まで送ろう")


## 石のワープ → 向かい風の段 → 重さの板で開く門 → 時の鐘の橋 → 祭壇。
func _parade(stage: StageDef) -> void:
	stage.mechanisms.warps = [
		MechanismSpecs.WarpSpec.new("lake_warp", Vector3i(-16, -1, -8), "wind_warp"),
		MechanismSpecs.WarpSpec.new("wind_warp", Vector3i(-9, NORTH, -24)),
	]
	for spec in stage.mechanisms.warps:
		spec.blocks_only = true
	stage.nature.add_wind(
		Vector3i(-11, NORTH, -25), Vector3i(-1, NORTH + 2, -23), Vector3i(-1, 0, 0)
	)
	CampaignKit.item(
		stage, RuleAction.Kind.HEAVY, Vector3(8.5, WEST, -25.5), RuleVessel.Part.NONE, "おもり"
	)
	VariantKit.plate(stage, "parade_plate", Vector3i(6, NORTH, -24), 4)
	var gate := MazeKit.pillar(
		stage, "parade_gate", Vector3i(5, NORTH, -21), Vector3i(3, 4, 2), ["parade_plate"]
	)
	gate.mode = MechanismSpecs.DoorMode.LATCH
	MazeKit.riser(
		stage, "stage_bridge", Vector3i(5, NORTH - 2, -19), Vector3i(3, 2, 12), ["summit_chime"]
	)
	VariantKit.plate(stage, "altar", Vector3i(-5, STAGE, 3))
