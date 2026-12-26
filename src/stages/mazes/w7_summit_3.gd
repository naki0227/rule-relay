extends RefCounted
## 風と札の塔（8-1）のソロ配置: 十字の風の谷をはさむ四つの塔（docs/stage-redesign/w7-3-w7-summit-3.md）。
##
## 南東 → 南西 → 北西 → 北東と、5 段ずつ高くなりながら谷を渡り、南東の塔の頂（旗）へ戻ってくる。
## 段: 0 → 5 → 10 → 15 → 20。重い力は一つだけ。自分が風に耐えるか、風に運ばれる石を止めるか。
## 南西の塔の屋根の風船なら、風に逆らわずに乗って渡れる。

const L1 := 5
const L2 := 10
const L3 := 15
const TOP := 20
const CAMP := 12
const SE := Vector2(10.5, 5)
const SW := Vector2(-11.5, 5)
const NW := Vector2(-11.5, -18)
const NE := Vector2(10.5, -18)
const HALF := 7.4

const GUIDE := "風は石も運ぶ。運ばせるか、止めるか、自分が乗るか"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_towers()
	_southeast()
	_southwest()
	_northwest()
	_northeast()
	_winds(stage)
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(9.0, CAMP, 37.5))
	stage.checkpoints = [
		Vector3(5.5, CAMP, 36.5),
		Vector3(-16.5, L2, -2.0),
		Vector3(-8.5, L2, -10.0),
		Vector3(6.5, L3, -16.5),
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(9, TOP - 0.1, 8), Vector3(3, 3, 3)), {}, ["tower_bell"]
	)
	stage.target_minutes = 20


# --- 地形 -------------------------------------------------------------------


## 四角に近い丸い塔。途中がくびれ、足もとは雲の中へすぼまる。
func _tower(at: Vector2, top: int, waist: Array[int]) -> void:
	for y in range(-8, top):
		var size := HALF
		if y < -2:
			size -= 1.0 + float((-3 - y) / 3) * 2.2
		elif waist.has(y):
			size -= 0.9
		var span := ceili(HALF) + 1
		for a in range(-span, span + 1):
			for b in range(-span, span + 1):
				var x := floori(at.x) + a
				var z := floori(at.y) + b
				var off := Vector2(absf(x + 0.5 - at.x - 0.5), absf(z + 0.5 - at.y - 0.5))
				if pow(pow(off.x, 3.4) + pow(off.y, 3.4), 1.0 / 3.4) <= size:
					m.fill(x, y, z, x, y, z, "rock")


func _towers() -> void:
	_tower(SE, TOP, [10, 11, 12, 13, 16, 17])
	_tower(SW, L3, [1, 2, 3])
	_tower(NW, L3, [2, 3, 4, 5, 6])
	_tower(NE, L3, [3, 4, 8, 9, 10])
	# 北西の塔のとがった屋根
	for i in 4:
		m.column(-14, -17, 4 - i, L3 + i * 2, L3 + 1 + i * 2)
	# 出発の島と、南東の塔への下り道
	m.column(9, 36, 6, 2, CAMP - 1)
	m.column(9, 36, 5, -1, 1)
	m.column(9, 36, 3, -5, -2)
	for i in CAMP:
		m.fill(8, CAMP - 4 - i, 29 - i, 10, CAMP - 2 - i, 29 - i, "rock")
	m.fill(8, -3, 11, 10, -1, 18, "rock")


func _southeast() -> void:
	m.carve(6, 0, 0, 15, 4, 10)
	m.carve(8, 0, 9, 10, 3, 14)
	m.stairs(Vector2i(14, 4), Vector2i(-1, 0), 3, 0, L1, 2, 0)
	m.carve(3, L1, 4, 6, L1 + 3, 6)
	m.fill(-6, L1 - 2, 4, 5, L1 - 1, 6, "rock")
	m.carve(-6, L1, 4, 3, L1 + 3, 6)


## 5 の広間から壁ぎわの階段で 10 の間へ。北へ出ると風の棚。もう一つの階段は屋根（15）へ。
func _southwest() -> void:
	m.carve(-16, L1, 1, -5, L1 + 3, 9)
	m.carve(-17, L2, 0, -12, L2 + 3, 9)
	m.stairs(Vector2i(-8, 8), Vector2i(-1, 0), 2, L1, L2, 1, L1)
	m.carve(-18, L2, -5, -4, MazeKit.SKY, -1)
	m.fill(-18, L2 - 2, -3, -5, L2 - 1, -1, "rock")
	m.carve(-15, L2, -1, -13, L2 + 3, 1)
	m.stairs(Vector2i(-13, 3), Vector2i(1, 0), 2, L2, L3, 1, L2)


