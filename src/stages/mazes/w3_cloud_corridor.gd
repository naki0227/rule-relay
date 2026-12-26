extends RefCounted
## 雲の回廊（3-6）のソロ配置: 海に立つ、二階建ての白い石の回廊の遺跡。下の階を水路の舟で北へ、上の階を歩いて南へ戻る。
## 考え方と解き方は docs/stage-redesign/w3-6-w3-cloud-corridor.md。
##
## 段: 0 = 下の雲、4 = 下の階（舟と船着き場。水路のわきは 5）、12 = 上の階と旗。旗は出発点の真上に見える。
## 芯は水路の鐘。舟を進める鐘が、上の階の橋も架ける。上の階へ出ると、その鐘は足もとの穴の下にある。
## 発射台は 1 台、穴は 2 つ。14 m 手前から撃つと、玉は鐘へ落ちる。

const J := RuleAction.Kind.JUMP
const S := TriggerMode.Kind.SIGNAL
const DOCK := 4
const BOAT_Y := DOCK - 1
const UPPER := 12
const PERCH := Vector2i(2, -25)

const GUIDE := "水路の鐘を鳴らすと、岸で何かがせり上がる。その鐘は、上の階からも鳴らせるだろうか"

var m := SkyKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.THROW]))
	m.grass_from = 0
	_shell()
	_canal(stage)
	_alcove(stage)
	_north_hall(stage)
	_upper(stage)
	_creature(stage)
	_ruin()
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-2.0, DOCK, 16.5))
	stage.checkpoints = [
		Vector3(9.5, DOCK, -3.5), Vector3(-3.5, UPPER, -21.5), Vector3(-3.5, UPPER, -4.5)
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-2, UPPER + 0.9, 7), Vector3(4, 3, 3)),
		{"cloud_wish": CampaignKit.perch_box(PERCH, UPPER + 3)}
	)
	stage.target_minutes = 15


# --- 地形 -------------------------------------------------------------------


## 下の雲の上に、南の円い広場・長い回廊・北の円い広間。
func _shell() -> void:
	m.isle(0, -6, 16, 27, 0, 6)
	m.crag(0, 14, 7, 6, -1, DOCK, 0)
	m.crag(0, -21, 9, 9, -1, UPPER, 0)
	m.fill(-7, -1, -14, 8, UPPER - 1, 9)
	# 下の階。水路のわきは船着き場より 1 段高い
	m.carve(-5, DOCK + 1, -13, 6, UPPER - 3, 9)
	# 海の見える丸いアーチの列
	for z in range(-12, 7, 6):
		for i in 3:
			m.carve(-9, DOCK + 1, z + i, -6, DOCK + 4 - i, z + 4 - i)
			m.carve(7, DOCK + 1, z + i, 10, DOCK + 4 - i, z + 4 - i)


## 幅 2 の水路と舟 2 そう。舟は鐘の音が聞こえるあいだだけ北へ進み、北の端まで行くと落ちて元へ戻る。
func _canal(stage: StageDef) -> void:
	m.carve(0, BOAT_Y, -17, 1, UPPER - 3, 11)
	m.carve(0, -10, -19, 1, UPPER - 3, -18)
	for i in 2:
		var boat := StageDef.BlockSpec.new("boat_%s" % ["a", "b"][i], Vector3i(i, BOAT_Y, 11))
		boat.color = CampaignKit.SHUTTLE_COLOR
		boat.tokens.append(StageDef.TokenSpec.new(RuleAction.Kind.FORWARD, false, S))
		stage.blocks.append(boat)
	SkyKit.timed_bell(stage, "south_bell", Vector3(2.5, DOCK + 1, 5.5), 16.0)
	SkyKit.timed_bell(stage, "middle_bell", Vector3(2.5, DOCK + 1, -1.5), 16.0)
	SkyKit.timed_bell(stage, "north_bell", Vector3(2.5, DOCK + 1, -8.5), 16.0)
	SkyKit.timed_bell(stage, "dock_bell", Vector3(2.5, DOCK, 12.5), 16.0)
	# 下の雲から広場へ戻る、鐘で跳ねる段
	m.bell_steps(stage, "cloud_step", Vector2i(-11, 14), Vector2i(1, 0), 0, 2)
	SkyKit.timed_bell(stage, "cloud_bell", Vector3(-9.0, 0, 17.0), 12.0)


