class_name SpatialRamps
extends RefCounted
## Flush 2 m escape inclines between adjacent working elevations. They do not
## change the ability grid or add a new way over a controlled canyon.


static func build(parent: Node3D, ramps: Array[Array]) -> void:
	for ramp in ramps:
		_add_ramp(parent, ramp[0], ramp[1])


static func _add_ramp(parent: Node3D, cell: Vector3i, axis: Vector2i) -> void:
	var forward := Vector3(axis.x, 0, axis.y)
	var left := Vector3(-axis.y, 0, axis.x) * 0.47
	var start := Vector3(cell) + Vector3(0.5, -0.04, 0.5) - forward * 0.5
	var end := start + forward * 2.0
	var points := PackedVector3Array(
		[
			start + left,
			start - left,
			end + left,
			end - left,
			end + left + Vector3.UP * 1.04,
			end - left + Vector3.UP * 1.04
		]
	)
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	var body := StaticBody3D.new()
	body.collision_layer = Tuning.LAYER_TERRAIN
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = hull
	body.add_child(shape)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices := PackedInt32Array(
		[0, 1, 5, 0, 5, 4, 0, 4, 2, 1, 3, 5, 2, 4, 5, 2, 5, 3, 0, 2, 1, 1, 2, 3]
	)
	for i in indices:
		mesh.add_vertex(points[i])
	mesh.generate_normals()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#9b8263")
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var view := MeshInstance3D.new()
	view.mesh = mesh.commit()
	view.material_override = material
	body.add_child(view)
	parent.add_child(body)
