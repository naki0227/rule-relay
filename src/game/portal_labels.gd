class_name PortalLabels
extends Node
## 広場の門の上の文字と立て札の文字を、重ならないように出す（docs/adr/0025。2026-12-02 本人の画面で、
## となりの門の大きな名前が何枚も重なって読めなかった）。
## - 全部の文字（番号・名前・目安時間・クリア済み）を出すのは 1 つの門だけ: 自分が FOCUS_NEAR より近い門の
##   いちばん近いもの、無ければ照準の向き（AIM_ANGLE の中・AIM_REACH より近い）にいちばん近い門
## - ほかの門は番号だけ（OverworldPortal.LabelMode.SHORT）。遠い門は何も出さない（fit_label のきょり）
## - それでも画面で重なる文字は、優先の低い方を隠す（全部の文字の門 → 立て札 → カメラに近い番号の順）
## 見た目だけの決まりで、協力中もそれぞれの画面で決める（同期しない）。

const FOCUS_NEAR := 6.0
const AIM_ANGLE := deg_to_rad(12.0)
const AIM_REACH := 22.0
## 重なりとみなすすき間（ピクセル）
const MARGIN := 4.0

var portals: Array[OverworldPortal] = []
var signs: Array[KeyLabel3D] = []


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var world := get_parent().get_parent() as GameWorld
	var player := cam.global_position
	if world != null and world.player != null:
		player = world.player.global_position
	update(cam, player)


## 門の位置・自分の位置・カメラから、全部の文字を出す門の番号を選ぶ（無ければ -1）。
static func choose_focus(
	positions: PackedVector3Array, player: Vector3, eye: Vector3, forward: Vector3
) -> int:
	var best := -1
	var best_d := FOCUS_NEAR
	for i in positions.size():
		var d := Vector2(positions[i].x - player.x, positions[i].z - player.z).length()
		if d < best_d:
			best = i
			best_d = d
	if best >= 0:
		return best
	var best_angle := AIM_ANGLE
	for i in positions.size():
		var to := positions[i] + Vector3(0.0, 1.5, 0.0) - eye
		if to.length() > AIM_REACH:
			continue
		var angle := forward.angle_to(to)
		if angle < best_angle:
			best = i
			best_angle = angle
	return best


## 文字の出し方を決めて、重なる文字を隠す（テストからも呼ぶ）。
func update(cam: Camera3D, player: Vector3) -> void:
	var positions := PackedVector3Array()
	for portal in portals:
		positions.append(portal.global_position)
	var forward := -cam.global_basis.z
	var focus := choose_focus(positions, player, cam.global_position, forward)
	var order: Array = []  # [優先, ラベル]
	for i in portals.size():
		var portal := portals[i]
		portal.managed = true
		var mode := (
			OverworldPortal.LabelMode.FULL if i == focus else OverworldPortal.LabelMode.SHORT
		)
		portal.set_label_mode(mode)
		var distance := cam.global_position.distance_to(portal.label.global_position)
		portal.fit_label(distance)
		order.append([0.0 if i == focus else 1000.0 + distance, portal.label])
	for sign in signs:
		sign.fit_to_camera = false
		var distance := cam.global_position.distance_to(sign.global_position)
		sign.fit(distance)
		if distance > OverworldPortal.LABEL_FAR_GONE_AT:
			sign.visible = false
		order.append([500.0 + distance, sign])
	order.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var taken: Array[Rect2] = []
	for entry: Array in order:
		var label := entry[1] as Label3D
		if not label.visible:
			continue
		var rect := screen_rect(cam, label)
		if rect.size == Vector2.ZERO:
			continue
		var clash := false
		for other in taken:
			if other.grow(MARGIN).intersects(rect):
				clash = true
				break
		if clash:
			label.visible = false
		else:
			taken.append(rect)


## 文字が画面で占める長方形（カメラの後ろ・画面の外なら空）。看板（billboard）なのでカメラの向きの面で測る。
static func screen_rect(cam: Camera3D, label: Label3D) -> Rect2:
	var box := label.get_aabb()
	var center := label.global_position
	if cam.is_position_behind(center):
		return Rect2()
	var s := label.scale.x
	var right := cam.global_basis.x
	var up := cam.global_basis.y
	var points := PackedVector2Array()
	for corner: Vector2 in [
		Vector2(box.position.x, box.position.y),
		Vector2(box.end.x, box.position.y),
		Vector2(box.position.x, box.end.y),
		Vector2(box.end.x, box.end.y),
	]:
		points.append(cam.unproject_position(center + (right * corner.x + up * corner.y) * s))
	var rect := Rect2(points[0], Vector2.ZERO)
	for p in points:
		rect = rect.expand(p)
	if not rect.intersects(cam.get_viewport().get_visible_rect()):
		return Rect2()
	return rect