## 東の脇の船着き場。舟に「右」を貸すと、水路の枝へ入る。ジャンプはここにある。
func _alcove(stage: StageDef) -> void:
	m.crag(10, -4, 5, 4, -1, DOCK + 6, 0)
	m.carve(2, BOAT_Y, -5, 6, DOCK + 3, -4)
	m.carve(7, DOCK, -6, 13, SkyKit.SKY, -2)
	m.fill(7, DOCK - 2, -6, 13, DOCK - 1, -2)
	# ジャンプがあれば上がれる 1 段。水路のわきへ出る
	m.carve(5, DOCK + 1, -7, 6, DOCK + 3, -6)
	CampaignKit.item(stage, J, Vector3(11.5, DOCK, -3.5))


func _north_hall(stage: StageDef) -> void:
	m.shaft(0, -21, 7, DOCK, UPPER - 3)
	m.carve(-5, DOCK, -15, 6, UPPER - 3, -14)
	m.carve(0, -10, -19, 1, DOCK, -18)
	m.carve(0, BOAT_Y, -17, 1, DOCK, -14)
	m.carve(-7, UPPER - 4, -26, 0, SkyKit.SKY, -24)
	m.bell_steps(stage, "hall_step", Vector2i(-6, -25), Vector2i(1, 0), DOCK, 4)
	SkyKit.timed_bell(stage, "hall_bell", Vector3(-1.5, DOCK + 3, -21.9), 26.0)
	m.fill(-2, DOCK, -22, -2, DOCK + 2, -22)


# --- 上の階 -------------------------------------------------------------------


## 上の階は 2 か所で大きく抜けている。穴の下に、水路の鐘が見える。
func _upper(stage: StageDef) -> void:
	m.carve(-7, UPPER - 3, -18, 8, SkyKit.SKY, -10)
	m.carve(-7, UPPER - 3, 0, 8, SkyKit.SKY, 4)
	# 南を向いた切り欠き。発射台の玉は、ここから下の鐘へ落ちる
	m.carve(2, UPPER - 3, -5, 2, SkyKit.SKY, -1)
	m.isle(0, 7, 6, 3, UPPER + 1, 3)
	m.fill(-3, UPPER - 2, 5, 3, UPPER - 1, 5)
	m.carve(-7, UPPER, 5, 7, SkyKit.SKY, 5)
	VariantKit.launcher(stage, "launcher", Vector3i(-3, UPPER, -21), Vector3i(0, 0, 1))
	CampaignKit.stone(stage, "deck_stone", Vector3i(-2, UPPER, -5))
	# 橋は下の階の床がせり上がった壁。鐘の列（x = 2）の東
	MazeKit.riser(
		stage, "north_bridge", Vector3i(4, DOCK + 1, -18), Vector3i(3, 7, 9), ["north_bell"]
	)
	MazeKit.riser(
		stage, "south_bridge", Vector3i(4, DOCK + 1, 0), Vector3i(3, 7, 5), ["south_bell"]
	)


## 北の屋上の子。見晴らしに乗ると南を向き、木の実は穴の下の鐘へ落ちる。
func _creature(stage: StageDef) -> void:
	for i in 3:
		m.fill(PERCH.x + i, UPPER, PERCH.y, PERCH.x + i, UPPER + 2 - i, PERCH.y)
	var child := CampaignKit.wish_creature(
		stage, "cloud_wish", Vector3(4.5, UPPER, -22.5), Creature.MODEL_WISH, [], "木の実"
	)
	child.nest_throw_direction = Vector2i.DOWN


# --- 遺跡の飾り（道・玉の通り道・穴の幅は変えない） -----------------------------


func _ruin() -> void:
	_cornice()
	_colonnade()
	_arch(-28, -4, 6, UPPER, 7, 99)
	_arch(-7, -7, 8, UPPER, 7, 1)
	# 正面の門。出発の広場から、旗の下に見える
	_arch(10, -6, 7, DOCK, 7, 99)
	_piers()


