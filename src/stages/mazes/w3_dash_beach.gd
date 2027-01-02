extends RefCounted
## ダッシュの浜（4-1）のソロ配置: 森の奥の丸い湖と、その真ん中に立つ大きな木の切り株。
## 考え方と解き方は docs/stage-redesign/w3-1-w3-dash-beach.md。
##
## 段: 0 = 浜と湖のまわり、8 = 崖の中ほどの棚、14 = 切り株の上（旗）。
## 芯はダッシュ。自分が空を渡るだけでなく、石に貸すと 3 マス北へ、溝の上を落ちずに飛ぶ。
## 棚に出ると道は 2 つ。西は石を飛ばして切り株の戸を開ける道、東は石で跳んでから空を渡る道。

const J := RuleAction.Kind.JUMP
const R := RuleAction.Kind.DASH
const SHELF := 8
const CROWN := 14
const PERCH := Vector2i(-5, 18)

const GUIDE := "ダッシュは石にも貸せる。溝の手前の石に貸すと、どうなるだろう"

var m := SkyKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.THROW]))
	m.grass_from = 1
	_bowl()
	_beach(stage)
	_stump()
	_root_cave(stage)
	_shelves(stage)
	_lake(stage)
	_forest()
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, 0, 22.5))
	stage.checkpoints = [
		Vector3(0.5, 0, 10.5), Vector3(1.5, SHELF, -12.5), Vector3(13.5, SHELF, 1.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-2, CROWN - 0.1, -2), Vector3(4, 3, 4)),
		{"bunny": CampaignKit.perch_box(PERCH, 2)}
	)
	stage.target_minutes = 12


# --- 地形 -------------------------------------------------------------------


## 湖を囲む崖。外へ行くほど高く、南だけ浜へ開いている。
func _bowl() -> void:
	for x in range(-23, 24):
		for z in range(-23, 21):
			var r := sqrt(float(x * x + z * z))
			var a := atan2(float(z), float(x))
			var wave := 0.7 * sin(a * 5.0) + 0.5 * sin(a * 9.0 + 1.0)
			if r > 22.0 + wave:
				continue
			if r < 12.0 + 0.4 * wave:
				m.fill(x, -3, z, x, -1, z, "sand")
				continue
			# 南の切れ目。浜へ下る谷
			var south := absf(float(x)) - (5.0 if z < 14 else 8.0) if z > 0 else 99.0
			if south < 0.0:
				m.fill(x, -3, z, x, -1, z, "sand")
				continue
			var top := 13 + int(3.0 * sin(a * 3.0 + 0.6)) + int(1.5 * sin(a * 7.0))
			top = mini(top, 3 + int(south) * 3)
			m.fill(x, -3, z, x, maxi(top, 1) - 1, z)


func _beach(stage: StageDef) -> void:
	m.isle(0, 20, 11, 7, 0, 4, "sand")
	m.fill(-7, 0, 16, -4, 0, 19, "sand")
	m.fill(PERCH.x, 1, PERCH.y, PERCH.x, 1, PERCH.y, "sand")
	m.crag(8, 21, 2, 2, 0, 3, 0)
	CampaignKit.wish_creature(stage, "bunny", Vector3(-1.5, 0, 18.5), Creature.MODEL_WISH, [J])
	CampaignKit.item(stage, R, Vector3(0.5, 0, 9.5))
	VariantKit.hint(stage, Vector3(-3.0, 0, 20.5), "recall", "F", "砂丘に登った子からジャンプを借りよう")


## 湖の真ん中の切り株。中は、らせんの道。根が湖の底へ張り出す。
func _stump() -> void:
	m.crag(0, 0, 6, 6, -3, CROWN, 0, "wood")
	m.isle(0, 0, 7, 7, CROWN, 2, "wood")
	for root: Array in [[0.5, 9], [1.4, 8], [2.5, 10], [3.6, 9], [4.6, 10], [5.6, 9]]:
		for i in range(5, int(root[1])):
			var x := roundi(cos(float(root[0])) * i)
			var z := roundi(sin(float(root[0])) * i)
			m.fill(x, -1, z, x + 1, maxi(0, 7 - i), z + 1, "wood")
	m.helix(0, 0, 1.3, 4.7, PI, SHELF, CROWN)
	# 西の戸口と、小さな張り出し
	m.fill(-7, SHELF - 3, -2, -6, SHELF - 1, 2, "wood")
	m.carve(-8, SHELF, -1, -4, SHELF + 3, 1)


## 湖を囲む崖の上の森と、切り株の北から伸びた若い枝。どれも道の外の飾りで、登れない。
func _forest() -> void:
	for tree: Array in [
		[-16, -13, 7, 5],
		[-19, 3, 6, 4],
		[-14, 13, 5, 4],
		[17, -12, 6, 5],
		[19, 6, 7, 4],
		[2, -20, 6, 4]
	]:
		var foot := SkyKit.SKY
		while foot > 0 and not m.solid(Vector3i(tree[0], foot - 1, tree[1])):
			foot -= 1
		m.column(tree[0], tree[1], 1, foot - 2, foot + int(tree[2]), "wood")
		m.canopy(tree[0], foot + int(tree[2]) + 1, tree[1], tree[3])
	m.fill(-2, CROWN - 1, -7, -1, CROWN + 3, -6, "wood")
	m.canopy(-2, CROWN + 5, -8, 3)


