class_name NextIsland
extends VBoxContainer
## クリア時の寄り道。ソロのみ、同じ世界で開いた次の島へそのまま進める。
## 選ばなければ従来どおり広場に戻り、動物や建物が増えた様子を見られる。

var director: PartyDirector
var _destination: String = ""
var _label: Label
var _bar: ProgressBar
var _remaining := 0.0
var _run: String = ""


static func following(d: PartyDirector) -> String:
	if d.net != null or not d.in_stage() or d.last_clear_text.is_empty():
		return ""
	var current := CampaignPlan.slot(d.stage_id)
	if current == null:
		return ""
	var slots := CampaignPlan.built_slots(CampaignPlan.world(current.world_id))
	var index := slots.find(current)
	if index < 0 or index + 1 >= slots.size():
		return ""
	var next := slots[index + 1].stage_id
	return next if d.overworld_state().is_stage_open(next) else ""


func _ready() -> void:
	hide()
	set_process(false)
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", UiTheme.bold())
	_label.add_theme_color_override("font_color", UiTheme.INK)
	_label.add_theme_font_size_override("font_size", UiTheme.SIZE_SMALL)
	add_child(_label)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 6
	_bar.add_theme_stylebox_override("background", UiTheme.panel_box(UiTheme.CREAM_DEEP, 3, 0))
	_bar.add_theme_stylebox_override("fill", UiTheme.panel_box(UiTheme.LEAF, 3, 0))
	_bar.max_value = PartyDirector.RETURN_DELAY
	_bar.step = 0.01
	add_child(_bar)


func offer() -> void:
	if director == null or director.net != null:
		return
	_run = director.stage_run_id
	# 報酬反映を待ち、ゴールに入る直前の操作で次の島を選ばないようにする。
	await get_tree().create_timer(0.55, false).timeout
	if not is_instance_valid(director) or _run != director.stage_run_id:
		return
	_destination = following(director)
	if _destination.is_empty():
		return
	_remaining = PartyDirector.RETURN_DELAY - 0.55
	_process(0)
	show()
	set_process(true)


func _process(delta: float) -> void:
	_remaining = maxf(0, _remaining - delta)
	_bar.value = _remaining
	_label.text = (
		"［%s］次の島へ　%s　・　%d秒後に広場へ"
		% [InputMode.key(&"interact"), CampaignPlan.slot(_destination).label(), ceili(_remaining)]
	)


func choose() -> bool:
	if not visible or _remaining <= 0 or _run != director.stage_run_id:
		return false
	if following(director) != _destination:
		return false
	hide()
	set_process(false)
	director.enter_stage(_destination)
	return true
