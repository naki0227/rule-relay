extends RefCounted
## 峰の鐘（6-3・難）のソロ配置: 登山のステージ（docs/stage-redesign/w6-3-w6-peak-bells.md）。
##
## グローブははじめから身につけている。跳ぶ力は無い。登れない所は、張り出し（雪庇）と谷だけ。
## 東の峰 = きのこの形、北の峰 = 中が煙突の大きな山、西の峰 = かさをかぶった 1 本の塔。まんなかの机の上に旗。
## 外から登れない峰も、中からなら登れる。張り出しへは、石に跳ねてもらうか、もっと高い所から降りる。
## 最後の二つは、落ちながら駆ける。駆けると落ちる勢いも消えるので、早すぎても遅すぎても届かない。

const EAST := Vector2i(21, -2)
const NORTH := Vector2i(0, -23)
const WEST := Vector2i(-15, -4)
const EAST_TOP := 18
const NORTH_TOP := 24
const WEST_TOP := 15
const TABLE := 8
const DESK := Vector2i(-1, 3)
const SHELF_1 := 7
const SHELF_2 := 14
const SHELF_3 := 20

const GUIDE := "登れないのは、頭の上に張り出した雪だけ。外がだめなら、中か、もっと上から"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.THROW]))
	stage.start_equipment.append(RuleAction.Kind.CLIMB)
	_valley()
	_east()
	_north()
	_chimney()
	_west_and_table()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, 0, 27.5))
	stage.checkpoints = [
		Vector3(-3.5, 0, 25.5),
		Vector3(EAST.x + 1.5, EAST_TOP, EAST.y + 0.5),
		Vector3(-8.5, NORTH_TOP, -17.5),
		Vector3(WEST.x + 1.5, WEST_TOP, WEST.y - 0.5),
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(DESK.x - 1, TABLE - 0.1, DESK.y - 1), Vector3(3, 3, 3)),
		{},
		["east_bell", "north_bell", "spire_bell"]
	)
	stage.target_minutes = 22


# --- 地形 -------------------------------------------------------------------


func _wave(x: int, z: int) -> float:
	return 1.6 * sin(x * 0.31 + z * 0.17) + 1.2 * sin(z * 0.43 - x * 0.11)


## 三つの峰に囲まれた雪の谷。南と東のふちに、低い尾根。
func _valley() -> void:
	for x in range(-22, 34):
		for z in range(-14, 34):
			var edge := Vector2((x - 5) / 25.0, (z - 9) / 23.0).length() + _wave(x, z) * 0.03
			if edge > 1.0:
				continue
			m.fill(x, -3, z, x, -1, z, "rock")
			var ridge := ceili((edge - 0.86) * 28.0) if z > 8 and absi(x) > 5 else 0
			if ridge > 0:
				m.fill(x, 0, z, x, ridge - 1, z, "rock")
	for at: Array in [[-12, 14, 1, 3], [12, 19, 2, 2], [-9, 5, 1, 2]]:
		m.column(at[0], at[1], at[2], 0, at[3] - 1, "glacier")


## 東の峰: 細い足の上に、大きなかさ。かさの上は段になった岩山。
func _east() -> void:
	m.column(EAST.x, EAST.y, 3, -3, 2)
	m.column(EAST.x, EAST.y, 6, 3, 4)
	m.column(EAST.x, EAST.y, 5, 5, 8)
	m.column(EAST.x, EAST.y, 4, 9, 13)
	m.column(EAST.x, EAST.y, 3, 14, EAST_TOP - 1)


## 北の峰: いちばん大きい氷の山。外の壁には、ぐるりと雪庇。
func _north() -> void:
	for x in range(-19, 20):
		for z in range(-39, -7):
			var far := Vector2(x - NORTH.x, (z - NORTH.y) * 1.12).length() + _wave(x, z) * 0.5
			if far <= 14.5:
				m.fill(x, -3, z, x, NORTH_TOP - 1, z, "glacier")
			elif far <= 16.5 and z < -16:
				m.fill(x, -3, z, x, 2, z, "rock")
	m.eaves(Rect2i(-19, -39, 39, 32), NORTH_TOP, 9, 10)
	m.eaves(Rect2i(-19, -39, 39, 32), NORTH_TOP, 11, 11, 1, "grass")
	m.eaves(Rect2i(-19, -39, 39, 32), NORTH_TOP, 21, 23, 1, "glacier")
	for at: Array in [[-5, -33, 3, 3], [-5, -34, 2, 7], [6, -33, 2, 4], [10, -26, 1, 3]]:
		m.column(at[0], at[1], at[2], NORTH_TOP, NORTH_TOP + at[3] - 1)


