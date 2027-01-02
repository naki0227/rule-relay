extends RefCounted
## 時計じかけの回廊（O1-2）のソロ配置: 大きな文字盤の裏側。階ごとに向きの違う回廊が、下りながら奥の丸い塔へ続く。
## 考え方と解き方は docs/stage-redesign/o1-2-o1-2.md。
##
## 芯: 鐘は文字盤の前に 1 つだけで、鳴っているあいだ、どの階の戸も同時に開く。戸は、間に何かがあれば閉じない。
## 1 つ目の戸に箱を挟んだまま残すから、中の戸の支度をして鐘へ戻れる。
##
## 段: 0 = 裏庭、9 = 重さの間と奥の塔、15 = 振り子の間、21 = 文字盤の前と最初の回廊、27 = 旗。

const YARD := 0
const HALL := 9
const ROOM := 15
const TOP := 21
const FLAG := 27
const STAIRS := Vector2i(15, 18)
const ROUND := Vector2i(-20, -20)

const GUIDE := "ひとつの鐘で、どの戸が開くのかを全部見つける"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, [RuleAction.Kind.FORWARD, RuleAction.Kind.JUMP])
	_terrace()
	_dial()
	_first_corridor()
	_pendulum_room()
	_second_corridor()
	_weighing_hall()
	_round_tower()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-9.0, TOP, 20.5))
	stage.checkpoints = [
		Vector3(4.5, ROOM, -5.5), Vector3(-23.5, HALL, -6.5), Vector3(12.5, YARD, 6.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-14, FLAG - 0.1, -22), Vector3(3, 3, 4)),
		{"kit": AABB(Vector3(-21, HALL + 2.5, -20), Vector3(2, 2, 2))}
	)
	stage.target_minutes = 26


# --- 地形 -------------------------------------------------------------------


## 文字盤の前のテラス。下は裏庭で、東のらせんだけが登り口。
func _terrace() -> void:
	m.fill(-14, YARD - 2, -1, 21, YARD - 1, 26, "iron")
	m.fill(-14, TOP - 2, 10, 9, TOP - 1, 26, "brass")
	for x: int in [-13, -5, 3]:
		for z: int in [11, 24]:
			m.fill(x, YARD, z, x + 1, TOP - 3, z + 1, "iron")
			m.fill(x - 1, TOP - 4, z - 1, x + 2, TOP - 3, z + 2, "iron")
	var at := STAIRS
	m.column(at.x, at.y, 6, YARD, TOP - 1, "iron")
	m.shaft(at.x, at.y, 4, YARD, MazeKit.SKY)
	m.spiral(at, Vector2(1.6, 4.9), 225, 38.25, Vector2i(YARD + 1, TOP), "brass")
	m.carve(at.x - 7, YARD, at.y - 1, at.x - 3, YARD + 3, at.y + 1)
	m.fill(at.x - 1, TOP - 2, at.y - 7, at.x + 1, TOP - 1, at.y - 5, "brass")
	m.fill(9, TOP - 2, at.y - 7, at.x + 1, TOP - 1, at.y - 5, "brass")
	m.gear(Vector3i(at.x, TOP - 3, at.y), 6, 2, 12, 1, 0.0, "trim")
	m.shaft(at.x, at.y, 4, TOP - 3, TOP - 1)
	m.spiral(at, Vector2(1.6, 4.9), 270 - 38.25 * 3, 38.25, Vector2i(TOP - 3, TOP), "brass")
	# 裏庭の機械
	m.column(-6, 18, 3, YARD, YARD + 5, "iron")
	m.gear(Vector3i(-6, YARD + 6, 18), 4, 1, 9, 1, 0.0, "trim")
	m.column(2, 5, 2, YARD, YARD + 8, "iron")
	m.gear(Vector3i(2, YARD + 9, 5), 5, 1, 10, 1, 0.0, "trim")


