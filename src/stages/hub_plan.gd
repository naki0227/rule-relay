class_name HubPlan
extends RefCounted
## 広場（オーバーワールド）の地方の形と、その中の決まった場所（純粋なデータ。docs/adr/0025・0027）。
##
## - 地方（Region）はワールドごとに 1 つ。本編は楕円の島、寄り道は壁の庭（O1・O3）か小島（O2）の長方形
## - 真ん中の W1 は町（2026-12-02 本人「町みたいにしてくれたらいいのに」）。広場（plaza）に噴水、まわりに家と
##   店先（TOWN）。クリアで増える建物の区画（plots）も町に集める（寄り道の庭の 2 つだけは庭の中）
## - ワールドごとに、その地方の山・崖に洞くつが 1 つ（Cave。本人「山とかに穴が開いててそこ入るだけ」）。山は地形
##   （当たり判定のあるセル）で、口は山に掘った奥行き 3 m・高さ 3 m のくぼみ。くぼみの奥（trigger）に歩いて入ると、
##   そのワールドの地図が開く（ステージは地図で選ぶ。ポータルの門はやめた）
## - 道（paths）は、町の広場から橋・階段・洞くつ・仕掛けへの通り道。置物は道・洞くつの口・戻る場所から離して置く
##   （HubClearance）
## - region_of は、見た目を地方ごとに変える人（地形の色・草花）のための窓口
## 座標: 1 マス = 1 m、北 = -Z、角度は北 0・東 90（度）。


## 地方 1 つ分。
class Region:
	var id: String
	## 楕円の中心と半径（マス）。rect が空でなければ長方形の地方
	var center: Vector2
	var radius: Vector2
	var rect: Rect2i = Rect2i()
	var height: int = 0
	## 地方の広場の中心（橋・階段から入って最初に立つあたり。道の起点）
	var plaza: Vector2

	func is_rect() -> bool:
		return rect.size != Vector2i.ZERO

	## マスの中心が地方に入るか（Overworld._blob と同じ決まり）。
	func has_cell(x: int, z: int) -> bool:
		if is_rect():
			return rect.has_point(Vector2i(x, z))
		var dz := (z + 0.5 - center.y) / radius.y
		if dz * dz > 1.0:
			return false
		var half := radius.x * sqrt(1.0 - dz * dz)
		return x >= ceili(center.x - half - 0.5) and x <= floori(center.x + half - 0.5)


## ワールドの洞くつ 1 つ分（山と口）。
class Cave:
	var id: String
	## 山の楕円: [中心, 半径, 地方の高さからの高さ]。口のまわりの山（MOUNTAIN_MIN）と頂。山すその段は
	## hill_layers が足す
	var hills: Array = []
	## 口のいちばん外の列の、真ん中のマス
	var mouth: Vector2i
	## 口が開いている向き（外へ。(0, 1) は南）
	var out: Vector2i


## 洞くつの口の幅（マス。奇数）・奥行き・高さ（m）と、山の口のまわりの最低の高さ（地方の高さから）。
const MOUTH_WIDTH := 3
const MOUTH_DEPTH := 3
const MOUTH_HEIGHT := 3
const MOUNTAIN_MIN := 4
## 山すその段の数と、段ごとに広げる幅（m）
const TERRACES := 2
const TERRACE_STEP := 1.5
## 入ったら地図が開く場所: 口の面からこれより奥（m）。入り口の 1 m は、のぞいて戻れる余地
const TRIGGER_FROM := 1.0

## 建物の区画の大きさ（建物の足もとの円と、その前の生き物の庭）。区画には何も置かない。
const PLOT_RADIUS := 1.8
const YARD_AHEAD := 3.6
const YARD_RADIUS := 2.2
## 住む生き物の家（区画の前の庭に 3 匹ずつ 2 列。横と奥のずれ）
const HOME_SPREAD := 1.3
## 道の幅の半分（置物はここから離す）
const PATH_HALF := 1.5
## 町の広場の噴水のまわりの空き（道は噴水のまわりの輪から出る）
const PLAZA_RING := 3.4

