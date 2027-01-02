extends RefCounted
## 砦跡（5-6）のソロ配置: 札の城の本丸。考え方と解き方は docs/stage-redesign/w5-6-ruined-fort.md。
##
## 芯: 要石は「右」と「後ろ」を持っていて、鐘が鳴るたびに自分で進む。自分には、その 2 つの力が無い。
## 要石には「右」と「後ろ」の札が 1 枚ずつ付いて止まっている。付けはずしで、どちらへ進むかを選べる。
## 札は止める物ではなく、かじになる。要石は大広間の床に切った溝を進み、分かれ道のたびに向きを選ぶ。
##
## 段: -3 = 礎の窪み、-2 = 床の溝、0 = 前庭と大広間、6 = 広間の回廊、15 = 城壁の上、21 = 天守の屋上（旗）。

const GALLERY := 6
const RAMPART := 15
const TOP := 21
const DITCH := -2
const CHIME := 12
const KEEP := Vector2i(18, -10)
const HOLLOW := Vector2i(6, 4)
const WEST_TOWER := Vector2i(-18, -8)

## 床の溝 [始点, 終点]（x, z）。曲がり角と分かれ道は端どうしが重なる。
const DITCHES: Array[Array] = [
	[Vector2i(-8, -8), Vector2i(8, -8)],
	[Vector2i(-5, -8), Vector2i(-5, 8)],
	[Vector2i(-1, -8), Vector2i(-1, 4)],
	[Vector2i(-1, -2), Vector2i(3, -2)],
	[Vector2i(-1, 4), Vector2i(6, 4)],
	[Vector2i(3, 4), Vector2i(3, 7)],
	[Vector2i(-5, 8), Vector2i(6, 8)],
	[Vector2i(6, 4), Vector2i(6, 8)],
]
## 溝の上がり口 [溝の始点, 終点, 段を付ける側]。落ちても、横の段から上がれる。
const EXITS: Array[Array] = [
	[Vector2i(-8, -8), Vector2i(-7, -8), Vector2i(0, 1)],
	[Vector2i(-4, -8), Vector2i(-2, -8), Vector2i(0, 1)],
	[Vector2i(6, -8), Vector2i(8, -8), Vector2i(0, 1)],
	[Vector2i(-5, 0), Vector2i(-5, 2), Vector2i(-1, 0)],
	[Vector2i(-1, -6), Vector2i(-1, -4), Vector2i(1, 0)],
	[Vector2i(1, -2), Vector2i(3, -2), Vector2i(0, 1)],
	[Vector2i(-1, 2), Vector2i(-1, 4), Vector2i(-1, 0)],
	[Vector2i(0, 4), Vector2i(1, 4), Vector2i(0, 1)],
	[Vector2i(3, 6), Vector2i(3, 7), Vector2i(-1, 0)],
	[Vector2i(6, 7), Vector2i(6, 8), Vector2i(1, 0)],
]

const GUIDE := "要石は自分で進める。行かせたくない向きだけを、札でふさごう"

var m := CastleKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, [RuleAction.Kind.FORWARD, RuleAction.Kind.LEFT, RuleAction.Kind.JUMP])
	_bailey()
	_hall()
	_ditches()
	_west_tower()
	_great_tower()
	_front()
	_breach()
	_outer_walls(stage)
	_mechanisms(stage)
	_banners(stage)
	_rooms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, 0, 46.0))
	stage.first_look = Vector3(KEEP.x + 0.5, TOP + 4, KEEP.y + 5.5)
	stage.checkpoints = [Vector3(6.5, 0, 1.5), Vector3(0.5, RAMPART, -11.0)]
	stage.clear_condition = _clear(stage)
	stage.target_minutes = 20


func _clear(stage: StageDef) -> ClearCondition:
	var hollow := AABB(Vector3(HOLLOW.x, DITCH - 1.2, HOLLOW.y), Vector3(1, 1.2, 1))
	return (
		ClearCondition
		. all_of(
			[
				ClearCondition.activate(stage.bells[0].key),
				ClearCondition.carry_object("keystone", hollow).titled("要石を窪みへ"),
				ClearCondition.all_at_goal(
					AABB(Vector3(KEEP.x - 1, TOP + 1.9, KEEP.y + 4), Vector3(3, 3, 3))
				),
			]
		)
	)


# --- 地形 -------------------------------------------------------------------


