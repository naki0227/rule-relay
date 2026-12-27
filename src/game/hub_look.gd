class_name HubLook
extends RefCounted
## 広場の地方の見た目を、そのワールドのステージの見た目に合わせる（docs/adr/0026・0027）。
## W5 = 石積みの城と藍の屋根、W6 = 濃い青の氷の山、W7 = 溶岩の割れ目が光る黒い岩、W8 = 金と白の宮殿の石。
## 変えるのは地形のセルの種類（見た目）と材質だけで、セルの位置・当たり判定・歩ける道は変えない。

## 地方をつなぐ橋のうち、両どなりの地方の見た目でそろえるもの: [ワールド, 長方形]（Overworld._bridges と同じ場所）。
const BRIDGES: Array = [
	["w7", Rect2i(1, -63, 3, 8)],
	["w8", Rect2i(20, -73, 16, 3)],
]
## 火の山の照り返しの届く距離（m）: 洞くつの口・山の頂
const MOUTH_HEAT := 5.0
const SUMMIT_HEAT := 4.0
## 札の城の広場の石畳の半径（m）と、藍の屋根にする高さ（地方の高さから。これより低い段は石積み）
const COURT := 4.5
const ROOF_FROM := 3

static var _castle_paths: Array[PackedVector2Array] = []


## 見た目を決めるワールドの id（region_of に、上の橋を足したもの）。
static func world_at(at: Vector3) -> String:
	var id := HubPlan.region_of(at)
	if id != "":
		return id
	for bridge: Array in BRIDGES:
		if (bridge[1] as Rect2i).has_point(Vector2i(floori(at.x), floori(at.z))):
			return String(bridge[0])
	return ""


## セル → 岩の材質（無ければ null = いつもの地形）。広場を組み立てるごとに 1 回作る。
static func skin_lookup(def: StageDef) -> Callable:
	var foot := VolcanoRock.foot_of(def) - TerrainGrid.FOUNDATION_DEPTH
	var skins: Dictionary[String, ShaderMaterial] = {
		"w6": SummitRock.make(SummitStyles.PEAK, foot),
		"w7": VolcanoRock.make(_heat(), foot),
		"w8": SummitRock.make(SummitStyles.PALACE, foot),
	}
	return func(cell: Vector3i) -> ShaderMaterial:
		return skins.get(world_at(Vector3(cell) + Vector3(0.5, 0.0, 0.5)))


## 火の山の熱い所: [[最小, 最大, 届く距離], ...]。溶岩の池は置かず、洞くつの奥と山の頂の岩の割れ目だけを光らせる。
static func _heat() -> Array:
	var c := HubPlan.cave("w7")
	var mouth := HubPlan.alcove(c)
	var peak: Array = c.hills[-1]
	var top := float(HubPlan.region("w7").height + int(peak[2]))
	var at := peak[0] as Vector2
	var half := (peak[1] as Vector2) * 0.5
	return [
		[mouth.position, mouth.end, MOUTH_HEAT],
		[
			Vector3(at.x - half.x, top - 1.0, at.y - half.y),
			Vector3(at.x + half.x, top, at.y + half.y),
			SUMMIT_HEAT
		],
	]


## 地形の箱のうち、札の城と雪山の分のセルの種類を塗り替える（同じセルのまま、東西に切り分けるだけ）。
static func paint(boxes: Array) -> Array:
	var result: Array = []
	for box: Array in boxes:
		var lo := box[0] as Vector3i
		var hi := box[1] as Vector3i
		var from := lo.x
		var kind := _kind(lo, String(box[2]))
		for x in range(lo.x + 1, hi.x + 2):
			var next := _kind(Vector3i(x, lo.y, lo.z), String(box[2])) if x <= hi.x else ""
			if next == kind:
				continue
			result.append([Vector3i(from, lo.y, lo.z), Vector3i(x - 1, hi.y, hi.z), kind])
			from = x
			kind = next
	return result


static func _kind(cell: Vector3i, kind: String) -> String:
	match HubPlan.region_of(Vector3(cell) + Vector3(0.5, 0.0, 0.5)):
		"w5":
			if _over_mouth("w5", cell):
				return "slate"
			if kind == "rock":
				return "brick"
			if cell.y >= ROOF_FROM:
				return "slate"
			return "brick" if cell.y >= 0 or _paved(cell) else kind
		"w6":
			# 上に立つセル（grass）は雪のまま。滑る氷は、立てない側面の中だけ
			if _over_mouth("w6", cell):
				return "grass"
			if kind == "rock" and _icy(cell):
				return "ice"
	return kind


## 洞くつの口の真上の天井（上に立てる岩）。山の上面とそろえる。
static func _over_mouth(world_id: String, cell: Vector3i) -> bool:
	var h := HubPlan.region(world_id).height
	return (
		cell.y >= h + HubPlan.MOUTH_HEIGHT
		and HubPlan.mouth_cells(HubPlan.cave(world_id)).has(Vector2i(cell.x, cell.z))
	)


## 札の城の石畳: 広場のまわり・道・島の縁。
static func _paved(cell: Vector3i) -> bool:
	var r := HubPlan.region("w5")
	var at := Vector2(cell.x + 0.5, cell.z + 0.5)
	if at.distance_to(r.plaza) < COURT:
		return true
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if not r.has_cell(cell.x + d.x, cell.z + d.y):
			return true
	for path in _paths():
		for i in range(1, path.size()):
			var near := Geometry2D.get_closest_point_to_segment(at, path[i - 1], path[i])
			if at.distance_to(near) < HubPlan.PATH_HALF:
				return true
	return false


static func _paths() -> Array[PackedVector2Array]:
	if _castle_paths.is_empty():
		var plaza := HubPlan.region("w5").plaza
		for path in HubPlan.paths():
			if path.has(plaza):
				_castle_paths.append(path)
	return _castle_paths


## 雪山の氷の壁: 洞くつの口のまわりは全部、崖は大きなむらで岩と氷に分ける。
static func _icy(cell: Vector3i) -> bool:
	var c := HubPlan.cave("w6")
	if Vector2(cell.x - c.mouth.x, cell.z - c.mouth.y).length() < 5.0:
		return true
	return sin(cell.x * 0.43 + 0.8) + sin(cell.z * 0.37 + cell.x * 0.11) > 0.25
