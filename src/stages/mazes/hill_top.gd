extends RefCounted
## 丘の上の旗（1-5）のソロ配置: 段々畑の丘と、頂の粉ひきの塔。考え方は docs/stage-redesign/w1-5-hill-top.md。
##
## 畑の段は 2 段ずつ高く、自分の跳ぶ力だけでは登れない。石に乗って上がり、上から石も引き上げる。
## 畑の上まで連れてきた石が、塔から旗への橋を上げる重しになる。地下の粉倉からは、石なしで三段めへ出られる。

const J := RuleAction.Kind.JUMP
const PLATEAU := 9
const DECK := 17

const GUIDE := "足場にした石を、置いていかない"

## 畑の段: 中心の z、半径、高さ。上ほど北へ寄せて、南に広い段・北に崖を作る。
const FIELDS: Array[Vector3] = [
	Vector3(-18, 21, 2), Vector3(-20.5, 17, 4), Vector3(-23, 13, 7), Vector3(-25, 9.5, PLATEAU)
]
const FLOOR := -5

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([J]))
	m.terrain(-26, -42, 26, 14, _hill, FLOOR)
	m.fill(-5, 4, -10, -3, 4, -8)  # 三段めの下にある、畑の踏み石
	_cellar()
	_tower()
	_needle()
	m.fill(-6, PLATEAU, -19, -6, PLATEAU, -17)  # 滑ってきた石が、板の上で止まる
	m.curb(Rect2i(-28, -44, 56, 60), 2, MazeKit.SKY)
	_mechanisms(stage)
	m.finish(stage)
	_decorate(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(-2.0, 0, 9.5))
	stage.checkpoints = [
		Vector3(-4.5, 0, 5.5), Vector3(-1.5, 4, -6.5), Vector3(-7.5, PLATEAU, -20.5)
	]
	stage.clear_condition = ClearCondition.all_at_goal(
		AABB(Vector3(16, DECK - 0.1, -28), Vector3(4, 3, 4))
	)
	VariantKit.support(stage, ["mill_plate"], "旗までの橋を支える")
	stage.target_minutes = 13


func _hill(x: int, z: int) -> int:
	var at := Vector2(x + 0.5, z + 0.5)
	var angle := atan2(at.y + 14.0, at.x)
	var shore := Vector2(at.x / 23.5, (at.y + 14.0) / 26.0).length()
	if shore > 1.0 + 0.03 * sin(angle * 8.0) + 0.02 * sin(angle * 19.0):
		return FLOOR
	var top := 0
	for field in FIELDS:
		var far := at.distance_to(Vector2(0, field.x))
		if far < field.y:
			top = int(field.z)
		elif field.z == 4.0 and far < field.y + 1.2 and top == 2 and (x < -11 or x > -9):
			top = 1  # 二段めの足もとの水路。渡り道は 1 か所
	return top


## 地下の粉倉: 東の下り口 → 柱の並ぶ倉 → 西の階段 → 台の縦穴。三段めの畑へ出る。
func _cellar() -> void:
	m.carve(9, -1, 5, 11, MazeKit.SKY, 7)
	m.carve(9, -2, 4, 11, MazeKit.SKY, 4)
	m.carve(9, -3, 1, 11, MazeKit.SKY, 3)
	m.carve(9, -3, -14, 11, -1, 0)
	m.carve(-4, -3, -27, 11, 1, -15)
	m.carve(3, 1, -15, 3, MazeKit.SKY, -15)  # 天窓
	m.paint(1, -19, 5, -15, -4, "grass")  # 光の落ちる所だけ草
	for x: int in [-1, 5]:
		for z: int in [-24, -19]:
			m.fill(x, -3, z, x + 1, 1, z + 1, "wood")
	m.stairs(Vector2i(-5, -21), Vector2i(-1, 0), 3, -3, 2, 1, FLOOR)
	m.carve(-12, 2, -22, -10, 5, -18)
	m.carve(-12, 2, -22, -10, MazeKit.SKY, -20)


## 粉ひきの塔。中の縦穴を台で上がり、外の光の入る段を回って、上の露台へ出る。
func _tower() -> void:
	m.fill(-1, DECK, -23, 1, DECK + 3, -21)  # 風車の胴の中身（通り抜けられないように）
	m.column(0, -26, 7, PLATEAU, DECK - 1)
	m.carve(-1, PLATEAU, -24, 1, PLATEAU + 3, -18)
	m.carve(-1, PLATEAU, -28, 1, MazeKit.SKY, -25)
	m.carve(-1, 14, -31, 1, MazeKit.SKY, -29)
	for i in 2:
		m.step(-2 - i, -31, -2 - i, -29, 15 + i, PLATEAU, MazeKit.SKY)


## 旗の立つ岩の針。畑からは登れない高さ。
func _needle() -> void:
	m.column(18, -26, 3, FLOOR, DECK - 1)
	m.column(18, -26, 4, FLOOR, 5)


func _mechanisms(stage: StageDef) -> void:
	CampaignKit.stone(stage, "field_stone", Vector3i(-7, 0, 5))
	m.pit_block(stage, "upper_stone", Vector3i(9, 6, -16))
	m.lift(stage, "cellar_lift", -11, -21, 2)
	m.lift(stage, "mill_lift", 0, -27, PLATEAU)
	VariantKit.plate(stage, "mill_plate", Vector3i(-5, PLATEAU, -18))
	# 沈んでいるときは頂の床とそろう
	MazeKit.riser(
		stage,
		"mill_bridge",
		Vector3i(8, PLATEAU, -27),
		Vector3i(7, DECK - PLATEAU, 3),
		["mill_plate"]
	)
	VariantKit.hint(
		stage, Vector3(-6.5, 1, 1.8), "jump_then_move", "Space→W", "石に跳ぶ力と前へを両方貸すと、2 段上まで跳べる"
	)


func _decorate(stage: StageDef) -> void:
	# 粉倉: 明かりと、積んだ粉の樽がわりの植木鉢、天窓の下の草
	for spot: Vector3 in [
		Vector3(-2.6, -3, -26.4), Vector3(8.2, -3, -26.4), Vector3(7.6, -3, -15.7)
	]:
		SpatialLandmarks.model(stage, "hub_lamp", spot)
	for spot: Vector3 in [
		Vector3(2.5, -3, -26.3), Vector3(3.6, -3, -26.5), Vector3(-3.4, -3, -16.0)
	]:
		SpatialLandmarks.model(stage, "hub_planter", spot)
	SpatialLandmarks.model(stage, "decor_fern", Vector3(3.6, -3, -17.4))
	SpatialLandmarks.model(stage, "decor_mushroom", Vector3(10.4, -3, -26.2))
	SpatialLandmarks.model(
		stage, "ow_windmill", Vector3(0.5, DECK, -21.5), Vector3(-2.2, 2.2, -2.2)
	)
	for row: Array in [
		[Vector3(-1.5, 2, -0.5), 8],
		[Vector3(-3.0, 2, 1.0), 6],
		[Vector3(-13.5, 4, -14.5), 3],
		[Vector3(3.0, 4, -7.5), 6],
		[Vector3(2.5, 7, -13.5), 6],
	]:
		SpatialLandmarks.corn_row(stage, row[0], Vector3.RIGHT, row[1])
	SpatialLandmarks.model(stage, "tree_round", Vector3(8.5, 0, 9.0))
	SpatialLandmarks.model(stage, "tree_tall", Vector3(-15.5, 0, 4.5))
	SpatialLandmarks.model(stage, "tree_round", Vector3(-8.3, PLATEAU, -23.5))
