extends RefCounted
## 鐘の谷（2-1）のソロ配置: 深い谷と、谷に渡る岩の橋・谷底の鐘つき塔（docs/stage-redesign/w2-1-bell-valley.md）。
##
## 段: 0 = 谷底、8 = 中腹の棚と岩の橋、10 = 東の高い棚、16 = 尾根と旗の張り出し。
## 鐘が西の岩戸を開け（保持）、中腹を回って東の尾根へ。踏み台にした石が、そのまま最後の橋の重しになる。

const MID := 8
const LEDGE := 10
const RIDGE := 16

const GUIDE := "使い終わった物にも、もう一つ役がないか考える"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP]))
	m.grass_from = MID
	_gorge()
	_bell_bay()
	_west_side()
	_east_side()
	_flag()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, 0, 21.5))
	stage.checkpoints = [
		Vector3(5.5, 0, -25.5), Vector3(-8.5, MID, -10.5), Vector3(10.5, RIDGE, 6.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-7, RIDGE - 0.1, 0), Vector3(5, 3, 4)), {}, ["valley_bell"]
	)
	stage.target_minutes = 8


# --- 地形 -------------------------------------------------------------------


## 南北の深い谷と、両側の山。
func _gorge() -> void:
	m.fill(-24, -1, -41, 24, RIDGE - 1, 9, "rock")
	# 尾根の岩の盛り上がり（西の尾根は旗のうしろの壁。どこからも登れない）
	m.fill(-20, RIDGE, -26, -9, RIDGE + 1, 6, "rock")
	m.fill(-18, RIDGE + 2, -22, -12, RIDGE + 3, -2, "rock")
	m.fill(16, RIDGE, -36, 21, RIDGE + 2, 2, "rock")
	m.mound(12, -31, 4, 5, RIDGE)
	m.crumble(-24, -41, 24, 15, 7, 5)
	m.fill(-10, -1, 9, 10, -1, 24, "grass")
	m.carve(-4, 0, -36, 4, 40, 9)
	# まっすぐな廊下に見せない: 壁の張り出しと、崩れた岩
	m.fill(-4, 0, -14, -3, 5, -10, "rock")
	m.fill(3, 0, -9, 4, 8, -4, "rock")
	m.fill(2, 0, -7, 2, 2, -5, "rock")
	m.fill(-4, 0, -4, -2, 1, -3, "rock")
	m.fill(1, 0, -16, 4, 0, -14, "rock")
	m.fill(3, 1, -16, 4, 1, -15, "rock")
	# 谷の口は広く、足もとに岩が転がる
	m.carve(-7, 0, 5, 7, 40, 9)
	m.fill(-10, 0, 9, -7, 3, 13, "rock")
	m.fill(-10, 0, 14, -9, 1, 17, "rock")
	m.fill(8, 0, 9, 10, 2, 12, "rock")
	m.fill(9, 0, 13, 10, 0, 19, "rock")


## 谷の奥の広い所と、鐘つき塔。
func _bell_bay() -> void:
	m.carve(-7, 0, -35, 7, 40, -24)
	m.carve(-8, 0, -33, 8, 40, -26)
	m.fill(-2, 0, -33, 2, 3, -27, "rock")
	for i in 3:
		m.fill(3, 0, -28 - i * 2, 4, i, -27 - i * 2, "rock")
	for x: int in [-2, 2]:
		for z: int in [-32, -28]:
			m.fill(x, 4, z, x, 7, z, "rock")
	m.fill(-3, 8, -33, 3, 8, -27, "rock")
	m.fill(-2, 9, -32, 2, 9, -28, "rock")
	m.fill(-1, 10, -31, 1, 11, -29, "rock")


## 岩戸の奥の階段（窓が一つ）と、谷を見おろす西の棚。
func _west_side() -> void:
	m.carve(-11, 0, -31, -9, 3, -29)
	m.carve(-17, 0, -32, -12, 4, -28)
	m.stairs(Vector2i(-17, -27), Vector2i(0, 1), 3, 0, MID)
	m.carve(-14, 3, -23, -5, 5, -21)
	m.carve(-17, MID, -11, -5, 40, -9)
	m.carve(-12, MID, -23, -5, 40, -9)
	m.carve(-14, MID, -17, -13, MID + 4, -14)
	# 谷に渡る岩の橋
	m.fill(-4, MID - 2, -20, 4, MID - 1, -18, "rock")
	m.fill(-4, MID - 4, -20, -3, MID - 3, -18, "rock")
	m.fill(3, MID - 4, -20, 4, MID - 3, -18, "rock")


## 東の棚（段は 2。踏み台が要る）と、尾根への階段。
func _east_side() -> void:
	m.carve(5, MID, -22, 12, 40, -13)
	m.carve(5, LEDGE, -12, 16, 40, -8)
	m.carve(5, LEDGE + 2, -7, 12, 40, -7)
	m.carve(8, LEDGE, -7, 8, 40, -7)
	# 谷側の低い縁。押し間違えた石が谷底へ落ちるのを止める
	m.fill(5, MID, -17, 5, MID, -13, "rock")
	m.fill(5, MID, -22, 5, MID, -21, "rock")
	m.fill(5, LEDGE, -12, 5, LEDGE, -8, "rock")
	m.stairs(Vector2i(13, -7), Vector2i(0, 1), 3, LEDGE, RIDGE)
	m.carve(9, RIDGE, 5, 15, 40, 8)
	m.carve(9, RIDGE, -5, 12, 40, 8)


## 谷の上へ張り出した旗。東の尾根からは 9 マス離れている。
func _flag() -> void:
	m.carve(-8, RIDGE, -1, -3, 40, 4)
	m.fill(-8, RIDGE - 3, -1, -2, RIDGE - 1, 4, "rock")
	m.fill(-8, RIDGE - 5, 0, -4, RIDGE - 4, 3, "rock")
	m.carve(5, LEDGE + 2, -6, 8, 40, 9)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	stage.bells = [StageDef.BellSpec.new("valley_bell", Vector3(0.5, 4, -29.5))]
	var gate := MazeKit.pillar(
		stage, "bell_gate", Vector3i(-11, 0, -31), Vector3i(3, 4, 3), ["valley_bell"]
	)
	gate.mode = MechanismSpecs.DoorMode.LATCH
	VariantKit.plate(stage, "ledge_plate", Vector3i(8, LEDGE, -7))
	m.socket(
		MazeKit.riser(
			stage, "flag_span", Vector3i(-1, 0, 0), Vector3i(10, RIDGE, 3), ["ledge_plate"]
		)
	)
	CampaignKit.stone(stage, "step_stone", Vector3i(8, MID, -16))
	VariantKit.hint(stage, Vector3(8.5, MID, -15.5), "push", "左クリック", "石に動く力を貸す")
