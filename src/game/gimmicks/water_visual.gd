class_name WaterVisual
extends Node3D
## 水の見た目: 水面（透ける空色・つやのある板。ゆっくり上下する）と、底へ向かって濃くなる水の柱、
## 流れがあれば水面を流れる泡（CPUParticles3D）。当たり判定は持たない（水は物理の床ではない）。

## 水の柱の深さ（m）。底なしなので、下の方は暗くして見えなくする。
const DEPTH: float = 3.0
## 色（art/scripts/palette.py の SKY・SKY_DEEP・CREAM と同じ系統）。ワールドのバイオームがあれば、その水の色
## （BiomeStyle.water・water_deep。docs/adr/0026）。海（島の下が水）のワールドは、浅い砂の底が透ける青緑にする。
const WATER := Color("#8cc4e8")
const WATER_DEEP := Color("#4f8fc0")
const FOAM := Color("#fff3df")
## 浅瀬の砂の底の深さ（m。水面から）
const SHALLOW_DEPTH := 0.45
const DEADLY_SHADER := preload("res://src/game/gimmicks/deadly_liquid.gdshader")
## 溶岩は黒い皮と金色の割れ目（禁止の赤・選択のだいだいの一色塗りにしない）、毒は紫の沼と黄緑の泡、凍える水は紺に白い薄氷のひび。
const DEADLY := {
	&"lava":
	{"crust": Color("#3a2430"), "glow": Color("#ffc23d"), "edge": Color("#e2562b"), "heat": 1.7},
	&"poison":
	{
		"crust": Color("#6a3f97"),
		"glow": Color("#c8f06a"),
		"edge": Color("#8f5cc4"),
		"heat": 0.35,
		"bubbles": 1.0
	},
	&"icewater":
	{"crust": Color("#123f78"), "glow": Color("#d9f6ff"), "edge": Color("#4fb4e6"), "heat": 0.45},
}

var spec: NatureLayout.WaterSpec
var surface: MeshInstance3D
var foam: CPUParticles3D
## 使った水の色（テスト・見比べ用）
var water_color: Color = WATER
var _time: float = 0.0
var _rest_y: float = 0.0


func setup(p_spec: NatureLayout.WaterSpec) -> void:
	spec = p_spec
	name = "Water"


func _ready() -> void:
	if spec.is_deadly():
		_build_deadly()
		return
	var lo := Vector3(spec.min_cell)
	var size := Vector3(spec.max_cell - spec.min_cell + Vector3i.ONE)
	var top := spec.surface_y()
	var style := _biome_style(lo + size * 0.5)
	water_color = style.water if style != null else WATER
	var deep := style.water_deep if style != null else WATER_DEEP
	var shallows := style != null and style.below == &"water"
	surface = MeshInstance3D.new()
	surface.name = "Surface"
	var plane := PlaneMesh.new()
	plane.size = Vector2(size.x, size.z)
	surface.mesh = plane
	surface.material_override = _material(Color(water_color, 0.5 if shallows else 0.62), 0.08)
	surface.position = Vector3(lo.x + size.x * 0.5, top, lo.z + size.z * 0.5)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rest_y = top
	add_child(surface)
	var body := MeshInstance3D.new()
	body.name = "Body"
	var box := BoxMesh.new()
	box.size = Vector3(size.x - 0.02, DEPTH, size.z - 0.02)
	body.mesh = box
	body.material_override = _material(Color(deep, 0.7), 0.4)
	body.position = surface.position - Vector3(0.0, DEPTH * 0.5 + 0.02, 0.0)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	if shallows:
		# 浅瀬: 水面の少し下に明るい砂の底を見せる（南の島の浅い海の青緑）
		var floor_view := MeshInstance3D.new()
		floor_view.name = "Shallows"
		var sand := PlaneMesh.new()
		sand.size = Vector2(size.x - 0.04, size.z - 0.04)
		floor_view.mesh = sand
		var m := StandardMaterial3D.new()
		m.albedo_color = style.top_light.lerp(water_color, 0.35)
		m.roughness = 0.9
		floor_view.material_override = m
		floor_view.position = surface.position - Vector3(0.0, SHALLOW_DEPTH, 0.0)
		floor_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(floor_view)
	if spec.current != Vector3i.ZERO:
		_add_foam(size)


