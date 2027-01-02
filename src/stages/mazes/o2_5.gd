extends RefCounted
## 空の大渦（O2-5）のソロ配置: 渦を巻いて落ちていく 4 つの弓なりの島と、まんなかの目に立つ灯台。考え方と
## 解き方は docs/stage-redesign/o2-5-o2-5.md。
##
## 芯: 渦は東 → 北 → 西 → 南へ、1 つごとに低くなる。目を囲む風の幕は、上ほど厚く、低い所だけ薄い。
## 錨の箱から重いを抜くと、箱も渦に流されて、北のかごの板に乗る。
## 高い所から目の灯台へは飛びこめない。低い島まで流されてから、薄い幕をダッシュで抜ける。
##
## 段: 8 = 東の島の下の回廊（出発）、16 = 東、12 = 北と灯台の上、8 = 西、6 = 南、2 = 灯台の足もと。

const EAST := 16
const NORTH := 12
const UNDER := 8
const WEST := 8
const SOUTH := 6
const EYE := 2
const LAMP := 12
const BOX := Vector3i(-22, WEST, 0)
const PLATE := Vector3i(-18, WEST, 0)

const GUIDE := "渦は、低いほうへ回っていく"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, [RuleAction.Kind.FORWARD, RuleAction.Kind.RIGHT, RuleAction.Kind.JUMP])
	_arms()
	_under_east()
	_bridge()
	_east_and_north()
	_west_and_south()
	_lighthouse()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(15.5, UNDER, 19.5))
	stage.checkpoints = [
		Vector3(2.5, NORTH, -20.5), Vector3(-20.5, WEST, 4.5), Vector3(4.5, SOUTH, 18.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-1, LAMP - 0.1, -1), Vector3(3, 3, 3)),
		{"elder": AABB(Vector3(-4, NORTH + 1.5, -26), Vector3(2, 2, 2))}
	)
	stage.target_minutes = 34


# --- 地形 -------------------------------------------------------------------


## 弓なりの島。角度 from〜to 度（0 = 東、90 = 南）、中心からの距離 near〜far、上面の高さ y。裏は細くなる。
## 外の縁は波がしらのように、角度の大きい側へ向けて crest（負なら小さい側へ）まで高くなる。
func _arc(from: float, to: float, near: float, far: float, y: int, crest: int) -> void:
	for x in range(-30, 31):
		for z in range(-30, 31):
			var spot := Vector2(x, z)
			var turn := wrapf(rad_to_deg(spot.angle()) - (from + to) / 2.0, -180.0, 180.0)
			var along := turn / (to - from) * (1.0 if crest >= 0 else -1.0) + 0.5
			if along < 0.35 or along > 1.0 or spot.length() < far - 2.4 or spot.length() > far:
				continue
			var tall := ceili(float(absi(crest)) * (along - 0.35) / 1.3) * 2
			m.fill(x, y, z, x, y + tall - 1, z, "nightslate")
	for layer in 2:
		var slim := float(layer) * 2.6
		for x in range(-30, 31):
			for z in range(-30, 31):
				var spot := Vector2(x, z)
				var turn := wrapf(rad_to_deg(spot.angle()) - (from + to) / 2.0, -180.0, 180.0)
				if absf(turn) > (to - from) / 2.0 - slim * 2.0:
					continue
				if spot.length() < near + slim or spot.length() > far - slim:
					continue
				var top := y - 1 - layer * 2
				m.fill(x, top - 1 - layer, z, x, top, z, "moon" if layer == 0 else "rock")


func _arms() -> void:
	_arc(-24.0, 44.0, 20.0, 29.0, EAST, 8)
	_arc(-118.0, -62.0, 18.0, 27.0, NORTH, 0)
	_arc(152.0, 212.0, 16.0, 25.0, WEST, 8)
	_arc(62.0, 126.0, 14.0, 22.0, SOUTH, -7)


