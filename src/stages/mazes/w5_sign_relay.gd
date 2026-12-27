extends RefCounted
## 札の受け渡し（5-5）のソロ配置: 堀に囲まれた城の正面。考え方と解き方は docs/stage-redesign/w5-5-w5-sign-relay.md。
##
## 芯: 門の上の石は、鳴り続ける鐘に追われて東へ戻ろうとする。西へ寄せて「右」を禁じると橋の板に留まる。
## 橋が上がっている間は、城の内がわの門が閉まり、屋上への門が開く。1 枚の札を、付けて渡り、外して入り、
## 上の通路から見つけた同じ石へもう一度付ける。
##
## 段: 0 = 岸・門の通路・中庭、4 = 橋の石の部屋、5 = 城壁の中の通路、10 = 城壁の上、16 = 門の屋上の旗。

const HALL := 5
const RAMPART := 10
const ROOF := 16
const R := RuleAction.Kind.RIGHT

const GUIDE := "橋が上がったとき、ほかの門はどうなっただろう"

var m := CastleKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_bank()
	_walls()
	_towers()
	_gatehouse()
	_moat(stage)
	_mechanisms(stage)
	_banners(stage)
	_rooms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, 0, 38.0))
	stage.first_look = Vector3(0.5, ROOF + 2, -0.5)
	stage.checkpoints = [Vector3(0.5, 0, -10.5), Vector3(15.5, RAMPART, -2.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-3, ROOF - 0.1, -2), Vector3(7, 3, 3)),
		{"relay_lamb": AABB(Vector3(-11, 1.5, 16), Vector3(2, 2, 2))}
	)
	stage.target_minutes = 14


# --- 地形 -------------------------------------------------------------------


func _bank() -> void:
	# 南の長い参道から、屋上の旗まで見通せる
	for z in range(12, 43):
		var half := maxi(24 - maxi(0, z - 17) * 3 / 2, 5 if z < 39 else 43 - z)
		m.fill(-half, -3, z, half, -1, z, "grass")
	# 道の両脇の、刈り込んだ生け垣
	for side: int in [-1, 1]:
		m.fill(5 * side, 0, 20, 5 * side, 1, 26, "leaf")
		m.fill(mini(6 * side, 9 * side), 0, 20, maxi(6 * side, 9 * side), 1, 20, "leaf")
		m.column(17 * side, 17, 2, 0, 1, "leaf")
		m.column(17 * side, 17, 1, 2, 3, "leaf")
	# ひつじの台。2 段の石
	m.fill(-13, 0, 15, -8, 0, 18, "brick")
	m.fill(-11, 1, 16, -10, 1, 17, "brick")


## 城壁と中庭。壁の中に高さ 5 の通路、上に高さ 10 の胸壁の道。
func _walls() -> void:
	m.fill(-27, -3, -22, 27, -1, 1, "brick")
	m.fill(-26, 0, -5, 26, RAMPART - 1, 1, "brick")
	for side: int in [-1, 1]:
		m.fill(mini(20 * side, 24 * side), 0, -21, maxi(20 * side, 24 * side), 8, -6, "brick")
		m.battlement(24 * side, -21, 24 * side, -9, 9)
	m.fill(-24, 0, -22, 24, 8, -18, "brick")
	m.battlement(-24, -22, 24, -22, 9)
	m.fill(-6, 0, -23, 6, 12, -17, "brick")
	m.battlement(-6, -17, 6, -17, 13)
	m.battlement(-6, -23, 6, -23, 13)
	m.windows(Vector3i(-4, 3, -17), Vector3i(4, 0, 0), 3, Vector3i(0, 0, -1), 1, 4)
	m.windows(Vector3i(-17, 3, -18), Vector3i(4, 0, 0), 3, Vector3i(0, 0, -1), 1, 3)
	m.windows(Vector3i(9, 3, -18), Vector3i(4, 0, 0), 3, Vector3i(0, 0, -1), 1, 3)
	# 壁の中の通路と、堀を見る細い窓
	m.carve(-24, HALL, -4, 24, HALL + 3, -2)
	m.windows(Vector3i(-20, HALL + 1, 1), Vector3i(4, 0, 0), 4, Vector3i(0, 0, -1), 3)
	m.windows(Vector3i(9, HALL + 1, 1), Vector3i(4, 0, 0), 4, Vector3i(0, 0, -1), 3)
	m.battlement(-26, 1, 26, 1, RAMPART)
	m.battlement(-20, -5, 20, -5, RAMPART)
	# 中庭: 井戸と生け垣
	m.column(9, -12, 2, 0, 0, "brick")
	m.carve(9, 0, -12, 9, 0, -12)
	for x: int in [-9, 14]:
		m.fill(x, 0, -14, x + 1, 1, -10, "leaf")


