class_name LayeredSurvey
extends RefCounted
## 天井や重なった道のあるステージ（StageDef.solid_terrain）での、マスごとの立てる高さ。
## WorldQueries.survey は真上から見た一番高い所を床とみなすので、洞くつの中だと天井の上を歩けると誤る。
## ここでは調べる人の足もとの高さから始め、となりのマスへ順に広げて「その段の床」を選ぶ。
## 同じ列に床が何段あっても、いまいる段から歩いて（段差の小さい順に）たどり着く床だけが見える。

## これより低い床は見ない（地下のある立体迷路の、いちばん下の間まで）。
const LOWEST := -16
const HIGHEST := 40


## {Vector2i(x, z): 立てる高さ}。穴の列は入れない。blocks が false なら地形だけ。
static func heights(
	w: GameWorld, center: Vector2i, radius: int, feet: float, blocks: bool
) -> Dictionary:
	var extra := _extra(w, center, radius) if blocks else {}
	var found := {}
	var seen := {}
	# 段差の小さい順に広げる（0 = 1 段まで、1 = それより大きい）
	var near: Array[Array] = [[center, feet]]
	var far: Array[Array] = []
	while not near.is_empty() or not far.is_empty():
		var item: Array = near.pop_front() if not near.is_empty() else far.pop_front()
		var at := item[0] as Vector2i
		if seen.has(at):
			continue
		seen[at] = true
		var from := float(item[1])
		var top := _floor(w.terrain, extra, at, from)
		if top > LOWEST:
			found[at] = top
			from = top
		for dir: Vector2i in CreatureMind.DIRECTIONS:
			var next := at + dir
			if seen.has(next) or maxi(absi(next.x - center.x), absi(next.y - center.y)) > radius:
				continue
			var there := _floor(w.terrain, extra, next, from)
			if there > LOWEST and absf(there - from) <= 1.1:
				near.append([next, from])
			else:
				far.append([next, from])
	return found


## 足もとの高さ from の人から見た、列 at の床。体の高さが岩なら、その壁の上面。無ければ LOWEST。
static func _floor(terrain: TerrainGrid, extra: Dictionary, at: Vector2i, from: float) -> float:
	var y := floori(from + 0.5)
	if _solid(terrain, extra, at, y):
		while _solid(terrain, extra, at, y) and y < HIGHEST:
			y += 1
		return _top(extra, at, y - 1)
	while y > LOWEST:
		y -= 1
		if _solid(terrain, extra, at, y):
			return _top(extra, at, y)
	return LOWEST


static func _solid(terrain: TerrainGrid, extra: Dictionary, at: Vector2i, y: int) -> bool:
	var cell := Vector3i(at.x, y, at.y)
	return extra.has(cell) or terrain.has_cell(cell)


## マス y の上面の高さ（動いている途中のブロック・柱は、いまの高さ）。
static func _top(extra: Dictionary, at: Vector2i, y: int) -> float:
	return float(extra.get(Vector3i(at.x, y, at.y), y + 1))


## 地形のほかに立てる物（ブロックと、扉・柱）: {マス: 上面の高さ}。扉と柱は沈んでも消えず、上面が cell.y の
## 高さに残る（水や谷の上では、沈んだ柱が飛び石になる）。
static func _extra(w: GameWorld, center: Vector2i, radius: int) -> Dictionary:
	var result := {}
	for block: RuleBlock in w.blocks.values():
		var cell := block.cell()
		if maxi(absi(cell.x - center.x), absi(cell.z - center.y)) <= radius + 1:
			result[cell] = snappedf(block.global_position.y + RuleBlock.SIZE * 0.5, 0.05)
	var mechanisms := MechanismSet.of(w)
	if mechanisms == null:
		return result
	for door in mechanisms.doors:
		var top := door.spec.cell.y + door.spec.size.y * (1.0 - door.open_amount)
		for x in range(
			maxi(door.spec.cell.x, center.x - radius),
			mini(door.spec.cell.x + door.spec.size.x, center.x + radius + 1)
		):
			for z in range(
				maxi(door.spec.cell.z, center.y - radius),
				mini(door.spec.cell.z + door.spec.size.z, center.y + radius + 1)
			):
				for y in range(floori(top) - door.spec.size.y, ceili(top - 0.05)):
					result[Vector3i(x, y, z)] = minf(y + 1.0, snappedf(top, 0.05))
	return result
