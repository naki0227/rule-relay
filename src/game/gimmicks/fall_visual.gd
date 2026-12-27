class_name FallVisual
extends Node3D
## 滝・溶岩の滝の見た目（NatureLayout.FallSpec）。縁の手前の浅い流れ → 縁 → 垂れる幕 → 下のしぶき。
## 当たり判定は持たない。人も石も幕を通り抜けられるので、裏に洞くつを隠せる。

const SHADER := preload("res://src/game/gimmicks/fall_sheet.gdshader")
## 縁から外へふくらむ幅（m）。
const THROW := 0.35
## 溶岩は水よりねばるので、ゆっくり落ちる（m/秒）。
const PACE := {&"water": 5.0, &"lava": 0.9, &"poison": 0.8}
## 灯りを持つ溶岩の滝の幅（細い滝は岩の照り返しだけ。灯りの数を増やしすぎない）。
const GLOW_WIDTH := 4.0

var spec: NatureLayout.FallSpec
var sheet: MeshInstance3D


func setup(p_spec: NatureLayout.FallSpec) -> void:
	spec = p_spec
	name = "Fall"


func _ready() -> void:
	sheet = MeshInstance3D.new()
	sheet.name = "Sheet"
	sheet.mesh = _mesh()
	sheet.material_override = _material()
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	_add_spray()
	if spec.liquid == &"lava" and spec.width >= GLOW_WIDTH:
		_add_glow()


## 幕の断面（縁からの外向きの距離 x、高さ y）。手前の浅い流れから、弧を描いて落ちる。
func _profile() -> PackedVector2Array:
	var top := spec.lip.y
	return [
		Vector2(-spec.run, top),
		Vector2(0.0, top),
		Vector2(THROW * 0.55, top - 0.12),
		Vector2(THROW * 0.9, top - 0.5),
		Vector2(THROW, top - 1.2),
		Vector2(THROW, spec.bottom),
	]


func _mesh() -> ArrayMesh:
	var out := Vector3(spec.direction)
	var along := out.cross(Vector3.UP).normalized() * spec.width * 0.5
	var points := _profile()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var far := 0.0
	for i in points.size():
		var at := points[i]
		if i > 0:
			far += at.distance_to(points[i - 1])
		var ahead := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var normal := (out * -ahead.y + Vector3.UP * ahead.x).normalized()
		for side: float in [-1.0, 1.0]:
			verts.append(Vector3(spec.lip.x, at.y, spec.lip.z) + out * at.x + along * side)
			normals.append(normal)
			uvs.append(Vector2(spec.width * 0.5 * (side + 1.0), far))
		if i > 0:
			var k := i * 2
			indices.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("pace", PACE[spec.liquid])
	mat.set_shader_parameter("width", spec.width)
	if spec.liquid == &"water":
		var stage := get_parent() as StageWorld
		var style := Biome.style_for_stage(stage.def.stage_id) if stage != null else null
		mat.set_shader_parameter("body", style.water if style != null else WaterVisual.WATER)
		mat.set_shader_parameter("streak", Color("#f4fbff"))
		mat.set_shader_parameter("alpha", 0.72)
		return mat
	var look := WaterVisual.DEADLY[spec.liquid] as Dictionary
	mat.set_shader_parameter("body", look["edge"])
	mat.set_shader_parameter("streak", look["glow"])
	mat.set_shader_parameter("crust", look["crust"])
	mat.set_shader_parameter("crusted", 1.0)
	mat.set_shader_parameter("heat", float(look["heat"]) * 0.6)
	return mat


## 落ちた所のしぶき（水）・火の粉（溶岩）。
func _add_spray() -> void:
	var spray := CPUParticles3D.new()
	spray.name = "Spray"
	var bit := SphereMesh.new()
	bit.radius = 0.16 if spec.liquid == &"water" else 0.07
	bit.height = bit.radius * 2.0
	bit.radial_segments = 8
	bit.rings = 4
	var tint := StandardMaterial3D.new()
	tint.albedo_color = Color("#f4fbff") if spec.liquid == &"water" else Color("#ffc23d")
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bit.material = tint
	spray.mesh = bit
	var out := Vector3(spec.direction)
	spray.position = Vector3(spec.lip.x, spec.bottom + 0.05, spec.lip.z) + out * THROW
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	var along := out.cross(Vector3.UP).abs()
	spray.emission_box_extents = along * spec.width * 0.5 + out.abs() * 0.3
	spray.direction = (Vector3.UP * 2.0 + out).normalized()
	spray.spread = 35.0
	spray.gravity = Vector3(0.0, -6.0, 0.0)
	spray.initial_velocity_min = 1.0
	spray.initial_velocity_max = 2.6
	spray.lifetime = 0.8
	spray.amount = clampi(int(spec.width * 3.0), 6, 40)
	spray.scale_amount_min = 0.4
	spray.scale_amount_max = 1.2
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)


## 大きな溶岩の滝の照り返し（人・石・まわりの物を照らす。岩は VolcanoRock が自分で明るむ）。影は作らない。
func _add_glow() -> void:
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = Color("#ff8a3c")
	glow.light_energy = 2.2
	glow.omni_range = 11.0
	glow.shadow_enabled = false
	var drop := spec.lip.y - spec.bottom
	glow.position = (
		Vector3(spec.lip.x, spec.bottom + minf(drop * 0.4, 3.0), spec.lip.z)
		+ Vector3(spec.direction) * 2.0
	)
	add_child(glow)
