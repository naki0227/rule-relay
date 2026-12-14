class_name IntroMeadow
extends Node3D
## 1-1 の台を中心に、花が左右に波のように咲く。飾りだけで、照準や足場には影響しない。
## 協力時は他の人のブロックの音も同じ合図になる。

const PERCH := Vector3i(-1, 1, -6)
const PETALS := 32
const COLORS := [Color("ffcf53"), Color("fff8dc"), Color("ff99aa"), Color("f9eaa5")]

var _guest: Node3D
var _bunny: RigAnimator
var _greeted := false
var _reaction_left := 0.0
var _petals: MultiMeshInstance3D
var _flight := -1.0
var _missed := false
var _clue_shown := false
var _celebrated := false
var _world: StageWorld
var _beds: Dictionary[Vector3i, Node3D] = {}
var _wave: Tween


func plant(world: StageWorld) -> void:
	_world = world
	name = "IntroMeadow"
	world.add_child(self)
	world.player.jumped.connect(_on_jump)
	world.player.landed.connect(_on_land)
	_guest = ModelLibrary.instantiate("critter_bunny")
	_guest.position = Vector3(PERCH) + Vector3(0.42, 1.0, 0.55)
	_guest.rotation.y = PI
	add_child(_guest)
	_bunny = RigAnimator.new(_guest)
	_build_petals()
	for side: int in [-1, 1]:
		for distance in range(2, 6):
			_bed(Vector3i(distance * side, 1, -6), 0.44 + distance * 0.09)
			_bed(Vector3i(distance * side, -1, -5), 0.42 + distance * 0.08)
		for z: int in [-3, 0, 3, 5]:
			_bed(Vector3i(4 * side, -1, z), 0.78)
	world.sound_requested.connect(_on_sound)
	_process(0.0)


func _bed(cell: Vector3i, factor: float) -> void:
	if not _world.terrain.has_cell(cell):
		return
	var bed := Node3D.new()
	bed.position = Vector3(cell) + Vector3(0.5, 1, 0.5)
	add_child(bed)
	_beds[cell] = bed
	var bush := ModelLibrary.instantiate("decor_flower_bush")
	bush.scale = Vector3.ONE * factor
	bush.rotation.y = cell.x * 1.7
	bed.add_child(bush)
	for i in 3:
		var flower := ModelLibrary.instantiate("grass_tuft" if i == 1 else "flower")
		flower.position = Vector3((i - 1) * 0.34, 0, 0.29 + 0.08 * sin(cell.x + i))
		flower.scale = Vector3.ONE * (0.85 + 0.15 * i)
		bed.add_child(flower)


func _process(delta: float) -> void:
	if _flight >= 0.0:
		_flight -= delta
		var p := _world.player
		if p.is_on_floor() and p.global_position.y >= 1.95 and p.global_position.z < -5.0:
			_flight = -1.0
			_celebrated = true
			_bloom(p.global_position)
			_react(RigAnimator.HAPPY, 2.5)
	_watch_player(delta)
	# 地形を動かしたらその場所の花も隠す。復元時には元に戻す。
	for cell in _beds:
		_beds[cell].visible = (
			_world.terrain.has_cell(cell) and not _world.terrain.has_cell(cell + Vector3i.UP)
		)


func _on_sound(event: StringName, at: Vector3, positional: bool) -> void:
	if event != &"block_jump" or not positional:
		return
	var lift := _lift()
	if is_instance_valid(lift) and at.distance_to(lift.global_position) < 0.4:
		if not _celebrated and FloorBans.blocks_under(_world.player).has(lift):
			_flight = 1.6
	if _wave != null:
		_wave.kill()
	_wave = create_tween().set_parallel()
	for cell in _beds:
		var bed := _beds[cell]
		var delay := bed.position.distance_to(at) * 0.065
		bed.scale = Vector3.ONE
		_wave.tween_property(bed, "scale:y", 1.65, 0.14).set_delay(delay).set_trans(
			Tween.TRANS_SINE
		)
		(
			_wave
			. tween_property(bed, "scale:y", 1.0, 0.52)
			. set_delay(delay + 0.14)
			. from(1.65)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)


func _lift() -> RuleBlock:
	return _world.blocks.get(int(_world.entity_ids.get("lift", -1))) as RuleBlock


