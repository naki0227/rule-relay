extends RefCounted
## 氷の庭（5-4）のソロ配置: 城の地下の氷の蔵。考え方と解き方は docs/stage-redesign/w5-4-w5-ice-garden.md。
##
## 芯: 氷の上の石は、壁か、もう一つの石か、乾いた板に当たるまで止まらない。「右」の札は 1 枚で、どちらかの石に
## 必ず付いている。止め役に置いた石へ札を移すと、もう一つの石が右へ行けるようになる。
##
## 段: 18 = 前庭・門・向こうの露台（旗）、10 = 西の廊下、8 = 東の廊下と鐘、1 = 蔵の回り道、0 = 氷の床。

const YARD := 18
const WEST := 10
const EAST := 8
const WALK := 1
const TURN := 42.35
const TOWER := Vector2i(0, -16)
## 氷の床（11 × 11）の角。氷の柱と、二つの乾いた板のマス。
const CORNER := Vector2i(-5, -5)
const PILLARS: Array[Vector2i] = [
	Vector2i(3, 5), Vector2i(7, 0), Vector2i(7, 4), Vector2i(7, 7), Vector2i(10, 5), Vector2i(10, 6)
]
const PLATES: Array[Vector2i] = [Vector2i(4, 5), Vector2i(8, 6)]

const GUIDE := "先に置いた石が、次の石を止める壁になる"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_keep()
	_cellar()
	_west_way_down()
	_north_tower()
	_east_gallery()
	_gatehouse()
	_mechanisms(stage)
	_decorate(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, YARD, 29.0))
	stage.checkpoints = [Vector3(5.5, YARD, 14.5), Vector3(-7.5, WALK, 0.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-1, YARD - 0.1, -9), Vector3(3, 3, 3)), {}, VariantKit.all_bells(stage)
	)
	stage.target_minutes = 14


# --- 地形 -------------------------------------------------------------------


## 前庭と、中庭を囲む城の建物。
func _keep() -> void:
	for z in range(20, 34):
		var half := 15 - maxi(0, z - 27)
		m.fill(-half, YARD - 8 + maxi(0, z - 26), z, half, YARD - 1, z, "grass")
	m.paint(-2, 20, 2, 33, YARD - 1, "brick")
	m.fill(-21, -3, -24, 21, YARD - 1, 19, "brick")
	for side: int in [-1, 1]:
		m.fill(
			mini(10 * side, 21 * side), YARD, -24, maxi(10 * side, 21 * side), YARD + 4, 9, "brick"
		)
		m.battlement(21 * side, -24, 21 * side, 9, YARD + 5)
		m.battlement(10 * side, -24, 10 * side, 9, YARD + 5)
		m.fill(21 * side, YARD, 10, 21 * side, YARD + 2, 19, "brick")
	m.fill(-9, YARD, -24, 9, YARD + 4, -10, "brick")


## 吹き抜けの蔵。まんなかに一段低い氷の床。
func _cellar() -> void:
	m.carve(-9, WALK, -9, 9, MazeKit.SKY, 9)
	m.carve(-5, 0, -5, 5, 0, 5)
	m.paint(-5, -5, 5, 5, -1, "ice")
	for at in PLATES:
		var cell := CORNER + at
		m.paint(cell.x, cell.y, cell.x, cell.y, -1, "brick")
	for at in PILLARS:
		var cell := CORNER + at
		m.fill(cell.x, 0, cell.y, cell.x, 2, cell.y, "frost")
	m.battlement(-9, 10, 9, 10, YARD)
	# 東の氷室
	m.arch(10, -4, 18, 4, WALK, 5, true)
	for at: Vector2i in [Vector2i(16, -4), Vector2i(17, 2), Vector2i(13, 3), Vector2i(12, -4)]:
		m.fill(at.x, WALK, at.y, at.x + 1, WALK + 1 + at.x % 2, at.y + 1, "frost")
	# 南の壁の飾りの窓
	m.windows(Vector3i(-6, 6, 10), Vector3i(4, 0, 0), 4, Vector3i(0, 0, 1), 1, 4)


## 西の棟: 18 → 10 の階段、吹き抜けを見下ろす廊下、その下をくぐる 10 → 1 の階段。
func _west_way_down() -> void:
	m.stairs(Vector2i(-19, 2), Vector2i(0, 1), 3, WEST, YARD, 2, WEST - 1)
	for i in 4:
		m.carve(-19, YARD, 10 + i * 2, -17, MazeKit.SKY, 11 + i * 2)
	m.carve(-19, WEST, -1, -11, WEST + 3, 1)
	m.carve(-14, WEST, -22, -11, WEST + 4, 9)
	m.carve(-19, WEST, -22, -11, WEST + 3, -20)
	for z: int in [-8, -3, 3]:
		m.arch(-10, z, -10, z + 4, WEST, 5, true)
	m.stairs(Vector2i(-19, -2), Vector2i(0, -1), 3, WALK, WEST, 2, 0)
	m.arch(-19, -1, -10, 1, WALK, 4, true)


