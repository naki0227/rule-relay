class_name StageObjectives
extends RefCounted
## ステージの目的の一覧（画面の隅の短いチェックリスト。docs/adr/0020）。ステージのクリア条件（ClearCondition）
## から作る純粋なデータで、物理に依存しない。
##
## - 条件の木（ALL_OF の中も）を葉に分け、同じ種類・同じ文の葉を 1 行にまとめる（鐘 3 つ → 「鐘を鳴らす 0/3」）
## - 行の順: どうぶつ → 運ぶ物 → 鐘 → 時の鐘 → 高い所 → ゴール（ゴールはいつも最後。クリアの決め手なので）
## - 文は条件の objective_text があればそれ、無ければ種類と対象（生き物か・時の鐘か）から決める
## - 進み具合（行ごとの「できた数 / 要る数」）はホストが ClearCondition.is_met と同じ材料（snapshot）で数え、
##   party の配信で参加者へ届ける（PartyDirector）。参加者は自分で数えない（全員の画面が同じになる）
## 一覧は表示だけで、クリアの判定はこれまでどおり ClearCondition が決める（順番も強制しない）。

enum Icon { ANIMAL, CARRY, BELL, TIMED_BELL, HEIGHT, GOAL, OTHER }

const TEXT_ANIMAL := "どうぶつを巣へ"
const TEXT_CARRY := "ブロックを運ぶ"
const TEXT_BELL := "鐘を鳴らす"
const TEXT_TIMED_BELL := "時の鐘を鳴らす"
const TEXT_OTHER := "しかけを動かす"
const TEXT_HEIGHT := "高い所へのぼる"
const TEXT_GOAL := "全員でゴールへ"
## ひとりのとき（要る人が 1 人以下）のゴールの文。
const TEXT_GOAL_SOLO := "ゴールへ"

