extends RefCounted
## さかさまの塔（O2-4）のソロ配置: 空の地面の裏側に、逆さに生えた 2 棟の城。あいだは風の幕が 2 枚。考え方と
## 解き方は docs/stage-redesign/o2-4-o2-4.md。
##
## 芯: 旗は出発点のすぐ向かい。だが風の幕は 2 枚あり、ダッシュは床に着くまで 1 回しか使えない。
## 幕のあいだに浮かぶ灯ろうに降りて、ダッシュを取り戻す。幕は南へ押すので、帰りはただで通れる。
##
## 段: 24 = 地面の上（出発・旗）、8 = 南の城の広間、0 = 地下、0 と -3 = 灯ろう、-6 = 北の城の広間。

const TOP := 24
const HALL := 8
const CRYPT := 0
const NORTH := -6
const LAMP_A := Vector3i(-13, 0, -1)
const LAMP_B := Vector3i(13, -3, -1)

const GUIDE := "旗は向かいの地面の上"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, [RuleAction.Kind.FORWARD, RuleAction.Kind.JUMP, RuleAction.Kind.FLOAT])
	_grounds()
	_walls()
	_turrets()
	_south_castle()
	_north_castle()
	_north_stairs()
	_lamps()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-6.0, TOP, 11.5))
	stage.checkpoints = [
		Vector3(LAMP_A.x - 1.5, LAMP_A.y, 0.5), Vector3(LAMP_B.x + 1.5, LAMP_B.y, 0.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-10, TOP - 0.1, -16), Vector3(4, 3, 4)),
		{"wish": AABB(Vector3(5, NORTH + 1.5, -13), Vector3(2, 2, 1))}
	)
	stage.target_minutes = 28


# --- 地形 -------------------------------------------------------------------


## 南北 2 枚の空の地面。上は草、裏から城が生える。
func _grounds() -> void:
	for side: Array in [[7, 21], [-22, -8]]:
		m.fill(-22, TOP - 3, side[0], 22, TOP - 1, side[1])
		m.fill(-24, TOP - 2, side[0] + 2, 24, TOP - 1, side[1] - 2)
		m.fill(-20, TOP - 4, side[0] + 1, 20, TOP - 4, side[1] - 1)
	m.fill(-24, TOP, 19, -19, TOP + 1, 21)
	m.fill(-22, TOP + 2, 20, -20, TOP + 2, 21)
	m.fill(18, TOP, -22, 24, TOP + 1, -20)
	m.mound(-16, 10, 3, 2, TOP)
	m.mound(9, 12, 4, 3, TOP)
	m.mound(-17, -18, 4, 3, TOP)
	# 旗をかこむ、くずれた門
	for x: int in [-12, -5]:
		m.fill(x, TOP, -18, x, TOP + 5, -18, "moon")
	m.fill(-13, TOP + 6, -18, -8, TOP + 6, -18, "nightslate")
	m.fill(2, TOP, -20, 2, TOP + 3, -20, "moon")
	m.fill(-9, TOP, 19, -9, TOP + 2, 19, "moon")
	m.canopy(-19, TOP + 6, 17, 3)
	m.fill(-19, TOP, 17, -19, TOP + 4, 17, "wood")


## 逆さの尖塔: 四角い胴から、屋根が下へとがる。
func _spire(x: int, z: int, half: int, top: int, long: int, roof: int) -> void:
	m.fill(x - half, top - long, z - half, x + half, top, z + half, "moon")
	m.fill(
		x - half - 1, top - long, z - half - 1, x + half + 1, top - long, z + half + 1, "nightslate"
	)
	var y := top - long - 1
	for r in range(half, -1, -2):
		m.fill(x - r, y - roof, z - r, x + r, y, z + r, "nightslate")
		y -= roof + 1


## 2 棟の胴。南は 2 段に細くなり、北は東西で深さが違う。
func _walls() -> void:
	m.fill(-20, 6, 8, 20, TOP - 5, 19, "moon")
	m.fill(-19, -2, 8, 11, 5, 17, "moon")
	m.fill(-21, 6, 8, 21, 6, 20, "nightslate")
	m.fill(-20, NORTH - 2, -20, 20, TOP - 5, -9, "moon")
	m.fill(-21, 9, -21, 21, 9, -9, "nightslate")