## 地方の足し塗り（島の形のほかに、その地方に入る地面）: [地方, 長方形]。
const EXTRA_GROUND: Array = [
	["w1", Rect2i(8, -16, 10, 8)],  # 鐘の立つ地面（鐘の扉の前）
	["w3", Rect2i(70, -42, 5, 9)],  # 寄り道 O2 の小島へ跳ぶ浜（幅 5 の空の手前）
]

## 町（W1）のいつもある建物: [モデル, x, z]。正面は町の広場の噴水を向く。店先は飾り（入れない）。
## 町の広場から出る道（橋・階段・洞くつ・鐘・札の門・高台）のあいだに置く（HubClearance が確かめる）
const TOWN: Array = [
	["ow_fountain", 2.0, 4.0],
	["ow_stall", 8.5, 0.5],
	["ow_house", 7.0, -4.5],
	["ow_stall", -4.5, 11.5],
	["ow_house_moss", -6.5, 15.5],
	["ow_house_slate", 8.0, 12.5],
]

## クリアで建つ建物の区画: [ワールド, x, z, 正面の向き（北 0・東 90 の度。負なら町の広場・庭の真ん中を向く）]。
## 本編のワールドの区画は町に、寄り道の 2 つは庭の中。そのワールドの最後の枠のクリアで建つ（plot_slot）。
## 区画の前（正面の側）が、そのワールドから越してきた生き物の庭
const PLOTS: Array = [
	["w1", 13.0, 16.5, 0.0],
	["w2", 16.5, -5.0, -1.0],
	["w3", 19.0, 0.5, -1.0],
	["w4", -14.0, -5.0, -1.0],
	["w5", -11.5, 6.5, -1.0],
	["w6", 6.5, 18.0, 270.0],
	["w7", -2.0, 19.0, 0.0],
	["w8", -16.0, 9.5, 0.0],
	["o1", 21.5, -24.5, -1.0],
	["o3", -11.5, 19.5, 180.0],
]

static var _regions: Array[Region] = []
static var _caves: Array[Cave] = []


static func regions() -> Array[Region]:
	if _regions.is_empty():
		_regions = _build()
	return _regions


static func region(id: String) -> Region:
	for r in regions():
		if r.id == id:
			return r
	return null


## その場所の地方（ワールドの id）。橋・空の上は ""。庭・小島（寄り道）は本編の島より先に見る。
static func region_of(at: Vector3) -> String:
	var x := floori(at.x)
	var z := floori(at.z)
	for r in regions():
		if r.is_rect() and r.has_cell(x, z):
			return r.id
	for r in regions():
		if not r.is_rect() and r.has_cell(x, z):
			return r.id
	for extra: Array in EXTRA_GROUND:
		if (extra[1] as Rect2i).has_point(Vector2i(x, z)):
			return String(extra[0])
	return ""


# --- 洞くつ ------------------------------------------------------------------------


static func caves() -> Array[Cave]:
	if _caves.is_empty():
		_caves = _build_caves()
	return _caves


static func cave(id: String) -> Cave:
	for c in caves():
		if c.id == id:
			return c
	return null


## 山の段（[中心, 半径, 地方の高さからの高さ] の並び。低い段から）。口のまわりの山の楕円の両わきに、
## 1 m ずつ低くなる山すその段を TERRACES 段足す。段は横（口の面に沿う向き）にだけ広げる（口の前に出ない・奥へも
## 伸ばさない。奥へ伸ばすと、閉じた地方との谷の手前に高い足場ができる）。
static func hill_layers(c: Cave) -> Array:
	var result: Array = []
	var body: Array = c.hills[0]
	var across := Vector2(absf(float(c.out.y)), absf(float(c.out.x)))
	for k in range(TERRACES, 0, -1):
		result.append(
			[body[0] as Vector2, (body[1] as Vector2) + across * TERRACE_STEP * k, int(body[2]) - k]
		)
	result.append_array(c.hills)
	return result


