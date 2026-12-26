extends RefCounted
## 跳ぶ力を貸す（1-1）のソロ配置: 真ん中に大きな風穴のあいた、丸い草の丘。考え方は docs/stage-redesign/w1-1-intro-jump-lend.md。
##
## 前の原っぱ（小段差・窪みの台・高さ 2 の段）は、初めての人の案内がそのまま使うので動かしていない。
## その奥に、穴の底（2）・穴の中ほどの輪の道（7）・丘の外の輪の道（5〜7）・頂の輪の道（10〜15）が重なる。
## どの輪も行き止まりにならず、落ちても下の輪か原っぱに戻る。

const HILL := Vector2(0, -27)
const FLOOR := 2
const BALCONY := 7
const RIDGE := 10
const TOP := 15

const GUIDE := "跳ぶ力は、戻ってきたらまた貸せる"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([RuleAction.Kind.JUMP]))
	_lawn()
	m.terrain(-26, -53, 26, -5, _height)
	_tunnels()
	_blocks(stage)
	m.finish(stage)
	_decorate(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.0, 0, 4.5))
	stage.checkpoints = [
		Vector3(0.5, 0, -2.0), Vector3(-2.5, FLOOR, -22.5), Vector3(4.5, BALCONY, -19.5)
	]
	stage.clear_condition = ClearCondition.all_at_goal(
		AABB(Vector3(-2, TOP - 0.1, -17), Vector3(5, 3, 3))
	)
	stage.target_minutes = 5


## 出発の原っぱと、最初の段。
func _lawn() -> void:
	m.fill(-9, -1, -9, 9, -1, 8, "grass")
	m.fill(-12, -1, -6, 12, -1, 5, "grass")
	m.fill(-6, -1, 9, 5, -1, 10, "grass")
	m.fill(-2, 0, -1, 2, 0, 0, "sand")
	m.fill(-5, 0, -9, 5, 1, -6)
	for side: int in [-1, 1]:
		m.fill(mini(side * 7, side * 10), 0, -9, maxi(side * 7, side * 10), 1, -5)
		m.fill(mini(side * 8, side * 11), 0, -4, maxi(side * 8, side * 11), 0, -2)


## 丘のどの列が、どの高さの輪か。
func _height(x: int, z: int) -> int:
	var from := Vector2(x, z) - HILL
	var far := from.length()
	var north := absf(from.angle_to(Vector2.UP)) / PI  # 0 = 北、1 = 南
	var bumps := 0.8 * sin(from.angle() * 5.0 + 0.7) + 0.5 * sin(from.angle() * 9.0)
	if far <= 6.3:
		return FLOOR
	if far <= 9.4:
		return BALCONY
	if far <= 15.0 + bumps * 0.6:
		return mini(RIDGE + floori(north * 6.0), TOP)
	if far <= 19.4 + bumps * 0.5:
		return _outer(from)
	return 0 if far <= 23.2 + bumps else -1


## 丘の外の輪: 東の出口（5）から、南へは近く、北と西を回っても、どちらも南の口（7）へ上がる。
func _outer(from: Vector2) -> int:
	var turn := fposmod(-from.angle(), TAU) / (PI / 2.0)  # 0 = 東、1 = 北、2 = 西、3 = 南
	if turn > 3.0:
		return BALCONY if turn < 3.45 else (6 if turn < 3.75 else 5)
	return 5 if turn < 0.9 else (6 if turn < 1.9 else BALCONY)


func _tunnels() -> void:
	m.carve(-1, FLOOR, -21, 1, 5, -8)  # 原っぱから穴の底へ
	# 東: 穴の底の段の上から、輪の道の下をくぐって外へ。穴の近くは空が見える
	m.carve(7, 4, -28, 9, MazeKit.SKY, -26)
	m.carve(10, 4, -28, 15, 7, -26)
	# 南と西: 外の輪から、中ほどの輪へ
	m.carve(-1, BALCONY, -17, 1, 10, -11)
	m.carve(-16, BALCONY, -28, -10, 10, -26)
	# 頂の輪の真下を通る、曲がった風穴。南の口から西の口へ、東は途中の窓へ抜ける
	for x in range(-14, 15):
		for z in range(-28, -12):
			var from := Vector2(x, z) - HILL
			var round_it := from.length() > 10.6 and from.length() < 13.8
			if round_it and (x < 0 or z > -23):
				m.carve(x, BALCONY, z, x, 10, z)
	m.carve(-9, BALCONY, -20, -6, 10, -18)
	m.carve(9, BALCONY, -24, 11, 10, -22)


func _blocks(stage: StageDef) -> void:
	m.lift(stage, "lift", 0, -5, 0)
	m.lift(stage, "relay_lift", 6, -27, FLOOR)
	# 石のくぼみ。低い縁があるので、うっかり押しても穴へ落ちない
	m.carve(-1, BALCONY, -37, 1, MazeKit.SKY, -36)
	m.fill(-2, BALCONY, -35, 2, BALCONY, -35)
	for x: int in [-2, 2]:
		m.fill(x, BALCONY, -36, x, BALCONY, -36)
	CampaignKit.stone(stage, "ring_stone", Vector3i(0, BALCONY, -37))
	VariantKit.hint(stage, Vector3(4.5, FLOOR, -26.5), "lend", "左クリック", "戻ったジャンプを次の台へ")


func _decorate(stage: StageDef) -> void:
	SpatialLandmarks.model(stage, "tree_round", Vector3(-9.5, 2, -7.5))
	SpatialLandmarks.model(stage, "tree_round", Vector3(9.5, 2, -7.0), Vector3.ONE * 0.8)