## 東の島の下にもう 1 層、弓なりの回廊。海側の柱が上の島を支え、まんなかの階段が上の島の床へ抜ける。
func _under_east() -> void:
	for x in range(8, 30):
		for z in range(-12, 28):
			var spot := Vector2(x, z)
			var turn := rad_to_deg(spot.angle())
			if turn < -14.0 or turn > 58.0 or spot.length() < 19.0 or spot.length() > 28.0:
				continue
			m.carve(x, UNDER, z, x, EAST - 3, z)
			m.fill(x, UNDER - 2, z, x, UNDER - 1, z, "moon")
	for turn: float in [-10.0, 6.0, 22.0, 38.0, 54.0]:
		var foot := Vector2.from_angle(deg_to_rad(turn)) * 26.5
		var x := roundi(foot.x)
		var z := roundi(foot.y)
		m.fill(x, UNDER, z, x, EAST - 3, z, "brass")
		m.fill(x, UNDER - 5, z, x, UNDER - 3, z, "nightslate")
	# 階段（北へ登る）と、床の抜け穴
	m.carve(24, EAST - 2, 4, 25, EAST - 1, 9)
	for i in 8:
		m.fill(24, UNDER, 11 - i, 25, UNDER + i, 11 - i, "nightslate")


## 東から北への、幅 1 の橋。外へはじく強い風が吹く。
func _bridge() -> void:
	m.fill(22, EAST - 1, -21, 22, EAST - 1, -9, "nightslate")
	for i in 4:
		m.fill(19 - i * 3, EAST - 2 - i, -21, 21 - i * 3, EAST - 1 - i, -21, "nightslate")
	m.fill(9, NORTH - 2, -21, 10, NORTH - 1, -21, "nightslate")
	m.fill(22, EAST - 6, -15, 22, EAST - 2, -15, "nightslate")


func _east_and_north() -> void:
	# 錨の箱の風の通り道。つきあたりに板
	m.fill(21, EAST, -4, 21, EAST, 0, "nightslate")
	m.fill(24, EAST, -9, 24, EAST, -3, "nightslate")
	m.fill(23, EAST, -10, 23, EAST, -10, "nightslate")
	# 北: 帰る巣の段と、風船とダッシュの台
	m.fill(-2, NORTH, -26, -2, NORTH, -25, "nightslate")
	m.fill(-4, NORTH, -26, -3, NORTH + 1, -25, "nightslate")
	m.fill(-5, NORTH, -26, -5, NORTH + 3, -25, "brass")
	m.fill(2, NORTH, -26, 5, NORTH, -25, "brass")
	# 風船とダッシュのしまってあるかご
	m.fill(2, NORTH, -27, 5, NORTH + 4, -27, "brass")
	for x: int in [1, 6]:
		m.fill(x, NORTH, -26, x, NORTH + 4, -24, "brass")
	m.fill(1, NORTH + 5, -27, 6, NORTH + 5, -24, "brass")


func _west_and_south() -> void:
	# 西: 重い箱を受ける通り道
	m.fill(-22, WEST, -1, -17, WEST, -1, "nightslate")
	m.fill(-17, WEST, 0, -17, WEST, 0, "nightslate")
	# 南: 渦をさかのぼるワープの石のある東屋
	for x: int in [-3, 3]:
		m.fill(x, SOUTH, 20, x, SOUTH + 4, 20, "brass")
	m.fill(-4, SOUTH + 5, 19, 4, SOUTH + 5, 20, "nightslate")


