extends RefCounted
## 押し石の小道（1-4）のソロ配置: 草原をうねって登る長い土手。考え方は docs/stage-redesign/w1-4-w1-push-path.md。
##
## ひなの道は、うねる土手の背だけ。土手には溝が 3 本切れている。人は土手の下の洞くつと切り通しをくぐって、
## 溝の横・下・上から石を入れる。溝は 2 マス幅で深さ 2。石は、上る側（遠い側）に置いたときだけ段になる。

const NEST := Vector2i(-17, -32)
const NEST_TOP := 13
const TERRACE := 9
const MESA := 13

## 土手の中心線（x, z）。北 → 東 → 北 → 西とうねる。
const LINE: Array[Vector2] = [
	Vector2(-16, 5), Vector2(-16, -10), Vector2(12, -10), Vector2(12, -31), Vector2(-17.5, -31)
]
## 土手に沿った道のり → そこから先の高さ。
const CLIMB: Array[Vector2] = [
	Vector2(1, 1),
	Vector2(4, 2),
	Vector2(12, 3),
	Vector2(22, 4),
	Vector2(28, 5),
	Vector2(35, 6),
	Vector2(42, 7),
	Vector2(49, 8),
	Vector2(56, 9),
	Vector2(63, 10),
	Vector2(69, 11),
	Vector2(80, 12),
	Vector2(86, 13)
]
## 溝の始まる道のりと、底の高さ（幅は 2）。
const TRENCHES: Array[Vector2] = [Vector2(8, 0), Vector2(19, 1), Vector2(74, 9)]

const GUIDE := "ひなが登れるのは、いつも 1 段だけ。下りるのは平気"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves())
	m.terrain(-26, -52, 22, 14, _ground)
	m.terrain(-22, -36, 18, 6, _bank)
	_look_out()
	_ways_below()
	_islet(stage)
	m.curb(Rect2i(-28, -54, 50, 72), 0, MazeKit.SKY, Rect2i(17, -11, 1, 3))
	_blocks(stage)
	m.finish(stage)
	_decorate(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-10.0, 0, 9.0))
	# 左に土手の石とひな、右に旗の門が入る向きで始める
	stage.spatial_arrival_route = [stage.spawn_points[0] + Vector3(5.3, 0, -9.9)]
	stage.checkpoints = [
		Vector3(-9.5, 0, 0.5), Vector3(-4.5, 0, -20.5), Vector3(-7.5, TERRACE, -38.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(32, -0.1, -12), Vector3(4, 3, 4)),
		{"kit": AABB(Vector3(NEST.x, NEST_TOP - 0.5, NEST.y), Vector3(2, 2, 2))}
	)
	stage.target_minutes = 14


## 島の地面。丸い輪かくの草原と、東へ突き出た岸。
func _ground(x: int, z: int) -> int:
	if z >= -13 and z <= -6 and x >= 0 and x <= 17:
		return 0
	if z >= 0 and z <= 6 and x >= -21 and x <= 0:
		return 0
	var angle := atan2(z + 18.0, x + 3.0)
	var reach := Vector2((x + 4.0) / 22.0, (z + 18.0) / 30.0).length()
	return 0 if reach < 1.0 + 0.04 * sin(angle * 7.0) + 0.02 * sin(angle * 17.0) else -1


## 土手は幅 4 の切り立った壁。足もとだけ、崩れた岩がまばらに出る。
func _bank(x: int, z: int) -> int:
	var at := Vector2(x + 0.5, z + 0.5)
	var away := INF
	var along := 0.0
	var walked := 0.0
	for i in LINE.size() - 1:
		var length := LINE[i].distance_to(LINE[i + 1])
		var part := clampf((at - LINE[i]).dot(LINE[i + 1] - LINE[i]) / length, 0.0, length)
		var gap := at.distance_to(LINE[i].move_toward(LINE[i + 1], part))
		if gap < away - 0.01:
			away = gap
			along = walked + part
		walked += length
	var top := 0
	for step in CLIMB:
		if along >= step.x:
			top = int(step.y)
	for trench in TRENCHES:
		if along >= trench.x and along < trench.x + 2.0:
			top = int(trench.y) if away < 2.2 else 0
	if away < 2.2:
		return maxi(top, 0)
	var rubble := sin(x * 1.1 + z * 0.7) + sin(x * 0.45 - z * 0.9)
	return top - 4 - floori(away) if away < 3.2 and rubble > 0.7 and top > 7 else -1


