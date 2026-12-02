class_name OverworldScenery
extends RefCounted
## 広場の置物（木・草花・小石・見晴らし台のベンチ）の場所を決める（純粋なデータ。固定シードで毎回同じ）。
## docs/adr/0025 の決まり:
## - 足もとの小物（草花・草・小石。当たり判定なし）は地方のどこにでも少しだけ。洞くつの口のくぼみ・
##   戻った人の立ち位置・建物の区画の上には置かない
## - 木（当たり判定あり）は地方の縁の帯だけに、HubClearance で洞くつの口・道・戻る場所・区画・ほかの置物から離して
##   置く（町と地方の広場は空ける）
## - 木と足もとの小物の種類は地方のバイオームの飾りの組（BiomeDecor。docs/adr/0026）: 砂漠はサボテンと砂岩・
##   海はヤシと小舟と貝・森は大きな木ときのことシダ・花は花の茂みと棚・雪は雪の針葉樹と氷・雲は雲のかたまりと
##   虹の結晶・からくりは歯車と管・夜は三日月の灯りと星の結晶・温室は鉢植えとガラスの枠。草原は前と同じ木と草花。
##   寄り道の庭・小島（長方形）は、壁ぞいの縁の帯（RECT_RIM マス）にだけ置く
## - 置き場の無い飾り（前のポータルごとの街灯・出現地点の鉢植えと街灯とベンチ・庭の鉢植え）はやめた
##   （2026-12-02 本人「こういうのじゃま」）。島の底の岩は地形（TerrainGrid）が作る

const SEED := 20261121
## 足もとの小物の割合（マスごと）と種類
const CLUTTER_CHANCE := 0.07
## 木を置く縁の帯（地方の中心からの距離の割合がこれより外）と、そのマスに木を試す割合
const RIM := 0.74
const TREE_CHANCE := 0.22
## 寄り道の庭・小島（長方形の地方）で飾りを置く、壁ぞいの帯の幅（マス）と、そのマスに試す割合
const RECT_RIM := 3
const RECT_CHANCE := 0.3
## 足もとの小物を避ける半径: 戻った人の立ち位置から（口のくぼみの中には置かない）
const CLUTTER_SPOT_CLEAR := 0.8


static func scatter(layout: OverworldLayout, field: HeightField, room: HubClearance) -> void:
	_lookout(layout, room)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var avoid := _clutter_avoid(layout)
	for r in HubPlan.regions():
		var biome := Biome.for_world(r.id)
		var solids := BiomeDecor.solid_models(biome)
		var clutter := BiomeDecor.clutter_models(biome)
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
				if _on_rim(r, x, z, at) and roll < (RECT_CHANCE if r.is_rect() else TREE_CHANCE):
					var kind := String(solids[pick % solids.size()])
					if room.place(
						layout, OverworldLayout.PropSpec.new(kind, at, spin, size), false
					):
						continue
				if (
					roll > 1.0 - CLUTTER_CHANCE
					and not _near(at, avoid)
					and not _in_cave(layout, at)
					and not room.under_solid(at)
				):
					var small := String(clutter[pick % clutter.size()])
					layout.props.append(OverworldLayout.PropSpec.new(small, at, spin, size))
	# あとから置いた飾りの足もとに入った小物は外す（小物を当たり判定に埋めない）
	var kept: Array[OverworldLayout.PropSpec] = []
	for p in layout.props:
		if not (HubProps.is_clutter(p.model) and room.under_solid(p.position)):
			kept.append(p)
	layout.props = kept


## 飾り（当たり判定あり）を置く縁の帯か。楕円の島は中心からの距離の割合が RIM より外、長方形の庭・小島は
## 壁から RECT_RIM マスまで。
static func _on_rim(r: HubPlan.Region, x: int, z: int, at: Vector3) -> bool:
	if r.is_rect():
		var inside := mini(
			mini(x - r.rect.position.x, r.rect.end.x - 1 - x),
			mini(z - r.rect.position.y, r.rect.end.y - 1 - z)
		)
		return inside < RECT_RIM
	var d := Vector2((at.x - r.center.x) / r.radius.x, (at.z - r.center.y) / r.radius.y)
	return d.length() > RIM


## 高台の上の見晴らし（ベンチ 1 つと花）。高台の仕掛け（窪みのブロック）から離れた東の端。
static func _lookout(layout: OverworldLayout, room: HubClearance) -> void:
	var top := Vector3(18.0, 2.0, 10.0)
	room.place(layout, OverworldLayout.PropSpec.new("hub_bench", top, -PI * 0.5), true)
	for k in 4:
		var at := top + Vector3(-1.2, 0.0, -1.5 + k)
		layout.props.append(OverworldLayout.PropSpec.new("flower", at, float(k), 1.2))


## 足もとの小物を置かない円: [中心, 半径]（戻った人の立ち位置・区画）。
static func _clutter_avoid(layout: OverworldLayout) -> Array:
	var result: Array = []
	for c in layout.caves:
		for spot in c.returns:
			result.append([spot, CLUTTER_SPOT_CLEAR])
	for entry: Array in HubPlan.all_plots():
		result.append([(entry[2] as Array)[0], HubPlan.PLOT_RADIUS])
	return result


## 洞くつの口のくぼみ（と口の前 1 m）の中か。
static func _in_cave(layout: OverworldLayout, at: Vector3) -> bool:
	for c in layout.caves:
		if c.alcove.grow(1.0).has_point(at + Vector3(0.0, 0.1, 0.0)):
			return true
	return false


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
