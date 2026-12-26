extends RefCounted
## ワープの石（6-1）のソロ配置: 氷の割れ目をはさむ二つの崖（docs/stage-redesign/w6-1-w6-warp-stones.md）。
##
## 段: 0 = 割れ目の底、8 = 北の崖の岩だな、10 = その奥の一段高い棚、16 = 南の崖と氷の柱の上（旗）、20 = 北の崖。
## 石を一つ、南の崖からワープで岩だなへ送る。段の下に置けば足場、段の下から落とせば底の板の重し。
## 旗の柱へ移るワープは、出口に石がのっていて使えない。その石も、どければ重しになる。

const LEDGE := 8
const SHELF := 10
const SOUTH := 16
const NORTH := 20

const GUIDE := "石の出口に何があるか、向こう岸をよく見ておこう"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_cliffs()
	_south()
	_north()
	_inner_stairs()
	_spire()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, SOUTH, 21.5))
	stage.checkpoints = [
		Vector3(-4.5, SOUTH, 21.5), Vector3(-9.5, 0, 0.5), Vector3(5.5, NORTH, -28.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-1, SOUTH - 0.1, 1), Vector3(3, 3, 3)), {}, ["terrace_bell"]
	)
	stage.target_minutes = 12


# --- 地形 -------------------------------------------------------------------


## 割れ目の半分の幅。まんなかは広く、両端で狭まる。
func _half(x: int) -> int:
	var bump := cos(clampf(x / 22.0, -1.0, 1.0) * PI * 0.5)
	return 7 + roundi(8.0 * bump * bump) + posmod(floori(x / 3.0) * 37, 3) % 2


func _cliffs() -> void:
	for x in range(-31, 32):
		var fold := posmod(floori(x / 3.0) * 53, 7)
		var edge := maxi(0, absi(x) - 25)
		for z in range(-37 + edge + fold % 3, 32 - edge - fold % 4):
			m.fill(x, -2, z, x, -1, z, "rock")
			if z <= -_half(x):
				m.fill(x, 0, z, x, NORTH - 1, z, "glacier")
				var peak := _peak(x, z)
				if peak > 0:
					m.fill(x, NORTH, z, x, NORTH + peak - 1, z, "rock")
			elif z >= _half(x):
				var south := SOUTH - (maxi(0, z - 26) + maxi(0, absi(x) - 20)) / 2 * 2
				m.fill(x, 0, z, x, maxi(4, south) - 1, z, "glacier")
	m.eaves(Rect2i(-33, -40, 67, 38), NORTH, NORTH - 2, NORTH - 1)
	for at: Array in [[-24, 0, 2, 3], [17, 3, 2, 2], [22, -3, 1, 5], [-17, -4, 1, 2]]:
		m.column(at[0], at[1], at[2], 0, at[3] - 1, "glacier")


## 北の崖の上の三つの峰。3 マスずつの段で、歩いては登れない。
func _peak(x: int, z: int) -> int:
	var tall := 0.0
	for at: Array in [[-25, -23, 9.0, 17.0], [24, -20, 8.0, 14.0], [-1, -40, 9.0, 13.0]]:
		tall = maxf(tall, at[3] * (1.0 - Vector2(x - at[0], z - at[1]).length() / at[2]))
	return ceili(tall / 3.0) * 3 if tall > 0.0 else 0


## 南の崖。底から中を登る氷の階段と、岩だなの向かいの窓。
func _south() -> void:
	m.carve(-13, 0, 6, -10, 4, 20)
	m.stairs(Vector2i(-9, 18), Vector2i(1, 0), 3, 0, LEDGE)
	m.carve(7, LEDGE, 18, 11, LEDGE + 4, 27)
	m.carve(7, LEDGE, 8, 9, LEDGE + 3, 17)
	for i in SOUTH - LEDGE:
		var x := 5 - i * 2
		m.step(x, 25, x + 1, 27, LEDGE + 1 + i, LEDGE)
	m.carve(-12, SOUTH, 24, -10, 40, 27)
	m.carve(-3, SOUTH, 25, 6, 40, 27)
	for at: Array in [[-17, 27, 2, 4], [14, 18, 2, 5], [18, 23, 2, 3], [-21, 14, 1, 3]]:
		m.column(at[0], at[1], at[2], 8, SOUTH + at[3] - 1)


