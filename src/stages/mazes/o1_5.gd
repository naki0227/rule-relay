extends RefCounted
## 大からくり（O1-5）のソロ配置: 直径 40 を超える歯車が 1 枚、空に立っている。輪の内がわと軸を歩く。
## 考え方と解き方は docs/stage-redesign/o1-5-o1-5.md。
##
## 芯: 発射台は 1 台で、鐘は 2 つ。発射台を溝にそって動かすと、鳴る鐘＝開く戸が替わる。軸の戸は、
## 東の皿の重さ・北の鐘・西のレバーの 3 つがそろっているあいだだけ開く。
##
## 段: 8 = 輪の底、14 = 東西の小部屋、25 = 軸と出発の見晴らし台。

const BASE := 8
const ROOM := 14
const AXLE := 25
const RADIUS := 21
const TOWER := Vector2i(13, 15)

const GUIDE := "発射台がどの鐘を向いているかで、開く戸が替わる"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, [RuleAction.Kind.FORWARD, RuleAction.Kind.LEFT, RuleAction.Kind.JUMP])
	_great_wheel()
	_axle()
	_bottom()
	_west_room()
	_east_room()
	_tower_and_deck()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(2.5, AXLE, 19.5))
	stage.checkpoints = [Vector3(-2.5, BASE, 9.5), Vector3(13.5, AXLE, 4.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-15, AXLE - 0.1, -2), Vector3(4, 3, 5)),
		{"elder": AABB(Vector3(3, AXLE + 2.5, -6), Vector3(2, 2, 2))}
	)
	stage.target_minutes = 35


# --- 地形 -------------------------------------------------------------------


## 立っている大歯車。輪の内がわは、底から左右へゆるく登っていく。
func _great_wheel() -> void:
	m.wheel(Vector3i(0, AXLE, -3), RADIUS, 24, 17, 7)
	# 羽根の細い腕は取り除き、太い腕に替える
	m.carve(0, BASE, -3, 0, AXLE + 16, 3)
	m.carve(-16, AXLE, -3, 16, AXLE, 3)
	m.fill(-1, AXLE + 5, -1, 1, AXLE + 18, 1, "iron")
	m.fill(-1, BASE + 6, -1, 1, AXLE - 5, 1, "iron")
	for side: int in [-1, 1]:
		for i in 9:
			var x := side * (5 + i)
			m.fill(x, AXLE + 5 + i, -1, x, AXLE + 6 + i, 1, "iron")


## 軸の床と、まんなかの円盤。東は発射台の溝、西は旗。
func _axle() -> void:
	m.fill(-16, AXLE - 2, -2, 16, AXLE - 1, 2, "iron")
	m.fill(-16, AXLE - 1, -1, 16, AXLE - 1, 1, "brass")
	for y in range(-5, 6):
		var half := floori(sqrt(27.0 - y * y))
		m.fill(-half, AXLE + y, -3, half, AXLE + y, 3, "trim")
	m.carve(-6, AXLE, -2, 6, AXLE + 3, 2)
	# 戸のある大きな板。まわりこめない広さ
	m.fill(9, AXLE - 4, -10, 9, AXLE + 8, 7, "iron")
	m.fill(9, AXLE + 9, -6, 9, AXLE + 9, 4, "trim")
	m.carve(9, AXLE, -1, 9, AXLE + 3, 1)
	# 巣のテラス
	m.fill(1, AXLE - 2, -7, 8, AXLE - 1, -3, "brass")
	m.fill(5, AXLE, -6, 5, AXLE + 1, -6, "iron")
	m.fill(6, AXLE, -6, 6, AXLE, -6, "iron")
	m.fill(3, AXLE, -6, 4, AXLE + 2, -5, "brass")
	# 発射台の溝の終わり
	m.fill(10, AXLE, -1, 10, AXLE, -1, "iron")
	# 手で打てる鐘への張り出しと、北の鐘の柱
	m.fill(15, AXLE - 2, -5, 16, AXLE - 1, -3, "brass")
	m.fill(16, AXLE - 12, -7, 16, AXLE - 1, -7, "iron")
	m.fill(16, AXLE - 12, -6, 16, AXLE - 11, -4, "iron")
	m.fill(11, AXLE - 12, -7, 11, AXLE - 1, -7, "iron")
	m.fill(11, AXLE - 12, -6, 11, AXLE - 11, -4, "iron")


## 輪の底と、その前の荷台。
func _bottom() -> void:
	m.fill(-8, BASE, -3, -4, BASE + 1, 3, "brass")
	m.fill(-3, BASE, -3, -3, BASE, 3, "brass")
	m.fill(-6, BASE - 2, 4, 8, BASE - 1, 20, "iron")
	m.fill(-2, BASE - 1, 4, 3, BASE - 1, 19, "brass")
	for x: int in [-5, 7]:
		m.fill(x, -4, 18, x, BASE - 3, 18, "iron")
		m.fill(x, -4, 8, x, BASE - 3, 8, "iron")
		m.fill(x, -4, 9, x, -4, 17, "iron")
	m.gear(Vector3i(-4, BASE, 15), 1, 1, 6, 1, 0.0, "trim")


