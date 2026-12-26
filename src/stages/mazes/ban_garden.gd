extends RefCounted
## 札の庭（5-3）のソロ配置: 城の丘をひと回りして城門へ登る大庭園。考え方と解き方は
## docs/stage-redesign/w5-3-ban-garden.md。
##
## 芯: 「ジャンプ」の札を持って始まる。札は物へ投げて預けられるが、跳べるのは預けている間だけ。
## 城門の板の上では石が跳ね続けていて、止めるにはこの札が要る。だから札を、谷の向こうや段の上の物へ
## 先に投げ、自分は跳んで追いかけて、また取る。最後は下の庭から、上の跳ね石へ直接投げ上げる。
##
## 段: 0 = 前庭・西の庭・岩屋・東の回廊、5 = 北の庭と東の見晴らし廊下、10 = 城門の庭と大広間、19 = 城の屋上（旗）。

const NORTH := 5
const GATE := 10
const ROOF := 19

const GUIDE := "札は、自分より先に向こう側へ行ける"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	stage.prohibitions = [RuleAction.Kind.JUMP]
	_gardens()
	_grotto()
	_east_wing()
	_castle()
	_water(stage)
	_stairs_to_the_roof()
	_hedges()
	_mechanisms(stage)
	_banners(stage)
	m.blossoms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(4.0, 0, 27.0))
	stage.checkpoints = [
		Vector3(-19.5, 0, 12.5),
		Vector3(-13.5, NORTH, -22.5),
		Vector3(11.5, NORTH, -19.5),
		Vector3(18.5, GATE, -7.5),
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-6, ROOF - 0.1, 3), Vector3(3, 3, 3)), {}, VariantKit.all_bells(stage)
	)
	stage.target_minutes = 18


# --- 地形 -------------------------------------------------------------------


func _gardens() -> void:
	# 前庭（南）と西の庭
	for z in range(15, 31):
		var cut := maxi(0, z - 25)
		m.fill(-12 + cut / 2, -3, z, 15, -1, z, "grass")
		m.fill(-29 + cut, -3, z, -16, -1, z, "grass")
	m.fill(-29, -3, -13, -16, -1, 14, "grass")
	# 北の庭（5）
	for z in range(-30, -14):
		var cut := maxi(0, -25 - z)
		m.fill(-29 + cut, -3, z, 29 - cut, NORTH - 1, z, "brick")
	m.fill(-29, -3, -14, -16, NORTH - 1, -13, "brick")
	m.paint(-28, -27, 28, -18, NORTH - 1, "grass")
	# 城門の庭（10）
	for z in range(-14, 31):
		m.fill(16, -3, z, 29 - maxi(0, z - 25), GATE - 1, z, "brick")
	m.paint(18, -11, 28, 26, GATE - 1, "grass")
	m.paint(16, -2, 28, 2, GATE - 1, "brick")
	m.paint(0, 15, 3, 30, -1, "brick")
	m.battlement(16, 3, 16, 25, GATE)
	m.battlement(16, -14, 16, -3, GATE)


## 西の庭の奥の岩屋。天井の穴の真下に台がある。
func _grotto() -> void:
	m.arch(-25, -16, -20, -13, 0, 4)
	m.carve(-27, 0, -27, -17, 3, -17)
	m.carve(-22, 4, -22, -20, 4, -20)
	for at: Vector2i in [Vector2i(-25, -25), Vector2i(-18, -26), Vector2i(-26, -19)]:
		m.fill(at.x, 0, at.y, at.x + 1, 3, at.y + 1, "rock")
	m.carve(-17, 0, -25, -8, 3, -22)  # 北の庭の下を東へ抜ける洞
	m.carve(-9, 0, -27, -4, 3, -19)
	m.carve(-7, 4, -24, -5, 4, -22)


