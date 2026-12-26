extends RefCounted
## 流れる川（7-1）のソロ配置: 大きな滝の前と裏と上を通る、馬蹄形の谷。
## 考え方と解き方は docs/stage-redesign/w6-4-w6-river-run.md。
##
## 芯: 流れには逆らえないので、どの列に入ったかで行き先が決まる。筏は、滝の裏の岩棚へ上がる段にも、
## 流れの終わりの板に載せる重しにもなる。
##
## 段: 0 = 滝つぼと岸、5 = 滝の裏を東へ流れる川、7 = 川の中の岩棚と旗の岩、12 = 滝の上の泉。

const V := RuleAction.Kind.SWIM
const F := RuleAction.Kind.FLOAT
const RIVER := 5
const LEDGE := 7
const TOP := 12
const EAST := Vector3i(1, 0, 0)
const SOUTH := Vector3i(0, 0, 1)

const GUIDE := "流れには逆らえない。どの列に入れると、どこまで行くだろう"

var m := VolcanoKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_valley()
	_west_way()
	_behind_the_fall()
	_east_gorge()
	_spring()
	_waters(stage)
	_flag_rock()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-6.0, 0, 20.5))
	stage.checkpoints = [Vector3(-18.5, RIVER, -13.5), Vector3(25.5, TOP, -29.5)]
	stage.clear_condition = ClearCondition.all_at_goal(
		AABB(Vector3(-2, LEDGE - 1.1, 0), Vector3(4, 3, 3))
	)
	VariantKit.support(stage, ["gorge_plate"], "流れの終わりの板に重しを載せる")
	stage.target_minutes = 14


# --- 地形 -------------------------------------------------------------------


## 滝を抱く馬蹄形の山と、南の草の岸。
func _valley() -> void:
	m.fill(-28, -4, -34, 28, TOP - 1, -14)
	m.fill(-28, -4, -13, -14, TOP - 1, 4)
	m.fill(14, -4, -13, 28, TOP - 1, 4)
	m.crumble(-28, -4, 28, 4, 7, 3, 3)
	m.fill(-14, -4, -14, -14, TOP - 1, -4)
	m.fill(14, -4, -14, 16, TOP - 1, -3)
	m.fill(17, -4, -34, 28, TOP - 1, -4)
	m.fill(-28, -4, -33, 16, TOP - 1, -14)
	# 南の岸。角を落として、滝つぼを囲む
	m.fill(-13, -3, 9, 13, -1, 23, "grass")
	m.fill(-15, -3, 13, 17, -1, 20, "grass")
	m.mound(-11, 17, 3, 4, 0)
	m.mound(15, 14, 2, 3, 0)
	# 西の岸の小さな浜。滝つぼを泳がないと着けない
	m.fill(-19, -3, -3, -14, -1, 5, "grass")
	m.fill(-27, -4, -3, -20, 5, 6)
	m.mound(-23, 3, 3, 4, 3)
	# 山の上の峰。輪かくを平らな箱に見せない
	m.mound(-22, -27, 5, 7, TOP)
	m.mound(-17, -29, 3, 5, TOP)
	m.mound(21, -33, 2, 3, TOP)
	m.fill(-14, TOP, -34, 18, TOP + 1, -33)
	m.fill(-6, TOP + 2, -34, 9, TOP + 3, -33)
	m.fill(-2, TOP + 4, -34, 5, TOP + 5, -33)
	m.skirt(Vector4i(-28, -34, 28, 3), 6, 11, -1, -4, false)
	m.mound(-6, 14, 1, 2, 0)
	m.fill(5, 0, 18, 12, 0, 23, "grass")
	m.fill(9, 1, 20, 12, 1, 23, "grass")


## 西の浜から岩の中を上がって、川の始まりの棚へ。
func _west_way() -> void:
	m.carve(-26, 0, -2, -17, 4, 0)
	m.carve(-19, 0, -3, -14, MazeKit.SKY, 2)
	for i in RIVER:
		m.step(-26, -4 - i * 2, -24, -3 - i * 2, i + 1, 0, 5)
	# 棚は空の下。川上の岩の口から水が湧く
	m.carve(-27, RIVER, -17, -13, MazeKit.SKY, -13)
	m.carve(-20, RIVER, -22, -13, MazeKit.SKY, -18)
	m.fill(-14, 0, -13, -13, RIVER, -13)
	m.fill(-27, RIVER, -13, -24, RIVER + 5, -12)
	m.carve(-26, RIVER, -15, -24, RIVER + 4, -12)


## 滝の裏: 川の通る洞くつと、滝へ開いた窓のある岩棚。
func _behind_the_fall() -> void:
	m.carve(-12, RIVER, -22, 20, RIVER + 4, -18)
	m.carve(-8, LEDGE, -17, 7, LEDGE + 2, -14)
	m.fill(-12, 0, -17, 13, LEDGE - 1, -14)
	# 窓の間の柱
	for x: int in [-8, 7]:
		m.fill(x, LEDGE, -14, x, LEDGE + 2, -14)
	# 岩棚の真下の、もう 1 つの裏道。西の浜から、滝を裏から見上げて東の水路へ
	m.carve(-17, 0, -16, -14, 3, -4)
	m.carve(-14, 0, -16, 14, 3, -14)
	m.carve(14, 0, -14, 16, 3, -9)
	for x: int in [-9, -3, 4, 9]:
		m.fill(x, 0, -14, x + 1, 3, -14)
	# 天井の穴。上の泉の岸から岩棚へ飛び降りる
	m.carve(-6, LEDGE + 3, -16, -5, TOP - 1, -15)


