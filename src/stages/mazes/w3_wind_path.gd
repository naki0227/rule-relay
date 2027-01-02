extends RefCounted
## 風の通り道（3-4）のソロ配置: 風穴のあいた東西に長い岩の尾根。
## 考え方と解き方は docs/stage-redesign/w3-4-w3-wind-path.md。
##
## 段: 0 = 海ぎわの低い島（受け止める）、4 = 尾根のすそと風穴、12 = 尾根の上、18 = 見張り岩（旗）。
## 芯は「石は風穴の中を勝手に流れる」。石は 1 つだけ。風止めの柱が上がっていれば手前の板で、
## 沈んでいれば奥の板で止まる。柱を沈める重しは、尾根の上の見晴らしに乗る子。

const J := RuleAction.Kind.JUMP
const FOOT := 4
const LEDGE := 10
const DECK := 12
const TOP := 18
const PERCH := Vector2i(-15, -12)
## 風穴の列（z）
const HOLE_Z := -9

const GUIDE := "石は風に乗って、ひとりで進む。どこで止まるかは、何が決めているだろう"

var m := SkyKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([J]))
	m.grass_from = 0
	_ridge()
	_start(stage)
	_wind_hole(stage)
	_inside_stairs(stage)
	_ledge(stage)
	_deck(stage)
	_lookout(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-16.0, FOOT, 11.5))
	stage.checkpoints = [
		Vector3(-19.5, FOOT, -2.5), Vector3(-7.5, DECK, -7.5), Vector3(5.5, DECK, -12.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(10, TOP - 0.1, -12), Vector3(5, 3, 5)),
		{"bunny": CampaignKit.perch_box(PERCH, DECK + 3)}
	)
	stage.target_minutes = 12


# --- 地形 -------------------------------------------------------------------


func _ridge() -> void:
	m.isle(-4, 3, 22, 11, 0, 5)
	# こぶをつないだ尾根。上は平ら、南と北は波うつ
	m.crag(-15, -11, 9, 7, -1, DECK, 0)
	m.crag(-6, -11, 8, 8, -1, DECK, 0)
	m.crag(5, -11, 8, 7, -1, DECK, 0)
	m.crag(13, -10, 8, 7, -1, DECK, 0)
	m.crag(-18, -16, 4, 3, DECK, DECK + 5, 1)
	m.crag(-8, -17, 5, 2, DECK, DECK + 3, 0)
	m.crag(12, -10, 6, 6, DECK, TOP, 0)
	# すその広場
	m.crag(-18, -3, 5, 4, -1, FOOT, 0)


## 出発の島は、すその広場とのあいだに幅 5 の空。追い風が脈うつ。
func _start(stage: StageDef) -> void:
	m.crag(-16, 11, 6, 4, -1, FOOT, 0)
	m.carve(-23, FOOT - 4, 2, -9, SkyKit.SKY, 6)
	m.fill(-19, -1, 7, -13, FOOT - 1, 8)
	m.fill(-20, -1, 0, -14, FOOT - 1, 1)
	m.stairs(Vector2i(-6, 9), Vector2i(-1, 0), 3, 0, FOOT, 1, -1)
	m.step(-13, 9, -10, 11, FOOT, -1)
	stage.nature.add_pulsing_wind(
		Vector3i(-19, FOOT - 1, 2), Vector3i(-13, FOOT + 3, 6), Vector3i.FORWARD, 4.0, 2.0
	)
	stage.hint_spots.append(
		StageDef.HintSpot.new("wind", Vector3(-15.5, FOOT, 8.0), 2.0, "Space", "風が吹いたら跳ぶ")
	)


