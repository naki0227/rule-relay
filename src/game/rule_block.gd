class_name RuleBlock
extends AnimatableBody3D
## 能力を受け取って自分で動くブロック。隣のブロックと一体化せず、物理も禁止も個別に解決する。
## 動きは自前の運動学（重力・1ブロック移動）で計算し、AnimatableBody3D の同期移動で反映する。
## そのため上に乗ったプレイヤーは床の速度を引き継いで運ばれる。
## プレイヤーとは衝突判定しない（collision_mask にプレイヤーを含めない）ので、乗っている人に
## 押し戻されて止まることはない。

## 効果音のための合図（音そのものは SoundBank が鳴らす）。
signal jumped
signal landed(impact_speed: float)
signal stepped

const SIZE: float = 1.0
## 地形のセルのモデル名 → 地形の種類（動くブロックにしたセルを TerrainMesher で作る。氷は Blender のモデル）。
const TERRAIN_PIECES := {"grass_cell": "grass", "rock_cell": "rock", "sandstone_cell": "sand"}

var entity_id: int = -1
var velocity_y: float = 0.0
## 参加者の画面では、ブロックはホストから受け取った位置へ動くだけ（自分では物理を計算しない）。
var remote: bool = false
## 外の力（風・氷・水。NatureTicks が毎フレーム決める）。禁止はこれを妨げない（receive_lift と同じ）。
## 落ちる速さの上限（浮く・水の中）と、水に浮いて止まっているか（浮いていれば床に立つのと同じ扱い）。
var max_fall_speed: float = INF
var afloat: bool = false

var _step_from: Vector3 = Vector3.ZERO
var _step_to: Vector3 = Vector3.ZERO
var _step_time: float = -1.0
var _warp_frame: int = -1
var _step_duration: float = Tuning.BLOCK_STEP_DURATION
## ダッシュ中（重力を受けずに北へまっすぐ進む）。
var _dashing: bool = false
## 空中で始めた1マス移動（予約した W/A/S/D。BlockMoveBuffer）。途中で塞がれたら元のマスの列へ戻す。
var _air_step: bool = false
## 一緒に1マス動いている仲間（自分を含む。範囲で渡した W/A/S/D をまとめて動かすとき。BlockMoveBuffer）。
## 仲間どうしは同じ向き・同じ速さで動くので、横の当たり判定では互いを無視する。途中で誰かが塞がれたら全員止まる。
var _step_mates: Array[RuleBlock] = []
var _mate_rids: Array[RID] = []
var _outline: MeshInstance3D
var _outline_material: StandardMaterial3D
var _label: Label3D
var _aimed: bool = false
var _assigned: bool = false
var _previewed: bool = false
var _signal_label: Label3D
## 狙いが乗った瞬間の輪郭の弾み。
var _pop: Tween
## 登る（クライミンググローブの能力）を持っているとき、底面をこの高さまで上げてつかまる。NAN なら登らない。
var _climb_bottom: float = NAN
var _remote_target: Vector3 = Vector3.ZERO
## 最後まで進み切った横の移動の向き（氷の上で同じ向きにすべり続けるため。読んだら消える）。
var _finished_step: Vector3i = Vector3i.ZERO


func _ready() -> void:
	sync_to_physics = true
	collision_layer = Tuning.LAYER_BLOCKS
	collision_mask = Tuning.LAYER_TERRAIN | Tuning.LAYER_BLOCKS
	if get_child_count() == 0:
		_build_visuals()


func setup(id: int, cell: Vector3i, color: Color, model_name: String = "ability_block") -> void:
	entity_id = id
	name = "Block%d" % id
	position = cell_center(cell)
	set_meta("color", color)
	set_meta("model", model_name)


static func cell_center(cell: Vector3i) -> Vector3:
	return Vector3(cell) + Vector3.ONE * (SIZE * 0.5)


func cell() -> Vector3i:
	var p := global_position - Vector3.ONE * (SIZE * 0.5)
	return Vector3i(roundi(p.x), roundi(p.y), roundi(p.z))