## 口の横の向き（外を向いて右）。
static func side_of(c: Cave) -> Vector2i:
	return Vector2i(-c.out.y, c.out.x)


## 口のくぼみのマス（地方の高さまで掘る。上は MOUTH_HEIGHT の高さから岩の天井）。
static func mouth_cells(c: Cave) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var half := MOUTH_WIDTH / 2
	for d in MOUTH_DEPTH:
		for w in range(-half, half + 1):
			result.append(c.mouth - c.out * d + side_of(c) * w)
	return result


## 口のくぼみを囲む岩の壁のマス（両わきの列と奥の行。山の楕円の形によらず、ここは山の高さにする）。
static func collar_cells(c: Cave) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var half := MOUTH_WIDTH / 2
	for d in MOUTH_DEPTH + 1:
		for w in range(-half - 1, half + 2):
			if d < MOUTH_DEPTH and absi(w) <= half:
				continue
			result.append(c.mouth - c.out * d + side_of(c) * w)
	return result


## 口の前の平らな地面のマス（口の面から外へ 3 マス、口より 1 マス広く。山を積まない）。
static func front_cells(c: Cave) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var half := MOUTH_WIDTH / 2
	for d in range(1, 4):
		for w in range(-half - 1, half + 2):
			result.append(c.mouth + c.out * d + side_of(c) * w)
	return result


## 口の面の真ん中（地面の高さ）。戻った人はここから外へ並ぶ。
static func mouth_point(c: Cave) -> Vector3:
	var h := float(region(c.id).height)
	var front := Vector2(c.mouth.x + 0.5, c.mouth.y + 0.5) + Vector2(c.out) * 0.5
	return Vector3(front.x, h, front.y)


## 口が外を向く向き（ラジアン。0 は北を向く）。
static func facing(c: Cave) -> float:
	return atan2(-float(c.out.x), -float(c.out.y))


## くぼみ全体の箱（地面から天井まで）。
static func alcove(c: Cave) -> AABB:
	return _box(c, 0.0, float(MOUTH_DEPTH), float(MOUTH_HEIGHT))


## 地図が開く場所（くぼみの奥。口の面から TRIGGER_FROM より奥、高さ 2.5 m）。
static func trigger(c: Cave) -> AABB:
	return _box(c, TRIGGER_FROM, float(MOUTH_DEPTH), 2.5)


## 口の面から奥へ from〜to（m）の、くぼみの幅いっぱいの箱。
static func _box(c: Cave, from: float, to: float, height: float) -> AABB:
	var face := mouth_point(c)
	var inward := Vector3(-c.out.x, 0.0, -c.out.y)
	var side := Vector3(side_of(c).x, 0.0, side_of(c).y)
	var half := MOUTH_WIDTH * 0.5
	var a := face + inward * from - side * half
	var b := face + inward * to + side * half + Vector3(0.0, height, 0.0)
	var lo := Vector3(minf(a.x, b.x), face.y, minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), b.y, maxf(a.z, b.z))
	return AABB(lo, hi - lo)


# --- 町と区画 ------------------------------------------------------------------------


## 町のいつもある建物: [[モデル, 位置, 向き], ...]。正面は噴水を向く（噴水は北を向く）。
static func town() -> Array:
	var result: Array = []
	var center := region("w1").plaza
	for entry: Array in TOWN:
		var at := Vector2(float(entry[1]), float(entry[2]))
		var yaw := 0.0 if at == center else atan2(-(center.x - at.x), -(center.y - at.y))
		result.append([String(entry[0]), Vector3(at.x, 0.0, at.y), yaw])
	return result


