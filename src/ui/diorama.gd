class_name Diorama
extends Node3D
## 画面（UI）の中の小さな箱庭（タイトル・ワールドの地図）の土台。ゲームと同じ地形のメッシュ（TerrainMesher）と
## モデルを使い、ゲームと同じ世界に見せる。当たり判定・台帳・セーブには触れない。


## マス（上面が y + 1 のセル）と、そのバイオームから、下がすぼまる浮き島の地形を置く。
func add_terrain(cells: Dictionary, style: BiomeStyle) -> MeshInstance3D:
	var ctx := TerrainMesher.Context.new()
	ctx.cells = cells
	ctx.style_at = func(_cell: Vector3i) -> BiomeStyle: return style
	var surface: Array[Vector3i] = []
	var base: Array[Vector3i] = []
	for cell: Vector3i in cells:
		surface.append(cell)
		var under := cell + Vector3i.DOWN
		if cells.has(under):
			continue
		ctx.foundation[under] = "rock"
		ctx.under_bottom[Vector2i(cell.x, cell.z)] = under.y
		base.append(under)
	ctx.under_depth = _rim_distance(ctx.under_bottom)
	var view := MeshInstance3D.new()
	view.name = "Terrain"
	view.mesh = TerrainMesher.build_chunk(ctx, [] as Array[Vector3i], surface, base)
	add_child(view)
	return view


func place(model_name: String, at: Vector3, factor: float = 1.0, yaw: float = 0.0) -> Node3D:
	var model := ModelLibrary.instantiate(model_name)
	model.position = at
	model.scale = Vector3.ONE * factor
	model.rotation.y = yaw
	add_child(model)
	return model


func add_sun(color: Color, energy: float, degrees: Vector3) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = degrees
	sun.light_color = color
	sun.light_energy = energy
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	return sun


## 島の縁からのマスの数（底のすぼまりの深さ。TerrainGrid と同じ数え方）。
static func _rim_distance(columns: Dictionary) -> Dictionary:
	var steps: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var depth := {}
	var queue: Array[Vector2i] = []
	for column: Vector2i in columns:
		if steps.any(func(d: Vector2i) -> bool: return not columns.has(column + d)):
			depth[column] = 1
			queue.append(column)
	var head := 0
	while head < queue.size():
		var column := queue[head]
		head += 1
		for d in steps:
			var next := column + d
			if columns.has(next) and not depth.has(next):
				depth[next] = int(depth[column]) + 1
				queue.append(next)
	return depth