func _northwest() -> void:
	m.fill(-15, L2 - 2, -12, -7, L2 - 1, -10, "rock")
	m.carve(-15, L2, -12, -7, MazeKit.SKY, -10)
	m.carve(-16, L2, -23, -7, L2 + 3, -12)
	# 風船で降りられる東の張り出し
	m.fill(-7, L2 - 2, -16, -4, L2 - 1, -12, "rock")
	m.carve(-7, L2, -16, -4, L2 + 3, -13)
	m.stairs(Vector2i(-15, -23), Vector2i(1, 0), 2, L2, L3, 2, L2)
	m.carve(-6, L3, -23, -4, L3 + 5, -17)
	m.fill(-5, L3 - 2, -20, 5, L3 - 1, -18, "rock")


## 屋根の上の二段目。石の台で上がり、跳ね続ける石（札を付ければ止まり、歩いて渡れる）を踏んで、谷をまたぐ橋のたもとへ。
func _northeast() -> void:
	m.fill(11, L3, -25, 17, L3 + 2, -21, "rock")
	m.fill(13, L3, -17, 13, L3 + 1, -17, "rock")
	m.fill(8, L3, -16, 16, L3 + 2, -11, "rock")
	m.fill(8, L3 + 3, -13, 14, L3 + 3, -11, "rock")
	m.fill(8, L3 + 4, -12, 12, L3 + 4, -11, "rock")


func _winds(stage: StageDef) -> void:
	var north := Vector3i(0, 0, -1)
	stage.nature.add_wind(Vector3i(-4, L1 - 1, 1), Vector3i(3, L1 + 2, 9), north, 6.0)
	stage.nature.add_wind(Vector3i(-4, L2, -15), Vector3i(3, L3 + 5, 9), north)
	stage.nature.add_wind(Vector3i(-15, L2, -2), Vector3i(-3, L2 + 1, -2), Vector3i(1, 0, 0))
	var gust := stage.nature.add_pulsing_wind(
		Vector3i(-4, L3 - 1, -22), Vector3i(3, L3 + 3, -17), north, 5.0, 2.4
	)
	gust.strength = 6.0


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.item(
		stage, RuleAction.Kind.HEAVY, Vector3(7.5, 0, 1.5), RuleVessel.Part.NONE, "おもり"
	)
	CampaignKit.item(
		stage, RuleAction.Kind.FLOAT, Vector3(-15.5, L3, 9.5), RuleVessel.Part.NONE, "風船"
	)
	CampaignKit.stone(stage, "wind_stone", Vector3i(-17, L2, -2))
	VariantKit.plate(stage, "wind_plate", Vector3i(-9, L2, -2), 4, Vector2i(2, 1))
	MazeKit.riser(
		stage, "wind_bridge", Vector3i(-13, L2 - 3, -9), Vector3i(3, 3, 6), ["wind_plate"]
	)
	# 札の付いた台と、跳ね続ける石
	var signed := CampaignKit.stone(stage, "signed_lift", Vector3i(10, L3, -22))
	signed.tokens.append(StageDef.TokenSpec.new(RuleAction.Kind.JUMP, true))
	var hopper := CampaignKit.stone(stage, "hopper", Vector3i(13, L3 + 2, -17))
	hopper.tokens.append(
		StageDef.TokenSpec.new(RuleAction.Kind.JUMP, false, TriggerMode.Kind.REPEAT)
	)
	stage.mechanisms.timed_bells = [
		MechanismSpecs.TimedBellSpec.new("summit_chime", Vector3(7.5, L3, -22.5), 18.0)
	]
	MazeKit.riser(
		stage, "summit_bridge", Vector3i(9, TOP - 3, -10), Vector3i(3, 3, 8), ["summit_chime"]
	)
	stage.bells = [StageDef.BellSpec.new("tower_bell", Vector3(15.5, L3 + 3, -23.5))]
	VariantKit.hint(stage, Vector3(-15.5, L2, 0.5), "wind", "", "風の帯に入った石は、軽ければ運ばれていく")
