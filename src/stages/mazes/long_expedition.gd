extends RefCounted
## 遠征（6-4・難・W6 の最後）のソロ配置: 巻き道のある大きな峰（docs/stage-redesign/w6-6-long-expedition.md）。
##
## まんなかの峰を 1 周する巻き道が、4 か所で切れている。ふもとの 4 つの地方で鐘を一つ鳴らすたびに、
## 切れ目が一つずつせり上がって道になる。地方は好きな順で回れる。峰の中は空洞で、四方への近道。
## 西 = 石が底を歩く氷水の池、南東 = 谷の飛び石の先の小島、南西 = うろのある大木、北東 = 札のかかった見張り台。

const PEAK := Vector2i(0, -5)
const TOP := 16
## 巻き道の外の縁の半径
const ROAD := 15.4
const CAMP := 9
const TREE := Vector2i(-19, 22)
const NOOK := 9
const TOWER := Vector2i(22, -25)
const LOOKOUT := 6
const ISLE := Vector2i(25, 16)

## 巻き道の切れ目（西の低い角と大きさ）
const GAPS := {
	"east_bell": Rect2i(12, -7, 4, 5),
	"lookout_bell": Rect2i(-2, -21, 5, 4),
	"west_bell": Rect2i(-15, -7, 4, 5),
	"forest_bell": Rect2i(-6, 6, 4, 5),
}

const GUIDE := "四つの地方はどの順でも回れる。ある地方で借りた物が、別の地方で役に立つかも"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_ground()
	_peak()
	_camp()
	_tree()
	_tower()
	_lake(stage)
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, CAMP, 31.0))
	stage.checkpoints = [
		Vector3(-1.5, CAMP, 29.0),
		Vector3(-15.5, 0, -8.5),
		Vector3(-7.5, 0, 19.5),
		Vector3(17.5, 0, -21.5),
		Vector3(16.5, 0, 0.5),
		Vector3(17.5, 0, 31.5),
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(1, TOP - 0.1, 1), Vector3(3, 3, 3)),
		{},
		["west_bell", "east_bell", "forest_bell", "lookout_bell"]
	)
	stage.target_minutes = 30


# --- 地形 -------------------------------------------------------------------


func _wave(x: int, z: int) -> float:
	return 1.7 * sin(x * 0.27 + z * 0.13) + 1.3 * sin(z * 0.37 - x * 0.19)


## ふもとの雪原。南東は谷に切れ落ちている。
func _ground() -> void:
	for x in range(-34, 33):
		for z in range(-35, 34):
			var far := Vector2(x, z + 1).length() + _wave(x & ~1, z & ~1)
			var abyss := x > 11.0 + _wave(z, x) * 0.5 and z > 3.5 + _wave(x, z) * 0.5
			if far > 34.0 or abyss:
				continue
			m.fill(x, -6, z, x, -1, z, "rock")
			# 北西と東のふちの岩場
			var crag := 0.0
			for at: Array in [[-15, -31, 9.0, 13.0], [1, -34, 6.0, 9.0], [28, -4, 6.0, 8.0]]:
				var lean := (
					1.0 - Vector2((x & ~1) - at[0], (z & ~1) - at[1]).length() / float(at[2])
				)
				crag = maxf(crag, float(at[3]) * lean)
			if crag > 0.0:
				m.fill(x, 0, z, x, ceili(crag / 3.0) * 3 - 1, z, "glacier")


## 峰のまわりの角度（南 0、東 90）とそこの巻き道の高さ。
func _turn(a: int, b: int) -> float:
	return fposmod(90.0 - rad_to_deg(atan2(b, a)), 360.0)


func _level(turn: float) -> int:
	return mini(floori(turn / 22.5 + 0.5), TOP - 1)


## グローブで外からまっすぐ登れないように、雪庇をめぐらせる。峰の壁は巻き道の頭の上 4 マスを、道といっしょに
## らせんに上がる。巻き道の高い側の外の壁は、ふもとから 5 の高さでひと続き。切れ目を掘った後に置く。
func _brims() -> void:
	for x in range(-18, 19):
		for z in range(-23, 14):
			var a := x - PEAK.x
			var b := z - PEAK.y
			var far := Vector2(a, b).length()
			if far <= 11.4:
				continue
			var turn := _turn(a, b)
			var level := _level(turn)
			if turn >= 345.0:
				# 道の終わりの切り立った面
				if far <= 12.4:
					m.fill(x, 5, z, x, 5, z, "rock")
					m.fill(x, 14, z, x, 14, z, "rock")
				elif turn < 351.0 and far <= 15.4:
					m.fill(x, 14, z, x, 14, z, "rock")
				continue
			if far <= 12.4 and level + 4 < TOP:
				m.fill(x, level + 4, z, x, level + 4, z, "rock")
			if level >= 7 and far > ROAD and far <= ROAD + 1.0:
				m.fill(x, 5, z, x, 5, z, "rock")


