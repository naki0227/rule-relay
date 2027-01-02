extends RefCounted
## 凍った池（O3-4）のソロ配置: 夜に光る植物の温室。考え方と解き方は docs/stage-redesign/o3-4-o3-4.md。
##
## 芯: 真上に重なった二枚の氷と、そのあいだを吹き上がる風。軽い箱は風の口で上の氷へ昇り、おもりを持った箱は
## 口の上で止まる。おもりは 1 つ、箱は二つ。下の重い板と、上の軽い板を、同時に押さえる。
##
## 段: 11 = 回廊と旗の台、6 = 上の氷と西の水路、0 = 中庭・川・北の庭、-5 = 下の氷。

const PIT := -5
const RINK := 6
const WALK := 11
const NEST := Vector3i(3, 3, -21)
const ROCKS_LOW: Array[Vector2i] = [
	Vector2i(-3, -4), Vector2i(0, -3), Vector2i(2, -6), Vector2i(2, -5)
]
const ROCKS_HIGH: Array[Vector2i] = [Vector2i(-3, -2), Vector2i(-2, -2), Vector2i(-1, -4)]
const VENT := Vector2i(-2, -5)

const GUIDE := "軽いものは風に乗り、重いものは残る"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_court()
	_rinks()
	_wings(stage)
	_garden(stage)
	_mechanisms(stage)
	m.dress(-40, -9, -40, 40, 40, 40, "girder")
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.5, 0, 31.0))
	stage.checkpoints = [Vector3(7.5, 0, 4.5), Vector3(-15.0, RINK, -4.0)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(15, WALK + 1.9, -2), Vector3(3, 3, 3)),
		{"bunny": AABB(Vector3(NEST) - Vector3(0, 0.5, 0), Vector3(2, 2, 2))}
	)
	VariantKit.support(stage, ["rink_plate", "pit_plate"], "上と下の氷の板に、箱をとめておく")
	stage.target_minutes = 30


# --- 地形 -------------------------------------------------------------------


## 中庭と、まわりの回廊。
func _court() -> void:
	m.fill(-4, -8, -13, 9, -1, 7, "terra")
	m.fill(-3, -1, -13, 9, -1, 7, "tile")
	m.fill(-4, WALK - 1, -10, 6, WALK - 1, 3, "girder")
	for at: Vector2i in [
		Vector2i(-4, -10), Vector2i(6, -10), Vector2i(-4, 3), Vector2i(6, 3), Vector2i(6, -4)
	]:
		m.fill(at.x, 0, at.y, at.x, WALK - 2, at.y, "girder")


## 上下二枚の氷。間の床の穴は、下の風の口の真上。
func _rinks() -> void:
	m.fill(-4, 0, -6, -4, RINK - 1, -1, "pane")
	m.fill(-4, RINK - 1, -7, 3, RINK - 1, 0, "girder")
	m.fill(-4, RINK, -7, 3, WALK - 2, 0, "pane")
	for at: Vector2i in [Vector2i(-4, -7), Vector2i(3, -7), Vector2i(-4, 0), Vector2i(3, 0)]:
		m.fill(at.x, 0, at.y, at.x, WALK - 2, at.y, "girder")
	m.carve(-3, RINK, -6, 2, MazeKit.SKY, -1)
	m.carve(-3, PIT, -6, 2, -1, -1)
	m.paint(-3, -6, 2, -1, PIT - 1, "ice")
	m.paint(-3, -6, 2, -1, RINK - 1, "ice")
	for at in ROCKS_LOW:
		m.fill(at.x, PIT, at.y, at.x, PIT, at.y, "terra")
	for at in ROCKS_HIGH:
		m.fill(at.x, RINK, at.y, at.x, RINK, at.y, "terra")
	m.carve(VENT.x, RINK - 1, VENT.y, VENT.x, RINK - 1, VENT.y)
	m.paint(VENT.x, VENT.y, VENT.x, VENT.y, PIT - 1, "girder")
	# 上の氷の西の口
	m.carve(-4, RINK, -4, -4, RINK + 2, -4)


