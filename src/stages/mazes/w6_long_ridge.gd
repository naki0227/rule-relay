extends RefCounted
## 長い尾根（7-2）のソロ配置: 溶岩の川に沿って北へのびる、竜の背のような尾根。
## 考え方と解き方は docs/stage-redesign/w6-5-w6-long-ridge.md。
##
## 芯: 風船は 1 つ。自分が持てば滑空、石に貸せば溶岩に浮く舟。舟は、着いた先で踏み台にもなる。
##
## 段: 0 = 川の岸と北の島、5 = 尾根の中の回廊と旗の棚、8 = 尾根の背、14 = 尾根の頂。

const F := RuleAction.Kind.FLOAT
const H := RuleAction.Kind.HEAVY
const HALL := 5
const BACK := 8
const PEAK := 14
const NORTH := Vector3i(0, 0, -1)

const GUIDE := "風船は 1 つ。自分に使うか、石に使うか"

var m := VolcanoKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_start()
	_spine()
	_inside()
	_west_foot()
	_north_isle()
	_east_rocks()
	_lava(stage)
	_things(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(3.0, 0, 31.5))
	stage.checkpoints = [Vector3(-3.5, 0, 16.5), Vector3(0.5, BACK, 2.5), Vector3(5.5, 0, -28.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(9, HALL - 1.1, -34), Vector3(4, 3, 2)), {}, ["ridge_bell"]
	)
	stage.target_minutes = 16


# --- 地形 -------------------------------------------------------------------


## 南の岸。溶岩の溜まりで、浮く石を安全に試してから尾根へ入る。
func _start() -> void:
	m.fill(-9, -4, 24, 8, -1, 33)
	m.fill(-11, -4, 26, 11, -1, 31)
	m.fill(-12, -4, 14, 10, -1, 23)
	m.fill(-12, 0, 18, -8, 3, 25)
	m.fill(-12, 4, 18, -10, 5, 22)
	m.fill(7, 0, 18, 10, 2, 25)
	m.mound(-8, 30, 2, 3, 0)


## 尾根の背。北へ行くほど高く、横腹は段になって崩れる。
func _spine() -> void:
	m.fill(-13, -4, -24, 7, -1, 14)
	m.fill(-7, 0, -24, 7, BACK - 1, 13)
	m.fill(-9, 0, -20, -8, BACK - 3, 10)
	m.fill(-7, BACK, -24, 7, PEAK - 1, -12)
	m.fill(-5, PEAK, -22, 4, PEAK, -13)
	# 背びれのような岩。背の道の西の縁に並ぶ
	for i in 4:
		m.fill(-7, BACK, 10 - i * 5, -6, BACK + 1 + i, 12 - i * 5)
	m.mound(-3, -20, 2, 4, PEAK + 1)
	m.fill(-9, BACK - 3, -22, -8, PEAK - 4, -14)
	m.fill(5, 0, 8, 7, 5, 13)
	m.carve(6, 6, 7, 7, MazeKit.SKY, 13)
	m.carve(-7, 6, 11, -5, MazeKit.SKY, 13)


## 尾根の中: 南の口から川の船着き場と西のふもとへ抜ける洞くつ、5 の回廊、背へ出る段。
func _inside() -> void:
	m.carve(-2, 0, 3, 1, 3, 13)
	m.carve(-3, 0, -2, 1, 5, 2)
	m.carve(2, 0, -2, 7, 4, 2)
	m.carve(-13, 0, -1, -4, 3, 1)
	# 回廊。東の窓から溶岩の川が真下に見える
	m.carve(-13, HALL, -16, 7, HALL + 3, -14)
	m.carve(4, HALL, -14, 6, HALL + 3, -13)
	m.fill(7, HALL, -15, 7, HALL, -15)
	for i in 3:
		m.step(4, -12 + i * 2, 6, -11 + i * 2, HALL + 1 + i, 0, 9)


## 西のふもと。川とは反対側の、島から戻る道と、回廊へ上がる段。
func _west_foot() -> void:
	m.fill(-13, -4, -30, -10, -1, 4)
	m.carve(-13, 0, -24, -10, MazeKit.SKY, 3)
	for i in HALL:
		m.fill(-13, 0, -4 - i * 2, -10, i, -3 - i * 2)
	m.fill(-13, 0, -16, -10, HALL - 1, -13)
	# 島から帰ってきた側にも、回廊へ上がる段
	for i in HALL - 1:
		m.fill(-12, 0, -17 - i, -10, HALL - 2 - i, -17 - i)
	m.carve(-9, HALL, -16, -8, HALL + 4, -14)
	m.fill(-13, 0, 4, -10, 4, 13)
	m.fill(-13, 5, 6, -11, 6, 11)
	m.skirt(Vector4i(-13, -30, 7, 14), 5, 1, -2)
	m.carve(8, 0, -36, 14, 2, 13)


