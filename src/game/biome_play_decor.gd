class_name BiomePlayDecor
extends Node3D
## ステージの遊び場の中の小物（docs/adr/0026）。上が空いた縁のセルの上に、ワールドの足もとの小物
## （BiomeDecor の clutter。高さ 0.35 m まで）だけを置く。当たり判定も影も無く、照準・解き方を変えない。
## 人の出現地点・ブロック・生き物・鐘・仕掛け・チェックポイント・入口・拾える物・ヒント・ゴールと巣のまわりは空ける。
## セルに能力を渡して地形から抜けたら（または上に地形が来たら）、その上の小物を隠す。

const NODE_NAME := "PlayDecor"
## 置く割合（縁のセルあたり）・最大の数・人や仕掛けから離す距離（m）
const CHANCE := 0.39
const MAX := 40
const CLEAR := 1.8

## 置いた数と、置いたセル → いま見せているか（テスト用。ヘッドレスでは MultiMesh の値を読めない）
var play_count: int = 0
var shown_cells: Dictionary[Vector3i, bool] = {}

var _world: GameWorld
var _style: BiomeStyle
## モデルごとの [MultiMesh の部品の配列, セルの配列, 置き方の配列, 部品の変換の配列]
var _play: Array = []
var _play_seen: int = -1


static func build(
	parent: Node, world: GameWorld, def: StageDef, style: BiomeStyle, rng: RandomNumberGenerator
) -> BiomePlayDecor:
	var decor := BiomePlayDecor.new()
	decor.name = NODE_NAME
	decor._world = world
	decor._style = style
	parent.add_child(decor)
	decor._build(def, rng)
	return decor


func _process(_delta: float) -> void:
	refresh()


func _build(def: StageDef, rng: RandomNumberGenerator) -> void:
	if _world == null or _world.terrain == null:
		return
	var busy := _busy_points(def)
	var models := BiomeDecor.clutter_models(_style.id)
	var picks: Dictionary = {}  # モデル → [[セル, 置き方], ...]
	var cells: Array = _world.terrain.cells.keys()
	cells.sort()
	var edges: Array = []
	for cell: Vector3i in cells:
		if _world.terrain.inlays.has(cell):
			continue
		if _world.terrain.has_cell(cell + Vector3i.UP):
			continue
		var open := Vector3.ZERO
		for side: Vector3i in [
			Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)
		]:
			if (
				not _world.terrain.has_cell(cell + side)
				and not _world.terrain.has_cell(cell + side + Vector3i.UP)
			):
				open += Vector3(side)
		if open == Vector3.ZERO:
			continue
		edges.append([cell, open.normalized()])
	var meadow := _style.id == Biome.Id.MEADOW
	var limit := mini(MAX, int(edges.size() * (0.55 if meadow else 0.42)))
	for entry: Array in edges:
		var roll := rng.randf()
		var pick := rng.randi()
		var spin := rng.randf() * TAU
		var size := rng.randf_range(0.8, 1.1)
		if play_count >= limit or roll > (0.58 if meadow else CHANCE):
			continue
		var cell := entry[0] as Vector3i
		var at := Vector3(cell.x + 0.5, cell.y + 1.0, cell.z + 0.5) + (entry[1] as Vector3) * 0.28
		if _near_busy(at, busy):
			continue
		var model := String(models[pick % models.size()])
		if meadow and pick % 3 == 0:
			model = "decor_flower_bush"
			size *= 0.73
		if not picks.has(model):
			picks[model] = []
		(picks[model] as Array).append(
			[cell, Transform3D(Basis(Vector3.UP, spin).scaled(Vector3.ONE * size), at)]
		)
		play_count += 1
	if picks.is_empty():
		return
	var root := self
	for model: String in picks:
		var list := picks[model] as Array
		var places: Array = []
		var at_cells: Array[Vector3i] = []
		for item: Array in list:
			at_cells.append(item[0] as Vector3i)
			places.append(item[1] as Transform3D)
		var parts: Array = []
		var offsets: Array = []
		for part: Array in ModelLibrary.parts(model):
			var multimesh := MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.mesh = part[0] as Mesh
			multimesh.instance_count = places.size()
			var view := MultiMeshInstance3D.new()
			view.name = "Play_%s_%d" % [model, parts.size()]
			view.multimesh = multimesh
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(view)
			parts.append(multimesh)
			offsets.append(part[1] as Transform3D)
		_play.append([parts, at_cells, places, offsets])
	refresh(true)


## 小物を置かない場所（人・ブロック・生き物・鐘・仕掛け・チェックポイント・ゴール・巣・拾える物）。
static func _busy_points(def: StageDef) -> Array:
	var points: Array = []
	for cell: Vector3i in StageWorld.INLAYS.get(def.stage_id, []):
		points.append(Vector3(cell) + Vector3(0.5, 1, 0.5))
	points.append_array(def.spawn_points)
	points.append_array(def.checkpoints)
	points.append_array(def.return_pads)
	for b in def.blocks:
		points.append(Vector3(b.cell) + Vector3(0.5, 1.0, 0.5))
	for c in def.creatures:
		points.append(c.position)
	for bell in def.bells:
		points.append(bell.position)
	for item in def.world_items:
		points.append(item.position)
	for hint in def.hint_spots:
		points.append(hint.position)
	var m := def.mechanisms
	for p in m.plates:
		points.append(Vector3(p.cell) + Vector3(0.5, 1.0, 0.5))
	for d in m.doors:
		points.append(Vector3(d.cell) + Vector3(0.5, 1.0, 0.5))
	for lever in m.levers:
		points.append(lever.position)
	for t in m.timed_bells:
		points.append(t.position)
	for w in m.warps:
		points.append(Vector3(w.cell) + Vector3(0.5, 1.0, 0.5))
	var areas: Array[AABB] = [def.clear_condition.goal_area()]
	for c in def.creatures:
		areas.append(def.clear_condition.carry_area(c.key))
	for area in areas:
		if area.has_volume():
			points.append(area.grow(CLEAR))
	return points


static func _near_busy(at: Vector3, busy: Array) -> bool:
	for point: Variant in busy:
		if point is AABB:
			if (point as AABB).has_point(at + Vector3(0.0, 0.2, 0.0)):
				return true
			continue
		var p := point as Vector3
		if absf(p.y - at.y) < 3.0 and Vector2(p.x - at.x, p.z - at.z).length() < CLEAR:
			return true
	return false


## セルに能力を渡して地形から抜けた（または上に地形が来た）ら、その上の小物を隠す。
func refresh(force: bool = false) -> void:
	if _play.is_empty() or _world == null or _world.terrain == null:
		return
	var seen := _world.promoted.size() * 100003 + _world.terrain.cells.size()
	if not force and seen == _play_seen:
		return
	_play_seen = seen
	shown_cells.clear()
	for entry: Array in _play:
		var parts := entry[0] as Array
		var at_cells := entry[1] as Array
		var places := entry[2] as Array
		var offsets := entry[3] as Array
		for i in at_cells.size():
			var cell := at_cells[i] as Vector3i
			var shown := (
				_world.terrain.has_cell(cell) and not _world.terrain.has_cell(cell + Vector3i.UP)
			)
			shown_cells[cell] = shown
			var place := places[i] as Transform3D
			if not shown:
				place = Transform3D(Basis.from_scale(Vector3.ZERO), place.origin)
			for k in parts.size():
				(parts[k] as MultiMesh).set_instance_transform(
					i, place * (offsets[k] as Transform3D)
				)
