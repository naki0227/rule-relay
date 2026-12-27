class_name MazeKit
extends RefCounted
## 立体迷路のステージを作る道具。中身の詰まった山を積み（fill）、部屋・洞くつ・道を掘る（carve）。
## 高さの地図（IslandMap）と違い、同じマスの上に何段でも床を重ねられる。
## 作り方と決まりは docs/stage-redesign/maze-guide.md。使い終わりに finish(stage) を 1 回呼ぶ。

## 掘るときに「空まで」を表す高さ。
const SKY := 60

## 上面も側面も断面も、同じ素材のまま見せる種類（巨木・葉・石積み・屋根・温室のガラスと鉄骨）。ほかの岩は上面だけ草や砂になる。
const WHOLE: Array[String] = [
	"wood",
	"leaf",
	"brick",
	"slate",
	"frost",
	"timber",
	"brass",
	"iron",
	"enamel",
	"trim",
	"ember",
	"moon",
	"nightslate",
	"plank",
	"pane",
	"girder",
	"tile",
	"terra",
	"soil",
	"dune",
	"strata"
]

## この高さ以上の、空が見える床は草にする（それより下は砂）。paint と fill の "grass" "ice" はこれより優先。
var grass_from := 0

var _cells: Dictionary[Vector3i, String] = {}
var _paint: Dictionary[Vector3i, String] = {}
var _top := 0


## 箱を積む（両端のマスを含む）。床の上面が y = h なら、y1 は h - 1。
func fill(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, kind := "rock") -> void:
	_top = maxi(_top, y1)
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				_cells[Vector3i(x, y, z)] = kind


## 箱を掘る。y0 が床の高さ（立つ高さ）。y1 を SKY にすると空まで開く。
func carve(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, mini(y1, _top) + 1):
			for z in range(z0, z1 + 1):
				_cells.erase(Vector3i(x, y, z))


## 階段の 1 段: 高さ height の床まで埋め、上を headroom マス空ける。base は埋め始めの高さ。
func step(
	x0: int, z0: int, x1: int, z1: int, height: int, base := 0, headroom := 4, kind := "rock"
) -> void:
	fill(x0, base, z0, x1, height - 1, z1, kind)
	carve(x0, height, z0, x1, height + headroom - 1, z1)


## from の高さから to まで、1 段ずつ direction へ続く階段（1 段の奥行き depth、幅は width）。
## at は 1 段目の最小の角。上がるときの direction は (1,0) (-1,0) (0,1) (0,-1)。
func stairs(
	at: Vector2i, direction: Vector2i, width: int, from: int, to: int, depth := 2, base := 0
) -> void:
	for i in to - from:
		var a := at + direction * i * depth
		var b := a + direction * (depth - 1)
		var across := Vector2i(absi(direction.y), absi(direction.x)) * (width - 1)
		step(
			mini(a.x, b.x),
			mini(a.y, b.y),
			maxi(a.x, b.x) + across.x,
			maxi(a.y, b.y) + across.y,
			from + i + 1,
			base
		)


## 上ほど細くなる岩山（登れない飾りの山。輪かくを四角い箱に見せない）。base は裾の高さ。
func mound(x: int, z: int, radius: int, height: int, base: int, kind := "rock") -> void:
	for h in height:
		var r := radius - floori(float(h * radius) / height)
		fill(x - r, base + h, z - r + 1, x + r, base + h, z + r - 1, kind)
		fill(x - r + 1, base + h, z - r, x + r - 1, base + h, z + r, kind)


## 丸い丘・らせんの道など、式で形を決める山。height_of(x, z) の高さの床まで base から埋める（base 以下なら何もしない）。
func terrain(x0: int, z0: int, x1: int, z1: int, height_of: Callable, base := -1) -> void:
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var height := height_of.call(x, z) as int
			if height > base:
				fill(x, base, z, x, height - 1, z)