## 壁際で自分で跳んで届かなかったら、台の面からジャンプの印がふわりと浮かぶ。
## 台や地形を動かした場合には、元の場所を案内しない。
func _on_jump() -> void:
	var p := _world.player.global_position
	_missed = not _clue_shown and not _celebrated and p.y < 0.2 and p.z < -3.1


func _on_land(_speed: float) -> void:
	if not _missed:
		return
	_missed = false
	var lift := _lift()
	if not is_instance_valid(lift) or lift.cell() != StageCatalog.INTRO_LIFT_CELL:
		return
	var p := _world.player.global_position
	if p.y > 0.2 or p.distance_to(lift.global_position) > 2.3:
		return
	if (
		_world.ledger.players().size() != 1
		or not _world.ledger.tokens_on(lift.entity_id).is_empty()
	):
		return
	if not _world.player.can(RuleAction.Kind.JUMP):
		return
	_clue_shown = true
	_react(RigAnimator.HOP, 1.0)
	var sign := Sprite3D.new()
	sign.texture = ItemIcons.glyph(RuleAction.Kind.JUMP)
	sign.pixel_size = 0.54 / sign.texture.get_width()
	sign.modulate = Color("ffcc52")
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# 台の真上で着地したときも、印がプレイヤーの体に隠れない側へ寄せる。
	var right := Vector3.RIGHT.rotated(Vector3.UP, _world.camera_rig.yaw)
	var offset := right.dot(p - lift.global_position)
	if absf(offset) < 0.65:
		sign.position = right * (-0.69 if offset > 0.0 else 0.69)
	sign.position.y = 0.62
	lift.add_child(sign)
	var rise := sign.create_tween()
	rise.tween_property(sign, "position:y", 1.8, 0.85).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_OUT
	)
	rise.parallel().tween_property(sign, "modulate:a", 0.0, 0.38).set_delay(0.47)
	rise.tween_callback(sign.queue_free)


## 岩棚に着地した一度だけ、左右から花びらを吹き上げる。全片でメッシュを共有。
func _build_petals() -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = PETALS
	for i in PETALS:
		batch.set_instance_color(i, COLORS[i % COLORS.size()])
	_petals = MultiMeshInstance3D.new()
	_petals.multimesh = batch
	_petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_petals.visible = false
	add_child(_petals)


func _bloom(at: Vector3) -> void:
	_petals.global_position = at
	_petals.visible = true
	var burst := create_tween()
	burst.tween_method(_scatter, 0.0, 1.0, 1.65)
	burst.tween_callback(_petals.hide)


func _scatter(t: float) -> void:
	for i in PETALS:
		var side := -1.0 if i % 2 else 1.0
		var phase := i * 2.4
		var u := clampf(t * 1.25 - (i % 5) * 0.06, 0.0, 1.0)
		var x := side * (0.75 + u * (1.6 + 0.6 * sin(phase)))
		var y := u * (1.0 - u) * (6.0 + 2.2 * cos(phase))
		var z := -0.6 + 0.65 * cos(phase) + 0.32 * sin(phase + 9.0 * u)
		var spin := Basis.from_euler(Vector3(phase + u * 7.0, phase, 4.0 * u))
		var size := Vector3(0.11, 0.085, 0.038) * sin(PI * u)
		_petals.multimesh.set_instance_transform(
			i, Transform3D(spin.scaled_local(size), Vector3(x, y, z))
		)


## 地図でこの島に対応するうさぎ。物理の対象を増やさず、岩棚から台を見守る。
func _watch_player(delta: float) -> void:
	_guest.visible = (
		_world.terrain.has_cell(PERCH) and not _world.terrain.has_cell(PERCH + Vector3i.UP)
	)
	if not _guest.visible:
		return
	var at := _world.player.global_position
	var offset := at - _guest.global_position
	if offset.x * offset.x + offset.z * offset.z > 0.16:
		_guest.rotation.y = rotate_toward(
			_guest.rotation.y, atan2(-offset.x, -offset.z), delta * 3.2
		)
	if _reaction_left > 0.0:
		_reaction_left -= delta
		if _reaction_left <= 0.0:
			_bunny.play(RigAnimator.IDLE)
	if not _greeted and at.y < 1.4 and at.distance_to(_guest.global_position) < 4.6:
		_greeted = true
		if _reaction_left <= 0.0:
			_react(RigAnimator.LOOK, 1.8)


func _react(clip: StringName, seconds: float) -> void:
	_reaction_left = seconds
	_bunny.play_once(clip)
