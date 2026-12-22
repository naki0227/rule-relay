class_name TownPaving
extends RefCounted
## 町（W1）の石畳（見た目だけ。厚さ 5 cm ほどで、地面と同じに歩ける）。噴水のまわりの丸い石畳（town_plaza）と、
## 町の広場から出る道（HubPlan.paths）に沿う飛び石（town_path）。どこが道かを、置物の空きだけでなく地面でも示す。
## 飛び石は 1 つの MultiMesh にまとめる。

const PLAZA_MODEL := "town_plaza"
const PATH_MODEL := "town_path"
## 飛び石のひと組の長さ（m。art/scripts/build_overworld.py の town_path と同じ）
const STEP := 1.5
## 丸い石畳の半径（この中には飛び石を置かない）
const PLAZA_RADIUS := 4.1
## 別の道の飛び石とこれより近ければ置かない（道の分かれ目で重ねない）
const APART := 1.25


## 飛び石の置き場所（町の中だけ。洞くつの口・橋・階段には敷かない）。
static func path_places() -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var center := HubPlan.region("w1").plaza
	for path in HubPlan.paths():
		for k in path.size() - 1:
			var from := path[k]
			var along := path[k + 1] - from
			var count := int(along.length() / STEP)
			var toward := along.normalized()
			for i in count:
				var at := from + toward * STEP * (i + 0.5)
				var here := Vector3(at.x, 0.0, at.y)
				if HubPlan.region_of(here) != "w1" or at.distance_to(center) < PLAZA_RADIUS + 0.7:
					continue
				if _taken(result, here) or not _inside(at):
					continue
				# となりどうしで同じ並びに見えないよう、1 つおきに半回転させる
				var yaw := atan2(-toward.x, -toward.y) + (PI if result.size() % 2 == 1 else 0.0)
				result.append(Transform3D(Basis(Vector3.UP, yaw), here))
	return result


static func build(props: Node3D) -> void:
	var center := HubPlan.region("w1").plaza
	var plaza := Transform3D(Basis.IDENTITY, Vector3(center.x, 0.0, center.y))
	OverworldDressing.add_batch(props, PLAZA_MODEL, "plaza", [plaza], false)
	OverworldDressing.add_batch(props, PATH_MODEL, "paths", path_places(), false)


static func _taken(places: Array[Transform3D], at: Vector3) -> bool:
	for place in places:
		if place.origin.distance_to(at) < APART:
			return true
	return false


## 飛び石の四隅まで町の地面に乗っているか（島の縁からはみ出さない）。
static func _inside(at: Vector2) -> bool:
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p := at + corner * 0.9
		if HubPlan.region_of(Vector3(p.x, 0.0, p.y)) != "w1":
			return false
	return true
