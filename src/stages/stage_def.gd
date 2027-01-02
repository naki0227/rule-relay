class_name StageDef
extends RefCounted
## ステージ1つ分の定義（純粋なデータ。ノード・物理に依存しない。2026-11-20 引き継ぎ仕様 2・3.1・6）。
## コードで組み立てる（.tres は使わない）。実行時の組み立て（地形・ブロックのノード）は別の層が行う。
##
## 座標は PrototypeIsland と同じ: 1ブロック = 1m、北 = -Z、地面の上面が y = 0。
## 地形は PrototypeIsland.terrain_boxes() と同じ形式: [最小のセル, 最大のセル（両端を含む）, 種類]。
## 種類は grass / rock / sand / ice（氷はすべる床。docs/adr/0015）。新しい地形の仕組みは作らない
## （TerrainBuilder.add_box でそのまま作れる）。
##
## 能力・禁止の置き方は3種類ある:
## - 固定: blocks / creatures の tokens と world_items。人数によらず毎回同じ
## - 開始時の手持ち: loadouts（プレイヤーごとのホットバー）と prohibitions（全員の手元の禁止）
## - 人数別補助: helpers（参加人数ごと）。全員リセットのときだけ作り直す（引き継ぎ仕様 2-7）
## どれもステージ中だけの一時的なトークンで、クリアしたら消える（引き継ぎ仕様 2-8）。

const MAX_PLAYERS: int = 4

var stage_id: String = ""
var display_name: String = ""
## 同じstage_idで入場時だけ選ぶ配置。専用面の埋め込みセルは旧配置の座標を引かない。
var variant := StageVariant.new()
var inlays: Array[Vector3i] = []
## 地形の箱: [Vector3i 最小, Vector3i 最大, String 種類]（PrototypeIsland.terrain_boxes() と同じ）。
var terrain_boxes: Array = []
## Stage-specific non-colliding props: [model key, Transform3D].
var spatial_landmarks: Array[Array] = []
## 立体迷路: 始まりにカメラが向く先（遠くの旗など）。INF なら、いつもどおり北向き・見下ろし。
var first_look := Vector3.INF
## 遊ぶ場所を広げるために足した地形のマス（x, z）。動物は行き先に選ばない（annex）。
var annex_cells: Dictionary[Vector2i, bool] = {}
## Optional two-cell escape ramps: [low cell, horizontal direction].
var spatial_ramps: Array[Array] = []
## 広がった到着地点から従来の作業場所へ。ソロの入口と視線のための平らな経路。
var spatial_arrival_route := PackedVector3Array()
## 能力を渡せない（動かせない）地形のセル。岩の見た目になる（TerrainGrid.fixed。2-6 の段の縁）。
var fixed_cells: Array[Vector3i] = []
## プレイヤーの出現位置（参加順に 0〜3）。
var spawn_points: Array[Vector3] = []
var blocks: Array[BlockSpec] = []
var creatures: Array[CreatureSpec] = []
var bells: Array[BellSpec] = []
## 世界に落ちている器（F で拾う）。人数によらない。
var world_items: Array[PlacementSpec] = []
## 参加順ごとのホットバー（配列の i 番目がスロット i）。人数より短ければ最後の要素を使う。
var loadouts: Array = []
## 開始時に装備した状態で渡す装備（HIGH_JUMP = ジャンプブーツ・CLIMB = クライミンググローブ）。
## 広場で、クリアで開いた装備を持たせるのに使う（docs/adr/0013）。
var start_equipment: Array[RuleAction.Kind] = []
## 開始時に通常インベントリへ置く能力（ホットバーに無いので効かない。自分でホットバーへ移すと効く）。
## 広場で、持っているだけで効く性質（重い・浮く・泳ぐ）を渡すのに使う（ホットバー 9 枠に収まらず、
## 置くと勝手に効いてしまうため。docs/adr/0015 の追記）。
var start_inventory: Array[RuleAction.Kind] = []
## このステージで全員の手元に置く禁止（通常インベントリ。手元のどこにあっても効く）。
var prohibitions: Array[RuleAction.Kind] = []
## 参加人数 → その人数のときに置く補助（PlacementSpec の配列）。無い人数は補助なし。
var helpers: Dictionary[int, Array] = {}
var clear_condition: ClearCondition = ClearCondition.none()
## チェックポイントの台座の位置（ID は "cp0"・"cp1"… の順）。1人が触れたらチーム共通になる。
var checkpoints: Array[Vector3] = []
## 帰り道の台座（F で出現地点＝広場へ戻る）。手分けするステージで、枝道の奥から広場へ戻るため。
var return_pads: Array[Vector3] = []
## 広場（オーバーワールド）の見た目と小さな発見（広場だけ。Overworld が作る）。
var overworld: OverworldLayout = null
## 地形のセルを動くブロックにしない大きな山か（TerrainGrid.solid。立体迷路の採石場は、行ごとの箱だと 1,500 個を超える）。
var solid_terrain := false
## 風・水と流れ（NatureLayout。氷は terrain_boxes の種類 "ice"）。
var nature: NatureLayout = NatureLayout.new()
## 目安のクリア時間（分。ひとりで初めて遊ぶ想定。仮の値で、本人の試遊で調整する）。
## ハブの入口はこの短い順に並ぶ（2026-11-20 本人の「短い方から順番に試せるように」）。
var target_minutes: int = 0
## 仮の配置か（プレイテスト前の置き場所）。説明・ADR 用の印。
var provisional: bool = true
## スイッチの仕掛け（重さの板・扉・レバー・時の鐘・ワープの石。docs/adr/0014）。
var mechanisms: MechanismSpecs = MechanismSpecs.new()
## 最終ステージのお祝い（全員がそろってクリアすると、願いをかなえた生き物が集まる。SummitFestival）。
var festival: bool = false
## 教える場所: そこに来たとき、まだ慣れていなければ照準の下に出す短い案内（TeachHints。docs/w1-teaching.md）。
var hint_spots: Array[HintSpot] = []


