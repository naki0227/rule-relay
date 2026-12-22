class_name WorldMap
extends Control
## 洞くつの中で開く、そのワールドの地図（docs/adr/0027。2026-12-02 本人「ポータルじゃなくしよう」「山とかに穴が
## 開いててそこ入るだけ」）。絵はそのワールドの地形と飾りの 3D の箱庭（MapIsland）で、ステージは道の上の台
## （左から右へ）。選んだ台まで旅人が歩き、台のそばに願いを持つ動物がいる。
## - 台の印: クリア済み（若葉色）・あいている（生成り）・とじている（灰色）。下の札にチェック・錠前・番号・
##   難しいステージの ★。次に遊ぶとよいステージは「つぎはここ」の吹き出し
## - キーボード（←→ / A・D、Enter・Space・F で入る、Esc でもどる）・マウス（丸をクリック）・パッド（十字・
##   左スティック、A で入る、B でもどる）で選ぶ
## - とじているステージは選んでも入らない（ゆれて、とじている理由を出す。開き方は CampaignPlan のまま）
## - 協力中、だれかが選んだステージ（投票中）は丸の上に旗と「1 / 2」を出す（PartyDirector.hub_pick）
## - 地図の色はそのワールドのバイオーム（BiomeStyle の空と地面の色）
## ステージに入る・投票するのは PartyDirector.choose_stage（chosen で渡す）。もどるは canceled（洞くつの外へ一歩出る）。

signal chosen(stage_id: String)
signal canceled


## 地図の 1 つの丸。
class Entry:
	var stage_id: String
	var label: String
	var title: String
	var minutes: int
	var hard: bool
	var species: String
	var open: bool
	var cleared: bool
	var next: bool
	var personal_best: String = ""
	var lock_reason: String = ""


const NODE_RADIUS := 34.0
const CARD_SIZE := Vector2(1250.0, 700.0)
## 箱庭の絵の場所（札の中の座標）と角の丸み
const PICTURE := Rect2(18.0, 94.0, 1214.0, 410.0)
const PICTURE_RADIUS := 24

var world_id: String = ""
var title: String = ""
var entries: Array[Entry] = []
var selected: int = 0
## 協力中に選ばれているステージ（PartyDirector.hub_pick の形。空なら無し）
var pick: Dictionary = {}
## 効果音（Hud.play_ui）。無ければ鳴らさない。
var play_sound: Callable

var _style: BiomeStyle
var _card: Control
var _title_label: Label
var _detail: Label
var _progress: Label
var _keys: Label
var _banner: Label
## 箱庭の絵・箱庭の前に描く印・箱庭
var _picture: TextureRect
var _marks: Control
var _viewport: SubViewport
var _island: MapIsland
var _shake: float = 0.0
var _time: float = 0.0
var _mouse_was_captured: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	add_child(ScreenBlur.new())
	resized.connect(_layout)
	InputMode.notifier.changed.connect(_layout)
	_card = Control.new()
	_card.name = "Card"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.size = CARD_SIZE
	add_child(_card)
	_card.draw.connect(_draw_card)
	_picture = TextureRect.new()
	_picture.position = PICTURE.position
	_picture.size = PICTURE.size
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rounded := ShaderMaterial.new()
	rounded.shader = preload("res://assets/shaders/rounded_picture.gdshader")
	rounded.set_shader_parameter("size", PICTURE.size)
	rounded.set_shader_parameter("radius", float(PICTURE_RADIUS))
	_picture.material = rounded
	_card.add_child(_picture)
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_marks)
	_marks.draw.connect(_draw_marks)
	_title_label = _make_label(UiTheme.SIZE_TITLE, UiTheme.bold())
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title_label.add_theme_color_override("font_color", UiTheme.PINE)
	_progress = _make_label(UiTheme.SIZE_BODY, UiTheme.bold())
	_progress.add_theme_color_override("font_color", UiTheme.CREAM)
	_detail = _make_label(UiTheme.SIZE_LARGE, UiTheme.bold())
	_keys = _make_label(UiTheme.SIZE_SMALL, UiTheme.medium())
	_banner = _make_label(UiTheme.SIZE_BODY, UiTheme.bold())
	_banner.add_theme_color_override("font_color", UiTheme.PINE)


func _make_label(size: int, font: Font) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", UiTheme.INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(label)
	return label


func is_open() -> bool:
	return visible


