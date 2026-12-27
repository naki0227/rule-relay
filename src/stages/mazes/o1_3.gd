extends RefCounted
## 重さくらべの秤（O1-3）のソロ配置: 鉄の柱から大きな皿が 2 つぶら下がった、建物ほどもある天びん。
## 考え方と解き方は docs/stage-redesign/o1-3-o1-3.md。
##
## 芯: 西の皿に 4 人ぶんの重さが載ると、西の腕が下がって東の腕が上がる。西が重いあいだだけ東の棚へ、
## 軽いあいだだけ東の皿へ渡れる。重りは 1 つなので、何を先に取ってから傾きを戻すかを読む。
##
## 段: 4 = 受け止めの細い道、8 = 皿と下の輪、15 = 棚と上の輪、22 = 旗。腕は 8 と 15 のあいだを動く。

const NET := 4
const LOW := 8
const HIGH := 15
const FLAG := 22
const PAN := 20
const TOWER := Vector2i(0, -24)

const GUIDE := "重りをどちらの皿に置くかで、渡れる道が入れかわる"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, [RuleAction.Kind.FORWARD, RuleAction.Kind.JUMP])
	_dock()
	_mast()
	_beam()
	_west_pan()
	_east_pan()
	_net()
	_terrace()
	_chime_tower()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.0, HIGH, 24.5))
	stage.checkpoints = [
		Vector3(-6.5, HIGH, 3.5), Vector3(-22.5, LOW, 2.5), Vector3(-5.5, HIGH, -14.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-2, FLAG - 0.1, 2), Vector3(5, 3, 4)),
		{"kid": AABB(Vector3(-8, HIGH + 2.5, -19), Vector3(2, 2, 2))}
	)
	stage.target_minutes = 28


# --- 地形 -------------------------------------------------------------------


## 出発の荷さばき場。
func _dock() -> void:
	m.fill(-5, HIGH - 2, 17, 5, HIGH - 1, 28, "iron")
	m.fill(-4, HIGH - 1, 18, 4, HIGH - 1, 27, "brass")
	m.fill(-1, HIGH - 2, 9, 1, HIGH - 1, 17, "brass")
	for x: int in [-4, 4]:
		m.fill(x, -8, 27, x, HIGH - 3, 27, "iron")
		m.fill(x, 0, 18, x, HIGH - 3, 18, "iron")
		m.fill(x, 4, 18, x, 4, 27, "iron")
	m.wheel(Vector3i(0, 7, 27), 3, 8, 2, 1, false, "trim")


## 中の柱。らせんで 3 つの高さがつながり、外に 2 段の輪がある。
func _mast() -> void:
	m.column(0, 0, 9, HIGH - 2, HIGH - 1, "brass")
	m.column(0, 0, 9, LOW - 2, LOW - 1, "iron")
	m.column(0, 0, 6, -6, FLAG - 1, "iron")
	m.shaft(0, 0, 4, NET, FLAG - 3)
	m.spiral(Vector2i.ZERO, Vector2(1.6, 4.9), 192.9, 25.714, Vector2i(NET + 1, HIGH), "brass")
	m.carve(-1, NET, 3, 1, NET + 3, 6)
	m.carve(-1, LOW, -6, 1, LOW + 3, -3)
	m.carve(-1, HIGH, 3, 1, HIGH + 3, 6)
	m.gear(Vector3i(0, FLAG - 1, 0), 6, 1, 12, 1, 0.0, "trim")


## 天びんの棒と針。棒の先から皿をつるす。
func _beam() -> void:
	m.fill(-1, FLAG, -4, 1, FLAG + 9, -3, "iron")
	m.fill(-27, FLAG + 5, -4, 27, FLAG + 6, -3, "brass")
	m.fill(-10, FLAG + 7, -4, 10, FLAG + 7, -3, "brass")
	m.wheel(Vector3i(0, FLAG + 6, -2), 3, 8, 0, 1, false, "trim")
	for side: int in [-1, 1]:
		var x := side * PAN
		m.wheel(Vector3i(x, FLAG + 5, -5), 2, 6, 0, 1, false, "trim")
		for foot: Array in [[x - 5, 3], [x + 5, 3], [x - 5, -4], [x + 5, -4]]:
			m.fill(foot[0], LOW, foot[1], foot[0], FLAG + 2, foot[1], "iron")
		m.fill(x - 5, FLAG + 3, -4, x + 5, FLAG + 4, -3, "iron")
		m.fill(x - 5, FLAG + 3, -2, x - 5, FLAG + 4, 3, "iron")
		m.fill(x + 5, FLAG + 3, -2, x + 5, FLAG + 4, 3, "iron")


## 皿（浅いお椀）。
func _pan(x: int) -> void:
	m.column(x, 0, 5, LOW - 4, LOW - 3, "brass")
	m.column(x, 0, 6, LOW - 2, LOW - 1, "brass")


## 西の皿と、その上の棚。棚の西のはしから皿へ降りられる。
func _west_pan() -> void:
	_pan(-PAN)
	m.fill(-20, HIGH - 2, -3, -15, HIGH - 1, 3, "iron")
	m.fill(-19, HIGH - 1, -2, -15, HIGH - 1, 2, "brass")
	# 箱の溝。北の段で板の上に止まる
	m.fill(-16, LOW, -2, -16, LOW, -2, "iron")


