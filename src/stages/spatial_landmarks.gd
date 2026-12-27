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


## 城の壁に掛けた藍の幕（金の縁と菱形）。at は幕の上の端の真ん中（壁の面の上）、out は壁の向き。
static func cloth(stage: StageDef, at: Vector3, out: Vector3, size := Vector2(1.6, 4.0)) -> void:
	var side := Vector3.UP.cross(out)
	var turn := Basis(side, Vector3.UP, out)
	var parts: Array[Array] = [
		["cloth", Vector3(0, -size.y * 0.5, 0.06), Vector3(size.x, size.y, 0.06), 0.0],
		["cloth_gold", Vector3(0, -0.06, 0.09), Vector3(size.x + 0.3, 0.14, 0.14), 0.0],
		["cloth_gold", Vector3(0, -size.y + 0.12, 0.07), Vector3(size.x, 0.2, 0.07), 0.0],
		["cloth_gold", Vector3(0, -size.y * 0.45, 0.07), Vector3(0.6, 0.6, 0.07), PI * 0.25],
	]
	for part in parts:
		var basis := turn * Basis(Vector3.BACK, part[3] as float)
		stage.spatial_landmarks.append(
			[part[0], Transform3D(basis.scaled_local(part[2]), at + turn * (part[1] as Vector3))]
		)


## 天井から下がるつらら。at は付け根、length は長さ。
static func icicle(stage: StageDef, at: Vector3, length: float) -> void:
	model(
		stage,
		"icicle",
		at - Vector3.UP * length * 0.5,
		Vector3(length * 0.22, length, length * 0.22)
	)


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
	var modelled := ResourceLoader.exists("res://assets/models/%s.glb" % key)
	if modelled and ModelLibrary.parts(key).is_empty():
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
	if key.begins_with("pane"):
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		"blossom_a":
			return _blossom(Color("#f7a9c8"))
		"blossom_b":
			return _blossom(Color("#fff3f7"))
		"blossom_c":
			return _blossom(Color("#c9a4ee"))
		"cloth":
			return _box(Color("#2c4a94"))
		"cloth_gold":
			return _box(Color("#d9ab4e"))
		"iron":
			return _box(Color("#33343f"))
		"wax":
			return _box(Color("#f3e8cf"))
		"flame":
			return _shine(SphereMesh.new(), Color("#ffb648"), 2.2)
		"glass_a":
			return _shine(BoxMesh.new(), Color("#2f6fd0"), 0.75)
		"glass_b":
			return _shine(BoxMesh.new(), Color("#d2455a"), 0.75)
		"glass_c":
			return _shine(BoxMesh.new(), Color("#efb743"), 0.85)
		"glass_d":
			return _shine(BoxMesh.new(), Color("#48a98c"), 0.7)
		"glow_a":
			return _shine(SphereMesh.new(), Color("#7df0e0"), 1.5)
		"glow_b":
			return _shine(SphereMesh.new(), Color("#ff9ad2"), 1.3)
		"glow_c":
			return _shine(SphereMesh.new(), Color("#d8f48a"), 1.3)
		"halo":
			return _halo()
		"frame":
			return _box(Color("#f4f1e2"))
		"frame_green":
			return _box(Color("#2f7d62"))
		"pane_clear":
			return _pane(Color(0.8, 0.97, 0.9, 0.07))
		"pane":
			return _pane(Color(0.72, 0.95, 0.88, 0.2))
		"giant_leaf":
			var blade := SphereMesh.new()
			blade.radius = 0.5
			blade.height = 1.0
			blade.radial_segments = 8
			blade.rings = 4
			blade.material = (_box(Color("#4f9a4a")) as BoxMesh).material
			return blade
		"pane_night":
			return _pane(Color(0.42, 0.55, 0.95, 0.2))
		"icicle":
			var ice := CylinderMesh.new()
			ice.radial_segments = 7
			ice.rings = 1
			ice.top_radius = 0.5
			ice.bottom_radius = 0.02
			ice.height = 1.0
			var frost := StandardMaterial3D.new()
			frost.albedo_color = Color("#bfe6f7")
			frost.roughness = 0.2
			ice.material = frost
			return ice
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


## 生け垣に咲く花（丸い花びらを低い半球で見せる）。
static func _blossom(tint: Color) -> Mesh:
	var petals := SphereMesh.new()
	petals.radius = 0.5
	petals.height = 0.6
	petals.radial_segments = 7
	petals.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.9
	petals.material = material
	return petals


## 自分で光って見える物（炎・ステンドグラス）。まわりを照らす明かりは置かない。
static func _shine(mesh: PrimitiveMesh, tint: Color, energy: float) -> Mesh:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.35
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = energy
	mesh.material = material
	return mesh


## 燭台の後ろの壁に広がる、暖かい明かり（面に重ねて明るくするだけの板）。
static func _halo() -> Mesh:
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.68, 0.32, 0.34))
	fade.add_point(0.4, Color(1.0, 0.6, 0.27, 0.12))
	fade.set_color(fade.get_point_count() - 1, Color(1.0, 0.5, 0.2, 0.0))
	var spot := GradientTexture2D.new()
	spot.gradient = fade
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(1.0, 0.5)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = spot
	var plate := QuadMesh.new()
	plate.material = material
	return plate


## 温室のおおいのガラス。向こうの空が透ける（Glasshouse が並べる）。
static func _pane(tint: Color) -> Mesh:
	var box := BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.12
	material.metallic_specular = 0.8
	box.material = material
	return box


static func _box(tint: Color) -> Mesh:
	var box := BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.9
	box.material = material
	return box
