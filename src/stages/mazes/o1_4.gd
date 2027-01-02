extends RefCounted
## 札の歯車（O1-4）のソロ配置: 屋根のない鋳物工場。跳ね続ける箱の拍子で、戸と橋と 2 台のプレスがいっせいに動く。
## 考え方と解き方は docs/stage-redesign/o1-4-o1-4.md。
##
## 芯: 跳ね箱が着地するたびに、入口の戸と奥の橋が逆に入れかわる。両方が同時に開くことはない。
## 自分は「ジャンプ禁止」を持っていて、段も登れず、貸した単発のジャンプも鳴らせない。札をどこへ預けるかを読む。
##
## 段: 2 = 鋳型の床、8 = 荷さばき場と工場の床、13 = 回廊と奥の足場、22 = 旗。

const PIT := 2
const FLOOR := 8
const WALK := 13
const FLAG := 22
const CHIMNEY := Vector2i(0, -25)

const GUIDE := "札は、持っていると困るが、預けた先でも効く"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, [RuleAction.Kind.FORWARD, RuleAction.Kind.RIGHT, RuleAction.Kind.JUMP])
	stage.prohibitions = [RuleAction.Kind.JUMP]
	_yard()
	_works()
	_pit()
	_gallery()
	_gantry()
	_casting_house()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.0, FLOOR, 24.5))
	stage.checkpoints = [
		Vector3(3.5, FLOOR, 7.5), Vector3(-10.5, WALK, 5.5), Vector3(4.5, WALK, -14.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-2, FLAG - 0.1, -18), Vector3(5, 3, 4)),
		{"bunny": AABB(Vector3(-7, WALK + 2.5, -20), Vector3(2, 2, 2))}
	)
	stage.target_minutes = 28


# --- 地形 -------------------------------------------------------------------


## 荷さばき場。跳ね箱は、北と東をふさいだプレスの枠の中で板を打つ。
func _yard() -> void:
	m.fill(-12, FLOOR - 2, 14, 12, FLOOR - 1, 28, "iron")
	m.fill(-3, FLOOR - 1, 14, 3, FLOOR - 1, 27, "brass")
	for x: int in [-11, 10]:
		for z: int in [16, 26]:
			m.fill(x, -8, z, x + 1, FLOOR - 3, z + 1, "iron")
	m.fill(-11, 0, 18, -11, 0, 25, "iron")
	m.fill(11, 0, 18, 11, 0, 25, "iron")
	m.fill(-9, FLOOR, 18, -5, FLOOR + 6, 18, "iron")
	m.fill(-5, FLOOR, 19, -5, FLOOR + 6, 20, "iron")
	m.fill(-9, FLOOR, 19, -9, FLOOR + 6, 20, "iron")
	m.carve(-8, FLOOR, 19, -6, FLOOR + 7, 20)
	m.fill(-9, FLOOR + 7, 18, -5, FLOOR + 8, 20, "trim")
	m.wheel(Vector3i(-7, FLOOR + 11, 19), 2, 8, 0, 1, false, "trim")
	m.fill(-8, FLOOR, 19, -8, FLOOR, 20, "iron")
	m.fill(-6, FLOOR, 19, -6, FLOOR, 20, "iron")


## 工場。床の下は鋳型の床で、天井はない。
func _works() -> void:
	m.fill(-12, PIT - 2, -4, 12, WALK - 1, 13, "iron")
	m.carve(-11, FLOOR, -3, 11, MazeKit.SKY, 12)
	m.carve(-2, FLOOR, 13, 2, FLOOR + 3, 13)
	for x: int in [-9, 6]:
		m.carve(x, FLOOR + 1, 13, x + 3, FLOOR + 3, 13)
		m.fill(x + 1, FLOOR + 1, 13, x + 1, FLOOR + 3, 13, "brass")
	for z: int in [1, 6]:
		m.carve(12, FLOOR + 1, z, 12, FLOOR + 3, z + 2)
		m.carve(-12, FLOOR + 1, z, -12, FLOOR + 3, z + 2)
	m.fill(-3, FLOOR - 1, -3, 3, FLOOR - 1, 12, "brass")
	# 炉の火がのぞく、戸の両わきの細い口
	for x: int in [-4, 4]:
		m.fill(x, FLOOR + 1, 13, x, FLOOR + 3, 13, "ember")
	# 鋳型の箱の溝。途中で床が切れて、下の鋳型の床へ落ちる
	m.fill(-8, FLOOR, 2, -7, FLOOR + 1, 8, "iron")
	m.fill(-5, FLOOR, 2, -5, FLOOR + 1, 7, "iron")
	m.fill(-8, FLOOR, -3, -4, FLOOR, 0, "iron")


