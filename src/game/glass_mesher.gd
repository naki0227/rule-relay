class_name GlassMesher
extends RefCounted
## 温室の面を作る（TerrainMesher から呼ぶ。寄り道 O3 ひみつの温室）。当たり判定は箱のまま、見た目だけ。
## "pane" = 鉄の枠にはめたガラス、"girder" = 白い鉄骨、"tile" = 二色の床タイル、"terra" = 素焼きの植木箱、
## "soil" = 植木の土、"dune" = 乾いた温室の砂、"strata" = 縞もようの砂岩。どのワールドでも温室に見えるように、色は共通（薄荷色のガラスと生成りの鉄骨）。
## 色は 暗いほう・明るいほう・枠（目地）の順。

const KINDS := {
	"pane": [Color("#8fd0c4"), Color("#dcf6ec"), Color("#f7f4e6")],
	"girder": [Color("#dfe4d6"), Color("#f8f6ea"), Color("#86a69a")],
	"tile": [Color("#9ccbb0"), Color("#f6efd9"), Color("#c9bd9e")],
	"terra": [Color("#b8603c"), Color("#d98457"), Color("#8f452b")],
	"soil": [Color("#4a3226"), Color("#6e4c37"), Color("#3a271e")],
	"dune": [Color("#edd29a"), Color("#fbeabf"), Color("#dcb878")],
	"strata": [Color("#d98f5c"), Color("#f1c98d"), Color("#f8e3b8")],
}
## ガラスの枠の太さと、枠からの奥行き（m）。
const MUNTIN := 0.09
const RECESS := 0.07


static func add_face(
	ctx: TerrainMesher.Context, cell: Vector3i, n: Vector3i, kind: String, sink: TerrainMesher.Sink
) -> void:
	var u := Vector3i(0, 0, 1) if n.x != 0 else Vector3i(1, 0, 0)
	var v := Vector3i(0, 0, 1) if n.y != 0 else Vector3i(0, 1, 0)
	var origin := Vector3(cell) + (Vector3(n) if n.x + n.y + n.z > 0 else Vector3.ZERO)
	var frame := [
		origin, Vector3(u), Vector3(v), Vector3(n), TerrainMesher._face_ao(ctx, cell, n, u, v)
	]
	var palette := KINDS[kind] as Array
	var roll := TerrainMesher._hash(cell + n * 3)
	match kind:
		"pane":
			_pane(cell, n, frame, palette, sink)
		"girder":
			_girder(cell, n, frame, palette, sink)
		"tile":
			var tone := palette[posmod(cell.x + cell.y + cell.z, 2)] as Color
			_framed(sink, frame, 0.03, 0.02, palette[2], tone.darkened(roll * 0.06))
		"terra":
			# 植木箱: 上から 1/4 に、太い縁を回す
			var clay := (palette[0] as Color).lerp(palette[1], 0.35 + roll * 0.4)
			BrickMesher._add_patch(sink, frame, Rect2(0, 0, 1, 1), 0.0, clay.darkened(0.1), clay)
			if n.y == 0 and not ctx.solid(cell + Vector3i.UP):
				var rim := [origin + Vector3(n) * 0.1, frame[1], frame[2], frame[3], frame[4]]
				BrickMesher._add_patch(
					sink, rim, Rect2(-0.1, 0.72, 1.2, 0.28), 0.0, clay, palette[1]
				)
		"dune":
			# 風紋: 南北に細い影の筋
			var sand := (palette[0] as Color).lerp(palette[1], 0.3 + roll * 0.4)
			BrickMesher._add_patch(sink, frame, Rect2(0, 0, 1, 1), 0.0, sand.darkened(0.03), sand)
			if n.y > 0 and roll < 0.55:
				var ripple := Rect2(0.0, 0.2 + roll * 0.9, 1.0, 0.07)
				BrickMesher._add_patch(sink, frame, ripple, -0.012, palette[2], palette[2])
		"strata":
			var bed := palette[posmod(cell.y, 3)] as Color
			if n.y != 0:
				bed = (palette[1] as Color).lerp(palette[2], roll * 0.7)
			BrickMesher._add_patch(
				sink, frame, Rect2(0, 0, 1, 1), 0.0, bed.darkened(0.06 + roll * 0.05), bed
			)
			if n.y == 0:
				var seam := Rect2(0.0, 0.0, 1.0, 0.09)
				BrickMesher._add_patch(sink, frame, seam, -0.02, palette[0], palette[0])
		"soil":
			var earth := (palette[0] as Color).lerp(palette[1], roll)
			BrickMesher._add_patch(sink, frame, Rect2(0, 0, 1, 1), 0.0, earth, earth)
			if n.y > 0:
				# 土くれ
				for i in 2:
					var at := Vector2(roll, TerrainMesher._hash(cell + Vector3i(i, 5, 2))) * 0.7
					var clod := Rect2(
						at if i == 0 else Vector2(at.y, 0.7 - at.x), Vector2(0.24, 0.2)
					)
					var lump := palette[2 if i == 0 else 1] as Color
					BrickMesher._add_patch(sink, frame, clod, -0.02, lump, lump)