## 上の階のふちの張り出し。ところどころ欠けている。穴（z = -18〜-10 と 0〜4）には張り出さない。
func _cornice() -> void:
	for z in range(-9, 10):
		if z in [0, 1, 2, 3, 4]:
			continue
		for side: int in [-1, 1]:
			if side > 0 and z < 0:
				continue  # 東の船着き場の空をふさがない
			var x := -8 if side < 0 else 9
			if posmod(z, 5) > 0:
				m.fill(x, UPPER - 1, z, x, UPPER - 1, z)
	# 北の広間は、丸い壁に半分うまった柱と、柱の頭をつなぐ輪
	for x in range(-11, 12):
		for z in range(-32, -18):
			var r := Vector2(x, z + 21).length()
			var a := rad_to_deg(atan2(float(z + 21), float(x)))
			if r > 8.5 and r <= 10.6 and posmod(roundi(a), 47) > 9:
				m.fill(x, UPPER - 2, z, x, UPPER - 1, z)
	for i in 8:
		var a := deg_to_rad(8.0 - 28.0 * i)
		m.column(roundi(cos(a) * 9.5), -21 + roundi(sin(a) * 9.5), 1, 0, UPPER - 2)


## 折れた丸い柱。高さをそろえず、まっすぐなのは一部だけ。
func _colonnade() -> void:
	# [x, z, 足もと, 高さ, 頭があるか]
	for post: Array in [
		[-7, -20, UPPER, 5, false],
		[8, -20, UPPER, 6, true],
		[8, -25, UPPER, 3, false],
		[-7, -3, UPPER, 2, false],
		[8, -2, UPPER, 5, true],
		[-6, 8, UPPER, 4, true],
		[7, 8, UPPER, 6, true],
		[6, 14, DOCK, 5, true],
		[4, 18, DOCK, 2, false],
	]:
		_post(post[0], post[1], post[2], post[3], post[4])
	# 下の階の広間を支える柱と、外のアーチのあいだの柱
	for z in range(-7, 9, 6):
		m.column(-4, z, 1, DOCK + 1, DOCK + 4)
	for z in range(-13, 10, 6):
		m.column(-9, z, 1, -1, DOCK + 5)
		m.fill(-10, DOCK + 5, z - 1, -8, DOCK + 5, z + 1, "grass")
		if z not in [-7, -1]:
			m.column(10, z, 1, -1, DOCK + 5)
			m.fill(9, DOCK + 5, z - 1, 11, DOCK + 5, z + 1, "grass")
	# 倒れた柱
	m.fill(-14, 0, -9, -13, 1, -4)
	m.fill(-14, 0, -2, -13, 1, -1)
	m.fill(12, 0, 6, 13, 1, 9)


func _post(x: int, z: int, foot: int, height: int, whole: bool) -> void:
	m.fill(x - 1, foot, z - 1, x + 1, foot, z + 1, "grass")
	m.column(x, z, 1, foot, foot + height - 1, "grass")
	if whole:
		m.fill(x - 1, foot + height, z - 1, x + 1, foot + height, z + 1, "grass")


## 東西の柱 2 本と、そのあいだの丸いアーチ。x が broken を越えた所から崩れて無い。
func _arch(z: int, x0: int, x1: int, foot: int, height: int, broken: int) -> void:
	_post(x0, z, foot, height, true)
	_post(x1, z, foot, height if broken > x1 else 3, broken > x1)
	for x in range(x0 - 1, mini(x1 + 1, broken) + 1):
		var side := mini(x - x0, x1 - x)
		var under := foot + height + clampi((side + 1) / 2, 0, 3)
		m.fill(x, under, z, x, foot + height + 3, z + 1, "grass")


## 海へ続いていた水道橋の跡。島の外に、だんだん低くなって立つ。
func _piers() -> void:
	for pier: Array in [[19, -15, 8], [25, -17, 6], [-20, -2, 5]]:
		m.column(pier[0], pier[1], 2, -6, 0)
		m.column(pier[0], pier[1], 1, 0, pier[2])
		if pier[2] > 4:
			m.fill(pier[0] - 2, pier[2], pier[1] - 1, pier[0] + 2, pier[2] + 1, pier[1] + 1)
