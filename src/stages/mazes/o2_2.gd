extends RefCounted
## 雲の筏（O2-2）のソロ配置: 空でひっくり返った大きな船。船底が天井になり、帆柱は下へ伸びる。考え方と
## 解き方は docs/stage-redesign/o2-2-o2-2.md。
##
## 芯: 重いは 1 つしか無い。箱から抜くと、箱は風に運ばれていく。自分が持てば横風の帆桁を渡れる。
## 箱に返せば板が沈む。風船と重いは、いっしょに持つと打ち消し合う。
##
## 段: -6 = 空の足場、0 = 帆桁、12 = 船の中とボート（出発）、17 = 船の中の棚、7 = 旗の月（雲の段は 12）。

const DECK := 12
const YARD := 0
const SHELF := 17
const LOW := -6
const CLOUD := 12
const FLAG := 7
const STERN_MAST := Vector2i(3, 14)
const BOW_MAST := Vector2i(0, -8)
const BOAT := Vector2i(17, 15)
const PLATE := Vector3i(-3, DECK, 5)

const GUIDE := "帆柱は、下へ伸びている"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, [RuleAction.Kind.FORWARD, RuleAction.Kind.RIGHT, RuleAction.Kind.JUMP])
	_hull()
	_stern_hold()
	_bow_hold()
	_masts()
	_boat()
	_flag_moon()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(18.5, DECK, 6.5))
	stage.checkpoints = [Vector3(12.5, LOW, 4.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-2, FLAG - 0.1, -45), Vector3(4, 3, 4)),
		{"lamb": AABB(Vector3(4, SHELF + 0.5, 20), Vector3(4, 2, 1))}
	)
	stage.target_minutes = 26


# --- 地形 -------------------------------------------------------------------


## 船の幅の半分（舳先へ細くなる）。
static func _half(z: int) -> int:
	if z >= -8:
		return 9
	return 7 if z >= -13 else 5


## ひっくり返った船体。甲板が床、船底が天井。
func _hull() -> void:
	for part: Array in [[-8, 22, 9], [-13, -9, 7], [-18, -14, 5]]:
		var from: int = part[0]
		var to: int = part[1]
		var half: int = part[2]
		m.fill(-half - 1, DECK - 2, from, half + 1, DECK - 1, to, "plank")
		for band: Array in [[DECK, 19, 0], [20, 22, 2], [23, 24, 4]]:
			var wide: int = half - int(band[2])
			if wide > 0:
				m.fill(-wide, band[0], from, wide, band[1], to, "plank")
	for part: Array in [[-8, 21, 9], [-13, -9, 7], [-17, -14, 5]]:
		for band: Array in [[DECK, 19, 0], [20, 21, 2], [22, 23, 4]]:
			var wide: int = part[2] - int(band[2]) - 1
			if wide > 0:
				m.carve(-wide, band[0], part[0], wide, band[1], part[1])
	# 船底の背骨と舵
	m.fill(0, 25, -14, 0, 25, 22, "nightslate")
	m.fill(0, 16, 23, 0, 25, 23, "nightslate")
	m.fill(0, 26, 19, 0, 28, 23, "nightslate")
	# 肋骨
	for z: int in [20, -3, -12]:
		var wide := _half(z)
		for side: int in [-1, 1]:
			m.fill(side * wide, DECK, z, side * (wide + 1), 19, z, "nightslate")
	# 窓
	for z: int in [17, 10, -6]:
		m.carve(-9, DECK + 1, z, -9, DECK + 3, z + 2)
	for z: int in [12, 17, -6]:
		m.carve(9, DECK + 1, z, 9, DECK + 3, z + 2)


## 船尾側の船倉。風の通り道・板・棚の上の羊。
func _stern_hold() -> void:
	m.fill(-8, DECK, 1, 8, 23, 2, "moon")
	m.carve(-1, DECK, 1, 1, DECK + 4, 2)
	m.carve(9, DECK, 6, 9, DECK + 3, 8)
	# 風の通り道の突きあたり
	m.fill(-7, DECK, 4, -2, DECK, 4, "nightslate")
	m.fill(-2, DECK, 5, -2, DECK, 5, "nightslate")
	m.fill(-4, DECK, 6, -4, DECK, 17, "nightslate")
	# 箱の真上の低い屋根。ジャンプを渡しても浮けないので、ふちを越えて帆柱の穴や板の向こうへ行かない。
	# 西と南の横は開いていて、箱に手が届く
	m.fill(-6, DECK + 1, 6, -4, DECK + 1, 17, "plank")
	m.fill(-7, DECK + 1, 4, -2, DECK + 1, 5, "plank")
	# 棚とその段々
	m.fill(-8, SHELF - 1, 18, 8, SHELF - 1, 21, "moon")
	for i in 5:
		m.fill(7, DECK, 13 + i, 8, DECK + i, 13 + i, "moon")
	m.fill(-2, SHELF, 20, 8, SHELF, 21, "nightslate")
	m.fill(-8, SHELF, 19, -3, SHELF, 19, "nightslate")
	m.fill(-8, SHELF, 21, -3, SHELF, 21, "nightslate")
	m.fill(8, SHELF + 1, 20, 8, SHELF + 1, 20, "nightslate")