## 尾根をつらぬく風穴。石は南の横道から押し入れる。
func _wind_hole(stage: StageDef) -> void:
	m.fill(-21, 0, HOLE_Z - 2, 18, FOOT + 4, HOLE_Z + 2)
	m.carve(-24, FOOT, HOLE_Z - 1, 17, FOOT + 3, HOLE_Z + 1)
	m.carve(-17, FOOT, -8, -15, FOOT + 3, 1)
	# 奥の板の先は行き止まり。人は南の口から低い島へ飛び降りられる
	m.carve(13, FOOT, -8, 15, FOOT + 3, 3)
	# 流れていく石が外から見える、低い横窓
	for x: int in [-11, 6]:
		m.carve(x, FOOT + 1, -7, x + 2, FOOT + 1, -2)
	stage.nature.add_wind(
		Vector3i(-21, FOOT - 1, HOLE_Z - 1), Vector3i(17, FOOT + 3, HOLE_Z + 1), Vector3i(1, 0, 0)
	)
	CampaignKit.stone(stage, "wind_stone", Vector3i(-18, FOOT, -3))
	VariantKit.plate(stage, "near_plate", Vector3i(-3, FOOT, HOLE_Z - 1), 1, Vector2i(1, 3))
	VariantKit.plate(stage, "far_plate", Vector3i(17, FOOT, HOLE_Z - 1), 1, Vector2i(1, 3))
	MazeKit.pillar(
		stage, "wind_stop", Vector3i(-2, FOOT, HOLE_Z - 1), Vector3i(1, 4, 3), ["perch_plate"]
	)


## 風穴の西の端から、尾根の中を東へ上がる段。手前の板で戸が開き、開いたままになる。
func _inside_stairs(stage: StageDef) -> void:
	m.fill(-22, 0, -17, -3, DECK - 1, -11)
	m.carve(-21, FOOT, -13, -19, FOOT + 3, -9)
	m.carve(-21, FOOT, -16, -19, FOOT + 3, -13)
	m.stairs(Vector2i(-18, -16), Vector2i(1, 0), 3, FOOT, DECK, 1)
	m.carve(-11, DECK, -16, -6, DECK + 3, -12)
	var door := MazeKit.pillar(
		stage, "stair_door", Vector3i(-21, FOOT, -12), Vector3i(3, 4, 1), ["near_plate"]
	)
	door.mode = MechanismSpecs.DoorMode.LATCH


## 南の壁の岩棚（10）。石で跳ね、谷を渡る風に乗ったときだけ届く。
func _ledge(stage: StageDef) -> void:
	m.carve(-13, 0, -4, -6, SkyKit.SKY, 1)
	m.fill(-5, -1, -5, -2, LEDGE - 1, -2)
	m.carve(-5, LEDGE, -5, -2, SkyKit.SKY, -2)
	m.step(-5, -7, -2, -6, LEDGE + 1, 9, 60)
	stage.nature.add_pulsing_wind(
		Vector3i(-13, FOOT - 1, -4), Vector3i(-6, FOOT + 9, 1), Vector3i(1, 0, 0), 4.0, 2.0
	)


## 尾根の上。まん中の切れ目（幅 5）は東向きの風で渡る。
func _deck(stage: StageDef) -> void:
	m.carve(-19, DECK, -13, -4, SkyKit.SKY, -6)
	m.carve(-1, HOLE_Z + 18, -18, 3, SkyKit.SKY, -3)
	m.carve(4, DECK, -18, 5, SkyKit.SKY, -3)
	stage.nature.add_pulsing_wind(
		Vector3i(-1, DECK - 1, -18), Vector3i(3, DECK + 3, -3), Vector3i(1, 0, 0), 4.0, 2.0
	)
	# うさぎの見晴らし。1 段ずつ西へ
	m.fill(-13, DECK, -12, -13, DECK, -12)
	m.fill(-14, DECK, -12, -14, DECK + 1, -12)
	m.fill(-15, DECK, -12, -15, DECK + 2, -12)
	VariantKit.plate(stage, "perch_plate", Vector3i(PERCH.x, DECK + 3, PERCH.y))
	CampaignKit.wish_creature(stage, "bunny", Vector3(-9.5, DECK, -11.5))


func _lookout(stage: StageDef) -> void:
	m.helix(12, -10, 1.4, 4.7, PI, DECK, TOP)
	m.carve(5, DECK, -11, 8, DECK + 3, -9)
	MazeKit.pillar(stage, "lookout_door", Vector3i(7, DECK, -11), Vector3i(1, 4, 3), ["far_plate"])