## 東西の丸い塔。西は中庭から壁の中の通路へ、東は通路から城壁の上へ。
func _towers() -> void:
	for x: int in [-26, 26]:
		m.tower(x, -2, 6, -3, ROOF, 7)
		m.windows(Vector3i(x, 12, 5), Vector3i(0, 0, 0), 1, Vector3i(0, 0, -1), 1, 3)
	m.shaft(-26, -2, 4, 0, 12)
	m.column(-26, -2, 1, 0, 12, "brick")
	m.spiral(Vector2i(-26, -2), Vector2(1.3, 4.6), -100, -62, Vector2i(1, HALL), "brick")
	m.arch(-22, -10, -20, -6, 0, 4, false)
	m.carve(-24, 0, -8, -20, 3, -6)
	m.carve(-26, 0, -7, -24, 3, -5)
	m.shaft(26, -2, 4, HALL, 13)
	m.column(26, -2, 1, HALL, 13, "brick")
	m.spiral(Vector2i(26, -2), Vector2(1.3, 4.6), 250, 70, Vector2i(HALL + 1, RAMPART), "brick")
	m.carve(20, RAMPART, -4, 24, RAMPART + 2, -1)


## 門の館。下を通路が抜け、その上に橋の石の部屋、壁の中の通路、屋上への階段が重なる。
func _gatehouse() -> void:
	m.fill(-8, 0, -8, 8, ROOF - 1, 1, "brick")
	for x: int in [-9, 9]:
		m.tower(x, 1, 2, 0, ROOF + 2, 4)
	m.carve(-24, HALL, -4, 24, HALL + 3, -2)
	m.arch(-2, -8, 2, 1, 0, 4)
	m.fill(-2, 3, 0, 2, 3, 1, "brick")
	# 橋の石の部屋。正面は大きな窓、床の穴から下の通路が見える
	m.arch(-3, 0, 3, 1, 4, 4)
	m.carve(-1, 3, 0, 2, 3, 0)
	for x: int in [-1, 2]:  # 石が 2 マスだけを行き来する溝
		m.fill(x, 4, 1, x, 4, 1, "brick")
	m.carve(-1, HALL, -1, 1, HALL + 1, -1)
	# 鳴り続ける鐘は、正面の壁の手の届かない窓に置く（止めると、札が要らなくなる）
	m.carve(-1, 11, 0, 1, 13, 1)
	# 屋上への階段。入口の門が沈む先に、下の通路が来ないよう北へずらす
	m.carve(6, RAMPART, -4, 8, RAMPART + 3, -2)
	m.carve(5, RAMPART, -7, 7, RAMPART + 3, -2)
	m.stairs(Vector2i(4, -7), Vector2i(-1, 0), 3, RAMPART, ROOF, 2, RAMPART)
	for i in ROOF - RAMPART:
		m.carve(3 - i * 2, RAMPART + i + 1, -7, 4 - i * 2, MazeKit.SKY, -5)
	m.battlement(-8, 1, 8, 1, ROOF)
	m.carve(-3, ROOF + 1, 1, 3, ROOF + 1, 1)  # 旗の前は歯を立てない
	m.battlement(-8, -8, 8, -8, ROOF)
	m.battlement(-8, -7, -8, 0, ROOF)
	m.battlement(8, -7, 8, 0, ROOF)


func _moat(stage: StageDef) -> void:
	m.pool(stage, -30, 2, 30, 11, 0)


