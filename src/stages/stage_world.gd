class_name StageWorld
extends GameWorld
## StageDef から組み立てた島（ハブもステージも）。ルール・物理・操作は GameWorld のまま。
## チェックポイント・死亡・クリアは PartyDirector が受け持つので、1人用の
## 「F で保存」「落ちたら保存した時点へ戻る」はここでは使わない。
## ブロック・生き物は定義の順に作るので、entity_id は StageLoadout.register_entities と同じになる。

## チェックポイントの台座の上で F を押したとき（全員復活の操作）。
signal personal_best(time_text: String)
signal checkpoint_interacted(player_id: int, checkpoint_id: String)
## 自分が広場の洞くつの奥（地図が開く箱）に歩いて入ったとき（docs/adr/0027。自分の画面だけ。地図を開く）。
signal cave_entered(world_id: String)
## 帰り道の台座で F を押したとき（広場へ戻す）。
signal return_chosen(player_id: int)
## 広場の小さな発見の場所に、自分が入ったとき（知らせを出すだけ）。
signal secret_found(key: String)

## 草地や岩壁とは別に、金縁の能力ブロックを埋め込む場所。未指定の島には置かない。
## 通常の台は def.blocks。ここでは押し出すまで地面と一体の足場だけを扱う。
const INLAYS := {
	"w1_lift_steps": [Vector3i(-1, 1, -7)],
	"w1_push_path":
	[
		Vector3i(-2, 1, -1),
		Vector3i(-1, 1, -1),
		Vector3i(5, 1, -1),
		Vector3i(0, 1, -6),
		Vector3i(5, 2, -8)
	],
	"w2_echo_bells": [Vector3i(-1, -1, 0), Vector3i(-1, 1, -7)],
	"w2_rolling_shots": [Vector3i(-4, 1, -5)],
	"w2_timed_bells": [Vector3i(8, -1, 1), Vector3i(10, -1, 1)],
	"windy_ridge": [Vector3i(0, -1, -6), Vector3i(-5, 3, -15)],
	"ban_garden": [Vector3i(2, -1, 3), Vector3i(5, 1, -13), Vector3i(0, -1, -3)],
	"long_expedition": [Vector3i(8, 4, -35)],
	"w5_first_signs": [Vector3i(-3, -1, -2), Vector3i(8, -1, 4)],
	"w5_ice_garden": [Vector3i(-7, -1, 7)],
	"w7_summit_3": [Vector3i(6, -1, 2)],
	"w7_summit_6": [Vector3i(6, -1, -43)],
	"o2_1": [Vector3i(10, 1, 0)],
	"o2_2": [Vector3i(2, 5, -20)],
	"o2_3": [Vector3i(4, 1, -22), Vector3i(-4, 5, -25)],
	"o2_4": [Vector3i(0, 1, -20)],
}

const CHECKPOINT_RADIUS: float = 1.3
## 地図を閉じたときに立つ、洞くつの口の面からのきょり（m）と、そのあと地図が開かない秒数
const STEP_OUT: float = 1.6
const STEP_OUT_COOLDOWN: float = 0.6
## 帰り道の門の上に浮かべる文字の高さ（門の吊り札より上）。
const GATE_LABEL_HEIGHT: float = 2.95

var def: StageDef
## ステージの key → 台帳の entity_id。
var entity_ids: Dictionary = {}
## 鐘の key → 鐘（ACTIVATE のクリア条件用）。
var bells_by_key: Dictionary[String, Bell] = {}
## 鳴らされた鐘など、作動した仕掛けの key。
var activated: PackedStringArray = PackedStringArray()
## 見つけた広場の発見（この島にいる間だけ覚える。出入りするとまた見つけられる）。
var found_secrets: PackedStringArray = PackedStringArray()
## 洞くつの地図が開かない残りの秒数（広場に来た直後・洞くつから外へ出た直後。CaveReturn.GRACE）。
var cave_cooldown: float = CaveReturn.GRACE
## メニューの「チェックポイントからやり直す」を全員リセットの投票にする（PartyDirector が渡す）。
var vote_request: Callable = Callable()
## メニューの「このステージを最初から」（PartyDirector が渡す。ひとり・ホストならすぐ、参加者は投票）。
var restart_request: Callable = Callable()
## 自分がいま入っている洞くつの奥（入った瞬間だけ地図を開く。出るまでは開き直さない）。
var _in_cave: String = ""
var _cave_seen: bool = false


