class_name InventoryLoans
extends VBoxContainer
## 貸し出し中の一覧。器はホットバーかかばんに残ったままで、ここは同じ器への参照。
signal chosen(vessel_id: int)

var _lent_key := PackedStringArray()


func refresh(
	ledger: RuleLedger, player_id: int, matches: Array[InventoryQuery.Entry], unfiltered: bool
) -> void:
	var lent: Array[InventoryQuery.Entry] = []
	if unfiltered:
		for entry in matches:
			if entry.state == InventoryQuery.State.LENT:
				lent.append(entry)
	else:
		lent = InventoryQuery.search(ledger, "", InventoryQuery.Category.LENT, player_id)
	var key := PackedStringArray()
	for entry in lent:
		key.append("%d/%s/%s" % [entry.vessel_id, entry.label, entry.state_text])
	if get_child_count() > 0 and _lent_key == key:
		return
	_lent_key = key
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if lent.is_empty():
		var none := Label.new()
		none.text = "いまは何も貸していません"
		none.theme_type_variation = &"Note"
		add_child(none)
		return
	for entry in lent:
		var row := Button.new()
		row.theme_type_variation = &"Chip"
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.icon = ItemIcons.for_item(entry.token, entry.is_equipment)
		row.expand_icon = true
		row.custom_minimum_size = Vector2(0, 44)
		row.add_theme_constant_override("icon_max_width", 30)
		var target := "範囲 %d こ" % entry.token.holder_ids.size() if entry.token.is_range else "1つ"
		var mode := entry.token.mode
		row.text = "%s　%s" % [entry.label, target]
		if mode != TriggerMode.Kind.NONE:
			row.text += " · %s" % TriggerMode.label(mode)
		row.focus_mode = Control.FOCUS_NONE
		row.pressed.connect(chosen.emit.bind(entry.vessel_id))
		add_child(row)