## 三つめの溝の上へ張り出す物見の岩。裾は丸い丘で、上は草の段。
func _look_out() -> void:
	m.terrain(-13, -48, 10, -35, _hill)
	m.fill(-4, 0, -44, 3, MESA - 1, -37)
	m.fill(-5, 0, -42, 4, MESA - 3, -38)
	m.fill(-1, 6, -36, 2, MESA - 1, -35)
	m.fill(0, TERRACE, -34, 1, MESA - 1, -34)
	# 三つめの溝の南の受け皿。行きすぎた石は縁で止まり、北へ押し戻せる（両わきは、ひなが登れない高さ）
	m.fill(0, TERRACE - 2, -29, 1, TERRACE - 1, -28)
	m.fill(0, TERRACE, -28, 1, TERRACE, -28)
	for x: int in [-1, 2]:
		m.fill(x, TERRACE - 2, -29, x, MESA - 1, -28)
	m.fill(-12, 0, -44, -9, TERRACE - 1, -42)
	m.stairs(Vector2i(-8, -44), Vector2i(1, 0), 3, TERRACE, MESA, 1)


func _hill(x: int, z: int) -> int:
	var far := Vector2((x + 1.0) / 10.5, (z + 41.0) / 6.2).length() + 0.06 * sin(x * 1.7)
	return TERRACE if far < 0.95 else (TERRACE - 4 if far < 1.1 else -1)


## 土手をくぐる大きな穴（水道橋のように並ぶ）と、物見の岩の中の登り。
func _ways_below() -> void:
	m.carve(4, 0, -12, 8, 3, -8)
	m.carve(9, 0, -24, 14, 5, -19)
	m.carve(10, 6, -23, 14, 6, -20)
	m.carve(9, 0, -17, 14, 4, -14)
	for x: int in [4, -2, -10]:
		m.carve(x, 0, -34, x + 4, 6, -29)
		m.carve(x + 1, 7, -34, x + 3, 7, -29)
	m.carve(4, 0, -41, 7, 4, -35)
	for i in TERRACE:
		m.step(3 - i, -41, 3 - i, -39, i + 1, 0, 4 if i < 6 else MazeKit.SKY)
	m.carve(-6, TERRACE, -41, -6, MazeKit.SKY, -39)


## 旗の小島。ひなが巣に着くと、雲の中から岩の橋がせり上がる。
func _islet(stage: StageDef) -> void:
	for x in range(30, 40):
		for z in range(-15, -4):
			var far := Vector2(x - 34.5, z + 10.0).length() + 0.4 * sin(x * 1.3 + z)
			if far < 5.0:
				m.fill(x, -1 - maxi(0, 4 - floori(far)), z, x, -1, z)
	m.fill(32, -1, -12, 35, -1, -9, "grass")
	# 旗の門。遠くからでも行き先と分かる高さ
	for z: int in [-15, -7]:
		m.fill(35, -3, z, 36, 8, z + 1)
	m.fill(35, 9, -16, 36, 10, -5)
	m.fill(35, 11, -13, 36, 11, -8)
	MazeKit.riser(stage, "sky_bridge", Vector3i(18, -14, -11), Vector3i(12, 14, 3), ["nest_plate"])
	VariantKit.plate(stage, "nest_plate", Vector3i(NEST.x, NEST_TOP, NEST.y), 1, Vector2i(2, 2))


func _blocks(stage: StageDef) -> void:
	CampaignKit.stone(stage, "stone_bank", Vector3i(-16, 2, -2))
	CampaignKit.stone(stage, "stone_lawn", Vector3i(-13, 0, -6))
	CampaignKit.stone(stage, "stone_look_out", Vector3i(1, MESA, -38))
	var kit := StageDef.CreatureSpec.new("kit", Vector3(-13.5, 0.0, 4.0))
	kit.look = Creature.MODEL_CHICK
	kit.tokens.append(StageDef.TokenSpec.new(RuleAction.Kind.JUMP))
	kit.wish_text = "土手をのぼって、いちばん奥の巣へ帰りたい"
	stage.creatures.append(kit)
	VariantKit.hint(stage, Vector3(-12.0, 0, -4.0), "push", "左クリック", "溝の石を、向こう岸の下まで押そう")


func _decorate(stage: StageDef) -> void:
	SpatialLandmarks.corn_row(stage, Vector3(-9.0, 0, -17.5), Vector3.RIGHT, 7)
	SpatialLandmarks.corn_row(stage, Vector3(-9.0, 0, -19.0), Vector3.RIGHT, 7)
	SpatialLandmarks.model(stage, "tree_round", Vector3(6.5, 0, -18.5))
	SpatialLandmarks.model(stage, "tree_tall", Vector3(-2.5, MESA, -42.5))
	SpatialLandmarks.model(stage, "tree_round", Vector3(6.5, 0, 5.5))
	SpatialLandmarks.model(stage, "tree_tall", Vector3(8.5, 0, -4.5))