## add_child の前に呼ぶ。
func setup(stage: StageDef) -> void:
	def = stage
	name = "Stage_%s" % stage.stage_id


func _ready() -> void:
	super._ready()
	# チェックポイント・落下は PartyDirector が受け持つ（GameWorld の1人用の保存と復元を使わない）
	networked = true
	PrototypeIsland.build_environment(self)
	if def.overworld == null and WorldLook.of(self) != null:
		WorldLook.of(self).apply_style(Biome.style_for_stage(def.stage_id))  # ワールドごとの空と光
	build_terrain(
		def.terrain_boxes,
		def.fixed_cells,
		terrain_style_lookup(def),
		(
			INLAYS.get(def.stage_id, [])
			if def.variant.mode() == StageVariant.Mode.CLASSIC
			else def.inlays
		)
	)
	if def.overworld == null:
		# まわりの遠い景色・島の下・空の飾り・縁の小物（見た目だけ。当たり判定なし。docs/adr/0026）
		BiomeScenery.build_stage(self, def, Biome.style_for_stage(def.stage_id))
		if terrain.skin != null and WorldLook.of(self) != null:
			VolcanoRock.clear_the_caves(def, WorldLook.of(self).environment)
	SpatialLandmarks.build(self, def)
	SpatialRamps.build(self, def.spatial_ramps)
	NatureBuilder.build(self, def.nature)
	for b in def.blocks:
		var block := (
			add_launcher(b.cell, b.launcher_direction)
			if b.is_launcher()
			else add_block(b.cell, b.color)
		)
		if b.low_top:
			block.lower_top()
		entity_ids[b.key] = block.entity_id
		if not b.rests.is_empty():
			rest_cells[block.entity_id] = b.rests.duplicate()
	for c in def.creatures:
		var creature := add_creature(c.position, WorldCast.model_for(def.stage_id, c))
		creature.dress_for_world(Biome.for_stage(def.stage_id))
		creature.survey = func(at: Vector2i, radius: int) -> Dictionary:
			return def.creature_heights(survey_heights(at, radius, creature.global_position.y), at)
		creature.held_item = c.held_item
		creature.nest_throw_direction = c.nest_throw_direction
		creature.nest_offset = c.nest_offset
		creature.single_jump_only = c.single_jump_only
		creature.warp_entry = c.warp_entry
		entity_ids[c.key] = creature.entity_id
		# 願いの行き先（巣）と一文。行き先には薄い光の柱を立てる（WishMarker）
		creature.wish_box = def.clear_condition.carry_area(c.key)
		creature.seek_own_nest = def.variant.mode() != StageVariant.Mode.CLASSIC
		var nest := creature.wish_box.has_volume()
		var default_wish := Creature.default_wish(nest, c.held_item)
		creature.set_wish_text(c.wish_text if c.wish_text != "" else default_wish)
		if nest:
			WishMarker.attach(self, creature)
	for spec in def.bells:
		var bell := add_bell(spec.position)
		bells_by_key[spec.key] = bell
		bell.rang.connect(func() -> void: _mark_activated(spec.key))
	MechanismSet.build(self, def.mechanisms)  # 重さの板・扉・レバー・時の鐘・ワープの石（docs/adr/0014）
	# 鳴らすことが目的の鐘（時の鐘も）には、巣とは別の色の光の柱を立てる（鳴ったら消える。BellBeam）
	for key in def.clear_condition.activate_keys():
		if bells_by_key.has(key):
			BellBeam.attach(self, bells_by_key[key], key)
	for i in def.checkpoints.size():
		_add_pad(def.checkpoints[i], "チェックポイント", "checkpoint_pad", 1.9)
	for pad in def.return_pads:
		_add_pad(
			pad, "広場へ戻る（%s）" % InputMode.token(&"interact"), "entrance_gate", GATE_LABEL_HEIGHT
		)
	# 広場の町・洞くつの口・住む生き物・建物（OverworldDressing）
	if def.overworld != null:
		OverworldDressing.build(self, def.overworld)
	var goal := def.clear_condition.goal_area()
	if goal.has_volume():
		_add_goal_marker(goal)
	if def.festival:
		SummitFestival.build(self, goal)  # 最終ステージのお祝い（見た目と知らせだけ）
	spawn_player(def.spawn_point(0))
	if not def.spatial_arrival_route.is_empty():
		# 横向き・奥向きの到着場でも、初めは明かりのある出入口を正面にする。
		var inward := def.spatial_arrival_route[0] - def.spawn_point(0)
		camera_rig.yaw = atan2(-inward.x, -inward.z)
		player.view_yaw = camera_rig.yaw
	if def.first_look.is_finite():
		camera_rig.look_toward(def.first_look - def.spawn_point(0))
		player.view_yaw = camera_rig.yaw
	if def.stage_id == StageCatalog.INTRO_ID:
		IntroMeadow.new().plant(self)