## 北の島と、旗の岩。島から西へは、飛び降りて帰る一方通行の棚。
func _north_isle() -> void:
	m.fill(3, -4, -36, 17, -1, -27)
	m.fill(5, 0, -36, 15, HALL - 1, -31)
	m.fill(4, 0, -36, 6, HALL + 3, -33)
	m.fill(13, 0, -36, 17, HALL + 5, -34)
	m.fill(6, HALL, -36, 14, HALL + 3, -35)
	m.fill(14, 0, -33, 15, HALL + 1, -31)
	# 旗の後ろの高い岩と、そこから落ちる溶岩。出発点から川の上に見える目印
	m.fill(6, HALL + 4, -36, 15, 19, -36)
	m.fill(7, 20, -36, 14, 27, -36)
	m.fill(8, 28, -36, 13, 28, -36)
	m.carve(9, HALL - 1, -34, 12, HALL - 1, -33)
	# 川の終わりの、乾いた溝。流れ着いた石はここに乗り上げるので、風船を取り返せる
	m.carve(8, -1, -30, 10, -1, -27)
	m.fill(-6, -4, -31, 2, -1, -27)
	for i in 3:
		m.fill(-1 - i * 2, 0, -31, 0 - i * 2, i, -27)
	m.fill(-13, -4, -31, -6, 2, -27)
	m.fill(-13, 3, -31, -9, 5, -31)


## 東の岸の岩。川をまたぐ岩の橋の足と、鐘の岩。
func _east_rocks() -> void:
	m.fill(14, -4, -24, 17, -1, 5)
	for spot: Array in [[15, 3, 2, 6], [16, -2, 1, 3], [17, -21, 1, 3], [16, -24, 1, 1]]:
		m.column(spot[0], spot[1], spot[2], 0, spot[3])
	m.fill(14, 0, -6, 17, 1, 1)
	# 背の道から東の岩へ渡る橋
	m.fill(7, BACK - 2, -5, 14, BACK - 1, -3)
	m.fill(14, 0, -7, 18, BACK - 1, -2)
	m.fill(17, BACK, -7, 18, BACK + 1, -5)
	# 鐘の岩。てっぺん（4）から、低い棚（1）まで巻いて下りる
	m.fill(13, -4, -18, 19, 0, -11)
	m.fill(16, 1, -18, 19, 3, -12)
	m.fill(15, 1, -12, 15, 1, -11)
	m.fill(16, 1, -11, 17, 2, -11)
	m.fill(18, 1, -11, 19, 3, -11)
	m.fill(18, 4, -18, 19, 6, -17)


func _lava(stage: StageDef) -> void:
	# はじめの溜まり（幅 5）
	m.hazard(stage, Vector3i(-7, -2, 19), Vector3i(6, -1, 23), &"lava")
	# 川と、島の前の湖
	m.hazard(stage, Vector3i(8, -2, -10), Vector3i(13, -1, 7), &"lava", NORTH)
	m.hazard(stage, Vector3i(8, -2, -18), Vector3i(12, -1, -11), &"lava", NORTH)
	m.hazard(stage, Vector3i(8, -2, -26), Vector3i(13, -1, -19), &"lava", NORTH)
	# 舟の行く手の岩。乗ったまま、石を東か西へ寄せてよける
	m.fill(8, -2, -8, 10, 1, -7)
	m.fill(11, -2, -21, 13, 2, -20)
	m.fill(12, -2, -19, 13, 0, -19)
	VolcanoKit.lava_fall(stage, Vector3(-7.8, 4.0, 21.0), 3.0, -0.2, Vector3i(1, 0, 0), 3.0)
	# 尾根の頂から背へ落ちる溶岩。出発点の正面に見える
	m.hazard(stage, Vector3i(-5, BACK - 2, -11), Vector3i(-2, BACK - 1, -10), &"lava")
	VolcanoKit.lava_fall(
		stage, Vector3(-3.0, PEAK + 0.85, -10.9), 4.0, BACK - 0.2, Vector3i(0, 0, 1), 2.0
	)
	VolcanoKit.lava_fall(stage, Vector3(10.5, 27.6, -34.9), 6.4, HALL + 3.9, Vector3i(0, 0, 1))
	VolcanoKit.lava_fall(stage, Vector3(11.0, 6.0, 7.6), 5.0, -0.2, NORTH, 3.0)
	VolcanoKit.lava_fall(stage, Vector3(4.6, HALL + 4.0, -32.0), 3.0, -3.0, Vector3i(-1, 0, 0), 2.0)
	VolcanoKit.lava_fall(stage, Vector3(-13.0, 6.8, 8.0), 4.0, -3.0, Vector3i(-1, 0, 0), 2.0)


# --- 仕掛け -------------------------------------------------------------------


func _things(stage: StageDef) -> void:
	# 川の始まりの、溶岩の湧く岩
	m.fill(8, -4, 8, 13, 5, 12)
	m.fill(9, 6, 10, 12, 6, 12)
	CampaignKit.item(stage, F, Vector3(0.5, 0, 27.5), RuleVessel.Part.NONE, "風船")
	CampaignKit.stone(stage, "pond_stone", Vector3i(-1, 0, 25))
	# 岸の石は、おもりが付いたまま。風船を貸しても打ち消し合って沈む
	var anchor := CampaignKit.stone(stage, "river_stone", Vector3i(6, 0, 0))
	anchor.tokens.append(StageDef.TokenSpec.new(H))
	CampaignKit.stone(stage, "back_stone", Vector3i(0, BACK, -9))
	stage.bells = [StageDef.BellSpec.new("ridge_bell", Vector3(14.5, 1, -14.5))]
	VariantKit.hint(stage, Vector3(-0.5, 0, 26.5), "lend", "左クリック", "風船を貸した石は、溶岩にも浮く")
