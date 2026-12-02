class_name CaveReturn
extends RefCounted
## 広場へ戻ったときに立つ場所（docs/adr/0020・0027。PartyDirector が持つ）。
## - ステージから戻ったら（クリア・メニューの「このステージから出る」・投票のどれでも）、そのステージのワールドの
##   洞くつの口の外に、口に背を向けて立つ。4 人は出現地点と同じ 1 m おきに横へ並ぶ
## - 立ち位置は口の場所と向きと地形だけで決まる（CaveSpots）。広場が育って建物が建っても同じ
## - 戻ってから GRACE 秒は、洞くつの地図が開かない（StageWorld。クリアの直後に口へ歩き戻って、また地図が
##   開かないように）。立ち位置は口のくぼみの外なので、もともと一歩も動かずに地図が開くことはない
## - 最後に入ったステージのワールドは自分の進行に保存し（PlayerProgress.last_world）、次に起動したときも、
##   そのワールドの地方が開いていればその洞くつの前から始める
## 協力中はホストが決め、参加者の画面へは PartyDirector._moved で位置と向きを送る。

## 戻ってから、洞くつの地図が開くようになるまでの秒数（前のポータルに入り直さない 1.5 秒と同じ）。
const GRACE: float = 1.5

## 次に広場へ戻ったときに前に立つ洞くつ（最後に入ったステージのワールド）。
var world: String = ""
## いまの広場での立ち位置（4 人分）と向き。洞くつの前に戻ったときだけ入る（空なら出現地点）。
var spots: Array[Vector3] = []
var yaw: float = NAN


## 新しい島（def）での立ち位置を決める。ステージから戻った（from_stage）なら、入ったステージのワールドの洞くつの前。
## 起動して最初の広場（first_visit）なら、前回最後に入ったワールドの地方が開いていればその前。
func choose(def: StageDef, from_stage: bool, first_visit: bool) -> void:
	spots = []
	yaw = NAN
	if def.overworld == null or world == "" or not (from_stage or first_visit):
		return
	var spec := def.overworld.cave(world)
	if spec == null or spec.returns.size() < StageDef.MAX_PLAYERS:
		return
	if first_visit and not spec.open:
		return
	spots = spec.returns.duplicate()
	yaw = spec.return_view_yaw  # 外を見る。カメラは口と山の外で、口が横に見える（CaveSpots）


## 入ったステージのワールドを覚え、進行にも書く。進行が変わったら true（呼び出し側が保存する）。
func remember(stage_id: String, progress: PlayerProgress) -> bool:
	var slot := CampaignPlan.slot(stage_id)
	if slot == null:
		return false
	world = slot.world_id
	return progress.set_last_world(world)


## その人の立ち位置（洞くつの前に戻っていなければ fallback ＝ 出現地点）。
func spot_for(player_id: int, fallback: Vector3) -> Vector3:
	if spots.size() < StageDef.MAX_PLAYERS:
		return fallback
	return spots[clampi(player_id - RuleLedger.PLAYER_ID, 0, StageDef.MAX_PLAYERS - 1)]


## 自分の体と視点を向ける（NAN なら何もしない）。
static func face(game: GameWorld, toward: float) -> void:
	if is_nan(toward) or game == null or game.player == null:
		return
	game.player.face(toward)
	game.player.view_yaw = toward
	if game.camera_rig != null:
		game.camera_rig.yaw = toward