## 地形の見た目の値（docs/adr/0024）: 広場は場所（地方）ごと、ステージはそのワールドのバイオーム。
static func terrain_style_lookup(stage: StageDef) -> Callable:
	if stage.overworld != null:
		return func(cell: Vector3i) -> BiomeStyle:
			return Biome.style(Biome.for_hub_position(Vector3(cell) + Vector3(0.5, 0.5, 0.5)))
	var style := Biome.style_for_stage(stage.stage_id)
	return func(_cell: Vector3i) -> BiomeStyle: return style


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if def.overworld != null and player != null:
		_check_secrets()
		_check_caves(delta)


## 自分が洞くつの奥に歩いて入った瞬間に、そのワールドの地図を開く（ボタンは要らない）。来た直後・外へ出た直後の
## cave_cooldown の間と、入ったまま（地図を閉じても出るまで）は開かない。協力中も各自の画面で開く。
func _check_caves(delta: float) -> void:
	cave_cooldown = maxf(0.0, cave_cooldown - delta)
	var inside := def.overworld.cave_at(player.global_position)
	if not _cave_seen:
		_cave_seen = true
		_in_cave = inside  # 入った状態で始まった（戻った・作り直した）ら、一度出るまで開かない
		return
	if inside != "" and inside != _in_cave and cave_cooldown <= 0.0:
		_in_cave = inside
		cave_entered.emit(inside)
		return
	_in_cave = inside


## 地図を閉じたら、その洞くつの口の外へ一歩出る（口に背を向けて外を見る）。自分の画面の自分だけを動かす。
func step_out_of_cave(world_id: String) -> void:
	var cave := def.overworld.cave(world_id) if def.overworld != null else null
	if cave == null or player == null:
		return
	var ahead := Basis(Vector3.UP, cave.facing) * Vector3.FORWARD
	player.global_position = cave.position + ahead * STEP_OUT + Vector3(0.0, 0.05, 0.0)
	player.velocity = Vector3.ZERO
	CaveReturn.face(self, cave.facing)
	_in_cave = ""
	cave_cooldown = STEP_OUT_COOLDOWN


## 自分が広場の発見の場所に入ったら、一度だけ知らせる（ルールは何も変えない）。
func _check_secrets() -> void:
	for secret in def.overworld.secrets:
		if found_secrets.has(secret.key) or not secret.area.has_point(player.global_position):
			continue
		found_secrets.append(secret.key)
		message_posted.emit(secret.text)
		sound_requested.emit(&"goal", player.global_position, false)
		secret_found.emit(secret.key)


