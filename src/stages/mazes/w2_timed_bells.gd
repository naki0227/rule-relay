extends RefCounted
## 鳴りつづける鐘（2-5）のソロ配置: 十字の谷と、四つの台地（docs/stage-redesign/w2-5-w2-timed-bells.md）。
##
## 段: 0 = 十字の谷と台地の下の洞くつ、8 = 東の二つの台地、16 = 西の二つの台地（北西に島の鐘、南西に旗）。
## 時の鐘が鳴っているあいだ、岩は三つ動く。東の谷には橋、西の谷の口には壁がせり上がり、北西の台地の戸は沈む。
## 岩は、通り道に何かが居るあいだは動けない。石を一つ、どの岩の所へ置くか。

const J := RuleAction.Kind.JUMP
const EAST := 8
const WEST := 16

const GUIDE := "鐘が鳴ると開く所と、鐘が鳴ると閉じる所がある"

var m := MazeKit.new()


static func build(stage: StageDef) -> void:
	new()._build(stage)


func _build(stage: StageDef) -> void:
	MazeKit.clear(stage, VariantKit.moves([J]))
	m.grass_from = EAST
	_ground()
	_mesa(1, 1, EAST)
	_mesa(1, -1, EAST)
	_mesa(-1, -1, WEST)
	_mesa(-1, 1, WEST)
	_rocks()
	_south_east()
	_north_east()
	_north_west()
	_south_west()
	_mechanisms(stage)
	m.finish(stage)
	stage.spawn_points = CampaignKit.spawns(Vector3(0.5, 0, 23.5))
	stage.checkpoints = [
		Vector3(20.5, EAST, 12.5),
		Vector3(-9.5, 0, 0.5),
		Vector3(-14.5, WEST, -20.5),
	]
	stage.clear_condition = CampaignKit.clear_with(
		AABB(Vector3(-12, WEST - 0.1, 7), Vector3(5, 3, 5)), {}, ["timed_bell", "island_bell"]
	)
	stage.target_minutes = 14


# --- 地形 -------------------------------------------------------------------


func _ground() -> void:
	for x in range(-28, 29):
		for z in range(-28, 29):
			if Vector2(maxi(absi(x) - 16, 0), maxi(absi(z) - 16, 0)).length() < 12.6:
				m.fill(x, -2, z, x, -1, z, "rock")


## 十字の谷で分かれた台地。谷の側は切り立ったひだ、外の側は段々に崩れて低い。
func _mesa(sx: int, sz: int, top: int) -> void:
	for a in range(5, 29):
		for b in range(5, 29):
			var x := a * sx
			var z := b * sz
			var out := 12.8 - Vector2(maxi(a - 16, 0), maxi(b - 16, 0)).length()
			var fold := posmod(floori((a + b * 2) / 3.0) * 37 + top + sx, 5)
			if out < 0.6 or (a + b < (13 if sx > 0 else 10)):
				continue
			# 谷に面したふちは欠けさせる（橋の口はあとで埋め直す）
			var height: int = top - ([0, 2, 1, 3, 0][fold] if mini(a, b) == 5 else 0)
			if out < 4.0:
				height = maxi(4, top - roundi((4.0 - out) * 1.4) - fold)
			elif (a > 21 or b > 21) and fold > 2:
				height = top + fold - 1
			m.fill(x, 0, z, x, height - 1, z, "rock")


## 真ん中の細い塔と、谷の落石。
func _rocks() -> void:
	m.column(0, 0, 3, 0, 5)
	m.column(0, 0, 2, 6, 12)
	m.column(0, 0, 3, 13, 14)
	m.column(0, 0, 1, 15, 17)
	m.carve(-1, 0, -3, 1, 3, 3)
	m.fill(-4, 0, 13, -3, 2, 15, "rock")
	m.fill(3, 0, -22, 4, 1, -19, "rock")
	m.fill(-4, 0, -18, -3, 3, -16, "rock")
	m.fill(22, 0, 1, 24, 2, 3, "rock")
	# 谷へ張り出した岩のひだ
	for at: Array in [
		[-4, 19, 12], [-4, -9, 11], [-4, -25, 14], [4, -27, 6], [4, 26, 6], [4, 13, 5]
	]:
		m.fill(at[0], 0, at[1], at[0], at[2] - 1, at[1] + 2, "rock")
	for at: Array in [[-13, 4, 9], [-25, 4, 12], [-25, -4, 7], [20, -4, 6], [7, 4, 5]]:
		m.fill(at[0], 0, at[1], at[0] + 2, at[2] - 1, at[1], "rock")
	# 台地に残った石柱
	for at: Array in [
		[9, 13, 1, 5],
		[21, 8, 1, 7],
		[10, 23, 2, 7],
		[7, -17, 1, 6],
		[17, -22, 2, 5],
		[23, -16, 1, 3]
	]:
		m.column(at[0], at[1], at[2], EAST, EAST + at[3] - 1)
		m.fill(at[0], EAST, at[1], at[0], EAST + at[3], at[1], "rock")
	for at: Array in [
		[-8, -15, 1, 5], [-19, -20, 2, 4], [-10, 20, 2, 5], [-19, 13, 1, 6], [-16, 6, 1, 3]
	]:
		m.column(at[0], at[1], at[2], WEST, WEST + at[3] - 1)
		m.fill(at[0], WEST, at[1], at[0], WEST + at[3], at[1], "rock")
	for x: int in [9, -22]:  # 橋の口
		var top := EAST if x > 0 else WEST
		m.fill(x, 0, -7, x + 4, top - 1, -5, "rock")
		m.fill(x, 0, 5, x + 4, top - 1, 7, "rock")


