extends RefCounted
## 風見の段々（O2-1）のソロ配置: 空の地面から、さかさまにぶら下がった 3 本の塔。考え方と解き方は
## docs/stage-redesign/o2-1-o2-1.md。
##
## 芯: 塔のあいだの風は高さで向きが変わる。上はどこも強い向かい風で、いちばん低い所だけ追い風が吹く。
## 高い窓からではなく、塔の先まで降りて（沈んで）から渡り、向こうの塔を下から登り返す。
##
## 段: -3 = 北の塔の底、4 = 南の塔の先、10 = 旗の塔、14 = 出発の張り出し、18 = 北の塔の窓、22 = 風船の窓。

const SOUTH := Vector2i(0, 18)
const NORTH := Vector2i(-8, -18)
const EAST := Vector2i(15, -17)
const TIP := 4
const COURT := 14
const ATTIC := 22
const ROOT := -3
const LOFT := 18
const FLAG := 10

const GUIDE := "風の向きは、高さによって違う"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, [RuleAction.Kind.FORWARD, RuleAction.Kind.JUMP])
	_south_tower()
	_north_tower()
	_flag_tower()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-1.0, COURT, 4.5))
	stage.checkpoints = [Vector3(-8.5, ROOT, -6.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(14, FLAG - 0.1, -19), Vector3(4, 3, 4)),
		{"bunny": AABB(Vector3(-1, LOFT + 2.5, -23), Vector3(2, 2, 2))}
	)
	stage.target_minutes = 24


# --- 地形 -------------------------------------------------------------------


## 空の地面のかたまり。下の面から塔が生える。
func _sky_root(at: Vector2i, y: int, radius: int) -> void:
	m.column(at.x, at.y, radius - 2, y, y + 1, "rock")
	m.column(at.x, at.y, radius, y + 2, y + 4, "rock")


## 南の塔。まんなかのらせんで、先（4）・張り出し（14）・風船の窓（22）がつながる。
func _south_tower() -> void:
	var at := SOUTH
	m.column(at.x, at.y, 6, TIP - 2, ATTIC + 4, "moon")
	m.column(at.x, at.y, 7, COURT + 5, COURT + 5, "nightslate")
	m.column(at.x, at.y, 7, ATTIC + 5, ATTIC + 5, "nightslate")
	m.column(at.x, at.y, 10, TIP - 2, TIP - 1, "moon")
	m.hanging_roof(at.x, at.y, TIP - 3, 8)
	_sky_root(at, ATTIC + 6, 11)
	m.shaft(at.x, at.y, 4, TIP, ATTIC + 3)
	m.spiral(at, Vector2(1.6, 4.9), 225, 45, Vector2i(TIP + 1, ATTIC), "nightslate")
	m.carve(at.x - 7, TIP, at.y - 1, at.x - 3, TIP + 3, at.y + 1)
	m.carve(at.x - 1, COURT, at.y - 6, at.x + 1, COURT + 3, at.y - 3)
	m.carve(at.x - 1, ATTIC, at.y - 6, at.x + 1, ATTIC + 3, at.y - 3)
	m.fill(-4, COURT - 2, 2, 4, COURT - 1, 12, "moon")
	m.fill(-4, COURT, 12, 4, COURT + 4, 12, "moon")
	m.carve(-1, COURT, 11, 1, COURT + 3, 12)
	m.fill(-3, ATTIC - 2, 7, 3, ATTIC - 1, 12, "moon")
	# 箱を落とす穴
	m.carve(3, COURT - 2, 9, 3, COURT - 1, 9)
	m.fill(4, COURT, 9, 4, COURT, 11, "nightslate")
	m.fill(3, COURT, 8, 3, COURT, 8, "nightslate")
	m.fill(-4, COURT, 2, -4, COURT, 2, "nightslate")
	m.fill(4, COURT, 2, 4, COURT, 2, "nightslate")


