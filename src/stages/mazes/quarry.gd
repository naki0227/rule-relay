extends RefCounted
## 採石場（1-6）のソロ配置（協力の配置は quarry_coop.gd）: 岩山の中と外を行き来する立体迷路（2026-12-22 本人「立体迷路みたいに」
## 「もっと広く」「HumanFallFlat みたいに広いステージ」）。考え方は docs/stage-redesign/quarry-maze.md。
##
## 芯になる仕掛けは「岩の柱」。上がっている間は上の段の橋で、下の通路の壁。板に重しを載せると沈んで、
## 下が通れるかわりに上が切れる。広間の石は 1 つなので、東西の柱を好きなようには保てない。
##
## 段: 0 = 広間・東西の部屋、8 = テラス、10〜14 = 塔。石に乗って跳ね、昇りながら自分も跳ぶと足もとが
## 6.94 m まで上がる（2026-12-22 に測った）ので、テラスはそれより 1 m 高くしてある。

const COOP := true
const CoopLayout := preload("res://src/stages/mazes/quarry_coop.gd")
const J := RuleAction.Kind.JUMP
const TERRACE := 8
const RIM := 12

const GUIDE := "重しを置いたときと、どけたときで、通れる所を見比べる"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	if VariantKit.coop(stage):
		CoopLayout.build(stage)
	else:
		new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves())
	m.grass_from = TERRACE
	_mountain()
	_ground_floor()
	_terraces()
	_cliff_walk()
	_tower()
	_pillars(stage)
	_stones(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, 0, 15.5))
	stage.checkpoints = [
		Vector3(0.5, 0, -7.5), Vector3(5.5, TERRACE, 0.5), Vector3(11.5, TERRACE, -19.5)
	]
	stage.clear_condition = ClearCondition.all_at_goal(
		AABB(Vector3(-2, 12.9, -19), Vector3(5, 3, 3))
	)
	stage.target_minutes = 15


# --- 地形 -------------------------------------------------------------------


## 前庭と、詰まった岩山。
func _mountain() -> void:
	m.fill(-14, -1, 5, 14, -1, 18, "grass")
	m.fill(-22, -1, -39, 22, RIM - 1, 4, "rock")
	# 塔のまわりは高く、角は段にして、箱ではなく山に見せる
	m.fill(-7, RIM, -36, 14, RIM + 1, -28, "rock")
	m.fill(-4, RIM + 2, -35, 10, RIM + 3, -31, "rock")
	m.fill(-12, 0, 7, -10, 1, 9, "rock")
	m.fill(10, 0, 9, 12, 2, 11, "rock")
	# 正面の壁ぎわの岩棚。1 枚の平らな壁に見せない（石でも登れない高さ）
	m.fill(-15, 0, 5, -9, 6, 6, "rock")
	m.fill(-8, 0, 5, -5, 9, 5, "rock")
	m.fill(5, 0, 5, 11, 7, 5, "rock")
	m.fill(12, 0, 5, 14, 4, 8, "rock")
	m.fill(-3, 5, 5, 3, 5, 5, "rock")
	# 登れない岩の盛り上がりと、斜めに欠けた南西の角。輪かくを四角い箱に見せない
	m.mound(-17, -35, 4, 5, RIM)
	m.mound(18, -33, 3, 4, RIM)
	m.mound(-18, -4, 3, 3, RIM)
	m.mound(20, -13, 1, 2, RIM)
	for i in 7:
		m.carve(-22, 0, i - 2, -16 - (6 - i), RIM, i - 2)


func _ground_floor() -> void:
	m.carve(-2, 0, -5, 2, 3, 4)  # 前庭からの入口
	m.carve(-7, 0, -20, 7, 30, -6)  # 空の見える広間
	# 北の洞くつ。東の奥に跳ぶ力、西は行き止まり
	m.carve(-1, 0, -30, 1, 3, -21)
	m.carve(-6, 0, -33, 6, 3, -31)
	m.carve(5, 0, -36, 8, 3, -31)
	# 東西の柱の通り道（上も開いている）と、その先の部屋
	for side: int in [-1, 1]:
		_carve_side(side, 8, 0, -16, 14, 30, -11)
		_carve_side(side, 15, 0, -20, 21, 30, -6)
		# 板は 1 マスのくぼみの奥。入れた向きのままでは石が出てこない
		_carve_side(side, 8, 0, -18, 8, 1, -18)
	# テラスの下を通る、南西の細い門
	m.carve(-14, 0, -9, -8, 3, -7)
	# 部屋の外側の壁に沿って上がり、途中から岩の中へ入る階段。西は北へ、東は南へ
	for i in TERRACE - 1:
		m.step(-21, -15 - i * 2, -19, -14 - i * 2, i + 1)
		m.step(19, -13 + i * 2, 21, -12 + i * 2, i + 1)
	m.step(-21, -30, -15, -28, TERRACE)
	m.step(19, 1, 21, 4, TERRACE)