## 切り株のまわりに残った湖の水。渡る道から外れた岸ぎわだけ。
func _lake(stage: StageDef) -> void:
	for box: Array in [
		[-11, 1, -8, 6], [-7, 6, -5, 9], [-10, 7, -8, 8], [8, -5, 10, 3], [7, -8, 9, -6]
	]:
		m.pool(stage, box[0], box[1], box[2], box[3], 0)


## 東の崖の根もとの洞。溝の向こうの板に石を載せると、棚へ上がる段の戸が開く。
func _root_cave(stage: StageDef) -> void:
	m.fill(13, -3, -7, 18, 7, 11)
	m.carve(9, 0, 6, 13, 3, 8)
	m.carve(14, 0, -4, 16, 3, 8)
	m.carve(14, -1, 2, 16, -1, 2)
	CampaignKit.stone(stage, "root_a", Vector3i(14, 0, 5))
	CampaignKit.stone(stage, "root_b", Vector3i(16, 0, 6))
	VariantKit.plate(stage, "root_plate", Vector3i(15, 0, 0))
	MazeKit.pillar(stage, "root_door", Vector3i(14, 0, -4), Vector3i(3, 4, 1), ["root_plate"])
	_ring_stairs()


## 洞の奥から、崖の中を北へ回りながら棚（8）まで上がる。湖の見える細い窓が 2 つ。
func _ring_stairs() -> void:
	for x in range(-3, 21):
		for z in range(-21, -4):
			var r := sqrt(float(x * x + z * z))
			var a := atan2(float(z), float(x))
			if r < 16.6 or r > 19.6 or a > -0.28 or a < -1.62:
				continue
			var y := clampi(int((-0.28 - a) / 0.15) + 1, 1, SHELF)
			m.fill(x, -3, z, x, y - 1, z)
			m.carve(x, y, z, x, y + 3, z)
	m.carve(14, 0, -6, 17, 3, -4)
	# 段から棚への出口
	m.carve(-2, SHELF, -19, 1, SHELF + 3, -14)
	# 窓
	m.carve(11, 4, -11, 13, 4, -10)
	m.carve(7, 7, -15, 8, 7, -12)


func _shelves(stage: StageDef) -> void:
	# 北の棚（空が見える）と東の棚
	_shelf(-2.0, -1.1, false)
	_shelf(-0.66, 0.45, false)
	# 西の棚は、張り出した崖の下。上へは跳べない
	_shelf(2.55, 3.84, true)
	m.carve(-17, 0, -1, -12, SHELF + 3, 0)
	_notch(-1.1, -0.66)
	_notch(3.84, 4.29)
	var spots: Array[Vector3] = [
		Vector3(-3.5, SHELF, -12.0), Vector3(5.0, SHELF, -11.5), Vector3(-11.8, SHELF, -3.5)
	]
	for at in spots:
		stage.hint_spots.append(StageDef.HintSpot.new("dash", at, 2.2, "Space→Shift", "跳んでからダッシュ"))
	CampaignKit.stone(stage, "shelf_stone", Vector3i(-14, SHELF, 4))
	VariantKit.plate(stage, "stump_plate", Vector3i(-14, SHELF, -2))
	MazeKit.pillar(stage, "stump_door", Vector3i(-6, SHELF, -1), Vector3i(1, 4, 3), ["stump_plate"])
	CampaignKit.stone(stage, "east_stone", Vector3i(14, SHELF, 3))


## 湖に面した棚。角度 a0〜a1（ラジアン。北は -PI / 2）、半径 12〜16。
func _shelf(a0: float, a1: float, roofed: bool) -> void:
	for x in range(-17, 18):
		for z in range(-17, 18):
			var r := sqrt(float(x * x + z * z))
			var a := atan2(float(z), float(x))
			if a1 > PI and a < 0.0:
				a += TAU
			if r < 11.6 or r > 16.0 or a < a0 or a > a1:
				continue
			m.fill(x, SHELF - 3, z, x, SHELF - 1, z)
			m.carve(x, SHELF, z, x, SHELF + 3 if roofed else SkyKit.SKY, z)
			if roofed:
				m.fill(x, SHELF + 4, z, x, SHELF + 6, z)


## 棚と棚のあいだの切れこみ。湖の底まで空いていて、空中ダッシュで渡る。
func _notch(a0: float, a1: float) -> void:
	for x in range(-16, 17):
		for z in range(-16, 0):
			var r := sqrt(float(x * x + z * z))
			var a := atan2(float(z), float(x))
			if a1 > PI:
				a += TAU
			if r > 8.0 and r < 15.0 and a > a0 and a < a1:
				m.carve(x, 0, z, x, SkyKit.SKY, z)