## 山のふちを崩す: 外の辺から width マスを、外ほど低く（ふちで高さ low）、grain マスごとの段にして削る。
## 輪かくを四角い箱に見せない。中の部屋・道には届かない幅にする。
func crumble(x0: int, z0: int, x1: int, z1: int, width: int, low: int, grain := 4) -> void:
	var limits: Dictionary[Vector2i, int] = {}
	for cell: Vector3i in _cells.keys():
		if cell.x < x0 or cell.x > x1 or cell.z < z0 or cell.z > z1:
			continue
		var patch := Vector2i(floori(float(cell.x) / grain), floori(float(cell.z) / grain))
		if not limits.has(patch):
			var mid := (Vector2(patch) + Vector2.ONE * 0.5) * grain
			var inside := minf(minf(mid.x - x0, x1 + 1 - mid.x), minf(mid.y - z0, z1 + 1 - mid.y))
			var rough := float(posmod(patch.x * 7919 + patch.y * 5167 + patch.x * patch.y * 31, 97))
			var share := inside / width * (0.65 + rough / 97.0 * 0.7)
			limits[patch] = (
				SKY if inside >= width else low + roundi(maxf(0.0, share) * (_top + 1 - low))
			)
		if cell.y >= limits[patch]:
			_cells.erase(cell)


## 丸い塔・切り株・木の幹（幹は kind = "wood"、葉の茂みは "leaf"、青い氷の崖は "glacier" = 床は滑らない）。
func column(x: int, z: int, radius: int, y0: int, y1: int, kind := "rock") -> void:
	_disc(x, z, radius, func(a: int, b: int) -> void: fill(a, y0, b, a, y1, b, kind))


## さかさの円すい屋根。上の面が y（立つ高さではなく一番上のマス）、半径 radius から下へ細くなる。
func hanging_roof(x: int, z: int, y: int, radius: int, kind := "nightslate") -> void:
	var top := y
	for r in range(radius, 0, -2):
		var deep := 1 if r == radius else 3
		column(x, z, r, top - deep + 1, top, kind)
		top -= deep
	fill(x, top - 2, z, x, top, z, kind)


## 寝かせた歯車（上を歩ける丸い床）。at はまんなかの一番下のマス、厚みは thick。teeth 枚の歯が半径 radius から
## tooth マス外へ出る。turn 度だけ回す。
func gear(
	at: Vector3i, radius: int, thick: int, teeth: int, tooth := 2, turn := 0.0, kind := "brass"
) -> void:
	_cog(
		radius,
		teeth,
		tooth,
		turn,
		func(a: int, b: int) -> void:
			fill(at.x + a, at.y, at.z + b, at.x + a, at.y + thick - 1, at.z + b, kind)
	)


## 立てた歯車（壁の飾り。まんなか at、厚みは奥行き deep マス、正面は南北。east_west なら東西）。
func wheel(
	at: Vector3i, radius: int, teeth: int, hole: int, deep := 1, east_west := false, kind := "brass"
) -> void:
	_cog(
		radius,
		teeth,
		1,
		0.0,
		func(a: int, b: int) -> void:
			var far := Vector2(a, b).length()
			var spoke := absi(a) <= 0 or absi(b) <= 0
			if far < hole + 0.4 and far > 1.5 and not spoke:
				return
			for i in deep:
				var c := at + (Vector3i(i, b, a) if east_west else Vector3i(a, b, i))
				fill(c.x, c.y, c.z, c.x, c.y, c.z, kind)
	)


func _cog(radius: int, teeth: int, tooth: int, turn: float, each: Callable) -> void:
	var span := radius + tooth
	for a in range(-span, span + 1):
		for b in range(-span, span + 1):
			var far := Vector2(a, b).length()
			var part := wrapf((rad_to_deg(atan2(b, a)) - turn) * teeth / 360.0, 0.0, 1.0)
			if far <= radius + 0.4 or (far <= span + 0.4 and (part < 0.25 or part >= 0.75)):
				each.call(a, b)


## 丸い部屋・たて穴。
func shaft(x: int, z: int, radius: int, y0: int, y1: int) -> void:
	_disc(x, z, radius, func(a: int, b: int) -> void: carve(a, y0, b, a, y1, b))


## 石を落とさないための低い縁（1 段）。床の高さが up_to 以下で、となりが depth より深く落ちている列の上へ足す。
## depth を省くと、島の外だけを縁どる。人は跳べば越えられる。except の範囲（x, z）は空けておく（橋の口など）。
func curb(area: Rect2i, up_to: int, depth := SKY, except := Rect2i()) -> void:
	var tops: Dictionary[Vector2i, int] = {}
	for cell in _cells:
		var at := Vector2i(cell.x, cell.z)
		tops[at] = maxi(tops.get(at, -SKY * 2), cell.y + 1)
	for at in tops:
		if not area.has_point(at) or except.has_point(at) or tops[at] > up_to:
			continue
		for side: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			if tops.get(at + side, -SKY * 2) < tops[at] - depth:
				_cells[Vector3i(at.x, tops[at], at.y)] = "rock"


