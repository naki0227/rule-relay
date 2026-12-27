extends RefCounted
## 霧の段丘（6-2）のソロ配置: 等高線のように重なる雪の段々と、まんなかの深い竪穴
## （docs/stage-redesign/w6-2-w6-misty-terraces.md）。
##
## 段: 0 = 竪穴の底と谷、5・9・14 = 外の段々、9 = 竪穴の中の岩だな、15 = 出発の岩山、14 = 竪穴をめぐる回廊、22 = 冠（旗）。
## 外は登るだけ、内は落ちるだけ。上の鐘で底の戸が、底の鐘で上の戸が、少しの間だけ開く。

const LOW := 5
const MID := 9
const RIM := 14
const LOOKOUT := 15
const CROWN := 22

const GUIDE := "鐘が鳴っている間に、いちばん早い道はどれだろう"
const MIDDLE := Vector2i(0, -7)

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_hill()
	_shaft()
	_valley()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(11.0, LOOKOUT, 31.0))
	stage.checkpoints = [
		Vector3(9.5, LOOKOUT, 29.5), Vector3(23.5, RIM, -6.5), Vector3(-15.5, CROWN, -6.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-1, CROWN - 0.1, 3), Vector3(3, 3, 3)), {}, ["crown_bell"]
	)
	stage.target_minutes = 13


# --- 地形 -------------------------------------------------------------------


## 中心からの向きごとの、段の張り出し。東と南に広く、西と北は切り立つ。
func _reach(x: int, z: int) -> float:
	var angle := atan2(z, x)
	var open := 0.5 + 0.5 * cos(angle - 0.75)
	return 0.12 + 0.88 * open + 0.05 * sin(angle * 5.0) + 0.04 * sin(angle * 9.0 + 1.0)


func _hill() -> void:
	for x in range(-34, 35):
		for z in range(-34, 36):
			var a := x - MIDDLE.x
			var b := z - MIDDLE.y
			var far := Vector2(a, b).length()
			var out := (far - 17.0) / _reach(a, b)
			var top := 0
			if far <= 17.3:
				top = CROWN
			elif out <= 7.0:
				top = RIM
			elif out <= 12.5:
				top = MID
			elif out <= 18.5:
				top = LOW
			elif out > 22.0:
				continue
			m.fill(x, -2, z, x, top - 1, z, "glacier" if far <= 17.3 else "rock")
	# 冠の上の岩と、段々に立つ岩
	for at: Array in [[-9, -20, 2, 27], [10, -18, 2, 25], [14, -8, 1, 24], [-14, 1, 1, 25]]:
		m.column(at[0], at[1], at[2], CROWN, at[3])
	m.column(25, 5, 1, 0, MID + 3)
	m.column(20, 15, 2, 0, MID + 4)
	# 低い段から中の段へは、石の力が要る。中の段から回廊の高さへは自分で登れる
	m.stairs(Vector2i(21, -18), Vector2i(-1, 0), 3, MID, RIM, 1, 0)


func _shaft() -> void:
	m.shaft(MIDDLE.x, MIDDLE.y, 8, 0, MazeKit.SKY)
	# 回廊: 竪穴をぐるりとめぐる岩の庇の下
	m.shaft(MIDDLE.x, MIDDLE.y, 11, RIM, RIM + 4)
	m.carve(9, RIM, -8, 26, RIM + 3, -6)
	# 底の戸の奥の回り階段（1〜9）。南の岩だなへ出る
	_ring(180.0, 33.75, 1, MID, Vector2(9.6, 12.6), 3)
	m.fill(-11, -1, -9, -10, 0, -5)
	m.carve(-9, 0, -8, -9, 3, -6)
	m.fill(-3, MID - 2, 1, 3, MID - 1, 5)
	m.carve(-3, MID, 1, 3, MID + 3, 5)
	# 上の戸の奥の回り階段（15〜22）。冠の上へ
	m.carve(-14, RIM, -8, -11, RIM + 3, -6)
	_ring(195.0, 17.0, RIM + 1, CROWN, Vector2(12.4, 15.6), 60)


## 岩の中の回り階段: 段ごとに上を high マスくり抜いてから、棚を置く。
func _ring(at: float, turn: float, from: int, to: int, ring: Vector2, high: int) -> void:
	for a in range(-16, 17):
		for b in range(-16, 17):
			var far := Vector2(a, b).length()
			if far < ring.x or far > ring.y:
				continue
			var angle := rad_to_deg(atan2(b, a))
			for h in range(from, to + 1):
				if absf(wrapf(angle - at - turn * (h - from), -180.0, 180.0)) <= turn * 0.5 + 0.01:
					m.carve(MIDDLE.x + a, h, MIDDLE.y + b, MIDDLE.x + a, h + high, MIDDLE.y + b)


## 南の谷。竪穴の底へ歩いて入れる切れこみと、出発の岩山。
func _valley() -> void:
	m.carve(-2, 0, 9, 2, MazeKit.SKY, 35)
	for z in range(9, 32):
		var bend := z % 5 / 2
		m.carve(-2 - bend, 0, z, 2 + (z + 2) % 4 / 2, MazeKit.SKY, z)
	m.carve(-2, 0, 0, 2, 4, 9)
	m.fill(-6, -2, 28, 16, -1, 34)
	for i in LOW:
		m.step(3 + i, 23, 3 + i, 26, i + 1, 0)
	m.fill(8, -2, 20, 20, LOW - 1, 26)
	m.fill(8, -2, 24, 17, LOW - 1, 34)
	# 出発の岩山。向かいの冠の旗と、段々の重なりを見わたしてから降りる
	m.column(11, 30, 5, LOW, LOOKOUT - 4)
	m.column(11, 30, 4, LOW, LOOKOUT - 1)
	m.column(16, 31, 2, LOW, 9)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.stone(stage, "terrace_stone", Vector3i(29, LOW, -1))
	CampaignKit.stone(stage, "court_stone", Vector3i(-3, 0, -7))
	stage.mechanisms.timed_bells = [
		MechanismSpecs.TimedBellSpec.new("mist_bell", Vector3(9.5, RIM, -9.5), 7.0),
		MechanismSpecs.TimedBellSpec.new("shelf_bell", Vector3(-2.5, MID, 1.5), 7.0),
	]
	stage.bells = [StageDef.BellSpec.new("crown_bell", Vector3(-11.0, CROWN, 1.5))]
	MazeKit.pillar(
		stage, "deep_gate", Vector3i(-9, 0, -8), Vector3i(1, 4, 3), ["mist_bell", "shelf_bell"]
	)
	MazeKit.pillar(stage, "crown_gate", Vector3i(-12, RIM, -8), Vector3i(1, 4, 3), ["shelf_bell"])
	stage.mechanisms.warps = [
		MechanismSpecs.WarpSpec.new("shelf_warp", Vector3i(2, MID, 3), "terrace_exit"),
		MechanismSpecs.WarpSpec.new("terrace_exit", Vector3i(-10, RIM, -5)),
	]
	CampaignKit.wish_creature(
		stage, "mist_bunny", Vector3(-2.5, MID, 4.5), Creature.MODEL_WISH, [], "木の実"
	)
	VariantKit.hint(stage, Vector3(7.5, RIM, -9.0), "ring", "F", "鳴っている間だけ、どこかの戸が開く")