## 北の崖。口を開けた岩だな、その下の氷の洞くつ、一段高い棚の下だけ床が無い。
func _north() -> void:
	m.carve(-11, LEDGE, -20, 10, LEDGE + 5, -7)
	m.fill(7, LEDGE, -20, 10, SHELF - 1, -17, "glacier")
	m.carve(3, 0, -16, 10, LEDGE, -7)
	m.carve(-12, 0, -28, -9, 3, -7)
	m.carve(-14, 0, -32, -3, 5, -23)
	m.carve(-3, 0, -26, 6, 3, -23)
	m.carve(4, 0, -26, 7, 3, -16)
	for at: Array in [[-6, -27], [-11, -26]]:
		m.fill(at[0], 0, at[1], at[0], 5, at[1], "glacier")


## 戸の奥を、北へ、西へと折れて崖の上へ。
func _inner_stairs() -> void:
	m.carve(11, SHELF, -20, 15, SHELF + 4, -17)
	m.stairs(Vector2i(13, -21), Vector2i(0, -1), 3, SHELF, 15, 2, SHELF)
	m.step(13, -33, 15, -31, 15, SHELF, 40)
	m.stairs(Vector2i(11, -33), Vector2i(-1, 0), 3, 15, NORTH, 2, SHELF)
	m.carve(3, NORTH, -33, 5, 40, -31)
	for i in 5:
		m.carve(11 - i * 2, 16 + i, -33, 12 - i * 2, 40, -31)


## 割れ目のまんなかに立つ氷の柱。上だけ広く、下から登れない。
func _spire() -> void:
	m.column(0, 0, 2, 0, SOUTH - 3, "glacier")
	m.column(0, 0, 3, SOUTH - 3, SOUTH - 3)
	m.column(0, 0, 4, SOUTH - 2, SOUTH - 1)
	m.column(1, 0, 3, 0, 1, "glacier")


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.stone(stage, "warp_crate", Vector3i(-11, SOUTH, 19))
	CampaignKit.stone(stage, "spire_stone", Vector3i(0, SOUTH, -2))
	stage.mechanisms.warps = [
		MechanismSpecs.WarpSpec.new("plaza_warp", Vector3i(-8, SOUTH, 19), "isle_warp"),
		MechanismSpecs.WarpSpec.new("isle_warp", Vector3i(-8, LEDGE, -18), "plaza_warp"),
		MechanismSpecs.WarpSpec.new("deep_warp", Vector3i(-4, 0, -9), "return_exit"),
		MechanismSpecs.WarpSpec.new("return_exit", Vector3i(-14, SOUTH, 19)),
		MechanismSpecs.WarpSpec.new("rock_warp", Vector3i(0, NORTH, -21), "spire_exit"),
		MechanismSpecs.WarpSpec.new("spire_exit", Vector3i(0, SOUTH, -2)),
	]
	VariantKit.plate(stage, "deep_plate", Vector3i(5, 0, -16), 1, Vector2i(3, 2))
	MazeKit.pillar(stage, "shelf_gate", Vector3i(11, SHELF, -20), Vector3i(1, 5, 4), ["deep_plate"])
	# 鐘とうさぎは、跳んでは上がれない氷の台の上
	m.fill(-9, NORTH, -32, -5, NORTH + 3, -25, "glacier")
	stage.bells = [StageDef.BellSpec.new("terrace_bell", Vector3(-6.5, NORTH + 4, -30.5))]
	CampaignKit.wish_creature(
		stage, "warp_bunny", Vector3(-6.5, NORTH + 4, -26.5), Creature.MODEL_WISH, [], "木の実"
	)
	CampaignKit.item(
		stage, RuleAction.Kind.CLIMB, Vector3(-7.5, 0, -30.5), RuleVessel.Part.HANDS, "クライミンググローブ"
	)
	VariantKit.hint(stage, Vector3(-9.5, SOUTH, 20.5), "push", "D", "乗ったものは、力を借りたまま向こうへ移る")
	VariantKit.hint(stage, Vector3(-7.5, 0, -29.0), "equip", "持ち物", "グローブを身につけて、壁へ歩いて登る")