func is_moving_horizontally() -> bool:
	return _step_time >= 0.0 or _warp_frame == Engine.get_physics_frames()


## 転送フレームには物理サーバーに転送前の接触が残る。次のフレームから入力予約を解決する。
func warp_to(cell_position: Vector3) -> void:
	teleport(cell_position, 0.0)
	_warp_frame = Engine.get_physics_frames()


func is_grounded() -> bool:
	return velocity_y <= 0.0 and (afloat or test_move(global_transform, Vector3.DOWN * 0.05))


## 物理的にその行動を始められるか（能力・禁止の判定は BlockRules が先に行う）。
func is_ready_for(action: RuleAction.Kind) -> bool:
	if not is_grounded() or is_moving_horizontally():
		return false
	if action == RuleAction.Kind.JUMP or action == RuleAction.Kind.DASH:
		return true
	var dir := Vector3(RuleAction.world_direction(action)) * SIZE
	return not test_move(global_transform, dir * 0.98)


## 横の1マス移動を、いまの高さのまま始められるか（W/A/S/D の予約用。2026-11-21 本人の判断）。
## 地面にいなくてもよい。横に動いている途中なら false。落ちている最中は、次の数フレームで落ちる分だけ
## 下も含めて空いていること（縁の横に当たって途中で止まらないように）。
## mates: 一緒に動く仲間の体（その仲間は同じだけ動いて空くので、塞ぐものに数えない）。
func can_step_now(action: RuleAction.Kind, mates: Array[RID] = []) -> bool:
	if is_moving_horizontally() or _dashing:
		return false
	var dir := Vector3(RuleAction.world_direction(action)) * SIZE * 0.98
	if is_grounded():
		return _sweep(dir, mates) == null
	var drop := maxf(0.0, -velocity_y) * get_physics_process_delta_time() * 2.0
	return _sweep(dir + Vector3(0.0, -drop, 0.0), mates) == null


## 一緒に1マス動く仲間を決める（perform の直後に呼ぶ。自分を含めた全員に同じ配列を渡す）。
func set_step_mates(mates: Array[RuleBlock]) -> void:
	_step_mates = mates
	_mate_rids.clear()
	for mate in mates:
		if mate != self:
			_mate_rids.append(mate.get_rid())


## motion だけ動けるか確かめる。塞がれていれば結果（移動できた分 get_travel()）、空いていれば null。
## exclude の体は無視する（一緒に動く仲間）。
func _sweep(motion: Vector3, exclude: Array[RID]) -> PhysicsTestMotionResult3D:
	var params := PhysicsTestMotionParameters3D.new()
	params.from = global_transform
	params.motion = motion
	params.exclude_bodies = exclude
	var result := PhysicsTestMotionResult3D.new()
	if PhysicsServer3D.body_test_motion(get_rid(), params, result):
		return result
	return null


## 落ち着いているか（地面・水に立つか、登るでつかまる高さにいて、横にも動いていない）。
## 予約した W/A/S/D は、落ち着いたときに進む先が塞がれていれば失敗になる。
func is_settled() -> bool:
	if is_moving_horizontally() or _dashing:
		return false
	if is_grounded():
		return true
	var bottom := global_position.y - SIZE * 0.5
	return not is_nan(_climb_bottom) and absf(bottom - _climb_bottom) < 0.02 and velocity_y <= 0.0


## 行動を実行する。呼ぶ前に is_ready_for と BlockRules.attempt で成功を確かめること。
## high_jump: 高跳び（ジャンプブーツの能力）を持っていれば、跳ぶ高さが固定で上がる。
## stack: 同じ能力の数。ジャンプを n 個持てば到達高度が n 倍（2026-11-19 本人確定）。
func perform(action: RuleAction.Kind, high_jump: bool = false, stack: int = 1) -> void:
	if action == RuleAction.Kind.JUMP:
		var height := Tuning.BLOCK_HIGH_JUMP_HEIGHT if high_jump else Tuning.BLOCK_JUMP_HEIGHT
		velocity_y = Tuning.jump_velocity(height * Tuning.stack_factor(stack))
		jumped.emit()
		return
	stepped.emit()
	_air_step = not is_grounded()
	_step_from = global_position
	_step_time = 0.0
	if action == RuleAction.Kind.DASH:
		# ブロックのダッシュは北（W の向き）へ 3 マス×数（仮。ブロックには向きがないため）
		var cells := float(Tuning.DASH_CELLS) * Tuning.stack_factor(stack)
		_step_to = global_position + Vector3(0.0, 0.0, -cells * SIZE)
		_step_duration = cells * SIZE / Tuning.DASH_SPEED
		_dashing = true
		return
	_step_to = global_position + Vector3(RuleAction.world_direction(action)) * SIZE
	_step_duration = Tuning.BLOCK_STEP_DURATION


