class_name KeyLabel3D
extends Label3D
## 操作のキーを含む3Dの看板（鐘・チェックポイント・入口・落ちている器）。
## 文は `{key:interact}` の目印を含む型（template）で持ち、割り当てを変えたとき・
## キーボードとパッドを切り替えたときに描き直す（島を作り直さなくても新しいキーが出る）。

## カメラからこのきょりより近いと、文字の画面での大きさをこのきょりのときのままにする。
const FULL_AT: float = 8.0
## カメラからこのきょりより近いと文字を薄くし、GONE_AT で消す。
const FADE_FROM: float = 3.5
const GONE_AT: float = 2.0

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


func _enter_tree() -> void:
	if not InputMode.notifier.changed.is_connected(render):
		InputMode.notifier.changed.connect(render)
	render()


func _exit_tree() -> void:
	if InputMode.notifier.changed.is_connected(render):
		InputMode.notifier.changed.disconnect(render)


func render() -> void:
	text = InputMode.resolve(template)