## 丸い壁に沿って巻き上がる棚。中心 middle（x, z）からの距離 ring.x〜ring.y、角度 at 度（0 = 東、90 = 南）から
## 1 段ごとに turn 度ずつ回り、steps.x から steps.y の高さまで 1 段ずつ。厚み 2 なので、下の段の上も歩ける。
func spiral(
	middle: Vector2i, ring: Vector2, at: float, turn: float, steps: Vector2i, kind := "rock"
) -> void:
	var span := ceili(ring.y)
	for a in range(-span, span + 1):
		for b in range(-span, span + 1):
			var far := Vector2(a, b).length()
			if far < ring.x or far > ring.y:
				continue
			var angle := rad_to_deg(atan2(b, a))
			for h in range(steps.x, steps.y + 1):
				var off := absf(wrapf(angle - at - turn * (h - steps.x), -180.0, 180.0))
				if off <= absf(turn) * 0.5 + 0.01:
					var cell := Vector3i(middle.x + a, h, middle.y + b)
					fill(cell.x, h - 2, cell.z, cell.x, h - 1, cell.z, kind)


## 葉の茂み（登れない飾り。まんなかの高さ y、半径 radius、厚みは半分）。もうあるマスには重ねない。
func canopy(x: int, y: int, z: int, radius: int) -> void:
	for a in range(-radius, radius + 1):
		for b in range(-radius, radius + 1):
			for c in range(-radius / 2, radius / 2 + 1):
				var cell := Vector3i(x + a, y + c, z + b)
				var tier := floori(absi(c) / 2.0) * 2  # 2 段ずつ同じ形（当たり判定の箱を減らす）
				if a * a + b * b + tier * tier * 5 <= radius * radius + 1 and not _cells.has(cell):
					fill(cell.x, cell.y, cell.z, cell.x, cell.y, cell.z, "leaf")


# --- 城の部品 -----------------------------------------------------------------


## 胸壁。(x0, z0) から (x1, z1) への 1 列に、低い壁 rail 段（上に物が落ちない縁）と、
## 1 マスおきの歯（高さ tall）を立てる。y は歩く床の高さ。
func battlement(
	x0: int, z0: int, x1: int, z1: int, y: int, rail := 1, tall := 1, kind := "brick"
) -> void:
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var top := y + rail - 1 + (tall if posmod(x + z, 2) == 0 else 0)
			if top >= y:
				fill(x, y, z, x, top, z, kind)


## アーチの門・廊下。床の高さ y から height の高さまで掘り、上の角を残して丸く見せる。
## 通り抜ける向きが東西なら through_x = true（幅は z の向き）。
func arch(
	x0: int, z0: int, x1: int, z1: int, y: int, height: int, through_x := false, kind := "brick"
) -> void:
	carve(x0, y, z0, x1, y + height - 1, z1)
	var width := (z1 - z0 if through_x else x1 - x0) + 1
	var curve := PackedInt32Array([1])
	if width >= 5:
		curve = PackedInt32Array([2, 1]) if width < 9 else PackedInt32Array([3, 2, 1, 1])
	for i in curve.size():
		var row := y + height - 1 - i
		var in_far := curve[i] - 1
		if through_x:
			fill(x0, row, z0, x1, row, z0 + in_far, kind)
			fill(x0, row, z1 - in_far, x1, row, z1, kind)
		else:
			fill(x0, row, z0, x0 + in_far, row, z1, kind)
			fill(x1 - in_far, row, z0, x1, row, z1, kind)


## 細い窓の並び。at から along ごとに count 個、壁を into の向きへ depth マス掘る（高さ tall、幅 1）。
func windows(
	at: Vector3i, along: Vector3i, count: int, into: Vector3i, depth := 1, tall := 2
) -> void:
	for i in count:
		var a := at + along * i
		var b := a + into * (depth - 1) + Vector3i(0, tall - 1, 0)
		var low := a.min(b)
		var high := a.max(b)
		carve(low.x, low.y, low.z, high.x, high.y, high.z)