## 西の小部屋。輪の底から、戸をくぐって登る。
func _west_room() -> void:
	m.fill(-8, BASE, -6, -8, AXLE - 3, 6, "iron")
	m.carve(-8, BASE + 2, -1, -8, BASE + 5, 1)
	m.fill(-16, BASE + 2, -3, -13, ROOM - 1, 3, "brass")
	m.carve(-15, ROOM, -3, -14, ROOM + 5, 3)


## 東の小部屋。戸は無い。石か、軸のはしから飛び降りて入る。
func _east_room() -> void:
	m.fill(8, BASE, -6, 8, AXLE - 5, 6, "iron")
	m.carve(8, ROOM + 1, -2, 8, ROOM + 3, 2)
	m.fill(8, ROOM + 1, 0, 8, ROOM + 3, 0, "brass")
	m.fill(9, BASE, -3, 16, ROOM - 1, 3, "brass")
	m.carve(14, ROOM, -3, 15, ROOM + 5, 3)
	m.fill(9, ROOM - 2, -4, 15, ROOM, -4, "iron")


## 塔と見晴らし台。中のらせんが、輪の底と軸の高さをつなぐ。
func _tower_and_deck() -> void:
	var at := TOWER
	m.column(at.x, at.y, 5, BASE - 10, AXLE + 5, "iron")
	m.column(at.x, at.y, 6, AXLE + 6, AXLE + 7, "trim")
	m.shaft(at.x, at.y, 4, BASE, AXLE + 4)
	m.spiral(at, Vector2(1.6, 4.9), 228, 41.5, Vector2i(BASE + 1, AXLE - 1), "brass")
	m.spiral(at, Vector2(1.6, 4.9), 222, 144, Vector2i(AXLE, AXLE), "brass")
	m.carve(at.x - 5, BASE, at.y - 1, at.x - 3, BASE + 3, at.y + 1)
	m.carve(at.x - 5, AXLE, at.y - 1, at.x - 3, AXLE + 3, at.y + 1)
	m.carve(at.x - 1, AXLE, at.y - 5, at.x + 1, AXLE + 3, at.y - 3)
	m.fill(at.x - 1, AXLE - 2, 3, at.x + 1, AXLE - 1, at.y - 4, "brass")
	m.fill(0, AXLE - 2, 13, 8, AXLE - 1, 22, "iron")
	m.fill(1, AXLE - 1, 14, 7, AXLE - 1, 21, "brass")
	for x: int in [1, 7]:
		m.fill(x, BASE, 20, x, AXLE - 3, 20, "iron")
	m.fill(2, AXLE - 5, 20, 6, AXLE - 5, 20, "iron")


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	for box: Array in [["cog", Vector3i(-5, BASE + 2, 0)], ["weight", Vector3i(12, ROOM, 1)]]:
		var stone := StageDef.BlockSpec.new(box[0], box[1])
		stone.color = CampaignKit.LIFT_COLOR
		stage.blocks.append(stone)
	var launcher := StageDef.BlockSpec.new("launcher", Vector3i(16, AXLE, -1))
	launcher.launcher_direction = Vector3i(0, 0, -1)
	launcher.tokens.append(StageDef.TokenSpec.new(RuleAction.Kind.THROW, true))
	stage.blocks.append(launcher)
	CampaignKit.item(stage, RuleAction.Kind.HEAVY, Vector3(-14.5, ROOM, 2.5))
	CampaignKit.item(stage, RuleAction.Kind.THROW, Vector3(10.5, ROOM, 2.5))
	stage.mechanisms.timed_bells = [
		MechanismSpecs.TimedBellSpec.new("west_clock", Vector3(16.5, AXLE, -6.5), 2.5),
		MechanismSpecs.TimedBellSpec.new("far_chime", Vector3(11.5, AXLE, -6.5), 2.5),
	]
	stage.mechanisms.levers = [
		MechanismSpecs.LeverSpec.new("west_lever", Vector3(-14.5, ROOM, -1.5))
	]
	VariantKit.plate(stage, "east_plate", Vector3i(12, ROOM, -3), 4)
	var west := Vector3i(-8, BASE + 2, -1)
	MazeKit.pillar(stage, "west_gate", west, Vector3i(1, 4, 3), ["west_clock"]).skin = "brass"
	var final_gate := MazeKit.pillar(
		stage,
		"axle_gate",
		Vector3i(9, AXLE, -1),
		Vector3i(1, 4, 3),
		["east_plate", "far_chime", "west_lever"]
	)
	final_gate.skin = "brass"
	final_gate.require_all = true
	# 軸の高さでは床の無い所に置く（動物は、着いた先でも同じ場所の真上へ行こうとする）
	var entry := Vector3i(15, ROOM, 3)
	stage.mechanisms.warps = [
		MechanismSpecs.WarpSpec.new("axle_stone", Vector3i(11, AXLE, 2), "east_stone"),
		MechanismSpecs.WarpSpec.new("east_stone", entry, "axle_stone"),
		MechanismSpecs.WarpSpec.new("west_back", Vector3i(-13, ROOM, 2), "dock_stone"),
		MechanismSpecs.WarpSpec.new("dock_stone", Vector3i(5, BASE, 10)),
	]
	CampaignKit.wish_creature(stage, "elder", Vector3(13.5, ROOM, -0.5), Creature.MODEL_WISH)
	stage.creatures[-1].warp_entry = Vector2i(entry.x, entry.z)
