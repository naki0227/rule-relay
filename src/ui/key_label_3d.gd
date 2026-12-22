class_name KeyLabel3D
extends Label3D
## 操作のキーを含む3Dの看板（鐘・チェックポイント・入口・落ちている器）。
## 文は `{key:interact}` の目印を含む型（template）で持ち、割り当てを変えたとき・
## キーボードとパッドを切り替えたときに描き直す（島を作り直さなくても新しいキーが出る）。
## 文字の後ろに生成りの丸い札（画面の UI と同じ札。label_plate.gdshader）を敷く。前は文字のふちどりだけで、
## 明るい地形・空・木の前で読みにくく、景色から浮いていた。

## カメラからこのきょりより近いと、文字の画面での大きさをこのきょりのときのままにする。
const FULL_AT: float = 8.0
## カメラからこのきょりより近いと文字を薄くし、GONE_AT で消す。
const FADE_FROM: float = 3.5
const GONE_AT: float = 2.0
## 札の余白（m。文字の外へ広げる量。横・縦）
const PLATE_MARGIN := Vector2(0.11, 0.035)
const PLATE_SHADER := preload("res://assets/shaders/label_plate.gdshader")

static var _plate_mesh: QuadMesh
static var _plate_material: ShaderMaterial

## カメラが近いときに画面での大きさを止め、すぐそばでは薄くして消す（広場の立て札・名札・吹き出しで同じ決まり）。
## チェックポイントの「チェックポイント」が、台座のそばで画面の端からはみ出すほど大きくなり、照準の下の案内に
## 重なっていた（2026-11-22 の通し）。広場の立て札は HubLabels が決めるので切る。
var fit_to_camera: bool = true
## 台座を通り過ぎたときに看板が旅人や照準にかぶらないようにする。
var hide_near_player: GameWorld

var template: String = "":
	set(value):
		template = value
		render()

var _plate: MeshInstance3D


func _process(_delta: float) -> void:
	if not fit_to_camera or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		fit(cam.global_position.distance_to(global_position))
		if hide_near_player != null and hide_near_player.player != null:
			var offset := global_position - hide_near_player.player.global_position
			if absf(offset.y) < 3.0 and Vector2(offset.x, offset.z).length() < 3.0:
				visible = false


## カメラとのきょりに合わせて、大きさと濃さを決める（テストからも呼ぶ）。
func fit(distance: float) -> void:
	scale = Vector3.ONE * clampf(distance / FULL_AT, 0.05, 1.0)
	var alpha := clampf((distance - GONE_AT) / (FADE_FROM - GONE_AT), 0.0, 1.0)
	modulate.a = alpha
	outline_modulate.a = 0.95 * alpha
	visible = alpha > 0.0
	sync_plate()


## 札の濃さを文字に合わせる（大きさは親の文字と一緒に変わる）。
func sync_plate() -> void:
	if _plate != null:
		_plate.set_instance_shader_parameter(&"alpha", modulate.a)


## 文字の大きさに合わせて札を敷き直す。
func _fit_plate() -> void:
	if not is_inside_tree() or text.is_empty() or font == null:
		return
	if _plate == null:
		if _plate_mesh == null:
			_plate_mesh = QuadMesh.new()
			_plate_material = ShaderMaterial.new()
			_plate_material.shader = PLATE_SHADER
			_plate_material.render_priority = -2  # 文字のふちどり（-1）と文字（0）より先に描く
			_plate_mesh.material = _plate_material
		_plate = MeshInstance3D.new()
		_plate.name = "Plate"
		_plate.mesh = _plate_mesh
		_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_plate)
	# Label3D の get_aabb は次のコマまで古いままなので、書体から測る
	var measured := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var size := measured * pixel_size + PLATE_MARGIN * 2.0
	_plate.set_instance_shader_parameter(&"size", size)
	_plate.custom_aabb = AABB(Vector3(-size.x, -size.x, -size.x) * 0.5, Vector3.ONE * size.x)
	sync_plate()


func _enter_tree() -> void:
	if not InputMode.notifier.changed.is_connected(render):
		InputMode.notifier.changed.connect(render)
	render()


func _exit_tree() -> void:
	if InputMode.notifier.changed.is_connected(render):
		InputMode.notifier.changed.disconnect(render)


func render() -> void:
	text = InputMode.resolve(template)
	_fit_plate()
