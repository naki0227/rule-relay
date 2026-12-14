class_name WorldMap
extends Control
## 洞くつの中で開く、そのワールドの地図（docs/adr/0027。2026-12-02 本人「ポータルじゃなくしよう」「山とかに穴が
## 開いててそこ入るだけ」）。ステージは道の上の丸（マリオの地図のように左から右へ）。
## - 丸の印: クリア済み（若葉色に白いチェック）・あいている（生成り）・とじている（灰色に錠前）。難しいステージは
##   上に ★、下に願いを持つ動物の顔と名前。次に遊ぶとよいステージは夕日の色の輪と「つぎはここ」（前の光の柱の代わり）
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


## 願いを持つ動物の呼び名と顔の色（CampaignPlan.Slot.species）
const SPECIES: Dictionary[String, Array] = {
	"bunny": ["うさぎ", Color("#f4efe6")],
	"lamb": ["ひつじ", Color("#fbf7ef")],
	"kit": ["こぎつね", Color("#f3c99a")],
	"wish": ["ねがいの子", Color("#ffe0ec")],
}
const NODE_RADIUS := 34.0
const CARD_SIZE := Vector2(1250.0, 680.0)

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
var _node_labels: Array[Label] = []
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
	_rebuild_node_labels()
	visible = true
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
	_card.queue_redraw()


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
	var y := 284.0 + sin(float(i) * 1.35 + 0.4) * 55.0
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
	for i in _node_labels.size():
		var label := _node_labels[i]
		label.add_theme_color_override("font_color", UiTheme.PINE if i == selected else UiTheme.INK)
		label.position = node_center(i) + Vector2(-90.0, NODE_RADIUS + 19.0)
		label.size = Vector2(180.0, 60.0)
	_detail.text = _detail_text()
	_detail.position = Vector2(40.0, CARD_SIZE.y - 190.0)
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
	_banner.position = Vector2(0.0, 102.0)
	_banner.size = Vector2(CARD_SIZE.x, 30.0)
	_card.queue_redraw()


func _rebuild_node_labels() -> void:
	for label in _node_labels:
		label.queue_free()
	_node_labels.clear()
	for e in entries:
		var label := _make_label(UiTheme.SIZE_BODY, UiTheme.bold())
		var animal := SPECIES.get(e.species, ["", Color.WHITE]) as Array
		label.text = "%s\n%s" % [e.label, String(animal[0])]
		_node_labels.append(label)


func _detail_text() -> String:
	if entries.is_empty():
		return "まだステージがありません"
	var e := entries[selected]
	var head := "%s %s%s" % [e.label, e.title, "　★むずかしい" if e.hard else ""]
	if not e.open:
		return "%s\nとじている: %s" % [head, e.lock_reason]
	var state := "クリア済み" if e.cleared else ("つぎはここ" if e.next else "まだクリアしていない")
	var detail := "%s\n目安 %d 分・%s" % [head, e.minutes, state]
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
	var rect := Rect2(Vector2.ZERO, CARD_SIZE)
	# 地: 上は空の色、下はそのワールドの地面の色（やわらかく混ぜる）
	var box := UiTheme.panel_box(UiTheme.CREAM, 34)
	_card.draw_style_box(box, rect)
	var sky := _style.sky_horizon.lerp(UiTheme.CREAM, 0.35)
	var ground := _style.top_light.lerp(UiTheme.CREAM, 0.25)
	var inner := Rect2(14, 94, CARD_SIZE.x - 28, 372)
	var bands := 72
	for k in bands:
		var f := float(k) / float(bands)
		var band := Rect2(
			inner.position + Vector2(0.0, inner.size.y * f),
			Vector2(inner.size.x, inner.size.y / bands + 1.0)
		)
		_card.draw_rect(band, sky.lerp(ground, smoothstep(0.25, 0.75, f)))
	_landscape(inner, ground)
	var pill := UiTheme.pill_box(UiTheme.PINE, UiTheme.PINE)
	pill.shadow_size = 0
	_card.draw_style_box(pill, Rect2(CARD_SIZE.x - 255, 32, 210, 44))
	pill.set_corner_radius_all(14)
	_card.draw_style_box(pill, Rect2(24, CARD_SIZE.y - 80, CARD_SIZE.x - 48, 60))
	# 道（丸と丸をつなぐ点線）
	for i in range(1, entries.size()):
		var a := node_center(i - 1)
		var b := node_center(i)
		var steps := int(a.distance_to(b) / 18.0)
		for k in steps:
			if k % 2 == 0:
				var p0 := a.lerp(b, float(k) / steps)
				var p1 := a.lerp(b, float(k + 1) / steps)
				var tint := UiTheme.PINE if entries[i].open else Color("#867863")
				_card.draw_line(p0, p1, tint, 6.0, true)
	for i in entries.size():
		_draw_node(i)


## ワールドごとの空と地面の色で奥と手前の丘を描く。
func _landscape(rect: Rect2, ground: Color) -> void:
	for i in 6:
		var c := Vector2(rect.position.x + 100 + i * 195, 160 + sin(i * 2.2) * 24)
		for k in 3:
			_card.draw_circle(
				c + Vector2((k - 1) * 20, 0), 24 if k == 1 else 15, Color(1, 1, 1, 0.36)
			)
	for layer in 2:
		var points := PackedVector2Array([Vector2(rect.position.x, rect.end.y)])
		for i in 81:
			var t := i / 80.0
			var y := 345 + layer * 66 + 27 * sin(13 * t + layer * 3.0) + 8 * sin(21 * t)
			points.append(Vector2(rect.position.x + rect.size.x * t, y))
		points.append(rect.end)
		_card.draw_colored_polygon(points, ground.lerp(UiTheme.CREAM, 0.28 + 0.19 * layer))


