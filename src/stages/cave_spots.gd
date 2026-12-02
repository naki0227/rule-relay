class_name CaveSpots
extends RefCounted
## ステージから広場へ戻ったときに立つ場所を、洞くつごとに決める（純粋な計算。Overworld.build が呼ぶ。
## docs/adr/0020・0027）。もとはポータルの前の立ち位置の計算（PortalSpots）で、門を洞くつの口に置き換えた。
##
## - 4 人分の足もとが全部、口と同じ高さの地面（窪み・谷・段ではない）で、壁・ブロックにかからず、
##   どのくぼみ（体の半径ぶん広げた箱）の外。足もとのまわり（RIM）も同じ地面（縁で落ちない）
## - 探す順: 口の正面の先 → 斜め前 → 横。きょりは近い順。並びは出現地点と同じ 1 m おきの横一列、
##   狭ければ 2 列（2 人ずつ）。先（LOOKAHEAD）にも地面がある向きを先に選ぶ（崖の縁に向かって立たない）
## - 並ぶ向き（return_yaw）は「口から立ち位置への向き」＝口に背を向けて外
## - 体と視点の向き（return_view_yaw）: 三人称のカメラは人の DISTANCE（5.5 m）後ろにあるので、まっすぐ外を
##   向くとカメラが口の中・山の中に入る。並ぶ向きから斜めに回して、どの人のカメラも口から CAMERA_CLEAR 以上離れ、
##   山（高い地形）の上にも無く、カメラから人への視線も口から SIGHT_CLEAR 以上離れる向きにする。口は人の横に
##   見える（「いまこの洞くつから出てきた」）
## 建物・住む生き物・置物は見ない（立ち位置が決まってから、置物をそこから離して置く。HubClearance）。
## - 次の洞くつへ向ける（2026-11-23 本人の判断「次のポータルに向ける」を洞くつに読み替えた。face_next）:
##   次に遊ぶとよいステージの洞くつ（OverworldLayout.recommended）が画面に入る向きを、上と同じカメラの条件の
##   中で選び直す。戻った洞くつも画面に入る向きを先に選び、両方は無理なら次の洞くつを見せる方を選ぶ

## 口の正面からの角度（ラジアン。前から順に試す。口の後ろは山なので横まで）
const TURNS: Array[float] = [0.0, PI / 6.0, -PI / 6.0, PI / 3.0, -PI / 3.0, PI / 2.0, -PI / 2.0]
## 口からのきょり
const DISTANCES: Array[float] = [4.0, 4.5, 5.0, 3.5, 6.0, 7.0, 8.0, 9.0, 10.0]
## 並び: [横のずれ, 奥へのずれ] × 4 人（1 列・2 列）
const FORMATIONS: Array = [
	[[-1.5, 0.0], [-0.5, 0.0], [0.5, 0.0], [1.5, 0.0]],
	[[-0.5, 0.0], [0.5, 0.0], [-0.5, 1.0], [0.5, 1.0]],
]
## 戻った人の体（カプセルの半径 0.3）がくぼみにかからないよう、箱をこれだけ広げて調べる。
const CLEARANCE := 0.45
## 足もとのまわりも地面か調べる幅（体の半径より少し大きく）。
const RIM := 0.35
## 立ち位置の先にも地面がほしいきょり（広場の側を向くため）。
const LOOKAHEAD := 3.0
## 体と視点を並ぶ向きから回す角度（ラジアン。前から順に試す。0 は口から十分遠いときだけ通る）
const VIEW_TURNS: Array[float] = [
	0.0,
	PI / 3.0,
	-PI / 3.0,
	PI * 0.4,
	-PI * 0.4,
	PI / 2.0,
	-PI / 2.0,
	PI / 4.0,
	-PI / 4.0,
]
## カメラの中心（頭の高さ）から人の後ろへの水平のきょり（CameraRig.DISTANCE と既定の見下ろし 20 度）
const CAMERA_BACK := CameraRig.DISTANCE * 0.94
## カメラと口の面の真ん中の水平のきょり（口の幅の半分 ＋ ゆとり。前の門と同じ値）
const CAMERA_CLEAR := 5.5
## カメラから人への視線と、口の真ん中の水平のきょり（口が手前を横切らない）
const SIGHT_CLEAR := 2.5
## 口が画面に入っているとみなす、視線と口への向きの角度（横の視野の半分より少し内側）
const VISIBLE_ANGLE := deg_to_rad(45.0)
## カメラと比べる口を、探している口からこのきょりの中に絞る（立ち位置 10 m ＋カメラ 5.2 m ＋ゆとり）
const NEAR_GATES := 25.0