## 床の下の鋳型の床。東の階段で工場の床へ戻る。
func _pit() -> void:
	m.carve(-11, PIT, -3, 11, FLOOR - 3, 12)
	m.fill(-11, PIT - 1, -3, 11, PIT - 1, 12, "brass")
	m.carve(-6, FLOOR - 2, 1, -6, FLOOR, 3)
	m.fill(-7, PIT, -3, -7, PIT, 3, "iron")
	m.fill(-5, PIT, -3, -5, PIT, 1, "iron")
	m.fill(4, FLOOR - 2, 1, 11, FLOOR - 1, 3, "iron")
	m.carve(6, FLOOR - 2, 1, 11, FLOOR - 1, 3)
	for i in 6:
		m.fill(11 - i, PIT, 1, 11 - i, PIT + i, 3, "brass")
	for at: Array in [[-10, 10], [-3, 10], [4, 10], [9, 8], [3, -2]]:
		m.column(at[0], at[1], 1, PIT, FLOOR - 3, "iron")
	m.column(-9, 5, 1, PIT, PIT + 1, "brass")
	m.gear(Vector3i(-9, PIT + 2, 5), 1, 1, 6, 1, 0.0, "iron")
	for x: int in [-4, 5]:
		m.wheel(Vector3i(x, PIT + 2, 12), 1, 6, 0, 1, false, "trim")
	# 炉の焚き口（鋳型の床の南と東の壁）
	for x: int in [-8, 0, 8]:
		m.fill(x - 1, PIT + 1, 13, x + 1, PIT + 2, 13, "ember")
	m.fill(12, PIT + 1, 8, 12, PIT + 2, 10, "ember")


## 塀の上の高さの回廊。階段は西へ登る。
func _gallery() -> void:
	for i in 5:
		m.fill(10 - i * 2, FLOOR, 10, 11 - i * 2, FLOOR + i, 12, "brass")
	m.fill(-11, WALK - 1, 10, 1, WALK - 1, 12, "brass")
	m.fill(-11, WALK - 1, -3, -9, WALK - 1, 12, "brass")
	m.fill(-11, WALK - 1, -3, 2, WALK - 1, -1, "brass")
	m.fill(9, WALK, 13, 12, WALK, 13, "iron")
	m.fill(12, WALK, -4, 12, WALK, 13, "iron")
	m.fill(3, WALK, -4, 12, WALK, -4, "iron")


## 工場をまたぐ細い鉄の門と、つり下がった湯くみ。
func _gantry() -> void:
	for z: int in [-1, 8]:
		for x: int in [-12, 12]:
			m.fill(x, WALK, z, x, WALK + 6, z, "iron")
		m.fill(-12, WALK + 7, z, 12, WALK + 7, z, "iron")
	m.fill(6, WALK + 7, -1, 6, WALK + 7, 8, "brass")
	m.fill(6, FLOOR + 6, 4, 6, WALK + 6, 4, "iron")
	m.column(6, 4, 2, FLOOR + 4, FLOOR + 6, "trim")
	m.column(6, 4, 1, FLOOR + 6, FLOOR + 6, "ember")
	m.fill(6, FLOOR + 6, 4, 6, FLOOR + 6, 4, "iron")
	m.wheel(Vector3i(6, WALK + 8, 8), 2, 8, 0, 1, false, "trim")