## そのワールドが建てる建物の区画: [[位置, 向き], ...]（町か、寄り道の庭の中）。
static func plots(id: String) -> Array:
	var result: Array = []
	for entry: Array in PLOTS:
		if String(entry[0]) != id:
			continue
		var at := Vector2(float(entry[1]), float(entry[2]))
		var r := region(region_of(Vector3(at.x, 0.0, at.y)))
		var toward := r.plaza if r != null else at
		var yaw := atan2(-(toward.x - at.x), -(toward.y - at.y))
		if float(entry[3]) >= 0.0:
			yaw = -deg_to_rad(float(entry[3]))
		var h := float(r.height) if r != null else 0.0
		result.append([Vector3(at.x, h, at.y), yaw])
	return result


## すべての区画: [[ワールド, 番号, 区画], ...]。
static func all_plots() -> Array:
	var result: Array = []
	for r in regions():
		var list := plots(r.id)
		for k in list.size():
			result.append([r.id, k, list[k]])
	return result


## 区画 k に建物が建つのは、そのワールドの何番目の枠をクリアしたときか（0 から）。
## 区画が 2 つなら真ん中（難しい枠）と最後、1 つなら最後。数が少ないほど広場はすっきりする。
static func plot_slot(slot_count: int, plot_count: int, k: int) -> int:
	if plot_count >= 2 and k == 0:
		return ceili(slot_count / 2.0) - 1
	return slot_count - 1


## 区画の前の生き物の庭の中心。
static func yard_of(plot: Array) -> Vector3:
	var ahead := Basis(Vector3.UP, float(plot[1])) * Vector3.FORWARD
	return (plot[0] as Vector3) + ahead * YARD_AHEAD


## 住む生き物の家（そのワールドの number 番目の枠。1 から）。そのワールドの区画の前の庭に、3 匹ずつ 2 列で並ぶ
## （本編のワールドの生き物は町へ越してくる）。区画が無いワールド（O2）は、その地方の広場のわき。
static func home(id: String, number: int) -> Vector3:
	var r := region(id)
	var list := plots(id)
	var i := number - 1
	if list.is_empty():
		var a := TAU * float(i) / 5.0
		var green := Vector2(81.5, -37.5) if id == "o2" else r.plaza
		return Vector3(green.x, float(r.height), green.y) + Vector3(cos(a), 0.0, sin(a)) * 1.5
	var plot := list[i % list.size()] as Array
	var basis := Basis(Vector3.UP, float(plot[1]))
	var side := basis * Vector3.RIGHT
	var ahead := basis * Vector3.FORWARD
	var k := i / list.size()
	var lane := float(k % 3 - 1)
	var row := float((k / 3) % 2) - 0.5
	return yard_of(plot) + side * lane * HOME_SPREAD + ahead * row * 1.0


# --- 道 ----------------------------------------------------------------------------