## 次の洞くつへ向ける向きの候補（次の口へのまっすぐな向きからのずれ。前から順に試す。どれも
## 次の口が VISIBLE_ANGLE の中に入る範囲）
const NEXT_TURNS: Array[float] = [
	0.0,
	deg_to_rad(12.0),
	deg_to_rad(-12.0),
	deg_to_rad(24.0),
	deg_to_rad(-24.0),
	deg_to_rad(34.0),
	deg_to_rad(-34.0),
]

## 同じ地形・同じ口の並びなら同じ答えなので覚えておく（広場は入るたびに作り直すため。探すのは数十ミリ秒かかる）。
static var _cache: Dictionary[int, Array] = {}
## face_next の答え（同じ地形・口の並び・次の洞くつなら同じ）。キー → 洞くつごとの向き（NAN は変えない）。
static var _next_cache: Dictionary[int, PackedFloat32Array] = {}

var _def: StageDef
var _field: HeightField
## 地面の上に地形（庭の壁・まぐさ・岩）かブロックがあるマス
var _blocked: Dictionary[Vector2i, bool] = {}
## くぼみの箱（CLEARANCE だけ広げた）
var _grown: Array[AABB] = []
## 洞くつの口の面の真ん中（全部）と、いま探している口の近くの口（カメラが近すぎないかを見る相手）
var _mouths: PackedVector3Array = PackedVector3Array()
var _near_gates: PackedVector3Array = PackedVector3Array()
## いま探している口で試した並び: (向き, きょり, 並び) の番号 → 立ち位置（立てなければ空）
var _tried: Dictionary = {}


static func place(def: StageDef, layout: OverworldLayout, field: HeightField) -> void:
	var key := _cache_key(def, layout)
	if not _cache.has(key):
		var finder := CaveSpots.new(def, layout, field)
		var results: Array = []
		for c in layout.caves:
			results.append(finder.find(c.position, c.facing))
		if _cache.size() > 16:
			_cache.clear()
		_cache[key] = results
	var cached := _cache[key]
	for i in layout.caves.size():
		var c := layout.caves[i]
		var found := cached[i] as Array
		c.returns = (found[0] as Array[Vector3]).duplicate()
		c.return_yaw = float(found[1])
		c.return_view_yaw = float(found[2])


## 戻ったときの体と視点の向き（return_view_yaw）を、次に遊ぶとよい洞くつが画面に入る向きに選び直す
## （2026-11-23 本人の判断）。place の後に呼ぶ。次の洞くつが無い・戻った洞くつが次の洞くつなら変えない。
static func face_next(def: StageDef, layout: OverworldLayout, field: HeightField) -> void:
	var next := layout.recommended()
	if next == null:
		return
	var key := [_cache_key(def, layout), next.world_id].hash()
	if not _next_cache.has(key):
		var finder := CaveSpots.new(def, layout, field)
		var yaws := PackedFloat32Array()
		for c in layout.caves:
			var yaw := NAN
			if c != next and c.returns.size() == StageDef.MAX_PLAYERS:
				yaw = finder.view_toward(c.position, c.returns, c.return_yaw, next.position)
			yaws.append(yaw)
		if _next_cache.size() > 32:
			_next_cache.clear()
		_next_cache[key] = yaws
	var found := _next_cache[key]
	for i in layout.caves.size():
		if not is_nan(found[i]):
			layout.caves[i].return_view_yaw = found[i]