## 川の終わりの滝が落ちる東の谷。岸の段は、谷を見下ろしながら山の上へ続く。
func _east_gorge() -> void:
	m.carve(21, 0, -22, 25, MazeKit.SKY, -4)
	m.carve(14, 0, -8, 20, 4, -5)
	m.carve(26, 0, -9, 28, MazeKit.SKY, -4)
	for i in TOP:
		var z := -10 - i * 2 if i < 10 else -30
		if i < 10:
			m.fill(26, -4, z - 1, 28, i, z)
			m.carve(26, i + 1, z - 1, 28, MazeKit.SKY, z)
	m.fill(26, -4, -31, 28, 10, -30)
	m.carve(26, 11, -31, 28, MazeKit.SKY, -30)
	m.fill(23, -4, -31, 25, TOP - 1, -28)
	m.carve(23, TOP, -31, 25, MazeKit.SKY, -28)


## 滝の上: 泉と、岩の峰にはさまれた浅い流れ。岸の道は途中の岩でふさがり、泉を泳いで回る。
func _spring() -> void:
	m.carve(-14, TOP, -31, 22, MazeKit.SKY, -14)
	m.fill(9, TOP, -24, 13, TOP + 4, -14)
	m.fill(10, TOP + 5, -23, 12, TOP + 6, -16)
	m.fill(-14, TOP, -24, -12, TOP + 2, -14)
	# 浅い流れの底と、その縁
	m.carve(-7, TOP - 1, -24, 6, TOP - 1, -14)
	m.fill(-2, TOP - 1, -18, -1, TOP, -16)
	m.fill(4, TOP - 1, -21, 5, TOP - 1, -20)


func _waters(stage: StageDef) -> void:
	# 滝つぼ。旗の岩のまわりを囲む
	m.pool(stage, -13, -13, 13, -5, 0)
	m.pool(stage, -13, -4, -5, 5, 0)
	m.pool(stage, 5, -4, 13, 5, 0)
	m.pool(stage, -13, 6, 13, 8, 0)
	# 滝の裏の川。始まりだけ流れが無い
	m.pool(stage, -20, -22, -13, -18, RIVER)
	m.pool(stage, -12, -22, 5, -18, RIVER, EAST)
	m.pool(stage, 6, -22, 7, -21, RIVER, EAST)
	m.pool(stage, 8, -22, 20, -18, RIVER, EAST)
	m.fill(6, 0, -20, 7, LEDGE - 1, -18)
	# 東の谷と、滝つぼへ戻る低い洞くつ
	m.pool(stage, 21, -22, 25, -13, 0, SOUTH)
	m.fill(21, -4, -12, 21, 0, -11)
	m.pool(stage, 22, -12, 25, -11, 0)
	m.pool(stage, 21, -10, 25, -4, 0)
	m.pool(stage, 14, -8, 20, -5, 0)
	# 滝の上の泉
	m.pool(stage, -13, -31, 14, -25, TOP)
	# 滝つぼの角を欠いて、丸い岸に見せる
	for rock: Array in [[-12, -12, 1, 3], [12, -12, 1, 2], [-13, 8, 2, 3], [13, 8, 3, 4]]:
		m.column(rock[0], rock[1], rock[2], 0, rock[3])
	var falls := stage.nature
	falls.add_fall(Vector3(0.0, TOP - 0.25, -13.0), 14.0, -0.2, SOUTH, 11.0)
	falls.add_fall(Vector3(21.0, RIVER - 0.22, -19.5), 5.0, -0.2, EAST)
	falls.add_fall(Vector3(-20.0, RIVER + 3.5, -19.5), 3.0, RIVER - 0.2, EAST)
	falls.add_fall(Vector3(-13.0, 7.5, -8.0), 2.0, -0.2, EAST)


## 滝つぼの真ん中の旗の岩。滝の裏の岩棚と同じ高さ。
func _flag_rock() -> void:
	m.fill(-4, -4, -4, 4, -1, 5)
	m.column(0, 0, 3, 0, LEDGE - 1)
	m.column(0, 1, 4, LEDGE - 2, LEDGE)
	m.fill(-1, 0, -5, 1, LEDGE - 1, -4)
	m.fill(-4, LEDGE + 1, 2, -3, LEDGE + 1, 4)
	m.carve(-1, LEDGE, -4, 1, MazeKit.SKY, -1)
	m.carve(-2, LEDGE - 1, 0, 1, MazeKit.SKY, 2)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.item(stage, V, Vector3(4.5, 0, 12.5), RuleVessel.Part.NONE, "足ひれ")
	var raft := CampaignKit.stone(stage, "raft", Vector3i(-16, RIVER, -15))
	raft.color = StageParts.RAFT_COLOR
	raft.tokens.append(StageDef.TokenSpec.new(F))
	VariantKit.plate(stage, "gorge_plate", Vector3i(21, -1, -13))
	# 滝つぼから立ち上がる 3 本の岩。沈んでいる間は底の見えない深さにある
	for i in 3:
		MazeKit.riser(
			stage,
			"step_%d" % i,
			Vector3i(-1 if i != 1 else 0, -14, -12 + i * 3),
			Vector3i(2, 14 + LEDGE, 2),
			["gorge_plate"]
		)
	VariantKit.hint(stage, Vector3(4.5, 0, 12.5), "swim", "F", "足ひれを拾うと、水に浮いて進める")
	VariantKit.hint(stage, Vector3(-16.5, RIVER, -14.5), "push", "W", "筏は水に押し出せる")
