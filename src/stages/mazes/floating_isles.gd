extends RefCounted
## 浮島めぐり（3-3）のソロ配置: 三段に重なった浮き島と、それをつらぬく岩の塔。
## 考え方と解き方は docs/stage-redesign/w3-3-floating-isles.md。
##
## 段: 0 = 下の島（落ちた人を受け止める）、8 = 出発の島、12 = 塔の裏の庭、18 = 上の島と旗。
## 芯は「投げる」が 1 つしかないこと。発射台に貸しているあいだだけ塔の下の戸が開くが、塔の中ほどでは
## 遠くの島の生き物に投げ渡したい。先に生き物へ渡すと、今度は戸を開ける物が無い。

const J := RuleAction.Kind.JUMP
const T := RuleAction.Kind.THROW
const LOW := 0
const MID := 8
const YARD := 12
const TOP := 18
## 塔の中心と太さ
const TOWER := Vector2i(0, -8)
const RADIUS := 8

const GUIDE := "投げるは 1 つだけ。貸したあと、どこから取り戻せるかを考えよう"

var m := SkyKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([J, T]))
	m.grass_from = LOW
	_isles()
	_tower()
	_bell_tunnel()
	_yard()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-3.0, MID, 9.5))
	stage.checkpoints = [
		Vector3(-4.5, MID, 5.5),
		Vector3(-16.5, LOW, -3.5),
		Vector3(0.5, YARD, -18.5),
		Vector3(-4.5, TOP, -29.5)
	]
	stage.clear_condition = ClearCondition.all_of(
		[
			ClearCondition.activate("north_bell"),
			ClearCondition.all_at_goal(AABB(Vector3(15, TOP - 0.1, -29), Vector3(4, 3, 4)))
		]
	)
	stage.target_minutes = 15


# --- 地形 -------------------------------------------------------------------


func _isles() -> void:
	m.isle(0, -5, 19, 20, LOW, 7)
	m.isle(0, 5, 14, 8, MID, 3)
	m.carve(-14, 4, -4, -6, MID, 1)
	# 生き物の島。飛び移れない
	m.isle(-23, -8, 3, 5, MID, 5)
	m.crag(-14, -14, 4, 5, LOW, 4, 1)
	m.crag(4, 13, 4, 3, LOW, 3, 1)


func _tower() -> void:
	m.crag(TOWER.x, TOWER.y, RADIUS, RADIUS, -1, YARD + 4, 0)
	m.crag(TOWER.x + 1, TOWER.y, 5, 5, YARD, YARD + 8, 1)
	m.helix(TOWER.x, TOWER.y, 2.9, 6.2, PI / 2.0, LOW, YARD)
	# 入口は北（出発の島の反対側）。芯をくぐって南の段へ
	m.carve(-1, LOW, -18, 1, LOW + 3, -15)
	m.carve(-1, LOW, -14, 1, LOW + 2, -3)
	# 西の横長の窓: 生き物の島が見える。出発の島からは、石で跳んでも遠すぎる
	m.fill(-8, 9, -9, -7, 10, -7)
	m.fill(-8, 8, -8, -7, 8, -8)
	m.carve(-9, 11, -9, -6, 13, -7)
	# 東の岩棚: 石で跳べば届く
	m.fill(8, 4, -9, 10, 5, -7)
	m.carve(6, 6, -9, 10, 9, -7)


## 出発の島の岩を東西に抜ける、鐘の横穴。床が無いので、玉だけが奥の鐘へ届く。
func _bell_tunnel() -> void:
	m.crag(8, 1, 6, 2, MID, MID + 4, 0)
	m.fill(8, 3, 0, 14, 7, 2)
	m.fill(1, MID, 0, 3, MID + 3, 0)
	m.fill(2, MID, 2, 3, MID + 3, 2)
	m.fill(2, MID + 2, 0, 13, MID + 3, 2)
	m.carve(2, 1, 1, 11, MID + 1, 1)
	m.carve(12, 4, 1, 12, MID, 1)
	m.fill(13, 3, 0, 14, MID + 2, 2)
	m.fill(12, 3, 0, 12, 3, 2)
	# 塔の中から、発射台の置き場をのぞく穴
	m.fill(-1, MID - 1, -2, 3, MID - 1, -1)
	m.carve(0, MID, -3, 2, MID + 2, -1)
	m.carve(1, MID + 1, 0, 1, MID + 1, 0)


func _yard() -> void:
	m.isle(0, -21, 8, 6, YARD, 3)
	# ふち。石が庭から落ちない
	for x in range(-9, 10):
		for z in range(-29, -14):
			var edge := false
			for near: Vector2i in [
				Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)
			]:
				edge = edge or not m.solid(Vector3i(x + near.x, YARD - 1, z + near.y))
			if edge and m.solid(Vector3i(x, YARD - 1, z)):
				m.fill(x, YARD, z, x, YARD, z)
	m.carve(-1, YARD, -18, 1, YARD + 3, -14)
	m.isle(-1, -31, 8, 6, TOP, 5)
	m.isle(17, -27, 4, 4, TOP, 7)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	VariantKit.launcher(stage, "launcher", Vector3i(-6, MID, 3), Vector3i(1, 0, 0))
	CampaignKit.stone(stage, "drop_stone", Vector3i(6, MID, 7))
	CampaignKit.stone(stage, "yard_stone", Vector3i(4, YARD, -20))
	stage.bells = [
		StageDef.BellSpec.new("root_bell", Vector3(12.5, 4, 1.5)),
		StageDef.BellSpec.new("nut_bell", Vector3(-22.5, MID, -10.5)),
		StageDef.BellSpec.new("north_bell", Vector3(-6.5, TOP, -31.5)),
	]
	MazeKit.pillar(stage, "root_door", Vector3i(-1, LOW, -16), Vector3i(3, 4, 1), ["root_bell"])
	var gate := MazeKit.pillar(
		stage, "yard_door", Vector3i(-1, YARD, -15), Vector3i(3, 4, 1), ["nut_bell"]
	)
	gate.mode = MechanismSpecs.DoorMode.LATCH
	var bridge := MazeKit.riser(
		stage, "summit_bridge", Vector3i(7, TOP - 5, -30), Vector3i(7, 5, 3), ["north_bell"]
	)
	bridge.mode = MechanismSpecs.DoorMode.LATCH
	CampaignKit.wish_creature(
		stage, "isle_creature", Vector3(-22.5, MID, -6.5), Creature.MODEL_WISH, [], "木の実"
	)