## プレイヤーの出現位置（プレイヤー ID の順に 4 か所）。
func spawn_for(player_id: int) -> Vector3:
	var seat := def.variant.seats.find(player_id)
	return def.spawn_point(seat if seat >= 0 else player_id - RuleLedger.PLAYER_ID)


## プレイヤーが立っているチェックポイント（無ければ ""）。
func checkpoint_at(at: Vector3) -> String:
	for i in def.checkpoints.size():
		var flat := at - def.checkpoints[i]
		flat.y = 0.0
		if flat.length() <= CHECKPOINT_RADIUS and absf(at.y - def.checkpoints[i].y) < 1.0:
			return "cp%d" % i
	return ""


## チェックポイントの位置（"cp0" など。知らなければ出現地点）。
func checkpoint_position(checkpoint_id: String) -> Vector3:
	var index := int(checkpoint_id.trim_prefix("cp")) if checkpoint_id.begins_with("cp") else -1
	if index >= 0 and index < def.checkpoints.size():
		return def.checkpoints[index]
	return def.spawn_point(0)


## 1人用の「F で保存」の代わり: 台座の上の F は全員復活、帰り道の台座の F は広場へ戻る。
## 足もとに拾える物があるとき・手の届く物を狙っているときは、そちらを優先する（台座より先）。
func interact(target: Node3D) -> void:
	if not replica and player != null and MechanismSet.try_interact(self):
		return  # 手の届くレバーを倒した
	if replica or player == null or _has_something_to_handle(target):
		super.interact(target)
		return
	var cp := checkpoint_at(player.global_position)
	if cp != "":
		checkpoint_interacted.emit(acting_id(), cp)
		return
	if _near_any(def.return_pads, player.global_position):
		return_chosen.emit(acting_id())
		return
	super.interact(target)


## GameWorld の「F でチェックポイントに保存」を使わない。
func is_on_checkpoint() -> bool:
	return false


## メニューの「チェックポイントからやり直す」は、全員リセットの投票になる（1人なら自分の1票で成立）。
## restore_previous_checkpoint はメニューから外した（docs/adr/0020）が、GameWorld と同じ呼び口として残す。
func restore_checkpoint() -> void:
	if vote_request.is_valid():
		vote_request.call()


func restore_previous_checkpoint() -> bool:
	restore_checkpoint()
	return true


func restart_island() -> void:
	if restart_request.is_valid():
		restart_request.call()


func can_restore_previous_checkpoint() -> bool:
	return true


## クリア条件の判定に渡す世界の様子（ClearCondition.is_met の形）。
## positions は正式参加者（players）のアバターの位置、active は生きて操作している人。
func clear_snapshot(players: PackedInt32Array, active: PackedInt32Array) -> Dictionary:
	var positions := {}
	var grounded := PackedInt32Array()
	for player_id in players:
		var avatar := avatar_of(player_id)
		if avatar != null:
			positions[player_id] = avatar.global_position
			var standing := avatar.remote_on_floor if avatar.puppet else avatar.is_on_floor()
			if standing:
				grounded.append(player_id)
	var entities := {}
	var resting := PackedStringArray()
	var current := def.variant.mode() != StageVariant.Mode.CLASSIC
	for key: String in entity_ids:
		var id := int(entity_ids[key])
		if blocks.has(id):
			entities[key] = blocks[id].global_position
			if current and _seated(blocks[id]):
				resting.append(key)
		elif creatures.has(id):
			entities[key] = creatures[id].global_position
			if current and creatures[id].is_on_floor():
				resting.append(key)
	var result := {
		"positions": positions,
		"grounded": grounded,
		"active": active,
		"entities": entities,
		"activated": _completed_mechanisms(),
		"supported": _supported_plates() if current else PackedStringArray(),
	}
	# 比較用の旧配置は従来のまま。新配置では、巣を通過した一瞬ではなく着地を待つ。
	if current:
		result["resting"] = resting
	return result