func _terraces() -> void:
	m.carve(-14, TERRACE, -29, -8, 30, -17)  # 北西
	m.carve(8, TERRACE, -27, 14, 30, -17)  # 北東
	# 南: 広間を囲む大きなテラス。広間側の低い縁は、石が落ちるのを止める
	m.carve(-13, TERRACE, -5, 13, 30, 3)
	m.carve(-13, TERRACE, -10, -8, 30, -6)
	m.carve(8, TERRACE, -10, 13, 30, -6)
	m.fill(-7, TERRACE, -5, 7, TERRACE, -5, "rock")
	# 石の溝と庇。石は板までの溝から出ず、庇の下なので、乗って山の上へは跳べない
	m.fill(-5, TERRACE, -2, 1, TERRACE, 3, "rock")
	m.carve(-3, TERRACE, -1, 0, TERRACE, -1)
	m.carve(-3, TERRACE, 0, -3, TERRACE, 2)
	m.fill(-6, TERRACE + 4, -3, 2, TERRACE + 4, 3, "rock")


## 東の階段の上から、山の外を北へ回って西の部屋の上まで。
func _cliff_walk() -> void:
	m.carve(19, TERRACE, 3, 22, 30, 4)
	m.fill(23, TERRACE - 2, -6, 25, TERRACE - 1, 4, "rock")
	m.fill(23, TERRACE - 2, -20, 25, TERRACE - 1, -9, "rock")  # 2 マスの切れ目
	m.fill(23, TERRACE - 1, -23, 25, TERRACE, -21, "rock")
	m.fill(23, TERRACE - 2, -42, 25, TERRACE - 1, -26, "rock")
	m.fill(8, TERRACE - 2, -42, 22, TERRACE - 1, -40, "rock")
	m.fill(-5, TERRACE - 2, -42, 5, TERRACE - 1, -40, "rock")
	m.fill(-25, TERRACE - 2, -42, -8, TERRACE - 1, -40, "rock")
	m.fill(-25, TERRACE - 2, -39, -23, TERRACE - 1, -14, "rock")
	m.carve(-22, TERRACE, -16, -22, 30, -14)  # 西の部屋を見おろす窓。飛び降りるだけ


## 北東のテラスから、岩の中を西へ折り返して、広間の真上の旗へ。
func _tower() -> void:
	m.carve(3, 10, -27, 7, 30, -25)
	m.carve(0, 11, -27, 2, 30, -25)
	m.carve(-3, 12, -27, -1, 30, -25)
	m.fill(-6, 12, -27, -4, 13, -25, "rock")
	m.fill(-6, 12, -24, 2, 13, -21, "rock")
	m.fill(-3, 12, -20, 3, 13, -15, "rock")
	m.carve(-2, 13, -19, 2, 13, -17)


# --- 仕掛け -------------------------------------------------------------------


func _pillars(stage: StageDef) -> void:
	MazeKit.pillar(
		stage, "west_pillar", Vector3i(-12, 0, -16), Vector3i(3, TERRACE, 6), ["west_plate"]
	)
	MazeKit.pillar(
		stage, "east_pillar", Vector3i(10, 0, -16), Vector3i(3, TERRACE, 6), ["east_plate"]
	)
	MazeKit.pillar(stage, "low_gate", Vector3i(-11, 0, -9), Vector3i(1, 4, 3), ["terrace_plate"])
	VariantKit.plate(stage, "west_plate", Vector3i(-8, 0, -18))
	VariantKit.plate(stage, "east_plate", Vector3i(8, 0, -18))
	VariantKit.plate(stage, "terrace_plate", Vector3i(-3, TERRACE - 1, 2))
	m.carve(-3, TERRACE - 1, 2, -3, TERRACE - 1, 2)


func _stones(stage: StageDef) -> void:
	CampaignKit.stone(stage, "hall_stone", Vector3i(0, 0, -11))
	CampaignKit.stone(stage, "terrace_stone", Vector3i(0, TERRACE, -1))
	MazeKit.post(stage, "quarry_jump", Vector3i(7, 0, -35), J)
	m.lift(stage, "tower_lift", 8, -26, TERRACE)
	m.lift(stage, "flag_lift", -3, -26, RIM)


## 東西対称に掘る（side = -1 なら西）。
func _carve_side(side: int, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	m.carve(mini(x0 * side, x1 * side), y0, z0, maxi(x0 * side, x1 * side), y1, z1)
