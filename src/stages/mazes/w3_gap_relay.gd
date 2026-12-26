extends RefCounted
## 谷越えリレー（3-5）のソロ配置: 向かい合う 2 つの断崖を、高さを変えて 3 回渡る谷。
## 考え方と解き方は docs/stage-redesign/w3-5-w3-gap-relay.md。
##
## 段: -1 = 谷底、8 / 7 = 1 本目の橋、15 = 2 本目、22 = 3 本目と旗。
## 芯は発射台。橋を保つ物であり、石のかわりの重しでもある。どちらに使うかで、3 本目の橋の架け方が変わる。

const J := RuleAction.Kind.JUMP
const T := RuleAction.Kind.THROW
const VALLEY := -1
const WEST := 8
const EAST := 7
const MID := 15
const TOP := 22
const PERCH := Vector2i(-11, -11)

const GUIDE := "谷の向こうの物にも、投げれば力を渡せる。発射台は、鐘を鳴らすだけの物だろうか"

var m := SkyKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([J, T]))
	m.grass_from = 0
	_cliffs()
	_first(stage)
	_east_cave(stage)
	_second(stage)
	_third(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-7.5, WEST, 11.5))
	stage.checkpoints = [
		Vector3(7.5, EAST, -2.5), Vector3(-7.5, MID, -8.5), Vector3(-8.5, TOP, 5.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(9, TOP - 0.1, 3), Vector3(4, 3, 5)),
		{"lamb": CampaignKit.perch_box(PERCH, MID + 3)}
	)
	stage.target_minutes = 14


# --- 地形 -------------------------------------------------------------------


func _cliffs() -> void:
	m.isle(0, -1, 20, 18, VALLEY, 6)
	# 西の断崖
	m.crag(-15, -9, 10, 8, -3, MID, 0)
	m.crag(-15, 5, 10, 9, -3, TOP, 0)
	m.crag(-21, -13, 4, 5, MID, MID + 5, 1)
	# 東の断崖
	m.crag(15, -11, 10, 8, -3, MID, 0)
	m.crag(15, 4, 10, 10, -3, TOP, 0)
	m.crag(20, -14, 5, 4, MID, MID + 6, 1)
	# 谷。曲がりながら南北に抜ける
	for z in range(-22, 16):
		var bend := roundi(1.2 * sin(float(z) * 0.35))
		m.carve(-4 + mini(bend, 0), VALLEY, z, 4 + maxi(bend, 0), SkyKit.SKY, z)


## 西の棚（出発）と 1 本目の橋。橋は、谷の向こうの発射台が鐘を撃っているあいだだけ架かる。
func _first(stage: StageDef) -> void:
	m.isle(-10, 8, 8, 6, WEST, 3)
	m.fill(-14, 4, 0, -5, WEST - 1, 6)
	m.carve(-16, WEST, 1, -5, WEST + 4, 3)
	m.carve(-18, WEST, 4, -3, SkyKit.SKY, 15)
	# 谷底から西の棚へ戻る段
	m.stairs(Vector2i(-4, 13), Vector2i(0, -1), 3, VALLEY, WEST - 6, 1, -3)
	m.stairs(Vector2i(-4, 10), Vector2i(0, -1), 1, WEST - 6, WEST, 1, -3)
	# せり上がった橋は谷をふさぐので、北側に落ちた人は西の岩の根もとをくぐって戻る
	m.carve(-7, VALLEY, -2, -5, VALLEY + 3, 4)
	CampaignKit.stone(stage, "west_stone", Vector3i(-11, WEST, 3))
	MazeKit.riser(
		stage,
		"first_bridge",
		Vector3i(-4, VALLEY, 1),
		Vector3i(9, WEST - VALLEY, 3),
		["first_bell"]
	)
	VariantKit.hint(stage, Vector3(-6.5, WEST, 5.5), "throw", "C", "谷の向こうの発射台に「投げる」を投げ渡そう")


