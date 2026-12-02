class_name TerrainCell
extends Node3D
## 照準が地形のセルに当たったときの「狙っているセル」の目印（付与先の代わり）。
## 能力を渡すと、GameWorld がこのセルを動くブロックにしてから渡す。entity_id は -1（まだ付与先ではない）。
## 地形はマスの目が見えない自然な形なので（docs/adr/0024）、狙ったセルは上面の枠と薄い塗りではっきり示す
## （側面は少し大きい箱の裏面＝反転ハル）。枠は上面の起伏（TerrainMesher.JITTER_UP）より上に浮かせる。

const TOP_LIFT: float = 0.07
const FRAME_WIDTH: float = 0.07

var entity_id: int = -1
var cell: Vector3i = Vector3i.ZERO

var _outline: MeshInstance3D
var _top: Node3D


func _ready() -> void:
	_outline = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 1.06
	_outline.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_FRONT
	mat.albedo_color = UiTheme.SUN
	_outline.material_override = mat
	_outline.visible = false
	add_child(_outline)
	_top = Node3D.new()
	_top.name = "TopFrame"
	_top.position.y = 0.5 + TOP_LIFT
	_top.visible = false
	add_child(_top)
	var frame := StandardMaterial3D.new()
	frame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	frame.albedo_color = UiTheme.SUN
	for i in 4:
		var bar := MeshInstance3D.new()
		var bar_mesh := BoxMesh.new()
		bar_mesh.size = Vector3(1.0 + FRAME_WIDTH, 0.03, FRAME_WIDTH)
		bar.mesh = bar_mesh
		bar.material_override = frame
		bar.rotation.y = PI * 0.5 * i
		bar.position = Basis(Vector3.UP, PI * 0.5 * i) * Vector3(0.0, 0.0, 0.5)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_top.add_child(bar)
	var fill := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	fill.mesh = plane
	var fill_material := StandardMaterial3D.new()
	fill_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fill_material.albedo_color = Color(UiTheme.SUN, 0.28)
	fill.material_override = fill_material
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_top.add_child(fill)


func point_at(new_cell: Vector3i) -> void:
	cell = new_cell
	global_position = Vector3(cell) + Vector3.ONE * 0.5


func set_highlight(on: bool) -> void:
	if _outline != null:
		_outline.visible = on
	if _top != null:
		_top.visible = on
