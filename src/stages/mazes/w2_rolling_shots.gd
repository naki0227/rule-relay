extends RefCounted
## 転がる玉（2-4）のソロ配置: 岩山の中を、頂から谷底まで石が転がり落ちる道（docs/stage-redesign/w2-4-w2-rolling-shots.md）。
##
## 段: 0 = 谷底と洞くつ、2 = 石の道の下の角、8 = 岩棚の道と角の部屋、10 = 部屋の奥の棚、16 = 頂の広場と鐘の間、8 = 旗の岩。
## 人は外の道、石は中の道。角ごとに、人の道から手の届く窓がある。
## 頂の道の途中に落とし穴。鐘が鳴っている 5 秒だけふたが上がる。

const J := RuleAction.Kind.JUMP
const ROAD := 8
const LEDGE := 10
const TOP := 16
## 石の道の、いちばん下の段。
const LOW := 2
## 石の道の行と列。
const RUN_Z := -12
const TURN_Z := -7
const SHAFT_X := 11

const GUIDE := "石が転がっているあいだ、自分は何をしていられるだろう"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([J]))
	m.grass_from = ROAD
	_ground()
	_mountain()
	_road()
	_corner_room()
	_summit()
	_caves()
	_runs()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-6.5, 0, 31.5))
	stage.checkpoints = [
		Vector3(17.5, ROAD, -1.5),
		Vector3(-7.5, TOP, -9.5),
		Vector3(15.5, 0, 3.5),
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(4, ROAD - 0.1, 11), Vector3(5, 3, 5)), {}, ["isle_bell"]
	)
	stage.target_minutes = 13


# --- 地形 -------------------------------------------------------------------


func _ground() -> void:
	for x in range(-28, 29):
		for z in range(-26, 26):
			var wave := sin(x * 0.55) * 1.6 + sin(x * 0.23 + 1.0) * 2.0
			if pow(x / 28.0, 2) + pow(z / (25.0 + wave * 0.6), 2) < 1.04:
				m.fill(x, -2, z, x, -1, z, "rock")
	# 南へ突き出た岬。ここから、旗の岩と岩山がひと目で見わたせる
	m.column(-7, 30, 6, -2, -1)
	m.column(-6, 24, 6, -2, -1)
	m.column(-13, 32, 2, 0, 1)
	m.column(0, 29, 1, 0, 1)


## 東西に長い岩山。端は丸く、ふちは縦のひだになって外ほど低い（道からは 3 以上高い）。東の肩は一段下がる。
func _mountain() -> void:
	for x in range(-25, 26):
		var fold := posmod(floori(x / 2.0) * 37, 7)
		var crest := TOP + 2 + (fold % 3 if absi(x) > 5 else 0) - (4 if x > 17 else 0)
		for z in range(-23, -3):
			var edge := minf(z + 23.5 - fold % 3, 25.6 - absf(x) - pow(absf(z + 13) / 7.0, 2))
			if edge < 0.0:
				continue
			var top := crest
			if edge < 4.0:
				top = mini(crest, 11 + fold / 2 + roundi(edge * 1.6))
			if z > -7 and x > -20:
				top = mini(top, crest + 1 - (z + 7) * (1 + fold % 2) - fold)
			m.fill(x, 0, z, x, maxi(top, ROAD + 3) - 1, z, "rock")
	m.column(-19, -14, 3, TOP, TOP + 3)
	m.column(-19, -14, 2, TOP + 4, TOP + 6)
	m.column(9, -20, 2, TOP, TOP + 3)
	m.fill(12, ROAD, -18, 21, ROAD + 5, -5, "rock")
	# 旗の岩（8）。二股の根もとをくぐれる
	m.column(6, 13, 3, 0, ROAD - 1)
	m.carve(6, 0, 9, 6, 3, 17)
	# 谷の向こう岸の岩。低い段は、石を載せれば足場になる
	m.fill(-2, 0, 11, 1, 1, 14, "rock")
	for at: Array in [
		[-18, 12, 3, 7], [-15, 9, 2, 4], [-20, 7, 2, 10], [21, 10, 3, 9], [18, 14, 2, 5]
	]:
		m.column(at[0], at[1], at[2], 0, at[3] - 1)
		m.column(at[0], at[1], at[2] - 1, at[3], at[3] + 1)
	m.fill(11, 0, 19, 14, 0, 21, "rock")
	m.fill(-13, 0, 16, -11, 2, 18, "rock")


## 谷底から岩棚（8）へ上がる階段と、岩棚の道。旗の岩へは 10 マス。
func _road() -> void:
	m.fill(-20, 0, -3, 18, 3, -1, "rock")
	m.carve(-20, 0, -3, 18, 40, -1)
	m.stairs(Vector2i(-20, -3), Vector2i(1, 0), 3, 0, ROAD)
	m.fill(-4, 0, -3, 19, ROAD - 1, -1, "rock")


