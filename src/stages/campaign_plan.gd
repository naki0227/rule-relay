class_name CampaignPlan
extends RefCounted
## キャンペーンの設計（ワールド・ステージの枠・能力の開放・広場の地方と建物・住む生き物）。純粋なデータ。
## 設計の理由と全体の表は docs/adr/0013-overworld-and-campaign.md と docs/campaign-plan.md。
##
## - ステージの枠（Slot）は、まだ作っていないステージの分もある。作ったら、その stage_id のステージを
##   StageCatalog.all_stages() に足すだけで、広場のそのワールドの洞くつの地図に現れる（並行で作る人のための入口）。
## - 能力の開放（grants）は「広場で使える能力」。ステージの開始時の能力はステージの定義が決める
##   （RewardTable の方針どおり、恒久的な強化でステージのパズルを崩さない）。
## - ワールドの地方は、opened_by のステージをクリアすると開く（橋が架かる・岩がどく・階段がせり上がる）。
##   opened_by のステージがまだ無ければ、前のワールドで最後に作ってあるステージで代わりに開く。
## - 目安時間はどれも仮。真ん中と最後のステージ（hard）は難しくする。寄り道のワールド（optional）は
##   進行に要らず、複雑な組み合わせで難しい。

## 広場で使える能力の名前 → 台帳の行動。まだ台帳に無い新しい能力は載せない
## （重い・浮く・泳ぐは 2026-11-21 に台帳へ入った。docs/adr/0015）。
const GRANT_ACTIONS: Dictionary[String, RuleAction.Kind] = {
	"THROW": RuleAction.Kind.THROW,
	"HIGH_JUMP": RuleAction.Kind.HIGH_JUMP,
	"CLIMB": RuleAction.Kind.CLIMB,
	"DASH": RuleAction.Kind.DASH,
	"HEAVY": RuleAction.Kind.HEAVY,
	"FLOAT": RuleAction.Kind.FLOAT,
	"SWIM": RuleAction.Kind.SWIM,
}
## 新しいコードが要る能力・仕掛け（docs/campaign-plan.md の「要実装」）。
## 時の鐘・重さの板・ワープの石・スイッチの扉（docs/adr/0014）と、風・氷・水と流れ・重い・浮く・泳ぐ（docs/adr/0015）は実装済み。
const NEEDS_CODE: PackedStringArray = []

static var _worlds: Array[World] = []
## 作ってあるステージの id → [表示名, 目安の分]（StageCatalog.all_stages() は毎回すべての定義を作るので、
## 一度だけ調べて覚える）
static var _built: Dictionary[String, Array] = {}


## ステージ1つ分の枠。
class Slot:
	var stage_id: String
	## 仮の題（まだ作っていないステージの、計画の上での題）
	var title: String
	## このステージの新しい仕掛け・組み合わせ（短い説明）
	var gimmick: String
	## 真ん中・最後の難しいステージ
	var hard: bool = false
	## クリアで広場に開く能力（GRANT_ACTIONS のキーか、新しい能力の名前）。無ければ ""
	var grants: String = ""
	## クリアで広場に住む生き物の種類（OverworldResident.SPECIES のキー）と色
	var species: String = "bunny"
	var tint: Color = Color.WHITE
	## クリアで建つ建物のモデル名（"ow_house" など。HubPlan.plot_slot の枠だけが建てる）
	var building: String = "ow_house"
	## ワールドの中の番号（1 から）
	var number: int = 0
	var world_id: String = ""

	func label() -> String:
		return "%s-%d" % [world_id.trim_prefix("w").to_upper(), number]


## ワールド1つ分。
class World:
	var id: String
	var display_name: String
	var optional: bool = false
	## この地方を開くステージ（"" なら最初から開いている）
	var opened_by: String = ""
	## 寄り道のワールドの入口の見つけ方（説明）
	var secret: String = ""
	var slots: Array[Slot] = []

	func _init(p_id: String, p_name: String, p_opened_by: String) -> void:
		id = p_id
		display_name = p_name
		opened_by = p_opened_by


static func worlds() -> Array[World]:
	if _worlds.is_empty():
		_worlds = _build()
	return _worlds


static func world(world_id: String) -> World:
	for w in worlds():
		if w.id == world_id:
			return w
	return null


static func main_worlds() -> Array[World]:
	var result: Array[World] = []
	for w in worlds():
		if not w.optional:
			result.append(w)
	return result


## すべての枠（ワールドの順・枠の順）。
static func slots() -> Array[Slot]:
	var result: Array[Slot] = []
	for w in worlds():
		result.append_array(w.slots)
	return result


