class_name LayoutTerrain
extends RefCounted
## 配置固有の棚を差し替える。下に残った旧地形で空中橋や水場を歩き抜けないようにする。
## 切り取る長方形と、その周囲の箱を重ねない。島マップのほか、長方形の氷や岩も扱う。


static func shelf(
	stage: StageDef, x0: int, z0: int, x1: int, z1: int, height: int, material := "rock"
) -> void:
	cut(stage, x0, z0, x1, z1)
	stage.terrain_boxes.append(
		[Vector3i(x0, mini(-1, height - 1), z0), Vector3i(x1, height - 1, z1), material]
	)


static func cut(stage: StageDef, x0: int, z0: int, x1: int, z1: int) -> void:
	assert(x0 <= x1 and z0 <= z1)
	var result: Array = []
	for box: Array in stage.terrain_boxes:
		var low: Vector3i = box[0]
		var high: Vector3i = box[1]
		if high.x < x0 or high.z < z0 or low.x > x1 or low.z > z1:
			result.append(box)
			continue
		if low.x < x0:
			result.append([low, Vector3i(x0 - 1, high.y, high.z), box[2]])
		if high.x > x1:
			result.append([Vector3i(x1 + 1, low.y, low.z), high, box[2]])
		low.x = maxi(low.x, x0)
		high.x = mini(high.x, x1)
		if low.z < z0:
			result.append([low, Vector3i(high.x, high.y, z0 - 1), box[2]])
		if high.z > z1:
			result.append([Vector3i(low.x, low.y, z1 + 1), high, box[2]])
	stage.terrain_boxes = result
	for i in range(stage.fixed_cells.size() - 1, -1, -1):
		var cell := stage.fixed_cells[i]
		if cell.x >= x0 and cell.x <= x1 and cell.z >= z0 and cell.z <= z1:
			stage.fixed_cells.remove_at(i)