## 目的を拡大したときに見せる、攻略の糸口の一例。入力の割り当てには依存しない。
const GUIDE := {
	"intro_jump_lend": "石にジャンプを貸し、上に乗って跳ばそう",
	"relay_carry": "跳ぶ力は一つ。石を岩棚に寄せるか、その場から跳ばして移ろう",
	"w1_lift_steps": "石を落とす向きを選び、借りた跳ぶ力をどうぶつに返そう",
	"w1_push_path": "東は溝一列、西は二列。ひなに一段ずつ続く道を作ろう",
	"hill_top": "西の台か東の尾根で登り、どちらかの板に石を残そう",
	"quarry": "底の板は橋の手前、高い板は橋の奥を支える",
	"bell_valley": "手前の鐘で橋を開け、次の橋を石で支えよう",
	"w2_echo_bells": "鐘の合図で動く石に乗ろう",
	"three_bells": "左右の鐘で道を開け、石を板に残して北の鐘へ",
	"w2_rolling_shots": "石を曲がり角まで運び、橋を支えて鐘へ",
	"w2_timed_bells": "島から島へ鐘を鳴らし、渡れる道をつなごう",
	"windy_ridge": "尾根の台にジャンプを貸し、最後の橋は岩で支えよう",
	"w3_dash_beach": "谷の手前で跳び、空中でダッシュ",
	"w3_shuttle_cove": "足場が近づくのを待って乗り継ごう",
	"floating_isles": "島の距離で跳び方を変えよう",
	"w3_wind_path": "風が吹く向きと、やむ瞬間を見よう",
	"w3_gap_relay": "ひつじを岩へ。鐘かレバーで帰り道を残そう",
	"w3_cloud_corridor": "合図で足場を呼び、木の実か発射台で長い橋を",
	"w4_nut_toss": "切り株に登った子に「投げる」を貸そう",
	"w4_creature_ladder": "動物には石で足場を作り、自分は復帰できる登り口を探そう",
	"creature_nest": "子どもが崖を登るための力を探そう",
	"w4_weight_plates": "板を押し続ける相手に「重い」を貸そう",
	"w4_herd_path": "前進を残し、３匹に移動を貸そう",
	"w4_deep_forest": "木の実で鐘を鳴らし、板に重さを残そう",
	"w5_first_signs": "禁止札を取り、使わない石に移そう",
	"w5_range_signs": "石を一つずつ板に送り、子ひつじを小山へ",
	"ban_garden": "社への橋は、手前か向こうの板に石を残して支えよう",
	"w5_ice_garden": "氷の上で石が止まる場所を先に決めよう",
	"w5_sign_relay": "遠くの石まで禁止札を投げてみよう",
	"ruined_fort": "切れ目を探して、要石を運び出そう",
	"w6_warp_stones": "広場からも東からも、石を北の岩へ送れる",
	"w6_misty_terraces": "時の鐘を鳴らす前に転送先を確かめよう",
	"w6_peak_bells": "鐘の合図とワープをつなぎ、空を浮こう",
	"w6_river_run": "泳ぐか筏で東岸へ。岸の石で桟橋を支えよう",
	"w6_long_ridge": "池の板に浮き台を寄せると、見晴らしが上がる",
	"long_expedition": "各地の台座に立ち寄り、４つの鐘を巡ろう",
	"w7_summit_1": "追い風に乗って浮き、突風には重さを",
	"w7_summit_2": "小山と着地島のどちらからでも橋を支えられる",
	"w7_summit_3": "重い板か塔の着地板で橋を残し、力を回収しよう",
	"w7_summit_4": "島の鐘を鳴らし、向こう岸の岩壁を越えよう",
	"w7_summit_5": "２枚の板を押したまま橋を渡ろう",
	"w7_summit_6": "風と水に合わせて装備を替え、頂へ",
	"o1_1": "力を貸した箱をワープの石に送ろう",
	"o1_2": "時の鐘が鳴る間に箱を戸口へ進めよう",
	"o1_3": "発射台を運び、時の鐘を鳴らし続けよう",
	"o1_4": "札を預ける箱と、跳ばす箱を分けよう",
	"o1_5": "西の戸口に箱を残し、東へはワープで",
	"o2_1": "風の向きを見て、追い風で浮こう",
	"o2_2": "横風には重さを、滑空には浮く力を",
	"o2_3": "低い島へ降りて、風で登り直そう",
	"o2_4": "足場に着地すると、またダッシュできる",
	"o2_5": "横風の橋を渡ったら滑空の準備を",
	"o3_1": "氷の箱は止まる位置から逆算しよう",
	"o3_2": "筏を一歩ずつ進め、動物の橋にしよう",
	"o3_3": "動物を板に導き、札を移す順を考えよう",
	"o3_4": "泳ぐときは「重い」をかばんに戻そう",
	"o3_5": "氷から水路へ筏を滑らせ、道をつなごう",
}


## 一覧の 1 行。
class Item:
	var icon: Icon = Icon.OTHER
	var text: String = ""
	## この行にまとめた条件（葉）
	var conditions: Array[ClearCondition] = []
	## できた数 / 要る数（ゴールは「ゴールにいる生きている人 / 生きている人」）
	var done: int = 0
	var total: int = 0

	func is_met() -> bool:
		return total > 0 and done >= total

	## 画面に出す文（数は 2 つ以上要るときだけ。ひとりのゴールは「ゴールへ」）。
	func label() -> String:
		var head := text
		if icon == Icon.GOAL and total <= 1 and text == TEXT_GOAL:
			head = TEXT_GOAL_SOLO
		if total > 1:
			return "%s %d/%d" % [head, mini(done, total), total]
		return head

	## テスト・ログ用の文（印つき）。
	func describe() -> String:
		return "%s %s" % ["[x]" if is_met() else "[ ]", label()]


## 定義から一覧を作る（数はまだ 0。measure で数える）。クリア条件が無ければ空。
## ヒント欄の一文。立体迷路の配置では、答えを書かないその迷路の文を出す。
static func guide_for(def: StageDef, stage_id: String) -> String:
	if def != null and def.solid_terrain:
		return StageMazes.guide(stage_id)
	return str(GUIDE.get(stage_id, ""))