## 丸い塔。y0 から床の高さ y1 まで積み、まわりに 1 マス張り出した胸壁を付ける。
## roof が正なら、胸壁の内側に藍色のとんがり屋根（高さ roof。上には立てない飾り）。
func tower(x: int, z: int, radius: int, y0: int, y1: int, roof := 0) -> void:
	column(x, z, radius, y0, y1 - 1, "brick")
	column(x, z, radius + 1, y1 - 2, y1 - 1, "brick")
	if roof == 0:
		for at in arc(Vector2i(x, z), Vector2(radius + 0.4, radius + 1.4)):
			fill(
				at.x, y1, at.y, at.x, y1 + (1 if posmod(at.x + at.y, 2) == 0 else 0), at.y, "brick"
			)
		return
	column(x, z, radius + 1, y1, y1, "slate")
	for i in roof:
		column(x, z, roundi(radius * (1.0 - float(i) / roof)), y1 + 1 + i, y1 + 1 + i, "slate")


## 中心 middle のまわりの輪（距離 ring.x〜ring.y）のうち、角度 from〜to 度（0 = 東、90 = 南）のマス。
func arc(middle: Vector2i, ring: Vector2, from := 0.0, to := 360.0) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var span := ceili(ring.y)
	for a in range(-span, span + 1):
		for b in range(-span, span + 1):
			var far := Vector2(a, b).length()
			if far >= ring.x and far <= ring.y:
				var turn := fposmod(rad_to_deg(atan2(b, a)) - from, 360.0)
				if to - from >= 360.0 or turn <= to - from:
					result.append(middle + Vector2i(a, b))
	return result


## arc のマスを、y0〜y1 の高さで積む・掘る。
func arc_fill(cells: Array[Vector2i], y0: int, y1: int, kind := "rock") -> void:
	for at in cells:
		fill(at.x, y0, at.y, at.x, y1, at.y, kind)


func arc_carve(cells: Array[Vector2i], y0: int, y1: int) -> void:
	for at in cells:
		carve(at.x, y0, at.y, at.x, y1, at.y)


## 生け垣（"leaf"）の外から見える横の面に、花を散らす（share は面ごとの割合）。形ができてから呼ぶ。
func blossoms(stage: StageDef, share := 0.16) -> void:
	for cell: Vector3i in _cells.keys():
		if _cells[cell] != "leaf":
			continue
		for out: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
			var roll := posmod(
				cell.x * 7919 + cell.y * 5167 + cell.z * 3571 + out.x * 97 + out.z * 41, 1009
			)
			if roll > share * 1009.0 or _cells.has(cell + out):
				continue
			var spread := Vector3(out.z, 0, out.x) * (float(roll % 7) - 3.0) * 0.1
			var at := Vector3(cell) + Vector3(0.5, 0.25 + float(roll % 5) * 0.12, 0.5)
			at += Vector3(out) * 0.36 + spread
			var key := ["blossom_a", "blossom_b", "blossom_c"][roll % 3] as String
			SpatialLandmarks.model(stage, key, at, Vector3.ONE * (0.26 + float(roll % 4) * 0.05))


func _disc(x: int, z: int, radius: int, each: Callable) -> void:
	for a in range(-radius, radius + 1):
		for b in range(-radius, radius + 1):
			if a * a + b * b <= radius * radius + radius * 0.6:
				each.call(x + a, z + b)


## 床（y は床のマス。立つ高さ - 1）の見た目・性質を決める。"ice" は滑る。
func paint(x0: int, z0: int, x1: int, z1: int, y: int, kind: String) -> void:
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			_paint[Vector3i(x, y, z)] = kind


## 水面の高さ surface（岸の床とそろう）の水。水の下は底なしなので、列を下まで掘る。
## 同じ列の、水より下にほかの部屋は作れない。
func pool(
	stage: StageDef, x0: int, z0: int, x1: int, z1: int, surface: int, current := Vector3i.ZERO
) -> NatureLayout.WaterSpec:
	carve(x0, -SKY, z0, x1, surface + 2, z1)
	for cell: Vector3i in _cells.keys():
		if cell.y < surface and cell.x >= x0 and cell.x <= x1 and cell.z >= z0 and cell.z <= z1:
			_cells.erase(cell)
	var low := Vector3i(x0, surface - 3, z0)
	var high := Vector3i(x1, surface - 1, z1)
	if current == Vector3i.ZERO:
		return stage.nature.add_water(low, high)
	return stage.nature.add_current(low, high, current)


