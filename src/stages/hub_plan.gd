class_name HubPlan
extends RefCounted
## 広場（オーバーワールド）の地方の形と、その中の決まった場所（純粋なデータ。docs/adr/0025）。
##
## - 地方（Region）はワールドごとに 1 つ。本編は楕円の島、寄り道は壁の庭（O1・O3）か小島（O2）の長方形
## - ポータルは地方の広場（plaza）を囲む弧に、同じ間隔で並ぶ（番号の順に、入ってきた人から見て左から右）。
##   どの門も広場の中心を向く。弧の半径は、となりの門と 6 m 以上あき、戻った人のカメラ（PortalSpots）が
##   どの門からも 5.5 m 以上離れる広さにした
## - 建物の区画（plots）は弧の外。クリアで建つ建物はここにだけ建つ（ポータルのすき間には置かない）。
##   区画の前（広場の側）が、住む生き物の庭
## - 道（paths）は、地方の広場から橋・階段・門・仕掛けへの通り道。置物は道・門の前・戻る場所から離して置く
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
	## ポータルが向く広場の中心
	var plaza: Vector2
	## ポータルの弧の半径（x, z。同じなら円）と、端から端の角度（度。北 0・東 90）。angles が空でなければその角度
	var arc_radius: Vector2
	var arc_from: float
	var arc_to: float
	var angles: PackedFloat32Array = PackedFloat32Array()
	## 建物の区画: [x, z, 向き（ラジアン。建物の正面の向き）]
	var plots: Array[Vector3] = []
	## 区画が無い地方で、住む生き物が暮らす場所
	var green: Vector2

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


## 建物の区画の大きさ（建物の足もとの円と、その前の生き物の庭）。区画には何も置かない。
const PLOT_RADIUS := 1.8
const YARD_AHEAD := 3.6
const YARD_RADIUS := 2.2
## 住む生き物の家（区画の前の庭に 3 匹ずつ並ぶ。横のずれ）
const HOME_SPREAD := 1.3
## 道の幅の半分（置物はここから離す）
const PATH_HALF := 1.5

static var _regions: Array[Region] = []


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


## 地方の足し塗り（島の形のほかに、その地方に入る地面）: [地方, 長方形]。
const EXTRA_GROUND: Array = [
	["w1", Rect2i(8, -16, 10, 8)],  # 鐘の立つ地面（鐘の扉の前）
	["w3", Rect2i(70, -42, 5, 9)],  # 寄り道 O2 の小島へ跳ぶ浜（幅 5 の空の手前）
]


## ポータルの場所と向き: [[位置, 向き（ラジアン。0 は北を向く）], ...]（地方の弧に count 個）。
## 位置はマスの中心にそろえる。高さは地方の高さ。
static func portal_spots(id: String, count: int) -> Array:
	var r := region(id)
	var result: Array = []
	var angles := _arc_angles(r, count)
	for deg in angles:
		var a := deg_to_rad(deg)
		var p := r.plaza + Vector2(r.arc_radius.x * sin(a), -r.arc_radius.y * cos(a))
		var cell := Vector2(floorf(p.x) + 0.5, floorf(p.y) + 0.5)
		var facing := atan2(-(r.plaza.x - cell.x), -(r.plaza.y - cell.y))
		result.append([Vector3(cell.x, float(r.height), cell.y), facing])
	return result


## 弧の上の角度（度）。円は角度を等分、楕円は弧の長さを等分する（どの門の間も同じくらい）。
static func _arc_angles(r: Region, count: int) -> PackedFloat32Array:
	if not r.angles.is_empty():
		return r.angles.slice(0, count)
	var result := PackedFloat32Array()
	if count == 1:
		result.append((r.arc_from + r.arc_to) * 0.5)
		return result
	if is_equal_approx(r.arc_radius.x, r.arc_radius.y):
		for i in count:
			result.append(lerpf(r.arc_from, r.arc_to, float(i) / float(count - 1)))
		return result
	# 楕円: 細かく刻んで長さを測り、等しい長さの所の角度を選ぶ
	var steps := 360
	var lengths := PackedFloat32Array([0.0])
	var prev := _ellipse_point(r, r.arc_from)
	for i in range(1, steps + 1):
		var p := _ellipse_point(r, lerpf(r.arc_from, r.arc_to, float(i) / steps))
		lengths.append(lengths[i - 1] + prev.distance_to(p))
		prev = p
	var total := lengths[steps]
	var j := 0
	for k in count:
		var want := total * float(k) / float(count - 1)
		while j < steps and lengths[j] < want - 0.0001:
			j += 1
		result.append(lerpf(r.arc_from, r.arc_to, float(j) / steps))
	return result


static func _ellipse_point(r: Region, deg: float) -> Vector2:
	var a := deg_to_rad(deg)
	return Vector2(r.arc_radius.x * sin(a), -r.arc_radius.y * cos(a))


## 建物の区画: [[位置, 向き], ...]。
static func plots(id: String) -> Array:
	var r := region(id)
	var result: Array = []
	for p in r.plots:
		result.append([Vector3(p.x, float(r.height), p.y), p.z])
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