## 発動方式つきの能力・禁止（ブロック・生き物に最初から付いているもの）。
class TokenSpec:
	var action: RuleAction.Kind
	var is_prohibition: bool = false
	var mode: TriggerMode.Kind = TriggerMode.Kind.NONE

	func _init(
		p_action: RuleAction.Kind,
		p_prohibition: bool = false,
		p_mode: TriggerMode.Kind = TriggerMode.Kind.NONE
	) -> void:
		action = p_action
		is_prohibition = p_prohibition
		mode = p_mode


## ブロック（launcher_direction が ZERO でなければ発射台）。key はステージ内で一意。
class BlockSpec:
	var key: String
	var cell: Vector3i
	var color: Color = Color(0.85, 0.65, 0.35)
	var tokens: Array[TokenSpec] = []
	var launcher_direction: Vector3i = Vector3i.ZERO
	## 送り届ける石の区切り（進む順）。ここに立つと、その後に島から落ちても、最初の位置でなくここへ戻る。
	var rests: Array[Vector3i] = []
	## 高さ 1 の口（箱だけが通れる）をくぐる箱。天井に触れて止まらないよう、当たり判定を 1 cm 低くする。
	var low_top := false

	func _init(p_key: String, p_cell: Vector3i) -> void:
		key = p_key
		cell = p_cell

	func is_launcher() -> bool:
		return launcher_direction != Vector3i.ZERO