## 地図に出すステージの一覧（そのワールドの作ってあるステージの順）。開き方・クリア・次に遊ぶステージは state
## （協力中はホストの進行）から決める。どれも見た目のためで、入れるかは権威が StagePickVote.pick で決め直す。
static func entries_for(state: OverworldState, p_world_id: String) -> Array[Entry]:
	var next := OverworldLayout.recommended_stage(state)
	var result: Array[Entry] = []
	var w := CampaignPlan.world(p_world_id)
	if w == null:
		return result
	for s in CampaignPlan.built_slots(w):
		var e := Entry.new()
		e.stage_id = s.stage_id
		e.label = s.label()
		e.title = CampaignPlan.stage_name(s.stage_id)
		e.minutes = CampaignPlan.stage_minutes(s.stage_id)
		e.hard = s.hard
		e.species = s.species
		e.open = state.is_stage_open(s.stage_id)
		e.cleared = state.has_cleared(s.stage_id)
		e.next = s.stage_id == next
		e.lock_reason = CampaignPlan.lock_reason(s.stage_id, state.cleared, state.found)
		result.append(e)
	return result


## 地図を開く（そのワールドのステージの一覧）。選ぶ丸は「つぎはここ」、無ければ最初のあいているステージ。
func open(p_world_id: String, p_title: String, p_entries: Array[Entry]) -> void:
	world_id = p_world_id
	title = p_title
	entries = p_entries
	_style = Biome.style(Biome.for_world(world_id))
	selected = 0
	for i in entries.size():
		if entries[i].next:
			selected = i
			break
	if not entries.is_empty() and not entries[selected].next:
		for i in entries.size():
			if entries[i].open and not entries[i].cleared:
				selected = i
				break
	visible = true
	_build_island()
	_mouse_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, UiTheme.FAST)
	_sound(&"radial_open")
	_layout()


func close() -> void:
	if not visible:
		return
	visible = false
	_clear_island()
	if _mouse_was_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## 協力中に選ばれたステージを出し直す。
func set_pick(p_pick: Dictionary) -> void:
	pick = p_pick
	_layout()


func select_index(i: int) -> void:
	if entries.is_empty():
		return
	var next := clampi(i, 0, entries.size() - 1)
	if next != selected:
		selected = next
		if _island != null:
			_island.select(selected)
		_sound(&"ui_select")
	_layout()


## 選んでいる丸で入る。とじていれば入らず、ゆれて理由を出す（入れたら true）。
func confirm() -> bool:
	if entries.is_empty():
		return false
	var e := entries[selected]
	if not e.open:
		_shake = 0.35
		_sound(&"ui_error")
		_layout()
		return false
	_sound(&"ui_confirm")
	chosen.emit(e.stage_id)
	return true


func cancel() -> void:
	_sound(&"ui_cancel")
	close()
	canceled.emit()


func _sound(event: StringName) -> void:
	if play_sound.is_valid():
		play_sound.call(event)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	InputMode.observe(event)
	if event.is_action_pressed(&"ui_cancel"):
		cancel()
	elif event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"interact"):
		confirm()
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		select_index(selected - 1)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right"):
		select_index(selected + 1)
	elif event is InputEventMouseMotion:
		var hover := node_at((event as InputEventMouseMotion).position)
		if hover != -1:
			select_index(hover)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			var hit := node_at(button.position)
			if hit != -1:
				select_index(hit)
				confirm()
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			cancel()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
	_marks.queue_redraw()


## 画面の点にある丸の番号（無ければ -1）。
func node_at(screen: Vector2) -> int:
	for i in entries.size():
		var at := _card.position + node_center(i) * _card.scale.x
		if at.distance_to(screen) <= (NODE_RADIUS + 8.0) * _card.scale.x:
			return i
	return -1


## 丸の中心（札の中の座標）。左から右へ、ゆるい波の道に並べる。
func node_center(i: int) -> Vector2:
	var count := maxi(entries.size(), 1)
	var left := 120.0
	var right := CARD_SIZE.x - 120.0
	var x := left if count == 1 else lerpf(left, right, float(i) / float(count - 1))
	var y := 326.0 + sin(float(i) * 1.35 + 0.4) * 48.0
	return Vector2(x, y)


func _layout() -> void:
	if not visible:
		return
	var view := get_viewport_rect().size
	var scale_by := minf(1.0, minf(view.x / (CARD_SIZE.x + 60.0), view.y / (CARD_SIZE.y + 60.0)))
	_card.scale = Vector2.ONE * scale_by
	_card.position = (view - CARD_SIZE * scale_by) * 0.5
	var done := 0
	for e in entries:
		done += 1 if e.cleared else 0
	_title_label.text = title
	_progress.text = "クリア　%d / %d" % [done, entries.size()]
	_progress.position = Vector2(CARD_SIZE.x - 255, 36)
	_progress.size = Vector2(210, 36)
	_title_label.position = Vector2(50, 30)
	_title_label.size = Vector2(CARD_SIZE.x - 330, 48.0)
	_detail.text = _detail_text()
	_detail.position = Vector2(40.0, CARD_SIZE.y - 184.0)
	_detail.size = Vector2(CARD_SIZE.x - 80.0, 95.0)
	var locked := not entries.is_empty() and not entries[selected].open
	if InputMode.using_pad:
		_keys.text = "左右で選ぶ　　%sB  もどる" % ("" if locked else "A  はいる　　")
	else:
		var enter := "" if locked else "%s / Enter / クリック  はいる　　" % InputMode.key(&"interact")
		_keys.text = "← →  選ぶ　　%sEsc / 右クリック  もどる" % enter
	_keys.position = Vector2(0.0, CARD_SIZE.y - 65.0)
	_keys.size = Vector2(CARD_SIZE.x, 30.0)
	_keys.add_theme_color_override("font_color", UiTheme.CREAM)
	_banner.text = _banner_text()
	_banner.position = Vector2(0.0, 106.0)
	_banner.size = Vector2(CARD_SIZE.x, 30.0)
	_resize_picture()
	_card.queue_redraw()
	_marks.queue_redraw()