## 風・氷・流れに 1 マス押される（外力。禁止はこれを妨げない）。動いている途中・塞がれていれば false。
func push(direction: Vector3i, duration: float = Tuning.BLOCK_STEP_DURATION) -> bool:
	if is_moving_horizontally() or _dashing:
		return false
	var dir := Vector3(direction) * SIZE
	if test_move(global_transform, dir * 0.98):
		return false
	_air_step = false
	_step_from = global_position
	_step_to = global_position + dir
	_step_time = 0.0
	_step_duration = duration
	return true


## 最後まで進み切った横の移動の向き（無ければ ZERO）。一度読むと消える。
func consume_finished_step() -> Vector3i:
	var dir := _finished_step
	_finished_step = Vector3i.ZERO
	return dir


## 氷のセルから動くブロックにしたものか（上に乗るとすべる。NatureField.is_ice）。
func is_ice() -> bool:
	return String(get_meta("model", "")) == "ice_cell"


## 下から押し上げられたとき（外力）。禁止はこれを妨げない。
func receive_lift(upward_velocity: float) -> void:
	velocity_y = maxf(velocity_y, upward_velocity)


## チェックポイント復元用。運動学の同期を切って瞬間移動する。
func teleport(target: Vector3, new_velocity_y: float) -> void:
	sync_to_physics = false
	global_position = target
	sync_to_physics = true
	velocity_y = new_velocity_y
	_step_time = -1.0
	_dashing = false
	_air_step = false
	_finished_step = Vector3i.ZERO
	_step_mates = []
	_mate_rids.clear()


## チェックポイント用。1ブロック移動の途中で保存しても、復元後に同じ動きの続きをして
## マス目に収まるよう、移動の始点・終点・経過時間も残す。
func capture_state() -> Dictionary:
	return {
		"position": global_position,
		"velocity_y": velocity_y,
		"step_from": _step_from,
		"step_to": _step_to,
		"step_time": _step_time,
	}


func restore_state(state: Dictionary) -> void:
	teleport(state["position"] as Vector3, float(state["velocity_y"]))
	_step_from = state.get("step_from", global_position) as Vector3
	_step_to = state.get("step_to", global_position) as Vector3
	_step_time = float(state.get("step_time", -1.0))


## 照準が当たっているとき（黄）。付与先の赤い輪郭とは色と太さで区別する。
func set_highlight(on: bool) -> void:
	var started := on and not _aimed
	_aimed = on
	_update_outline()
	if started and not _assigned and _outline != null and is_inside_tree():
		# 狙いが乗った瞬間だけ、輪郭が少し大きく出て締まる（狙えたことを見せる。ADR 0022）
		_outline.scale = Vector3.ONE * 1.07
		_pop = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_pop.tween_property(_outline, "scale", Vector3.ONE * 0.97, 0.16)