## 十字の四つの翼。南 = 川と岸、西 = 空中の水路、北 = 巣の庭、東 = 旗の台。
func _wings(stage: StageDef) -> void:
	m.fill(-9, -8, 18, 10, -1, 33, "terra")
	m.fill(-9, -1, 18, 10, -1, 33, "tile")
	# 川の樋のへり。両岸のへりはつながらない（歩いては渡れない）
	m.fill(-22, -2, 18, 21, -1, 18, "girder")
	m.fill(-22, -2, 7, -5, -1, 7, "girder")
	m.fill(10, -2, 7, 21, -1, 7, "girder")
	m.pool(stage, -22, 8, 21, 17, 0, Vector3i.RIGHT)
	# 西: 水路と、その先の台。台から回廊へ上がる
	m.fill(-13, RINK - 1, -6, -5, RINK, -2, "girder")
	m.fill(-18, RINK - 2, -10, -13, RINK - 1, -1, "terra")
	m.fill(-18, RINK - 1, -10, -13, RINK - 1, -1, "tile")
	m.pool(stage, -12, -5, -5, -3, RINK)
	m.stairs(Vector2i(-13, -9), Vector2i(1, 0), 2, RINK, WALK, 2, RINK - 1)
	m.fill(-3, WALK - 1, -9, -3, WALK - 1, -8, "girder")
	# 北
	m.fill(-3, -3, -16, 1, -1, -14, "girder")
	m.fill(-7, -6, -26, 8, -1, -17, "terra")
	m.fill(-7, -1, -26, 8, -1, -17, "tile")
	m.fill(-4, 0, -14, 9, 5, -14, "pane")
	m.fill(-2, 0, -14, 1, 5, -14, "girder")
	m.carve(-1, 0, -14, 0, 3, -14)
	m.fill(1, 0, -20, 1, 0, -20, "terra")
	m.fill(2, 0, -20, 2, 1, -20, "terra")
	m.fill(3, 0, -21, 4, 2, -20, "terra")
	# 東
	m.fill(7, WALK - 1, -4, 11, WALK - 1, -3, "girder")
	m.fill(12, WALK - 1, -8, 19, WALK - 1, 1, "tile")
	m.fill(12, WALK - 2, -8, 19, WALK - 2, 1, "girder")
	m.fill(14, WALK, -3, 18, WALK, 1, "terra")
	m.fill(15, WALK + 1, -2, 17, WALK + 1, 0, "terra")
	m.fill(8, WALK - 1, -8, 8, WALK + 4, 1, "pane")
	m.fill(8, WALK, -5, 8, WALK + 4, -2, "girder")
	m.carve(8, WALK, -4, 8, WALK + 3, -3)
	m.fill(10, WALK - 1, -7, 10, WALK + 4, 0, "girder")
	m.carve(10, WALK, -4, 10, WALK + 3, -3)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.item(
		stage, RuleAction.Kind.SWIM, Vector3(-4.5, 0, 20.5), RuleVessel.Part.NONE, "足ひれ"
	)
	CampaignKit.item(
		stage, RuleAction.Kind.HEAVY, Vector3(5.5, 0, 20.5), RuleVessel.Part.NONE, "おもり"
	)
	var frost := CampaignKit.stone(stage, "frost_box", Vector3i(1, PIT, -6))
	StageParts.sign(frost.tokens, RuleAction.Kind.BACK)
	CampaignKit.stone(stage, "moon_box", Vector3i(0, PIT, -6))
	stage.nature.add_wind(
		Vector3i(VENT.x, PIT, VENT.y), Vector3i(VENT.x, RINK, VENT.y), Vector3i.UP
	)
	VariantKit.plate(stage, "pit_plate", Vector3i(-1, PIT, -3), 4)
	VariantKit.plate(stage, "rink_plate", Vector3i(0, RINK, -5))
	MazeKit.pillar(stage, "nest_gate", Vector3i(-1, 0, -14), Vector3i(2, 4, 1), ["pit_plate"])
	MazeKit.pillar(stage, "flag_gate", Vector3i(8, WALK, -4), Vector3i(1, 4, 2), ["rink_plate"])
	MazeKit.pillar(stage, "flag_gate_2", Vector3i(10, WALK, -4), Vector3i(1, 4, 2), ["pit_plate"])
	CampaignKit.wish_creature(stage, "bunny", Vector3(4.5, 0, -10.5), "critter_bunny")


# --- 見た目 -------------------------------------------------------------------


func _garden(stage: StageDef) -> void:
	Glasshouse.dome(stage, Vector3(1, -1, -3.5), 15.5, 15.0, 9.0, 20, "pane_night")
	var buds := PackedStringArray(["decor_glow_bud", "decor_mushroom", "decor_glow_bud"])
	Glasshouse.bed(m, stage, Vector3i(-9, 0, 27), Vector3i(-6, 0, 33), buds, 1.6)
	Glasshouse.bed(m, stage, Vector3i(7, 0, 27), Vector3i(10, 0, 33), buds, 1.6)
	Glasshouse.bed(m, stage, Vector3i(-7, 0, -26), Vector3i(-4, 0, -18), buds, 1.7)
	Glasshouse.bed(m, stage, Vector3i(5, 0, -26), Vector3i(8, 0, -23), buds, 1.7)
	Glasshouse.bed(m, stage, Vector3i(-18, RINK, -4), Vector3i(-16, RINK, -1), buds, 1.4)
	Glasshouse.bed(m, stage, Vector3i(16, WALK, -8), Vector3i(19, WALK, -5), buds, 1.4)
	Glasshouse.giant_plant(stage, Vector3(-6, 0, -23), 10.0)
	Glasshouse.giant_plant(stage, Vector3(18.5, WALK + 1, -6.0), 7.0, 7)
	for spot: Array in [
		[-7.5, 1, 27.6, 4.5, "glow_a"],
		[9.0, 1, 27.6, 5.0, "glow_b"],
		[8.5, 0, 6.5, 5.5, "glow_a"],
		[8.6, 0, -12.4, 5.0, "glow_b"],
		[-2.4, 0, 6.4, 3.5, "glow_c"],
		[-5.5, 1, -20, 6.0, "glow_c"],
		[6.5, 1, -24.5, 6.0, "glow_a"],
		[-17, 7, -2.0, 4.5, "glow_b"],
		[19.4, 11, 1.2, 4.5, "glow_c"],
		[17.0, 12, -6.6, 3.5, "glow_a"],
		[-17.3, 6, -9.3, 3.5, "glow_a"]
	]:
		Glasshouse.glow_plant(
			stage, Vector3(spot[0], spot[1], spot[2]), float(spot[3]), String(spot[4])
		)
	for at: Vector3 in [Vector3(-3.5, 9.6, 3.8), Vector3(6.5, 9.6, 3.8), Vector3(6.5, 9.6, -9.7)]:
		SpatialLandmarks.model(stage, "glow_c", at, Vector3.ONE * 0.7)