## 毒の沼・溶岩: 不透明の面。光る割れ目（溶岩）・泡の輪（毒）がゆっくり流れる。水と見間違えない色にする。
func _build_deadly() -> void:
	var lo := Vector3(spec.min_cell)
	var size := Vector3(spec.max_cell - spec.min_cell + Vector3i.ONE)
	var mat := deadly_material(spec.liquid)
	mat.set_shader_parameter("flow", Vector2(spec.current.x, spec.current.z) * 0.35)
	water_color = DEADLY[spec.liquid]["crust"] as Color
	surface = MeshInstance3D.new()
	surface.name = "Surface"
	var box := BoxMesh.new()
	box.size = Vector3(
		size.x - 0.02, minf(size.y, DEPTH) - NatureTuning.WATER_FREEBOARD, size.z - 0.02
	)
	surface.mesh = box
	surface.material_override = mat
	surface.position = Vector3(
		lo.x + size.x * 0.5, spec.surface_y() - box.size.y * 0.5, lo.z + size.z * 0.5
	)
	_rest_y = surface.position.y
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)


## 置かれた島のバイオーム（ステージはそのワールド、広場は場所の地方）。島の外なら null（いつもの水の色）。
func _biome_style(center: Vector3) -> BiomeStyle:
	var stage := get_parent() as StageWorld
	if stage == null or stage.def == null:
		return null
	if stage.def.overworld != null:
		return Biome.style(Biome.for_hub_position(center))
	return Biome.style_for_stage(stage.def.stage_id)


func _process(delta: float) -> void:
	_time += delta
	surface.position.y = _rest_y + sin(_time * 1.3) * 0.015


func _add_foam(size: Vector3) -> void:
	foam = CPUParticles3D.new()
	foam.name = "Foam"
	var bit := SphereMesh.new()
	bit.radius = 0.06
	bit.height = 0.03
	# 直径 12 cm の泡なので粗い球で足りる（既定の 64×32 分割だと 1 粒 約 4,000 三角形で、泡が 80 粒 × 川の
	# 区切りの数だけ並ぶ 7-6 では、1 コマに 100 万を超える三角形を描いていた。2026-11-24 の性能の測定）
	bit.radial_segments = 8
	bit.rings = 4
	bit.material = _material(Color(FOAM, 0.9), 0.6)
	foam.mesh = bit
	foam.position = surface.position + Vector3(0.0, 0.02, 0.0)
	foam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	foam.emission_box_extents = Vector3(size.x * 0.5, 0.0, size.z * 0.5)
	foam.direction = Vector3(spec.current)
	foam.spread = 4.0
	foam.gravity = Vector3.ZERO
	foam.initial_velocity_min = spec.current_speed * 0.9
	foam.initial_velocity_max = spec.current_speed * 1.1
	foam.lifetime = maxf(absf(size.dot(Vector3(spec.current).abs())) / spec.current_speed, 0.5)
	foam.amount = clampi(int(size.x * size.z), 8, 80)
	foam.scale_amount_min = 0.6
	foam.scale_amount_max = 1.4
	foam.local_coords = false
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # 水面の泡の影は見えない
	add_child(foam)


static func deadly_material(liquid: StringName) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = DEADLY_SHADER
	for key: String in DEADLY[liquid]:
		mat.set_shader_parameter(key, DEADLY[liquid][key])
	return mat


static func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = roughness
	mat.metallic_specular = 0.7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.rim_enabled = true
	mat.rim = 0.4
	return mat
