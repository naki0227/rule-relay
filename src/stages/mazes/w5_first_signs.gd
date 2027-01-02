extends RefCounted
## はじめての札（5-1）のソロ配置: 丸い生け垣の立体迷路。考え方と解き方は docs/stage-redesign/w5-1-w5-first-signs.md。
##
## 芯: 札は消えない。必ずどこかの物に付けておくことになり、付いた物と、その上に立つ人を縛る。石は進めれば
## よいので「跳ぶ」の札が付いていてもよく、台は跳ねればよいので「前」の札が付いていてもよい。
##
## 段: 0 = 芝の道と生け垣の抜け道、2 = 北の植えこみ、4 = うさぎの窓、10 = 生け垣の上の道、17 = あずまやの旗。

const TOP := 10
const NEST := 4
const FLAG := 17
const MID := Vector2i(0, -8)

const GUIDE := "その札は、付いていても困らない物に預けられる"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_garden()
	_ring()
	_north_stairs()
	_rabbit_window()
	_pavilion()
	_mechanisms(stage)
	m.blossoms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, 0, 30.0))
	stage.first_look = Vector3(0.5, FLAG + 2, -7.5)
	stage.checkpoints = [Vector3(8.5, 0, -7.5), Vector3(15.5, TOP, -1.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-1, FLAG - 0.1, -9), Vector3(3, 3, 3)), {}, VariantKit.all_bells(stage)
	)
	stage.target_minutes = 9


# --- 地形 -------------------------------------------------------------------


## 芝の円い庭と、外の道を区切る低い生け垣。
func _garden() -> void:
	m.arc_fill(m.arc(MID, Vector2(0, 27.4)), -3, -1, "grass")
	# 南へのびる並木道。輪の上に、あずまやの旗が見える遠さから始める
	for z in range(18, 34):
		var half := 6 if z < 30 else 5 - (z - 30)
		m.fill(-half, -3, z, half, -1, z, "grass")
	m.paint(-1, 13, 1, 32, -1, "brick")
	for side: int in [-1, 1]:
		for i in 3:
			m.column(5 * side, 20 + i * 4, 0, 0, 2, "leaf")
			m.fill(
				mini(4 * side, 5 * side),
				0,
				21 + i * 4,
				maxi(4 * side, 5 * side),
				0,
				22 + i * 4,
				"leaf"
			)
	for from: int in [102, 192, 282, 12]:
		m.arc_fill(m.arc(MID, Vector2(22, 23.2), from, from + 66), 0, 2, "leaf")
	for angle: int in [90, 180, 270, 0]:
		for side: int in [-1, 1]:
			var turn := deg_to_rad(angle + side * 15.0)
			var at := MID + Vector2i(roundi(cos(turn) * 22.5), roundi(sin(turn) * 22.5))
			m.column(at.x, at.y, 1, 0, 4, "leaf")


## 大きな生け垣の輪。下を南と西の抜け道がくぐり、上は石を敷いた道。
func _ring() -> void:
	var wall := m.arc(MID, Vector2(12, 19.3))
	m.arc_fill(wall, 0, TOP - 1, "leaf")
	for at in wall:
		m.paint(at.x, at.y, at.x, at.y, TOP - 1, "brick")
	for from: int in [20, 110, 205, 295]:
		m.arc_fill(m.arc(MID, Vector2(18.4, 19.3), from, from + 50), TOP, TOP, "leaf")
		m.arc_fill(m.arc(MID, Vector2(12, 12.8), from, from + 50), TOP, TOP, "leaf")
	for from: int in [110, 235]:
		m.arc_fill(m.arc(MID, Vector2(16.6, 17.6), from, from + 45), TOP, TOP, "leaf")
	# 東の階段の口と、南の橋の口のあいだの高い生け垣。遠回りに、北と西を巡らせる
	m.arc_fill(m.arc(MID, Vector2(12, 19.3), 40, 52), TOP, TOP + 2, "leaf")
	m.arch(-2, 3, 2, 12, 0, 5, false, "leaf")
	m.arch(-20, -10, -11, -6, 0, 4, true, "leaf")


