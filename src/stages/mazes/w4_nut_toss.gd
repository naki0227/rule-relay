extends RefCounted
## 木の実投げ（3-1）のソロ配置: 海に立つ 2 つの岩の島。どちらも中が海の洞くつで、壁に巻いた棚を登る。
## 考え方と解き方は docs/stage-redesign/w4-1-w4-nut-toss.md。
##
## 芯: 「投げる」は、遠くへ渡す力そのもの。木の実のために手放すと、もう遠くへは渡せない。橋を渡って
## 取り戻し、向こうの島の上から、自分が来た島の鐘を撃ち返すと、来た洞くつの中に旗への段がせり上がる。
##
## 段: 0 = 浜と洞くつの底、5 = 向かい合う窓と棚、8 = 子どもの岩こぶ、12 = 向こうの島の発射台、13 = 旗のアーチ。

const FAR := -38
const SILL := 5
const ARCH := 13

const GUIDE := "投げ渡した力は、取り戻せばもう一度使える"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_home_isle(stage)
	_far_isle(stage)
	_far_terrace()
	_actors(stage)
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, 0, 29.5))
	stage.checkpoints = [Vector3(-2.5, SILL, -23.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-2, ARCH - 0.1, 17), Vector3(4, 3, 4)),
		{"kit": AABB(Vector3(7, 7.5, -25), Vector3(2, 2, 2))}
	)
	stage.target_minutes = 12


# --- 地形 -------------------------------------------------------------------


## 自分の島。南の口から潮の洞くつに入り、東の壁を巻いて北の窓へ。旗は口の前に立つアーチの上。
func _home_isle(stage: StageDef) -> void:
	m.column(-2, 2, 18, -1, -1, "sand")
	m.column(3, 18, 12, -1, -1, "sand")
	m.column(1, 27, 6, -1, -1, "sand")
	m.carve(-22, -1, -20, 22, -1, -15)
	# 岩山は、高さの違う塊を重ねて、まるい筒に見えないようにする
	m.column(0, 0, 13, 0, 11)
	m.column(-2, 1, 12, 12, 14)
	m.column(-4, -1, 9, 15, 17)
	for lump: Array in [
		[-12, 7, 5, 7], [11, 7, 5, 4], [13, -4, 3, 9], [-13, -5, 3, 4], [9, -9, 4, 6]
	]:
		m.column(lump[0], lump[1], lump[2], 0, lump[3])
	m.shaft(0, 0, 8, 0, 14)
	m.shaft(0, 0, 5, 15, MazeKit.SKY)
	m.carve(-2, 0, 7, 2, 4, 14)
	m.spiral(Vector2i(0, 0), Vector2(4.6, 8.6), 45, -27, Vector2i(1, SILL))
	m.fill(-3, 3, -8, 3, 4, -5)
	m.carve(-2, SILL, -14, 2, SILL + 3, -8)
	# 上半分の棚は高さ 8 から始まる。窓の棚からは、せり上がる岩が無いと届かない
	m.spiral(Vector2i(0, 0), Vector2(4.6, 8.6), 190, -19, Vector2i(8, ARCH))
	m.carve(-2, ARCH, 5, 2, ARCH + 3, 14)
	_arch()
	# 窓のひさし。向こうの島の上の発射台は、橋を渡るまで狙えない（宙の岩は、下に岩盤が 1 段付く）
	m.fill(-4, SILL + 5, -18, 5, SILL + 6, -13)
	# 北の磯は海に沈める（浜の低い所から、向こうの島へ投げ渡せない）
	for x in range(-22, 23):
		for z in range(-20, -5):
			if not m.solid(Vector3i(x, 0, z)):
				m.carve(x, -1, z, x, -1, z)
	# 海へ突き出た岩の角。向こうの島から撃つ鐘が付いている
	m.fill(6, 7, -18, 8, 8, -10)
	m.fill(5, 5, -14, 9, 6, -10)
	m.pool(stage, -3, -3, 2, 2, 0)


## 浜をまたぐ岩のアーチ。上が旗の道、下が洞くつへの道。
func _arch() -> void:
	m.carve(-3, ARCH, 12, 3, MazeKit.SKY, 25)
	m.fill(-3, ARCH - 2, 11, 3, ARCH - 1, 22)
	for i in 5:
		m.fill(-3 - i / 2, i * 2, 21 + (4 - i) / 2, -3, i * 2 + 2, 24)
		m.fill(3, i * 2, 21 + (4 - i) / 2, 4 + i / 2, i * 2 + 2, 24)
	m.fill(-4, 9, 20, 4, ARCH - 1, 23)


