extends RefCounted
## 往復足場の入り江（3-2）のソロ配置: 砂浜の上を石のといが渡り、その中を往復足場（舟）が通う入り江。
## 考え方と解き方は docs/stage-redesign/w3-2-w3-shuttle-cove.md。
##
## 段: 0 = 砂浜と海の洞、6 = といと船着き場、14 = 岩山の上（旗）。跳ぶ力は持ち込まない。
## 芯は「舟」。W と S を交互にくり返すので同じ所を行き来するだけだが、片方を外すと、といの端まで進む。
## といの東の端は板。舟をそこへ置くと北の洞の戸が開くが、北へ渡るにも舟が要る。

const J := RuleAction.Kind.JUMP
const DOCK := 6
const ROOF := 14
const BOAT_Y := DOCK - 1
const PERCH := Vector2i(16, -8)
const PERCH_TOP := 9

const GUIDE := "舟が行ったり来たりするのはなぜか、付いている力を見てみよう"

var m := SkyKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.THROW]))
	m.grass_from = DOCK
	_shore()
	_north_rock()
	_east_cliff()
	_troughs()
	_docks(stage)
	_hall(stage)
	_west_ridge()
	_boats(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-7.0, 0, 10.5))
	stage.checkpoints = [
		Vector3(6.5, DOCK, 5.5), Vector3(-6.5, DOCK, -14.5), Vector3(11.5, DOCK, -4.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-7, ROOF - 0.1, -19), Vector3(4, 3, 3)),
		{"lamb": CampaignKit.perch_box(PERCH, PERCH_TOP)}
	)
	stage.target_minutes = 12


# --- 地形 -------------------------------------------------------------------


## 潮の引いた砂浜。といの下をくぐって、入り江のどこへでも歩ける。
func _shore() -> void:
	m.isle(-3, 5, 15, 9, 0, 6, "sand")
	m.isle(-1, -9, 18, 11, 0, 7, "sand")
	m.crag(-15, 9, 3, 3, 0, 3, 1)
	m.crag(11, 7, 3, 2, 0, 2, 0)


func _north_rock() -> void:
	m.crag(-2, -25, 17, 11, -1, ROOF, 1)
	m.crag(6, -31, 7, 5, ROOF, ROOF + 4, 1)
	m.crag(-11, -29, 4, 4, ROOF, ROOF + 2, 0)


func _east_cliff() -> void:
	m.crag(15, -6, 7, 9, -1, DOCK, 0)
	m.crag(19, -11, 4, 5, DOCK, 11, 1)
	# 子ひつじの岩。1 段ずつ東へ
	m.fill(14, DOCK, -9, 14, DOCK, -7, "rock")
	m.fill(15, DOCK, -9, 15, DOCK + 1, -7, "rock")
	m.fill(16, DOCK, -9, 17, DOCK + 2, -7, "rock")


## 南の枝 → 東西の幹 → 北の枝。曲がり角の先は壁なので、くり返しで進む舟はそこで止まる。
## 幹と北の枝は幅 2。舟の後ろ寄りに乗った人が、曲がった先の壁に引っかかって落ちないようにするため。
func _troughs() -> void:
	m.trough(4, -5, 4, 1, BOAT_Y)
	m.trough(-5, -7, 9, -6, BOAT_Y)
	m.trough(-5, -13, -4, -8, BOAT_Y)
	m.trough_cut(4, -5, 4, 1, BOAT_Y)
	m.trough_cut(-5, -7, 9, -6, BOAT_Y)
	m.trough_cut(-5, -13, -4, -8, BOAT_Y)
	# といを支える岩の足。あいだをくぐれる
	for at: Vector2i in [Vector2i(4, -3), Vector2i(0, -7), Vector2i(7, -7), Vector2i(-5, -11)]:
		m.leg(at.x - 1, at.y - 1, at.x + 1, at.y + 1, -1, BOAT_Y)
	# 舟の無いといに降りた人の出口。海へ抜けて、船着き場からやり直せる
	m.carve(5, -9, -2, 5, DOCK, -2)


func _docks(stage: StageDef) -> void:
	# 南: 砂浜から鐘で跳ねる段を上がる、海の柱の上
	m.crag(6, 6, 5, 4, -1, DOCK, 0)
	m.step(3, 2, 8, 7, DOCK, -1, 8)
	m.bell_steps(stage, "south_step", Vector2i(-4, 4), Vector2i(1, 0), 0, 3)
	SkyKit.timed_bell(stage, "south_bell", Vector3(-2.5, 2, 3.5), 12.0)
	# 北: 洞の口。南は空が開いている
	m.step(-8, -18, -2, -14, DOCK, 4, 4)
	m.carve(-8, DOCK, -15, -2, SkyKit.SKY, -14)
	# 東: 舟の着く所
	m.step(10, -10, 13, -4, DOCK, -1, 8)
	m.carve(10, DOCK, -8, 13, SkyKit.SKY, -6)


## 北の洞の戸の奥は、空の開いた立て穴。鐘で跳ねる段を 4 つ上がると岩山の上。
func _hall(stage: StageDef) -> void:
	m.carve(-6, DOCK, -22, -4, DOCK + 3, -19)
	m.carve(-8, DOCK, -29, 2, SkyKit.SKY, -23)
	m.bell_steps(stage, "hall_step", Vector2i(-6, -26), Vector2i(1, 0), DOCK, 4)
	SkyKit.timed_bell(stage, "hall_bell", Vector3(-3.5, DOCK + 2, -26.5), 14.0)
	MazeKit.pillar(stage, "cave_door", Vector3i(-6, DOCK, -20), Vector3i(3, 4, 1), ["east_plate"])
	# 海の洞。跳べる人だけが、奥の段から北の船着き場へ上がれる
	m.carve(3, 0, -20, 6, 3, -12)
	m.carve(-19, 0, -21, 6, 3, -19)
	m.stairs(Vector2i(2, -18), Vector2i(-1, 0), 2, 0, DOCK - 1, 1)
	m.carve(-2, DOCK, -18, -1, DOCK + 3, -17)


## 岩山から砂浜へ降りる西の尾根。降りるだけで、登れない。
func _west_ridge() -> void:
	m.crag(-15, -14, 5, 5, -1, 9, 0)
	m.crag(-16, -5, 4, 5, -1, 5, 0)


# --- 仕掛け -------------------------------------------------------------------


func _boats(stage: StageDef) -> void:
	for spec: Array in [
		["south_boat", Vector3i(4, BOAT_Y, 1)],
	]:
		var boat := StageDef.BlockSpec.new(spec[0], spec[1])
		boat.color = CampaignKit.SHUTTLE_COLOR
		for action: RuleAction.Kind in [RuleAction.Kind.FORWARD, RuleAction.Kind.BACK]:
			boat.tokens.append(StageDef.TokenSpec.new(action, false, TriggerMode.Kind.REPEAT))
		stage.blocks.append(boat)
	CampaignKit.stone(stage, "pier_rock", Vector3i(7, DOCK, 3))
	VariantKit.plate(stage, "east_plate", Vector3i(9, BOAT_Y, -7), 1, Vector2i(1, 2))
	CampaignKit.wish_creature(stage, "lamb", Vector3(12.5, DOCK, -5.5), Creature.MODEL_WISH, [J])