static func slot(stage_id: String) -> Slot:
	for s in slots():
		if s.stage_id == stage_id:
			return s
	return null


static func stage_exists(stage_id: String) -> bool:
	return _built_stages().has(stage_id)


## 作ってあるステージの id（StageCatalog.all_stages() の順）。
static func built_ids() -> PackedStringArray:
	return PackedStringArray(_built_stages().keys())


## 作ってあるステージの表示名（無ければ ""）。
static func stage_name(stage_id: String) -> String:
	return String(_built_stages().get(stage_id, [""])[0])


## 作ってあるステージの目安の分（無ければ 0）。
static func stage_minutes(stage_id: String) -> int:
	return int(_built_stages().get(stage_id, ["", 0])[1])


static func _built_stages() -> Dictionary[String, Array]:
	if _built.is_empty():
		for def in StageCatalog.all_stages():
			_built[def.stage_id] = [def.display_name, def.target_minutes]
	return _built


## そのワールドで、もう作ってあるステージの枠（順番どおり）。
static func built_slots(w: World) -> Array[Slot]:
	var result: Array[Slot] = []
	for s in w.slots:
		if stage_exists(s.stage_id):
			result.append(s)
	return result


## 地方を開くのに要るステージ（"" なら最初から開いている）。opened_by がまだ無いステージなら、
## 前のワールドで最後に作ってあるステージで代わりに開く。
static func required_stage(w: World) -> String:
	if w.opened_by == "" or stage_exists(w.opened_by):
		return w.opened_by
	var mains := main_worlds()
	var source := slot(w.opened_by)
	var index := mains.find(world(source.world_id)) if source != null else -1
	while index >= 0:
		var built := built_slots(mains[index])
		if not built.is_empty():
			return built[-1].stage_id
		index -= 1
	return ""


## 寄り道のワールドは、opened_by のクリアに加えて、広場の秘密の入口を見つけている（found にワールドの id が
## ある。PlayerProgress.found_secrets）ことも要る（docs/campaign-plan.md「寄り道のワールドの開き方」）。
static func is_region_open(
	w: World, cleared: PackedStringArray, found: PackedStringArray = PackedStringArray()
) -> bool:
	if w.optional and not found.has(w.id):
		return false
	# 章を移った面のクリア・再訪を旧セーブから守る。新しい面の開放は進行条件を別に見る。
	if _has_prerequisite(w, cleared):
		return true
	for s in w.slots:
		if cleared.has(s.stage_id):
			return true
	return false


static func _has_prerequisite(w: World, cleared: PackedStringArray) -> bool:
	var needed := required_stage(w)
	return needed == "" or cleared.has(needed)


## 製品版の開き方: 地方が開いていて、同じワールドで前に作ってあるステージをクリアしていれば開く。
static func is_stage_open(
	stage_id: String, cleared: PackedStringArray, found: PackedStringArray = PackedStringArray()
) -> bool:
	var s := slot(stage_id)
	if s == null:
		return true  # 計画に無いステージ（試作など）は閉じない
	var w := world(s.world_id)
	if not is_region_open(w, cleared, found):
		return false
	if cleared.has(stage_id):
		return true
	if not _has_prerequisite(w, cleared):
		return false
	var before := previous_built(stage_id)
	return before == null or cleared.has(before.stage_id)


## 同じワールドで、このステージの前に作ってあるステージ（最初なら null）。
static func previous_built(stage_id: String) -> Slot:
	var s := slot(stage_id)
	if s == null:
		return null
	var built := built_slots(world(s.world_id))
	var index := built.find(s)
	return built[index - 1] if index > 0 else null


## 閉じているときの説明（開いていれば ""）。
static func lock_reason(
	stage_id: String, cleared: PackedStringArray, found: PackedStringArray = PackedStringArray()
) -> String:
	if is_stage_open(stage_id, cleared, found):
		return ""
	var s := slot(stage_id)
	var w := world(s.world_id)
	if w.optional and not found.has(w.id):
		return "寄り道のワールド「%s」の秘密の入口を、広場で見つけると開きます" % w.display_name
	if not _has_prerequisite(w, cleared):
		var needed := stage_name(required_stage(w))
		return "「%s」をクリアすると、%s への道が開きます" % [needed, w.display_name]
	return "「%s」をクリアすると開きます" % stage_name(previous_built(stage_id).stage_id)


