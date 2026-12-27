class_name VolcanoKit
extends MazeKit
## 火の山（W7）の立体迷路の地形の道具。山すその崩れた斜面・水ぎわの岩・溶岩の流れと滝。


## 箱 box（西・北・東・南の端のマス）の外側に、外ほど低い崩れた斜面を付ける（幅 width。内側の高さ high、外の裾 low、いちばん下 base）。
## 輪かくを四角い箱に見せない。もう地形のある所は触らない。south = false なら南の側には付けない。
func skirt(box: Vector4i, width: int, high: int, low: int, base := -4, south := true) -> void:
	var x0 := box.x
	var z0 := box.y
	var x1 := box.z
	var z1 := box.w
	var grain := 3
	for x in range(x0 - width, x1 + width + 1):
		for z in range(z0 - width, z1 + (width if south else 0) + 1):
			var out := maxi(maxi(x0 - x, x - x1), maxi(z0 - z, z - z1))
			if out <= 0:
				continue
			var gx := floori(float(x) / grain)
			var gz := floori(float(z) / grain)
			var rough := float(posmod(gx * 7919 + gz * 5167 + gx * gz * 31, 97)) / 97.0
			var share := float(out) / width + (rough - 0.5) * 0.7
			if share > 0.95:
				continue
			var top := roundi(lerpf(float(high), float(low), clampf(share, 0.0, 1.0)))
			for y in range(base, top):
				if not _cells.has(Vector3i(x, y, z)):
					fill(x, y, z, x, y, z)


## 平面の範囲（両端を含む）にある地形のマス。
func cells_in(x0: int, z0: int, x1: int, z1: int) -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	for cell: Vector3i in _cells.keys():
		if cell.x >= x0 and cell.x <= x1 and cell.z >= z0 and cell.z <= z1:
			found.append(cell)
	return found


## 溶岩の滝。lip は落ち口（縁の外の面の座標と、流れの面の高さ）。
static func lava_fall(
	stage: StageDef, lip: Vector3, width: float, bottom: float, direction: Vector3i, run := 0.0
) -> void:
	stage.nature.add_fall(lip, width, bottom, direction, run, &"lava")
