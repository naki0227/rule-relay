class_name WorldInteract
extends RefCounted
## GameWorld から切り出した「F で何をするか」（状態を持たない）。拾う → 保存（1人用の台座）→ 鐘を鳴らす →
## 狙った相手の能力を取る → 足もとの範囲の能力を取る → 何も無ければ知らせる、の順に試す。
## どの相手に F が効くかは can_interact_with だけで決め、入口・台座の優先（StageWorld.interact）と照準の案内
## （TeachHints）も同じ答えを使う。回収の可否そのものは RuleToken.is_recallable。


## F でこの相手に何かできるか（鐘を鳴らす・付いている能力を取る）。何も付いていない地形やブロックと、
## 取れない能力（信号で置かれた能力）しか付いていない物は false。
static func can_interact_with(w: GameWorld, target: Node3D) -> bool:
	if target == null or not w._within_touch(target):
		return false
	if target is Bell:
		return true
	return w.ledger.tokens_on(w._entity_of(target)).any(
		func(t: RuleToken) -> bool: return t.is_recallable()
	)


## 手の届く相手に付いているのが、取れない能力（信号で置かれた能力）だけか。
static func only_fixed_on(w: GameWorld, target: Node3D) -> bool:
	if target == null or target is Bell or not w._within_touch(target):
		return false
	var tokens := w.ledger.tokens_on(w._entity_of(target))
	return not tokens.is_empty() and tokens.all(func(t: RuleToken) -> bool: return t.fixed)


static func run(w: GameWorld, target: Node3D) -> void:
	var item := w.nearest_world_item()
	if item != null:
		w._pick_up(item)
		return
	if w.is_on_checkpoint() and not w.networked:
		w.save_checkpoint()
		return
	if target is Bell and w._within_touch(target):
		(target as Bell).ring()
		w._post("鐘を鳴らしました")
		return
	if only_fixed_on(w, target):
		w._post("鐘で動く能力は取れません")
		w._ui_sound(&"ui_error")
		return
	if can_interact_with(w, target) and _take_from(w, target):
		return
	var zone := w._recall_all(w.ledger.range_tokens_at(w.player.global_position))
	if not zone.is_empty():
		w._post("範囲の%sを取り戻しました" % w._describe_tokens(zone))
		w._sound(&"recall", w.player.global_position)
		return
	if (
		(target is Creature or target is RuleBlock or target is Bell)
		and not w._within_touch(target)
	):
		w._post("もう少し近づいてください")
	elif target is Creature:
		w._post("この子に回収できる能力はありません")
	else:
		w._post("回収できるものがありません")
	w._ui_sound(&"ui_error")


## 狙った相手に付いている、取れる能力を全部取る。取れたら true。
static func _take_from(w: GameWorld, target: Node3D) -> bool:
	var on_target := w.ledger.tokens_on(w._entity_of(target))
	# 照準の下の案内と同じ言い方（自分が渡した物は「取り戻す」、置かれていた物は「取る」。TeachHints）
	var me := w.acting_id()
	var mine := on_target.any(func(t: RuleToken) -> bool: return t.lender_id == me)
	var picked := w._recall_all(on_target)
	if picked.is_empty():
		return false
	var verb := "取り戻しました" if mine else "取りました"
	w._post("%sを%s%s" % [w._describe_tokens(picked), verb, WorldLending.bag_note(w, picked)])
	var only_bans := picked.all(func(t: RuleToken) -> bool: return t.is_prohibition)
	var back := "recall@%d" % RuleAction.motif_semitone(picked[0].action)
	w._sound(&"prohibit" if only_bans else StringName(back), target.global_position)
	return true
