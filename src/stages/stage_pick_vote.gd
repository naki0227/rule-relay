class_name StagePickVote
extends RefCounted
## 洞くつの地図でステージを選んだときの、協力中の決め方（docs/adr/0027。PartyDirector が持ち、権威だけが数える）。
## 前のポータルに入るとき（F で入る人の画面からホストが決める）と同じく、ホストが決めるか、みんなで投票する:
## - ひとり・ホストが選んだら投票しない（PartyDirector がその場で全員を連れて入る）
## - 参加者が選ぶと投票が開く。母数はいまつながっている人（PartyDirector.connected_players）、成立は過半数
##   （PartyLifecycle.majority_of。「チェックポイントからやり直す」投票と同じ数え方）。揃ったら全員で入る
## - 賛成は、ほかの人が自分の画面の地図で同じステージを選ぶこと。違うステージを選んだら、新しい投票に置き換える
## - 開いてから PartyLifecycle の投票と同じ秒数（30 秒）で閉じる
## 投票の中身（どのステージを・何人が）は参加者の画面へも配り、地図の上に「えらばれたステージ」として出す
## （PartyDirector.hub_pick）。

enum Result { IGNORED, OPENED, COUNTED, PASSED }

## 投票のステージと、最初に選んだ人
var stage_id: String = ""
var proposer: int = -1
## 賛成した人
var votes: Dictionary[int, bool] = {}
var seconds_left: float = 0.0


## 1 票入れる。voters は母数。
func cast(player_id: int, voters: PackedInt32Array, time_limit: float, wanted: String) -> Result:
	if not voters.has(player_id):
		return Result.IGNORED
	if not votes.is_empty() and wanted != stage_id:
		votes.clear()  # 違うステージを選んだ: 新しい投票に置き換える
	var opened := votes.is_empty()
	if opened:
		stage_id = wanted
		proposer = player_id
	votes[player_id] = true
	var tally := counts(voters)
	if tally.x >= tally.y:
		votes.clear()
		return Result.PASSED
	if opened:
		seconds_left = time_limit
		return Result.OPENED
	return Result.COUNTED


func is_open() -> bool:
	return not votes.is_empty()


## 賛成の数と、成立に要る数（投票していなければ 0 / 0）。
func counts(voters: PackedInt32Array) -> Vector2i:
	if votes.is_empty():
		return Vector2i.ZERO
	var yes := 0
	for player_id in voters:
		if votes.has(player_id):
			yes += 1
	return Vector2i(yes, PartyLifecycle.majority_of(voters.size()))


## 時間を進める。時間切れで閉じたら true。
func tick(delta: float) -> bool:
	if votes.is_empty():
		return false
	seconds_left -= delta
	if seconds_left > 0.0:
		return false
	votes.clear()
	return true


## ステージの呼び名（「1-3 持ち上げ台の段々」）。
static func stage_label(chosen: String) -> String:
	var slot := CampaignPlan.slot(chosen)
	var head := slot.label() + " " if slot != null else ""
	return head + CampaignPlan.stage_name(chosen)


## 権威: player_id が地図で chosen を選んだ。自分（ひとり・ホスト）ならすぐ入り、参加者なら票を数える。
## 閉じたステージは入らず、選んだ人に閉じている理由を知らせる（開き方は CampaignPlan のまま）。
static func pick(director: PartyDirector, player_id: int, chosen: String) -> void:
	if director.in_stage() or not CampaignPlan.stage_exists(chosen):
		return
	var state := director.overworld_state()
	if not state.is_stage_open(chosen):
		_tell(director, player_id, CampaignPlan.lock_reason(chosen, state.cleared, state.found))
		return
	if player_id == director.local_id() or director.net == null or not director.net.is_online():
		director.enter_stage(chosen)
		return
	vote(director, player_id, chosen)


## 権威: player_id の票を数え、知らせを出し、揃ったら全員でそのステージへ入る。
static func vote(director: PartyDirector, player_id: int, wanted: String) -> void:
	var voters := director.connected_players()
	var ballot := director.hub_vote
	var result := ballot.cast(player_id, voters, director.lifecycle.vote_time_limit, wanted)
	if result == Result.IGNORED:
		return
	if result == Result.PASSED:
		director.enter_stage(wanted)
		return
	if result == Result.OPENED:
		director.notice_everyone()
	var tally := ballot.counts(voters)
	share(director, ballot.stage_id, tally)
	director.tell_everyone(
		(
			"%sが「%s」をえらびました %d / %d（洞くつの地図で同じステージをえらぶと賛成）"
			% ["プレイヤー%d" % ballot.proposer, stage_label(ballot.stage_id), tally.x, tally.y]
		)
	)


## 権威: 地図の投票の様子を自分と参加者の画面へ（chosen が "" なら閉じた）。
static func share(director: PartyDirector, chosen: String, tally: Vector2i) -> void:
	director._hub_pick(chosen, tally.x, tally.y)
	if director.net != null and director.net.is_online() and director.net.is_host():
		director._hub_pick.rpc(chosen, tally.x, tally.y)


## その人だけに知らせる（自分ならその場で、参加者ならその人の画面へ）。
static func _tell(director: PartyDirector, player_id: int, text: String) -> void:
	if text == "":
		return
	if player_id == director.local_id():
		director.world.message_posted.emit(text)
	elif director.net != null and director.net.session.peer_of_player(player_id) != -1:
		director._say.rpc_id(director.net.session.peer_of_player(player_id), text)