## 箱庭を作る（開いている間だけ持ち、閉じたら捨てる。画面の無いテストでは作らない）。
func _build_island() -> void:
	_clear_island()
	if DisplayServer.get_name() == "headless" or entries.is_empty():
		return
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)
	_island = make_island()
	_viewport.add_child(_island)
	_island.select(selected, true)
	_picture.texture = _viewport.get_texture()


## いまの一覧の箱庭（テストからも作る）。
func make_island() -> MapIsland:
	var centers := PackedVector2Array()
	for i in entries.size():
		centers.append(node_center(i) - PICTURE.position)
	var island := MapIsland.new()
	island.setup(entries, centers, PICTURE.size, _style)
	return island


func _clear_island() -> void:
	_picture.texture = null
	if _viewport != null:
		_viewport.queue_free()
	_viewport = null
	_island = null


## 画面に映る大きさぴったりの細かさで描く（大きな画面でぼやけず、小さな画面で無駄に描かない）。
func _resize_picture() -> void:
	if _viewport == null:
		return
	var factor := _card.scale.x * get_viewport().get_screen_transform().get_scale().x
	_viewport.size = Vector2i(PICTURE.size * clampf(factor, 0.4, 2.0))


func _detail_text() -> String:
	if entries.is_empty():
		return "まだステージがありません"
	var e := entries[selected]
	var head := "%s %s%s" % [e.label, e.title, "　★むずかしい" if e.hard else ""]
	if not e.open:
		return "%s\nとじている: %s" % [head, e.lock_reason]
	var state := "クリア済み" if e.cleared else ("つぎはここ" if e.next else "まだクリアしていない")
	var wisher := String(WorldCast.LABELS.get(WorldCast.MODELS.get(e.species, ""), ""))
	var detail := "%s\n%sの願い・目安 %d 分・%s" % [head, wisher, e.minutes, state]
	if e.personal_best != "":
		detail += "　自己ベスト " + e.personal_best
	return detail


func _banner_text() -> String:
	if pick.is_empty():
		return ""
	var at := -1
	for i in entries.size():
		if entries[i].stage_id == String(pick.get("stage", "")):
			at = i
	var name := entries[at].label if at != -1 else StagePickVote.stage_label(String(pick["stage"]))
	return "「%s」の投票 %d / %d（同じステージをえらぶと賛成）" % [name, int(pick["yes"]), int(pick["need"])]


# --- 描く ----------------------------------------------------------------------------


func _draw_card() -> void:
	if _style == null:
		return
	_card.draw_style_box(UiTheme.panel_box(UiTheme.CREAM, 34), Rect2(Vector2.ZERO, CARD_SIZE))
	_draw_sky()
	var pill := UiTheme.pill_box(UiTheme.PINE, UiTheme.PINE)
	pill.shadow_size = 0
	_card.draw_style_box(pill, Rect2(CARD_SIZE.x - 255, 32, 210, 44))
	pill.set_corner_radius_all(14)
	_card.draw_style_box(pill, Rect2(24, CARD_SIZE.y - 80, CARD_SIZE.x - 48, 60))


## 箱庭の後ろの空。上から下へそのワールドの空の色を移し、下は海・雲の海・霧の色にする。
func _draw_sky() -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var r := float(PICTURE_RADIUS)
	var inner := PICTURE.grow(-r)
	var low := _style.water if _style.below == &"water" else _style.below_color
	for corner in 4:
		var at := (
			[
				inner.position,
				Vector2(inner.end.x, inner.position.y),
				inner.end,
				Vector2(inner.position.x, inner.end.y),
			][corner]
			as Vector2
		)
		for k in 9:
			points.append(at + Vector2.from_angle(PI + corner * PI * 0.5 + k * PI / 16.0) * r)
	# 左右の縁に中間の色の点を足して、上・地平線・下の 3 色にする
	points.insert(18, Vector2(PICTURE.end.x, PICTURE.get_center().y))
	points.append(Vector2(PICTURE.position.x, PICTURE.get_center().y))
	for p in points:
		var f := (p.y - PICTURE.position.y) / PICTURE.size.y
		var top := _style.sky_top.lerp(_style.sky_horizon, minf(1.0, f * 2.0))
		colors.append(top.lerp(low, clampf(f * 2.0 - 1.0, 0.0, 1.0)))
	_card.draw_polygon(points, colors)