## 角の部屋（8）と、その奥の一段高い棚（10）。棚から頂へ、岩の中の階段。
func _corner_room() -> void:
	m.carve(14, ROAD, -6, 16, ROAD + 3, -4)
	m.carve(13, ROAD, -14, 17, ROAD + 4, -6)
	m.carve(13, LEDGE, -17, 17, LEDGE + 3, -15)
	m.stairs(Vector2i(12, -17), Vector2i(-1, 0), 3, LEDGE, TOP, 2, 4)
	m.carve(-4, TOP, -17, 0, 40, -15)
	# 棚から北の空を見る窓
	m.carve(15, LEDGE + 1, -22, 16, LEDGE + 3, -18)


## 頂の広場（石がある）と、石の道にそった鐘の間。
func _summit() -> void:
	m.fill(-16, ROAD, -17, 0, TOP - 1, -7, "rock")
	m.fill(1, ROAD, -14, 4, TOP - 1, -7, "rock")
	m.carve(-14, TOP, -16, -4, 40, -8)
	m.carve(-15, TOP, -13, -4, 40, -10)
	m.fill(-3, TOP, -14, 12, TOP + 1, -11, "rock")
	m.fill(-3, TOP, -6, 4, TOP + 1, -6, "rock")
	m.carve(-3, TOP, -10, 3, 40, -7)
	m.fill(-13, TOP, -16, -11, TOP + 2, -15, "rock")


## 谷底の洞くつ。東は石の道の下の角、西は落とし穴の底。
func _caves() -> void:
	m.carve(13, 0, -9, 16, 3, -1)
	m.carve(-3, 0, -15, 3, 4, -10)
	m.carve(-28, 0, -13, -4, 3, -11)
	m.carve(-12, 0, -16, -9, 5, -8)
	m.carve(-13, 0, -7, -11, 2, -1)  # 階段の下をくぐって谷へ


## 石を転がす細い道（幅 1・高さ 2）と、手を伸ばす窓（高さ 1。石も人も通れない）。
func _runs() -> void:
	m.carve(-3, TOP, RUN_Z, SHAFT_X, TOP + 1, RUN_Z)
	m.carve(-2, TOP + 1, -11, 3, TOP + 1, -11)  # 鐘の間から道をのぞく窓
	m.carve(0, 0, RUN_Z, 1, TOP, RUN_Z)  # 落とし穴
	m.carve(SHAFT_X, ROAD, RUN_Z, SHAFT_X, TOP, RUN_Z)
	m.carve(12, ROAD + 1, RUN_Z - 1, 12, ROAD + 1, RUN_Z + 1)
	m.carve(SHAFT_X, ROAD, RUN_Z, SHAFT_X, ROAD + 1, TURN_Z)
	m.carve(SHAFT_X, LOW, TURN_Z, SHAFT_X, ROAD, TURN_Z)
	m.carve(-2, LOW, TURN_Z, SHAFT_X, LOW + 1, TURN_Z)
	# 下の角の口。中からは出られ、洞くつの床からは 3 高くて入れない
	m.carve(12, LOW + 1, TURN_Z, 12, LOW + 2, TURN_Z)
	m.carve(SHAFT_X, LOW, TURN_Z, SHAFT_X, LOW + 3, TURN_Z)
	for x: int in [-2, 5]:
		m.carve(x, LOW + 1, -6, x + 1, LOW + 1, -1)  # 谷から、下の道をのぞく窓
	# 足場の石の道: 部屋の東の壁の中を、北へ、それから西へ
	m.carve(20, ROAD, -14, 20, ROAD + 1, -7)
	m.carve(18, ROAD, -14, 20, ROAD + 1, -14)
	m.carve(18, ROAD + 1, -8, 20, ROAD + 1, -7)
	m.carve(18, ROAD + 1, -12, 20, ROAD + 1, -11)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	stage.bells = [StageDef.BellSpec.new("isle_bell", Vector3(2.5, TOP, -8.5))]
	CampaignKit.stone(stage, "rolling_step", Vector3i(20, ROAD, -7))
	CampaignKit.stone(stage, "rolling_rock", Vector3i(-10, TOP, RUN_Z))
	m.socket(
		MazeKit.riser(stage, "pit_cover", Vector3i(0, 0, RUN_Z), Vector3i(2, TOP, 1), ["isle_bell"])
	)
	VariantKit.plate(stage, "rolling_socket", Vector3i(-2, LOW, TURN_Z))
	m.socket(
		MazeKit.riser(
			stage, "rolling_span", Vector3i(5, 0, 0), Vector3i(3, ROAD, 10), ["rolling_socket"]
		)
	)
	VariantKit.hint(stage, Vector3(16.5, ROAD, -7.5), "push", "左クリック", "石に動く力を貸す")