## クリアしたステージで広場に開いた能力（台帳にある行動だけ。開いた順）。
static func unlocked_actions(cleared: PackedStringArray) -> Array[RuleAction.Kind]:
	var result: Array[RuleAction.Kind] = []
	for s in slots():
		if cleared.has(s.stage_id) and GRANT_ACTIONS.has(s.grants):
			var action: RuleAction.Kind = GRANT_ACTIONS[s.grants]
			if not result.has(action):
				result.append(action)
	return result


## 能力の開放の予定（枠の順）: [[枠, 能力の名前], ...]。
static func ability_schedule() -> Array:
	var result: Array = []
	for s in slots():
		if s.grants != "":
			result.append([s, s.grants])
	return result


# --- データ ----------------------------------------------------------------------


static func _build() -> Array[World]:
	var result: Array[World] = []
	result.append(_meadow())
	result.append(_bell_vale())
	result.append(_floating())
	result.append(_forest())
	result.append(_garden())
	result.append(_peaks())
	result.append(_waters())
	result.append(_summit())
	# 寄り道のワールド（ステージの題・開き方は OptionalWorldPlan。docs/campaign-plan.md）
	for id: String in OptionalWorldPlan.IDS:
		result.append(_optional(id))
	return result


static func _slot(
	w: World, stage_id: String, title: String, gimmick: String, extra: Dictionary = {}
) -> void:
	var s := Slot.new()
	s.stage_id = stage_id
	s.title = title
	s.gimmick = gimmick
	s.hard = bool(extra.get("hard", false))
	s.grants = str(extra.get("grants", ""))
	s.species = str(extra.get("species", "bunny"))
	s.tint = extra.get("tint", Color.WHITE) as Color
	s.building = str(extra.get("building", "ow_house"))
	s.world_id = w.id
	s.number = w.slots.size() + 1
	w.slots.append(s)


## はじまりの草原（W1）。どのステージも新しいことを 1 つずつ教える（順番と教え方は docs/w1-teaching.md）。
static func _meadow() -> World:
	var w := World.new("w1", "はじまりの草原", "")
	_slot(
		w,
		StageCatalog.INTRO_ID,
		"跳ぶ力を貸す",
		"跳ぶ・ブロックにジャンプを貸して Space で跳ばす（単発）",
		{"species": "bunny", "building": "ow_garden"}
	)
	_slot(
		w,
		StageCatalog.RELAY_ID,
		"みんなで回す",
		"一つの跳ぶ力を回収し、石を寄せるか跳ね台に変える",
		{"species": "lamb", "building": "ow_house"}
	)
	# 2026-11-21: 真ん中（1-3）を難しい新しいステージにし、丘の上の旗を 1-5 へ移した（docs/campaign-plan.md）
	_slot(
		w,
		"w1_lift_steps",
		"持ち上げ台の段々",
		"どうぶつの跳ぶ力を借り、曲がる二段の道を作って返す",
		{"hard": true, "species": "wish", "building": "ow_fountain"}
	)
	_slot(
		w,
		"w1_push_path",
		"押し石の小道",
		"東西の溝と金縁の石。借りるか、ひなに跳ぶ力を残すか",
		{"species": "kit", "tint": Color("#f3d9b8"), "building": "ow_stall"}
	)
	_slot(
		w,
		StageCatalog.HILL_ID,
		"丘の上の旗",
		"二つの登り口。旗へ続く橋をどちらの側からでも支える",
		{"species": "wish", "building": "ow_windmill"}
	)
	_slot(
		w,
		StageCatalog.QUARRY_ID,
		"採石場",
		"低い作業場と高い棚で、橋の二つの区間を組み直す",
		{"hard": true, "species": "kit", "building": "ow_lookout"}
	)
	return w


static func _bell_vale() -> World:
	var w := World.new("w2", "鐘の谷", StageCatalog.QUARRY_ID)
	_slot(
		w,
		StageCatalog.BELL_ID,
		"鐘の谷",
		"手で鳴らす鐘と石の板で、別々の橋をつなぐ",
		{"species": "wish", "building": "ow_house"}
	)
	_slot(
		w,
		"w2_echo_bells",
		"こだまの鐘",
		"信号の方式: 鐘が鳴る間だけ動く石と持ち上げ台（生き物の段）",
		{"species": "kit", "building": "ow_garden"}
	)
	_slot(
		w,
		StageCatalog.THREE_BELLS_ID,
		"三つの鐘の島",
		"左右の鐘の向こうに続く道。板と石で北の鐘に近づく",
		{"hard": true, "species": "wish", "building": "ow_fountain"}
	)
	_slot(
		w,
		"w2_rolling_shots",
		"転がる玉",
		"石を段と角のどちらから運ぶか。板が支える橋と鐘",
		{"species": "kit", "building": "ow_stall"}
	)
	_slot(
		w,
		"w2_timed_bells",
		"鳴りつづける鐘",
		"時の鐘の初出: 鳴っている間だけ架かる橋と歩く石・走って渡るか鳴らしつづける",
		{"species": "kit", "tint": Color("#e8d4f0"), "building": "ow_house"}
	)
	_slot(
		w,
		StageCatalog.WINDY_ID,
		"風の尾根",
		"鐘の合図と一つずつ進む持ち上げ台。鞍部には橋を残す",
		{"hard": true, "species": "wish", "building": "ow_windmill"}
	)
	return w


