extends RefCounted
## みんなの橋（8-2）のソロ配置: 雲の谷をまたぐ、落ちた大橋（docs/stage-redesign/w7-5-w7-summit-5.md）。
##
## 南の丘 → 四角い橋脚 → 丸い橋脚 → 頂の門と、橋げたの上（12）と橋脚の中の部屋（4・6）を行き来して北へ進む。
## 欠けた橋げたは、橋脚の部屋の板に二つの重しがそろっている間だけせり上がる。
## 渡り終えた橋はもう要らない。支えていた石を、転送の石で先の部屋へ呼ぶ。最後の石は門の踏み台になる。

const DECK := 12
const ROOM1 := 4
const ROOM2 := 6
const CROWN := 18

const GUIDE := "渡り終えた橋に、まだ用はあるかな"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_headland()
	_square_pier()
	_round_pier()
	_gate()
	_ruins()
	_spans(stage)
	_rooms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.5, DECK, 20.5))
	stage.checkpoints = [
		Vector3(3.5, DECK, 16.5),
		Vector3(-5.5, DECK, 7.5),
		Vector3(5.5, DECK, -18.5),
		Vector3(-3.5, DECK, -38.5),
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-1, CROWN - 0.1, -43), Vector3(3, 3, 3)), {}, ["bridge_bell"]
	)
	stage.target_minutes = 20


# --- 地形 -------------------------------------------------------------------


func _headland() -> void:
	m.column(0, 18, 6, 6, DECK - 1)
	m.column(0, 18, 5, 1, 5)
	m.column(0, 18, 3, -4, 0)
	# 橋脚 1 までの、残っている橋げたとアーチ
	m.fill(-3, DECK - 2, 10, 3, DECK - 1, 12, "rock")
	for x: int in [-4, 4]:
		m.fill(x, DECK - 2, 9, x, DECK, 13, "rock")


## 四角い橋脚。北に開いた部屋（4）と、西の外階段。
func _square_pier() -> void:
	m.fill(-7, 0, -2, 7, DECK - 1, 9, "rock")
	m.fill(-6, -5, -1, 6, -1, 8, "rock")
	m.fill(-4, -9, 1, 4, -6, 6, "rock")
	m.carve(-5, ROOM1, -2, 5, 8, 7)
	m.stairs(Vector2i(-10, 0), Vector2i(0, 1), 3, ROOM1, DECK, 1, 1)
	m.fill(-10, 1, -3, -8, ROOM1 - 1, -1, "rock")
	m.carve(-7, ROOM1, -2, -6, 7, -1)
	# 橋げたの欠けたはし
	for x: int in [-5, 5]:
		m.fill(x, DECK, -2, x, DECK, 0, "rock")
	m.fill(5, ROOM1, 6, 5, ROOM1, 6, "rock")
	_slot(0, ROOM1, 2)


## 丸い橋脚。南北に抜けた部屋（6）と、東の外階段。
func _round_pier() -> void:
	m.column(0, -20, 7, 1, DECK - 1)
	m.column(0, -20, 5, -4, 0)
	m.column(0, -20, 3, -8, -5)
	m.shaft(0, -20, 5, ROOM2, DECK - 2)
	m.carve(-4, ROOM2, -16, 4, DECK - 2, -13)
	m.carve(-4, ROOM2, -27, 4, DECK - 2, -24)
	# 屋根の欠け。門のへいの上から、東の板の石が見下ろせる
	m.carve(2, ROOM2, -27, 6, MazeKit.SKY, -23)
	m.fill(5, 2, -26, 10, ROOM2 - 1, -24, "rock")
	m.carve(4, ROOM2, -26, 10, ROOM2 + 4, -24)
	m.stairs(Vector2i(8, -23), Vector2i(0, 1), 3, ROOM2, DECK, 1, 2)
	_slot(0, ROOM2, -20)
	m.carve(5, ROOM2, -20, 6, ROOM2 + 1, -20)


## 石を送る抜け穴（まんなかに、石だけを運ぶ転送の石）。
func _slot(x: int, y: int, z: int) -> void:
	m.fill(x - 1, y, z - 1, x + 1, y + 2, z + 1, "rock")
	m.carve(x - 1, y, z, x + 1, y + 1, z)


