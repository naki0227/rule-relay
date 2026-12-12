class_name OverworldLayout
extends RefCounted
## 広場（オーバーワールド）の見た目と小さな発見の置き場所（純粋なデータ。Overworld が作り、
## OverworldDressing がノードにする）。ルールは持たない（地形・ブロック・鐘は StageDef）。
## 置物のうち足もとの小物以外は当たり判定を持ち、決まった場所（HubPlan の町・区画）か、洞くつの口・道・戻る場所から
## 離れた場所（HubClearance）にだけ置く（docs/adr/0025・0027）。地方の形は HubPlan（region_of）。

## ワールドごとの洞くつ（入ると地図が開き、そこでステージを選ぶ。docs/adr/0027）
var caves: Array[CaveSpec] = []
## クリアしたステージの生き物（広場に住む）
var residents: Array[ResidentSpec] = []
## 建物・木・草花などの置物
var props: Array[PropSpec] = []
## 小さな発見（入ると知らせが出るだけ）
var secrets: Array[SecretSpec] = []
## 立て札（地方の名前・閉じた道の説明）
var signs: Array[SignSpec] = []
## 決まった場所に置けなかった置物（建物・立て札。HubClearance）。空でなければ配置の誤り（テストで落とす）
var rejected: PackedStringArray = PackedStringArray()


## ワールドの洞くつ 1 つ（HubPlan.Cave の口と、そのワールドの進み具合）。
class CaveSpec:
	var world_id: String
	var title: String
	## 口の面の真ん中（地面の高さ）と、口が外を向く向き（ラジアン。0 は北を向く）
	var position: Vector3
	var facing: float
	## 入ると地図が開く箱（くぼみの奥）と、くぼみ全体の箱
	var trigger: AABB
	var alcove: AABB
	## そのワールドの地方が開いているか（本編は橋・階段で歩いて行ける。寄り道は秘密の入口も見つけた）
	var open: bool
	## クリアしたステージの数と、作ってあるステージの数（立て札の「鐘の谷 3/6」）
	var cleared: int = 0
	var total: int = 0
	## 次に遊ぶとよいステージのワールド（光の柱と、口の明かりを強くする。OverworldLayout.recommended）
	var next: bool = false
	## ステージから戻ったときに立つ場所（4 人分。口の外、くぼみの外。CaveSpots）と、並ぶ向き（口に背を向けて外）
	var returns: Array[Vector3] = []
	var return_yaw: float = PI
	## 戻ったときに体と視点を向ける向き（CaveSpots）。カメラが山に入り込まず、次の洞くつが見える向き
	var return_view_yaw: float = PI

	## 立て札の文（ワールドの名前と進み具合。閉じていれば 2 行目に知らせ）。
	func caption() -> String:
		var head := "%s %d/%d" % [title, cleared, total]
		return head if open else "%s\nまだ開いていない" % head


class ResidentSpec:
	var stage_id: String
	var species: String
	var tint: Color
	var home: Vector3


class PropSpec:
	var model: String
	var position: Vector3
	var yaw: float
	var scale: float = 1.0
	## 0 でなければ、軸ごとの大きさ（島の底の岩を地方の大きさに合わせる）
	var size: Vector3 = Vector3.ZERO
	## クリアで建った建物か（テスト・スクリーンショットで見分ける）
	var building: bool = false

	func _init(p_model: String, at: Vector3, p_yaw: float, p_scale: float = 1.0) -> void:
		model = p_model
		position = at
		yaw = p_yaw
		scale = p_scale


class SecretSpec:
	var key: String
	var area: AABB
	var text: String

	func _init(p_key: String, p_area: AABB, p_text: String) -> void:
		key = p_key
		area = p_area
		text = p_text


class SignSpec:
	var position: Vector3
	var text: String
	## 洞くつの立て札ならそのワールド（文は進み具合で変わる。CaveSpec.caption）。地方の道の立て札は ""
	var world_id: String = ""

	func _init(at: Vector3, p_text: String) -> void:
		position = at
		text = p_text


## その場所の地方（ワールドの id。"w1"〜"w7"・"o1"〜"o3"。橋・空の上は ""）。見た目を地方ごとに変える人のための
## 窓口（地形の色・草花）。形は HubPlan.regions()。
static func region_of(position: Vector3) -> String:
	return HubPlan.region_of(position)


## 次に遊ぶとよいステージ（広場へ戻ったとき、体と視点をその洞くつへ向ける。地図ではそのステージを光らせる）。
## はじまりの草原から、本編のワールドの順で、開いていてまだクリアしていない最初のステージ。無ければ ""。
static func recommended_stage(state: OverworldState) -> String:
	for w in CampaignPlan.main_worlds():
		for s in CampaignPlan.built_slots(w):
			if state.is_stage_open(s.stage_id) and not state.has_cleared(s.stage_id):
				return s.stage_id
	return ""


## 次に遊ぶとよいステージの洞くつ（無ければ null）。
func recommended() -> CaveSpec:
	for c in caves:
		if c.next:
			return c
	return null


func cave(world_id: String) -> CaveSpec:
	for c in caves:
		if c.world_id == world_id:
			return c
	return null


## その場所が、どの洞くつの地図が開く箱の中か（無ければ ""）。
func cave_at(at: Vector3) -> String:
	for c in caves:
		if c.trigger.has_point(at + Vector3(0.0, 0.1, 0.0)):
			return c.world_id
	return ""


func resident(stage_id: String) -> ResidentSpec:
	for r in residents:
		if r.stage_id == stage_id:
			return r
	return null


func buildings() -> Array[PropSpec]:
	var result: Array[PropSpec] = []
	for p in props:
		if p.building:
			result.append(p)
	return result
