extends RefCounted
## みんなで回す（1-2）のソロ配置: 谷をはさんで向かい合う、ふたつの丘。考え方は docs/stage-redesign/w1-2-relay-carry.md。
##
## 跳ぶ力は最初の台に付いた 1 つだけ。谷底（0）・丘の肩（6）・頂の石の橋（14）で、同じ谷を 3 回、違う高さで越える。
## 西の肩の石は、西の頂へは届かない。落とせば東の岩棚への足場に、肩の先に置けば谷を越える台になる。

const SHOULDER := 6
const ARCH := 14
const WEST := Vector2(-17, -14)
const EAST := Vector2(17, -14)
const SIZE := Vector2(12.4, 21.0)
const CORE := 0.62

const GUIDE := "跳ぶ力はひとつ。台に残すか、持っていくか"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves())
	_valley()
	m.terrain(-31, -37, 31, 9, _height)
	_west_inside()
	_east_inside()
	_bridges()
	# 石を島の外や、東の肩から谷へ落とさない（西の肩の内側だけは、落とすのが解き方）
	m.curb(Rect2i(4, -36, 11, 46), SHOULDER, 3, Rect2i(4, -6, 2, 3))
	m.fill(6, SHOULDER, -6, 6, SHOULDER, -4)
	m.curb(Rect2i(-32, -40, 64, 60), SHOULDER)
	_blocks(stage)
	m.finish(stage)
	_decorate(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.0, 0, 11.5))
	stage.checkpoints = [
		Vector3(-2.5, 0, -10.5), Vector3(-8.5, SHOULDER, -20.5), Vector3(20.5, SHOULDER, 2.5)
	]
	stage.clear_condition = ClearCondition.all_at_goal(
		AABB(Vector3(-17, 15.9, -6), Vector3(5, 3, 3))
	)
	stage.target_minutes = 8


func _valley() -> void:
	m.fill(-9, -1, -33, 9, -1, 8, "grass")
	m.fill(-12, -1, 3, 12, -1, 13, "grass")
	m.fill(-8, -1, 14, 7, -1, 15, "grass")
	m.fill(-6, -1, -36, 6, -1, -34, "grass")
	# 畑の段と、谷の口の岩
	m.fill(6, 0, 9, 11, 0, 12)
	m.fill(-12, 0, 6, -10, 1, 10)
	m.fill(-11, 2, 6, -11, 2, 8)


## ふたつの丘。外側の輪かくだけ、でこぼこにする。
func _height(x: int, z: int) -> int:
	var west := x < 0
	var from := Vector2(x, z) - (WEST if west else EAST)
	var far := (from / SIZE).length()
	var outward := from.x < 0.0 if west else from.x > 0.0
	if outward:
		far -= 0.05 * sin(from.angle() * 7.0) + 0.03 * sin(from.angle() * 13.0 + 1.0)
	if far > 1.0:
		return -1
	if far > CORE:
		return SHOULDER
	if west:
		return 14 if z < -21 else (15 if z < -15 else 16)
	# 東の頂: 南の岩棚（9）から東を回って、北の橋（14）へ
	var turn := fposmod(PI / 2.0 - from.angle(), TAU) / PI  # 0 = 南、0.5 = 東、1 = 北
	if turn > 1.8:
		return 9
	return mini(9 + floori(turn * 9.0), ARCH)


## 西の丘: 谷に開いた縦の切れ目 → 高さ 2 の段 → 中の階段で北の肩へ。南へは出発の谷を見下ろす窓。
func _west_inside() -> void:
	m.carve(-8, 0, -15, -4, MazeKit.SKY, -13)
	m.carve(-10, 2, -15, -9, MazeKit.SKY, -13)
	m.carve(-14, 2, -15, -11, 5, -13)
	m.stairs(Vector2i(-14, -16), Vector2i(0, -1), 3, 2, SHOULDER, 2, 2)
	m.carve(-14, SHOULDER, -27, -12, 9, -24)
	m.carve(-14, 2, -12, -12, 4, 6)


## 東の丘: 谷から高さ 3 の岩棚 → 丘を東へくぐる階段 → 東の肩。真ん中に空の見える穴。
func _east_inside() -> void:
	m.carve(4, 3, -10, 9, MazeKit.SKY, -8)
	m.carve(10, 3, -10, 16, 6, -8)
	m.carve(14, 3, -10, 16, MazeKit.SKY, -8)
	m.stairs(Vector2i(17, -10), Vector2i(1, 0), 3, 3, SHOULDER, 2, 3)
	m.carve(23, SHOULDER, -10, 26, 9, -8)
	m.fill(21, 10, -10, 24, 10, -8)  # 出口のひさし。上は頂への道


func _bridges() -> void:
	# 肩の高さの、真ん中の落ちた橋
	m.fill(-8, 4, -6, -3, SHOULDER - 1, -4)
	m.fill(4, 4, -6, 8, SHOULDER - 1, -4)
	m.fill(-8, 2, -6, -5, 3, -4)
	m.fill(6, 2, -6, 8, 3, -4)
	# 頂の橋（下がアーチになった一枚岩）
	for x in range(-15, 16):
		m.fill(x, 12 - floori(pow(absf(x) / 9.0, 3.0)), -27, x, ARCH - 1, -25)


func _blocks(stage: StageDef) -> void:
	var first := m.lift(stage, "bouncer", -7, -14, 0)
	first.tokens.append(
		StageDef.TokenSpec.new(RuleAction.Kind.JUMP, false, TriggerMode.Kind.REPEAT)
	)
	CampaignKit.stone(stage, "west_stone", Vector3i(-9, SHOULDER, -5))
	CampaignKit.stone(stage, "turn_lift", Vector3i(17, SHOULDER, 2))
	VariantKit.hint(stage, Vector3(-5.0, 0, -13.5), "recall", "F", "はねる台から一つだけの跳ぶ力を取れる")
	VariantKit.hint(stage, Vector3(-9.0, 2, -13.5), "recall", "F", "台に残った跳ぶ力は、上からも取れる")


func _decorate(stage: StageDef) -> void:
	SpatialLandmarks.corn_row(stage, Vector3(7.5, 1, 10.5), Vector3.RIGHT, 4)
	SpatialLandmarks.corn_row(stage, Vector3(7.5, 1, 12.0), Vector3.RIGHT, 4)
	SpatialLandmarks.model(stage, "tree_round", Vector3(-19.5, 15, -17.5), Vector3.ONE * 1.4)
	SpatialLandmarks.model(stage, "tree_round", Vector3(20.5, 12, -13.5), Vector3.ONE * 1.3)
	SpatialLandmarks.model(stage, "tree_tall", Vector3(-4.5, 0, 12.5))