## 向こうの島。底から上の部屋まで、ひと続きの棚が巻いている。
func _far_isle(stage: StageDef) -> void:
	m.column(0, FAR, 15, -1, -1, "sand")
	m.carve(-22, -1, -27, 22, -1, -20)
	m.column(0, FAR, 12, 0, 13)
	m.column(2, FAR + 1, 10, 14, 17)
	m.column(3, FAR - 2, 7, 18, 21)
	for lump: Array in [[-11, -45, 4, 8], [11, -46, 5, 11], [-12, -33, 3, 5], [13, -36, 3, 3]]:
		m.column(lump[0], lump[1], lump[2], 0, lump[3])
	m.shaft(0, FAR, 7, 0, 16)
	m.shaft(-1, FAR, 3, 17, MazeKit.SKY)
	m.spiral(Vector2i(0, FAR), Vector2(3.6, 7.6), 281, -38, Vector2i(1, SILL))
	m.spiral(Vector2i(0, FAR), Vector2(3.6, 7.6), 66, -63, Vector2i(6, 12))
	m.carve(-2, SILL, FAR + 5, 2, SILL + 3, FAR + 13)
	m.carve(-2, 0, FAR - 14, 2, 3, FAR - 6)
	# 発射台の部屋と、横にだけ動く低い溝
	m.fill(4, 11, -30, 9, 15, -28)
	m.carve(3, 12, -34, 7, 15, -29)
	m.carve(5, 12, -28, 7, 12, -24)
	m.pool(stage, -2, FAR - 2, 1, FAR + 1, 0)


## 向こうの島の、海に面した岩棚。子どもの段と岩こぶ、使われていない発射台。
func _far_terrace() -> void:
	m.fill(-8, 3, -26, 8, SILL - 1, -23)
	m.fill(-6, 1, -26, 6, 2, -25)
	m.carve(-8, SILL, -25, 8, 10, -23)
	# 段の手前に、平らな道を 1 マス残す（跳べなくなっても、岩こぶの子どもに手が届く）
	m.fill(3, SILL, -25, 4, SILL, -24)
	m.fill(5, SILL, -25, 6, SILL + 1, -24)
	m.fill(7, SILL, -25, 8, SILL + 2, -24)
	m.fill(8, 5, -27, 9, 6, -26)
	m.fill(9, 5, -25, 15, 6, -24)
	# 発射台の囲い。動けるのは横に 1 マスだけで、手前は海へ落ちる割れ目
	m.fill(10, 5, -29, 13, 9, -28)
	m.carve(11, 7, -28, 12, 9, -28)
	# 海に立つ細い岩。寄せた発射台の玉が、ここの鐘に届く
	m.fill(11, -3, -22, 13, 0, -20)
	m.fill(12, 1, -21, 12, 5, -21)


# --- 仕掛け -------------------------------------------------------------------


func _actors(stage: StageDef) -> void:
	# 元の所から撃つと「戻しの鐘」に当たり、鐘の音で台が海へ落ちて、渡した力が手もとへ戻る
	var terrace := VariantKit.launcher(
		stage, "terrace_launcher", Vector3i(11, 7, -28), Vector3i.BACK
	)
	terrace.tokens.append(
		StageDef.TokenSpec.new(RuleAction.Kind.BACK, false, TriggerMode.Kind.SIGNAL)
	)
	VariantKit.launcher(stage, "launcher", Vector3i(6, 12, -28), Vector3i.BACK)
	stage.bells = [
		StageDef.BellSpec.new("nut_bell", Vector3(13.5, 7, -23.5)),
		StageDef.BellSpec.new("stack_bell", Vector3(12.5, 6, -20.5)),
		StageDef.BellSpec.new("return_bell", Vector3(11.5, 7, -24.5)),
		StageDef.BellSpec.new("home_bell", Vector3(7.5, 9, -17.5)),
	]
	var kit := CampaignKit.wish_creature(
		stage, "kit", Vector3(-6.5, SILL, -23.5), Creature.MODEL_KIT, [RuleAction.Kind.JUMP], "木の実"
	)
	kit.single_jump_only = true  # 窓から自分のジャンプを投げ渡して、上がれなくならないように
	kit.nest_throw_direction = Vector2i.RIGHT
	kit.wish_text = "岩こぶに登ってから木の実を投げたい"
	VariantKit.hint(stage, Vector3(0.5, SILL, -10.5), "throw", "C", "遠い相手には、力を投げて渡せる")


func _mechanisms(stage: StageDef) -> void:
	var sea_bridge := MazeKit.riser(
		stage, "sea_bridge", Vector3i(-1, -9, -22), Vector3i(3, 14, 9), ["nut_bell", "stack_bell"]
	)
	sea_bridge.mode = MechanismSpecs.DoorMode.LATCH
	for i in 2:
		var rock_step := MazeKit.riser(
			stage,
			"rock_step_%d" % i,
			Vector3i(-6, 0, -6 + i * 2),
			Vector3i(3, 6 + i, 2),
			["home_bell"]
		)
		rock_step.mode = MechanismSpecs.DoorMode.LATCH
