extends RefCounted
## 落ちる島々（O2-3）のソロ配置: 夜空に立つ大きな砂時計。上のすり鉢から首をくぐって下の鐘へ落ち、外の段を
## 登り返す。考え方と解き方は docs/stage-redesign/o2-3-o2-3.md。
##
## 芯: 西のふちへは、重くないと強い風で歩けない。ふちの先では、軽くないと西の星まで飛べない。
## 重いは砂の底にあり、そこから出る扉は「重い箱」でしか開かない。出てから、窓ごしに取り返す。
##
## 段: -8 = 砂の底、-4 = 砂の山、8〜16 = 首、20 = 内の棚、24 = 砂時計のふち（出発）、20 = 星の島。

const FLOOR := -8
const NECK := 16
const TERRACE := 20
const RIM := 24
const STAR := 20
const LANE := 6

const GUIDE := "砂は、いちど落ちてから登り返す"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, [RuleAction.Kind.FORWARD, RuleAction.Kind.JUMP, RuleAction.Kind.FLOAT])
	_upper_bowl()
	_lower_bell()
	_outer_stairs()
	_star_isle()
	_star_trail()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(17.5, RIM, 10.5))
	# 北西を向いて始める。左に星の島と旗、右に星の並び
	stage.first_look = Vector3(-44.0, RIM, -18.0)
	stage.checkpoints = [Vector3(-17.5, RIM, 0.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-46, STAR - 0.1, -2), Vector3(4, 3, 4)),
		{"kit": AABB(Vector3(3, TERRACE + 1.5, 9), Vector3(2, 2, 1))}
	)
	stage.target_minutes = 28


# --- 地形 -------------------------------------------------------------------


## 上のすり鉢。ふち 24 → 棚 20 → 16 → 首。
func _upper_bowl() -> void:
	m.column(0, 0, 14, RIM - 2, RIM - 1, "brass")
	m.column(0, 0, 12, TERRACE - 2, RIM - 3, "moon")
	m.column(0, 0, 9, NECK - 2, TERRACE - 3, "moon")
	m.column(0, 0, 6, 8, NECK - 3, "moon")
	m.shaft(0, 0, 10, TERRACE, RIM - 1)
	m.shaft(0, 0, 6, NECK, TERRACE - 1)
	m.shaft(0, 0, 4, 8, NECK - 1)
	for i in 3:
		m.fill(i - 1, TERRACE, -10, i - 1, TERRACE + i, -8, "nightslate")
		m.fill(1 - i, NECK, 5, 1 - i, NECK + i, 6, "nightslate")
	# 子ぎつねの帰る段
	m.fill(2, TERRACE, 9, 2, TERRACE, 9, "nightslate")
	m.fill(3, TERRACE, 9, 4, TERRACE + 1, 9, "nightslate")
	m.fill(5, TERRACE, 9, 5, TERRACE + 2, 9, "nightslate")
	# 西のふちの先へ張り出した、風よけの桟橋
	m.fill(-20, RIM - 2, -2, -14, RIM - 1, 2, "moon")
	for z: int in [-3, 3]:
		m.fill(-15, RIM - 2, z, -14, RIM + 4, z, "brass")
	m.fill(-15, RIM + 5, -3, -14, RIM + 5, 3, "brass")


## 下の鐘。首から落ちた砂が山になっている。
func _lower_bell() -> void:
	m.column(0, 0, 9, 4, 7, "moon")
	m.column(0, 0, 12, 0, 3, "moon")
	m.column(0, 0, 14, FLOOR - 2, -1, "moon")
	m.shaft(0, 0, 12, FLOOR, -2)
	m.shaft(0, 0, 10, -1, 2)
	m.shaft(0, 0, 7, 3, 6)
	m.shaft(0, 0, 4, 7, 7)
	m.column(0, 0, 14, FLOOR - 1, FLOOR - 1, "nightslate")
	m.mound(0, 0, 5, 4, FLOOR, "grass")
	# 明かり窓（どれも西より）と、鐘の肩の小窓
	for z: int in [-8, -2, 4]:
		m.carve(-14, FLOOR + 2, z, -8, FLOOR + 5, z + 3)
	for side: int in [-1, 1]:
		m.carve(-1, 1, side * 12 - 1, 1, 2, side * 12 + 1)
		m.carve(side * 12 - 1, 1, -1, side * 12 + 1, 2, 1)
	# 箱の通り道のふち
	m.fill(-9, FLOOR, LANE - 1, 10, FLOOR, LANE - 1, "nightslate")
	# 東の扉と、のぞき窓
	m.carve(11, FLOOR, -1, 14, FLOOR + 4, 1)
	m.fill(11, FLOOR, LANE, 12, FLOOR + 3, LANE + 1, "moon")
	m.carve(11, FLOOR + 1, LANE, 12, FLOOR + 1, LANE)
	# 砂時計の柱
	for x: int in [-12, 12]:
		for z: int in [-12, 12]:
			m.column(x, z, 1, FLOOR - 3, RIM + 1, "brass")
	m.hanging_roof(0, 0, FLOOR - 3, 7)


