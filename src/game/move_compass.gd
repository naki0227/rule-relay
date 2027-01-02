class_name MoveCompass
extends Node3D
## W/A/S/D を渡す前に、渡すとブロックが画面のどちらへ動くかを見せる（2027-01-02 本人の試遊「渡すときに W/S/D が
## どっちか分からなくなる」「付与する前に分かりたい」。ブロックの向きは世界に固定のまま、表示で分かるようにする）。
##
## 自分の W はカメラの前、ブロックの W はいつも北なので、カメラを回すと文字だけでは向きが分からない。
## ブロックを狙っている間だけ、手もとにある W/A/S/D の矢印と文字を、実際に動く側に出す（どの枠を選ぶかも、これで
## 決められる）。選んでいる向きは大きく光らせ、1 マス先が空いていれば、そこを薄い枠で示す。

const MOVES: Array[RuleAction.Kind] = [
	RuleAction.Kind.FORWARD, RuleAction.Kind.LEFT, RuleAction.Kind.BACK, RuleAction.Kind.RIGHT
]
## ブロックの上面からの高さと、ブロックの中心から矢印の中心までの距離（m）。
const LIFT: float = 0.1
const REACH: float = 1.0

var _world: GameWorld
var _arrows: Dictionary[RuleAction.Kind, MeshInstance3D] = {}
var _ghost: MeshInstance3D
var _paint_chosen: StandardMaterial3D
var _paint_other: StandardMaterial3D


func setup(world: GameWorld) -> void:
	_world = world


## 矢印は、初めてブロックを狙ったときに作る（ステージに入った時点の部品を増やさない）。
func _build() -> void:
	_paint_chosen = _paint(UiTheme.SUN, true)
	_paint_other = _paint(UiTheme.CREAM, true)
	for action in MOVES:
		var arrow := _arrow(action, _paint_other)
		add_child(arrow)
		_arrows[action] = arrow
	_ghost = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.96
	_ghost.mesh = box
	_ghost.material_override = _paint(Color(UiTheme.SUN, 0.16), false)
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ghost)


func _process(_delta: float) -> void:
	if _world != null:
		show_for(_world.highlighted if is_instance_valid(_world.highlighted) else null)


## いま矢印を出している向き（テスト用）。
func shown() -> Array[RuleAction.Kind]:
	var found: Array[RuleAction.Kind] = []
	if visible:
		for action in MOVES:
			if _arrows[action].visible:
				found.append(action)
	return found


## target を狙っているときの表示。ブロックと、ブロックになる地形のマスにだけ出す。
func show_for(target: Node3D) -> void:
	visible = is_instance_valid(target) and (target is RuleBlock or _is_lendable_cell(target))
	if not visible:
		return
	if _arrows.is_empty():
		_build()
	var t := WorldQueries.selected_token(_world)
	var picked := t.action if t != null and not t.is_prohibition else RuleAction.Kind.JUMP
	var any := false
	for action in MOVES:
		var arrow := _arrows[action]
		arrow.visible = action == picked or _in_hand(action)
		arrow.set_surface_override_material(0, _paint_chosen if action == picked else _paint_other)
		arrow.scale = Vector3.ONE * (1.35 if action == picked else 0.95)
		any = any or arrow.visible
	visible = any
	if not any:
		return
	global_position = target.global_position
	_ghost.visible = (
		RuleAction.is_horizontal(picked)
		and target is RuleBlock
		and (target as RuleBlock).can_step_now(picked)
	)
	if _ghost.visible:
		_ghost.position = Vector3(RuleAction.world_direction(picked)) * RuleBlock.SIZE


func _is_lendable_cell(target: Node3D) -> bool:
	return target is TerrainCell and _world.terrain.is_lendable((target as TerrainCell).cell)


func _in_hand(action: RuleAction.Kind) -> bool:
	for slot in RuleLedger.HOTBAR_SIZE:
		var v := _world.ledger.hotbar_vessel(slot, _world.acting_id())
		var t := _world.ledger.token(v.token_id) if v != null else null
		if t != null and t.action == action and not t.is_prohibition and t.is_in_vessel():
			return true
	return false


static func _arrow(action: RuleAction.Kind, paint: StandardMaterial3D) -> MeshInstance3D:
	var dir := Vector3(RuleAction.world_direction(action))
	var arrow := MeshInstance3D.new()
	arrow.name = "Arrow%s" % RuleAction.label(action)
	arrow.mesh = _arrow_mesh()
	arrow.set_surface_override_material(0, paint)
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrow.position = dir * REACH + Vector3.UP * (RuleBlock.SIZE * 0.5 + LIFT)
	arrow.rotation.y = atan2(-dir.x, -dir.z)
	# 草・岩・ブロックのどの色の上でも読めるよう、一回り大きい濃い矢印を下に敷く
	arrow.set_surface_override_material(1, _paint(UiTheme.INK, true, 1))
	var letter := Label3D.new()
	letter.text = RuleAction.label(action)
	letter.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	letter.pixel_size = 0.0045
	letter.font = UiTheme.font(700)
	letter.font_size = 52
	letter.modulate = UiTheme.INK
	letter.outline_modulate = UiTheme.CREAM
	letter.outline_size = 18
	letter.no_depth_test = true
	letter.render_priority = 4
	letter.outline_render_priority = 3
	letter.position = Vector3(0.0, 0.05, 0.02)
	arrow.add_child(letter)
	return arrow


## 北（-Z）を指す、平たい矢印。面 0 が矢印、面 1 が縁取り。
static func _arrow_mesh() -> ArrayMesh:
	return _add_arrow(0.07, _add_arrow(0.0, ArrayMesh.new()))


static func _add_arrow(grow: float, onto: ArrayMesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Vector3(0.0, 0.0, -0.42 - grow * 1.5)
	var wing := Vector3(0.42 + grow * 2.0, 0.0, 0.04 + grow)
	var neck := Vector3(0.19 + grow, 0.0, 0.04 + grow)
	var tail := Vector3(0.19 + grow, 0.0, 0.34 + grow)
	var flip := Vector3(-1.0, 1.0, 1.0)
	for p: Vector3 in [
		tip, wing, wing * flip, neck * flip, neck, tail, neck * flip, tail, tail * flip
	]:
		st.set_normal(Vector3.UP)
		st.add_vertex(p)
	return st.commit(onto)


static func _paint(color: Color, on_top: bool, order := 2) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = color
	paint.disable_fog = true
	paint.no_depth_test = on_top
	paint.render_priority = order if on_top else 0
	if color.a < 1.0 or on_top:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return paint