## 北の植えこみ（2）から、輪の中を東へ回りながら上がる階段。
func _north_stairs() -> void:
	m.arc_fill(m.arc(MID, Vector2(9.5, 12.5), 240, 290), 0, 1, "brick")
	m.carve(-1, 2, -23, 1, 5, -19)
	m.arc_carve(m.arc(MID, Vector2(15.0, 18.2), 262, 284), 2, 5)
	for i in 8:
		var step := m.arc(MID, Vector2(15.0, 18.2), 284 + i * 12, 296.0 + i * 12)
		m.arc_fill(step, 0, 2 + i, "brick")
		m.arc_carve(step, 3 + i, 3 + i + (3 if i < 3 else TOP))


## 西の抜け道の天窓。棚に木の実を持ったうさぎ、北の奥に鐘。
func _rabbit_window() -> void:
	m.carve(-16, NEST, -14, -14, MazeKit.SKY, -11)
	m.carve(-16, 3, -10, -14, MazeKit.SKY, -9)
	m.fill(-16, 0, -14, -14, NEST - 1, -11, "brick")


## まんなかのあずまや。橋で渡った高さから、まわりの段で屋根の下へ。
func _pavilion() -> void:
	m.column(MID.x, MID.y, 6, 0, TOP - 1, "brick")
	m.column(MID.x, MID.y, 3, TOP, FLAG - 1, "brick")
	m.spiral(MID, Vector2(3.3, 6.4), 150, 55, Vector2i(TOP + 1, FLAG), "brick")
	for x: int in [-2, 2]:
		for z: int in [-2, 2]:
			m.fill(MID.x + x, FLAG, MID.y + z, MID.x + x, FLAG + 3, MID.y + z, "brick")
	for i in 5:
		m.column(MID.x, MID.y, 4 - i, FLAG + 4 + i, FLAG + 4 + i, "slate")
	for angle in 8:
		var turn := deg_to_rad(angle * 45.0 + 22.5)
		var at := MID + Vector2i(roundi(cos(turn) * 6.2), roundi(sin(turn) * 6.2))
		m.fill(at.x, 1, at.y, at.x, 6 + angle % 2 * 2, at.y, "leaf")


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	var walker := CampaignKit.stone(stage, "sign_stone", Vector3i(-8, 0, -4))
	walker.color = StageParts.SIGN_COLOR
	StageParts.sign(walker.tokens, RuleAction.Kind.FORWARD)
	var lift := m.lift(stage, "sign_lift", 2, -17, 0)
	StageParts.sign(lift.tokens, RuleAction.Kind.JUMP)
	VariantKit.plate(stage, "walk_plate", Vector3i(-8, 0, -16))
	var gate := MazeKit.pillar(
		stage, "stair_gate", Vector3i(-1, 2, -20), Vector3i(3, 4, 1), ["walk_plate"]
	)
	gate.skin = "brick"
	stage.bells = [StageDef.BellSpec.new("terrace_bell", Vector3(-14.5, NEST, -13.5))]
	var bunny := CampaignKit.wish_creature(
		stage, "sign_bunny", Vector3(-14.5, NEST, -10.5), Creature.MODEL_WISH, [], "木の実"
	)
	bunny.wish_text = "木の実で鐘を鳴らしたい"
	StageParts.sign(bunny.tokens, RuleAction.Kind.THROW)
	var bridge := MazeKit.riser(
		stage, "pavilion_bridge", Vector3i(-1, 0, -2), Vector3i(3, TOP, 7), ["terrace_bell"]
	)
	bridge.skin = "brick"
	bridge.mode = MechanismSpecs.DoorMode.LATCH
	m.socket(bridge)
	VariantKit.hint(stage, Vector3(-6.5, 0, -2.5), "recall", "F", "札を取ると自分に付く。使わない物へ預けよう")