func _banners(stage: StageDef) -> void:
	for x: float in [-5.0, 6.0]:
		SpatialLandmarks.cloth(stage, Vector3(x, 14.0, 2.0), Vector3.BACK, Vector2(1.8, 6.0))
	for x: float in [-13.0, 14.0]:
		SpatialLandmarks.cloth(stage, Vector3(x, 8.6, -5.0), Vector3.FORWARD)
	for x: float in [-2.0, 3.0]:
		SpatialLandmarks.cloth(stage, Vector3(x, 10.0, -16.0), Vector3.BACK, Vector2(1.6, 6.0))


## 壁の中の通路は、西が旗布と木の天井の間、東がステンドグラスと燭台の間。門の下と中庭にも違いを付ける。
func _rooms(stage: StageDef) -> void:
	m.paint(-19, -3, 20, -3, HALL - 1, "carpet")
	m.fill(-20, RAMPART - 1, -4, -10, RAMPART - 1, -2, "timber")
	for x: int in [11, 15, 19]:
		m.fill(x, RAMPART - 1, -4, x, RAMPART - 1, -2, "timber")
	for x: float in [-18.0, -14.0, -10.0]:
		SpatialLandmarks.cloth(stage, Vector3(x, 8.7, -4.0), Vector3.BACK, Vector2(1.3, 2.7))
	for x: float in [-16.0, -12.0, 12.0, 16.0, 20.0]:
		CastleKit.sconce(stage, Vector3(x, HALL + 2.4, -4.0), Vector3.BACK)
	for x: float in [10.0, 14.0, 18.0]:
		CastleKit.glass(stage, Vector3(x, HALL + 0.8, -4.0), Vector3.BACK, Vector2(1.8, 2.8))
	for x: float in [10.0, 18.0]:
		CastleKit.glass(stage, Vector3(x, HALL + 0.8, -5.0), Vector3.FORWARD, Vector2(1.8, 2.8))
	# 門の下の通路
	m.paint(-1, -6, 1, 1, -1, "carpet")
	CastleKit.sconce(stage, Vector3(-2.0, 1.6, -3.5), Vector3.RIGHT)
	CastleKit.sconce(stage, Vector3(3.0, 1.6, -3.5), Vector3.LEFT)
	# 中庭の北の館の窓
	for x: float in [-3.5, 0.5, 4.5]:
		CastleKit.glass(stage, Vector3(x, 3, -17.0), Vector3.BACK, Vector2(1, 4))
	for x: float in [-16.5, -12.5, -8.5, 9.5, 13.5, 17.5]:
		CastleKit.glass(stage, Vector3(x, 3, -18.0), Vector3.BACK, Vector2(1, 3))


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	var bridge_stone := CampaignKit.stone(stage, "heavy_stone", Vector3i(1, 4, 1))
	bridge_stone.tokens.append(StageDef.TokenSpec.new(R, false, TriggerMode.Kind.SIGNAL))
	var chime := MechanismSpecs.LeverSpec.new("chime", Vector3(0.5, 11, 1.4))
	chime.start_on = true
	chime.signal_radius = 9.0
	stage.mechanisms.levers.append(chime)
	VariantKit.plate(stage, "bridge_plate", Vector3i(0, 4, 1))
	# 沈んだ橋の上に立って水の底に取り残されないよう、落ちたのと同じ深さまで沈める
	MazeKit.riser(stage, "drawbridge", Vector3i(-2, -14, 2), Vector3i(5, 14, 10), ["bridge_plate"])
	m.socket(
		MazeKit.riser(stage, "inner_gate", Vector3i(-2, 0, -8), Vector3i(5, 4, 2), ["bridge_plate"])
	)
	MazeKit.pillar(
		stage, "roof_gate", Vector3i(5, RAMPART, -7), Vector3i(1, 4, 3), ["bridge_plate"]
	)
	VariantKit.plate(stage, "lamb_plate", Vector3i(-11, 2, 16), 1, Vector2i(2, 2))
	MazeKit.pillar(stage, "tower_gate", Vector3i(-22, 0, -8), Vector3i(1, 4, 3), ["lamb_plate"])
	var lamb := CampaignKit.wish_creature(
		stage, "relay_lamb", Vector3(-5.5, 0, 14.5), Creature.MODEL_KIT
	)
	lamb.tokens.append(StageDef.TokenSpec.new(R, true))
	VariantKit.hint(stage, Vector3(0.5, 0, 14.5), "ban", "C", "札も、力と同じように投げて渡せる")