## 東の外の、つづら折りの段。鐘の外（-8）からふち（24）へ。
func _outer_stairs() -> void:
	m.carve(13, FLOOR, 5, 14, FLOOR + 3, 8)
	m.fill(13, FLOOR - 2, -3, 20, FLOOR - 1, 8, "nightslate")
	for flight in 4:
		var base := FLOOR + flight * 8
		var north := flight % 2 == 0
		for i in 8:
			var z := 5 - i if north else i - 2
			var x := 16 if north else 19
			m.fill(x, base + i - 1, z, x + 1, base + i, z, "moon")
		var turn := -5 if north else 6
		m.fill(16, base + 6, turn, 20, base + 7, turn + 2, "nightslate")
	m.fill(11, RIM - 2, 6, 20, RIM - 1, 11, "nightslate")
	m.fill(18, FLOOR - 2, -5, 18, RIM - 9, -5, "brass")
	m.fill(18, FLOOR, 8, 18, RIM - 1, 8, "brass")


## 西の星の島。
func _star_isle() -> void:
	m.column(-44, 0, 5, STAR - 2, STAR - 1, "moon")
	m.hanging_roof(-44, 0, STAR - 3, 4)
	# 五芒星。とがった先 9、くびれ 4
	var fifth := PI / 5.0
	for y in range(-8, 10):
		for z in range(-9, 10):
			var spot := Vector2(z, y)
			var turn := absf(wrapf(spot.angle() - PI / 2.0, -fifth, fifth))
			if spot.length() * (4.0 * sin(fifth - turn) + 9.0 * sin(turn)) <= 36.0 * sin(fifth):
				m.fill(-48, STAR + 8 + y, z, -48, STAR + 8 + y, z, "enamel")


## 出発点の正面から星の島まで、弓なりに並んだ小さな星（目印。乗れない高さ）。
func _star_trail() -> void:
	for star: Vector3i in [
		Vector3i(13, 30, -20),
		Vector3i(3, 33, -28),
		Vector3i(-10, 34, -31),
		Vector3i(-23, 33, -28),
		Vector3i(-34, 31, -20),
	]:
		m.fill(star.x - 2, star.y, star.z, star.x + 2, star.y, star.z, "enamel")
		m.fill(star.x, star.y - 2, star.z, star.x, star.y + 2, star.z, "enamel")
		m.fill(star.x - 1, star.y - 1, star.z, star.x + 1, star.y + 1, star.z, "enamel")


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	stage.blocks.append(StageDef.BlockSpec.new("sand_box", Vector3i(-8, FLOOR, LANE)))
	VariantKit.plate(stage, "sand_plate", Vector3i(10, FLOOR, LANE), 4)
	var gate := MazeKit.pillar(
		stage, "bell_gate", Vector3i(13, FLOOR, -1), Vector3i(1, 5, 3), ["sand_plate"]
	)
	gate.skin = "nightslate"
	m.lift(stage, "calm_lift", -9, 0, TERRACE)
	CampaignKit.item(stage, RuleAction.Kind.HEAVY, Vector3(0.5, FLOOR + 4, 0.5))
	CampaignKit.item(stage, RuleAction.Kind.RIGHT, Vector3(-7.5, FLOOR, -4.5))
	CampaignKit.wish_creature(stage, "kit", Vector3(-3.5, TERRACE, 9.5), Creature.MODEL_KIT)
	# ふちの西半分は、歩く速さより強い東向きの風
	stage.nature.add_wind(
		Vector3i(-13, RIM - 2, -20), Vector3i(4, RIM + 22, 20), Vector3i(1, 0, 0), 6.0
	)
	# 桟橋の先は、星の島への追い風
	stage.nature.add_wind(
		Vector3i(-40, 0, -14), Vector3i(-21, RIM + 22, 14), Vector3i(-1, 0, 0), 6.0
	)
