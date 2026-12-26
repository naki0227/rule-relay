extends RefCounted
## 砦跡（5-6）のソロ配置: 札の城の本丸。考え方と解き方は docs/stage-redesign/w5-6-ruined-fort.md。
##
## 芯: 要石は「右」と「後ろ」を持っていて、鐘が鳴るたびに自分で進む。自分には、その 2 つの力が無い。
## 要石には「右」と「後ろ」の札が 1 枚ずつ付いて止まっている。付けはずしで、どちらへ進むかを選べる。
## 札は止める物ではなく、かじになる。要石は大広間の床に切った溝を進み、分かれ道のたびに向きを選ぶ。
##
## 段: -3 = 礎の窪み、-2 = 床の溝、0 = 前庭と大広間、6 = 広間の回廊、15 = 城壁の上、24 = 天守の屋上（旗）。

const GALLERY := 6
const RAMPART := 15
const TOP := 24
const DITCH := -2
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

var m := MazeKit.new()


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
	_mechanisms(stage)
	_banners(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, 0, 42.0))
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
					AABB(Vector3(KEEP.x - 1, TOP - 0.1, KEEP.y + 4), Vector3(3, 3, 3))
				),
			]
		)
	)


# --- 地形 -------------------------------------------------------------------


## 前庭。低い外壁と、崩れかけた柱の並ぶ道。
func _bailey() -> void:
	for z in range(14, 47):
		var half := 19 - maxi(0, z - 31) - (3 if z > 42 else 0)
		m.fill(-half, -4, z, half, -1, z, "grass")
	m.paint(-2, 14, 2, 46, -1, "brick")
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
				m.fill(x, GALLERY - 1, z, x, GALLERY - 1, z, "brick")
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
	for side: int in [-13, 13]:
		m.windows(
			Vector3i(-6, GALLERY + 2, side),
			Vector3i(4, 0, 0),
			4,
			Vector3i(0, 0, -signi(side)),
			3,
			3
		)
	m.windows(Vector3i(-13, GALLERY + 2, 0), Vector3i(0, 0, 4), 3, Vector3i(1, 0, 0), 3, 3)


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
	m.arc_fill(m.arc(at, Vector2(0, 4.6), 25, 155), TOP - 1, TOP - 1, "brick")
	m.arch(11, -9, 13, -7, 0, 4, true)
	m.carve(13, 0, -9, 15, 3, -7)
	m.carve(11, RAMPART, -12, 15, RAMPART + 3, -11)
	for y: int in [8, 19]:
		m.windows(Vector3i(KEEP.x, y, KEEP.y + 7), Vector3i.ZERO, 1, Vector3i(0, 0, -1), 3, 3)
		m.windows(Vector3i(KEEP.x + 7, y, KEEP.y), Vector3i.ZERO, 1, Vector3i(-1, 0, 0), 3, 3)


## 正面の門と、門の両わきの塔。
func _front() -> void:
	m.arch(-2, 11, 2, 13, 0, 6)
	for x: int in [-5, 5]:
		m.tower(x, 14, 2, -4, RAMPART + 3, 4)
	for x: int in [-14, 14]:
		m.tower(x, 14, 3, -4, RAMPART + 4, 5)
	m.carve(-12, RAMPART, 11, 12, RAMPART + 3, 12)
	# 吹き抜けに渡した梁から、鳴り続ける鐘を吊る（床からも回廊からも梁の上からも手が届かない）
	m.fill(-10, RAMPART - 1, 0, 10, RAMPART - 1, 0, "brick")
	m.fill(-1, 9, 0, 1, RAMPART - 2, 0, "brick")
	m.carve(0, 10, 0, 0, RAMPART - 3, 0)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	var keystone := CampaignKit.stone(stage, "keystone", Vector3i(-9, GALLERY, -8))
	keystone.color = StageParts.SIGN_COLOR
	for action: RuleAction.Kind in [RuleAction.Kind.RIGHT, RuleAction.Kind.BACK]:
		keystone.tokens.append(StageDef.TokenSpec.new(action, false, TriggerMode.Kind.SIGNAL))
		StageParts.sign(keystone.tokens, action)
	var chime := MechanismSpecs.LeverSpec.new("chime", Vector3(0.5, 10, 0.5))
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
	for x: float in [-9.0, 10.0]:
		SpatialLandmarks.cloth(stage, Vector3(x, 13.0, 14.0), Vector3.BACK, Vector2(2.0, 7.0))
	for x: float in [-6.5, 0.5, 7.5]:
		SpatialLandmarks.cloth(stage, Vector3(x, 13.0, -10.0), Vector3.BACK, Vector2(1.8, 5.0))
	for z: float in [-5.5, 0.5, 6.5]:
		SpatialLandmarks.cloth(stage, Vector3(-10.0, 13.0, z), Vector3.RIGHT, Vector2(1.8, 5.0))
