class_name TerrainPromotion
extends RefCounted
## 埋め込み式の能力ブロックを動かす／元の場所へ戻す。
## GameWorld から切り出した。ブロックの ID はセルの並び順で決まるので、復元しても同じ ID になる。

const MODELS := {
	"grass": "grass_cell", "rock": "rock_cell", "sand": "sandstone_cell", "ice": "ice_cell"
}


static func build(
	w: GameWorld,
	boxes: Array,
	fixed_cells: Array[Vector3i] = [],
	style_lookup: Callable = Callable(),
	inlays: Array = []
) -> void:
	w.terrain = TerrainGrid.new()
	w.terrain.name = "Terrain"
	w.terrain.sandbox = w is PrototypeIsland
	w.terrain.style_lookup = style_lookup
	w.add_child(w.terrain)
	if w is StageWorld:
		w.terrain.solid = (w as StageWorld).def.solid_terrain
		var def := (w as StageWorld).def
		w.terrain.skin = VolcanoRock.material_for(def)
		if w.terrain.skin == null:
			w.terrain.skin = SummitRock.material_for(def)
		if def.overworld != null:
			w.terrain.skin_lookup = HubLook.skin_lookup(def)
	w.terrain.build(boxes, fixed_cells, inlays)
	var sorted := w.terrain.cells.keys()
	sorted.sort()
	for i in sorted.size():
		w._terrain_ids[sorted[i]] = GameWorld.FIRST_TERRAIN_ID + i
		w._terrain_kinds[sorted[i]] = w.terrain.cells[sorted[i]]
	w._terrain_target = TerrainCell.new()
	w._terrain_target.name = "AimedCell"
	w.add_child(w._terrain_target)


## 地形のセルを、動くブロックにする（能力を渡すとき）。見た目は同じ種類のセルの形。
static func promote(w: GameWorld, cell: Vector3i) -> RuleBlock:
	if w.promoted.has(cell):
		return w.blocks[w.promoted[cell]]
	if not w.terrain.is_lendable(cell):
		return null
	var kind := w.terrain.remove_cell(cell)
	var model := String(MODELS.get(kind, "rock_cell"))
	var color := Color.WHITE
	if w.terrain.inlays.has(cell):
		model = "ability_block"
		color = TerrainGrid.INLAY_COLOR
	var block := w.add_block(cell, color, model, w._terrain_ids[cell])
	w.promoted[cell] = block.entity_id
	return block


## 地形のセルをまとめて動くブロックにする（範囲付与）。当たり判定の作り直しを最後に 1 回にまとめる。
static func promote_many(w: GameWorld, cells: Array) -> Array[RuleBlock]:
	var made: Array[RuleBlock] = []
	w.terrain.begin_batch()
	for cell: Vector3i in cells:
		if w.terrain.is_lendable(cell):
			made.append(promote(w, cell))
	w.terrain.end_batch()
	return made


## 動くブロックにしたセルを地形へ戻す（チェックポイントの復元）。
static func demote(w: GameWorld, cell: Vector3i) -> void:
	if not w.promoted.has(cell):
		return
	var id := w.promoted[cell]
	w.promoted.erase(cell)
	w.blocks[id].queue_free()
	w.blocks.erase(id)
	w._home_cells.erase(id)
	w._repeat_cursors.erase(id)
	w._repeat_timers.erase(id)
	w._signal_cursors.erase(id)
	w._signal_timers.erase(id)
	w.move_buffer.forget(id)
	w.ledger.unregister_entity(id)
	w.terrain.restore_cell(cell, w._terrain_kinds[cell])
