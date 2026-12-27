extends RefCounted
## 採石場（1-6）の協力配置（2〜4 人）。考え方は docs/stage-redesign/w1-6-quarry.md の「協力の立体迷路」、
## ほかの面で同じように作るときの決まりは docs/stage-redesign/maze-guide.md の「協力の作り方」。
##
## 芯: 跳ぶ力は島に 1 つ。持っていない人は 1 段の縁も越えられない。上の道（9）と下の道（0）に分かれ、
## 上の人の板が下の壁をどけ、下の人の板が上の門をどける。誰がどちらへ行くかは決めない。
##
## 力を集めた人は速く・遠くまで跳べる（移動が人数分になる）ので、関所は谷の幅ではなく、
## 「板と門が離れている」「持てる跳ぶ力が 1 つ」で作る。
##
## 段: 0 = 掘り場と北の切り場、4 = 中段（橋・旗）、9 = 前庭と上の道、14 = 山の上。

const J := RuleAction.Kind.JUMP
const MIDDLE := 4
const HIGH := 9
const RIM := 14

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves())
	m.grass_from = HIGH
	_mountain()
	_forecourt()
	_pit()
	_high_road()
	_north_yard()
	_way_back_up()
	_lift_room()
	_middle_road()
	_gates(stage)
	_stones(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.5, HIGH, 12.5))
	# みんながそろう所にだけ置く（やり直すと全員がここに集まるので、手分けの途中に置くと飛ばせてしまう）
	stage.checkpoints = [Vector3(5.5, 0, -41.5)]
	stage.clear_condition = ClearCondition.all_at_goal(
		AABB(Vector3(-2, MIDDLE - 0.1, -7), Vector3(5, 3, 5))
	)
	stage.target_minutes = 18


# --- 地形 -------------------------------------------------------------------


func _mountain() -> void:
	# 外まわりは崩して、四角い箱に見せない（南は前庭から飛び移れる段を作らないよう、細いまま）
	m.fill(-29, -1, -52, 25, RIM - 1, -4, "rock")
	m.crumble(-29, -52, 25, 60, 5, 2, 3)
	m.fill(-22, -1, -49, 18, RIM - 1, 5, "rock")
	m.fill(-14, -1, 6, 16, HIGH - 1, 17, "rock")
	m.mound(-18, -42, 4, 4, RIM)
	m.mound(14, -44, 3, 3, RIM)
	m.mound(-19, 0, 2, 3, RIM)
	m.mound(16, -24, 1, 2, RIM)
	# 南の両すみを斜めに欠く。輪かくを四角い箱に見せない
	for i in 6:
		m.carve(-22, -1, i, -17 - (5 - i), RIM, i)
		m.carve(-14, -1, 12 + i, -14 + i, RIM, 12 + i)
		m.carve(16 - i, -1, 12 + i, 16, RIM, 12 + i)


## 出発の前庭。掘り場を見おろす低い縁の両わきに、東西の門。
func _forecourt() -> void:
	m.carve(-5, HIGH + 1, 3, 9, RIM + 8, 5)
	m.carve(-5, HIGH, 4, 9, HIGH, 5)
	m.carve(-9, HIGH, 3, -7, HIGH + 3, 5)
	m.carve(11, HIGH, 3, 13, HIGH + 3, 5)
	m.curb(Rect2i(-14, 6, 31, 12), HIGH)


## 掘り場。前庭の西の門からは飛び降りるだけ。まんなかの岩の台に旗。
func _pit() -> void:
	m.carve(-10, 0, -14, 9, RIM + 8, 2)
	m.fill(-3, 0, -8, 3, MIDDLE - 1, -1, "rock")
	m.fill(-3, MIDDLE, -8, 3, MIDDLE, -1, "rock")
	m.carve(-2, MIDDLE, -7, 2, MIDDLE, -2)
	m.carve(-1, MIDDLE, -8, 1, MIDDLE, -8)
	m.carve(10, 0, -9, 14, 3, -1)  # 東の横穴
	m.carve(-8, 0, -20, -6, 2, -15)  # 北西の横穴
	m.carve(4, 0, -20, 8, 3, -15)  # 北東の切り通し
	m.carve(4, 0, -19, 8, RIM + 8, -16)