## まんなかの峰。22.5 度で 1 段の巻き道が、南から東・北・西とめぐる。
func _peak() -> void:
	for x in range(-17, 18):
		for z in range(-22, 13):
			var a := x - PEAK.x
			var b := z - PEAK.y
			var far := Vector2(a, b).length()
			if far <= 11.4:
				m.fill(x, 0, z, x, TOP - 1, z, "glacier")
			elif far <= ROAD:
				var turn := _turn(a, b)
				var level := _level(turn)
				if level > 0 and turn < 345.0:
					m.fill(x, 0, z, x, level - 1, z, "rock")
	for at: Array in [[-6, -11, 3, 5], [-7, -10, 2, 9], [5, -12, 2, 4]]:
		m.column(at[0], at[1], at[2], TOP, TOP + at[3] - 1)
	# 中の空洞と天窓、三方への近道
	m.shaft(PEAK.x, PEAK.y, 7, 0, 7)
	m.shaft(PEAK.x, PEAK.y, 4, 8, 9)
	m.shaft(PEAK.x, PEAK.y, 2, 10, MazeKit.SKY)
	m.carve(-1, 0, -1, 1, 3, 12)
	m.carve(-18, 0, -7, -5, 3, -4)
	for i in 14:
		m.carve(3 + i, 0, -11 - i, 5 + i, 3, -9 - i)


## 出発の岩山。裏の段で登り直せる。
func _camp() -> void:
	m.column(1, 29, 5, 0, CAMP - 1)
	m.fill(-4, 0, 28, 5, CAMP - 1, 33, "rock")
	m.fill(-16, -6, 24, -4, -1, 32, "rock")
	for i in CAMP - 1:
		m.fill(-5 - i, 0, 28, -5 - i, CAMP - 2 - i, 31, "rock")
	m.column(7, 23, 1, 0, 2, "glacier")


## 大木。うろの入口は峰から見えない西側にある。上の床には、下から見上げられる穴。
func _tree() -> void:
	m.column(TREE.x, TREE.y, 11, -6, -1)
	m.column(TREE.x, TREE.y, 6, 0, NOOK + 6, "wood")
	m.shaft(TREE.x, TREE.y, 4, 0, NOOK + 5)
	for at: Array in [[-23, 19, 6], [-15, 25, 6], [-18, 17, 5], [-20, 27, 4]]:
		m.canopy(at[0], NOOK + 8, at[1], at[2])
	m.column(TREE.x, TREE.y, 4, NOOK - 1, NOOK - 1, "wood")
	m.carve(TREE.x - 1, NOOK - 1, TREE.y, TREE.x + 1, NOOK - 1, TREE.y + 2)
	m.carve(TREE.x - 8, 0, TREE.y - 1, TREE.x - 4, 3, TREE.y + 1)
	# 東の窓（手袋があれば外から入れる）
	m.carve(TREE.x + 4, NOOK, TREE.y - 1, TREE.x + 7, NOOK + 2, TREE.y + 1)
	for root: Array in [[-13, 17, 2, 2], [-25, 27, 2, 3], [-24, 16, 1, 2]]:
		m.column(root[0], root[1], root[2], 0, root[3] - 1, "wood")


func _tower() -> void:
	m.column(TOWER.x, TOWER.y, 4, 0, LOOKOUT - 1)
	m.column(TOWER.x + 1, TOWER.y - 1, 2, LOOKOUT, LOOKOUT + 1)


## 西の池。凍える水は人には冷たすぎるが、浅いので石なら底を歩ける。
## 岩山の角を、石の上に乗って曲がって北の岸へ。岸からは戸口で外へ出られる。
func _lake(stage: StageDef) -> void:
	m.fill(-34, -6, -16, -19, -1, 9, "rock")
	m.carve(-34, 0, -16, -19, 14, 9)
	for x in range(-34, -17):
		for z in range(-17, 9):
			var inside := x > -29 and x < -19 and z > -14 and z < 8
			var middle := x > -24 and z > -8 and z < 2 and x < -19
			if (not inside and (x < -28 or z < -13 or (x > -20 and z < -7))) or middle:
				var wave := posmod(floori(x / 3.0) * 5 + floori(z / 4.0) * 3, 4)
				m.fill(x, 0, z, x, 3 + wave - 1, z, "glacier" if middle else "rock")
	m.hazard(stage, Vector3i(-28, -1, 2), Vector3i(-20, -1, 7), &"icewater")
	m.hazard(stage, Vector3i(-28, -1, -7), Vector3i(-24, -1, 1), &"icewater")
	# 鐘の岸から外へ出る戸口
	m.carve(-19, 0, -11, -18, 3, -9)


