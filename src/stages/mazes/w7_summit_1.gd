extends RefCounted
## 火口のふもと（7-3）のソロ配置: 溶岩の湖に囲まれた噴気の塔と、湖の底をくぐる熱風の洞くつ。
## 考え方と解き方は docs/stage-redesign/w7-1-w7-summit-1.md。
##
## 芯: 熱風は軽いものを何でも運び、重いものは運べない。おもりは 1 つ。いつ重く、いつ軽くなるか。
##
## 段: -8 = 地下の洞くつ、0 = 火口の底、5 = 東の棚、12 = 塔の上（旗）。

const H := RuleAction.Kind.HEAVY
const DEEP := -8
const LEDGE := 5
const TOP := 12
const NORTH := Vector3i(0, 0, -1)
const WEST := Vector3i(-1, 0, 0)

const GUIDE := "おもりは 1 つ。重くなる所と、軽くなる所をさがそう"

var m := VolcanoKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_crater()
	_lava(stage)
	_tower()
	_ledge(stage)
	_caves(stage)
	_things(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-4.0, 0, 26.0))
	stage.checkpoints = [Vector3(-9.5, 0, 17.5), Vector3(17.5, LEDGE, 11.5), Vector3(6.5, 0, 0.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(3, TOP - 0.1, -2), Vector3(3, 3, 4)), {}, ["deep_bell"]
	)
	stage.target_minutes = 16


# --- 地形 -------------------------------------------------------------------


## 火口の底と、まわりの壁。壁は北ほど高く、南は開いている。
func _crater() -> void:
	m.terrain(-31, -31, 31, 31, _height, -11)
	# 底に散らばる、冷えた溶岩の岩
	for rock: Array in [[-13, 23, 2, 2], [10, 25, 2, 3], [-18, -9, 2, 3], [-10, -19, 2, 2]]:
		m.mound(rock[0], rock[1], rock[2], rock[3], 0)


func _height(x: int, z: int) -> int:
	var r := Vector2(x + 0.5, z + 0.5).length()
	var gx := floori(x / 3.0)
	var gz := floori(z / 3.0)
	var rough := float(posmod(gx * 7919 + gz * 5167 + gx * gz * 31, 97)) / 97.0
	if r > 31.0 - rough * 4.0:
		return -11
	var wall := 24.0 + rough * 2.0
	if r < wall or z > 14 and x > -15 and x < 21:
		return 0
	var north := clampf((18.0 - z) / 40.0, 0.0, 1.0)
	var rise := lerpf(3.0, 13.0, north) * (0.6 + rough * 0.6)
	return maxi(2, roundi(rise * clampf((r - wall) / 3.0 + 0.6, 0.4, 1.0)))


## 塔のまわりの溶岩の湖（幅 6）と、北の壁から流れこむ川。
func _lava(stage: StageDef) -> void:
	for box: Array in [
		[-13, 8, 13, 13],
		[-13, -13, 13, -8],
		[-13, -7, -8, 7],
		[8, -7, 13, 7],
		[-7, 5, -5, 7],
		[5, 5, 7, 7],
		[-7, -7, -5, -5],
		[5, -7, 7, -5],
	]:
		m.hazard(stage, Vector3i(box[0], -2, box[1]), Vector3i(box[2], -1, box[3]), &"lava")
	# 湖の角の岩。四角い池に見せない
	for x in range(-13, 14):
		for z in range(-13, 14):
			var far := absi(x) + absi(z)
			if far >= 23:
				m.fill(x, -2, z, x, 0 if far < 25 else 1, z)
	m.hazard(stage, Vector3i(6, -2, -22), Vector3i(9, -1, -14), &"lava", Vector3i(0, 0, 1))
	m.fill(4, 0, -28, 11, 8, -23)
	# 塔の胸から、湖の角へ落ちる 2 本の滝。出発点から扉の両わきに見える
	for side: int in [-1, 1]:
		var x := 6 * side
		m.fill(x - 1, 8, 1, x + 1, TOP - 1, 5)
		VolcanoKit.lava_fall(stage, Vector3(x + 0.5, TOP - 0.6, 6.1), 2.8, -0.2, Vector3i(0, 0, 1))
	VolcanoKit.lava_fall(stage, Vector3(8.0, 9.0, -21.8), 3.6, -0.2, Vector3i(0, 0, 1), 3.0)


## 噴気の塔。中は地下から頂まで抜けた、熱風の昇るたて穴。
func _tower() -> void:
	m.column(0, 0, 5, 0, 7)
	m.column(0, 0, 6, 8, TOP - 1)
	m.carve(6, 8, -3, 6, TOP, 3)
	m.fill(-6, TOP, -4, -4, TOP, 2)
	m.fill(-5, TOP, -5, 2, TOP + 1, -4)
	m.carve(-2, DEEP, -2, 2, MazeKit.SKY, 2)
	m.carve(-1, 0, 3, 1, 2, 7)