## 東の回廊から、掘り場と切り場のあいだの岩の壁の上を西へ。
func _high_road() -> void:
	m.carve(10, HIGH, -19, 14, RIM + 8, 2)
	m.fill(10, HIGH, -15, 10, HIGH, 2, "rock")
	m.carve(10, HIGH, -6, 10, HIGH, -6)
	m.carve(-15, HIGH, -20, 14, RIM + 8, -15)
	m.fill(-12, HIGH, -20, 14, HIGH, -20, "rock")
	m.fill(-8, HIGH, -15, 10, HIGH, -15, "rock")
	# 掘り場へ張り出した見張り台
	m.fill(-10, HIGH - 2, -15, -8, HIGH - 1, -11, "rock")
	m.carve(-15, HIGH, -15, -8, RIM + 8, -11)
	m.fill(-8, HIGH, -15, -8, HIGH, -11, "rock")
	m.fill(-10, HIGH, -11, -9, HIGH, -11, "rock")
	m.carve(-9, HIGH, -11, -9, HIGH, -11)
	# 門をくぐって、北の切り場を見おろす石置き場へ
	m.carve(-14, HIGH, -38, -10, RIM + 8, -21)
	m.fill(-10, HIGH, -38, -10, HIGH, -21, "rock")
	m.fill(-14, HIGH, -27, -10, HIGH + 5, -24, "rock")
	m.carve(-14, HIGH, -27, -11, HIGH + 3, -24)
	for z: int in [-36, -33, -30]:
		m.carve(-10, HIGH, z, -10, HIGH, z)


## 北の切り場。西に、岩の仕切りで分けた 3 本の溝。板のある溝だけ、奥が閉じている。
func _north_yard() -> void:
	m.carve(-9, 0, -37, 9, RIM + 8, -21)
	m.fill(-9, 0, -35, -4, 1, -35, "rock")
	m.fill(-9, 0, -32, -4, 1, -32, "rock")
	m.fill(-4, 0, -34, -4, 1, -33, "rock")
	m.carve(-7, 0, -32, -7, 1, -32)
	m.carve(10, 0, -36, 14, 3, -25)  # 東の横穴。跳ぶ力の台


## 切り場から上の道へ戻る階段。下りるのは誰でも、上がれるのは跳ぶ力を持つ人だけ。
func _way_back_up() -> void:
	m.carve(-19, 0, -28, -10, 3, -26)
	m.stairs(Vector2i(-19, -25), Vector2i(0, 1), 3, 0, HIGH - 1)
	m.carve(-19, HIGH, -9, -13, HIGH + 3, -6)
	m.carve(-15, HIGH, -10, -13, HIGH + 3, -9)


## 持ち上げ台の部屋。中の棚（2）と上の棚（4）。
func _lift_room() -> void:
	m.carve(-6, 0, -46, 8, RIM + 8, -40)
	m.carve(4, 0, -39, 6, 3, -38)
	m.fill(-6, 0, -45, -3, 1, -40, "rock")
	m.fill(-2, 0, -42, 2, MIDDLE - 1, -40, "rock")
	m.carve(-2, MIDDLE, -39, 2, MIDDLE + 3, -38)


## 中段: 切り場をまたぐ石の橋から、上の道の真下をくぐって掘り場の縁へ。
func _middle_road() -> void:
	m.fill(-2, MIDDLE - 1, -37, 2, MIDDLE - 1, -21, "rock")
	m.fill(-2, MIDDLE, -37, -2, MIDDLE, -21, "rock")
	m.fill(2, MIDDLE, -37, 2, MIDDLE, -21, "rock")
	for z: int in [-34, -25]:
		m.fill(-2, 0, z, -2, MIDDLE - 1, z, "rock")
		m.fill(2, 0, z, 2, MIDDLE - 1, z, "rock")
	m.carve(-2, MIDDLE, -20, 2, MIDDLE + 3, -15)
	m.fill(-2, MIDDLE, -15, -2, MIDDLE, -15, "rock")
	m.fill(2, MIDDLE, -15, 2, MIDDLE, -15, "rock")
	# 西の窓の部屋。外は掘り場で、1 か所だけ縁が欠けている
	m.carve(-4, MIDDLE, -18, -3, MIDDLE + 3, -16)
	m.carve(-10, MIDDLE, -19, -5, MIDDLE + 3, -16)
	m.carve(-10, MIDDLE + 1, -15, -5, MIDDLE + 3, -15)
	m.carve(-10, MIDDLE, -15, -10, MIDDLE, -15)