static func build(def: StageDef) -> Array[Item]:
	var items: Array[Item] = []
	if def == null or def.is_hub():
		return items
	var leaves: Array[ClearCondition] = []
	_collect(def.clear_condition, leaves)
	var by_key: Dictionary[String, Item] = {}
	for leaf in leaves:
		var icon := _icon_of(def, leaf)
		var text := leaf.objective_text if leaf.objective_text != "" else _default_text(icon)
		var key := "%d|%s" % [icon, text]
		if not by_key.has(key):
			var item := Item.new()
			item.icon = icon
			item.text = text
			by_key[key] = item
			items.append(item)
		by_key[key].conditions.append(leaf)
	for item in items:
		item.total = item.conditions.size()
	items.sort_custom(func(a: Item, b: Item) -> bool: return int(a.icon) < int(b.icon))
	return items


## 一覧の進み具合を数える（権威だけが呼ぶ。snapshot は ClearCondition.is_met と同じ形）。
## 返り値は [できた数, 要る数] を行の順に並べたもの（配信する形）。items にもそのまま入れる。
static func measure(items: Array[Item], snapshot: Dictionary) -> PackedInt32Array:
	var counts := PackedInt32Array()
	for item in items:
		if item.icon == Icon.GOAL:
			_count_goal(item, snapshot)
		else:
			item.done = 0
			for c in item.conditions:
				if c.is_met(snapshot):
					item.done += 1
			item.total = item.conditions.size()
		counts.append(item.done)
		counts.append(item.total)
	return counts


## 配信で届いた数を一覧に入れる（参加者）。形が合わなければ何もしない。
static func apply(items: Array[Item], counts: PackedInt32Array) -> void:
	if counts.size() != items.size() * 2:
		return
	for i in items.size():
		items[i].done = counts[i * 2]
		items[i].total = counts[i * 2 + 1]


## 一覧の文（テスト・一時停止の画面用）。
static func describe_all(items: Array[Item]) -> PackedStringArray:
	var lines := PackedStringArray()
	for item in items:
		lines.append(item.describe())
	return lines


static func _collect(c: ClearCondition, out: Array[ClearCondition]) -> void:
	if c == null:
		return
	if c.kind == ClearCondition.Kind.ALL_OF:
		for part in c.parts:
			_collect(part, out)
	elif c.kind != ClearCondition.Kind.NONE:
		out.append(c)


static func _icon_of(def: StageDef, c: ClearCondition) -> Icon:
	match c.kind:
		ClearCondition.Kind.ALL_AT_GOAL:
			return Icon.GOAL
		ClearCondition.Kind.REACH_HEIGHT:
			return Icon.HEIGHT
		ClearCondition.Kind.CARRY_OBJECT:
			for creature in def.creatures:
				if creature.key == c.target_key:
					return Icon.ANIMAL
			return Icon.CARRY
		ClearCondition.Kind.SUPPORTED:
			return Icon.CARRY
		ClearCondition.Kind.ONE_BELL:
			return Icon.BELL
		ClearCondition.Kind.ACTIVATE:
			for door in def.mechanisms.doors:
				if door.inverted and door.key == c.target_key:
					return Icon.CARRY
			for timed in def.mechanisms.timed_bells:
				if timed.key == c.target_key:
					return Icon.TIMED_BELL
			for bell in def.bells:
				if bell.key == c.target_key:
					return Icon.BELL
	return Icon.OTHER


static func _default_text(icon: Icon) -> String:
	match icon:
		Icon.ANIMAL:
			return TEXT_ANIMAL
		Icon.CARRY:
			return TEXT_CARRY
		Icon.BELL:
			return TEXT_BELL
		Icon.TIMED_BELL:
			return TEXT_TIMED_BELL
		Icon.HEIGHT:
			return TEXT_HEIGHT
		Icon.GOAL:
			return TEXT_GOAL
	return TEXT_OTHER


## ゴールの行: 生きている人のうち、ゴールの箱にいる人の数 / 生きている人の数。
static func _count_goal(item: Item, snapshot: Dictionary) -> void:
	var active := snapshot.get("active", PackedInt32Array()) as PackedInt32Array
	var inside := 0
	for id in active:
		for c in item.conditions:
			if ClearCondition.at_goal(snapshot, id, c.area):
				inside += 1
				break
	item.done = inside
	item.total = active.size()