## 毒の沼（&"poison"）・溶岩（&"lava"）。low と high は液体で満たすマス（両端を含む。high.y + 1 が岸の床の高さ、
## 深さは 2 以上）。水と違って底があり、low.y より下には部屋を作れる。人と生き物は落ちたのと同じ。
## 石は浮くを貸すと浮く。凍える水（&"icewater"）を深さ 1 にすると、石は底を歩いて背が岸とそろい、人をのせて渡れる。
func hazard(
	stage: StageDef, low: Vector3i, high: Vector3i, liquid: StringName, current := Vector3i.ZERO
) -> NatureLayout.WaterSpec:
	carve(low.x, low.y, low.z, high.x, high.y + 3, high.z)
	var spec := stage.nature.add_water(low, high)
	spec.liquid = liquid
	if current != Vector3i.ZERO:
		spec.current = current
		spec.current_speed = NatureTuning.CURRENT_SPEED
	return spec


## 雪庇（張り出した雪）: 上面が top 以上の列の外側へ、高さ y0〜y1 のひさしを depth マス出す。
## 登る（グローブ）は頭がつかえた所で止まる。氷の崖・雪の峰の、登らせない縁に使う。
func eaves(area: Rect2i, top: int, y0: int, y1: int, depth := 1, kind := "rock") -> void:
	for ring in depth:
		var rim: Dictionary[Vector2i, bool] = {}
		for x in range(area.position.x, area.end.x):
			for z in range(area.position.y, area.end.y):
				var from := Vector3i(x, y1, z)
				if not _cells.has(from) or (ring == 0 and not _cells.has(Vector3i(x, top - 1, z))):
					continue
				for a: int in [-1, 0, 1]:
					for b: int in [-1, 0, 1]:
						if not _cells.has(from + Vector3i(a, 0, b)):
							rim[Vector2i(x + a, z + b)] = true
		for at in rim:
			fill(at.x, y0, at.y, at.x, y1, at.y, kind)


## 箱の中の岩（"rock"）だけを、kind に取り替える（stairs など、岩で積む部品のあとに呼ぶ）。
func dress(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, kind: String) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				var cell := Vector3i(x, y, z)
				if _cells.get(cell, "") == "rock":
					_cells[cell] = kind


func solid(cell: Vector3i) -> bool:
	return _cells.has(cell)


# --- 仕掛け -------------------------------------------------------------------


## 岩の柱。上がっていると上の段の橋で下の壁、source が作動すると沈んで逆になる。
## cell は足もとの最小の角、size.y を上の段の高さに合わせる。
static func pillar(
	stage: StageDef, key: String, cell: Vector3i, size: Vector3i, sources: PackedStringArray
) -> MechanismSpecs.DoorSpec:
	var door := MechanismSpecs.DoorSpec.new(key, cell, sources)
	door.size = size
	door.rock = true
	stage.mechanisms.doors.append(door)
	return door


## ふだんは沈んでいて、sources が作動するとせり上がる岩の柱（橋・足場）。
static func riser(
	stage: StageDef, key: String, cell: Vector3i, size: Vector3i, sources: PackedStringArray
) -> MechanismSpecs.DoorSpec:
	var door := pillar(stage, key, cell, size, sources)
	door.inverted = true
	return door


## riser を床と同じ高さに沈めておく穴（床を 1 マス分だけ抜く。沈んだ柱の上面がそのまま床になる）。
func socket(door: MechanismSpecs.DoorSpec) -> void:
	var low := door.cell
	carve(low.x, low.y - 1, low.z, low.x + door.size.x - 1, low.y - 1, low.z + door.size.z - 1)


## 床と同じ高さの窪みに入れた持ち上げ台。top は立つ高さ（まわりの床の高さ）。
func lift(stage: StageDef, key: String, x: int, z: int, top: int) -> StageDef.BlockSpec:
	return pit_block(stage, key, Vector3i(x, top - 1, z), CampaignKit.LIFT_COLOR)