## 前庭。低い外壁と、崩れかけた柱の並ぶ道。
func _bailey() -> void:
	for z in range(14, 51):
		var half := maxi(19 - maxi(0, z - 31), 5 if z < 47 else 52 - z)
		m.fill(-half, -4, z, half, -1, z, "grass")
	m.paint(-2, 14, 2, 50, -1, "brick")
	for side: int in [-1, 1]:
		m.fill(19 * side, 0, 14, 19 * side, 2, 30, "brick")
		m.battlement(19 * side, 14, 19 * side, 30, 3, 0, 1)
		for i in 4:
			var tall := [2, 1, 3, 1][(i + (1 if side > 0 else 0)) % 4] as int
			m.fill(5 * side, 0, 17 + i * 4, 5 * side, tall, 17 + i * 4, "brick")
		m.fill(mini(9 * side, 14 * side), 0, 25, maxi(9 * side, 14 * side), 1, 25, "leaf")
		m.fill(mini(9 * side, 14 * side), 0, 18, maxi(9 * side, 14 * side), 1, 18, "leaf")


## 大広間の吹き抜け。壁の上は城壁の道、壁ぎわを回廊がひと回りする。
func _hall() -> void:
	m.fill(-13, -5, -13, 13, RAMPART - 1, 13, "brick")
	m.carve(-10, 0, -10, 10, MazeKit.SKY, 10)
	for z in range(-10, 11):
		for x in range(-10, 11):
			if absi(x) >= 8 or absi(z) >= 8:
				m.fill(x, GALLERY - 1, z, x, GALLERY - 1, z, "timber")
	for x: int in [-10, -4, 4, 10]:
		for z: int in [-10, 10]:
			m.fill(x, 0, z, x, RAMPART - 3, z, "brick")
	for z: int in [-3, 3]:
		for x: int in [-10, 10]:
			m.fill(x, 0, z, x, RAMPART - 3, z, "brick")
	for x in range(-10, 11):
		for z in range(-10, 11):
			if absi(x) == 10 or absi(z) == 10:
				m.fill(x, RAMPART - 2, z, x, RAMPART - 1, z, "brick")
	m.battlement(-13, 13, 13, 13, RAMPART)
	m.battlement(-13, -13, 13, -13, RAMPART)
	m.battlement(-13, -12, -13, 12, RAMPART)
	m.battlement(13, -1, 13, 12, RAMPART)


func _ditches() -> void:
	for run in DITCHES:
		var a := run[0] as Vector2i
		var b := run[1] as Vector2i
		m.carve(a.x, DITCH, a.y, b.x, -1, b.y)
		m.paint(a.x, a.y, b.x, b.y, DITCH - 1, "slate")
	for slot in EXITS:
		var a := slot[0] as Vector2i
		var b := slot[1] as Vector2i
		var side := slot[2] as Vector2i
		m.carve(a.x, -1, a.y, b.x, -1, b.y)
		var c := a + side
		var d := b + side
		m.carve(mini(a.x, c.x), -1, mini(a.y, c.y), maxi(b.x, d.x), -1, maxi(b.y, d.y))
	# 礎の窪み。まわりは 1 段低い石の床
	m.carve(HOLLOW.x - 1, -1, HOLLOW.y - 1, HOLLOW.x + 1, -1, HOLLOW.y + 1)
	m.carve(HOLLOW.x, DITCH - 1, HOLLOW.y, HOLLOW.x, DITCH, HOLLOW.y)
	# 要石が回廊から溝へ落ちる穴と、南へそれない縁石
	m.carve(-8, GALLERY - 1, -8, -8, GALLERY - 1, -8)
	m.fill(-9, GALLERY, -7, -8, GALLERY, -7, "brick")


func _west_tower() -> void:
	var at := WEST_TOWER
	m.tower(at.x, at.y, 5, -5, RAMPART + 4, 6)
	m.shaft(at.x, at.y, 4, 0, RAMPART + 1)
	m.column(at.x, at.y, 1, 0, RAMPART + 2, "brick")
	m.spiral(at, Vector2(1.3, 4.6), 60, 60, Vector2i(1, GALLERY), "brick")
	m.arch(-13, -9, -11, -7, 0, 4, true)
	m.arch(-13, -9, -11, -7, GALLERY, 4, true)
	m.carve(-15, 0, -9, -13, 3, -7)
	m.carve(-15, GALLERY, -9, -13, GALLERY + 3, -7)


## 天守。大広間の東の戸から入り、15 で城壁の上へ出て、24 の屋上まで上がる。
func _great_tower() -> void:
	var at := KEEP
	m.tower(at.x, at.y, 7, -5, TOP)
	m.shaft(at.x, at.y, 4, 0, MazeKit.SKY)
	m.column(at.x, at.y, 1, 0, TOP - 1, "brick")
	m.spiral(at, Vector2(1.3, 4.6), 135, -45, Vector2i(1, TOP), "brick")
	m.arc_fill(m.arc(at, Vector2(0, 4.6), 160, 292), TOP - 1, TOP - 1, "brick")
	# 旗の台は 2 段高く、南の胸壁には歯を立てない（出発点から見える）
	m.fill(at.x - 1, TOP, at.y + 4, at.x + 1, TOP + 1, at.y + 6, "brick")
	m.fill(at.x - 2, TOP, at.y + 5, at.x - 2, TOP, at.y + 6, "brick")
	m.fill(at.x + 2, TOP, at.y + 5, at.x + 2, TOP, at.y + 6, "brick")
	m.carve(at.x - 4, TOP + 1, at.y + 7, at.x + 4, TOP + 1, at.y + 8)
	m.arch(11, -9, 13, -7, 0, 4, true)
	m.carve(13, 0, -9, 15, 3, -7)
	m.carve(11, RAMPART, -12, 15, RAMPART + 3, -11)
	m.windows(Vector3i(KEEP.x + 3, 5, KEEP.y + 6), Vector3i.ZERO, 1, Vector3i(0, 0, -1), 3, 3)


