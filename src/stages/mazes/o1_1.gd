extends RefCounted
## 歯車の渡し（O1-1）のソロ配置: 底の抜けた機械の穴に浮く、骨だけの大歯車。まわりを、つり棚・渡り廊下・機関室・
## 寝かせた歯車・時計塔が取り巻く。考え方と解き方は docs/stage-redesign/o1-1-o1-1.md。
##
## 芯: 大歯車へ行けるのは箱だけで、自分は最後まで手が届かない。送り出す前に、曲がるための力まで全部持たせて、
## 離れた棚から 1 つずつ動かす。
##
## 段: 0 = 機械の床、4 = 大歯車、6 = 渡り廊下と機関室、8 = 出発の桟橋、12 = 機関室の屋根と寝かせた歯車、
## 13 = つり棚、18 = 棚の張り出しと旗。

const HALL := 6
const DOCK := 8
const TRACK := 4
const ROOF := 12
const LOFT := 13
const FLAG := 18
## 動く床・歯の長さ。沈むと、上に残った箱が落下の境より下へ行く。
const SHAFT := 18

const GUIDE := "箱に持たせた力は、箱がどこにいても自分の合図で動く"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, [RuleAction.Kind.FORWARD, RuleAction.Kind.JUMP])
	_floor()
	_stair_tower()
	_loft()
	_gallery_and_hall()
	_great_gear(stage)
	_flat_gear()
	_clock_tower()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, DOCK, 24.5))
	stage.checkpoints = [
		Vector3(-24.5, LOFT, 2.5), Vector3(8.5, HALL, 14.5), Vector3(20.5, ROOF, -13.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(4, FLAG - 0.1, -34), Vector3(4, 3, 4)),
		{"wish": AABB(Vector3(14, ROOF + 2.5, -18), Vector3(2, 2, 2))}
	)
	stage.target_minutes = 22


# --- 地形 -------------------------------------------------------------------


func _floor() -> void:
	m.fill(-31, -2, 8, 24, -1, 28, "iron")
	m.fill(12, -2, -4, 26, -1, 7, "iron")
	# 出発の桟橋と、西へ下りる階段
	m.fill(-6, DOCK - 2, 19, 8, DOCK - 1, 28, "brass")
	for leg: Array in [[-6, 19], [7, 19], [-6, 27], [7, 27], [0, 19]]:
		m.fill(leg[0], 0, leg[1], leg[0] + 1, DOCK - 3, leg[1] + 1, "iron")
	for i in 7:
		var x := -8 - i * 2
		m.fill(x, DOCK - 3 - i, 22, x + 1, DOCK - 2 - i, 25, "brass")
	# 床の機械（かまど・管）
	for tank: Array in [[14, 20, 3, 4], [20, 24, 2, 6], [20, 14, 2, 3], [-14, 15, 2, 3]]:
		m.column(tank[0], tank[1], tank[2], 0, tank[3], "trim")
		m.column(tank[0], tank[1], tank[2] - 1, tank[3] + 1, tank[3] + 1, "brass")
	m.fill(14, 5, 20, 14, 15, 20, "trim")
	m.fill(20, 7, 24, 20, 12, 24, "trim")
	# かまどの火
	m.fill(11, 1, 19, 11, 2, 21, "ember")
	m.fill(18, 1, 23, 18, 3, 25, "ember")
	m.fill(-12, 1, 14, -12, 1, 16, "ember")


## 登り口の塔。中のらせんが渡り廊下とつり棚の高さで外へ開く。
func _stair_tower() -> void:
	m.column(-25, 14, 6, 0, LOFT - 1, "iron")
	m.shaft(-25, 14, 4, 0, LOFT + 8)
	m.spiral(Vector2i(-25, 14), Vector2(1.6, 4.9), 167.1, 38.57, Vector2i(1, LOFT), "brass")
	m.carve(-24, 0, 17, -22, 3, 21)
	m.carve(-22, HALL, 13, -18, HALL + 3, 15)
	m.fill(-26, LOFT - 2, 8, -22, LOFT - 1, 10, "iron")
	for post: Array in [[-31, 14], [-20, 16], [-28, 19]]:
		m.fill(post[0], LOFT, post[1], post[0], LOFT + 6, post[1], "iron")
	m.gear(Vector3i(-25, LOFT + 7, 14), 6, 1, 12, 1, 0.0, "trim")