## 住む生き物の家（そのワールドの number 番目の枠。1 から）。区画の前の庭に順に 3 匹ずつ並ぶ。
## 区画が無い地方は green のまわり。
static func home(id: String, number: int) -> Vector3:
	var r := region(id)
	var list := plots(id)
	var i := number - 1
	if list.is_empty():
		var a := TAU * float(i) / 5.0
		return Vector3(r.green.x, float(r.height), r.green.y) + Vector3(cos(a), 0.0, sin(a)) * 1.5
	var plot := list[i % list.size()] as Array
	var side := Basis(Vector3.UP, float(plot[1])) * Vector3.RIGHT
	var lane := float((i / list.size()) % 3 - 1)
	return yard_of(plot) + side * lane * HOME_SPREAD


## 道: 地方の広場から橋・階段・門・仕掛けへの通り道（水平の折れ線）。置物はここから離す。
## 橋と階段の場所は Overworld._bridges と同じ。
static func paths() -> Array[PackedVector2Array]:
	var w1 := region("w1").plaza
	var o1 := region("o1").plaza
	var o3 := region("o3").plaza
	var spawn := Overworld.SPAWN_CENTER
	var intro := portal_spots("w1", 1)[0][0] as Vector3
	var result: Array[PackedVector2Array] = [
		# 出現地点から導入のポータルの前へ
		PackedVector2Array([Vector2(spawn.x, spawn.z), Vector2(intro.x, intro.z + 2.0)]),
		PackedVector2Array([Vector2(spawn.x, spawn.z), w1]),
		# W1 → W2（東の橋）→ W3（北の橋）→ O2 へ跳ぶ浜
		PackedVector2Array([w1, Vector2(22.5, 5.5), Vector2(43.5, 5.5), region("w2").plaza]),
		PackedVector2Array(
			[region("w2").plaza, Vector2(60.5, -10.0), Vector2(60.5, -26.0), region("w3").plaza]
		),
		PackedVector2Array([region("w3").plaza, Vector2(74.5, -37.5), Vector2(83.5, -37.5)]),
		# W1 → W4（西の土の道）→ W5（北の橋）
		PackedVector2Array([w1, Vector2(-18.5, 0.5), Vector2(-28.5, 0.5), region("w4").plaza]),
		PackedVector2Array(
			[region("w4").plaza, Vector2(-40.5, -23.0), Vector2(-40.5, -35.0), region("w5").plaza]
		),
		# W1 → W6（北の階段）→ W7（さらに北の階段）
		PackedVector2Array([w1, Vector2(2.5, -16.0), Vector2(2.5, -22.0), region("w6").plaza]),
		PackedVector2Array(
			[region("w6").plaza, Vector2(2.5, -55.0), Vector2(2.5, -64.0), region("w7").plaza]
		),
		# 鐘の扉: 4 番目と 5 番目の門のあいだを抜けて鐘の前へ、扉をくぐって庭（O1）へ
		PackedVector2Array(
			[
				w1,
				Vector2(8.5, -6.0),
				Vector2(Overworld.BELL_AT.x - 1.2, Overworld.BELL_AT.z + 0.8),
				Vector2(Overworld.BELL_DOOR.x - 1.5, Overworld.BELL_DOOR.z + 0.5),
				Vector2(Overworld.BELL_DOOR.x + 2.0, Overworld.BELL_DOOR.z + 0.5),
				o1
			]
		),
		# 札の門をくぐって庭（O3）へ
		PackedVector2Array(
			[
				w1,
				Vector2(Overworld.BAN_GATE.x, Overworld.BAN_GATE.z - 1.5),
				Vector2(Overworld.BAN_GATE.x, Overworld.BAN_GATE.z + 2.0),
				o3
			]
		),
		# 高台の仕掛け（窪みのブロックの前）
		PackedVector2Array(
			[w1, Vector2(Overworld.LEDGE_LIFT.x - 1.0, Overworld.LEDGE_LIFT.y + 0.5)]
		),
	]
	return result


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
	r.green = plaza
	return r