## 正面の門と、門の両わきの塔。
func _front() -> void:
	m.arch(-2, 11, 2, 13, 0, 6)
	for x: int in [-5, 5]:
		m.tower(x, 14, 2, -4, RAMPART + 3, 4)
	m.tower(-14, 14, 3, -4, RAMPART + 4, 5)
	m.tower(14, 14, 3, -4, 7)  # 東の塔は崩れて低い。その向こうに天守の旗が見える
	m.carve(-12, RAMPART, 11, 12, RAMPART + 3, 12)
	# 吹き抜けに渡した梁から、鳴り続ける鐘を吊る（床からも回廊からも梁の上からも手が届かない）
	for z: int in [-5, 0, 5]:
		m.fill(-10, RAMPART - 1, z, 10, RAMPART - 1, z, "timber")
	m.fill(-1, 11, 0, 1, RAMPART - 2, 0, "timber")
	m.carve(0, CHIME, 0, 0, RAMPART - 2, 0)
	m.fill(-2, RAMPART, 0, 2, RAMPART + 1, 0, "slate")  # 梁の真上に立てないようにする屋根


## 崩れた東南の角。出発点から天守の旗が見え、広間に日が入る。上の道（15 m）とは 5 m の差がある。
func _breach() -> void:
	m.carve(8, 10, 6, 13, MazeKit.SKY, 13)
	m.carve(10, 9, 6, 13, 9, 9)
	m.carve(8, 9, 12, 10, 9, 13)


## 東と北の外壁: 裾の石垣、控え壁、張り出した木のやぐら、矢狭間、旗布。
func _outer_walls(stage: StageDef) -> void:
	m.fill(14, -5, -2, 14, 0, 10, "brick")
	m.fill(-11, -5, -14, 10, 0, -14, "brick")
	for z: int in [-2, 3, 7]:
		var top := 11 if z < 6 else 7
		m.fill(14, 0, z, 14, top, z, "brick")
		m.fill(14, top + 1, z, 14, top + 1, z, "slate")
	for x: int in [-10, -4, 4, 10]:
		m.fill(x, 0, -14, x, 11, -14, "brick")
		m.fill(x, 12, -14, x, 12, -14, "slate")
	m.fill(14, 13, -1, 14, RAMPART, 3, "timber")
	m.fill(14, RAMPART + 1, -1, 14, RAMPART + 1, 3, "slate")
	m.fill(-3, 13, -14, 3, RAMPART, -14, "timber")
	m.fill(-3, RAMPART + 1, -14, 3, RAMPART + 1, -14, "slate")
	m.windows(Vector3i(-7, 3, -13), Vector3i(7, 0, 0), 3, Vector3i(0, 0, 1), 1, 2)
	SpatialLandmarks.cloth(stage, Vector3(14.0, 8.6, 5.5), Vector3.RIGHT, Vector2(2.0, 5.0))
	# 天守にも、出発点へ向いた大きな旗布と、東と北の旗布
	SpatialLandmarks.cloth(stage, Vector3(18.5, 18.4, -2.0), Vector3.BACK, Vector2(3.0, 8.0))
	SpatialLandmarks.cloth(stage, Vector3(26.0, 18.4, -9.5), Vector3.RIGHT, Vector2(3.0, 8.0))
	SpatialLandmarks.cloth(stage, Vector3(18.5, 18.4, -17.0), Vector3.FORWARD, Vector2(3.0, 8.0))
	for x: float in [-8.5, 9.0]:
		SpatialLandmarks.cloth(stage, Vector3(x, 7.4, -13.0), Vector3.FORWARD, Vector2(1.6, 4.0))


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	var keystone := CampaignKit.stone(stage, "keystone", Vector3i(-9, GALLERY, -8))
	keystone.color = StageParts.SIGN_COLOR
	for action: RuleAction.Kind in [RuleAction.Kind.RIGHT, RuleAction.Kind.BACK]:
		keystone.tokens.append(StageDef.TokenSpec.new(action, false, TriggerMode.Kind.SIGNAL))
		StageParts.sign(keystone.tokens, action)
	var chime := MechanismSpecs.LeverSpec.new("chime", Vector3(0.5, CHIME, 0.5))
	chime.start_on = true
	chime.signal_radius = 30.0
	stage.mechanisms.levers.append(chime)
	CampaignKit.stone(stage, "stair_stone", Vector3i(-7, 0, 6))
	VariantKit.plate(stage, "ditch_plate", Vector3i(-9, 0, -2))
	MazeKit.pillar(stage, "ditch_gate", Vector3i(1, DITCH, 8), Vector3i(1, 1, 1), ["ditch_plate"])
	VariantKit.plate(stage, "hollow_plate", Vector3i(HOLLOW.x, DITCH - 1, HOLLOW.y))
	m.socket(
		MazeKit.pillar(stage, "keep_gate", Vector3i(11, 0, -9), Vector3i(1, 4, 3), ["hollow_plate"])
	)
	stage.bells = [StageDef.BellSpec.new("keep_bell", Vector3(-10.5, RAMPART, 12.0))]
	VariantKit.hint(stage, Vector3(-9.0, GALLERY, -9.5), "recall", "F", "札はまとめて取れる。いらない方は、付け直そう")