## 願いを持つ生き物（いまは「高いところへ行きたい」1種だけ）。
class CreatureSpec:
	var key: String
	var position: Vector3
	var held_item: String = ""
	## 投げる力も木の実も一つだけの島では、定位置に着くまで受け取らない。
	var nest_throw_direction: Vector2i = Vector2i.ZERO
	## 同じ巣を使う仲間の定位置。巣の左上からのマス数。
	var nest_offset := Vector2i(-1, -1)
	var single_jump_only := false
	## 巣までに通るワープの石。移動とジャンプがそろったらここへ向かう。
	var warp_entry := Vector2i.MAX
	## 見た目のモデル（Creature.MODEL_WISH / MODEL_KIT）。
	var look: String = Creature.MODEL_WISH
	var tokens: Array[TokenSpec] = []
	## 願いの一文（近づいた・狙ったときに出す）。空ならクリア条件から決める（巣へ運ぶ条件があれば
	## Creature.WISH_NEST、無ければ手伝い役の一文。Creature.default_wish）。
	var wish_text: String = ""

	func _init(p_key: String, p_position: Vector3) -> void:
		key = p_key
		position = p_position


## 鐘。key はクリア条件 ACTIVATE の対象名にもなる。
class BellSpec:
	var key: String
	var position: Vector3

	func _init(p_key: String, p_position: Vector3) -> void:
		key = p_key
		position = p_position


## 置く能力・禁止。block_key が空なら世界に落ちている器（position・part・item_name を使う）、
## 空でなければそのブロックに付いた状態（mode を使う）で置く。
class PlacementSpec:
	var action: RuleAction.Kind
	var is_prohibition: bool = false
	var mode: TriggerMode.Kind = TriggerMode.Kind.NONE
	var block_key: String = ""
	var position: Vector3 = Vector3.ZERO
	var part: RuleVessel.Part = RuleVessel.Part.NONE
	var item_name: String = ""

	func _init(p_action: RuleAction.Kind, p_prohibition: bool = false) -> void:
		action = p_action
		is_prohibition = p_prohibition

	static func in_world(p_action: RuleAction.Kind, at: Vector3) -> PlacementSpec:
		var spec := PlacementSpec.new(p_action)
		spec.position = at
		return spec

	static func on_block(
		p_action: RuleAction.Kind, key: String, p_mode: TriggerMode.Kind
	) -> PlacementSpec:
		var spec := PlacementSpec.new(p_action)
		spec.block_key = key
		spec.mode = p_mode
		return spec


## 教える場所（TeachHints が、遊ぶ人がこの円の中にいて、key の操作にまだ慣れていないときだけ出す）。
## key は HintMemory の記録の名前（その操作をしたら PlayerInput が数える。docs/w1-teaching.md の表）。
class HintSpot:
	var key: String
	var position: Vector3
	var radius: float
	## キーボードの初期の表記（"F"・"Q"・"左クリック" など。いまの割り当てとパッドに置きかえて出す）
	var keyboard: String
	var text: String
	## 空でなければ、この key のブロック・生き物に能力（禁止）が付いている間だけ出す（取った後は出さない）
	var while_holding: String = ""

	func _init(
		p_key: String, p_position: Vector3, p_radius: float, p_keyboard: String, p_text: String
	) -> void:
		key = p_key
		position = p_position
		radius = p_radius
		keyboard = p_keyboard
		text = p_text


## ハブのステージ入口。area に入るとそのステージへ入れる（入り方の UI は実行時の層が決める）。
## 参加順 index のプレイヤーのホットバー（スロット順の行動）。
## 広げた地形の箱を覚える。元の地形があるマスは含めない（地形に足す前に呼ぶ）。
## 動物は「歩いて行ける中でいちばん高い所」へ向かうので、広げた所の小山がおとりになると、
## 巣が見える範囲から離れて戻れなくなる。人は自由に使えて、動物は元の範囲で考える。
func annex(boxes: Array) -> void:
	for box: Array in boxes:
		var low := box[0] as Vector3i
		var high := box[1] as Vector3i
		for x in range(low.x, high.x + 1):
			for z in range(low.z, high.z + 1):
				if not _has_terrain_column(x, z):
					annex_cells[Vector2i(x, z)] = true


func _has_terrain_column(x: int, z: int) -> bool:
	for box: Array in terrain_boxes:
		var low := box[0] as Vector3i
		var high := box[1] as Vector3i
		if x >= low.x and x <= high.x and z >= low.z and z <= high.z:
			return true
	return false