func _draw_node(i: int) -> void:
	var e := entries[i]
	var c := node_center(i)
	if i == selected and _shake > 0.0:
		c.x += sin(_shake * 60.0) * 6.0
	var r := NODE_RADIUS
	if e.next:
		var pulse := 0.5 + 0.5 * sin(_time * 3.0)
		_card.draw_circle(c, r + 14.0 + pulse * 4.0, Color(UiTheme.SUN, 0.28))
		_text(c + Vector2(0.0, -r - 52.0), "つぎはここ", UiTheme.PINE, UiTheme.SIZE_SMALL)
	var fill := UiTheme.CREAM
	var edge := UiTheme.EDGE_DEEP
	if e.cleared:
		fill = UiTheme.LEAF
		edge = UiTheme.LEAF.darkened(0.25)
	elif not e.open:
		fill = Color("#cfc8bf")
		edge = Color("#a69d92")
	_card.draw_circle(c + Vector2(0.0, 5.0), r, UiTheme.SHADOW)
	_card.draw_circle(c, r, fill)
	_card.draw_arc(c, r, 0.0, TAU, 48, edge, 3.0, true)
	if i == selected:
		_card.draw_arc(c, r + 7.0, 0.0, TAU, 48, UiTheme.SUN, 4.0, true)
	if e.cleared:
		_card.draw_polyline(
			PackedVector2Array([c + Vector2(-14, 0), c + Vector2(-4, 11), c + Vector2(15, -10)]),
			Color.WHITE,
			6.0,
			true
		)
	elif not e.open:
		_lock(c)
	else:
		_animal(c, e.species)
	if e.hard:
		_text(c + Vector2(0.0, -r - 22.0), "★", UiTheme.HONEY, UiTheme.SIZE_LARGE)
	if not pick.is_empty() and String(pick.get("stage", "")) == e.stage_id:
		var pole := c + Vector2(r * 0.75, -r * 0.4)
		_card.draw_line(pole, pole + Vector2(0, -44), UiTheme.INK, 3.0, true)
		_card.draw_colored_polygon(
			PackedVector2Array(
				[pole + Vector2(0, -44), pole + Vector2(26, -36), pole + Vector2(0, -28)]
			),
			UiTheme.SUN
		)


## 錠前の印（とじているステージ）。
func _lock(c: Vector2) -> void:
	var ink := Color("#7d7468")
	_card.draw_arc(c + Vector2(0, -6), 9.0, PI, TAU, 16, ink, 4.0, true)
	_card.draw_rect(Rect2(c + Vector2(-13, -6), Vector2(26, 20)), ink)
	_card.draw_circle(c + Vector2(0, 4), 3.0, Color("#cfc8bf"))


## 願いを持つ動物の顔（耳・目・ほお）。
func _animal(c: Vector2, species: String) -> void:
	var face := (SPECIES.get(species, ["", Color.WHITE]) as Array)[1] as Color
	var ink := UiTheme.INK
	match species:
		"bunny":
			for side: float in [-1.0, 1.0]:
				var base := c + Vector2(side * 7, -10)
				var tip := c + Vector2(side * 10, -24)
				_card.draw_line(base, tip, UiTheme.EDGE_DEEP, 11.2, true)
				_card.draw_circle(tip, 5.6, UiTheme.EDGE_DEEP)
				_card.draw_line(base, tip, face, 8.4, true)
				_card.draw_circle(tip, 4.2, face)
				_card.draw_line(base, tip, Color("#f1a7a4"), 3.5, true)
		"kit", "wish":
			for side: float in [-1.0, 1.0]:
				_card.draw_colored_polygon(
					PackedVector2Array(
						[
							c + Vector2(side * 16.0, -6.0),
							c + Vector2(side * 14.0, -24.0),
							c + Vector2(side * 4.0, -14.0)
						]
					),
					face
				)
		"lamb":
			for k in 5:
				_card.draw_circle(c + Vector2(-16.0 + 8.0 * k, -14.0), 6.0, face)
	_card.draw_circle(c, 16.0, face)
	_card.draw_arc(c, 16.0, 0.0, TAU, 32, UiTheme.EDGE_DEEP, 2.0, true)
	_card.draw_circle(c + Vector2(-6, -2), 2.4, ink)
	_card.draw_circle(c + Vector2(6, -2), 2.4, ink)
	_card.draw_circle(c + Vector2(-10, 5), 3.0, Color(UiTheme.BAN_SOFT, 0.9))
	_card.draw_circle(c + Vector2(10, 5), 3.0, Color(UiTheme.BAN_SOFT, 0.9))
	if species == "bunny":
		var flower := c + Vector2(-11, -12)
		_card.draw_circle(flower, 6.8, UiTheme.EDGE_DEEP)
		for i in 5:
			_card.draw_circle(flower + Vector2.UP.rotated(i * TAU / 5) * 3.2, 2.9, Color.WHITE)
		_card.draw_circle(flower, 2.9, UiTheme.SUN)
		_card.draw_circle(c + Vector2(0, 3), 1.9, Color("#945147"))


func _text(at: Vector2, text: String, color: Color, size: int) -> void:
	var font := UiTheme.bold()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_card.draw_string(
		font,
		at + Vector2(-width * 0.5, size * 0.35),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		size,
		color
	)