func _banners(stage: StageDef) -> void:
	for x: float in [-4.5, 5.5]:
		SpatialLandmarks.cloth(stage, Vector3(x, 12.0, 17.0), Vector3.BACK, Vector2(2.2, 7.0))
	SpatialLandmarks.cloth(stage, Vector3(-9.0, 13.0, 14.0), Vector3.BACK, Vector2(2.0, 7.0))
	# 広間の柱の、回廊の高さの細い旗布
	for x: float in [-3.5, 4.5]:
		SpatialLandmarks.cloth(stage, Vector3(x, 12.4, -9.0), Vector3.BACK, Vector2(0.8, 3.6))
		SpatialLandmarks.cloth(stage, Vector3(x, 12.4, 10.0), Vector3.FORWARD, Vector2(0.8, 3.6))
	for z: float in [-2.5, 3.5]:
		SpatialLandmarks.cloth(stage, Vector3(-9.0, 12.4, z), Vector3.RIGHT, Vector2(0.8, 3.6))


## 大広間の内装: 天守の門へ続くじゅうたん、柱の燭台、梁のつり燭台、回廊のステンドグラス。
func _rooms(stage: StageDef) -> void:
	m.paint(-1, 9, 1, 13, -1, "carpet")
	m.paint(2, 9, 9, 10, -1, "carpet")
	m.paint(8, -6, 9, 8, -1, "carpet")
	m.paint(8, -9, 13, -7, -1, "carpet")
	for x: float in [-3.5, 4.5]:
		CastleKit.sconce(stage, Vector3(x, 3.0, -9.0), Vector3.BACK)
		CastleKit.sconce(stage, Vector3(x, 3.0, 10.0), Vector3.FORWARD)
	for z: float in [-2.5, 3.5]:
		CastleKit.sconce(stage, Vector3(-9.0, 3.0, z), Vector3.RIGHT)
		CastleKit.sconce(stage, Vector3(10.0, 3.0, z), Vector3.LEFT)
	for z: float in [-4.5, 5.5]:
		CastleKit.chandelier(stage, Vector3(0.5, RAMPART - 1, z), 2.6, 1.6)
	# 塔の芯柱の燭台（らせん階段の 1 回りごと）
	for y: float in [6.4, 14.4]:
		CastleKit.sconce(stage, Vector3(KEEP.x + 2, y, KEEP.y + 0.5), Vector3.RIGHT)
	for y: float in [10.4, 18.4]:
		CastleKit.sconce(stage, Vector3(KEEP.x - 1, y, KEEP.y + 0.5), Vector3.LEFT)
	CastleKit.sconce(stage, Vector3(WEST_TOWER.x - 1, 5.4, WEST_TOWER.y + 0.5), Vector3.LEFT)
	CastleKit.sconce(stage, Vector3(WEST_TOWER.x + 2, 8.4, WEST_TOWER.y + 0.5), Vector3.RIGHT)
	var low := GALLERY + 2
	for x: int in [-8, -1, 6]:
		m.glass_window(stage, Vector3i(x, low, -11), Vector3i(x + 2, low + 3, -11), Vector3i.BACK)
	m.glass_window(stage, Vector3i(-11, low, -1), Vector3i(-11, low + 3, 1), Vector3i.RIGHT)
	m.glass_window(stage, Vector3i(11, low, 0), Vector3i(11, low + 3, 2), Vector3i.LEFT)
	m.glass_window(stage, Vector3i(-1, low, 11), Vector3i(1, low + 3, 11), Vector3i.FORWARD)
	m.glass_window(stage, Vector3i(-8, low, 11), Vector3i(-6, low + 3, 11), Vector3i.FORWARD, false)
