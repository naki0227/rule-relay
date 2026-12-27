class_name BrickMesher
extends RefCounted
## 石積みの面を作る（TerrainMesher の "brick"・"slate"・"frost"。W5 札の城）。当たり判定は箱のまま、見た目だけ。

## 城の石積み（"brick"）と、屋根の石板（"slate"）と、
## 切り出した氷（"frost"。すべらない）、木の板（"timber"）、赤いじゅうたん（"carpet"。paint で床に敷く）。目地の奥に、1 段ごとに半分ずらした石を並べる。
## どのワールドでも城に見えるように色は共通。壁は青みの灰、床は暖かい敷石、屋根は藍。
const KINDS := {
	"brick":
	[Color("#6d7084"), Color("#a3a5b2"), Color("#a08f7d"), Color("#c0ae8d"), Color("#3f4152")],
	"slate":
	[Color("#2b3d72"), Color("#48619f"), Color("#2f437b"), Color("#4a63a3"), Color("#1d2a50")],
	"frost":
	[Color("#8fc6e0"), Color("#b9e2f0"), Color("#a3cfe9"), Color("#e6f6fb"), Color("#5f9cc0")],
	"timber":
	[Color("#5f4028"), Color("#8a6140"), Color("#7b5535"), Color("#a67a4d"), Color("#3a2618")],
	"carpet":
	[Color("#6d7084"), Color("#a3a5b2"), Color("#8f2738"), Color("#a5324a"), Color("#d9ab4e")],
}
## 目地の深さと、石のまわりの目地の幅の半分（m）。
const MORTAR_DEPTH: float = 0.06
const MORTAR_HALF: float = 0.032


## 石積みの 1 面: 目地の板の手前に、半分ずつずらした石を並べる（丸めも揺らぎも付けない）。
## 石の長さは 1 マス。色は石ごとに変えるので、となりのマスへまたがる石は同じ色になる。
static func add_face(
	ctx: TerrainMesher.Context, cell: Vector3i, n: Vector3i, kind: String, sink: TerrainMesher.Sink
) -> void:
	var u := Vector3i(0, 0, 1) if n.x != 0 else Vector3i(1, 0, 0)
	var v := Vector3i(0, 0, 1) if n.y != 0 else Vector3i(0, 1, 0)
	var origin := Vector3(cell) + (Vector3(n) if n.x + n.y + n.z > 0 else Vector3.ZERO)
	if kind == "carpet" and n.y <= 0:
		kind = "brick"  # じゅうたんは上の面だけ
	var palette := KINDS[kind] as Array
	var ao := TerrainMesher._face_ao(ctx, cell, n, u, v)
	var frame := [origin, Vector3(u), Vector3(v), Vector3(n), ao]
	if kind == "carpet":
		_add_carpet(ctx, cell, frame, palette, sink)
		return
	var joint := palette[4] as Color
	# となりが詰まっている側は目地の板を奥行きぶん延ばす（入り隅で床と壁のあいだに空が見えない）
	var under := Rect2(0, 0, 1, 1).grow_individual(
		MORTAR_DEPTH if ctx.solid(cell - u) else 0.0,
		MORTAR_DEPTH if ctx.solid(cell - v) else 0.0,
		MORTAR_DEPTH if ctx.solid(cell + u) else 0.0,
		MORTAR_DEPTH if ctx.solid(cell + v) else 0.0
	)
	_add_patch(sink, frame, under, MORTAR_DEPTH, joint, joint)
	# 外へ出た角では、石を角まで伸ばして目地の板の端を隠す
	var u0 := MORTAR_HALF if ctx.solid(cell - u) else 0.0
	var u1 := 1.0 - (MORTAR_HALF if ctx.solid(cell + u) else 0.0)
	var v0 := MORTAR_HALF if ctx.solid(cell - v) else 0.0
	var v1 := 1.0 - (MORTAR_HALF if ctx.solid(cell + v) else 0.0)
	if kind == "timber":
		_add_boards(cell, n, frame, palette, sink)
	elif n.y != 0:
		# 床: 長さ 2 マスの敷石を、列ごとに 1 マスずらす
		var low_joint := posmod(cell.x + cell.z, 2) == 0
		var slab := Vector3i(floori((cell.x + posmod(cell.z, 2)) / 2.0), cell.y, cell.z)
		var tone := (palette[2] as Color).lerp(palette[3], TerrainMesher._hash(slab))
		if n.y < 0:
			tone = (palette[0] as Color).lerp(palette[1], 0.4 * TerrainMesher._hash(slab)).darkened(
				0.2
			)
		var left := u0 if low_joint else 0.0
		var right := 1.0 if low_joint else u1
		_add_patch(sink, frame, Rect2(left, v0, right - left, v1 - v0), 0.0, tone, tone)
	else:
		var along := cell.z if n.x != 0 else cell.x
		var side := n * 5 + Vector3i(0, cell.y * 2, 0)
		for row in 2:
			var low := v0 if row == 0 else 0.5 + MORTAR_HALF
			var high := 0.5 - MORTAR_HALF if row == 0 else v1
			var pieces: Array[Vector3] = [Vector3(u0, u1, 0)]
			if row == 1:
				pieces = [Vector3(0, 0.5 - MORTAR_HALF, 0), Vector3(0.5 + MORTAR_HALF, 1, 1)]
			for piece in pieces:
				var stone := side + Vector3i(along + int(piece.z), row, cell.x + cell.z - along)
				var roll := TerrainMesher._hash(stone)
				var tone := (palette[0] as Color).lerp(palette[1], roll)
				if TerrainMesher._hash(stone + Vector3i(3, 1, 8)) > 0.86:
					tone = tone.lerp(palette[2], 0.55)
				var area := Rect2(piece.x, low, piece.y - piece.x, high - low)
				_add_patch(sink, frame, area, 0.0, tone.darkened(0.14), tone.lightened(0.05))
	# となりが石積みでない地形（丸めて引っこんだ岩や草）との境目をふさぐ
	for edge: Array in [[-u, 0.0, v], [u, 1.0, v], [-v, 0.0, u], [v, 1.0, u]]:
		var beside := cell + (edge[0] as Vector3i)
		if not ctx.solid(beside) or ctx.solid(beside + n):
			continue
		if KINDS.has(String(ctx.cells.get(beside, ""))):
			continue
		var a := origin + Vector3((edge[0] as Vector3i).abs()) * float(edge[1])
		var b := a + Vector3(edge[2] as Vector3i)
		var back := Vector3(n) * -0.4
		sink.tri2(a, b, b + back, joint, joint, joint)
		sink.tri2(a, b + back, a + back, joint, joint, joint)


