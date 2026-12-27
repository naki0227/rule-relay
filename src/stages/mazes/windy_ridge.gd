extends RefCounted
## 風の尾根（2-6）のソロ配置: 鞍部で切れた長い尾根（docs/stage-redesign/w2-6-windy-ridge.md）。
##
## 段: 0 = ふもとと鞍部の抜け道、4 = 南の岩棚（下の鐘の音が届く溝を見る窓）、8 = 鐘の部屋、16 = 尾根、18 = 旗。
## 尾根の橋は初めから架かっている。支えの石は、鐘の音で東へ動く石。
## 尾根へ上がる戸は、鐘が鳴っている 5 秒だけ開く。鳴らせば橋は落ちる。
## もう一つの石は、旗の前の段を上げる重しにも、段そのものにも、戸のくさびにもなる。

const J := RuleAction.Kind.JUMP
const SHELF := 4
const HALL := 8
const RIDGE := 16
const FLAG := 18
## 出発点の丘。
const HILL := 10

const GUIDE := "鐘を鳴らす前に架かっていたものを、よく見ておこう"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([J]))
	m.grass_from = SHELF
	_ridge()
	_foot()
	_lookout()
	_south_path()
	_bell_hall()
	_inner_stairs()
	_east()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.5, HILL, 36.5))
	stage.checkpoints = [
		Vector3(-23.5, HALL, 2.5),
		Vector3(-4.5, RIDGE, -5.5),
		Vector3(10.5, RIDGE, -2.5),
		Vector3(15.5, 0, 9.5),
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(21, FLAG - 0.1, -5), Vector3(5, 3, 5)), {}, ["wind_bell"]
	)
	stage.target_minutes = 20


# --- 地形 -------------------------------------------------------------------


## 尾根。西と東の峰へ高まり、南北の面は縦のひだになる。中ほどは鞍部で、ふもとまで切れている。
func _ridge() -> void:
	for x in range(-31, 32):
		var fold := posmod(floori(x / 2.0) * 37, 7)
		var peak := 7.0 * exp(-pow((x + 21) / 6.0, 2)) + 6.0 * exp(-pow((x - 27) / 4.0, 2))
		var narrow := maxi(0, absi(x) - 26)
		for z in range(-17 + fold % 3 + narrow, 5 - narrow + (fold % 2 if x > 9 else 0)):
			if x >= 0 and x <= 8:
				continue
			var crest := RIDGE + roundi(peak * clampf(1.4 - absf(z + 9) / 8.0, 0.0, 1.0))
			if z < -13:
				crest = RIDGE - 3 - (-13 - z) * 2 - fold % 4
			m.fill(x, 0, z, x, crest - 1, z, "rock")


## ふもとの野と、鞍部の抜け道に落ちた岩。
func _foot() -> void:
	for x in range(-31, 32):
		for z in range(-20, 24):
			var wave := sin(x * 0.5) * 1.5 + sin(x * 0.21) * 2.0
			if pow(x / 32.0, 4) + pow((z - 1) / (21.5 + wave), 4) < 1.0:
				m.fill(x, -2, z, x, -1, z, "rock")
	for at: Array in [
		[-9, 15, 2, 5],
		[-6, 17, 1, 3],
		[-28, 11, 2, 7],
		[23, 15, 2, 6],
		[26, 12, 2, 9],
		[9, 12, 1, 4]
	]:
		m.column(at[0], at[1], at[2], 0, at[3] - 1)
		m.column(at[0], at[1], at[2] - 1, at[3], at[3])
	m.fill(1, 0, -12, 3, 2, -10, "rock")
	m.fill(6, 0, -7, 8, 1, -5, "rock")
	m.fill(0, 0, -16, 1, 4, -14, "rock")
	# 鞍部の口の、くぐれる岩の門
	m.fill(0, 0, 5, 1, 7, 7, "rock")
	m.fill(7, 0, 5, 8, 7, 7, "rock")
	m.fill(0, 6, 5, 8, 8, 7, "rock")


## 出発点の丘。尾根の橋と、その先の旗が正面に見える。尾根へは遠く、石を持って来ても届かない。
func _lookout() -> void:
	m.column(1, 36, 7, -2, HILL - 1)
	m.column(8, 33, 4, -2, SHELF + 2)
	m.column(-6, 34, 4, -2, SHELF + 1)
	m.column(1, 24, 6, -2, -1)
	m.stairs(Vector2i(-1, 23), Vector2i(0, 1), 5, 0, HILL, 1)