## 大きな文字盤。12 の目印と 2 本の針。戸は 6 時の所。
func _dial() -> void:
	var middle := Vector2i(1, TOP + 9)
	for x in range(-9, 10):
		for y in range(-10, 11):
			var far := Vector2(x, y).length()
			if far > 10.4:
				continue
			var kind := "trim" if far > 9.0 else "enamel"
			m.fill(middle.x + x, middle.y + y, 8, middle.x + x, middle.y + y, 9, kind)
	for hour in 12:
		var way := Vector2.UP.rotated(TAU * hour / 12.0) * 7.6
		var x := middle.x + roundi(way.x)
		var y := middle.y - roundi(way.y)
		m.fill(x, y, 10, x, y, 10, "iron")
	for i in 7:
		m.fill(middle.x, middle.y + i, 10, middle.x, middle.y + i, 10, "iron")
	for i in 5:
		m.fill(
			middle.x + i,
			middle.y + roundi(i * 0.5),
			10,
			middle.x + i,
			middle.y + roundi(i * 0.5),
			10,
			"iron"
		)
	m.fill(-3, TOP, 8, 5, TOP + 4, 9, "iron")
	# 箱の通り道。うしろからしか触れず、横へは出られない
	m.fill(1, TOP, 10, 3, TOP + 2, 13, "iron")
	m.carve(2, TOP, 10, 2, TOP, 13)


## 最初の回廊（北向き）。東の抜け口からは裏庭へ落ちられる。
func _first_corridor() -> void:
	m.fill(-3, TOP - 3, -2, 5, TOP + 4, 7, "iron")
	m.fill(-3, TOP + 4, -2, 5, TOP + 4, 7, "brass")
	m.carve(0, TOP, -2, 2, TOP + 3, 9)
	m.fill(0, TOP - 1, -2, 2, TOP - 1, 9, "brass")
	m.fill(2, TOP, 8, 2, TOP, 8, "iron")
	m.carve(3, TOP, 2, 5, TOP + 3, 4)


## 振り子の間。最初の回廊の突き当たりから、床が 6 段落ちる。北の床は切れている。
func _pendulum_room() -> void:
	m.fill(-10, ROOM - 2, -13, 10, ROOM - 1, 1, "iron")
	m.fill(-8, ROOM - 1, -13, 8, ROOM - 1, -3, "brass")
	m.fill(-10, ROOM, -3, 10, TOP - 4, 1, "iron")
	m.fill(6, TOP - 3, -3, 10, TOP + 4, 1, "iron")
	m.fill(-10, ROOM, -13, -9, TOP + 4, -3, "iron")
	m.fill(9, ROOM, -13, 10, TOP + 4, -3, "iron")
	m.fill(-10, TOP + 4, -13, 10, TOP + 4, -3, "iron")
	m.carve(-8, ROOM, -13, 8, TOP + 3, -3)
	# 回廊へ戻る階段
	m.carve(3, ROOM, -2, 8, TOP + 3, 0)
	for i in 5:
		m.fill(3 + i, ROOM, -2, 3 + i, TOP - 2 - i, 0, "brass")
	# 東の丸窓と、つり下がった振り子
	m.carve(9, ROOM + 2, -9, 10, ROOM + 5, -6)
	m.fill(4, ROOM + 5, -10, 4, TOP + 3, -10, "trim")
	m.wheel(Vector3i(4, ROOM + 4, -10), 2, 6, 0, 1, false, "trim")
	m.carve(3, TOP + 4, -8, 5, MazeKit.SKY, -5)
	# 箱の止まり
	m.fill(1, ROOM, -10, 1, ROOM, -10, "iron")


## 2 つ目の回廊（西向き）。
func _second_corridor() -> void:
	m.fill(-20, ROOM - 2, -12, -10, ROOM + 5, -6, "iron")
	m.fill(-20, ROOM - 1, -10, -9, ROOM - 1, -8, "brass")
	m.carve(-20, ROOM, -10, -9, ROOM + 3, -8)
	m.fill(-10, ROOM, -8, -10, ROOM, -8, "iron")
	m.carve(-16, ROOM + 1, -12, -14, ROOM + 3, -11)
	# 重さの間から戻る外階段。箱を 2 つとも連れて行く人は、ここを通って次の箱を取りに来る
	for i in 6:
		m.fill(-20 + i, HALL - 2, -5, -20 + i, HALL + i, -4, "brass")
	m.fill(-14, ROOM - 2, -5, -11, ROOM - 1, -4, "brass")
	m.carve(-13, ROOM, -7, -12, ROOM + 3, -6)
	m.fill(-13, ROOM - 1, -7, -12, ROOM - 1, -6, "brass")
	m.fill(-23, HALL - 2, -5, -21, HALL - 1, -4, "brass")