## つり棚。塔とのあいだは底なしで、人は跳べるが箱は出られない。
func _loft() -> void:
	m.fill(-30, LOFT - 3, -7, -20, LOFT - 1, 4, "iron")
	m.fill(-30, LOFT - 1, -7, -20, LOFT - 1, 4, "brass")
	m.fill(-29, LOFT - 6, -6, -27, LOFT - 4, 2, "iron")
	m.fill(-28, 0, -3, -26, LOFT - 7, 0, "iron")
	m.fill(-27, LOFT, -5, -20, FLAG - 1, -1, "iron")
	m.fill(-27, FLAG - 1, -5, -20, FLAG - 1, -1, "brass")
	m.carve(-22, LOFT, -2, -22, LOFT, -1)
	# 送り出し口の両わき。横へ動く力を先に持たせても、箱は待っていられる
	m.fill(-23, LOFT, 0, -23, LOFT, 0, "iron")
	m.fill(-21, LOFT, 0, -21, LOFT, 0, "iron")
	m.wheel(Vector3i(-31, LOFT + 3, -2), 5, 10, 3, 1, true, "trim")


## 穴の南を横切る渡り廊下と、機関室。
func _gallery_and_hall() -> void:
	m.fill(-20, HALL - 2, 13, 12, HALL - 1, 15, "iron")
	m.fill(-20, HALL - 1, 13, 12, HALL - 1, 15, "brass")
	for x: int in [-13, -4, 5]:
		m.fill(x, 0, 14, x, HALL - 3, 14, "iron")
	m.fill(12, 0, -1, 26, ROOF - 1, 16, "iron")
	m.carve(14, HALL, 1, 24, ROOF - 2, 14)
	m.carve(12, HALL, 13, 14, HALL + 3, 15)
	m.fill(12, ROOF - 1, -1, 26, ROOF - 1, 16, "brass")
	# 西の窓から大歯車が見える
	m.carve(12, HALL + 1, 3, 13, HALL + 3, 7)
	# 奥の階段で屋根へ
	for i in 6:
		m.fill(22, HALL, 10 - i * 2, 24, HALL + i, 11 - i * 2, "brass")
	m.carve(22, ROOF - 1, 1, 24, MazeKit.SKY, 8)
	m.fill(25, ROOF, 5, 26, ROOF + 5, 16, "iron")
	m.wheel(Vector3i(19, HALL + 3, 0), 3, 8, 0, 1)
	m.column(16, 6, 1, HALL, ROOF - 2, "brass")


## 骨だけの大歯車。まんなかの板は箱が走る道で、すき間は底なし。
func _great_gear(stage: StageDef) -> void:
	m.gear(Vector3i(0, TRACK - 4, 0), 9, 2, 12, 2, 8.0, "iron")
	m.shaft(0, 0, 7, -SHAFT, TRACK + 2)
	for leg: Array in [[6, 6], [-7, 6], [6, -7], [-7, -7]]:
		m.fill(leg[0], -8, leg[1], leg[0], TRACK - 5, leg[1], "iron")
	# 動かない床: 着く所と、板のある 3 か所。長い軸でつる
	for cell: Array in [[0, 5], [1, -1], [0, -3], [-4, 0]]:
		m.fill(cell[0], -7, cell[1], cell[0], TRACK - 1, cell[1], "brass")
	# 動かない歯
	m.fill(0, -7, 1, 0, TRACK + 2, 1, "iron")
	m.fill(-5, -7, 0, -5, TRACK + 1, 2, "iron")
	# 動く床と、動く歯（レバーで沈む）
	for part: Array in [
		[0, 2, 1, 3],
		[1, 0, 1, 5],
		[0, -2, 1, 2],
		[-1, 4, 1, 2],
		[-2, 3, 1, 2],
		[-3, 2, 1, 2],
		[-4, 1, 1, 2],
	]:
		_piston(stage, Vector3i(part[0], TRACK, part[1]), Vector2i(part[2], part[3]), "brass")
	for tooth: Array in [[1, -2], [0, -4], [-4, -1]]:
		_piston(stage, Vector3i(tooth[0], TRACK + 3, tooth[1]), Vector2i.ONE, "iron")


