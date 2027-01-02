extends RefCounted
## 生き物のはしご（5-1）のソロ配置: 空へ抜けた大きな切り株。中の吹き抜けをうさぎが、外の樹皮と壁の中の
## 回廊を自分が登る。考え方と解き方は docs/stage-redesign/w4-2-w4-creature-ladder.md。
##
## 芯: うさぎが次の段を待って立ち止まる棚が、外の根の橋を支える重さの板。力を取り戻しても、うさぎは
## その場に残る。二つめの段は、橋の先の回廊の窓から石を落として作る。
##
## 段: 0 = 吹き抜けの底と根もと、4 = うさぎの棚、8 = 外の棚と巣、9 = 壁の中の回廊、16 = 切り口。

const GALLERY := 9
const CROWN := 16

const GUIDE := "うさぎが立ち止まる所と、外の根の動きを見比べる"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP, RuleAction.Kind.THROW]))
	_stump()
	_hollow()
	_bark_path()
	_gallery()
	_crown()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(1.0, 0, 26.5))
	stage.checkpoints = [Vector3(3.5, 0, 3.5), Vector3(8.5, 8, -20.5), Vector3(7.5, CROWN, -11.5)]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-1, CROWN - 0.1, 13), Vector3(4, 3, 4)),
		{"bunny": AABB(Vector3(-1, 7.5, 6), Vector3(3, 2, 2))}
	)
	stage.target_minutes = 15


# --- 地形 -------------------------------------------------------------------


func _stump() -> void:
	m.column(0, 0, 24, -1, -1, "grass")
	m.fill(-7, -1, 20, 7, -1, 29, "grass")
	m.column(0, 0, 18, 0, CROWN - 1, "wood")
	# 根の張り出し。幹が地面から生えて見えるように、裾を段々に広げる
	for root: Array in [[-14, 14, 4], [8, 18, 2], [-19, 2, 3], [-16, -14, 3], [1, -19, 2]]:
		m.column(root[0], root[1], root[2], 0, 3, "wood")
		m.column(root[0], root[1], root[2] - 1, 4, 6, "wood")


## 空へ抜けた吹き抜けと、壁に張りついた棚。2 段ぶんの切れ目が 2 か所ある。
func _hollow() -> void:
	m.shaft(0, 0, 8, 0, MazeKit.SKY)
	m.carve(-2, 0, 8, 2, 3, 20)
	m.fill(-3, 0, -8, 3, 1, -7, "wood")
	m.fill(-6, 0, -7, -4, 2, -4, "wood")
	m.fill(-7, 0, -3, -6, 2, -2, "wood")
	m.fill(-7, 0, -1, -6, 3, 3, "wood")
	m.fill(-7, 0, 4, -4, 5, 6, "wood")
	m.fill(-3, 0, 5, -2, 6, 8, "wood")
	m.fill(-3, 0, 5, -3, 3, 5, "wood")
	m.fill(-1, 4, 6, 1, 7, 8, "wood")


## 樹皮の外を、東の根から北の棚へ。棚の途中は根の橋（riser）。
func _bark_path() -> void:
	m.stairs(Vector2i(19, 9), Vector2i(0, -1), 3, 0, 8, 2)
	m.fill(19, 5, -22, 21, 7, -7, "wood")
	m.carve(19, 8, -22, 21, 12, -7)
	m.fill(5, 5, -22, 18, 7, -19, "wood")
	m.carve(5, 8, -22, 18, 12, -19)
	m.fill(-13, 5, -22, -6, 7, -19, "wood")
	m.carve(-13, 8, -22, -6, 12, -19)


## 壁の中の回廊。北西の口から西へ回り、吹き抜けに開いた窓が 2 つ。
func _gallery() -> void:
	m.fill(-13, 5, -18, -9, 13, -11, "wood")
	m.carve(-12, 8, -19, -10, 12, -11)
	m.carve(-12, GALLERY, -10, -10, 12, 12)
	m.carve(-9, GALLERY, 3, -8, 11, 3)
	m.carve(-12, GALLERY, 10, 12, 12, 12)
	m.carve(-1, GALLERY, 8, 1, 12, 9)
	for i in CROWN - GALLERY:
		m.carve(10, GALLERY + 1 + i, 8 - i * 2, 12, GALLERY + 5 + i, 9 - i * 2)


## 切り口。北の縁から、吹き抜けの真上へ渡した枝を通って、入口の真上の旗へ。
func _crown() -> void:
	m.carve(10, CROWN, -10, 12, MazeKit.SKY, -5)
	m.fill(-1, CROWN - 2, -8, 1, CROWN - 1, 8, "wood")
	m.fill(8, CROWN, -4, 9, CROWN + 1, -3, "wood")
	m.fill(13, CROWN, -4, 18, CROWN + 1, -3, "wood")
	m.fill(-18, CROWN, -4, -8, CROWN + 1, -3, "wood")
	m.fill(-10, CROWN, 4, -8, CROWN + 1, 12, "wood")
	m.fill(8, CROWN, 4, 9, CROWN + 1, 15, "wood")
	m.paint(-7, 8, 7, 18, CROWN - 1, "grass")
	m.paint(-6, -18, 6, -10, CROWN - 1, "grass")
	for spike: Array in [[-14, 5, 3, 5], [-10, -11, 3, 3], [5, 14, 2, 4], [15, 2, 2, 3]]:
		m.column(spike[0], spike[1], spike[2], CROWN, CROWN + spike[3], "wood")
	m.canopy(-16, CROWN + 6, 8, 6)


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.stone(stage, "ladder_stone", Vector3i(2, 0, -2))
	CampaignKit.stone(stage, "gallery_stone", Vector3i(-11, GALLERY, 0))
	CampaignKit.wish_creature(stage, "bunny", Vector3(4.5, 0.0, 0.5))
	VariantKit.plate(stage, "perch_plate", Vector3i(-7, 4, -1), 1, Vector2i(2, 5))
	VariantKit.plate(stage, "nest_plate", Vector3i(-1, 8, 6), 1, Vector2i(3, 2))
	MazeKit.riser(stage, "root_bridge", Vector3i(-5, -6, -22), Vector3i(10, 14, 3), ["perch_plate"])
	MazeKit.pillar(stage, "crown_gate", Vector3i(5, GALLERY, 10), Vector3i(2, 4, 3), ["nest_plate"])