# --- 仕掛け -------------------------------------------------------------------


## 門は板からひと息では着けない所に置く（板を離れて 0.6 秒で閉まる）。
func _gates(stage: StageDef) -> void:
	# 前庭の 2 つの門。相手の側の板が開ける。入った先の板は、残った人の門を開ける
	_plate(stage, "west_step", Vector3i(-8, HIGH, 8))
	_plate(stage, "east_step", Vector3i(12, HIGH, 8))
	_plate(stage, "pit_step", Vector3i(-5, 0, 0))
	_plate(stage, "gallery_step", Vector3i(12, HIGH, -1))
	_gate(stage, "east_gate", Vector3i(11, HIGH, 3), Vector3i(3, 4, 2), ["west_step", "pit_step"])
	_gate(
		stage, "west_gate", Vector3i(-9, HIGH, 3), Vector3i(3, 4, 2), ["east_step", "gallery_step"]
	)
	# 上の道の橋で、下の切り通しの壁。沈めるのは、渡り終えた先の見張り台
	_plate(stage, "lookout_step", Vector3i(-12, HIGH, -13))
	_gate(stage, "cutting_pillar", Vector3i(4, 0, -19), Vector3i(5, HIGH, 4), ["lookout_step"])
	# 上の道の門は、下の切り場の板が開ける
	_plate(stage, "yard_step", Vector3i(-5, 0, -23))
	_gate(stage, "road_gate", Vector3i(-14, HIGH, -26), Vector3i(4, 4, 2), ["yard_step"])
	# 2 人とも下にいるときの横穴
	_plate(stage, "cave_step", Vector3i(13, 0, -4))
	_plate(stage, "nook_step", Vector3i(13, 0, -27))
	_gate(stage, "low_gate", Vector3i(-8, 0, -18), Vector3i(3, 3, 2), ["cave_step", "nook_step"])
	# 石を残さないと、板を踏んだ人が置いていかれる
	_plate(stage, "trench_step", Vector3i(-5, 0, -33))
	_gate(stage, "lift_door", Vector3i(4, 0, -39), Vector3i(3, 4, 2), ["trench_step"])
	# 旗への橋。支える人は窓の部屋に閉じこめられ、先に着いた人が迎える
	_plate(stage, "mouth_step", Vector3i(1, MIDDLE, -18))
	_plate(stage, "window_step", Vector3i(-8, MIDDLE, -17))
	_plate(stage, "flag_step", Vector3i(0, MIDDLE, -4))
	_gate(
		stage,
		"window_gate",
		Vector3i(-4, MIDDLE, -18),
		Vector3i(2, 4, 3),
		["mouth_step", "flag_step"]
	)
	m.socket(
		MazeKit.riser(
			stage,
			"flag_bridge",
			Vector3i(-1, 0, -14),
			Vector3i(3, MIDDLE, 6),
			["window_step", "flag_step"]
		)
	)


func _stones(stage: StageDef) -> void:
	CampaignKit.stone(stage, "yard_stone", Vector3i(-12, HIGH, -35))
	MazeKit.post(stage, "quarry_jump", Vector3i(13, 0, -34), J)
	m.lift(stage, "room_lift", -2, -43, 0)


func _plate(stage: StageDef, key: String, cell: Vector3i) -> void:
	VariantKit.plate(stage, key, cell)


func _gate(
	stage: StageDef, key: String, cell: Vector3i, size: Vector3i, sources: PackedStringArray
) -> void:
	MazeKit.pillar(stage, key, cell, size, sources)