## 上面が at.y になる動く柱。
func _piston(stage: StageDef, at: Vector3i, span: Vector2i, skin: String) -> void:
	var door := MazeKit.pillar(
		stage,
		"piston_%d" % stage.mechanisms.doors.size(),
		at - Vector3i(0, SHAFT, 0),
		Vector3i(span.x, SHAFT, span.y),
		["clear_lever"]
	)
	door.skin = skin


## 寝かせた歯車。上に巣の台がある。
func _flat_gear() -> void:
	m.gear(Vector3i(18, ROOF - 2, -15), 7, 2, 12, 2, 15.0)
	m.carve(17, -2, -7, 19, -1, -2)
	m.column(18, -15, 2, -6, ROOF - 3, "iron")
	m.column(18, -15, 4, ROOF - 4, ROOF - 3, "iron")
	m.fill(15, ROOF, -15, 15, ROOF, -15, "iron")
	m.carve(15, ROOF - 2, -16, 15, ROOF - 1, -16)
	m.fill(14, ROOF, -18, 15, ROOF + 2, -17, "iron")
	m.fill(14, ROOF + 2, -18, 15, ROOF + 2, -17, "brass")
	m.fill(20, ROOF - 2, -25, 22, ROOF - 1, -20, "brass")


## 時計塔。正面の階段の上に旗。
func _clock_tower() -> void:
	m.fill(3, 0, -35, 25, ROOF - 1, -29, "iron")
	m.fill(3, ROOF, -35, 18, FLAG - 1, -29, "iron")
	for i in 5:
		m.fill(17 - i * 2, ROOF, -32, 18 - i * 2, ROOF + i, -29, "brass")
		m.carve(17 - i * 2, ROOF + i + 1, -32, 18 - i * 2, FLAG + 3, -29)
	m.fill(3, FLAG - 1, -35, 8, FLAG - 1, -29, "brass")
	m.fill(9, FLAG - 1, -35, 25, FLAG + 19, -33, "iron")
	m.fill(12, FLAG + 20, -35, 22, FLAG + 22, -33, "iron")
	m.wheel(Vector3i(17, FLAG + 11, -32), 6, 16, 4)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	var cog := StageDef.BlockSpec.new("cog", Vector3i(-22, LOFT, 0))
	cog.low_top = true
	cog.color = CampaignKit.LIFT_COLOR
	stage.blocks.append(cog)
	CampaignKit.item(stage, RuleAction.Kind.RIGHT, Vector3(-24.5, FLAG, -2.5))
	CampaignKit.item(stage, RuleAction.Kind.LEFT, Vector3(17.5, HALL, 3.5))
	var home := MechanismSpecs.WarpSpec.new("warp_home", Vector3i(-22, LOFT, -1), "warp_gear")
	home.needs_forward = true
	stage.mechanisms.warps.append(home)
	OptionalWorlds.warp(stage, "warp_gear", Vector3i(0, TRACK, 5))
	OptionalWorlds.lever(stage, "clear_lever", Vector3(-20.8, LOFT, 2.5))
	VariantKit.plate(stage, "gate_plate", Vector3i(1, TRACK, -1))
	VariantKit.plate(stage, "bridge_plate", Vector3i(0, TRACK, -3))
	VariantKit.plate(stage, "side_plate", Vector3i(-4, TRACK, 0))
	var gate := MazeKit.pillar(
		stage, "cog_gate", Vector3i(12, HALL, 13), Vector3i(2, 4, 3), ["gate_plate"]
	)
	gate.mode = MechanismSpecs.DoorMode.LATCH
	gate.skin = "brass"
	var bridge := MazeKit.riser(
		stage,
		"roof_bridge",
		Vector3i(17, ROOF - 14, -7),
		Vector3i(3, 14, 6),
		["bridge_plate", "side_plate"]
	)
	bridge.skin = "brass"
	VariantKit.plate(stage, "step_plate", Vector3i(16, ROOF, -16))
	var step := MazeKit.riser(
		stage, "nest_step", Vector3i(15, ROOF, -16), Vector3i(1, 2, 1), ["step_plate"]
	)
	step.skin = "brass"
	CampaignKit.wish_creature(stage, "wish", Vector3(16.5, ROOF, -13.5))
	VariantKit.hint(stage, Vector3(-22.5, LOFT, 2.0), "single", "W", "単発で渡した力は、離れていても自分のキーで動く")