## 奥の溶鉱炉。足場 → 戸 → 炉の部屋 → 煙突のらせん → 屋根の旗。
func _casting_house() -> void:
	var at := CHIMNEY
	m.fill(-8, WALK - 3, -16, 8, WALK - 1, -13, "iron")
	m.fill(-6, WALK - 1, -16, 6, WALK - 1, -13, "brass")
	m.fill(-8, WALK - 6, -29, 8, FLAG - 1, -17, "iron")
	m.fill(-9, FLAG - 1, -23, 9, FLAG - 1, -16, "brass")
	m.carve(-7, WALK, -21, 7, FLAG - 4, -18)
	m.carve(-1, WALK, -17, 1, WALK + 3, -17)
	for x: int in [-6, 4]:
		m.carve(x, WALK + 2, -17, x + 2, WALK + 4, -17)
	for x: int in [-7, 7]:
		m.fill(x, -8, -15, x, WALK - 4, -15, "iron")
		m.fill(x, -8, -27, x, WALK - 7, -27, "iron")
	m.column(at.x, at.y, 5, WALK - 6, FLAG + 6, "iron")
	m.column(at.x, at.y, 5, FLAG + 5, FLAG + 5, "ember")
	m.column(at.x, at.y, 6, FLAG + 7, FLAG + 8, "trim")
	m.shaft(at.x, at.y, 4, WALK, FLAG + 8)
	m.spiral(at, Vector2(1.6, 4.9), 130, 40, Vector2i(WALK + 1, FLAG), "brass")
	m.carve(-1, WALK, -22, 1, WALK + 3, -20)
	m.carve(-1, FLAG, -22, 1, FLAG + 3, -20)
	# 低い煙突
	m.column(7, -22, 2, FLAG, FLAG + 5, "iron")
	m.column(7, -22, 1, FLAG + 6, FLAG + 6, "ember")
	# 巣の段々
	m.fill(-4, WALK, -19, -4, WALK, -19, "brass")
	m.fill(-5, WALK, -19, -5, WALK + 1, -19, "brass")
	m.fill(-7, WALK, -20, -6, WALK + 2, -19, "brass")


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	var hopper := MazeKit.post(stage, "hopper", Vector3i(-7, FLOOR, 19), RuleAction.Kind.JUMP)
	hopper.color = CampaignKit.LIFT_COLOR
	var crate := StageDef.BlockSpec.new("crate", Vector3i(6, FLOOR, 17))
	crate.color = CampaignKit.STONE_COLOR
	stage.blocks.append(crate)
	var mold := StageDef.BlockSpec.new("mold", Vector3i(-6, FLOOR, 7))
	mold.color = OptionalWorlds.SIGN_COLOR
	mold.tokens.append(StageDef.TokenSpec.new(RuleAction.Kind.FORWARD, true))
	stage.blocks.append(mold)
	VariantKit.plate(stage, "beat", Vector3i(-7, FLOOR, 19), 1)
	VariantKit.plate(stage, "mold_plate", Vector3i(-6, PIT, -3), 1)
	_beat(stage, "yard_gate", Vector3i(-2, FLOOR, 13), Vector3i(5, 4, 1))
	_beat(stage, "far_bridge", Vector3i(-1, WALK - 5, -12), Vector3i(3, 5, 8))
	_beat(stage, "press_a", Vector3i(-1, FLOOR, 5), Vector3i(3, 3, 3))
	_beat(stage, "press_b", Vector3i(-1, FLOOR, 0), Vector3i(3, 3, 3)).inverted = true
	for z: int in [5, 0]:
		m.carve(-1, FLOOR - 2, z, 1, FLOOR - 1, z + 2)
	var house := Vector3i(-1, WALK, -17)
	MazeKit.pillar(stage, "house_gate", house, Vector3i(3, 4, 1), ["mold_plate"]).skin = "brass"
	stage.mechanisms.warps = [
		MechanismSpecs.WarpSpec.new("pit_back", Vector3i(-3, PIT, 5), "yard_stone"),
		MechanismSpecs.WarpSpec.new("house_back", Vector3i(-7, WALK, -14), "yard_stone"),
		MechanismSpecs.WarpSpec.new("yard_stone", Vector3i(10, FLOOR, 21)),
	]
	CampaignKit.wish_creature(stage, "bunny", Vector3(2.5, WALK, -14.5), Creature.MODEL_WISH)


## 跳ね箱が着地するたびに、上がる ↔ 沈むが入れかわる柱。
func _beat(stage: StageDef, key: String, cell: Vector3i, size: Vector3i) -> MechanismSpecs.DoorSpec:
	var door := MazeKit.pillar(stage, key, cell, size, ["beat"])
	door.mode = MechanismSpecs.DoorMode.TOGGLE
	door.skin = "brass"
	return door
