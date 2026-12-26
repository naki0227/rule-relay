class_name SpatialLandmarks
extends Node3D
## Landmarks authored by live layouts. Meshes have no invisible collision:
## the beds and walls underneath use the regular collidable terrain.

var _batches: Dictionary[String, Array] = {}


static func model(stage: StageDef, key: String, at: Vector3, size := Vector3.ONE) -> void:
	stage.spatial_landmarks.append([key, Transform3D(Basis.from_scale(size), at)])


static func corn_row(stage: StageDef, start: Vector3, step: Vector3, count: int) -> void:
	for i in count:
		var at := start + step * i
		var seed := absi(floori(at.x) * 17 + floori(at.z) * 31)
		var h := 1.55 + 0.07 * float(seed % 6)
		var angle := float(seed % 11) * 0.57
		var basis := Basis(Vector3.UP, angle)
		model(stage, "corn_stem", at + Vector3.UP * h * 0.48, Vector3(0.075, h, 0.075))
		var cob := Transform3D(
			basis.rotated(basis.x, 0.35).scaled_local(Vector3(0.14, 0.38, 0.14)),
			at + basis.z * 0.08 + Vector3.UP * h * 0.8
		)
		stage.spatial_landmarks.append(["corn_cob", cob])
		for j in 2:
			var side := -1.0 if j == 0 else 1.0
			var leaf := Transform3D(
				basis.rotated(basis.z, side * 0.86).scaled_local(Vector3(0.13, 0.69, 0.13)),
				at - basis.x * side * 0.22 + Vector3.UP * h * (0.43 + 0.22 * j)
			)
			stage.spatial_landmarks.append(["corn_leaf", leaf])


static func build(parent: Node3D, stage: StageDef) -> void:
	if stage.spatial_landmarks.is_empty():
		return
	var group := SpatialLandmarks.new()
	group.name = "SpatialLandmarks"
	for item: Array in stage.spatial_landmarks:
		var key: String = item[0]
		if not group._batches.has(key):
			group._batches[key] = []
		group._batches[key].append(item[1])
	for key: String in group._batches:
		group._add_batch(key, group._batches[key])
	parent.add_child(group)


func _add_batch(key: String, placements: Array) -> void:
	if not key.begins_with("corn_") and ModelLibrary.parts(key).is_empty():
		_add_moving(key, placements)
		return
	var mesh := _mesh(key)
	if mesh == null:
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = placements.size()
	for i in placements.size():
		batch.set_instance_transform(i, placements[i])
	var view := MultiMeshInstance3D.new()
	view.name = key
	view.multimesh = batch
	add_child(view)


## 羽根の回る風車のように、並べて描けないモデルはノードのまま置く。
func _add_moving(key: String, placements: Array) -> void:
	for at: Transform3D in placements:
		var view := ModelLibrary.instantiate(key)
		view.transform = at
		add_child(view)
		for node in view.find_children("*", "AnimationPlayer", true, false):
			var player := node as AnimationPlayer
			var clip := player.get_animation_list()[0]
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			player.play(clip)


static func _mesh(key: String) -> Mesh:
	var tint := Color.WHITE
	var taper := 0.0
	match key:
		"corn_stem":
			tint = Color("#6b8832")
			taper = 0.35
		"corn_root":  # 天井から垂れる木の根（同じ円柱を茶色で、下を細く使う）
			tint = Color("#7a5a3c")
			taper = 1.8
		"corn_cob":
			tint = Color("#e6bd4c")
			taper = 0.73
		"corn_leaf":
			tint = Color("#879c50")
			taper = 0.1
		_:
			return ModelLibrary.mesh(key)
	var plant := CylinderMesh.new()
	plant.radial_segments = 6
	plant.rings = 1
	plant.bottom_radius = 0.5
	plant.top_radius = taper
	plant.height = 1.0
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	plant.material = material
	return plant