func show_tokens(tokens: Array[RuleToken]) -> void:
	if _label == null:
		return
	_assigned = false
	# 範囲で受け取ったものは、ブロックごとには出さない（範囲の円と中心のアイコン1つで示す。RangePreview）。
	# 地面に範囲で渡すと数十のセルが受け取るので、セルごとの枠・アイコン・文字が重なって読めなかった
	var own: Array[RuleToken] = []
	for t in tokens:
		if t.is_range:
			continue
		own.append(t)
		_assigned = _assigned or (t.vessel_id != -1 and not t.is_prohibition)
	_update_outline()
	# 持っている能力・禁止を、ブロックの上に器のアイコンで並べる（文字より重なりにくい）。
	# 禁止は赤い輪と斜線の形で、能力の下には発動方式を小さく書く
	for child in _label.get_children():
		child.queue_free()
	var count := own.size()
	for i in count:
		var t := own[i]
		var icon := Sprite3D.new()
		icon.texture = ItemIcons.for_token(t)
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.pixel_size = 0.0032
		icon.no_depth_test = true
		icon.render_priority = 1
		icon.position = Vector3((float(i) - float(count - 1) * 0.5) * 0.46, 0.0, 0.0)
		_label.add_child(icon)
		if not t.is_prohibition:
			var note := Label3D.new()
			note.text = TriggerMode.label(t.mode)
			note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			note.pixel_size = 0.0035
			note.font = UiTheme.font(600)
			note.font_size = 36
			note.modulate = UiTheme.INK
			note.outline_modulate = Color(UiTheme.CREAM, 0.95)
			note.outline_size = 12
			note.no_depth_test = true
			note.render_priority = 2
			note.position = Vector3(0.0, -0.27, 0.0)
			icon.add_child(note)


func _physics_process(delta: float) -> void:
	if remote:
		# 運動学の同期を残したまま動かすので、乗っている参加者のアバターも運ばれる
		global_position = global_position.lerp(_remote_target, minf(1.0, delta * 20.0))
		return
	_integrate_vertical(delta)
	_integrate_horizontal(delta)


## 参加者の画面で、ホストから受け取った位置を目指す。大きくずれたらすぐ合わせる。
func set_remote_target(at: Vector3) -> void:
	if not remote or at.distance_to(global_position) > 3.0:
		teleport(at, 0.0)
	_remote_target = at


## 登る: 隣のマス（東西南北）でいちばん高い上面まで、自分の上面がそろう高さへ登ってつかまる
## （2026-11-19 本人の判断。例: 高さ 1・3・[1]・2 の [1] に渡すと、左の 3 の高さまで登る。両側の高さにはならない）。
## target_bottom は底面の高さ。NAN を渡すと登るのをやめ、重力で落ちる。
func set_climb_target(target_bottom: float) -> void:
	_climb_bottom = target_bottom


func is_climbing() -> bool:
	return not is_nan(_climb_bottom) and global_position.y - SIZE * 0.5 < _climb_bottom + 0.01


func _integrate_vertical(delta: float) -> void:
	if _dashing or _integrate_climb(delta):
		return
	velocity_y = maxf(velocity_y - Tuning.GRAVITY * delta, -max_fall_speed)
	var motion := Vector3(0.0, velocity_y * delta, 0.0)
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, motion, hit):
		global_position += motion
		return
	var travel := hit.get_travel()
	if velocity_y > 0.0:
		var above := hit.get_collider() as RuleBlock
		if above != null:
			# 上のブロックを押し上げ、次のフレームから一緒に上がる
			above.receive_lift(velocity_y)
	global_position += travel
	if velocity_y < -3.0:
		landed.emit(-velocity_y)
	velocity_y = 0.0


## 登っている・つかまっているなら重力の代わりに上へ動かし、true を返す。
func _integrate_climb(delta: float) -> bool:
	if is_nan(_climb_bottom) or velocity_y > 0.0:
		return false  # 跳んでいる最中は登らない
	var bottom := global_position.y - SIZE * 0.5
	if bottom > _climb_bottom + 0.01:
		return false  # つかまる高さより上にいる（重力で降りてくる）
	velocity_y = 0.0
	var rise := minf(Tuning.CLIMB_SPEED * delta, _climb_bottom - bottom)
	if rise <= 0.0:
		# つかまっている。落ちてきて 1 cm 未満だけ上で止まったら、ぴったりの高さに直す
		# （浮いた筏の上面が岸より 1 mm 高いと、岸から横に来るブロックが引っかかる）
		if rise < 0.0 and not test_move(global_transform, Vector3(0.0, rise, 0.0)):
			global_position.y += rise
		return true
	var motion := Vector3(0.0, rise, 0.0)
	var hit := KinematicCollision3D.new()
	if test_move(global_transform, motion, hit):
		global_position += hit.get_travel()  # 頭上が塞がれたらそこで止まる
	else:
		global_position += motion
	return true