static func _floating() -> World:
	var w := World.new("w3", "ふわふわ浮島", StageCatalog.WINDY_ID)
	_slot(
		w,
		"w4_nut_toss",
		"木の実投げ",
		"投げるの初出。触れない向こう岸のどうぶつに、移動や投げる力を届かせる",
		{"grants": "THROW", "species": "kit", "building": "ow_garden"}
	)
	_slot(
		w,
		"w3_shuttle_cove",
		"往復足場の入り江",
		"往復する足場に乗り継ぐ（既存の往復足場）",
		{"species": "lamb", "building": "ow_stall"}
	)
	_slot(
		w,
		StageCatalog.FLOATING_ID,
		"浮島めぐり",
		"橋を残しながら、発射台と対岸のどうぶつで三つの鐘を鳴らす",
		{"hard": true, "species": "wish", "building": "ow_lookout"}
	)
	_slot(
		w,
		"w3_wind_path",
		"風の通り道",
		"風で押し流される床（風は実装済み）",
		{"species": "bunny", "tint": Color("#d8ecf6"), "building": "ow_windmill"}
	)
	_slot(
		w,
		"w3_gap_relay",
		"谷越えリレー",
		"谷の向こうへ能力を投げ渡して進む",
		{"species": "lamb", "building": "ow_garden"}
	)
	_slot(
		w,
		"w3_cloud_corridor",
		"雲の回廊",
		"往復足場・信号・木の実と発射台で、離れた空の島をつなぐ",
		{"hard": true, "species": "wish", "building": "ow_fountain"}
	)
	return w


static func _forest() -> World:
	var w := World.new("w4", "けものの森", "w3_cloud_corridor")
	_slot(
		w,
		"w3_dash_beach",
		"ダッシュの浜",
		"ダッシュの初出。跳んでから空中で谷を越え、次の人へ回す",
		{"grants": "DASH", "species": "bunny", "building": "ow_house"}
	)
	_slot(
		w,
		"w4_creature_ladder",
		"生き物のはしご",
		"生き物の階段を用意してから、尾根を越える",
		{"species": "bunny", "building": "ow_house"}
	)
	_slot(
		w,
		StageCatalog.NEST_ID,
		"けものの巣",
		"子どもの生き物を巣へ（生き物の願いを使う）",
		{"hard": true, "species": "kit", "building": "ow_lookout"}
	)
	_slot(
		w,
		"w4_weight_plates",
		"重さの板",
		"低い板と高い板を、石やどうぶつで支える",
		{"species": "lamb", "building": "ow_stall"}
	)
	_slot(
		w,
		"w4_herd_path",
		"群れの道",
		"何匹もの生き物を同時に導く",
		{"species": "lamb", "tint": Color("#f0e2cc"), "building": "ow_garden"}
	)
	_slot(
		w,
		"w4_deep_forest",
		"森の奥",
		"生き物×重さの板×投げるの組み合わせ",
		{"hard": true, "species": "wish", "building": "ow_fountain"}
	)
	return w


static func _garden() -> World:
	var w := World.new("w5", "札の庭", "w4_deep_forest")
	_slot(
		w,
		"w5_first_signs",
		"はじめての札",
		"置かれた禁止を回収して手放す",
		{"species": "bunny", "building": "ow_garden"}
	)
	_slot(
		w,
		"w5_range_signs",
		"三つの重さの板",
		"石を一つずつ送る。小山は動物に任せ、3 枚の板で扉を開ける",
		{"species": "lamb", "building": "ow_house"}
	)
	_slot(
		w,
		StageCatalog.GARDEN_ID,
		"札の庭",
		"ジャンプブーツの初出。跳ぶ力と札を置き換え、社へ帰り橋を残す",
		{"hard": true, "grants": "HIGH_JUMP", "species": "kit", "building": "ow_fountain"}
	)
	_slot(
		w,
		"w5_ice_garden",
		"氷の庭",
		"氷の床×札: すべる石を杭で止めて棚の下の足場に",
		{"species": "bunny", "tint": Color("#dbeef7"), "building": "ow_stall"}
	)
	_slot(
		w,
		"w5_sign_relay",
		"向こう岸の石",
		"向こう岸の石を板から外し、庭の板はどうぶつか身近な重さで支える",
		{"species": "lamb", "building": "ow_garden"}
	)
	_slot(
		w,
		StageCatalog.FORT_ID,
		"砦跡",
		"鐘と要石・切れ目から要石を運ぶ",
		{"hard": true, "species": "wish", "building": "ow_lookout"}
	)
	return w


