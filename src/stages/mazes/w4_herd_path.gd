extends RefCounted
## 群れの道（5-4）のソロ配置: 毒の沼に立つ、中が空洞の枯れた大木と、沼の下をくぐる根の洞くつ。
## 考え方と解き方は docs/stage-redesign/w4-5-w4-herd-path.md。
##
## 芯: 歩いている動物から移動を取り戻すと、その場で止まって重しになる。洞くつの奥の板に 1 匹を止めると、
## 門が開いたままになり、沼の小島の 1 匹にも道ができる。最後の 1 匹は、上から力を投げて呼ぶ。
##
## 段: 0〜3 = 沼の下の洞くつ、9 = 沼の岸と根の橋、12 = 幹の中の天びん、14 = 旗。

const BOG := 9
const SCALE := 12
const FLAG := 14
const CORE := Vector2i(0, 0)

const GUIDE := "歩いている動物から力を取り戻すと、どこで止まるか見る"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.THROW]))
	_plateau()
	_trunk()
	_bog(stage)
	_cave()
	_root_cell()
	_crag()
	_dead_trees()
	_herd(stage)
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.0, 0, 30.5))
	stage.checkpoints = [Vector3(0.5, BOG, -22.5)]
	stage.target_minutes = 18


# --- 地形 -------------------------------------------------------------------


func _plateau() -> void:
	m.column(0, 0, 25, -1, 5)
	m.column(0, 0, 24, 6, BOG - 1)
	m.column(0, 27, 7, -1, -1, "grass")
	m.column(14, 22, 7, -1, -1, "grass")
	m.fill(0, -1, 24, 14, -1, 29, "grass")
	# 岸へ上がる外の根。沼の縁に沿って巻き上がる
	m.spiral(CORE, Vector2(23.0, 27.5), 47, -7, Vector2i(1, BOG), "wood")


## 枯れた大木。南の洞くつの床から、東・南と巻いて天びんの棚へ。
func _trunk() -> void:
	m.column(0, 0, 9, 0, 19, "wood")
	m.column(1, -1, 7, 20, 23, "wood")
	m.shaft(0, 0, 6, 3, 22)
	m.shaft(1, -1, 4, 23, MazeKit.SKY)
	m.spiral(CORE, Vector2(2.6, 6.8), 130, 46, Vector2i(4, SCALE), "wood")
	# 東の口。敷居を 1 段高くして、小島の子羊からも「高い所」に見えるようにする
	m.carve(5, BOG, -1, 10, BOG + 4, 1)
	m.fill(7, BOG, -1, 9, BOG, 1, "wood")
	m.carve(-10, SCALE, 0, -5, SCALE + 3, 3)
	m.fill(-9, SCALE - 2, 0, -5, SCALE - 1, 3, "wood")


## 幹を囲む毒の沼。東の岸から小島が突き出る。
func _bog(stage: StageDef) -> void:
	for part: Array in [
		[-20, -13, -10, 13],
		[10, -13, 18, -4],
		[10, -3, 13, 2],
		[10, 3, 17, 11],
		[-9, -20, 9, -10],
		[-9, 10, 9, 13],
	]:
		m.hazard(
			stage,
			Vector3i(part[0], BOG - 2, part[1]),
			Vector3i(part[2], BOG - 1, part[3]),
			&"poison"
		)


## 沼の下の洞くつ。北へ行くほど高くなる（動物は高い方へ歩く）。
func _cave() -> void:
	m.carve(-3, 0, 20, 2, 5, 28)
	m.carve(-3, 1, 14, 2, 5, 19)
	m.carve(-2, 1, 13, 1, 4, 13)
	m.carve(-2, 2, 9, 1, 5, 12)
	m.carve(-2, 3, 5, 1, 6, 8)
	m.carve(-3, 0, 16, 2, MazeKit.SKY, 21)
	m.fill(-3, 0, 16, 2, 0, 19)
	# 門の前まで、段の無い低い道。跳べなくなっても、段の上で待つ子羊や石に手が届く
	m.carve(-3, 0, 18, -2, 0, 19)
	m.carve(-15, 0, 20, -4, 3, 22)
	m.shaft(-13, 21, 2, 0, MazeKit.SKY)
	# 裂け目をまたぐ根
	m.fill(-5, BOG - 1, 18, 4, BOG - 1, 19, "wood")