## 城門の庭の下。0 の回廊と、5 の見晴らし廊下。
func _east_wing() -> void:
	for i in 3:
		m.arch(15, 16 + i * 5, 17, 18 + i * 5, 0, 4, true)
	m.carve(18, 0, 2, 26, 3, 28)
	for z: int in [6, 11, 16, 21]:
		m.fill(21, 0, z, 22, 3, z, "brick")
	m.carve(18, NORTH, -8, 26, NORTH + 3, 16)
	for z: int in [-3, 4]:
		m.fill(21, NORTH, z, 22, NORTH + 3, z, "brick")
	m.windows(Vector3i(16, NORTH + 1, -6), Vector3i(0, 0, 3), 7, Vector3i(1, 0, 0), 2, 2)
	m.stairs(Vector2i(24, 12), Vector2i(0, -1), 3, 0, NORTH, 2, 0)
	for i in NORTH:
		m.carve(24, i + 1, 11 - i * 2, 26, NORTH + 3, 12 - i * 2)


func _castle() -> void:
	m.fill(-9, -3, -9, 9, ROOF - 1, 9, "brick")
	for x: int in [-9, 9]:
		for z: int in [-9, 9]:
			m.tower(x, z, 2, -3, ROOF + 3, 4)
	m.carve(-7, GATE, -7, 7, ROOF - 3, 7)
	m.fill(-9, ROOF - 3, -9, 9, ROOF - 1, 9, "brick")
	m.battlement(-7, 9, 7, 9, ROOF)
	m.battlement(-7, -9, 7, -9, ROOF)
	m.battlement(-9, -7, -9, 7, ROOF)
	m.battlement(9, -7, 9, 7, ROOF)
	# 大広間の高い窓と柱
	for z: int in [9, -8]:
		m.windows(Vector3i(-5, GATE + 1, z), Vector3i(5, 0, 0), 3, Vector3i(0, 0, -1), 2, 4)
	for x: int in [-2, 4]:
		m.column(x, 2, 0, GATE, ROOF - 4, "brick")
	# 堀に面した飾りの窓と、石垣の段
	for z: int in [9, -9]:
		m.windows(Vector3i(-6, 4, z), Vector3i(3, 0, 0), 5, Vector3i(0, 0, -signi(z)), 1, 2)


func _water(stage: StageDef) -> void:
	m.pool(stage, -15, -14, -10, 14, 0)
	m.pool(stage, 10, -14, 15, 14, 0)
	m.pool(stage, -9, 10, 9, 14, 0)
	m.pool(stage, -9, -14, 9, -10, 0)
	m.pool(stage, -15, 15, -13, 30, 0)
	m.pool(stage, 4, -30, 6, -15, 0)
	# 城門へ渡る石橋と、東の門
	m.fill(10, GATE - 2, -1, 15, GATE - 1, 1, "brick")
	for x: int in [10, 15]:
		m.fill(x, GATE - 3, -1, x, GATE - 3, 1, "brick")
	m.carve(8, GATE, -1, 9, GATE + 3, 1)


## 大広間の壁に沿って、北・西と回って屋上へ。
func _stairs_to_the_roof() -> void:
	for i in 6:
		m.step(4 - i * 2, -7, 5 - i * 2, -5, GATE + 1 + i, GATE, 0, "brick")
	m.fill(-7, GATE, -7, -7, GATE + 5, -5, "brick")
	for i in 3:
		m.step(-7, -4 + i * 2, -5, -3 + i * 2, GATE + 7 + i, GATE, 0, "brick")
	m.carve(-7, GATE + 6, -7, -2, MazeKit.SKY, -5)
	m.carve(-7, GATE + 7, -4, -5, MazeKit.SKY, -3)
	m.carve(-7, GATE + 8, -2, -5, MazeKit.SKY, -1)
	m.battlement(-1, -7, -1, -5, ROOF)
	m.battlement(-4, -7, -4, -1, ROOF)