## 北の塔。底から入り、とぎれた段を箱で越えて、東の窓（18）へ。
func _north_tower() -> void:
	var at := NORTH
	m.column(at.x, at.y, 6, ROOT - 2, LOFT + 4, "moon")
	m.column(at.x, at.y, 7, 7, 7, "nightslate")
	m.column(at.x, at.y, 9, ROOT - 2, ROOT - 1, "moon")
	m.fill(-13, ROOT - 2, -10, -3, ROOT - 1, -6, "moon")
	m.hanging_roof(at.x, at.y, ROOT - 3, 7)
	_sky_root(at, LOFT + 5, 10)
	m.shaft(at.x, at.y, 4, ROOT, LOFT + 3)
	m.spiral(at, Vector2(1.6, 4.9), 0, 45, Vector2i(ROOT + 5, LOFT), "nightslate")
	m.carve(at.x - 1, ROOT, at.y + 3, at.x + 1, ROOT + 3, at.y + 6)
	m.carve(at.x + 3, LOFT, at.y - 1, at.x + 6, LOFT + 3, at.y + 1)
	m.fill(-2, LOFT - 2, -24, 2, LOFT - 1, -12, "moon")
	m.fill(-1, LOFT, -20, -1, LOFT, -20, "nightslate")
	m.fill(-1, LOFT, -21, -1, LOFT + 1, -21, "nightslate")
	m.fill(-1, LOFT, -23, 0, LOFT + 2, -22, "nightslate")
	# 塔のわきの明かり窓
	for y: int in [2, 9]:
		m.carve(at.x - 1, y, at.y + 4, at.x + 1, y + 2, at.y + 6)
		m.fill(at.x, y, at.y + 6, at.x, y + 2, at.y + 6, "nightslate")


## 旗の塔。屋根だけが上を向いた、小さなさかさの塔。
func _flag_tower() -> void:
	var at := EAST
	m.column(at.x, at.y, 5, FLAG - 2, FLAG - 1, "moon")
	m.column(at.x, at.y, 4, FLAG - 7, FLAG - 3, "moon")
	m.hanging_roof(at.x, at.y, FLAG - 8, 5)
	for side: Array in [[-3, 3], [3, 3], [-3, -3], [3, -3]]:
		m.fill(
			at.x + side[0], FLAG, at.y + side[1], at.x + side[0], FLAG + 4, at.y + side[1], "moon"
		)
	m.fill(at.x - 3, FLAG + 5, at.y - 3, at.x + 3, FLAG + 5, at.y + 3, "nightslate")
	# 北の塔から降りてくる西と、見通す南は、屋根を開けておく
	m.carve(at.x - 3, FLAG + 5, at.y - 2, at.x + 2, FLAG + 5, at.y + 3)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	for box: Array in [
		["drop_box", Vector3i(3, COURT, 11)], ["moon_lift", Vector3i(NORTH.x, ROOT, NORTH.y)]
	]:
		var stone := StageDef.BlockSpec.new(box[0], box[1])
		stone.color = CampaignKit.LIFT_COLOR
		stage.blocks.append(stone)
	CampaignKit.item(stage, RuleAction.Kind.FLOAT, Vector3(0.5, ATTIC, 8.5))
	CampaignKit.item(stage, RuleAction.Kind.RIGHT, Vector3(1.5, LOFT, -13.5))
	VariantKit.plate(stage, "tip_plate", Vector3i(3, TIP, 9), 1)
	var gate := MazeKit.pillar(
		stage, "attic_gate", Vector3i(-1, ATTIC, 12), Vector3i(3, 4, 1), ["tip_plate"]
	)
	gate.skin = "nightslate"
	CampaignKit.wish_creature(stage, "bunny", Vector3(0.5, LOFT, -16.5), Creature.MODEL_WISH)
	stage.nature.add_wind(Vector3i(-20, 8, -8), Vector3i(24, 30, 1), Vector3i(0, 0, 1), 6.0)
	stage.nature.add_wind(Vector3i(-20, -14, -8), Vector3i(24, 7, 7), Vector3i(0, 0, -1))