## 道: 町の広場・地方の広場から橋・階段・洞くつ・仕掛けへの通り道（水平の折れ線）。置物はここから離す。
## 橋と階段の場所は Overworld._bridges と同じ。町の広場の道は、噴水のまわりの輪（PLAZA_RING）から出る。
static func paths() -> Array[PackedVector2Array]:
	var w1 := region("w1").plaza
	var o1 := region("o1").plaza
	var o3 := region("o3").plaza
	var spawn := Overworld.SPAWN_CENTER
	var result: Array[PackedVector2Array] = [
		# 出現地点から噴水の前へ
		PackedVector2Array([Vector2(spawn.x, spawn.z), _ring(Vector2(spawn.x, spawn.z))]),
		# 町 → W2（東の橋）→ W3（北の橋）→ O2 へ跳ぶ浜
		PackedVector2Array(
			[_ring(Vector2(22.5, 5.5)), Vector2(22.5, 5.5), Vector2(43.5, 5.5), region("w2").plaza]
		),
		PackedVector2Array(
			[region("w2").plaza, Vector2(60.5, -10.0), Vector2(60.5, -26.0), region("w3").plaza]
		),
		PackedVector2Array([region("w3").plaza, Vector2(74.5, -37.5), Vector2(83.5, -37.5)]),
		# 町 → W4（西の土の道）→ W5（北の橋）
		PackedVector2Array(
			[
				_ring(Vector2(-18.5, 0.5)),
				Vector2(-18.5, 0.5),
				Vector2(-28.5, 0.5),
				region("w4").plaza
			]
		),
		PackedVector2Array(
			[region("w4").plaza, Vector2(-40.5, -23.0), Vector2(-40.5, -35.0), region("w5").plaza]
		),
		# 町 → W6（北の階段）→ W7（さらに北の階段）
		PackedVector2Array(
			[
				_ring(Vector2(2.5, -16.0)),
				Vector2(2.5, -16.0),
				Vector2(2.5, -22.0),
				region("w6").plaza
			]
		),
		PackedVector2Array(
			[region("w6").plaza, Vector2(2.5, -55.0), Vector2(2.5, -64.0), region("w7").plaza]
		),
		PackedVector2Array(
			[
				region("w7").plaza,
				Vector2(12.5, -71.5),
				Vector2(19.5, -72.0),
				Vector2(33.5, -72.0),
				region("w8").plaza
			]
		),
		# 鐘の扉: 北の通りから分かれて鐘の前へ、扉をくぐって庭（O1）へ
		PackedVector2Array(
			[
				Vector2(2.5, -9.0),
				Vector2(Overworld.BELL_AT.x - 1.2, Overworld.BELL_AT.z + 0.8),
				Vector2(Overworld.BELL_DOOR.x - 1.5, Overworld.BELL_DOOR.z + 0.5),
				Vector2(Overworld.BELL_DOOR.x + 2.0, Overworld.BELL_DOOR.z + 0.5),
				o1
			]
		),
		# 札の門をくぐって庭（O3）へ
		PackedVector2Array(
			[
				_ring(Vector2(Overworld.BAN_GATE.x, Overworld.BAN_GATE.z - 1.5)),
				Vector2(Overworld.BAN_GATE.x, Overworld.BAN_GATE.z - 1.5),
				Vector2(Overworld.BAN_GATE.x, Overworld.BAN_GATE.z + 2.0),
				o3
			]
		),
		# 高台の仕掛け（窪みのブロックの前）
		PackedVector2Array(
			[
				_ring(Vector2(Overworld.LEDGE_LIFT.x - 1.0, Overworld.LEDGE_LIFT.y + 0.5)),
				Vector2(Overworld.LEDGE_LIFT.x - 1.0, Overworld.LEDGE_LIFT.y + 0.5)
			]
		),
	]
	# 地方の広場（町は噴水の輪）から、そのワールドの洞くつの口の前へ
	for c in caves():
		var face := mouth_point(c)
		var front := Vector2(face.x, face.z) + Vector2(c.out) * 0.5
		var from := _ring(front) if c.id == "w1" else region(c.id).plaza
		result.append(PackedVector2Array([from, front]))
	return result


## 町の広場の噴水のまわりの輪の上の、toward の方の点。
static func _ring(toward: Vector2) -> Vector2:
	var center := region("w1").plaza
	return center + (toward - center).normalized() * PLAZA_RING


## 寄り道のワールドの秘密の入口（ここに入ると見つけたことになる。OptionalSecrets）。
## 庭は門・扉をくぐった先、小島は跳んで降りる浜。
static func secret_area(id: String) -> AABB:
	match id:
		"o1":
			return AABB(Vector3(19.0, -0.1, -16.0), Vector3(5.0, 3.0, 6.0))
		"o2":
			return AABB(Vector3(80.0, -0.1, -43.0), Vector3(5.0, 3.0, 11.0))
	return AABB(Vector3(-18.0, -0.1, 15.0), Vector3(6.0, 3.0, 5.0))


# --- データ ----------------------------------------------------------------------


static func _region(id: String, height: int, plaza: Vector2) -> Region:
	var r := Region.new()
	r.id = id
	r.height = height
	r.plaza = plaza
	return r


