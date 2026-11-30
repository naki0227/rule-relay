class_name LightColumn
extends MeshInstance3D
## 遠くからの目印の、柔らかい光の柱（巣の柱 WishMarker・目的の鐘の柱 BellBeam・広場の「つぎはここ」の柱
## OverworldPortal）。見た目は WishMarker.BEAM_SHADER（カメラから柱までの水平の距離で近くは消え、遠くははっきり）。
## カメラが柱の中かすぐそばにあるときは、柱を描かない（2026-11-30 本人の判断。報告書 F13）。シェーダーの近くの
## 薄め方（fade_near）だけに任せず、ここでも消して、画面が柱の色で埋まらないことを決まりにする。
## shown は「出すかどうか」（願いがかなった・鐘が鳴ったら false）。実際の visible は shown かつカメラが中にいないとき。

## 柱の半径にこれを足した水平の距離の内側に、カメラ（肩越しにずらした目の位置）があれば消す（柱の上下の
## 端からもこれだけ外まで）。
const CAMERA_CLEAR: float = 1.5

var shown: bool = true
## 柱の太いほう（下）の半径と、高さ（m）。
var radius: float = 0.5
var height: float = 16.0


## 柱を作る。tint の a が濃さ。screen_fade が 1 なら、近く〜中くらいのきょりで画面の真ん中と上の帯を薄くする
## （WishMarker と同じ。巣と鐘の柱）。
static func make(
	node_name: String,
	tint: Color,
	bottom_radius: float,
	top_radius: float,
	column_height: float,
	fade_near: float,
	fade_far: float,
	screen_fade: float = 0.0
) -> LightColumn:
	var column := LightColumn.new()
	column.name = node_name
	column.radius = bottom_radius
	column.height = column_height
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top_radius
	cylinder.bottom_radius = bottom_radius
	cylinder.height = column_height
	cylinder.cap_top = false
	cylinder.cap_bottom = false
	cylinder.radial_segments = 24
	column.mesh = cylinder
	var mat := ShaderMaterial.new()
	mat.shader = WishMarker.beam_shader()
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("fade_near", fade_near)
	mat.set_shader_parameter("fade_far", fade_far)
	mat.set_shader_parameter("height", column_height)
	mat.set_shader_parameter("screen_fade", screen_fade)
	if screen_fade > 0.0:
		mat.set_shader_parameter("center_fade_far", WishMarker.CENTER_FADE_FAR)
		mat.set_shader_parameter(
			"center_clear", Vector2(WishMarker.CENTER_CLEAR_INNER, WishMarker.CENTER_CLEAR_OUTER)
		)
		mat.set_shader_parameter(
			"top_clear", Vector2(WishMarker.TOP_CLEAR_INNER, WishMarker.TOP_CLEAR_OUTER)
		)
	column.material_override = mat
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return column


## カメラの目の位置（肩越しのずれ h_offset を含む）。
static func eye_of(cam: Camera3D) -> Vector3:
	return cam.global_position + cam.global_basis.x * cam.h_offset


## 目の位置 eye が、柱の中かすぐそば（CAMERA_CLEAR）にあるか。柱の原点は柱の真ん中の高さ（CylinderMesh）。
func contains_camera(eye: Vector3) -> bool:
	var center := global_position
	var flat := Vector2(eye.x - center.x, eye.z - center.z).length()
	var half := height * 0.5 + CAMERA_CLEAR
	return flat <= radius + CAMERA_CLEAR and absf(eye.y - center.y) <= half


## いまの shown とカメラの位置で、描くかを決める（毎フレーム。テストからも呼ぶ）。
func refresh(cam: Camera3D) -> void:
	visible = shown and not (cam != null and contains_camera(eye_of(cam)))


func _process(_delta: float) -> void:
	if is_inside_tree():
		refresh(get_viewport().get_camera_3d())