## 南の城。地面の穴 → 長い段 → 広間（8）→ 地下（0、ダッシュ）。
func _south_castle() -> void:
	m.carve(-18, HALL, 9, 18, HALL + 5, 14)
	m.carve(-18, CRYPT, 9, 1, CRYPT + 4, 14)
	# 地面から広間へ、東の壁ぎわの長い段（西へ降りる）
	for i in 16:
		m.carve(15 - i, TOP - 1 - i, 16, 15 - i, TOP + 3 - i, 18)
	m.carve(16, TOP - 1, 16, 18, TOP, 18)
	m.fill(16, TOP - 4, 16, 18, TOP - 1, 18, "nightslate")
	m.carve(-3, HALL, 15, -1, HALL + 4, 18)
	# 広間から地下へ
	for i in 8:
		m.carve(9 - i, HALL - 1 - i, 9, 9 - i, HALL + 3, 10)
	m.carve(0, CRYPT, 9, 2, CRYPT + 6, 10)
	# 窓: 灯ろうの真向かいだけが、くぐれる大きさ
	m.carve(LAMP_A.x - 2, HALL, 8, LAMP_A.x + 2, HALL + 3, 8)
	for x: int in [-6, 1, 8, 15]:
		m.carve(x, HALL + 2, 8, x + 1, HALL + 4, 8)
	for x: int in [-16, -9, -2]:
		m.carve(x, CRYPT + 2, 8, x, CRYPT + 3, 8)
	for x: int in [-12, 0, 12]:
		m.carve(x - 1, HALL + 2, 19, x + 1, HALL + 8, 19)
	_spire(-14, 14, 4, -3, 4, 2)
	_spire(14, 14, 4, -3, 2, 2)


## 北の城の広間。まんなかの床が 8 マスぬけ落ちている。
func _north_castle() -> void:
	m.carve(-18, NORTH, -13, 18, NORTH + 5, -10)
	m.carve(-8, NORTH - 2, -13, -1, NORTH - 1, -10)
	for lamp: Vector3i in [LAMP_A, LAMP_B]:
		m.carve(lamp.x - 2, NORTH, -9, lamp.x + 2, NORTH + 3, -9)
	m.carve(-6, NORTH + 2, -9, -3, NORTH + 4, -9)
	# 西の間の奥の段。上の窓からは、灯ろうへ戻れる
	m.carve(-18, NORTH + 6, -13, -10, NORTH + 11, -10)
	for i in 8:
		m.fill(-10 - i, NORTH + i - 1, -13, -10 - i, NORTH + i, -12, "nightslate")
	m.fill(-18, NORTH + 6, -13, -17, NORTH + 7, -10, "nightslate")
	m.carve(-18, NORTH + 8, -9, -16, NORTH + 11, -9)
	m.fill(-16, NORTH + 6, -10, -16, NORTH + 7, -10, "nightslate")
	# 箱の通り道のふちと、つきあたり
	m.fill(1, NORTH, -11, 10, NORTH, -11, "nightslate")
	m.fill(11, NORTH, -10, 11, NORTH, -10, "nightslate")
	# 願いの段
	m.fill(4, NORTH, -13, 4, NORTH, -13, "nightslate")
	m.fill(5, NORTH, -13, 6, NORTH + 1, -13, "nightslate")
	m.fill(7, NORTH, -13, 7, NORTH + 3, -13, "nightslate")
	_spire(-14, -14, 4, NORTH - 3, 7, 2)
	_spire(15, -14, 4, NORTH - 3, 5, 3)


## 北の城の裏の大階段。東の扉 → 西へ 14 段 → 踊り場 → 東へ 16 段 → 地面の上。
func _north_stairs() -> void:
	m.carve(16, NORTH, -14, 18, NORTH + 4, -14)
	m.carve(16, NORTH, -19, 18, NORTH + 5, -15)
	for i in 14:
		m.carve(15 - i, NORTH + 1 + i, -19, 15 - i, NORTH + 6 + i, -18)
	m.carve(-2, NORTH + 14, -19, 1, NORTH + 19, -15)
	for i in 16:
		m.carve(2 + i, NORTH + 15 + i, -16, 2 + i, TOP + 3, -15)
	for x: int in [-1, 5, 11]:
		m.carve(x, NORTH + 15, -20, x + 1, NORTH + 18, -20)