## 渦の目の灯台。南と西に窓、南の扉からまん中の柱を 1 周して上へ。
func _lighthouse() -> void:
	m.column(0, 0, 9, EYE - 2, EYE - 1, "nightslate")
	m.hanging_roof(0, 0, EYE - 3, 5)
	m.column(0, 0, 7, EYE, LAMP + 1, "enamel")
	m.column(0, 0, 8, LAMP + 1, LAMP + 1, "brass")
	m.shaft(0, 0, 6, EYE, LAMP + 1)
	m.column(0, 0, 2, EYE, LAMP - 1, "enamel")
	m.spiral(Vector2i(0, 0), Vector2(2.5, 6.9), 112.0, 36.0, Vector2i(EYE + 1, LAMP), "brass")
	m.shaft(0, 0, 2, LAMP, LAMP + 1)
	# 出発の回廊から旗が見えるよう、南東の手すりだけ切る
	m.carve(3, LAMP + 1, 3, 8, LAMP + 1, 8)
	m.fill(5, LAMP + 1, 5, 5, LAMP + 1, 5, "brass")
	# 灯の屋根
	for x: int in [-5, 5]:
		for z: int in [-5, 5]:
			m.fill(x, LAMP + 2, z, x, LAMP + 7, z, "brass")
	m.fill(-6, LAMP + 8, -5, 6, LAMP + 8, 5, "nightslate")
	m.fill(-5, LAMP + 8, -6, 5, LAMP + 8, 6, "nightslate")
	m.fill(-3, LAMP + 9, -3, 3, LAMP + 10, 3, "nightslate")
	m.fill(0, LAMP + 11, 0, 0, LAMP + 14, 0, "brass")
	m.carve(-1, EYE, 5, 1, EYE + 3, 8)
	for side: Array in [[-7, 0], [7, 0], [0, -7]]:
		m.carve(side[0] - 1, 6, side[1] - 1, side[0] + 1, 8, side[1] + 1)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	var anchor := StageDef.BlockSpec.new("anchor", Vector3i(22, EAST, 0))
	anchor.tokens.append(StageDef.TokenSpec.new(RuleAction.Kind.HEAVY))
	stage.blocks.append(anchor)
	stage.blocks.append(StageDef.BlockSpec.new("ballast", BOX))
	VariantKit.plate(stage, "whirl_plate", PLATE, 4)
	VariantKit.plate(stage, "mooring", Vector3i(23, EAST, -9), 1)
	var cage := MazeKit.pillar(
		stage, "cage", Vector3i(2, NORTH, -24), Vector3i(4, 5, 1), ["mooring"]
	)
	cage.skin = "enamel"
	var gate := MazeKit.pillar(
		stage, "eye_gate", Vector3i(-1, EYE, 6), Vector3i(3, 4, 1), ["whirl_plate"]
	)
	gate.skin = "nightslate"
	stage.mechanisms.warps = [
		MechanismSpecs.WarpSpec.new("south_stone", Vector3i(0, SOUTH, 19), "east_stone"),
		MechanismSpecs.WarpSpec.new("east_stone", Vector3i(26, EAST, -3)),
	]
	CampaignKit.item(stage, RuleAction.Kind.FLOAT, Vector3(3.5, NORTH + 1, -24.5))
	CampaignKit.item(stage, RuleAction.Kind.DASH, Vector3(5.5, NORTH + 1, -24.5))
	CampaignKit.wish_creature(stage, "elder", Vector3(0.5, NORTH, -22.5), Creature.MODEL_WISH)
	_winds(stage)


func _winds(stage: StageDef) -> void:
	var nature := stage.nature
	nature.add_wind(Vector3i(23, EAST, -10), Vector3i(23, EAST + 1, 1), Vector3i(0, 0, -1))
	# 橋の上: 渦が外へはじく
	nature.add_wind(Vector3i(20, NORTH, -20), Vector3i(34, 40, -12), Vector3i(1, 0, 0), 6.0)
	# 島と島のあいだ: 渦の流れ
	nature.add_wind(Vector3i(-24, -8, -30), Vector3i(-11, 30, -17), Vector3i(-1, 0, 0))
	nature.add_wind(Vector3i(-30, -8, -16), Vector3i(-13, 30, -9), Vector3i(0, 0, 1))
	nature.add_wind(Vector3i(-30, -8, 10), Vector3i(-13, 30, 16), Vector3i(0, 0, 1))
	nature.add_wind(Vector3i(-24, -8, 17), Vector3i(-10, 30, 28), Vector3i(1, 0, 0))
	# 目を囲む幕: 低い所は厚さ 2、高い所は厚さ 5
	for layer: Array in [[-12, 9, 11], [10, 40, 14]]:
		var low: int = layer[0]
		var high: int = layer[1]
		var far: int = layer[2]
		var side := [
			[Vector3i(-far, low, 10), Vector3i(far, high, far), Vector3i(0, 0, 1)],
			[Vector3i(-far, low, -far), Vector3i(far, high, -10), Vector3i(0, 0, -1)],
			[Vector3i(-far, low, -9), Vector3i(-10, high, 9), Vector3i(-1, 0, 0)],
			[Vector3i(10, low, -9), Vector3i(far, high, 9), Vector3i(1, 0, 0)],
		]
		for wall: Array in side:
			nature.add_wind(wall[0], wall[1], wall[2], 6.0)
