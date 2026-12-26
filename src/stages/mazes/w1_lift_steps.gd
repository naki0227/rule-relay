extends RefCounted
## 持ち上げ台の段々（1-3）のソロ配置: 崖いっぱいの、つづら折りの動物の道。考え方は docs/stage-redesign/w1-3-w1-lift-steps.md。
##
## 正面から見ると、動物の道（下から 3 本の折り返し）と、その切れ目が一枚の絵のように全部見える。
## 人は崖の中の部屋と階段を通り、窓から道の上へ出て、切れ目に段を置く。動物が上の巣に着くと、下の岩戸が開く。

const LOW := 8
const HIGH := 13
const NEST_TOP := 15
const NEST := Vector2i(14, -11)

const GUIDE := "動物は、1 段ずつなら自分で登る"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves())
	_lawn()
	m.terrain(-26, -28, 26, 0, _height)
	_inside()
	_flag_cave(stage)
	_blocks(stage)
	m.finish(stage)
	_decorate(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-4.0, 0, 10.5))
	stage.checkpoints = [Vector3(-6.5, 0, 3.5), Vector3(16.5, 5, -2.5), Vector3(-14.5, 10, -6.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-17, -0.1, -19), Vector3(5, 3, 4)),
		{"critter": AABB(Vector3(NEST.x, NEST_TOP - 0.5, NEST.y), Vector3(2, 2, 2))}
	)
	stage.target_minutes = 14


func _lawn() -> void:
	m.fill(-20, -1, -1, 18, -1, 8, "grass")
	m.fill(-17, -1, 9, 12, -1, 12, "grass")
	m.fill(-10, -1, 13, 6, -1, 14, "grass")
	m.fill(-24, -1, -4, 22, -1, 4, "grass")


## 崖。南から T1（東へ上がる）・T2（西へ）・T3（東へ）の 3 本の道と、その奥の山。
func _height(x: int, z: int) -> int:
	var wobble := roundi(1.3 * sin(x * 0.9) + 0.9 * sin(x * 2.3 + 1.0))
	if absi(x) > 18:
		return _shoulder(x, z)
	if z >= -4:
		return -1 if z > -1 else 0 if x < -3 else (2 if x < 3 else (3 if x < 8 else 5))
	if z >= -8:
		return maxi(5, 7 - floori(x / 6.0)) if x >= 0 else mini(LOW + floori((-x - 1) / 6.0), 10)
	if z >= -12:
		if x < -5:
			return 10 if x < -12 else 11
		return HIGH if x < 1 else (14 if x < 4 else NEST_TOP)
	return _back(x, z, wobble)


## 崖の裏は、草の段で崩れ落ちる。
func _back(x: int, z: int, wobble: int) -> int:
	if z < -26 + wobble:
		return -1
	if z < -23:
		return 9 + absi(wobble) + 2 * (z + 26)
	return 18 + (1 if z < -17 + wobble else 0) + (1 if z < -20 + wobble and absi(x) < 11 else 0)


## 両わきの、丸く張り出した岩山。
func _shoulder(x: int, z: int) -> int:
	var far := (Vector2(x - signi(x) * 18, (z + 14.0) * 0.55)).length()
	far += 0.5 * sin(z * 1.1)
	if far > 7.2 or z < -26 or z > -2:
		return -1
	return maxi(19 - floori(far * far / 3.4), 3)


## 崖の中: T1 の戸口 → 台の部屋 → 折り返す階段 → T2 の窓。上には、T3 に開いた岩室。
func _inside() -> void:
	m.carve(0, 2, -12, 2, 5, -5)
	m.carve(-4, 2, -18, 6, 5, -13)
	m.carve(7, 4, -22, 9, 7, -16)
	m.stairs(Vector2i(6, -22), Vector2i(-1, 0), 3, 4, LOW, 2, 4)
	m.carve(-4, LOW, -22, -2, 11, -8)
	# 天窓。暗い所に空の光を落とす
	m.carve(8, 4, -19, 8, MazeKit.SKY, -19)
	m.carve(-3, LOW, -21, -3, MazeKit.SKY, -21)
	# T1 の切れ目の足もとのくぼみ。まっすぐ落とした石は、はまって段にならない
	m.carve(6, 2, -4, 7, 2, -3)
	m.carve(-3, HIGH, -18, 2, 16, -13)


## 旗の岩室。戸の横の細い窓は、のぞけるが通れない。
func _flag_cave(stage: StageDef) -> void:
	m.carve(-20, 0, -20, -9, 4, -9)
	m.carve(-11, 0, -8, -9, 3, -6)
	m.carve(-16, 0, -8, -13, 3, -5)
	m.carve(-11, 1, -5, -9, 1, -5)
	m.carve(-26, 3, -16, -21, 3, -14)  # 光だけ通す細い窓
	MazeKit.pillar(stage, "flag_gate", Vector3i(-16, 0, -7), Vector3i(4, 4, 2), ["nest_plate"])
	VariantKit.plate(stage, "nest_plate", Vector3i(NEST.x, NEST_TOP, NEST.y), 1, Vector2i(2, 2))


func _blocks(stage: StageDef) -> void:
	CampaignKit.stone(stage, "stone_low", Vector3i(-3, 2, -3))
	CampaignKit.stone(stage, "stone_high", Vector3i(10, 5, -4))
	CampaignKit.stone(stage, "stone_spare", Vector3i(-2, HIGH, -16))
	m.lift(stage, "shore_lift", 6, -17, 2)
	m.lift(stage, "terrace_lift", -6, -12, 11)
	var critter := StageDef.CreatureSpec.new("critter", Vector3(-9.5, 0.0, -2.5))
	critter.single_jump_only = true
	critter.tokens.append(StageDef.TokenSpec.new(RuleAction.Kind.JUMP))
	critter.wish_text = "崖の上の巣まで、ひと段ずつ登りたい"
	stage.creatures.append(critter)
	VariantKit.hint(stage, Vector3(-8.0, 0, -1.0), "recall", "F", "どうぶつから跳ぶ力を借りられる。巣へ行くときは返そう")
	VariantKit.hint(stage, Vector3(-4.0, 0, -2.0), "push", "左クリック", "石に動く力を渡すと、その向きへ押せる")


func _decorate(stage: StageDef) -> void:
	SpatialLandmarks.model(stage, "tree_round", Vector3(18.2, NEST_TOP, -11.4))
	SpatialLandmarks.model(stage, "decor_bloom", Vector3(12.5, NEST_TOP, -11.5))
	SpatialLandmarks.model(stage, "tree_tall", Vector3(-15.5, 0, 9.5))
	SpatialLandmarks.model(stage, "tree_round", Vector3(10.5, 0, 8.5))
	SpatialLandmarks.corn_row(stage, Vector3(5.5, 0, 6.5), Vector3.RIGHT, 6)