## 東の棚。天井の低い岩屋で、北は底なしの穴。穴の向こうの鐘は、いちばん縁からでないと玉が届かない。
func _east_cave(stage: StageDef) -> void:
	m.fill(5, -3, -5, 14, EAST - 1, 6)
	m.carve(5, EAST, -5, 13, EAST + 4, 5)
	m.carve(5, EAST, -4, 9, SkyKit.SKY, -1)
	# 谷側に 1 段のふち（橋と同じ高さ）。発射台が谷へ落ちて、橋を架ける物が無くなるのを防ぐ
	m.fill(5, EAST, -5, 5, EAST, 6)
	m.carve(5, -10, -14, 13, 11, -6)
	m.fill(10, 0, -16, 12, 4, -15)
	m.carve(10, 5, -16, 12, 9, -14)
	VariantKit.launcher(stage, "launcher", Vector3i(7, EAST, 0), Vector3i(0, 0, -1))
	SkyKit.timed_bell(stage, "first_bell", Vector3(7.5, EAST, -3.5), 6.0)
	stage.bells.append(StageDef.BellSpec.new("cave_bell", Vector3(11.5, 5, -14.5)))
	VariantKit.plate(stage, "east_plate", Vector3i(12, EAST, 4))
	MazeKit.pillar(stage, "stair_door", Vector3i(14, EAST, -1), Vector3i(1, 4, 3), ["east_plate"])
	# 崖の中を北へ上がる段
	m.carve(14, EAST, -1, 17, EAST + 3, 1)
	m.stairs(Vector2i(15, -2), Vector2i(0, -1), 3, EAST, MID, 1, -3)
	m.carve(12, MID, -13, 17, MID + 3, -10)


## 2 本目の橋（15）。東の棚のレバーで、架けたままにする。
func _second(stage: StageDef) -> void:
	m.fill(5, 12, -15, 14, MID - 1, -7)
	m.carve(5, MID, -15, 14, SkyKit.SKY, -7)
	stage.mechanisms.levers.append(
		MechanismSpecs.LeverSpec.new("cliff_lever", Vector3(7.5, MID, -8.5))
	)
	VariantKit.hint(stage, Vector3(8.5, MID, -9.5), "lever", "F", "レバー")
	MazeKit.riser(
		stage, "second_bridge", Vector3i(-5, MID - 6, -12), Vector3i(10, 6, 3), ["cliff_lever"]
	)
	m.carve(-14, MID, -15, -5, SkyKit.SKY, -4)
	# 子ひつじの見張り岩。乗ると北を向いて、木の実を投げられる
	m.fill(-9, MID, -11, -9, MID, -11)
	m.fill(-10, MID, -11, -10, MID + 1, -11)
	m.fill(-11, MID, -11, -11, MID + 2, -11)
	var lamb := CampaignKit.wish_creature(
		stage, "lamb", Vector3(-7.5, MID, -10.5), Creature.MODEL_WISH, [J], "木の実"
	)
	lamb.nest_throw_direction = Vector2i.UP
	lamb.wish_text = "岩に登ってから木の実で鐘を鳴らしたい"
	# 鐘は谷から立つ細い岩の上。人の手は届かない
	m.carve(-14, VALLEY, -21, -5, SkyKit.SKY, -14)
	m.crag(-11, -19, 1, 1, -4, MID + 1, 0)
	SkyKit.timed_bell(stage, "nut_bell", Vector3(-10.5, MID + 1, -18.5), 14.0)


## 3 本目の橋（22）。岩屋の鐘が鳴り続けているか、木の実の鐘が鳴っているあいだだけ架かる。
func _third(stage: StageDef) -> void:
	m.carve(-18, MID, -7, -15, MID + 3, -5)
	m.stairs(Vector2i(-18, -4), Vector2i(0, 1), 3, MID, TOP, 1, 4)
	m.carve(-18, TOP, 3, -5, SkyKit.SKY, 8)
	m.fill(-18, TOP - 4, 3, -5, TOP - 1, 8)
	m.carve(5, TOP, 2, 15, SkyKit.SKY, 8)
	m.fill(5, TOP - 5, 2, 15, TOP - 1, 8)
	MazeKit.riser(
		stage,
		"third_bridge",
		Vector3i(-5, TOP - 5, 4),
		Vector3i(10, 5, 3),
		["cave_bell", "nut_bell"]
	)