func _hedges() -> void:
	# 前庭: 城へ向かう道と、刈り込み
	for x: int in [-4, 7]:
		m.fill(x, 0, 18, x, 1, 24, "leaf")
	m.fill(-9, 0, 18, -5, 1, 18, "leaf")
	m.column(-8, 24, 1, 0, 1, "leaf")
	# 西の庭: かぎ形に折れる生け垣の道
	m.fill(-24, 0, 8, -16, 2, 8, "leaf")
	m.fill(-29, 0, 2, -21, 2, 2, "leaf")
	m.fill(-24, 0, 16, -24, 2, 24, "leaf")
	# 北の庭: 谷の向こうは生け垣の切れ目からだけ見える
	m.fill(9, NORTH, -30, 9, NORTH + 3, -17, "leaf")
	m.fill(-6, NORTH, -18, -6, NORTH + 2, -15, "leaf")
	m.fill(-14, NORTH, -29, -14, NORTH + 2, -25, "leaf")
	# 城門の庭: 跳ね石のまわりは、北だけが開いている
	m.fill(22, GATE, -13, 22, GATE + 2, -12, "leaf")
	m.fill(26, GATE, -14, 26, GATE + 2, -12, "leaf")
	m.fill(18, GATE, 8, 24, GATE + 2, 8, "leaf")
	m.fill(20, GATE, 14, 28, GATE + 2, 14, "leaf")
	m.fill(24, GATE, 18, 27, GATE + 1, 22, "leaf")
	m.fill(27, GATE, -13, 27, GATE + 5, -13, "brick")
	m.fill(25, GATE, -9, 28, GATE + 1, -5, "leaf")
	# つる
	for z: int in [-10, 6, 20]:
		m.fill(15, GATE - 4, z, 15, GATE - 1, z + 2, "leaf")
	for x: int in [-28, -18]:
		m.fill(x, 2, -12, x + 1, NORTH - 1, -12, "leaf")


func _banners(stage: StageDef) -> void:
	for x: float in [-3.0, 4.0]:
		SpatialLandmarks.cloth(stage, Vector3(x, 17.5, 10.0), Vector3.BACK, Vector2(1.6, 5.0))
	for z: float in [-3.0, 4.0]:
		SpatialLandmarks.cloth(stage, Vector3(10.0, 17.5, z), Vector3.RIGHT, Vector2(1.6, 5.0))


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.stone(stage, "far_stone", Vector3i(-19, 0, 20))
	m.lift(stage, "garden_lift", -21, -21, 0)
	CampaignKit.stone(stage, "ledge_stone", Vector3i(-23, NORTH, -13))
	CampaignKit.stone(stage, "north_stone", Vector3i(12, NORTH, -16))
	m.lift(stage, "shrine_lift", 20, -16, NORTH)
	var hopper := CampaignKit.stone(stage, "bouncer", Vector3i(24, GATE, -14))
	hopper.color = OpenIslandsW2.ECHO_COLOR
	hopper.tokens.append(
		StageDef.TokenSpec.new(RuleAction.Kind.JUMP, false, TriggerMode.Kind.SIGNAL)
	)
	var chime := MechanismSpecs.LeverSpec.new("chime", Vector3(27.5, GATE + 6, -12.5))
	chime.start_on = true
	chime.signal_radius = 8.0
	stage.mechanisms.levers.append(chime)
	CampaignKit.stone(stage, "spare_stone", Vector3i(26, GATE + 2, -7))
	VariantKit.plate(stage, "gate_plate", Vector3i(24, GATE, -14))
	# 跳ね石が板に着くたびに少し下がる。跳び越えられない高さを、壁の中に隠しておく
	m.socket(
		MazeKit.pillar(
			stage, "castle_gate", Vector3i(8, GATE, -1), Vector3i(1, 8, 3), ["gate_plate"]
		)
	)
	stage.bells = [
		StageDef.BellSpec.new("east_bell", Vector3(25.5, NORTH, -24.5)),
		StageDef.BellSpec.new("shrine_bell", Vector3(2.5, ROOF, 3.5)),
	]
	StageParts.boots(stage, Vector3(20.5, NORTH, -6.5))
	VariantKit.hint(stage, Vector3(-9.5, 0, 21.5), "ban", "C", "札は、離れた物へ投げて預けられる")