## 箱庭の前の印: 台の下の札（チェック・錠前・番号・★）、「つぎはここ」の吹き出し、投票の旗。
func _draw_marks() -> void:
	for i in entries.size():
		_draw_plate(i)
	for i in entries.size():
		var e := entries[i]
		var c := node_center(i)
		if e.next:
			var lift := 4.0 * sin(_time * 3.0)
			var tall := 132.0 if i == selected else 62.0
			_bubble(c + Vector2(0.0, -tall + lift), "つぎはここ")
		if not pick.is_empty() and String(pick.get("stage", "")) == e.stage_id:
			var pole := c + Vector2(-NODE_RADIUS, 0.0)
			_marks.draw_line(pole, pole + Vector2(0, -58), UiTheme.INK, 4.0, true)
			_marks.draw_colored_polygon(
				PackedVector2Array(
					[pole + Vector2(0, -58), pole + Vector2(34, -47), pole + Vector2(0, -36)]
				),
				UiTheme.SUN
			)


func _draw_plate(i: int) -> void:
	var e := entries[i]
	var c := node_center(i) + Vector2(0.0, NODE_RADIUS + 25.0)
	if i == selected and _shake > 0.0:
		c.x += sin(_shake * 60.0) * 6.0
	var font := UiTheme.bold()
	var width := font.get_string_size(e.label, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.SIZE_BODY).x
	var icon := 26.0 if e.cleared or not e.open else 0.0
	var star := 24.0 if e.hard else 0.0
	var total := width + icon + star
	var box := UiTheme.pill_box(UiTheme.CREAM if e.open else Color("#e4ded5"))
	if i == selected:
		box.border_color = UiTheme.SUN
		box.set_border_width_all(4)
	_marks.draw_style_box(
		box, Rect2(c - Vector2(total * 0.5 + 15.0, 19.0), Vector2(total + 30, 38))
	)
	var x := c.x - total * 0.5
	if e.cleared:
		var at := Vector2(x + 10.0, c.y)
		_marks.draw_circle(at, 11.0, UiTheme.LEAF, true, -1.0, true)
		_marks.draw_polyline(
			PackedVector2Array([at + Vector2(-5, 0), at + Vector2(-1.5, 4), at + Vector2(5.5, -4)]),
			Color.WHITE,
			3.0,
			true
		)
	elif not e.open:
		_lock(Vector2(x + 9.0, c.y))
	_text(
		Vector2(x + icon + width * 0.5, c.y),
		e.label,
		UiTheme.INK if e.open else UiTheme.INK_SOFT,
		UiTheme.SIZE_BODY
	)
	if e.hard:
		_star(Vector2(x + icon + width + 14.0, c.y))


## 錠前の印（とじているステージ）。
func _lock(c: Vector2) -> void:
	var ink := UiTheme.INK_SOFT
	_marks.draw_arc(c + Vector2(0, -3), 5.5, PI, TAU, 16, ink, 3.0, true)
	_marks.draw_rect(Rect2(c + Vector2(-8, -3), Vector2(16, 12)), ink)


func _star(c: Vector2) -> void:
	var points := PackedVector2Array()
	for k in 10:
		points.append(c + Vector2.UP.rotated(k * PI / 5.0) * (10.0 if k % 2 == 0 else 4.6))
	_marks.draw_colored_polygon(points, UiTheme.HONEY)


## 下にとがりのある吹き出し（中心の下の点が at）。
func _bubble(at: Vector2, text: String) -> void:
	var font := UiTheme.bold()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.SIZE_SMALL).x
	var box := UiTheme.pill_box(UiTheme.PINE, UiTheme.PINE)
	_marks.draw_style_box(box, Rect2(at.x - width * 0.5 - 16.0, at.y - 42.0, width + 32.0, 34.0))
	_marks.draw_colored_polygon(
		PackedVector2Array([at + Vector2(-8, -9), at + Vector2(8, -9), at]), UiTheme.PINE
	)
	_text(at + Vector2(0.0, -25.0), text, UiTheme.CREAM, UiTheme.SIZE_SMALL)


func _text(at: Vector2, text: String, color: Color, size: int) -> void:
	var font := UiTheme.bold()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_marks.draw_string(
		font,
		at + Vector2(-width * 0.5, size * 0.35),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		size,
		color
	)