## 舳先側の船倉。棚の先に、屋根の低い窓。
func _bow_hold() -> void:
	for i in 5:
		m.fill(-8, DECK, -1 - i, -7, DECK + i, -1 - i, "moon")
	m.fill(-8, SHELF - 1, -8, -5, SHELF - 1, -6, "moon")
	m.fill(-6, SHELF - 1, -13, -4, SHELF - 1, -8, "moon")
	m.fill(-4, SHELF - 1, -17, 4, SHELF - 1, -13, "moon")
	m.fill(-2, SHELF - 1, -18, 2, SHELF - 1, -18, "moon")
	m.carve(-2, SHELF, -18, 2, SHELF + 2, -18)
	m.fill(-4, SHELF + 3, -18, 4, SHELF + 3, -14, "plank")


## 下へ伸びる 2 本の帆柱と、帆桁。らせんの段が巻きつく。
func _masts() -> void:
	for mast: Vector2i in [STERN_MAST, BOW_MAST]:
		m.shaft(mast.x, mast.y, 4, DECK - 2, DECK - 1)
		m.column(mast.x, mast.y, 1, YARD - 6, DECK + 1, "nightslate")
		m.column(mast.x, mast.y, 5, YARD - 2, YARD - 1, "plank")
		m.column(mast.x, mast.y, 3, YARD - 5, YARD - 5, "plank")
	m.spiral(STERN_MAST, Vector2(1.5, 4.9), 45, 45, Vector2i(YARD + 1, DECK), "plank")
	m.spiral(BOW_MAST, Vector2(1.5, 4.9), 130, 45, Vector2i(YARD + 1, DECK), "plank")
	# 帆桁（幅 1）と、左右へ張り出す横木
	m.fill(1, YARD - 1, -4, 1, YARD - 1, 10, "plank")
	for mast: Vector2i in [STERN_MAST, BOW_MAST]:
		m.fill(mast.x - 13, YARD - 2, mast.y, mast.x + 13, YARD - 2, mast.y, "plank")
		for end: int in [-13, -9, 9, 13]:
			m.fill(mast.x + end, YARD - 6, mast.y, mast.x + end, YARD - 3, mast.y, "moon")


## 船のわきのボートと、その真下の足場。らせんでつながる。
func _boat() -> void:
	var at := BOAT
	m.fill(13, DECK - 2, 3, 21, DECK - 1, 20, "plank")
	m.fill(15, DECK - 3, 5, 19, DECK - 3, 18, "plank")
	m.fill(10, DECK - 1, 6, 12, DECK - 1, 8, "plank")
	for z: int in [3, 20]:
		m.fill(13, DECK, z, 14, DECK, z, "nightslate")
		m.fill(20, DECK, z, 21, DECK, z, "nightslate")
	m.shaft(at.x, at.y, 4, DECK - 3, DECK - 1)
	m.column(at.x, at.y, 1, LOW, DECK + 6, "nightslate")
	m.spiral(at, Vector2(1.5, 4.9), 225, 45, Vector2i(LOW + 1, DECK), "plank")
	m.column(at.x, at.y, 6, LOW - 2, LOW - 1, "moon")
	m.fill(12, LOW - 2, 3, 20, LOW - 1, 10, "moon")
	m.hanging_roof(at.x, at.y, LOW - 3, 5)


## 旗の月。三日月のくぼみに旗が立つ。
func _flag_moon() -> void:
	var middle := Vector2(0, FLAG + 9)
	for x in range(-13, 14):
		for y in range(FLAG - 6, FLAG + 18):
			var at := Vector2(x, y)
			if at.distance_to(middle) > 13.2 or at.distance_to(middle + Vector2(0, 4)) < 12.0:
				continue
			m.fill(x, y, -46, x, y, -45, "moon")
	m.column(0, -41, 5, FLAG - 2, FLAG - 1, "moon")
	m.carve(-4, FLAG, -46, 4, FLAG + 5, -40)
	m.hanging_roof(0, -41, FLAG - 3, 4)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	var anchor := StageDef.BlockSpec.new("anchor", Vector3i(-6, DECK, 17))
	anchor.color = CampaignKit.LIFT_COLOR
	anchor.low_top = true
	anchor.tokens.append(StageDef.TokenSpec.new(RuleAction.Kind.HEAVY))
	stage.blocks.append(anchor)
	VariantKit.plate(stage, "keel_plate", PLATE, 4)
	var hatch := MazeKit.pillar(
		stage, "bulkhead", Vector3i(-1, DECK, 1), Vector3i(3, 5, 1), ["keel_plate"]
	)
	hatch.skin = "nightslate"
	var cloud := MazeKit.riser(
		stage, "cloud_step", Vector3i(-1, CLOUD - 16, -29), Vector3i(3, 16, 3), ["keel_plate"]
	)
	cloud.skin = "moon"
	CampaignKit.item(stage, RuleAction.Kind.FLOAT, Vector3(3.5, YARD, -9.5))
	CampaignKit.wish_creature(stage, "lamb", Vector3(-6.5, SHELF, 20.5), Creature.MODEL_WISH)
	# 風の通り道（箱を舳先のほうへ運ぶ）
	stage.nature.add_wind(Vector3i(-6, DECK, 6), Vector3i(-5, DECK + 1, 17), Vector3i(0, 0, -1))
	# 帆柱のあいだの横風
	stage.nature.add_wind(
		Vector3i(-14, YARD - 1, -2), Vector3i(16, YARD + 7, 8), Vector3i(1, 0, 0), 6.0
	)
	# 舳先の先の向かい風
	stage.nature.add_wind(Vector3i(-16, -8, -37), Vector3i(16, 34, -19), Vector3i(0, 0, 1))