## 戻った口（mouth）の前の立ち位置 spots から、target（次の口）が画面に入り、カメラの条件
## （_clear_view の口と視線・山・カメラの下の壁）を満たす向き。戻った口も画面に入り、外（out_yaw の前半分）を
## 向く向きを先に選ぶ。無ければ NAN。
func view_toward(mouth: Vector3, spots: Array[Vector3], out_yaw: float, target: Vector3) -> float:
	_pick_near(mouth)
	var middle := Vector3.ZERO
	for spot in spots:
		middle += spot / float(spots.size())
	var toward := atan2(-(target.x - middle.x), -(target.z - middle.z))
	var out := Basis(Vector3.UP, out_yaw) * Vector3.FORWARD
	for both: bool in [true, false]:
		for turn in NEXT_TURNS:
			var yaw := toward + turn
			if not _shows(spots, yaw, target) or not _clear_view(mouth, spots, yaw, false):
				continue
			if not _no_wall_behind(spots, yaw):
				continue
			var look := Basis(Vector3.UP, yaw) * Vector3.FORWARD
			if both and (not _shows(spots, yaw, mouth) or out.dot(look) < 0.0):
				continue
			return yaw
	return NAN


## その向きで、どの人のカメラにも point が画面に入るか（視線と point への向きの角度が VISIBLE_ANGLE 以内）。
static func _shows(spots: Array[Vector3], yaw: float, point: Vector3) -> bool:
	var view := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	var flat := Vector2(view.x, view.z)
	for spot in spots:
		var cam := camera_point(spot, yaw)
		if absf(flat.angle_to(Vector2(point.x - cam.x, point.z - cam.z))) > VISIBLE_ANGLE:
			return false
	return true


## その向きで、どの人のカメラの下にも高い壁が無いか（ばねで人の前まで引き寄せられない）。
func _no_wall_behind(spots: Array[Vector3], yaw: float) -> bool:
	for spot in spots:
		var cam := camera_point(spot, yaw)
		if _field.top(floori(cam.x), floori(cam.z)) > roundi(spot.y) + 2:
			return false
	return true


static func _cache_key(def: StageDef, layout: OverworldLayout) -> int:
	var parts: Array = [def.terrain_boxes.hash()]
	for b in def.blocks:
		parts.append(b.cell)
	for c in layout.caves:
		parts.append(c.position)
		parts.append(c.facing)
	return parts.hash()


func _init(def: StageDef, layout: OverworldLayout, field: HeightField) -> void:
	_def = def
	_field = field
	for box: Array in def.terrain_boxes:
		var lo := box[0] as Vector3i
		var hi := box[1] as Vector3i
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var top := field.top(x, z)
				if hi.y >= top and lo.y <= top + 1:
					_blocked[Vector2i(x, z)] = true
	for b in def.blocks:
		_blocked[Vector2i(b.cell.x, b.cell.z)] = true
	for c in layout.caves:
		_grown.append(c.alcove.grow(CLEARANCE))
		_mouths.append(c.position)


## 探している口の近くの口（カメラが近すぎないかを見る相手）を選ぶ。
func _pick_near(at: Vector3) -> void:
	_near_gates = PackedVector3Array()
	for m in _mouths:
		if Vector2(m.x - at.x, m.z - at.z).length() < NEAR_GATES:
			_near_gates.append(m)


## [立ち位置 4 つ（見つからなければ空）, 並ぶ向き, 体と視点の向き]。
## 試す順: 先に地面があり、カメラが口と山に入らず口が見える → 口が見えなくてもよい → 先に地面が無くてもよい
## → （それでも無ければ）カメラを見ない。どれも、前の向きから・きょりの近い順。
func find(at: Vector3, facing: float) -> Array:
	_pick_near(at)
	_tried = {}
	for need_view: bool in [true, false]:
		for strict: bool in [true, false]:
			var found := _search(at, facing, need_view, strict)
			if not found.is_empty():
				return found
	for key: Vector3i in _tried:
		var spots := _tried[key] as Array[Vector3]
		if not spots.is_empty():
			var yaw := facing + TURNS[key.x]
			return [spots, yaw, yaw + PI / 2.0]
	var none: Array[Vector3] = []
	return [none, facing, facing]