static func _build() -> Array[Region]:
	var result: Array[Region] = []
	# W1 はじまりの草原（真ん中）。弧は北の半分で、西から東へ 1-1〜1-6。出現地点は 1-1 の真南
	var w1 := _region("w1", 0, Vector2(2.0, 5.0))
	w1.center = Vector2(2.0, 3.0)
	w1.radius = Vector2(21.0, 19.0)
	w1.arc_radius = Vector2(17.0, 17.0)
	w1.arc_from = -60.0
	w1.arc_to = 60.0
	w1.plots = [Vector3(9.5, 16.5, atan2(7.5, 11.5)), Vector3(-4.5, 17.5, atan2(-6.5, 12.5))]
	result.append(w1)
	# W2 鐘の谷（東）。西の橋から入り、弧は東の半分
	var w2 := _region("w2", 0, Vector2(58.0, 8.0))
	w2.center = Vector2(60.0, 8.0)
	w2.radius = Vector2(17.0, 19.0)
	w2.arc_radius = Vector2(16.0, 16.0)
	w2.arc_from = 25.0
	w2.arc_to = 155.0
	w2.plots = [Vector3(48.5, -1.5, atan2(-9.5, -9.5)), Vector3(48.5, 18.5, atan2(-9.5, 10.5))]
	result.append(w2)
	# W3 ふわふわ浮島（北東）。南の橋から入り、弧は西から北。東の浜から O2 の小島へ跳ぶ
	var w3 := _region("w3", 0, Vector2(60.0, -38.0))
	w3.center = Vector2(60.0, -38.0)
	w3.radius = Vector2(15.0, 14.0)
	w3.arc_radius = Vector2(12.0, 12.0)
	w3.arc_from = -120.0
	w3.arc_to = 30.0
	# 南の橋のまわりは戻った人のカメラが来るので、区画は南東の 1 つ
	w3.plots = [Vector3(67.5, -29.5, atan2(7.5, 8.5))]
	result.append(w3)
	# W4 けものの森（西）。東の土の道から入り、弧は西の半分
	var w4 := _region("w4", 0, Vector2(-39.0, -6.0))
	w4.center = Vector2(-41.0, -6.0)
	w4.radius = Vector2(15.0, 18.0)
	w4.arc_radius = Vector2(16.0, 16.0)
	w4.arc_from = -150.0
	w4.arc_to = -30.0
	w4.plots = [Vector3(-33.5, 6.5, atan2(5.5, 12.5)), Vector3(-33.5, -17.5, atan2(5.5, -11.5))]
	result.append(w4)
	# W5 札の庭（北西）。南の橋から入り、弧は北の半分
	var w5 := _region("w5", 0, Vector2(-41.0, -46.0))
	w5.center = Vector2(-41.0, -48.0)
	w5.radius = Vector2(15.0, 15.0)
	w5.arc_radius = Vector2(13.0, 13.0)
	w5.arc_from = -75.0
	w5.arc_to = 75.0
	w5.plots = [Vector3(-48.5, -37.5, atan2(7.5, 8.5)), Vector3(-33.5, -37.5, atan2(-7.5, 8.5))]
	result.append(w5)
	# W6 霧の峰（北。高さ 4 の台地）。南の階段から入り、北の真ん中は W7 への階段のために空ける
	var w6 := _region("w6", 4, Vector2(2.0, -37.0))
	w6.center = Vector2(0.0, -38.0)
	w6.radius = Vector2(20.0, 17.0)
	w6.arc_radius = Vector2(14.0, 14.0)
	w6.angles = PackedFloat32Array([-90.0, -60.0, -30.0, 30.0, 60.0, 90.0])
	w6.plots = [Vector3(-8.5, -26.5, atan2(-10.5, 10.5)), Vector3(12.5, -27.5, atan2(10.5, 9.5))]
	result.append(w6)
	# W7 空の頂（さらに北。高さ 7）。南の階段から入り、弧は北の半分
	var w7 := _region("w7", 7, Vector2(2.0, -66.0))
	w7.center = Vector2(2.0, -73.0)
	w7.radius = Vector2(18.0, 10.0)
	w7.arc_radius = Vector2(16.0, 16.0)
	w7.arc_from = -60.0
	w7.arc_to = 60.0
	w7.plots = [Vector3(-13.5, -70.5, atan2(-15.5, -4.5)), Vector3(17.5, -70.5, atan2(15.5, -4.5))]
	result.append(w7)
	# O1 からくり工房（鐘の扉の庭。北東）。西の扉から入り、門は東の半分の楕円に並ぶ
	var o1 := _region("o1", 0, Vector2(29.0, -18.5))
	o1.rect = Rect2i(18, -27, 26, 18)
	o1.arc_radius = Vector2(12.0, 6.2)
	o1.arc_from = 0.0
	o1.arc_to = 180.0
	o1.plots = [Vector3(21.5, -24.5, atan2(-7.5, -6.0))]
	result.append(o1)
	# O2 さかさ雲（浮島の東の端から幅 5 の空の先の小島）。西の浜に降り、門は東の半分の楕円に並ぶ。
	# 建物の区画は無い（小島は門と降りる浜でいっぱい。住む生き物は浜で暮らす）
	var o2 := _region("o2", 0, Vector2(85.0, -37.5))
	o2.rect = Rect2i(80, -48, 16, 22)
	o2.arc_radius = Vector2(9.0, 8.5)
	o2.arc_from = 0.0
	o2.arc_to = 180.0
	o2.green = Vector2(81.5, -37.5)
	result.append(o2)
	# O3 ひみつの温室（札の門の庭。南西）。北東の門から入り、門は南から西の楕円に並ぶ
	var o3 := _region("o3", 0, Vector2(-24.0, 24.0))
	o3.rect = Rect2i(-36, 14, 28, 20)
	o3.arc_radius = Vector2(10.5, 7.5)
	o3.arc_from = 140.0
	o3.arc_to = 320.0
	o3.plots = [Vector3(-11.5, 19.5, PI)]
	result.append(o3)
	return result
