class_name HubLabels
extends Node
## 広場の立て札の文字（洞くつの「鐘の谷 3/6」と、地方の道の立て札）を、重ならないように出す
## （docs/adr/0025・0027。前は門の上の文字の決まり PortalLabels。2026-12-02 本人の画面で、となりの門の大きな名前が
## 何枚も重なって読めなかった）。
## - 近い文字は画面での大きさを止め、すぐそばでは薄くして消す（KeyLabel3D.fit）。FAR_FADE_FROM より遠い文字も
##   薄くして FAR_GONE_AT で消す（読めない小さな文字を広場に散らかさない）
## - それでも画面で重なる文字は、優先の低い方を隠す（洞くつの立て札 → 道の立て札、どちらもカメラに近い順）
## 見た目だけの決まりで、協力中もそれぞれの画面で決める（同期しない）。

## 重なりとみなすすき間（ピクセル）
const MARGIN := 4.0
## カメラからこのきょりより遠いと文字を薄くし、FAR_GONE_AT で消す
const FAR_FADE_FROM: float = 30.0
const FAR_GONE_AT: float = 40.0

## 洞くつの立て札（ワールドの id → 文字）と、道の立て札
var caves: Dictionary[String, KeyLabel3D] = {}
var signs: Array[KeyLabel3D] = []


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		update(cam)


## 文字の大きさと濃さを決めて、重なる文字を隠す（テストからも呼ぶ）。
func update(cam: Camera3D) -> void:
	var order: Array = []  # [優先, ラベル]
	for label: KeyLabel3D in caves.values():
		order.append([_fit(cam, label), label])
	for label in signs:
		order.append([500.0 + _fit(cam, label), label])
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


## 文字のきょりでの大きさと濃さ（近く・遠くで薄くする）。返り値はカメラからのきょり。
static func _fit(cam: Camera3D, label: KeyLabel3D) -> float:
	label.fit_to_camera = false
	var distance := cam.global_position.distance_to(label.global_position)
	label.fit(distance)
	var far := clampf((FAR_GONE_AT - distance) / (FAR_GONE_AT - FAR_FADE_FROM), 0.0, 1.0)
	label.modulate.a = minf(label.modulate.a, far)
	label.outline_modulate.a = 0.95 * label.modulate.a
	label.visible = label.modulate.a > 0.0
	label.sync_plate()
	return distance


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