## 北の峰の中の煙突。棚が三つ、すき間の場所を変えて重なる。
func _chimney() -> void:
	m.carve(-6, 0, -28, 5, MazeKit.SKY, -17)
	m.carve(-1, 0, -17, 2, 4, -6)
	_shelf(SHELF_1, Rect2i(-6, -28, 3, 2))
	_shelf(SHELF_2, Rect2i(3, -19, 3, 2))
	_shelf(SHELF_3, Rect2i(-6, -19, 2, 3))
	# 中の棚から外へ開いた窓
	m.carve(6, SHELF_2, -24, 16, SHELF_2 + 3, -22)
	# 窓の外の細い尾根。東の峰のかさの上へ突き出す
	m.fill(13, SHELF_2 - 2, -25, 16, SHELF_2 - 1, -21, "rock")
	m.fill(14, SHELF_2 - 2, -20, 17, SHELF_2 - 1, -12, "rock")
	m.fill(15, SHELF_2 - 3, -19, 16, SHELF_2 - 3, -14, "rock")
	m.column(15, -17, 1, -3, SHELF_2 - 4, "glacier")


## 煙突の内側をめぐる、幅 2 の棚。gap の所だけ下から登ってこられる。
func _shelf(top: int, gap: Rect2i) -> void:
	m.fill(-6, top - 1, -28, 5, top - 1, -17, "rock")
	m.carve(-4, top - 1, -26, 3, top - 1, -19)
	m.carve(gap.position.x, top - 1, gap.position.y, gap.end.x - 1, top - 1, gap.end.y - 1)


func _west_and_table() -> void:
	m.column(WEST.x, WEST.y, 3, -3, WEST_TOP - 1, "glacier")
	m.column(WEST.x, WEST.y, 4, 9, 11)
	m.column(DESK.x, DESK.y, 2, 0, TABLE - 4)
	m.column(DESK.x, DESK.y, 3, TABLE - 3, TABLE - 3)
	m.column(DESK.x, DESK.y, 5, TABLE - 2, TABLE - 1)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	var echo := CampaignKit.stone(stage, "echo_stone", Vector3i(9, 0, -2))
	echo.tokens.append(StageDef.TokenSpec.new(RuleAction.Kind.JUMP, false, TriggerMode.Kind.SIGNAL))
	stage.bells = [
		StageDef.BellSpec.new("echo_bell", Vector3(13.5, 0, -3.5)),
		StageDef.BellSpec.new("east_bell", Vector3(EAST.x - 1.0, EAST_TOP, EAST.y - 0.5)),
		StageDef.BellSpec.new("north_bell", Vector3(-9.5, NORTH_TOP, -21.5)),
		StageDef.BellSpec.new("spire_bell", Vector3(WEST.x - 0.5, WEST_TOP, WEST.y + 0.5)),
	]
	CampaignKit.item(stage, RuleAction.Kind.DASH, Vector3(EAST.x + 0.5, EAST_TOP, EAST.y + 2.5))
	# 北の鐘を鳴らすと、ふもとの近道がずっと開く
	m.carve(5, 0, -12, 7, 3, -6)
	var gate := MazeKit.pillar(
		stage, "north_gate", Vector3i(5, 0, -10), Vector3i(3, 4, 1), ["north_bell"]
	)
	gate.mode = MechanismSpecs.DoorMode.LATCH
	stage.mechanisms.warps = [
		MechanismSpecs.WarpSpec.new("foot_warp", Vector3i(6, 0, -12), "top_exit"),
		MechanismSpecs.WarpSpec.new("top_exit", Vector3i(-10, NORTH_TOP, -17)),
	]
	VariantKit.hint(stage, Vector3(1.0, 0, 23.5), "climb", "W", "壁へ歩くと登る。横へもつたえる")