## 重さの間。西のふちは切れ、東の細い道は振り子の間の下をくぐって裏庭の上へ出る。
func _weighing_hall() -> void:
	m.fill(-25, HALL - 2, -13, -11, HALL - 1, -5, "iron")
	m.fill(-25, HALL - 1, -13, -11, HALL - 1, -5, "brass")
	m.fill(-10, HALL - 2, -8, 8, HALL - 1, -6, "iron")
	m.fill(-10, HALL - 1, -8, 8, HALL - 1, -6, "brass")
	m.fill(6, HALL - 2, -5, 8, HALL - 1, -2, "brass")
	for leg: Array in [[-24, -12], [-13, -6], [-1, -7], [7, -7]]:
		m.fill(leg[0], -6, leg[1], leg[0], HALL - 3, leg[1], "iron")
	m.fill(-13, HALL, -13, -12, ROOM - 3, -12, "iron")
	m.fill(-22, HALL, -9, -22, HALL, -9, "iron")


## 奥の丸い塔。中のらせんで旗の張り出しへ。
func _round_tower() -> void:
	var at := ROUND
	m.column(at.x, at.y, 7, HALL - 3, FLAG - 1, "iron")
	m.column(at.x, at.y, 4, HALL - 9, HALL - 4, "iron")
	m.shaft(at.x, at.y, 5, HALL, MazeKit.SKY)
	m.column(at.x, at.y, 5, HALL - 1, HALL - 1, "brass")
	m.spiral(at, Vector2(3.2, 5.8), 180, 30, Vector2i(HALL + 1, FLAG), "brass")
	m.fill(-24, HALL, -14, -16, HALL + 6, -13, "iron")
	m.carve(-23, HALL, -16, -21, HALL + 3, -13)
	m.fill(-21, HALL, -14, -21, HALL, -14, "iron")
	m.carve(-19, HALL + 6, -27, -17, HALL + 9, -25)
	m.fill(-15, FLAG - 2, -23, -10, FLAG - 1, -17, "brass")
	m.fill(-14, HALL + 12, -21, -12, FLAG - 3, -19, "iron")
	# 巣の段々
	m.fill(-18, HALL, -19, -18, HALL, -19, "iron")
	m.fill(-19, HALL, -19, -19, HALL + 1, -19, "iron")
	m.fill(-21, HALL, -20, -20, HALL + 2, -19, "brass")


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	for box: Array in [["cog_a", Vector3i(2, TOP, 12)], ["cog_b", Vector3i(-4, ROOM, -8)]]:
		var stone := StageDef.BlockSpec.new(box[0], box[1])
		stone.color = CampaignKit.LIFT_COLOR
		stage.blocks.append(stone)
	CampaignKit.item(stage, RuleAction.Kind.LEFT, Vector3(-4.5, TOP, 14.5))
	stage.mechanisms.timed_bells = [
		MechanismSpecs.TimedBellSpec.new("clock", Vector3(-12.5, TOP, 25.0), 2.5)
	]
	var first := MazeKit.pillar(
		stage, "dial_gate", Vector3i(0, TOP, 9), Vector3i(3, 4, 1), ["clock"]
	)
	first.skin = "brass"
	var second := MazeKit.pillar(
		stage, "room_gate", Vector3i(-9, ROOM, -10), Vector3i(1, 4, 3), ["clock"]
	)
	second.skin = "brass"
	VariantKit.plate(stage, "scale", Vector3i(-21, HALL, -12), 2, Vector2i(1, 2))
	var third := MazeKit.pillar(
		stage, "tower_gate", Vector3i(-23, HALL, -13), Vector3i(3, 4, 1), ["scale"]
	)
	third.skin = "brass"
	CampaignKit.wish_creature(stage, "kit", Vector3(-18.5, HALL, -16.5), Creature.MODEL_KIT)
	VariantKit.hint(stage, Vector3(2.5, TOP, 15.0), "push", "W", "くり返しで渡すと、箱は進めるようになるまで押し続ける")