func _integrate_horizontal(delta: float) -> void:
	if _step_time < 0.0:
		return
	_step_time = minf(_step_time + delta, _step_duration)
	var t := _step_time / _step_duration
	var target := _step_from.lerp(_step_to, t)
	var motion := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	var hit := _sweep(motion, _mate_rids)
	if hit != null:
		# 途中で塞がれたら止まる（P0 ではブロックが横に押し合わない）。空中で始めた移動は、マス目から
		# ずれたまま落ちないよう、元のマスの列へ戻す（その列は落ちてくる間ずっと通ってきた場所なので空いている）
		var offset := Vector3.ZERO if _air_step else global_position + hit.get_travel() - _step_from
		if _step_mates.is_empty():
			_halt_at(Vector3(offset.x, 0.0, offset.z))
			return
		# 仲間と一緒に動いていたら、全員を同じだけ進んだ所で止める（形を崩さない・重ならない）
		for mate: RuleBlock in _step_mates.duplicate():
			if is_instance_valid(mate):
				mate._halt_at(Vector3(offset.x, 0.0, offset.z))
		return
	global_position += motion
	if _step_time >= _step_duration:
		_step_time = -1.0
		_dashing = false
		_step_mates = []
		_mate_rids.clear()
		var moved := _step_to - _step_from
		_finished_step = Vector3i(signi(roundi(moved.x)), 0, signi(roundi(moved.z)))


## 1マス移動を、始点から offset だけ進んだ位置で止める（空中で始めた移動は元の列へ戻す）。
func _halt_at(offset: Vector3) -> void:
	if _step_time < 0.0:
		return
	var back := Vector3.ZERO if _air_step else offset
	global_position = Vector3(_step_from.x + back.x, global_position.y, _step_from.z + back.z)
	_step_time = -1.0
	_dashing = false
	_step_mates = []
	_mate_rids.clear()


## 範囲プレビューの対象になっているか（右クリックを押している間）。見た目はブロックごとには出さず、
## 範囲の円板（RangePreview）で示す。
func set_preview(on: bool) -> void:
	_previewed = on


func is_previewed() -> bool:
	return _previewed


func _update_outline() -> void:
	if _outline == null:
		return
	if _pop != null and _pop.is_valid():
		_pop.kill()
	_outline.visible = _aimed or _assigned
	_outline_material.albedo_color = Color("#d9483b") if _assigned else UiTheme.SUN
	_outline.scale = Vector3.ONE * (1.0 if _assigned else 0.97)


## 地形から動くブロックにしたセルの見た目: その地形のひとかたまり（TerrainMesher.build_piece。草のかさを
## かぶった土・岩）。色はその場所の BiomeStyle。地形のセルのモデルでなければ null（Blender のモデルを使う）。
func _terrain_piece(model_name: String) -> Node3D:
	var kind := String(TERRAIN_PIECES.get(model_name, ""))
	if kind == "":
		return null
	var world := get_parent() as GameWorld
	var style := Biome.style(Biome.Id.MEADOW)
	if world != null and world.terrain != null:
		style = world.terrain.style_for(cell())
	var piece := Node3D.new()
	var view := MeshInstance3D.new()
	view.name = "Piece"
	view.mesh = TerrainMesher.build_piece(kind, style)
	piece.add_child(view)
	return piece


## 当たり判定の上だけを 1 cm 低くする（高さ 1 の口をくぐる箱。StageDef.BlockSpec.low_top）。
func lower_top() -> void:
	for child in get_children():
		var shape := child as CollisionShape3D
		if shape != null and shape.shape is BoxShape3D:
			(shape.shape as BoxShape3D).size.y = SIZE * 0.99
			shape.position.y = -SIZE * 0.005


