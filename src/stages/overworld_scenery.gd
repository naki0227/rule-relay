class_name OverworldScenery
extends RefCounted
## 広場の置物（木・草花・小石・見晴らし台のベンチ）の場所を決める（純粋なデータ。固定シードで毎回同じ）。
## docs/adr/0025 の決まり:
## - 足もとの小物（草花・草・小石。当たり判定なし）は地方のどこにでも少しだけ。ポータルの門・入口の箱・
##   戻った人の立ち位置・建物の区画の上には置かない
## - 木（当たり判定あり）は地方の縁の帯だけに、HubClearance で門・道・戻る場所・区画・ほかの置物から離して置く
##   （広場の真ん中と弧の内側は空ける）。地方らしい飾りは見た目の担当（Biome）が後で足す
## - 置き場の無い飾り（ポータルごとの街灯・出現地点の鉢植えと街灯とベンチ・庭の鉢植え）はやめた
##   （2026-12-02 本人「こういうのじゃま」）。島の底の岩は地形（TerrainGrid）が作る

const SEED := 20261121
## 足もとの小物の割合（マスごと）と種類
const CLUTTER_CHANCE := 0.07
const CLUTTER: PackedStringArray = ["flower", "flower", "grass_tuft", "pebbles"]
## 木を置く縁の帯（地方の中心からの距離の割合がこれより外）と、そのマスに木を試す割合
const RIM := 0.74
const TREE_CHANCE := 0.22
## 木を置く地方（本編の島だけ。寄り道の庭・小島は門で手いっぱい）
const TREE_REGIONS: PackedStringArray = ["w1", "w2", "w3", "w4", "w5", "w6", "w7"]
## 足もとの小物を避ける半径: 門の中心から・戻った人の立ち位置から
const CLUTTER_PORTAL_CLEAR := 2.0
const CLUTTER_SPOT_CLEAR := 0.8


static func scatter(layout: OverworldLayout, field: HeightField, room: HubClearance) -> void:
	_lookout(layout, room)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var avoid := _clutter_avoid(layout)
	for r in HubPlan.regions():
		var lo: Vector2i
		var hi: Vector2i
		if r.is_rect():
			lo = r.rect.position
			hi = r.rect.end - Vector2i.ONE
		else:
			lo = Vector2i(floori(r.center.x - r.radius.x), floori(r.center.y - r.radius.y))
			hi = Vector2i(ceili(r.center.x + r.radius.x), ceili(r.center.y + r.radius.y))
		for z in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var roll := rng.randf()
				var pick := rng.randi()
				var spin := rng.randf() * TAU
				var size := rng.randf_range(0.8, 1.2)
				if not r.has_cell(x, z):
					continue
				var h := field.top(x, z)
				if h != r.height or not _flat_around(field, x, z, h):
					continue
				var at := Vector3(x + 0.5, float(h), z + 0.5)
				if not r.is_rect() and TREE_REGIONS.has(r.id) and roll < TREE_CHANCE:
					var d := Vector2(
						(at.x - r.center.x) / r.radius.x, (at.z - r.center.y) / r.radius.y
					)
					if d.length() > RIM:
						var kind := "tree_round" if pick % 3 != 0 else "tree_tall"
						if room.place(
							layout, OverworldLayout.PropSpec.new(kind, at, spin, size), false
						):
							continue
				if roll > 1.0 - CLUTTER_CHANCE and not _near(at, avoid):
					var small := CLUTTER[pick % CLUTTER.size()]
					layout.props.append(OverworldLayout.PropSpec.new(small, at, spin, size))


## 高台の上の見晴らし（ベンチ 1 つと花）。高台の仕掛け（窪みのブロック）から離れた東の端。
static func _lookout(layout: OverworldLayout, room: HubClearance) -> void:
	var top := Vector3(18.0, 2.0, 10.0)
	room.place(layout, OverworldLayout.PropSpec.new("hub_bench", top, -PI * 0.5), true)
	for k in 4:
		var at := top + Vector3(-1.2, 0.0, -1.5 + k)
		layout.props.append(OverworldLayout.PropSpec.new("flower", at, float(k), 1.2))


## 足もとの小物を置かない円: [中心, 半径]（門・入口・戻った人の立ち位置・区画）。
static func _clutter_avoid(layout: OverworldLayout) -> Array:
	var result: Array = []
	for p in layout.portals:
		result.append([p.position, CLUTTER_PORTAL_CLEAR])
		for spot in p.returns:
			result.append([spot, CLUTTER_SPOT_CLEAR])
	for r in HubPlan.regions():
		for plot: Array in HubPlan.plots(r.id):
			result.append([plot[0], HubPlan.PLOT_RADIUS])
	return result


static func _near(at: Vector3, circles: Array) -> bool:
	for circle: Array in circles:
		var c := circle[0] as Vector3
		if Vector2(at.x - c.x, at.z - c.z).length() < float(circle[1]):
			return true
	return false


## 四方が同じ高さの地面か（崖の縁・道の上に置かない）。
static func _flat_around(field: HeightField, x: int, z: int, h: int) -> bool:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if field.top(x + d.x, z + d.y) != h:
			return false
	return true