## ふもとの岩の小部屋。天びんの前を一度でも誰かが通ると戸が開いたままになり、奥の石から天びんの前へ戻れる。
func _root_cell() -> void:
	m.carve(7, 0, 21, 8, 3, 26)


func _crag() -> void:
	m.column(-24, 1, 5, -1, SCALE - 1)
	m.column(-26, -2, 4, SCALE, SCALE)
	m.column(-27, -3, 3, SCALE + 1, FLAG - 1)


## ねじれた枯れ木。幹が少しずつずれ、枝が 2 本だけ残る。
func _dead_trees() -> void:
	for tree: Array in [[11, 20, 14, 1], [-17, -16, 13, -1], [16, -17, 12, 1], [-12, 18, 9, -1]]:
		for h: int in tree[2]:
			# 根もとの 5 段は真っすぐ（段になると、石が枝の上まで跳ね上がって取り戻せなくなる）
			var lean := roundi(sin(h * 0.45) * 1.6) * int(tree[3]) if h > 4 else 0
			m.column(tree[0] + lean, tree[1], 2 if h < 5 else 1, BOG + h, BOG + h, "wood")
			if h == tree[2] - 5 or h == tree[2] - 2:
				var side: int = tree[3] * (1 if h % 2 == 0 else -1)
				for i in 5:
					var x: int = tree[0] + lean + side * (i + 1)
					m.fill(x, BOG + h + i / 2, tree[1], x, BOG + h + i / 2, tree[1], "wood")


# --- 仕掛け -------------------------------------------------------------------


func _herd(stage: StageDef) -> void:
	var nest := AABB(Vector3(-5, SCALE - 0.1, 2), Vector3(2, 0.3, 2))
	var spots := {
		"lamb_a": Vector3(-0.5, 0, 22.5),
		"lamb_b": Vector3(16.5, BOG, 0.5),
		"lamb_c": Vector3(-9.5, 0, 21.5),
	}
	var wishes := {}
	for key: String in spots:
		var lamb := CampaignKit.wish_creature(
			stage, key, spots[key], Creature.MODEL_WISH, [RuleAction.Kind.JUMP]
		)
		lamb.single_jump_only = true  # 自分のジャンプを重ねて渡して、手が尽きないように
		lamb.nest_offset = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)][wishes.size()]
		lamb.wish_text = "みんなで天びんに乗りたい"
		wishes[key] = nest
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-29, FLAG - 0.1, -5), Vector3(4, 3, 4)), wishes
	)
	for part in stage.clear_condition.parts:
		if part.kind == ClearCondition.Kind.CARRY_OBJECT:
			part.objective_text = "ひつじを幹の中の天びんへ"


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.stone(stage, "bank_stone", Vector3i(6, BOG, 16))
	VariantKit.plate(stage, "outer_plate", Vector3i(-3, 1, 14), 1, Vector2i(6, 2))
	VariantKit.plate(stage, "inner_plate", Vector3i(-2, 2, 11), 1, Vector2i(4, 2))
	VariantKit.plate(stage, "scale_plate", Vector3i(-5, SCALE, 2), 3, Vector2i(2, 2))
	MazeKit.pillar(
		stage, "cave_gate", Vector3i(-2, 1, 13), Vector3i(4, 4, 1), ["outer_plate", "inner_plate"]
	)
	# 子羊を先に行かせて、自分だけ跳べずにふもとに残っても、座った子羊の所へ戻れる
	VariantKit.plate(stage, "scale_step", Vector3i(-3, SCALE, 2), 1, Vector2i(1, 3))
	var root_door := MazeKit.pillar(
		stage, "root_door", Vector3i(7, 0, 24), Vector3i(2, 4, 1), ["scale_step"]
	)
	root_door.mode = MechanismSpecs.DoorMode.LATCH
	stage.mechanisms.warps = [
		MechanismSpecs.WarpSpec.new("root_stone", Vector3i(8, 0, 21), "scale_stone"),
		MechanismSpecs.WarpSpec.new("scale_stone", Vector3i(-7, SCALE, 2)),
	]
	MazeKit.riser(stage, "islet_root", Vector3i(10, 6, -1), Vector3i(4, 3, 3), ["inner_plate"])
	MazeKit.riser(stage, "herd_bridge", Vector3i(-20, 9, 0), Vector3i(11, 3, 3), ["scale_plate"])