## 前の向きから・きょりの近い順に並びを試し、カメラの条件に合う最初のものを返す（無ければ空）。
## 立てるかどうかは一度だけ調べて覚えておく（_tried）。
func _search(at: Vector3, facing: float, need_view: bool, strict: bool) -> Array:
	for t in TURNS.size():
		var yaw := facing + TURNS[t]
		var basis := Basis(Vector3.UP, yaw)
		var ahead := basis * Vector3.FORWARD
		var side := basis * Vector3.RIGHT
		for d in DISTANCES.size():
			var dist := DISTANCES[d]
			if need_view and not _ground(at + ahead * (dist + LOOKAHEAD), at.y):
				continue
			for f in FORMATIONS.size():
				var key := Vector3i(t, d, f)
				if not _tried.has(key):
					_tried[key] = _try(at + ahead * dist, ahead, side, FORMATIONS[f] as Array)
				var spots := _tried[key] as Array[Vector3]
				if spots.is_empty():
					continue
				var view := _view_turn(at, spots, yaw, strict)
				if not is_nan(view):
					return [spots, yaw, view]
	return []


func _try(center: Vector3, ahead: Vector3, side: Vector3, formation: Array) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for slot: Array in formation:
		var spot := center + side * float(slot[0]) + ahead * float(slot[1])
		spot.y = center.y
		if not _standable(spot):
			return []
		spots.append(spot)
	return spots


## 立てるか: 足もととまわりが同じ高さの地面で、壁・ブロックにかからず、くぼみの外。
func _standable(spot: Vector3) -> bool:
	for box in _grown:
		if box.has_point(spot + Vector3(0.0, 0.1, 0.0)):
			return false
	for dx: float in [0.0, RIM, -RIM]:
		for dz: float in [0.0, RIM, -RIM]:
			if not _ground(spot + Vector3(dx, 0.0, dz), spot.y):
				return false
	return true


## 戻ったときの体と視点の向き（どの人のカメラも口と山に入り込まない向き。strict なら口が見える）。無ければ NAN。
func _view_turn(mouth: Vector3, spots: Array[Vector3], out_yaw: float, strict: bool) -> float:
	for turn in VIEW_TURNS:
		if _clear_view(mouth, spots, out_yaw + turn, strict):
			return out_yaw + turn
	return NAN


## その向きで、どの人のカメラも口から離れ、山（高い地形）の中に無いか（strict なら口が見えて、カメラの下に
## 高い壁も無い）。
func _clear_view(mouth: Vector3, spots: Array[Vector3], yaw: float, strict: bool) -> bool:
	var view := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	var center := Vector2(mouth.x, mouth.z)
	var flat := Vector2(view.x, view.z)
	for spot in spots:
		var at := Vector2(spot.x, spot.z)
		var cam := camera_point(spot, yaw)
		var cam2 := Vector2(cam.x, cam.z)
		if (
			Geometry2D.get_closest_point_to_segment(center, cam2, at).distance_to(center)
			< SIGHT_CLEAR
		):
			return false
		if _field.top(floori(cam.x), floori(cam.z)) > roundi(spot.y) + 2:
			return false
		if strict and absf(flat.angle_to(center - cam2)) > VISIBLE_ANGLE:
			return false
		for gate in _near_gates:
			if _too_close(cam, gate):
				return false
	return true


static func _too_close(cam: Vector3, gate: Vector3) -> bool:
	var gap := Vector2(cam.x - gate.x, cam.z - gate.z).length()
	return gap < CAMERA_CLEAR and absf(cam.y - gate.y) < 4.0


## カメラがどの洞くつの口からも CAMERA_CLEAR 以上離れているか（高さが近い口だけ見る）。
static func camera_clear_of_mouths(cam: Vector3, layout: OverworldLayout) -> bool:
	for c in layout.caves:
		if _too_close(cam, c.position):
			return false
	return true


## その人のカメラの場所（水平。高さは頭の高さ）。
static func camera_point(spot: Vector3, yaw: float) -> Vector3:
	var view := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	return spot + Vector3(0.0, 1.5, 0.0) - view * CAMERA_BACK


## その点の真下が高さ y の地面で、上に地形もブロックも無いか。
func _ground(point: Vector3, y: float) -> bool:
	var cell := Vector2i(floori(point.x), floori(point.z))
	return _field.top(cell.x, cell.y) == roundi(y) and not _blocked.has(cell)
