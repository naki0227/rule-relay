class_name PartyBanner
extends Control
## 画面上部の小さな札: いまの場所・仲間の数・観戦中・チェックポイントからやり直す投票（残り秒数）。
## 協力中にゴールにまだ来ていない人がいれば、2行目に名前を出す（試遊 G5。情報だけ）。
## 文字だけで伝え、色だけに頼らない（企画書 8）。

var director: PartyDirector

var _label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(-360, 14)
	_label.size = Vector2(720, 72)
	_label.add_theme_font_override("font", UiTheme.font(700))
	_label.add_theme_font_size_override("font_size", UiTheme.SIZE_BODY)
	_label.add_theme_color_override("font_color", UiTheme.INK)
	_label.add_theme_color_override("font_outline_color", UiTheme.CREAM)
	_label.add_theme_constant_override("outline_size", 8)
	add_child(_label)


func _process(_delta: float) -> void:
	var hud := get_parent() as Hud
	visible = hud == null or not hud.is_menu_open()
	if visible:
		_label.text = "" if director == null else describe(director)


## 札の文（テスト用にも使う）。
static func describe(d: PartyDirector) -> String:
	if d.world == null:
		return ""
	var parts := PackedStringArray([d.world.def.display_name])
	var count := d.world.ledger.players().size()
	if count > 1:
		parts.append("%d 人" % count)
	if d.in_stage():
		var state := d.lifecycle.state_of(d.local_id())
		if state == PartyLifecycle.State.DEAD_SPECTATING:
			parts.append("観戦中（仲間が台座で %s を押すと復活）" % InputMode.key(&"interact"))
		elif state == PartyLifecycle.State.WAITING_SPECTATOR:
			parts.append(
				(
					"観戦中（次にチェックポイントからやり直すと合流）"
					if d.lifecycle.join_on_reset
					else "観戦中（「このステージを最初から」で協力に合流）"
				)
			)
		if d.lifecycle.is_vote_open():
			(
				parts
				. append(
					(
						"%s %d / %d（%s 長押しで賛成・残り %d 秒）"
						% [
							PartyDirector.RESET_VOTE_TITLE,
							d.lifecycle.yes_vote_count(),
							d.lifecycle.required_votes(),
							InputMode.key(&"vote_reset"),
							ceili(d.lifecycle.vote_seconds_left()),
						]
					)
				)
			)
		elif count > 1:
			# 協力中だけ、投票のしかたを添える。ひとりのときは出さない（いつも出ている長い説明は、案内
			# 「長押しでやり直し」（目安の時間を過ぎたら）と重なり、ひとりなのに「全員の投票」と読めた）
			parts.append(
				"%s 長押し: %s" % [InputMode.key(&"vote_reset"), PartyDirector.RESET_VOTE_TITLE]
			)
	# クリアの時間は、クリアのカードと知らせで出す（札にも出すと、右上の目的の札まで伸びて重なった）
	var text := "　".join(parts)
	# 初回は時計を出さない。参加者の tracker は進まないので、ひとりの再挑戦だけ。
	if (
		d.in_stage()
		and d.net == null
		and d.last_clear_text == ""
		and not d.lifecycle.is_vote_open()
	):
		var best := ReplayTime.best(d.progress, d.stage_id, d.world.def.variant.record_key())
		if best != "":
			var elapsed := int(d.tracker.seconds)
			return text + "\n%d:%02d　自己ベスト %s" % [elapsed / 60, elapsed % 60, best]
	var missing := d.goal_missing_text()
	return text if missing == "" else text + "\n" + missing