# --- 仕掛け -------------------------------------------------------------------


## 巻き道の切れ目。鐘が鳴るまでは 4 マス下に沈んでいる。
func _gap(stage: StageDef, key: String, top: int) -> void:
	var low := (GAPS[key] as Rect2i).position
	var size := (GAPS[key] as Rect2i).size
	m.carve(low.x, top - 4, low.y, low.x + size.x - 1, top + 4, low.y + size.y - 1)
	var step := MazeKit.riser(
		stage,
		key.replace("bell", "step"),
		Vector3i(low.x, top - 4, low.y),
		Vector3i(size.x, 4, size.y),
		[key]
	)
	step.mode = MechanismSpecs.DoorMode.LATCH
	m.socket(step)


func _mechanisms(stage: StageDef) -> void:
	_gap(stage, "east_bell", 4)
	_gap(stage, "lookout_bell", 8)
	_gap(stage, "west_bell", 12)
	_gap(stage, "forest_bell", 15)
	_brims()
	stage.bells = [
		StageDef.BellSpec.new("west_bell", Vector3(-23.5, 0, -11.5)),
		StageDef.BellSpec.new("east_bell", Vector3(ISLE.x + 1.5, 0, ISLE.y + 0.5)),
		StageDef.BellSpec.new("forest_bell", Vector3(TREE.x + 0.5, NOOK, TREE.y - 2.5)),
		StageDef.BellSpec.new("lookout_bell", Vector3(TOWER.x - 1.5, LOOKOUT, TOWER.y - 1.5)),
	]
	# 西: 氷水の底を歩かせる石
	CampaignKit.stone(stage, "wader", Vector3i(-18, 0, 3))
	var gate := MazeKit.pillar(
		stage, "lake_gate", Vector3i(-18, 0, -11), Vector3i(1, 4, 3), ["west_bell"]
	)
	gate.mode = MechanismSpecs.DoorMode.LATCH
	_isle(stage)
	stage.mechanisms.warps = [
		MechanismSpecs.WarpSpec.new("isle_warp", Vector3i(ISLE.x - 1, 0, ISLE.y + 1), "shore_exit"),
		MechanismSpecs.WarpSpec.new("shore_exit", Vector3i(8, 0, 17)),
	]
	# 南西: うろの上の子
	CampaignKit.wish_creature(
		stage,
		"forest_creature",
		Vector3(TREE.x + 0.5, NOOK, TREE.y - 0.5),
		Creature.MODEL_WISH,
		[],
		"木の実"
	)
	# 北東: ジャンプ禁止の札が付いた石と、ただの石
	var signed := CampaignKit.stone(stage, "lookout_lift", Vector3i(16, 0, -26))
	signed.tokens.append(StageDef.TokenSpec.new(RuleAction.Kind.JUMP, true))
	m.lift(stage, "spare_stone", 13, -30, 0)
	CampaignKit.item(
		stage,
		RuleAction.Kind.CLIMB,
		Vector3(TOWER.x - 1.5, LOOKOUT, TOWER.y + 1.5),
		RuleVessel.Part.HANDS,
		"クライミンググローブ"
	)
	VariantKit.hint(
		stage, Vector3(-17.0, 0, 5.0), "push", "移動", "氷水は石なら底を歩ける。のっている間は自分の足はいらない。二つ貸してもいい"
	)


## 南東: 谷の小島。南の岬から、低い飛び石が 3 マスおきに並ぶ。人の足だけでは、最後の 2 マスの壁を登れない。
## 石に「駆ける」を貸して一緒に渡れば、石の背の分だけ高い。帰りは片道のワープ。
func _isle(stage: StageDef) -> void:
	m.fill(8, -6, 29, 27, -1, 32, "rock")
	m.fill(14, -9, 30, 26, -7, 31, "glacier")
	m.fill(20, 0, 32, 27, 1, 32, "glacier")
	m.column(ISLE.x, ISLE.y, 3, -6, -1)
	m.column(ISLE.x, ISLE.y, 2, -9, -7, "glacier")
	m.fill(ISLE.x - 1, 0, ISLE.y - 3, ISLE.x + 1, 2, ISLE.y - 3, "glacier")
	for z: int in [20, 23, 26]:
		m.fill(ISLE.x - 1, -9, z, ISLE.x + 1, -3, z, "glacier")
	CampaignKit.stone(stage, "skimmer", Vector3i(ISLE.x - 4, 0, 30))
	CampaignKit.item(stage, RuleAction.Kind.DASH, Vector3(17.5, 0, 30.0))
	VariantKit.hint(stage, Vector3(19.0, 0, 31.5), "dash", "E", "石に貸すと、北へ 3 マス飛ぶ")
