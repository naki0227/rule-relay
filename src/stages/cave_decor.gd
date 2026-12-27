class_name CaveDecor
extends RefCounted
## 洞くつの口のまわりの、そのワールドらしい飾り（当たり判定のある置物）と、口のわきの立て札 1 つ
## （純粋なデータ。docs/adr/0027）。口のくぼみの中の暗い内張り・明かり・つらら・つる・管は見た目だけで、
## CaveMouth が作る（どれも岩の面や天井に付いていて、歩く所には出ない）。
##
## - 飾りは口のわき（地面。立て札と反対のわき）か、口の上の山の上（くぼみの天井より奥）に置く。どれも HubClearance を通す
##   （口の前の通り道・戻った人の立ち位置とカメラから離す）。置けなければ置かない（固定ではない）
## - 立て札は口のわきの前。地方の広場から来る道と反対の側から順に、置ける所（SIGN_SPOTS）を探す。文はワールドの
##   名前と進み具合（「鐘の谷 3/6」。CaveSpec.caption）。どこにも置けなければ layout.rejected に残す（テストで落とす）
## 座標は口の面の真ん中から: side（外を向いて右が +）・out（外が +、山の中が -）。

## 立て札を試す場所（口の面から [道と反対の側への横, 外]。前から順に）
const SIGN_SPOTS: Array[Vector2] = [
	Vector2(2.8, 2.2),
	Vector2(3.3, 1.2),
	Vector2(2.8, 3.4),
	Vector2(-2.8, 2.2),
	Vector2(-3.3, 1.2),
	Vector2(4.2, 2.6),
	Vector2(-4.2, 2.6),
	Vector2(3.4, 4.6),
]

## ワールド → [[モデル, side, out, 山の上か, 向きのずれ, 大きさ], ...]
const SETS := {
	# 草原の丘: 口の上に丸い木、わきに草花
	"w1":
	[
		["tree_round", 2.9, 0.9, false, 0.0, 1.0],
		["tree_round", -1.2, -4.6, true, 1.0, 1.1],
		["tree_tall", 2.2, -4.6, true, 2.0, 1.0],
	],
	# 砂岩の割れ目: 両わきに砂岩の柱、上にサボテン
	"w2":
	[
		["decor_sand_pillar", 2.8, 0.8, false, 0.0, 1.0],
		["decor_sand_pillar", -2.8, 0.6, false, 0.6, 1.15],
		["decor_cactus", 1.0, -4.6, true, 0.3, 1.0],
	],
	# 浜の岩の洞: わきにヤシ、上にもヤシ
	"w3":
	[
		["decor_palm", 3.0, 1.0, false, 0.4, 1.0],
		["decor_palm", -1.5, -4.6, true, 2.2, 1.1],
	],
	# 森の大岩の下: 口の上に大きな木（根が口にかかる）と、わきの枯れ木（奥の毒の沼の気配）
	"w4":
	[
		["decor_big_tree", 0.0, -4.6, true, 0.0, 1.2],
		["decor_dead_tree", 2.9, 0.9, false, 0.5, 0.9],
	],
	# 札の城: 門のわきと屋根の上に旗
	"w5":
	[
		["decor_banner", 2.7, 0.8, false, 0.0, 1.0],
		["decor_banner", -1.8, -4.6, true, 0.0, 1.0],
		["decor_banner", 1.8, -4.6, true, 0.0, 1.0],
	],
	# 雪山の氷の洞くつ: わきに氷の結晶、上に雪の針葉樹
	"w6":
	[
		["decor_ice_crystal", 2.8, 0.8, false, 0.3, 1.1],
		["decor_snow_pine", 1.2, -4.6, true, 0.0, 1.0],
		["decor_snow_pine", -1.4, -4.6, true, 0.9, 0.8],
	],
	# 火の山の口: わきと頂に柱の形の玄武岩
	"w7":
	[
		["decor_basalt", 2.9, 0.9, false, 0.0, 1.0],
		["decor_basalt", -1.6, -4.6, true, 0.8, 1.1],
		["decor_basalt", 1.8, -4.6, true, 1.6, 1.2],
	],
	# 天空の宮殿: わきに雲、上に星
	"w8":
	[
		["decor_cloud_puff", 2.9, 0.9, false, 0.25, 1.0],
		["decor_star_crystal", -1.6, -4.2, true, 0.7, 1.0],
	],
	# 管の付いた洞くつ: 口の両わきに真鍮の管、上に歯車
	"o1":
	[
		["decor_pipe", 2.6, 0.6, false, 0.0, 1.0],
		["decor_pipe", -2.6, 0.6, false, PI, 1.0],
		["decor_gear", 0.0, -4.6, true, 0.0, 1.0],
	],
	# 星の洞くつ: わきに星の結晶と三日月の灯り
	"o2":
	[
		["decor_star_crystal", 2.8, 0.8, false, 0.4, 1.1],
		["decor_star_crystal", -0.8, -4.6, true, 1.4, 1.0],
	],
	# つるの洞くつ: わきに鉢植え、上にガラスの枠
	"o3":
	[
		["decor_potted_plant", 2.8, 0.8, false, 0.0, 1.0],
		["decor_glass_frame", 0.6, -4.6, true, 0.0, 1.0],
	],
}