## 角を落とした四角い塔（丸い塔より、当たり判定の箱がずっと少ない）。
func _octagon(x: int, z: int, wide: int, low: int, high: int, kind: String) -> void:
	m.fill(x - wide, low, z - wide + 1, x + wide, high, z + wide - 1, kind)
	m.fill(x - wide + 1, low, z - wide, x + wide - 1, high, z + wide, kind)


## 角と背中に張り出した逆さの小塔（長さはまちまち）と、灯のともった窓。
func _turrets() -> void:
	for turret: Array in [
		[-21, 11, 3, -7],
		[21, 11, 3, 1],
		[-20, 19, 4, 3],
		[20, 19, 4, -10],
		[-21, -12, 3, 3],
		[21, -12, 3, -13],
		[-19, -20, 4, -14],
	]:
		var x: int = turret[0]
		var z: int = turret[1]
		var wide: int = turret[2]
		var low: int = turret[3]
		_octagon(x, z, wide, low, TOP - 4, "moon")
		_octagon(x, z, wide - 1, low - 3, low - 1, "nightslate")
		m.fill(x, low - 7, z, x, low - 4, z, "nightslate")
	for x: int in [-15, -8, 0, 7, 14]:
		m.fill(x, 14, -9, x + 1, 16, -9, "enamel")
		m.fill(x, 14, 8, x + 1, 16, 8, "enamel")
	# 正面の張り出した柱
	for x: int in [-10, 5, 12]:
		m.fill(x, -2, 7, x, TOP - 5, 7, "nightslate")
	for x: int in [-17, 2, 5]:
		m.fill(x, NORTH - 2, -8, x, TOP - 5, -8, "nightslate")


## 幕のあいだに浮かぶ 2 つの灯ろう。西には風よけの壁、東には D。
func _lamps() -> void:
	for lamp: Vector3i in [LAMP_A, LAMP_B]:
		m.fill(lamp.x - 3, lamp.y - 1, lamp.z - 2, lamp.x + 3, lamp.y - 1, lamp.z + 3, "moon")
		m.fill(lamp.x - 2, lamp.y - 5, lamp.z - 1, lamp.x + 2, lamp.y - 2, lamp.z + 2, "enamel")
		m.fill(lamp.x - 3, lamp.y - 6, lamp.z - 2, lamp.x + 3, lamp.y - 6, lamp.z + 3, "nightslate")
		m.hanging_roof(lamp.x, lamp.z, lamp.y - 7, 2)
	m.fill(LAMP_A.x + 3, 0, -3, LAMP_A.x + 3, 1, -2, "nightslate")
	m.fill(LAMP_B.x + 3, LAMP_B.y, -3, LAMP_B.x + 3, LAMP_B.y + 1, 2, "nightslate")


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	stage.blocks.append(StageDef.BlockSpec.new("weight", Vector3i(1, NORTH, -10)))
	VariantKit.plate(stage, "stair_plate", Vector3i(10, NORTH, -10), 1)
	var gate := MazeKit.pillar(
		stage, "stair_gate", Vector3i(16, NORTH, -14), Vector3i(3, 5, 1), ["stair_plate"]
	)
	gate.skin = "nightslate"
	CampaignKit.item(stage, RuleAction.Kind.DASH, Vector3(-15.5, CRYPT, 12.5))
	CampaignKit.item(stage, RuleAction.Kind.RIGHT, Vector3(-16.5, NORTH, -10.5))
	CampaignKit.wish_creature(stage, "wish", Vector3(1.5, NORTH, -12.5), Creature.MODEL_WISH)
	# 風の幕（2 枚とも南へ押す）と、あいだを東へ吹く風
	for z: int in [4, -6]:
		stage.nature.add_wind(
			Vector3i(-26, -24, z), Vector3i(26, TOP + 20, z + 1), Vector3i(0, 0, 1), 6.0
		)
	stage.nature.add_wind(Vector3i(-26, -12, -3), Vector3i(20, 18, 2), Vector3i(1, 0, 0))
