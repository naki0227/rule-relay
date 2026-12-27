extends RefCounted
## 三つの重さの板（5-2）のソロ配置: 水路とあずまやのある段々の庭。考え方と解き方は
## docs/stage-redesign/w5-2-w5-range-signs.md。
##
## 芯: まんなかの床に立っている間、庭じゅうの三つの石がいっせいに左（西）へ 1 マスずつ進む。自分の「左」は無い。
## 板までの距離は 2・3・4 とばらばらで、行き過ぎた石は水路に落ちて元の場所へ戻る。
## 「左」の札は 1 枚。付いた石だけが合図を聞かないので、待たせたい石へ付け替えていく。
##
## 段: 0 = 前庭と下の回廊、5 = 中の庭、10 = 上の庭、18 = 見晴らしのあずまや（旗）。

const MIDDLE := 5
const UPPER := 10
const FLAG := 18
const L := RuleAction.Kind.LEFT
const HALL := Vector2i(0, -21)

const GUIDE := "三つの石は、板までの遠さがちがう。待たせる方法は？"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(
		stage,
		[
			RuleAction.Kind.FORWARD,
			RuleAction.Kind.BACK,
			RuleAction.Kind.RIGHT,
			RuleAction.Kind.JUMP,
			RuleAction.Kind.THROW
		]
	)
	_terraces()
	_arcade()
	_water(stage)
	_west_tower()
	_belvedere()
	_hedges()
	_mechanisms(stage)
	m.blossoms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, 0, 22.5))
	stage.checkpoints = [Vector3(8.5, MIDDLE, 5.5), Vector3(-10.5, UPPER, -11.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(HALL.x - 1, FLAG - 0.1, HALL.y - 1), Vector3(3, 3, 3)),
		{"stone_east": AABB(Vector3(10, UPPER, -10), Vector3.ONE)}
	)
	stage.target_minutes = 11


# --- 地形 -------------------------------------------------------------------


## 前庭と、石垣の段々。上の面は芝、まんなかの通り道は石敷き。
func _terraces() -> void:
	for z in range(8, 26):
		var half := 23 - maxi(0, z - 15)
		m.fill(-half, -3, z, half, -1, z, "grass")
	m.fill(-27, -3, -5, 27, MIDDLE - 1, 7, "brick")
	for side: int in [-1, 1]:
		m.fill(
			mini(17 * side, 26 * side), -3, 8, maxi(17 * side, 26 * side), MIDDLE - 1, 12, "brick"
		)
	for z in range(-29, -9):
		var half := 26 - maxi(0, -20 - z)
		m.fill(-half, -3, z, half, UPPER - 1, z, "brick")
	m.paint(-26, -4, 26, 6, MIDDLE - 1, "grass")
	m.paint(-24, -19, 24, -13, UPPER - 1, "grass")
	m.paint(-1, 8, 1, 25, -1, "brick")
	m.paint(-26, -3, 26, -1, MIDDLE - 1, "brick")
	m.stairs(Vector2i(10, 16), Vector2i(0, -1), 5, 0, MIDDLE, 2, 0)
	for x: int in [9, 15]:
		for i in 5:
			m.fill(x, 0, 15 - i * 2, x, i + 1, 16 - i * 2, "brick")


## 中の庭の下の回廊。西の口から入り、明かり取りの下の石の部屋を通って、東のらせん階段で上へ。
func _arcade() -> void:
	m.arch(-15, -3, -11, 7, 0, 4)
	m.arch(-15, -3, -2, 0, 0, 4, true)
	m.carve(-2, 0, -2, 12, 3, 5)
	for x: int in [0, 11]:
		for z: int in [-2, 5]:
			m.fill(x, 0, z, x, 3, z, "brick")
	m.carve(3, 4, 0, 9, 4, 3)
	m.windows(Vector3i(-7, 1, 7), Vector3i(3, 0, 0), 4, Vector3i(0, 0, -1), 8, 2)
	m.carve(13, 0, 1, 14, 3, 3)
	m.shaft(18, 2, 4, 0, MazeKit.SKY)
	m.column(18, 2, 1, 0, MIDDLE + 1, "brick")
	m.spiral(Vector2i(18, 2), Vector2(1.3, 4.6), 240, 60, Vector2i(1, MIDDLE), "brick")


## 中の庭と上の庭を分ける水路。三つの石の道の先は、どれも水に落ちる。
func _water(stage: StageDef) -> void:
	m.pool(stage, -28, -9, 28, -6, MIDDLE - 1)
	m.pool(stage, -4, -5, -1, -5, MIDDLE - 1)
	m.pool(stage, 7, -11, 9, -10, MIDDLE - 1)
	m.carve(7, 0, -11, 9, MazeKit.SKY, -10)
	m.pool(stage, 3, 1, 5, 3, 0)
	m.fill(-21, MIDDLE - 1, -9, -18, MIDDLE - 1, -6, "brick")
	for x: int in [-22, -17]:
		m.fill(x, MIDDLE - 1, -9, x, MIDDLE, -6, "brick")