## 南の面を西へ上がる道。途中の岩棚（4）に、溝をのぞく窓。
func _south_path() -> void:
	m.carve(-25, 0, 2, -1, 40, 6)
	m.stairs(Vector2i(-3, 2), Vector2i(-1, 0), 3, 0, SHELF)
	m.fill(-18, 0, 2, -11, SHELF - 1, 4, "rock")
	m.stairs(Vector2i(-19, 2), Vector2i(-1, 0), 3, SHELF, HALL, 1)
	m.fill(-25, 0, -3, -22, HALL - 1, 4, "rock")
	m.carve(-25, HALL, -3, -22, 40, 4)
	m.fill(-14, SHELF, 4, -13, SHELF, 4, "rock")


## 鐘の部屋（8）と、床の下の石の溝（4）。
func _bell_hall() -> void:
	m.carve(-21, HALL, -3, -21, HALL + 3, -1)
	m.carve(-20, HALL, -6, -9, HALL + 4, 0)
	m.fill(-12, HALL, -6, -12, HALL + 4, -5, "rock")
	m.fill(-20, HALL, 0, -20, HALL + 4, 0, "rock")
	m.carve(-15, HALL + 1, 1, -13, HALL + 2, 1)  # ふもとを見おろす窓
	m.carve(-16, SHELF, -1, -13, SHELF + 1, -1)
	m.carve(-16, SHELF + 1, 0, -13, SHELF + 1, 1)


## 戸の奥から尾根へ上がる道と、鞍部を見わたす広場。
func _inner_stairs() -> void:
	m.carve(-19, HALL, -7, -17, HALL + 3, -7)
	m.step(-19, -10, -17, -8, HALL + 1)
	m.stairs(Vector2i(-16, -10), Vector2i(1, 0), 3, HALL + 1, RIDGE)
	for i in 7:
		m.carve(i * 2 - 16, HALL + 2 + i, -10, i * 2 - 15, 40, -8)
	m.fill(-8, HALL + 5, -7, -1, RIDGE - 1, 1, "rock")
	m.carve(-8, RIDGE, -7, -1, 40, 1)
	m.carve(-2, RIDGE, -10, -1, 40, -8)
	m.fill(-8, RIDGE, -1, -6, RIDGE + 1, 1, "rock")


## 東の峰。尾根の上は旗への段、中は重さの板の洞くつと、鞍部を見る岩棚。
func _east() -> void:
	# 尾根のふちの高い岩。段（18）の外を回り込めない
	for x in range(9, 29):
		var fold := posmod(floori(x / 2.0) * 37, 5)
		# 旗のわきだけは、段と同じ高さまで（出発点の丘から旗が見える）
		m.fill(x, RIDGE, 2, x, FLAG - 1 if x > 17 else RIDGE + 3 + fold / 2, 3, "rock")
		m.fill(x, RIDGE, -9, x, RIDGE + 4 + fold / 2, -7, "rock")
	m.carve(9, RIDGE, -6, 17, 40, 1)
	m.fill(18, RIDGE, -7, 26, FLAG - 1, 1, "rock")
	m.carve(18, FLAG, -6, 26, 40, 0)
	m.fill(9, RIDGE, -6, 11, RIDGE + 2, -5, "rock")
	m.carve(14, 0, 4, 16, 3, 7)
	m.carve(11, 0, -3, 20, 4, 3)
	m.fill(12, 0, -1, 13, 4, 0, "rock")
	m.carve(18, 0, -12, 20, 4, -4)
	m.stairs(Vector2i(16, -12), Vector2i(-1, 0), 3, 0, SHELF)
	m.carve(17, 0, -12, 17, 4, -10)
	m.carve(9, SHELF, -12, 9, SHELF + 4, -9)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	stage.bells = [StageDef.BellSpec.new("wind_bell", Vector3(-14.5, HALL, -2.5))]
	MazeKit.pillar(stage, "ridge_gate", Vector3i(-19, HALL, -7), Vector3i(3, 4, 1), ["wind_bell"])
	var gust := CampaignKit.stone(stage, "gust_stone", Vector3i(-16, SHELF, -1))
	gust.color = OpenIslandsW2.ECHO_COLOR
	gust.tokens.append(
		StageDef.TokenSpec.new(RuleAction.Kind.RIGHT, false, TriggerMode.Kind.SIGNAL)
	)
	VariantKit.plate(stage, "ridge_socket", Vector3i(-16, SHELF, -1))
	m.socket(
		MazeKit.riser(
			stage, "saddle_bridge", Vector3i(0, 0, -4), Vector3i(9, RIDGE, 3), ["ridge_socket"]
		)
	)
	CampaignKit.stone(stage, "saddle", Vector3i(-10, HALL, -1))
	VariantKit.plate(stage, "foot_socket", Vector3i(19, 0, 0))
	m.socket(
		MazeKit.riser(
			stage, "flag_step", Vector3i(16, RIDGE, -4), Vector3i(2, 1, 3), ["foot_socket"]
		)
	)
