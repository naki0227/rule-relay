class_name Glasshouse
extends RefCounted
## 寄り道 O3「ひみつの温室」の、ガラスのおおいと大きな植物（見た目だけ。当たり判定は下の地形）。
## おおいの形は、点の格子で決める。格子の線に鉄骨、ます目に透けるガラスを張る。


## 点の格子 rows[i][j] に、鉄骨とガラスを張る。closed なら j の終わりと始めをつなぐ（丸い屋根・塔）。
## open(中心) が true のます目にはガラスを張らない（出入り口・割れた所）。
static func shell(
	stage: StageDef,
	rows: Array[PackedVector3Array],
	closed := false,
	thick := 0.34,
	glass := "pane",
	frame := "frame"
) -> void:
	for i in rows.size():
		var row := rows[i]
		var last := row.size() if closed else row.size() - 1
		for j in last:
			var a := row[j]
			var b := row[(j + 1) % row.size()]
			beam(stage, a, b, thick * 0.7, frame)
			if i + 1 < rows.size():
				_glass(stage, a, b, rows[i + 1][(j + 1) % row.size()], rows[i + 1][j], glass)
		if i + 1 < rows.size():
			for j in row.size():
				beam(stage, row[j], rows[i + 1][j], thick, frame)


## a から b への鉄骨。
static func beam(stage: StageDef, a: Vector3, b: Vector3, thick := 0.34, key := "frame") -> void:
	var along := b - a
	if along.length() < 0.05:
		return
	var up := Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.RIGHT
	var basis := Basis.looking_at(along.normalized(), up)
	stage.spatial_landmarks.append(
		[key, Transform3D(basis.scaled_local(Vector3(thick, thick, along.length())), (a + b) * 0.5)]
	)


static func _glass(
	stage: StageDef, a: Vector3, b: Vector3, c: Vector3, d: Vector3, key: String
) -> void:
	var wide := (b - a + c - d) * 0.5
	var tall := (d - a + c - b) * 0.5
	if wide.length() < 0.05 or tall.length() < 0.05:
		return
	var out := wide.cross(tall).normalized()
	var basis := Basis(wide, out.cross(wide.normalized()) * tall.length(), out * 0.06)
	stage.spatial_landmarks.append([key, Transform3D(basis, (a + b + c + d) * 0.25)])


## 丸屋根: 半径 radius の円の壁が wall の高さまで立ち、その上に高さ rise の丸い屋根。middle は床の中心。
static func dome(
	stage: StageDef,
	middle: Vector3,
	radius: float,
	wall: float,
	rise: float,
	sides := 20,
	glass := "pane"
) -> void:
	var rows: Array[PackedVector3Array] = [ring(middle, radius, sides)]
	for i in 5:
		var turn := PI * 0.5 * i / 5.0
		rows.append(
			ring(middle + Vector3.UP * (wall + rise * sin(turn)), radius * cos(turn), sides)
		)
	shell(stage, rows, true, 0.34, glass)
	# 頂の明かり取り
	var top := middle + Vector3.UP * (wall + rise)
	var lamp: Array[PackedVector3Array] = [
		ring(top - Vector3.UP * rise * 0.05, radius * 0.3, 10),
		ring(top + Vector3.UP * rise * 0.18, radius * 0.27, 10),
		ring(top + Vector3.UP * rise * 0.36, 0.4, 10)
	]
	shell(stage, lamp, true, 0.26, glass)


static func ring(middle: Vector3, radius: float, sides: int) -> PackedVector3Array:
	var row := PackedVector3Array()
	for i in sides:
		var turn := TAU * (i + 0.5) / sides
		row.append(middle + Vector3(cos(turn), 0, sin(turn)) * radius)
	return row


## 大きな草: 茎 1 本と、まわりへ垂れる葉 count 枚。at は根もと。
static func giant_plant(stage: StageDef, at: Vector3, height: float, count := 9) -> void:
	SpatialLandmarks.model(
		stage,
		"corn_stem",
		at + Vector3.UP * height * 0.5,
		Vector3(height * 0.09, height, height * 0.09)
	)
	for i in count:
		var turn := Basis(Vector3.UP, i * 2.4)
		var reach := height * (0.55 - 0.02 * i)
		var from := at + Vector3.UP * height * (0.45 + 0.55 * i / count)
		var elbow := from + turn * Vector3(reach * 0.6, reach * 0.35, 0)
		var tip := from + turn * Vector3(reach * 1.15, -reach * 0.12, 0)
		_leaf(stage, from, elbow, height * 0.2)
		_leaf(stage, elbow, tip, height * 0.17)


static func _leaf(stage: StageDef, a: Vector3, b: Vector3, width: float) -> void:
	var along := b - a
	var basis := Basis.looking_at(along.normalized(), Vector3.UP)
	stage.spatial_landmarks.append(
		[
			"giant_leaf",
			Transform3D(
				basis.scaled_local(Vector3(width, 0.12, along.length() * 1.12)), (a + b) * 0.5
			)
		]
	)


## 光る草: 根もと at から弓なりにのびる茎 count 本の先に、光る丸い花をつける（夜の温室）。
static func glow_plant(
	stage: StageDef, at: Vector3, height: float, key: String, count := 5
) -> void:
	for i in count:
		var turn := Basis(Vector3.UP, i * TAU / count + height)
		var tall := height * (1.0 - 0.13 * (i % 3))
		var knee := at + Vector3.UP * tall * 0.8 + turn * Vector3(tall * 0.12, 0, 0)
		var tip := at + Vector3.UP * tall + turn * Vector3(tall * 0.4, 0, 0)
		beam(stage, at, knee, 0.12, "giant_leaf")
		beam(stage, knee, tip, 0.1, "giant_leaf")
		var size := height * (0.13 + 0.03 * (i % 2))
		SpatialLandmarks.model(
			stage, key, tip + Vector3.DOWN * size * 0.4, Vector3(size, size * 1.25, size)
		)


## 植え込み: 素焼きの枠（高さ high）の中に土を入れ、plants（モデルの key）を散らす。地形なので上に乗れる。
static func bed(
	m: MazeKit,
	stage: StageDef,
	low: Vector3i,
	high: Vector3i,
	plants: PackedStringArray,
	size := 1.0,
	every := 2
) -> void:
	m.fill(low.x, low.y, low.z, high.x, high.y, high.z, "terra")
	m.paint(low.x + 1, low.z + 1, high.x - 1, high.z - 1, high.y, "soil")
	for x in range(low.x + 1, high.x, every):
		for z in range(low.z + 1, high.z, every):
			var roll := posmod(x * 7919 + z * 5167 + high.y * 31, 997)
			var key := plants[roll % plants.size()]
			var tall := size * (0.85 + float(roll % 7) * 0.08)
			var turn := Basis(Vector3.UP, roll * 0.7).scaled_local(Vector3.ONE * tall)
			var at := Vector3(x + 0.5 + (roll % 5 - 2) * 0.1, high.y + 1, z + 0.5)
			stage.spatial_landmarks.append([key, Transform3D(turn, at)])


## ぶら下がる植木鉢。at は鎖の付け根（天井・はりの下）。
static func hanging_pot(stage: StageDef, at: Vector3, drop: float) -> void:
	beam(stage, at, at + Vector3.DOWN * drop, 0.06, "iron")
	SpatialLandmarks.model(
		stage, "decor_potted_plant", at + Vector3.DOWN * (drop + 0.9), Vector3.ONE * 1.1
	)