## 鳴った鐘と、今、渡れる橋。レバー・時限鐘・荷重のどれで道を残してもよい。
func _completed_mechanisms() -> PackedStringArray:
	var mechanisms := MechanismSet.of(self)
	if mechanisms == null or def.variant.mode() == StageVariant.Mode.CLASSIC:
		return activated
	var done := activated.duplicate()
	for door in mechanisms.doors:
		if door.spec.inverted and door.is_closed():
			done.append(door.spec.key)
	return done


func _seated(block: RuleBlock) -> bool:
	return not block.is_moving_horizontally() and block.is_grounded()


## 一時的に人が踏んで道を出す遊びを残しつつ、荷を置く課題は荷重そのもので判定する。
## 一度踏んだ履歴・開いた扉・特定の箱の名前ではない。金縁から出した石や動物も同じ重さ。
func _supported_plates() -> PackedStringArray:
	var found := PackedStringArray()
	var mechanisms := MechanismSet.of(self)
	if mechanisms == null:
		return found
	for plate in mechanisms.plates:
		if not plate.pressed:
			continue
		var weight := 0.0
		# 金縁から切り出した石は entity_ids に無い。初期配置に限らず板上の実体を見る。
		for id in blocks:
			var block := blocks[id]
			var feet := block.global_position - Vector3.UP * RuleBlock.SIZE * 0.5
			if plate.covers(feet) and _seated(block):
				weight += BodyTraits.weight_units(ledger, id)
		for id in creatures:
			var creature := creatures[id]
			if plate.covers(creature.global_position) and creature.is_on_floor():
				weight += BodyTraits.weight_units(ledger, id)
		if weight >= plate.spec.required_weight:
			found.append(plate.spec.key)
	return found


func _has_something_to_handle(target: Node3D) -> bool:
	if nearest_world_item() != null:
		return true
	if WorldQueries.nearest_dropped(ledger, player.global_position) != -1:
		return true
	if target is TerrainCell:
		# 地形のセルは、F で何かできる（能力が付いている）ときだけ。照準はいつも地面や壁のどこかに当たるので、
		# 手が届くだけで優先すると、旧ポータルの後ろの壁を狙ったまま F を押して入れなかった（2026-12-01 の試遊）。現在は台座・戻り台の優先に適用する
		return can_interact_with(target)
	# ブロック・生き物・鐘は、狙っていれば F の相手（取り合いで先に取られていても、台座の F に化けない）
	return target != null and is_within_reach(target)


func _near_any(points: Array[Vector3], at: Vector3) -> bool:
	for p in points:
		var flat := at - p
		flat.y = 0.0
		if flat.length() <= CHECKPOINT_RADIUS and absf(at.y - p.y) < 1.0:
			return true
	return false


func _mark_activated(key: String) -> void:
	if not activated.has(key):
		activated.append(key)


## ゴールの目印（旗と四隅の灯り、床の板）。当たり判定は持たない（光線も遮らない）。
func _add_goal_marker(goal: AABB) -> void:
	var marker := GoalMarker.new()
	marker.setup(goal)
	add_child(marker)
	var label_at := marker.position + Vector3(0.0, 3.4, 0.0)
	# 「全員で」は目的の一覧（協力中は「全員でゴールへ」）が言う。ひとりで遊ぶ人に「全員で」と見せない
	PrototypeIsland.add_label(self, label_at, "ゴール")


func _add_pad(at: Vector3, text: String, model_name: String, label_height: float) -> void:
	var pad := ModelLibrary.instantiate(model_name)
	pad.position = at
	add_child(pad)
	var sign := PrototypeIsland.add_label(self, at + Vector3(0.0, label_height, 0.0), text)
	if model_name == "checkpoint_pad":
		sign.hide_near_player = self
