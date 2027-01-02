class_name CastleKit
extends MazeKit
## 札の城（W5）の部屋の飾り。燭台・ステンドグラスは壁の面に、つり燭台は梁の下に付ける（通り道には物を置かない）。
## じゅうたんは paint の "carpet"、木の床と梁は fill の "timber"（どちらも、ふつうの床と同じ当たり判定）。


## 壁の燭台。at は壁の面の上の、炎の真ん中あたり。out は壁の向き。
static func sconce(stage: StageDef, at: Vector3, out: Vector3) -> void:
	var turn := Basis(Vector3.UP.cross(out), Vector3.UP, out)
	var parts: Array[Array] = [
		["iron", Vector3(0, -0.45, 0.05), Vector3(0.3, 0.6, 0.1)],
		["iron", Vector3(0, -0.5, 0.25), Vector3(0.1, 0.1, 0.4)],
		["iron", Vector3(0, -0.42, 0.4), Vector3(0.36, 0.08, 0.36)],
		["wax", Vector3(0, -0.2, 0.4), Vector3(0.15, 0.4, 0.15)],
		["flame", Vector3(0, 0.1, 0.4), Vector3(0.16, 0.32, 0.16)],
		["halo", Vector3(0, 0.1, 0.12), Vector3(3.4, 3.4, 1.0)],
	]
	_put(stage, at, turn, parts)


## 梁から下がる、輪のつり燭台。at は梁の下の面、drop は鎖の長さ。
static func chandelier(stage: StageDef, at: Vector3, drop: float, radius := 1.2) -> void:
	var parts: Array[Array] = [["iron", Vector3(0, -drop * 0.5, 0), Vector3(0.08, drop, 0.08)]]
	for turn: float in [0.0, PI * 0.5]:
		var bar := (
			Vector3(radius * 2.0, 0.08, 0.08) if turn == 0.0 else Vector3(0.08, 0.08, radius * 2.0)
		)
		parts.append(["iron", Vector3(0, -drop, 0), bar])
	_put(stage, at, Basis.IDENTITY, parts)
	for i in 8:
		var spin := Basis(Vector3.UP, i * PI * 0.25)
		var rim: Array[Array] = [
			["iron", Vector3(0, -drop, radius * 0.96), Vector3(radius * 0.84, 0.14, 0.1)],
			["wax", Vector3(0, -drop + 0.24, radius * 0.96), Vector3(0.13, 0.34, 0.13)],
			["flame", Vector3(0, -drop + 0.53, radius * 0.96), Vector3(0.15, 0.28, 0.15)],
		]
		_put(stage, at, spin, rim)


## ステンドグラス。at は下の辺の真ん中（壁の面の上）。後ろは石の壁のまま（通り抜けられない）。
static func glass(stage: StageDef, at: Vector3, out: Vector3, size: Vector2) -> void:
	var turn := Basis(Vector3.UP.cross(out), Vector3.UP, out)
	var parts: Array[Array] = [
		["iron", Vector3(0, size.y * 0.5, 0.02), Vector3(size.x, size.y, 0.06)]
	]
	var columns := maxi(2, roundi(size.x * 1.5))
	var rows := roundi(size.y * 1.5)
	var pane := Vector2((size.x - 0.12) / columns, (size.y - 0.12) / rows)
	for x in columns:
		for y in rows:
			# 左右対称の菱形の模様
			var side := absi(2 * x - columns + 1)
			var ring := (side + absi(2 * y - rows + 1)) / 2
			var key := ["glass_c", "glass_b", "glass_a", "glass_a", "glass_d"][ring % 5] as String
			var middle := Vector3(
				(x + 0.5) * pane.x - (size.x - 0.12) * 0.5, (y + 0.5) * pane.y + 0.06, 0.05
			)
			parts.append([key, middle, Vector3(pane.x - 0.07, pane.y - 0.07, 0.05)])
	_put(stage, at, turn, parts)


static func _put(stage: StageDef, at: Vector3, turn: Basis, parts: Array[Array]) -> void:
	for part in parts:
		var where := Transform3D(
			turn.scaled_local(part[2] as Vector3), at + turn * (part[1] as Vector3)
		)
		stage.spatial_landmarks.append([part[0], where])


## 厚さ 3 の壁の、内（と外）の面に 1 マス彫りこんだステンドグラスの窓。low と high は壁の内側の面のマス、
## out は部屋の向き。真ん中の 1 マスは壁のまま残る。
func glass_window(
	stage: StageDef, low: Vector3i, high: Vector3i, out: Vector3i, outside := true
) -> void:
	var size := Vector2(
		high.z - low.z + 1 if out.x != 0 else high.x - low.x + 1, high.y - low.y + 1
	)
	for way: int in [1, -1] if outside else [1]:
		var into := -out * (0 if way == 1 else 2)
		carve(low.x + into.x, low.y, low.z + into.z, high.x + into.x, high.y, high.z + into.z)
		var face := (Vector3(low + into) + Vector3(high + into) + Vector3.ONE) * 0.5
		face -= Vector3(out) * 0.5 * way
		glass(stage, Vector3(face.x, low.y, face.z), Vector3(out) * way, size)
