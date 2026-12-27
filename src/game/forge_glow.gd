class_name ForgeGlow
extends RefCounted
## 炉の火（地形の種類 "ember"）を光らせる。見た目だけで、当たり判定・灯りの節は増やさない
## （外に出ている面の少し外へ、光る面を 1 枚のメッシュで重ねる）。BiomeScenery が呼ぶ。

const KIND := "ember"
const HOT := Color("#ffc25c")
const DEEP := Color("#d95a26")
const LIFT := 0.04
const ENERGY := 1.1


static func build(sc: BiomeScenery, grid: TerrainGrid) -> void:
	if grid == null:
		return
	var st := BiomeSky.surface()
	var any := false
	for cell: Vector3i in grid.cells:
		if grid.cells[cell] != KIND:
			continue
		for n: Vector3i in TerrainMesher.NORMALS:
			if not grid.has_cell(cell + n):
				_face(st, Vector3(cell) + Vector3.ONE * 0.5, Vector3(n))
				any = true
	if any:
		sc._commit(st, "ForgeGlow", _material())


## まんなかほど明るい、炭火の面。
static func _face(st: SurfaceTool, middle: Vector3, n: Vector3) -> void:
	var u := Vector3.RIGHT if absf(n.y) > 0.5 else n.cross(Vector3.UP)
	var v := n.cross(u)
	var at := middle + n * (0.5 + LIFT)
	var corners: Array[Vector3] = [
		at - (u + v) * 0.5, at + (u - v) * 0.5, at + (u + v) * 0.5, at + (v - u) * 0.5
	]
	for i in 4:
		BiomeSky.tri(st, at, corners[i], corners[(i + 1) % 4], HOT, DEEP, DEEP, n)


static func _material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = Color(ENERGY, ENERGY, ENERGY)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