static func _peaks() -> World:
	var w := World.new("w6", "霧の峰", StageCatalog.FORT_ID)
	_slot(
		w,
		"w6_warp_stones",
		"ワープの石",
		"クライミンググローブの初出。ワープで箱を送るか、崖を登って受け入れ口を探す",
		{"grants": "CLIMB", "species": "bunny", "building": "ow_house"}
	)
	_slot(
		w,
		"w6_misty_terraces",
		"霧の段丘",
		"時の鐘×ワープの石: 鳴っている間に石で門の前へ",
		{"species": "lamb", "building": "ow_garden"}
	)
	_slot(
		w,
		"w6_peak_bells",
		"峰の鐘",
		"ワープと鐘の合図。異なる高さの鐘に向かう道を開く",
		{"hard": true, "species": "wish", "building": "ow_windmill"}
	)
	_slot(
		w,
		StageCatalog.EXPEDITION_ID,
		"遠征",
		"4 つの鐘を好きな順に・地方ごとのチェックポイント",
		{"hard": true, "species": "wish", "building": "ow_lookout"}
	)
	return w


static func _waters() -> World:
	var w := World.new("w7", "雲と水の峰", StageCatalog.EXPEDITION_ID)
	_slot(
		w,
		"w6_river_run",
		"流れる川",
		"流れの川を泳いで渡る・筏を押して流れに乗る",
		{"grants": "SWIM", "species": "kit", "building": "ow_fountain"}
	)
	_slot(
		w,
		"w6_long_ridge",
		"長い尾根",
		"泳ぎから滑空へ。浮く・重いを必要な区間で持ち替える",
		{"grants": "FLOAT", "species": "lamb", "building": "ow_stall"}
	)

	_slot(
		w,
		"w7_summit_1",
		"頂のふもと",
		"空では浮き、尾根の風には重さ。別々の役割に使う",
		{"hard": true, "grants": "HEAVY", "species": "bunny", "building": "ow_house"}
	)
	_slot(
		w,
		"w7_summit_2",
		"雲の階段",
		"空中ダッシュから滑空へ。浮く力と道を仲間に残す",
		{"species": "lamb", "building": "ow_garden"}
	)
	_slot(
		w,
		"w7_summit_4",
		"流れの上の鐘",
		"泳ぐ・筏・滑空から川に合う道を選び、鐘から崖の上へ",
		{"hard": true, "species": "kit", "building": "ow_stall"}
	)
	return w


static func _summit() -> World:
	var w := World.new("w8", "空の頂", "w7_summit_4")
	_slot(
		w,
		"w7_summit_3",
		"風と札の塔",
		"風で運ぶ箱・重さの板・札・時の鐘を組み合わせる",
		{"hard": true, "species": "wish", "building": "ow_windmill"}
	)
	_slot(
		w,
		"w7_summit_5",
		"みんなの橋",
		"二枚の板を支えたまま、動物・貸し渡し・ワープで合流",
		{"hard": true, "species": "bunny", "building": "ow_house"}
	)
	_slot(
		w,
		"w7_summit_6",
		"頂の祭り",
		"風・水・札・足場の組み合わせ。最後は全員で頂へ",
		{"hard": true, "species": "wish", "building": "ow_lookout"}
	)
	return w


static func _optional(id: String) -> World:
	var w := World.new(id, OptionalWorldPlan.title(id), OptionalWorldPlan.opened_by(id))
	w.optional = true
	w.secret = OptionalWorldPlan.secret(id)
	for entry: Array in OptionalWorldPlan.slots(id):
		_slot(
			w,
			"%s_%d" % [id, w.slots.size() + 1],
			String(entry[0]),
			String(entry[1]),
			{"hard": true, "species": String(entry[2]), "building": "ow_house"}
		)
	return w