## 赤いじゅうたん。となりがじゅうたんでない辺に、金の縁を付ける。
static func _add_carpet(
	ctx: TerrainMesher.Context,
	cell: Vector3i,
	frame: Array,
	palette: Array,
	sink: TerrainMesher.Sink
) -> void:
	var edge := func(side: Vector3i) -> float:
		return 0.0 if String(ctx.cells.get(cell + side, "")) == "carpet" else 0.12
	var x0 := edge.call(Vector3i.LEFT) as float
	var x1 := 1.0 - (edge.call(Vector3i.RIGHT) as float)
	var z0 := edge.call(Vector3i.FORWARD) as float
	var z1 := 1.0 - (edge.call(Vector3i.BACK) as float)
	var red := (palette[2] as Color).lerp(palette[3], 0.35 + 0.3 * TerrainMesher._hash(cell))
	_add_patch(sink, frame, Rect2(x0, z0, x1 - x0, z1 - z0), 0.0, red, red)
	var gold := palette[4] as Color
	for strip: Rect2 in [
		Rect2(0, 0, x0, 1),
		Rect2(x1, 0, 1.0 - x1, 1),
		Rect2(x0, 0, x1 - x0, z0),
		Rect2(x0, z1, x1 - x0, 1.0 - z1)
	]:
		if strip.has_area():
			_add_patch(sink, frame, strip, 0.0, gold, gold)


## 木の床と梁。横に長い板を 1 マスに 2 枚（板の継ぎ目は 4 マスおき、列ごとにずらす）。
static func _add_boards(
	cell: Vector3i, n: Vector3i, frame: Array, palette: Array, sink: TerrainMesher.Sink
) -> void:
	var along := cell.z if n.x != 0 else cell.x
	var across := cell.z if n.y != 0 else cell.y
	for row in 2:
		var line := across * 2 + row
		var shift := posmod(along + line * 3, 4)
		var board := Vector3i(floori((along + line * 3) / 4.0), line, n.x + n.y * 2 + n.z * 3)
		var base := 2 if n.y > 0 else 0
		var tone := (palette[base] as Color).lerp(palette[base + 1], TerrainMesher._hash(board))
		var left := MORTAR_HALF if shift == 0 else 0.0
		var low := row * 0.5 + 0.02
		_add_patch(sink, frame, Rect2(left, low, 1.0 - left, 0.46), 0.0, tone, tone)


## 石積みの面の上の長方形 area（u, v）を、面から depth だけ奥に 1 枚足す。frame は [原点, u, v, 向き, 陰]。
static func _add_patch(
	sink: TerrainMesher.Sink, frame: Array, area: Rect2, depth: float, low: Color, high: Color
) -> void:
	var u := frame[1] as Vector3
	var v := frame[2] as Vector3
	var n := frame[3] as Vector3
	var base := sink.verts.size()
	for corner: Vector2 in [
		area.position,
		Vector2(area.end.x, area.position.y),
		area.end,
		Vector2(area.position.x, area.end.y)
	]:
		sink.verts.append((frame[0] as Vector3) + u * corner.x + v * corner.y - n * depth)
		sink.normals.append(n)
		var tone := high if corner.y == area.end.y else low
		sink.colors.append(
			TerrainMesher._shade(tone, n, n, frame[4] as PackedFloat32Array, corner.x, corner.y)
		)
	var order := [0, 1, 2, 0, 2, 3] if u.cross(v).dot(n) < 0.0 else [0, 2, 1, 0, 3, 2]
	for k: int in order:
		sink.indices.append(base + k)