## ガラス板: 枠の奥に、下が濃く上が明るい板。4 枚に 1 枚くらい、斜めの光の筋を入れる。
static func _pane(
	cell: Vector3i, n: Vector3i, frame: Array, palette: Array, sink: TerrainMesher.Sink
) -> void:
	var low := palette[0] as Color
	var high := palette[1] as Color
	if n.y != 0:
		low = low.lerp(high, 0.55)
	var tone := TerrainMesher._hash(cell + n) * 0.12
	_framed(
		sink, frame, MUNTIN * 0.5, RECESS, palette[2], low.lerp(high, tone), high.darkened(tone)
	)
	if n.y == 0 and posmod(cell.x * 3 + cell.y * 5 + cell.z * 7, 4) == 0:
		var shine := Color("#fbfffb")
		for i in 4:
			var at := Rect2(0.2 + i * 0.13, 0.22 + i * 0.13, 0.13, 0.15)
			BrickMesher._add_patch(sink, frame, at, RECESS - 0.01, shine, shine)


## 鉄骨: 縁の太い板に、筋かいの代わりの細い桟を 1 本。床は細い格子の踏み板。
static func _girder(
	_cell: Vector3i, n: Vector3i, frame: Array, palette: Array, sink: TerrainMesher.Sink
) -> void:
	var shade := palette[2] as Color
	if n.y != 0:
		BrickMesher._add_patch(sink, frame, Rect2(0, 0, 1, 1), 0.05, shade, shade)
		for i in 4:
			var slat := Rect2(0.03 + i * 0.25, 0.0, 0.19, 1.0)
			BrickMesher._add_patch(sink, frame, slat, 0.0, palette[0], palette[1])
		return
	_framed(sink, frame, 0.14, 0.05, palette[1], palette[0], (palette[0] as Color).lightened(0.05))
	BrickMesher._add_patch(sink, frame, Rect2(0.14, 0.44, 0.72, 0.12), 0.01, palette[1], palette[1])


## まわりに幅 width の枠を回し、中の板を depth だけ奥に置く。
static func _framed(
	sink: TerrainMesher.Sink,
	frame: Array,
	width: float,
	depth: float,
	rim: Color,
	low: Color,
	high := Color.TRANSPARENT
) -> void:
	var top := low if high == Color.TRANSPARENT else high
	BrickMesher._add_patch(sink, frame, Rect2(0, 0, 1, 1), depth, low, top)
	for strip: Rect2 in [
		Rect2(0, 0, 1, width),
		Rect2(0, 1.0 - width, 1, width),
		Rect2(0, width, width, 1.0 - width * 2.0),
		Rect2(1.0 - width, width, width, 1.0 - width * 2.0)
	]:
		BrickMesher._add_patch(sink, frame, strip, 0.0, rim, rim)