## 頂の門。二本の塔に、まぐさ石（18）が渡してある。
func _gate() -> void:
	m.fill(-9, 2, -44, 9, DECK - 1, -38, "rock")
	m.fill(-7, -3, -43, 7, 1, -39, "rock")
	m.fill(-4, -8, -42, 4, -4, -40, "rock")
	for side: int in [-1, 1]:
		var x := mini(side * 5, side * 8)
		m.fill(x, DECK, -44, x + 3, CROWN + 1, -39, "rock")
		m.fill(x + 1, CROWN + 2, -43, x + 2, CROWN + 4, -40, "rock")
	m.fill(-4, CROWN - 3, -44, 4, CROWN - 1, -41, "rock")
	# 西の塔のかねの棚
	m.carve(-6, CROWN, -43, -5, CROWN + 1, -41)
	# 石が落ちない低いへい
	m.fill(-4, DECK, -38, -2, DECK, -38, "rock")
	m.fill(2, DECK, -38, 4, DECK, -38, "rock")


## 谷の西に残る古い水道橋と、東の雲から出た柱（どちらも遠くて渡れない。橋の形を見せる）。
func _ruins() -> void:
	for spec: Vector3i in [Vector3i(4, 14, 8), Vector3i(-10, 14, 11), Vector3i(-24, 8, 9)]:
		var z := spec.x
		m.fill(-20, -6, z - 1, -18, spec.y - 4, z + 1, "rock")
	for arch: Vector2i in [Vector2i(-3, 0), Vector2i(-17, -3)]:
		for off in range(-7, 8):
			if arch.y + off > 3 and arch.y < 0:
				continue
			var low := 8 + roundi(sqrt(maxf(0.0, 36.0 - off * off)) * 0.5)
			m.fill(-20, mini(low, 11), arch.x + off, -18, 11, arch.x + off, "rock")
	for spec: Vector3i in [Vector3i(20, -4, 5), Vector3i(19, -14, 9), Vector3i(21, -31, 3)]:
		m.column(spec.x, spec.y, 2, -7, spec.z)


# --- 仕掛け -------------------------------------------------------------------


func _spans(stage: StageDef) -> void:
	var size := Vector3i(3, 2, 10)  # 沈んでも、部屋どうしの見通しをふさがない厚み
	for spec: Array in [
		["pair_span", Vector3i(-3, DECK - 2, -12), ["west_plate", "east_plate"]],
		["wish_span", Vector3i(1, DECK - 2, -12), ["west_plate", "knoll_plate"]],
		["last_span", Vector3i(-1, DECK - 2, -37), ["west_rest", "east_rest"]],
	]:
		var span := MazeKit.riser(
			stage, String(spec[0]), spec[1] as Vector3i, size, PackedStringArray(spec[2] as Array)
		)
		span.require_all = true


func _rooms(stage: StageDef) -> void:
	VariantKit.plate(stage, "west_plate", Vector3i(-2, ROOM1, 2))
	VariantKit.plate(stage, "east_plate", Vector3i(2, ROOM1, 2))
	VariantKit.plate(stage, "knoll_plate", Vector3i(5, ROOM1 + 1, 6))
	VariantKit.plate(stage, "west_rest", Vector3i(-3, ROOM2, -20))
	VariantKit.plate(stage, "east_rest", Vector3i(3, ROOM2, -20))
	CampaignKit.stone(stage, "west_stone", Vector3i(-2, ROOM1, 5))
	CampaignKit.stone(stage, "east_stone", Vector3i(2, ROOM1, 5))
	CampaignKit.wish_creature(stage, "knoll_creature", Vector3(3.5, ROOM1, 6.5))
	stage.mechanisms.warps = [
		MechanismSpecs.WarpSpec.new("pier_warp", Vector3i(0, ROOM1, 2), "rest_warp"),
		MechanismSpecs.WarpSpec.new("rest_warp", Vector3i(0, ROOM2, -20), "pier_warp"),
		MechanismSpecs.WarpSpec.new("crown_warp", Vector3i(6, ROOM2, -20), "gate_warp"),
		MechanismSpecs.WarpSpec.new("gate_warp", Vector3i(-3, DECK, -39), "crown_warp"),
		MechanismSpecs.WarpSpec.new("home_warp", Vector3i(0, DECK, -43), "hill_exit"),
		MechanismSpecs.WarpSpec.new("hill_exit", Vector3i(-4, DECK, 18)),
	]
	for i in 4:
		stage.mechanisms.warps[i].blocks_only = true
	stage.bells = [StageDef.BellSpec.new("bridge_bell", Vector3(-5.5, CROWN, -41.5))]
	VariantKit.hint(stage, Vector3(-2.5, ROOM1, -0.5), "plate", "", "橋は、二つの重しがそろっている間だけ上がる")