## 1 マスの窪みを掘って、その中に石を入れる。
func pit_block(
	stage: StageDef, key: String, cell: Vector3i, color := CampaignKit.STONE_COLOR
) -> StageDef.BlockSpec:
	_cells.erase(cell)
	# 地面が 1 段だけの所に掘っても、石が下へ抜けないようにする
	if not _cells.has(cell + Vector3i.DOWN):
		_cells[cell + Vector3i.DOWN] = "rock"
	var block := StageDef.BlockSpec.new(key, cell)
	block.color = color
	stage.blocks.append(block)
	return block


## 最初から能力が付いた台。F で取って使う。
static func post(
	stage: StageDef,
	key: String,
	cell: Vector3i,
	action: RuleAction.Kind,
	mode := TriggerMode.Kind.REPEAT
) -> StageDef.BlockSpec:
	var block := StageDef.BlockSpec.new(key, cell)
	block.color = CampaignKit.LIFT_COLOR
	block.tokens.append(StageDef.TokenSpec.new(action, false, mode))
	stage.blocks.append(block)
	return block


## 前の配置の仕掛け・石・動物・道具を全部片づけて、まっさらから組む。
static func clear(stage: StageDef, loadout: Array[RuleAction.Kind]) -> void:
	stage.blocks.clear()
	stage.creatures.clear()
	stage.bells.clear()
	stage.inlays.clear()
	stage.fixed_cells.clear()
	stage.world_items.clear()
	stage.helpers.clear()
	stage.prohibitions.clear()
	stage.start_equipment.clear()
	stage.start_inventory.clear()
	stage.hint_spots.clear()
	stage.annex_cells.clear()
	stage.spatial_landmarks.clear()
	stage.first_look = Vector3.INF
	stage.terrain_boxes = []
	stage.mechanisms = MechanismSpecs.new()
	stage.nature = NatureLayout.new()
	stage.set_loadout_for_all(loadout)


# --- 仕上げ -------------------------------------------------------------------


## 掘った山をステージの地形にする。
func finish(stage: StageDef) -> void:
	stage.terrain_boxes = boxes()
	stage.solid_terrain = true


## マスを箱にまとめる（東西 → 南北 → 上下）。
func boxes() -> Array:
	var sky: Dictionary[Vector2i, int] = {}
	for cell in _cells:
		var at := Vector2i(cell.x, cell.z)
		sky[at] = maxi(sky.get(at, -SKY), cell.y)
	var left: Dictionary[Vector3i, String] = {}
	for cell in _cells:
		left[cell] = _kind(cell, sky[Vector2i(cell.x, cell.z)] == cell.y)
	var order: Array[Vector3i] = left.keys()
	order.sort()
	var result: Array = []
	for from in order:
		if not left.has(from):
			continue
		var kind := left[from]
		var to := from
		while _same(left, Vector3i(to.x + 1, from.y, from.z), Vector3i(to.x + 1, to.y, to.z), kind):
			to.x += 1
		while _same(left, Vector3i(from.x, from.y, to.z + 1), Vector3i(to.x, to.y, to.z + 1), kind):
			to.z += 1
		while _same(left, Vector3i(from.x, to.y + 1, from.z), Vector3i(to.x, to.y + 1, to.z), kind):
			to.y += 1
		for x in range(from.x, to.x + 1):
			for y in range(from.y, to.y + 1):
				for z in range(from.z, to.z + 1):
					left.erase(Vector3i(x, y, z))
		result.append([from, to, kind])
	return result


static func _same(left: Dictionary, from: Vector3i, to: Vector3i, kind: String) -> bool:
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			for z in range(from.z, to.z + 1):
				if left.get(Vector3i(x, y, z), "") != kind:
					return false
	return true


func _kind(cell: Vector3i, under_sky: bool) -> String:
	if _cells[cell] in WHOLE and not _paint.has(cell):
		return _cells[cell]  # 巨木は中まで木、城は中まで石積み（切り口も洞も同じ素材に見せる）
	if _cells.has(cell + Vector3i.UP):
		return "ice" if _cells[cell] == "glacier" else "rock"
	if _paint.has(cell):
		return _paint[cell]
	if not _cells[cell] in ["rock", "glacier"]:
		return _cells[cell]
	return "grass" if under_sky and cell.y + 1 >= grass_from else "sand"