## 西のらせん階段の塔（5 → 10）。
func _west_tower() -> void:
	var at := Vector2i(-20, -15)
	m.tower(at.x, at.y, 5, UPPER, UPPER + 6, 5)
	m.shaft(at.x, at.y, 4, MIDDLE, UPPER + 4)
	m.column(at.x, at.y, 1, MIDDLE, UPPER + 5, "brick")
	m.spiral(at, Vector2(1.3, 4.6), 140, 50, Vector2i(MIDDLE + 1, UPPER), "brick")
	m.carve(-21, MIDDLE, -12, -18, MIDDLE + 3, -10)
	m.carve(-17, UPPER, -17, -14, UPPER + 3, -14)
	m.windows(Vector3i(-20, UPPER + 1, -10), Vector3i(1, 0, 0), 1, Vector3i(0, 0, -1), 2, 3)


## 見晴らしのあずまや。中の階段がひと回りして、屋根の下の旗へ出る。
func _belvedere() -> void:
	m.column(HALL.x, HALL.y, 8, UPPER, FLAG - 1, "brick")
	m.arch(-1, HALL.y + 5, 1, HALL.y + 8, UPPER, 4)
	for i in 8:
		var turn := 90.0 + i * 45.0
		var steps := m.arc(HALL, Vector2(3.5, 6.3), turn - 22.5, turn + 22.5)
		var top := UPPER + i
		m.arc_carve(steps, top, MazeKit.SKY if i > 3 else top + 4)
	for angle in range(0, 360, 60):
		var spot := deg_to_rad(angle + 30.0)
		var post := HALL + Vector2i(roundi(cos(spot) * 3.0), roundi(sin(spot) * 3.0))
		m.fill(post.x, FLAG, post.y, post.x, FLAG + 3, post.y, "brick")
	for i in 5:
		m.column(HALL.x, HALL.y, 4 - i, FLAG + 4 + i, FLAG + 4 + i, "slate")
	for x: int in [-6, 6]:
		m.fill(x, UPPER + 2, HALL.y + 5, x, UPPER + 5, HALL.y + 6, "leaf")


func _hedges() -> void:
	for side: int in [-1, 1]:
		m.fill(4 * side, 0, 11, 4 * side, 1, 19, "leaf")
		m.column(9 * side - 3, 20, 2, 0, 1, "leaf")
		m.fill(
			mini(16 * side, 24 * side), MIDDLE, 12, maxi(16 * side, 24 * side), MIDDLE, 12, "leaf"
		)
	# 石垣を伝うつる
	for x: int in [-9, -6, 2, 5]:
		m.fill(x, 3, 8, x + 1, MIDDLE - 1, 8, "leaf")
	for x: int in [-13, 15, 21]:
		m.fill(x, MIDDLE + 2, -9, x + 2, UPPER - 1, -9, "leaf")
	# 中の庭の生け垣。水路ぎわと、かぎ形の仕切り
	m.fill(-16, MIDDLE, -5, -6, MIDDLE, -5, "leaf")
	m.fill(6, MIDDLE, -5, 26, MIDDLE, -5, "leaf")
	m.fill(-14, MIDDLE, 1, -5, MIDDLE + 2, 1, "leaf")
	m.fill(-5, MIDDLE, 2, -5, MIDDLE + 2, 4, "leaf")
	m.fill(-20, MIDDLE, 3, -20, MIDDLE + 2, 7, "leaf")
	# 上の庭の生け垣の小道
	m.fill(-12, UPPER, -24, -12, UPPER + 2, -15, "leaf")
	m.fill(12, UPPER, -26, 12, UPPER + 2, -15, "leaf")
	m.fill(17, UPPER, -20, 22, UPPER + 2, -20, "leaf")
	m.fill(17, UPPER, -19, 17, UPPER + 2, -13, "leaf")
	_pavilion(4, -2)


## 床の合図を鳴らす、柱 4 本のあずまや。
func _pavilion(x: int, z: int) -> void:
	for a: int in [-2, 2]:
		for b: int in [-2, 1]:
			m.fill(x + a, MIDDLE, z + b, x + a, MIDDLE + 3, z + b, "brick")
	for i in 3:
		m.fill(x - 3 + i, MIDDLE + 4 + i, z - 3 + i, x + 3 - i, MIDDLE + 4 + i, z + 2 - i, "slate")


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	var podium := VariantKit.plate(stage, "chime_floor", Vector3i(4, MIDDLE, -2))
	podium.signal_radius = 18.0
	_walker(stage, "stone_low", Vector3i(9, 0, 2), 2)
	_walker(stage, "stone_west", Vector3i(4, MIDDLE, -5), 3)
	var far := _walker(stage, "stone_east", Vector3i(14, UPPER, -10), 4)
	StageParts.sign(far.tokens, L)
	var gate := MazeKit.pillar(
		stage,
		"stair_gate",
		Vector3i(-1, UPPER, HALL.y + 8),
		Vector3i(3, 4, 1),
		["stone_low_plate", "stone_west_plate", "stone_east_plate"]
	)
	gate.skin = "brick"

	gate.require_all = true
	VariantKit.hint(stage, Vector3(4.5, MIDDLE, 1.5), "signal", "乗る", "乗っている間、合図の石が動く")


## 合図で左へ進む石と、distance マス先の板。
func _walker(stage: StageDef, key: String, cell: Vector3i, distance: int) -> StageDef.BlockSpec:
	var stone := CampaignKit.stone(stage, key, cell)
	stone.color = OpenIslandsW2.ECHO_COLOR
	stone.tokens.append(StageDef.TokenSpec.new(L, false, TriggerMode.Kind.SIGNAL))
	VariantKit.plate(stage, key + "_plate", cell + Vector3i.LEFT * distance)
	return stone