static func _build() -> Array[Region]:
	var result: Array[Region] = []
	# W1 はじまりの草原（真ん中の町）。広場の噴水のまわりに家と店先。北西の丘に W1 の洞くつ
	var w1 := _region("w1", 0, Vector2(2.0, 4.0))
	w1.center = Vector2(2.0, 3.0)
	w1.radius = Vector2(21.0, 19.0)
	result.append(w1)
	# W2 鐘の谷（東）。西の橋から入り、東の砂岩の崖に洞くつ
	var w2 := _region("w2", 0, Vector2(58.0, 8.0))
	w2.center = Vector2(60.0, 8.0)
	w2.radius = Vector2(17.0, 19.0)
	result.append(w2)
	# W3 ふわふわ浮島（北東）。南の橋から入り、北の岬の岩に洞くつ。東の浜から O2 の小島へ跳ぶ
	var w3 := _region("w3", 0, Vector2(60.0, -38.0))
	w3.center = Vector2(60.0, -38.0)
	w3.radius = Vector2(15.0, 14.0)
	result.append(w3)
	# W4 けものの森（西）。東の土の道から入り、西の大岩の下に洞くつ
	var w4 := _region("w4", 0, Vector2(-39.0, -6.0))
	w4.center = Vector2(-41.0, -6.0)
	w4.radius = Vector2(15.0, 18.0)
	result.append(w4)
	# W5 札の庭（北西）。南の橋から入り、北の花の丘に洞くつ
	var w5 := _region("w5", 0, Vector2(-41.0, -46.0))
	w5.center = Vector2(-41.0, -48.0)
	w5.radius = Vector2(15.0, 15.0)
	result.append(w5)
	# W6 霧の峰（北。高さ 4 の台地）。南の階段から入り、西の雪山に氷の洞くつ。北の真ん中は W7 への階段
	var w6 := _region("w6", 4, Vector2(2.0, -37.0))
	w6.center = Vector2(0.0, -38.0)
	w6.radius = Vector2(20.0, 17.0)
	result.append(w6)
	# W7 空の頂（さらに北。高さ 7）。南の階段から入り、北の雲の山にトンネル
	var w7 := _region("w7", 7, Vector2(2.0, -66.0))
	w7.center = Vector2(2.0, -73.0)
	w7.radius = Vector2(18.0, 10.0)
	result.append(w7)
	# W8 空の頂。W7の東の切れ目に橋ができるまで、離れた峰。
	var w8 := _region("w8", 9, Vector2(40.0, -72.0))
	w8.center = Vector2(46.0, -72.0)
	w8.radius = Vector2(11.5, 7.0)
	result.append(w8)
	# O1 からくり工房（鐘の扉の庭。北東）。西の扉から入り、東の崖に管の付いた洞くつ
	var o1 := _region("o1", 0, Vector2(29.0, -18.5))
	o1.rect = Rect2i(18, -27, 26, 18)
	result.append(o1)
	# O2 さかさ雲（浮島の東の端から幅 5 の空の先の小島）。西の浜に降り、東の丘に星の洞くつ
	var o2 := _region("o2", 0, Vector2(85.0, -37.5))
	o2.rect = Rect2i(80, -48, 16, 22)
	result.append(o2)
	# O3 ひみつの温室（札の門の庭。南西）。北東の門から入り、西の丘につるの洞くつ
	var o3 := _region("o3", 0, Vector2(-24.0, 24.0))
	o3.rect = Rect2i(-36, 14, 28, 20)
	result.append(o3)
	return result


static func _cave(id: String, mouth: Vector2i, out: Vector2i, hills: Array) -> Cave:
	var c := Cave.new()
	c.id = id
	c.mouth = mouth
	c.out = out
	c.hills = hills
	return c