## 南東（8）: 谷から上がる切り通しの階段。下は南の谷と東の谷をつなぐ洞くつ。
func _south_east() -> void:
	m.fill(5, 0, 16, 23, EAST - 1, 20, "rock")
	m.fill(20, 0, 11, 24, EAST - 1, 20, "rock")
	m.carve(20, EAST, 11, 24, 40, 20)
	m.carve(5, 0, 17, 5, 4, 19)
	m.stairs(Vector2i(6, 17), Vector2i(1, 0), 3, 0, EAST)
	m.carve(5, 0, 8, 8, 3, 10)
	m.carve(9, 0, 7, 19, 4, 13)
	m.carve(17, 0, 5, 19, 3, 6)
	m.fill(12, 0, 10, 13, 4, 11, "rock")


## 北東（8）: 石のある台地。下の洞くつは東の谷と北の谷をつなぐ。
func _north_east() -> void:
	m.carve(17, 0, -7, 19, 3, -5)
	m.carve(9, 0, -14, 20, 4, -8)
	m.carve(5, 0, -12, 8, 3, -10)
	m.fill(14, 0, -12, 15, 4, -11, "rock")
	m.fill(9, EAST, -21, 13, EAST + 2, -18, "rock")
	m.fill(20, EAST, -12, 21, EAST + 1, -8, "rock")


## 北西（16）: 岩戸の奥から、台地のまわりを巻いて上がる道。
func _north_west() -> void:
	m.carve(-15, 0, -8, -12, 4, -5)
	m.carve(-16, 0, -8, -16, 3, -6)
	# 戸のすぐ奥は、底の無い割れ目。人は走って跳べるが、石は落ちて元の台地へ戻る（石を奥へ置き忘れない）。
	# 手前の 1 段は、戸に押し付けた石が割れ目まで進まないための敷居
	m.step(-17, -8, -17, -6, 1, 0, 5)
	m.carve(-19, -MazeKit.SKY, -8, -18, 5, -6)
	m.step(-20, -8, -20, -6, 1, 0, 5)
	m.stairs(Vector2i(-21, -8), Vector2i(-1, 0), 3, 1, 4)
	m.step(-27, -8, -25, -6, 4)
	m.stairs(Vector2i(-27, -9), Vector2i(0, -1), 3, 4, 12)
	m.step(-27, -27, -25, -25, 12)
	m.stairs(Vector2i(-24, -27), Vector2i(1, 0), 3, 12, WEST)
	m.fill(-16, 0, -27, -14, WEST - 1, -21, "rock")
	m.carve(-16, WEST, -27, -13, 40, -19)
	m.carve(-13, WEST, -21, -7, 40, -18)
	# 上がる道の上は空まで開ける
	for i in 8:
		m.carve(-28, 5 + i, -10 - i * 2, -25, 40, -9 - i * 2)
	m.carve(-28, 4, -8, -21, 40, -6)
	m.fill(-13, WEST, -16, -11, WEST + 2, -11, "rock")
	m.fill(-22, WEST, -14, -20, WEST + 1, -12, "rock")


## 南西（16）: 旗の台地。下の洞くつの細い窓から、西の谷の戸が見える。
func _south_west() -> void:
	m.carve(-12, 0, 8, -5, 3, 11)
	m.carve(-11, 1, 5, -9, 1, 7)
	m.carve(-22, WEST, 5, -18, 40, 9)
	m.fill(-14, WEST, 14, -10, WEST + 2, 17, "rock")


# --- 仕掛け -------------------------------------------------------------------


func _mechanisms(stage: StageDef) -> void:
	stage.mechanisms.timed_bells = [
		MechanismSpecs.TimedBellSpec.new("timed_bell", Vector3(16.5, EAST, 9.5), 14.0),
		MechanismSpecs.TimedBellSpec.new("island_bell", Vector3(-8.5, WEST, -20.5), 12.0),
	]
	_rise(stage, "time_span", Vector3i(10, 0, -4), Vector3i(3, EAST, 9), "timed_bell")
	_rise(stage, "west_wall", Vector3i(-7, 0, -4), Vector3i(3, EAST, 9), "timed_bell")
	_rise(stage, "far_bridge", Vector3i(-21, 0, -4), Vector3i(3, WEST, 9), "island_bell")
	MazeKit.pillar(stage, "west_door", Vector3i(-16, 0, -8), Vector3i(1, 4, 3), ["timed_bell"])
	CampaignKit.stone(stage, "time_stone", Vector3i(16, EAST, -13))
	VariantKit.hint(stage, Vector3(16.5, EAST, 11.0), "signal", "F", "鳴っているあいだだけ、岩が動く")


func _rise(stage: StageDef, key: String, cell: Vector3i, size: Vector3i, bell: String) -> void:
	m.socket(MazeKit.riser(stage, key, cell, size, [bell]))