## 東の棚。下は柱の並ぶ岩かげで、上を北へ熱風が吹きぬけ、溶岩だまりで終わる。
func _ledge(stage: StageDef) -> void:
	m.fill(16, 0, -17, 23, LEDGE - 1, 14)
	m.carve(17, 0, -13, 20, 2, 14)
	m.carve(14, 0, -6, 17, 2, -2)
	for z: int in [-9, 1, 9]:
		m.fill(19, 0, z, 20, 2, z + 1)
	m.stairs(Vector2i(17, 22), Vector2i(0, -1), 3, 0, LEDGE, 2)
	m.fill(21, LEDGE, -17, 23, LEDGE + 2, 7)
	m.fill(16, LEDGE, -17, 23, LEDGE + 1, -17)
	m.fill(16, LEDGE, -16, 16, LEDGE, -12)
	m.hazard(stage, Vector3i(17, LEDGE - 2, -16), Vector3i(20, LEDGE - 1, -13), &"lava")


## 湖の底をくぐる洞くつ。西のたて穴の底から、塔の根もとへ。
func _caves(stage: StageDef) -> void:
	m.shaft(-19, 4, 1, DEEP, 3)
	m.carve(-23, DEEP, 1, -16, DEEP + 4, 8)
	m.carve(-22, DEEP, 9, -18, DEEP + 2, 11)
	m.fill(-23, DEEP, 1, -23, DEEP + 1, 3)
	m.fill(-17, DEEP, 7, -16, DEEP + 4, 8)
	# 石 1 つでふさがる細い横穴と、途中のくぼみ（風が当たらない）
	m.carve(-16, DEEP, 0, -4, DEEP + 1, 0)
	m.carve(-9, DEEP, 1, -9, DEEP + 1, 2)
	m.carve(-4, DEEP, -4, 4, DEEP + 3, 4)
	for x: int in [-4, 4]:
		for z: int in [-4, 4]:
			m.fill(x, DEEP, z, x, DEEP + 3, z)
	# 壁からしみ出す溶岩が、2 つの部屋を照らす
	m.hazard(stage, Vector3i(-23, DEEP - 2, 4), Vector3i(-23, DEEP - 1, 7), &"lava")
	VolcanoKit.lava_fall(stage, Vector3(-22.9, DEEP + 4.2, 6.0), 4.0, DEEP - 0.2, Vector3i(1, 0, 0))
	m.carve(-2, DEEP, -6, 2, DEEP + 3, -5)
	m.hazard(stage, Vector3i(-2, DEEP - 2, -6), Vector3i(2, DEEP - 1, -5), &"lava")
	VolcanoKit.lava_fall(stage, Vector3(0.5, DEEP + 3.4, -5.9), 4.6, DEEP - 0.2, Vector3i(0, 0, 1))
	# たて穴の口を囲む、低い噴気口の縁
	for spot: Array in [[-21, 4], [-17, 4], [-19, 2]]:
		m.fill(spot[0], 0, spot[1], spot[0], 0, spot[1])


# --- 仕掛け -------------------------------------------------------------------


func _things(stage: StageDef) -> void:
	CampaignKit.item(stage, H, Vector3(5.5, 0, 19.5), RuleVessel.Part.NONE, "おもり")
	CampaignKit.stone(stage, "vent_stone", Vector3i(16, LEDGE, 9))
	CampaignKit.stone(stage, "cave_stone", Vector3i(-16, DEEP, 0))
	stage.mechanisms.plates.append(
		MechanismSpecs.PlateSpec.new("wind_plate", Vector3i(18, LEDGE, 0))
	)
	MazeKit.pillar(stage, "tower_gate", Vector3i(-1, 0, 5), Vector3i(3, 3, 1), ["wind_plate"])
	# 横穴の先の扉。くぼみの板は、重い人だけでも石だけでも足りない。いっしょに乗る
	VariantKit.plate(stage, "alcove_plate", Vector3i(-9, DEEP, 1), 5, Vector2i(1, 2))
	var door := MazeKit.pillar(
		stage, "cave_gate", Vector3i(-6, DEEP, 0), Vector3i(1, 2, 1), ["alcove_plate"]
	)
	door.mode = MechanismSpecs.DoorMode.LATCH
	stage.bells = [StageDef.BellSpec.new("deep_bell", Vector3(-20.5, DEEP, 9.5))]
	var wind := stage.nature
	# 塔と、西のたて穴の吹き上げ
	wind.add_wind(Vector3i(-2, DEEP, -2), Vector3i(2, TOP, 2), Vector3i.UP, 7.0)
	wind.add_wind(Vector3i(-20, DEEP, 3), Vector3i(-18, 1, 5), Vector3i.UP, 6.0)
	# 湖をわたる追い風。岸の手前は無風にして、立ち止まって助走を決められるようにする（南から塔へ、塔から北へ）
	wind.add_wind(Vector3i(-2, 0, 7), Vector3i(2, 5, 14), NORTH, 6.0)
	wind.add_wind(Vector3i(-2, 0, -15), Vector3i(2, 5, -7), NORTH, 6.0)
	# 棚を吹きぬける風と、洞くつの向かい風
	wind.add_wind(Vector3i(17, LEDGE, -13), Vector3i(20, LEDGE + 2, 7), NORTH, 3.0)
	wind.add_wind(Vector3i(-15, DEEP, 0), Vector3i(-5, DEEP + 1, 0), WEST, 6.5)
	VariantKit.hint(stage, Vector3(0.5, 0, 16.5), "jump", "Space", "追い風に乗って跳ぶと、遠くまで届く")