## 動物が見る高さ。広げた所を除く（もうそこに立っているなら、戻れるように除かない）。
func creature_heights(heights: Dictionary, from: Vector2i) -> Dictionary:
	if annex_cells.is_empty() or annex_cells.has(from):
		return heights
	var kept := {}
	for at: Vector2i in heights:
		if not annex_cells.has(at):
			kept[at] = heights[at]
	return kept


func loadout_for(index: int) -> Array[RuleAction.Kind]:
	var result: Array[RuleAction.Kind] = []
	if loadouts.is_empty():
		return result
	for action: RuleAction.Kind in loadouts[clampi(index, 0, loadouts.size() - 1)] as Array:
		result.append(action)
	return result


## 全員に同じホットバーを配る。
func set_loadout_for_all(actions: Array[RuleAction.Kind]) -> void:
	loadouts = [actions]


## その人数のときの補助（無ければ空）。
func helpers_for(headcount: int) -> Array[PlacementSpec]:
	var result: Array[PlacementSpec] = []
	for spec: PlacementSpec in helpers.get(headcount, []) as Array:
		result.append(spec)
	return result


func spawn_point(index: int) -> Vector3:
	return spawn_points[clampi(index, 0, spawn_points.size() - 1)]


func block(key: String) -> BlockSpec:
	for b in blocks:
		if b.key == key:
			return b
	return null


## 広場（オーバーワールド）か。ステージは広場の洞くつの地図から選ぶ（docs/adr/0027）。
func is_hub() -> bool:
	return overworld != null


## 定義の矛盾を列挙する（テスト用）。空なら正常。
func problems() -> PackedStringArray:
	var errors := PackedStringArray()
	if stage_id == "":
		errors.append("stage_id is empty")
	if spawn_points.size() < MAX_PLAYERS:
		errors.append("needs %d spawn points" % MAX_PLAYERS)
	_check_keys(errors)
	errors.append_array(mechanisms.problems(_keys(), _bell_keys()))
	var plates := PackedStringArray()
	var bells := _bell_keys()
	for plate in mechanisms.plates:
		plates.append(plate.key)
	for bell in mechanisms.timed_bells:
		bells.append(bell.key)
	var bridges := PackedStringArray()
	for door in mechanisms.doors:
		if door.inverted:
			bridges.append(door.key)
	clear_condition.validate_sources(plates, bells, errors, bridges)
	for i in MAX_PLAYERS:
		if loadout_for(i).size() > RuleLedger.HOTBAR_SIZE:
			errors.append("loadout %d exceeds the hotbar" % i)
	var placements: Array[PlacementSpec] = world_items.duplicate()
	for headcount: int in helpers:
		placements.append_array(helpers_for(headcount))
	for spec in placements:
		if spec.block_key != "" and block(spec.block_key) == null:
			errors.append("placement refers to unknown block %s" % spec.block_key)
	errors.append_array(nature.problems(terrain_boxes))
	if clear_condition.kind == ClearCondition.Kind.NONE and not is_hub():
		errors.append("a stage needs a clear condition")
	# どのステージも「島の条件＋生きている全員がゴールに集まる」（docs/adr/0011 決定 9）
	if not is_hub() and not clear_condition.goal_area().has_volume():
		errors.append("a stage needs everyone to gather at a goal")
	return errors


func _check_keys(errors: PackedStringArray) -> void:
	var seen := {}
	for key in _keys():
		if seen.has(key):
			errors.append("key %s is used twice" % key)
		seen[key] = true


func _keys() -> PackedStringArray:
	var keys := PackedStringArray()
	for b in blocks:
		keys.append(b.key)
	for c in creatures:
		keys.append(c.key)
	keys.append_array(_bell_keys())
	return keys


func _bell_keys() -> PackedStringArray:
	var keys := PackedStringArray()
	for b in bells:
		keys.append(b.key)
	return keys