## 東の皿と、その上の棚。棚の北に、発射台を送り出す高さ 1 の口。
func _east_pan() -> void:
	_pan(PAN)
	m.fill(15, HIGH - 2, -6, 21, HIGH - 1, 3, "iron")
	m.fill(15, HIGH - 1, -2, 20, HIGH - 1, 2, "brass")
	m.fill(17, HIGH, -6, 21, HIGH + 2, -3, "iron")
	m.carve(19, HIGH, -5, 19, HIGH, -3)
	m.fill(16, LOW, -2, 16, LOW, -2, "iron")


## 皿から落ちた人を受け止め、柱の足もとへ戻す細い道。
func _net() -> void:
	m.fill(-24, NET - 1, 7, 24, NET - 1, 9, "iron")
	m.fill(-1, NET - 1, 5, 1, NET - 1, 9, "brass")
	for x: int in [-23, -12, 12, 23]:
		m.fill(x, -6, 8, x, NET - 2, 8, "iron")
	m.carve(-1, NET, 3, 1, NET + 3, 9)


## 鐘の塔の前庭。輪の北から、大きな戸をくぐる。
func _terrace() -> void:
	m.fill(-2, HIGH - 2, -13, 2, HIGH - 1, -8, "brass")
	m.fill(-8, HIGH - 2, -20, 4, HIGH - 1, -13, "brass")
	m.fill(-4, HIGH - 4, -13, 4, FLAG - 1, -12, "iron")
	m.carve(-2, HIGH, -13, 2, HIGH + 4, -12)
	for x: int in [-4, 4]:
		m.wheel(Vector3i(x, FLAG, -12), 2, 7, 0, 1, false, "trim")
	m.fill(-5, -4, -18, -3, HIGH - 3, -16, "iron")
	# 巣の段々
	m.fill(-5, HIGH, -18, -5, HIGH, -18, "iron")
	m.fill(-6, HIGH, -18, -6, HIGH + 1, -18, "iron")
	m.fill(-8, HIGH, -19, -7, HIGH + 2, -18, "brass")
	# 鐘の柱と、発射台の止まり木
	m.fill(6, -2, -18, 7, HIGH - 1, -17, "iron")
	m.fill(13, 2, -17, 13, HIGH - 1, -17, "iron")


## 鐘の塔。中のらせんで旗の高さへ登り、橋で柱の上へ戻る。
func _chime_tower() -> void:
	var at := TOWER
	m.column(at.x, at.y, 5, -4, FLAG + 5, "iron")
	m.column(at.x, at.y, 6, FLAG + 6, FLAG + 7, "trim")
	m.shaft(at.x, at.y, 4, HIGH, FLAG + 4)
	m.spiral(at, Vector2(1.6, 4.9), 141.43, 51.43, Vector2i(HIGH + 1, FLAG), "brass")
	m.carve(-1, HIGH, -21, 1, HIGH + 3, -19)
	m.carve(-1, FLAG, -21, 1, FLAG + 3, -19)
	m.fill(-1, FLAG - 1, -20, 1, FLAG - 1, -5, "brass")
	m.carve(3, FLAG, -25, 5, FLAG + 3, -23)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	for box: Array in [["west_box", Vector3i(-16, LOW, 2)], ["east_box", Vector3i(16, LOW, 2)]]:
		var stone := StageDef.BlockSpec.new(box[0], box[1])
		stone.color = CampaignKit.LIFT_COLOR
		stage.blocks.append(stone)
	var launcher := StageDef.BlockSpec.new("launcher", Vector3i(19, HIGH, -3))
	launcher.launcher_direction = Vector3i(-1, 0, 0)
	launcher.low_top = true
	stage.blocks.append(launcher)
	CampaignKit.item(stage, RuleAction.Kind.LEFT, Vector3(-17.5, HIGH, 2.5))
	CampaignKit.item(stage, RuleAction.Kind.HEAVY, Vector3(-20.5, LOW, 4.5))
	CampaignKit.item(stage, RuleAction.Kind.THROW, Vector3(17.5, HIGH, 2.5))
	VariantKit.plate(stage, "west_scale", Vector3i(-16, LOW, -1), 4, Vector2i(2, 2))
	VariantKit.plate(stage, "east_scale", Vector3i(16, LOW, -1), 4, Vector2i(1, 2))
	var size := Vector3i(5, HIGH - LOW, 3)
	MazeKit.pillar(stage, "west_arm", Vector3i(-14, LOW, -1), size, ["west_scale"]).skin = "brass"
	MazeKit.riser(stage, "east_arm", Vector3i(10, LOW, -1), size, ["west_scale"]).skin = "brass"
	stage.mechanisms.warps = [
		MechanismSpecs.WarpSpec.new("send", Vector3i(19, HIGH, -4), "perch"),
		MechanismSpecs.WarpSpec.new("perch", Vector3i(13, HIGH, -17)),
	]
	stage.mechanisms.timed_bells = [
		MechanismSpecs.TimedBellSpec.new("chime", Vector3(7.0, HIGH, -16.5), 2.5)
	]
	var gate := MazeKit.pillar(
		stage, "chime_gate", Vector3i(-2, HIGH, -13), Vector3i(5, 5, 1), ["east_scale", "chime"]
	)
	gate.skin = "brass"
	gate.require_all = true
	CampaignKit.wish_creature(stage, "kid", Vector3(1.5, HIGH, -14.5), Creature.MODEL_KIT)