## 洞くつの山と口（地方の広場から見える側に口を向ける）。山は閉じた地方との谷から離す（高い所から谷を
## 跳び越えて、まだ開いていない地方へ先に渡らないように。test_hub_layout）。
static func _build_caves() -> Array[Cave]:
	var e := Vector2i(1, 0)
	var w := Vector2i(-1, 0)
	var s := Vector2i(0, 1)
	return [
		# W1 草原の丘の洞くつ（町の北西。口は南、町の広場を向く）
		_cave(
			"w1",
			Vector2i(-5, -6),
			s,
			[
				[Vector2(-5.0, -8.5), Vector2(5.5, 3.6), MOUNTAIN_MIN],
				[Vector2(-5.5, -9.5), Vector2(2.6, 2.0), 6]
			]
		),
		# W2 砂岩の崖の割れ目（東。口は西）
		_cave(
			"w2",
			Vector2i(65, 8),
			w,
			[
				[Vector2(70.0, 8.5), Vector2(5.3, 4.0), MOUNTAIN_MIN],
				[Vector2(71.0, 8.5), Vector2(2.6, 2.2), 6]
			]
		),
		# W3 浜の岩の洞（北。口は南）
		_cave(
			"w3",
			Vector2i(60, -44),
			s,
			[
				[Vector2(60.0, -47.0), Vector2(6.0, 4.0), MOUNTAIN_MIN],
				[Vector2(60.0, -48.0), Vector2(3.0, 2.2), 6]
			]
		),
		# W4 森の大岩の下（西。口は東）
		_cave(
			"w4",
			Vector2i(-47, -6),
			e,
			[
				[Vector2(-50.5, -5.5), Vector2(4.8, 4.0), MOUNTAIN_MIN],
				[Vector2(-51.5, -5.5), Vector2(2.4, 2.2), 6]
			]
		),
		# W5 花の丘の洞くつ（北。口は南）
		_cave(
			"w5",
			Vector2i(-41, -53),
			s,
			[
				[Vector2(-41.0, -56.0), Vector2(6.0, 4.0), MOUNTAIN_MIN],
				[Vector2(-41.0, -57.0), Vector2(3.0, 2.2), 6]
			]
		),
		# W6 雪山の氷の洞くつ（西。口は東）
		_cave(
			"w6",
			Vector2i(-8, -38),
			e,
			[
				[Vector2(-12.5, -37.5), Vector2(5.3, 4.0), MOUNTAIN_MIN],
				[Vector2(-13.5, -37.5), Vector2(2.6, 2.2), 6]
			]
		),
		# W7 雲の山のトンネル（北。口は南）
		_cave(
			"w7",
			Vector2i(2, -77),
			s,
			[
				[Vector2(2.0, -79.0), Vector2(6.0, 3.5), MOUNTAIN_MIN],
				[Vector2(2.0, -80.0), Vector2(3.0, 2.0), 6]
			]
		),
		# W8 頂の東にある祭りの洞くつ。W7の洞くつをそのまま分けて残す。
		_cave(
			"w8",
			Vector2i(48, -72),
			w,
			[
				[Vector2(52.0, -71.5), Vector2(4.4, 4.5), MOUNTAIN_MIN],
				[Vector2(53.0, -71.5), Vector2(2.6, 2.2), 6]
			]
		),
		# O1 管の付いた洞くつ（庭の東の崖。口は西）
		_cave(
			"o1",
			Vector2i(34, -19),
			w,
			[
				[Vector2(38.5, -18.5), Vector2(4.6, 4.0), MOUNTAIN_MIN],
				[Vector2(39.5, -18.5), Vector2(2.0, 2.2), 6]
			]
		),
		# O2 星の洞くつ（小島の東の丘。口は西）
		_cave(
			"o2",
			Vector2i(87, -38),
			w,
			[
				[Vector2(91.5, -37.5), Vector2(4.6, 4.0), MOUNTAIN_MIN],
				[Vector2(92.5, -37.5), Vector2(2.0, 2.2), 6]
			]
		),
		# O3 つるの洞くつ（庭の西の丘。口は東）
		_cave(
			"o3",
			Vector2i(-27, 23),
			e,
			[
				[Vector2(-30.5, 23.5), Vector2(4.6, 4.0), MOUNTAIN_MIN],
				[Vector2(-31.5, 23.5), Vector2(2.0, 2.2), 6]
			]
		),
	]