## 北の塔。蔵の門から露台まで、らせん階段がふた回りする。途中の 8 から東の廊下へ出られる。
func _north_tower() -> void:
	m.tower(TOWER.x, TOWER.y, 6, YARD, YARD + 8, 7)
	m.shaft(TOWER.x, TOWER.y, 4, WALK, YARD + 5)
	m.column(TOWER.x, TOWER.y, 1, WALK, YARD + 7, "brick")
	m.spiral(TOWER, Vector2(1.3, 4.6), 90.0 + TURN, TURN, Vector2i(WALK + 1, YARD), "brick")
	m.arch(-1, -12, 1, -10, WALK, 4)
	m.arch(-1, -12, 1, -10, YARD, 4)
	m.fill(-6, YARD - 2, -9, 6, YARD - 1, -6, "brick")
	for x: int in [-6, 6]:
		m.fill(x, YARD - 5, -9, x, YARD - 3, -8, "brick")
	m.battlement(-6, -6, 6, -6, YARD)
	for x: int in [-6, 6]:
		m.battlement(x, -9, x, -7, YARD)


func _east_gallery() -> void:
	m.carve(3, EAST, -16, 14, EAST + 3, -13)
	m.carve(11, EAST, -16, 14, EAST + 4, 9)
	for z: int in [-7, -2, 3]:
		m.arch(10, z, 10, z + 3, EAST, 5, true)
		m.fill(10, EAST, z, 10, EAST, z + 3, "brick")


func _gatehouse() -> void:
	m.fill(-13, YARD, 17, 13, YARD + 5, 19, "brick")
	m.battlement(-13, 19, 13, 19, YARD + 6)
	m.arch(-2, 17, 2, 19, YARD, 5)
	for x: int in [-6, 6]:
		m.tower(x, 18, 2, YARD, YARD + 9, 4)
	for x: int in [-20, 20]:
		m.tower(x, 21, 3, 0, YARD + 6, 5)
	for x: int in [-21, 21]:
		m.tower(x, -26, 3, 0, YARD + 9, 5)


# --- 仕掛け -------------------------------------------------------------------


func _rink(at: Vector2i) -> Vector3i:
	return Vector3i(CORNER.x + at.x, 0, CORNER.y + at.y)


func _mechanisms(stage: StageDef) -> void:
	var signed := CampaignKit.stone(stage, "ice_stone", _rink(Vector2i(1, 2)))
	StageParts.sign(signed.tokens, RuleAction.Kind.RIGHT)
	CampaignKit.stone(stage, "second_slider", _rink(Vector2i(5, 1)))
	VariantKit.plate(stage, "west_ice_plate", _rink(PLATES[0]))
	VariantKit.plate(stage, "east_ice_plate", _rink(PLATES[1]))
	var gate := MazeKit.pillar(
		stage,
		"frost_gate",
		Vector3i(-1, WALK, -10),
		Vector3i(3, 5, 1),
		["west_ice_plate", "east_ice_plate"]
	)
	gate.require_all = true
	m.socket(gate)
	stage.bells = [StageDef.BellSpec.new("ice_bell", Vector3(12.5, EAST, 8.0))]
	VariantKit.hint(stage, Vector3(-7.5, WALK, 3.5), "throw", "C", "氷に乗らなくても、岸から石に力を投げられる")


## つららと幕。
func _decorate(stage: StageDef) -> void:
	for i in 60:
		var along := -9.0 + posmod(i * 37, 190) * 0.1
		var drop := 0.7 + posmod(i * 53, 17) * 0.1
		match i % 4:
			0:
				SpatialLandmarks.icicle(stage, Vector3(-10.3, WEST + 4, along), drop * 0.6)
			1:
				SpatialLandmarks.icicle(stage, Vector3(along * 0.65, YARD - 2, -6.3), drop)
			2:
				SpatialLandmarks.icicle(stage, Vector3(10.6, WALK + 4, along * 0.4), drop * 0.8)
			3:
				SpatialLandmarks.icicle(stage, Vector3(along * 0.7 - 12, WALK + 4, 0.8), drop * 0.5)
	for x: float in [-3.5, 4.5]:
		SpatialLandmarks.cloth(stage, Vector3(x, 9.0, -9.0), Vector3.BACK, Vector2(1.6, 6.0))
	for x: float in [-9.5, 10.5]:
		SpatialLandmarks.cloth(stage, Vector3(x, YARD + 5.5, 20.0), Vector3.BACK)