static func place(layout: OverworldLayout, field: HeightField, room: HubClearance) -> void:
	for spec in layout.caves:
		var c := HubPlan.cave(spec.world_id)
		var sign_side := _sign(layout, spec, c, room)
		for entry: Array in SETS.get(spec.world_id, []):
			# 地面の飾りは立て札と反対のわきへ（同じわきだと立て札とぶつかる）
			var side := float(entry[1]) * (-sign_side if not bool(entry[3]) else 1.0)
			var at := local_point(c, side, float(entry[2]))
			var top := field.top(floori(at.x), floori(at.z))
			var ground := HubPlan.region(c.id).height
			if bool(entry[3]) != (top > ground) or top <= HeightField.EMPTY:
				continue  # 山の上のつもりが地面・地面のつもりが山（形を変えたとき）。置かない
			at.y = float(top)
			var prop := OverworldLayout.PropSpec.new(
				String(entry[0]), at, spec.facing + float(entry[4]), float(entry[5])
			)
			room.place(layout, prop, false, "cave %s" % spec.world_id)


## 口の面の真ん中から side・out の場所（高さは口の地面）。
static func local_point(c: HubPlan.Cave, side: float, out: float) -> Vector3:
	var face := HubPlan.mouth_point(c)
	var s := HubPlan.side_of(c)
	return face + Vector3(s.x, 0.0, s.y) * side + Vector3(c.out.x, 0.0, c.out.y) * out


## 立て札を置き、置いたわき（横の +1 / -1）を返す。
static func _sign(
	layout: OverworldLayout, spec: OverworldLayout.CaveSpec, c: HubPlan.Cave, room: HubClearance
) -> float:
	var face := HubPlan.mouth_point(c)
	var plaza := HubPlan.region(c.id).plaza
	var side := Vector2(HubPlan.side_of(c))
	var away := -1.0 if (plaza - Vector2(face.x, face.z)).dot(side) > 0.0 else 1.0
	var at := local_point(c, away * SIGN_SPOTS[0].x, SIGN_SPOTS[0].y)
	var placed_side := away
	for spot in SIGN_SPOTS:
		var p := local_point(c, away * spot.x, spot.y)
		if room.fits(p, HubProps.footprint("hub_lamp")):
			at = p
			placed_side = signf(away * spot.x)
			break
	var sign := OverworldLayout.SignSpec.new(at, spec.caption())
	sign.world_id = spec.world_id
	room.place_sign(layout, sign)
	return placed_side
