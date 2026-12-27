extends RefCounted
## 噴煙の階段（7-4）のソロ配置: 高い火道の内側を、噴煙から噴煙へ、棚から棚へ昇る。
## 考え方と解き方は docs/stage-redesign/w7-2-w7-summit-2.md。
##
## 芯: 噴煙は人も石も持ち上げる。昇った石は、空中に浮く足場になる。
##
## 段: 0 = 火道の底、8 = 西の棚と北の回廊、15 = 東の棚、22 = 頂の棚（旗）。

const LOW := 8
const MID := 15
const TOP := 22
const DASH := RuleAction.Kind.DASH
const F := RuleAction.Kind.FLOAT

const GUIDE := "噴煙に乗って、棚から棚へ。落ちても下の棚が受けとめる"

var m := VolcanoKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_chimney()
	_shelves()
	_floor(stage)
	_things(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.0, 0, 27.0))
	stage.checkpoints = [Vector3(3.5, 0, 14.5), Vector3(-13.5, LOW, 0.5), Vector3(13.5, MID, -3.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-12, TOP - 0.1, -10), Vector3(4, 3, 3)), {}, ["plume_bell"]
	)
	stage.target_minutes = 17


# --- 地形 -------------------------------------------------------------------


## 火道。南が崩れて開き、北へ行くほど高くそびえる。
func _chimney() -> void:
	m.terrain(-23, -23, 23, 22, _wall, -5)
	m.fill(-9, -5, 18, 8, -1, 30)
	m.fill(-11, -5, 20, 10, -1, 27)
	m.mound(-8, 25, 2, 3, 0)
	m.mound(8, 21, 2, 2, 0)


func _wall(x: int, z: int) -> int:
	var r := Vector2(x + 0.5, z + 0.5).length()
	var gx := floori(x / 3.0)
	var gz := floori(z / 3.0)
	var rough := float(posmod(gx * 7919 + gz * 5167 + gx * gz * 31, 97)) / 97.0
	if r < 15.6:
		return 0
	if r > 22.5 - rough * 2.0:
		return -5
	if z > 0 and absi(x) < 7:
		return 0
	var north := clampf((15.0 - z) / 30.0, 0.0, 1.0)
	# 3 段ずつの崖にして、外壁をよじ登れないようにする
	var high := lerpf(5.0, 27.0, north) - (r - 15.6) * 1.4 + rough * 4.0
	return maxi(1, roundi(high / 3.0)) * 3


## 棚。下へ行くほど細る岩だなで、上の棚が下の棚の上にかぶさる。
func _shelves() -> void:
	_shelf(Vector4i(-16, -10, -9, 2), LOW)
	_shelf(Vector4i(-16, -15, -2, -7), LOW)
	_shelf(Vector4i(7, -13, 16, -1), MID)
	_shelf(Vector4i(-15, -14, -7, -5), TOP)
	m.fill(-15, TOP, -14, -9, TOP + 1, -13)
	# 西の棚の下の、岩を支える柱
	m.fill(-14, 0, -4, -12, LOW - 3, -2)
	m.fill(-13, LOW, -13, -11, LOW + 1, -12)


func _shelf(box: Vector4i, top: int) -> void:
	for x in range(box.x, box.z + 1):
		for z in range(box.y, box.w + 1):
			if Vector2(x + 0.5, z + 0.5).length() > 17.0:
				continue
			m.fill(x, top - 1, z, x, top - 1, z)
			var inside := mini(mini(x - box.x, box.z - x), mini(z - box.y, box.w - z))
			if inside > 0:
				m.fill(x, top - 2, z, x, top - 2, z)
			if inside > 2:
				m.fill(x, top - 4, z, x, top - 3, z)


## 底: 東の壁から落ちる溶岩の池、石を抱いた岩室、生き物の登りたい小岩。
func _floor(stage: StageDef) -> void:
	m.hazard(stage, Vector3i(5, -3, -2), Vector3i(13, -1, 9), &"lava")
	for spot: Array in [[13, 9], [12, 9], [5, 9], [5, 8], [6, 9]]:
		m.fill(spot[0], -3, spot[1], spot[0], 0, spot[1])
	m.fill(14, 0, 0, 17, 13, 8)
	VolcanoKit.lava_fall(stage, Vector3(14.2, 13.6, 4.5), 6.0, -0.2, Vector3i(-1, 0, 0), 3.0)
	# 旗の棚のとなりの火口の縁から、2 段で底まで落ちる溶岩。出発点の正面の目印
	m.fill(-1, 16, -19, 6, TOP + 1, -15)
	m.fill(-1, 0, -16, 6, LOW - 1, -11)
	m.hazard(
		stage, Vector3i(0, LOW - 3, -14), Vector3i(5, LOW - 1, -11), &"lava", Vector3i(0, 0, 1)
	)
	VolcanoKit.lava_fall(
		stage, Vector3(3.0, TOP + 0.6, -13.9), 5.6, LOW - 0.2, Vector3i(0, 0, 1), 2.0
	)
	VolcanoKit.lava_fall(stage, Vector3(3.0, LOW - 0.15, -9.9), 6.0, -0.2, Vector3i(0, 0, 1))
	m.hazard(stage, Vector3i(0, -3, -10), Vector3i(5, -1, -3), &"lava", Vector3i(0, 0, 1))
	m.carve(-19, 0, 5, -16, 2, 7)
	m.fill(-20, 0, 4, -16, 5, 4)
	m.fill(-20, 0, 8, -16, 5, 8)
	m.fill(-20, 3, 4, -15, 5, 8)
	m.fill(-20, 0, 4, -20, 5, 8)
	m.fill(-15, 0, 4, -15, 5, 8)
	m.carve(-15, 0, 6, -15, 2, 6)
	m.fill(-9, 0, 9, -9, 1, 9)
	m.fill(-10, 0, 9, -10, 0, 10)


# --- 仕掛け -------------------------------------------------------------------


func _things(stage: StageDef) -> void:
	CampaignKit.item(stage, F, Vector3(-4.5, 0, 12.5), RuleVessel.Part.NONE, "風船")
	CampaignKit.item(stage, DASH, Vector3(-17.5, 0, 6.5))
	VariantKit.plate(stage, "knoll_plate", Vector3i(-9, 2, 9))
	MazeKit.pillar(stage, "nook_gate", Vector3i(-15, 0, 6), Vector3i(1, 3, 1), ["knoll_plate"])
	var kit := CampaignKit.wish_creature(stage, "knoll_creature", Vector3(-6.5, 0, 9.5))
	kit.wish_text = "小岩の上から噴煙を見たい"
	CampaignKit.stone(stage, "low_stone", Vector3i(-13, LOW, -6))
	CampaignKit.stone(stage, "mid_stone", Vector3i(11, MID, -9))
	stage.bells = [StageDef.BellSpec.new("plume_bell", Vector3(12.5, MID, -5.5))]
	var wind := stage.nature
	wind.add_wind(Vector3i(-1, 0, 2), Vector3i(1, 10, 4), Vector3i.UP, 6.0)
	wind.add_wind(Vector3i(-8, LOW, -10), Vector3i(-6, 17, -8), Vector3i.UP, 6.0)
	wind.add_wind(Vector3i(7, MID, -8), Vector3i(9, 24, -6), Vector3i.UP, 6.0)
	VariantKit.hint(stage, Vector3(0.0, 0, 8.5), "jump", "", "噴煙は、軽いものを何でも持ち上げる")