func _build_visuals() -> void:
	var color: Color = get_meta("color", Color(0.85, 0.65, 0.35))
	# 見た目は Blender のモデル（art/source/*.blend）。能力のブロックは各面のパネルをブロックの色にする。
	# 地形から動くブロックにしたセルは、その種類のセルの形（grass_cell など）
	var model_name := String(get_meta("model", "ability_block"))
	var model := _terrain_piece(model_name)
	if model == null:
		model = ModelLibrary.instantiate(model_name)
	model.name = "Model"
	if model_name == "ability_block":
		ModelLibrary.tint_material(model, "Panel", color)
	add_child(model)

	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	# 横は少しだけ細くする。となりの地形と面がぴったり接していると、物理エンジン（Jolt）の
	# 動きの判定が、最初から重なっているとみなして床を見落とした（地形のセルを動くブロックにしたとき）
	box_shape.size = Vector3(SIZE * 0.98, SIZE, SIZE * 0.98)
	shape.shape = box_shape
	add_child(shape)

	# 付与先の表示: 少し大きい箱の裏面だけを赤で描く（反転ハル）。色だけに頼らず文字ラベルも併用する
	_outline = MeshInstance3D.new()
	var outline_box := BoxMesh.new()
	outline_box.size = Vector3.ONE * (SIZE * 1.08)
	_outline_material = StandardMaterial3D.new()
	_outline_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_outline_material.cull_mode = BaseMaterial3D.CULL_FRONT
	outline_box.material = _outline_material
	_outline.mesh = outline_box
	_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_outline.visible = false
	add_child(_outline)

	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0.0, SIZE * 0.95 + 0.12, 0.0)
	_label.pixel_size = 0.005
	_label.font = UiTheme.medium()
	_label.font_size = 40
	_label.modulate = UiTheme.INK
	_label.outline_modulate = Color(UiTheme.CREAM, 0.95)
	_label.outline_size = 14
	_label.no_depth_test = true
	add_child(_label)


# --- 音波（企画書 5.2 信号・5.4 音源） ---------------------------------------


## 発射台にする（「投げる」を渡すと direction へ玉を撃つ）。モデル（launcher.glb）の筒と矢印は +X 向きなので、
## 撃つ方角へ回す。撃つ向きの札も付ける。
func make_launcher(direction: Vector3i) -> void:
	var model := get_node_or_null("Model") as Node3D
	if model != null:
		model.rotation.y = atan2(-float(direction.z), float(direction.x))
	var note := Label3D.new()
	note.text = "発射台 → %s" % _direction_name(direction)
	note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	note.position = Vector3(0.0, SIZE * 0.5 + 0.35, 0.0)
	note.pixel_size = 0.004
	note.font = UiTheme.font(700, 2)
	note.font_size = 36
	note.modulate = UiTheme.INK
	note.outline_modulate = Color(UiTheme.CREAM, 0.95)
	note.outline_size = 12
	add_child(note)


static func _direction_name(direction: Vector3i) -> String:
	match direction:
		Vector3i(0, 0, -1):
			return "北"
		Vector3i(0, 0, 1):
			return "南"
		Vector3i(1, 0, 0):
			return "東"
	return "西"


## 信号方式の能力を持つときの表示: 受信中（音波が届いて動く）／休止中（届かず止まっている）。
func set_signal_state(has_signal: bool, receiving: bool) -> void:
	if not has_signal:
		if _signal_label != null:
			_signal_label.visible = false
		return
	if _signal_label == null:
		_signal_label = Label3D.new()
		_signal_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_signal_label.position = Vector3(0.0, SIZE * 0.95 + 0.55, 0.0)
		_signal_label.pixel_size = 0.0035
		_signal_label.font = UiTheme.font(700, 2)
		_signal_label.font_size = 36
		_signal_label.outline_modulate = Color(UiTheme.CREAM, 0.95)
		_signal_label.outline_size = 12
		_signal_label.no_depth_test = true
		_signal_label.render_priority = 2
		add_child(_signal_label)
	_signal_label.visible = true
	_signal_label.text = "♪ 受信中" if receiving else "休止中（音が届かない）"
	_signal_label.modulate = UiTheme.LEAF.darkened(0.25) if receiving else UiTheme.INK_FAINT
