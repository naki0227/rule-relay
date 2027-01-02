extends RefCounted
## こだまの鐘（2-2）のソロ配置: 丸い縦穴と、真ん中の鐘つき塔（docs/stage-redesign/w2-2-w2-echo-bells.md）。
##
## 段: 0 = 穴の底、2 = 西の棚、4 = 壁の中の溝（人は入れない）、8 = 回廊と塔の部屋、10 = 東の棚、16 = ふちと旗。
## 鐘の音は 6 m。壁と床の向こうにも届くので、溝の中の石を「下の鐘」と「上の鐘」で受け渡して板まで送る。
## 初めは跳べない。西の棚へは、鐘の音で跳ねる台に乗って上がるしかない。

const J := RuleAction.Kind.JUMP
const FLOOR_R := 15
const MID := 8
const RIM := 16

const GUIDE := "鐘を鳴らしたとき、見えない所で動いた物はないか"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves())
	m.grass_from = MID
	_crater()
	_tower()
	_west()
	_east()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.5, 0, 33.5))
	stage.checkpoints = [
		Vector3(-6.5, 0, 9.5),
		Vector3(-17.5, MID, 5.5),
		Vector3(17.5, MID, 4.5),
		Vector3(5.5, RIM, 19.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-2, RIM - 0.1, -2), Vector3(5, 3, 5)), {}, ["crown_bell"]
	)
	stage.target_minutes = 10


# --- 地形 -------------------------------------------------------------------


## 丸い岩山と、その真ん中の縦穴。外側ほど低く、角度ごとにでこぼこにする。
func _crater() -> void:
	for x in range(-28, 29):
		for z in range(-28, 29):
			var r := Vector2(x, z).length()
			if r > 28.3:
				continue
			var spur := posmod(floori(atan2(z, x) * 5.1) * 37, 7)
			var top := RIM
			if r > 25.0:
				top = RIM - 3 - roundi((r - 25.0) * 2.4) - spur % 4
			elif r > 19.0 and z < -8 and spur > 2:
				top = RIM + spur - 2
			m.fill(x, -1, z, x, top - 1, z, "rock")
	m.shaft(0, 0, FLOOR_R, 0, 40)
	m.fill(-14, -2, 7, -12, -2, 9, "rock")  # 台の窪みの底
	m.fill(-7, -1, 27, 7, -1, 36, "grass")
	m.fill(-8, 0, 28, -6, 3, 31, "rock")
	m.fill(6, 0, 27, 8, 2, 30, "rock")
	m.fill(7, 0, 31, 8, 0, 34, "rock")
	# 前庭から穴の底へのトンネル
	m.carve(-2, 0, 14, 2, 4, 28)
	m.carve(-3, 0, 25, 3, 5, 28)
	# 底に落ちた岩。奥は見通せない
	m.fill(-9, 0, -11, -6, 3, -9, "rock")
	m.fill(-6, 0, -13, -4, 1, -11, "rock")
	m.fill(6, 0, -10, 10, 2, -8, "rock")
	m.fill(9, 0, -7, 11, 4, -5, "rock")
	m.fill(8, 0, 7, 10, 1, 9, "rock")
	m.fill(10, 0, 5, 12, 3, 8, "rock")


## 真ん中の塔。足もとはくぐり抜けられ、中腹に東西へ抜ける部屋、頂に旗。
func _tower() -> void:
	m.column(0, 0, 6, 0, MID - 1)
	m.column(0, 0, 5, MID, RIM - 1)
	m.carve(-1, 0, -6, 1, 3, 6)
	m.carve(-6, MID, -1, 6, MID + 3, 1)
	m.carve(-2, MID, -3, 2, MID + 4, 3)
	m.carve(-1, MID + 1, -5, 1, MID + 3, -4)
	for at: Vector2i in [Vector2i(-4, -3), Vector2i(4, -3), Vector2i(-4, 3), Vector2i(4, 3)]:
		m.fill(at.x, RIM, at.y, at.x, RIM + 2, at.y, "rock")


## 西: 棚（2）・石の溝（4）・岩の中の階段・回廊（8）。
func _west() -> void:
	m.carve(-18, 2, 6, -14, 5, 10)
	m.carve(-17, 4, -5, -17, 5, 5)  # 石の溝
	m.carve(-16, 4, -4, -15, 4, 4)  # 底から見える細い窓
	m.stairs(Vector2i(-22, 5), Vector2i(0, -1), 3, 2, MID)
	m.carve(-22, 2, 6, -19, 5, 8)
	m.carve(-19, 5, -1, -18, 6, 1)  # 階段から溝をのぞく窓
	m.carve(-22, MID, -9, -16, MID + 3, -7)  # 屋根つき。石で外の斜面へ跳び出せない
	_gallery(-1)


## 東: 回廊（8）・棚（10）・ふちへの階段。
func _east() -> void:
	m.fill(7, MID - 2, -1, 15, MID - 1, 1, "rock")
	m.fill(7, MID - 4, -1, 8, MID - 3, 1, "rock")
	m.fill(14, MID - 4, -1, 15, MID - 3, 1, "rock")
	_gallery(1)
	m.carve(18, 10, -8, 23, 40, -4)
	m.stairs(Vector2i(21, -3), Vector2i(0, 1), 3, 10, RIM)
	for i in 6:
		m.carve(21, 11 + i, i * 2 - 3, 23, 40, i * 2 - 2)


## 縦穴の壁に沿った回廊。side = -1 なら西。
func _gallery(side: int) -> void:
	for x in range(13, 20):
		for z in range(-9, 10):
			var r := Vector2(x, z).length()
			if r > FLOOR_R and r <= 18.8:
				m.carve(x * side, MID, z, x * side, 40, z)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	stage.bells = [
		StageDef.BellSpec.new("echo_bell_1", Vector3(-15.5, 2, 6.5)),
		StageDef.BellSpec.new("echo_bell_2", Vector3(-15.2, MID, -4.0)),
		StageDef.BellSpec.new("echo_bell_3", Vector3(19.5, 10, -7.5)),
		StageDef.BellSpec.new("crown_bell", Vector3(2.5, RIM, 17.5)),
	]
	_echo(m.pit_block(stage, "echo_lift_1", Vector3i(-13, -1, 8), OpenIslandsW2.ECHO_COLOR), J)
	_echo(m.pit_block(stage, "echo_lift_2", Vector3i(17, MID - 1, -6), OpenIslandsW2.ECHO_COLOR), J)
	_echo(CampaignKit.stone(stage, "echo_stone", Vector3i(-17, 4, 5)), RuleAction.Kind.FORWARD)
	MazeKit.post(stage, "echo_jump", Vector3i(-18, 2, 10), J)
	VariantKit.plate(stage, "echo_plate", Vector3i(-17, 4, -5))
	m.socket(
		MazeKit.riser(
			stage, "west_bridge", Vector3i(-15, 0, -1), Vector3i(9, MID, 3), ["echo_plate"]
		)
	)
	m.socket(
		MazeKit.riser(
			stage, "crown_bridge", Vector3i(-1, 0, 6), Vector3i(3, RIM, 10), ["crown_bell"]
		)
	)
	VariantKit.hint(stage, Vector3(-11.5, 0, 8.5), "signal", "F", "乗ったまま鐘を鳴らす")
	stage.hint_spots[0].while_holding = "echo_lift_1"


## 鐘の音が届いている間だけ動く物にする。
func _echo(block: StageDef.BlockSpec, action: RuleAction.Kind) -> void:
	block.tokens.append(StageDef.TokenSpec.new(action, false, TriggerMode.Kind.SIGNAL))
