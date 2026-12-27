class_name WorldLandmark
extends RefCounted
## ADR 0026 の島・気候に合わせた遠景。舞台ごとに別の乱数列を使い、既存の小物の配置は変えない。
## 島と建物を一枚の頂点カラーの面にまとめ、画質を下げてもシルエットを残す。

const GOLD := Color("f6cd72")
const IVORY := Color("fff5dd")
const TEAL := Color("237a84")
const WOOD := Color("755149")
const LEAF := Color("438757")
const NIGHT := Color("393c75")
const PINK := Color("f299ba")
const ICE := Color("9fdcea")
const NAMES := {
	Biome.Id.MEADOW: "Windmill",
	Biome.Id.DESERT: "SandstoneBelfry",
	Biome.Id.SEA: "ReefLighthouse",
	Biome.Id.FOREST: "ElderTree",
	Biome.Id.FLOWER: "RoseArbor",
	Biome.Id.SNOW: "Glacier",
	Biome.Id.CLOUD_RAINBOW: "SkyHarp",
	Biome.Id.WATER_CLOUD: "CloudAqueduct",
	Biome.Id.CLOCKWORK: "Clocktower",
	Biome.Id.NIGHT: "Orrery",
	Biome.Id.GREENHOUSE: "LilyPavilion",
	Biome.Id.SWAMP: "HollowTree",
	Biome.Id.VOLCANO: "Crater",
	Biome.Id.CASTLE: "Castle",
}

var _st := BiomeSky.surface()


static func build(sc: BiomeScenery, bounds: AABB, def: StageDef) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("vista/" + def.stage_id)
	var style := sc._style
	var id := style.id
	var obj := WorldLandmark.new()
	var at := bounds.get_center()
	# 出発点からゴールの光の柱を避けて左右にずらす。長いステージでは島も大きく。
	var size := clampf(bounds.size.z / 46.0, 0.92, 1.65)
	at.z = bounds.position.z - BiomeScenery.CLEAR - 11.0 * size
	at.x = _sightline(def, at, rng)
	at.y = lerpf(bounds.position.y, bounds.end.y, 0.65)
	if id == Biome.Id.NIGHT:
		at.y = bounds.end.y + 3.0
	if id == Biome.Id.SEA:
		at.y = bounds.position.y - BiomeScenery.BELOW_DEPTH + 0.5
	obj._island(style, rng)
	var view := sc._commit(obj._st, NAMES[id], BiomeSky.land_material())
	view.position = at
	view.scale = Vector3.ONE * size
	view.rotation.y = atan2(bounds.get_center().x - at.x, bounds.get_center().z - at.z)
	# 回転した島の外接箱の手前側まで含めて、視界の余白を保証する。
	var front := (view.transform * view.get_aabb()).end.z
	view.position.z -= maxf(0.0, front - bounds.position.z + BiomeScenery.CLEAR + 0.05)
	at = view.position
	sc.footprints.append([at, 10.5 * size])
	if id == Biome.Id.MEADOW:
		var sails := WorldLandmark.new()
		sails._sails()
		var rotor := sc._commit(sails._st, "Sails", BiomeSky.land_material())
		rotor.reparent(view, false)
		rotor.position = Vector3(0, 7.3, 2.9)
		sc._spinners.append([rotor, 0.28, Vector3.BACK])


## 広場の地方の奥に、同じ島を at に立てる（toward を向く）。
static func stand(sc: BiomeScenery, at: Vector3, size: float, toward: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("hub/%d" % sc._style.id)
	var obj := WorldLandmark.new()
	obj._island(sc._style, rng)
	var name := "Hub%s" % NAMES[sc._style.id]
	var view := sc._commit(obj._st, name, BiomeSky.land_material())
	view.position = at
	view.scale = Vector3.ONE * size
	view.rotation.y = atan2(toward.x - at.x, toward.z - at.z)
	sc.footprints.append([at, 10.5 * size])


## 浮かぶ島と、その上の建物。
func _island(style: BiomeStyle, rng: RandomNumberGenerator) -> void:
	var base := style.top_color(0.65)
	var soil := style.soil
	BiomeScenery._lathe(
		_st,
		Vector3.ZERO,
		8.4,
		[
			[0, 0.25, base],
			[0.73, 0.0, base],
			[0.96, -0.42, style.top_dark],
			[1, -1.0, soil],
			[0.9, -2.3, style.strata_color(1.2)],
			[0.94, -3.2, soil],
			[0.72, -5.8, style.rock],
			[0.5, -8.4, style.underside],
			[0, -12, style.underside]
		],
		rng,
		22
	)
	if style.decor_set == SummitStyles.PALACE:
		_palace()
	else:
		_draw(style.id)


## 最初に見る方向で、目標や鐘と重なりにくい側に寄せる。
static func _sightline(def: StageDef, at: Vector3, rng: RandomNumberGenerator) -> float:
	if def.spawn_points.is_empty():
		return at.x
	var eye := def.spawn_points[0] + Vector3.BACK * 5.5
	var points: Array[Vector3] = [def.clear_condition.goal_area().get_center()]
	for bell in def.bells:
		points.append(bell.position)
	for door in def.mechanisms.doors:
		points.append(Vector3(door.cell))
	for creature in def.creatures:
		var area := def.clear_condition.carry_area(creature.key)
		if area.has_volume():
			points.append(area.get_center())
	var result := at.x
	var best := -INF
	for side: float in [-1.0, 1.0]:
		var slope := side * rng.randf_range(.32, .41)
		var gap := 1.0
		for p in points:
			if p.z < eye.z:
				gap = minf(gap, absf((p.x - eye.x) / (eye.z - p.z) - slope))
		if gap > best:
			best = gap
			result = eye.x + (eye.z - at.z) * slope
	return result


func _draw(id: int) -> void:
	match id:
		Biome.Id.MEADOW:
			_mill()
		Biome.Id.DESERT:
			_belfry()
		Biome.Id.SEA:
			_lighthouse()
		Biome.Id.FOREST:
			_tree()
		Biome.Id.FLOWER, Biome.Id.GREENHOUSE:
			_garden(id == Biome.Id.GREENHOUSE)
		Biome.Id.SNOW:
			_glacier()
		Biome.Id.CLOUD_RAINBOW:
			_harp()
		Biome.Id.WATER_CLOUD:
			_aqueduct()
		Biome.Id.CLOCKWORK:
			_clock()
		Biome.Id.NIGHT:
			_orrery()
		Biome.Id.SWAMP:
			_dead_tree()
		Biome.Id.VOLCANO:
			_crater()
		Biome.Id.CASTLE:
			_castle()


## 高さ、半径、色の順。揺らぎなしの円形の塔・鐘・屋根。
func _tower(at: Vector3, rings: Array, sides: int = 20) -> void:
	for i in sides:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / sides)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / sides)
		for k in rings.size() - 1:
			var lo := rings[k] as Array
			var hi := rings[k + 1] as Array
			var p := at + Vector3.UP * float(lo[0])
			var q := at + Vector3.UP * float(hi[0])
			var x := float(lo[1])
			var y := float(hi[1])
			var n := (a + b) * 0.5 * (q.y - p.y) + Vector3.UP * (x - y)
			BiomeSky.tri(_st, p + a * x, p + b * x, q + b * y, lo[2], lo[2], hi[2], n)
			BiomeSky.tri(_st, p + a * x, q + b * y, q + a * y, lo[2], hi[2], hi[2], n)


func _orb(p: Vector3, r: float, c: Color) -> void:
	_tower(p, [[-r, 0, c], [-r * .65, r * .76, c], [0, r, c], [r * .65, r * .76, c], [r, 0, c]], 12)


func _arc(p: Vector3, r: float, thick: float, c: Color, end: float = TAU, tilt: float = 0) -> void:
	var prev := p + Vector3.RIGHT * r
	for i in range(1, 33):
		var a := end * i / 32.0
		var pt := p + Vector3(cos(a), sin(a), 0).rotated(Vector3.RIGHT, tilt) * r
		var overlap := (pt - prev).normalized() * thick * .08
		BiomeSky.beam(_st, prev - overlap, pt + overlap, thick, c)
		prev = pt


## 青い水路の下を支える白い二連のアーチ。頂の虹の竪琴とは違う遠景。
func _aqueduct() -> void:
	for x: float in [-5.5, 0.0, 5.5]:
		_tower(Vector3(x, 0.0, 0.0), [[0, 1.3, ICE], [5.2, 0.7, IVORY]], 10)
	for x: float in [-2.75, 2.75]:
		_arc(Vector3(x, 4.3, 0), 2.75, 0.85, IVORY, PI)
	BiomeSky.beam(_st, Vector3(-6.0, 7.4, 0.0), Vector3(6.0, 7.4, 0.0), 0.65, TEAL)
	BiomeSky.beam(_st, Vector3(6.0, 7.4, 0.0), Vector3(7.0, 0.0, 0.0), 0.42, ICE)


func _mill() -> void:
	_tower(Vector3.ZERO, [[0, 2.8, IVORY], [8, 1.8, IVORY], [8, 2.6, WOOD], [11.5, 0, TEAL]])


func _sails() -> void:
	var p := Vector3.ZERO
	_orb(p, .7, GOLD)
	for i in 4:
		var d := Vector3.RIGHT.rotated(Vector3.BACK, .6 + i * PI / 2)
		var t := d.cross(Vector3.BACK)
		BiomeSky.beam(_st, p, p + d * 6, .28, WOOD)
		for j in 5:
			var q := p + d * (1.4 + .94 * j)
			BiomeSky.beam(_st, q, q + t * 1.28, .84, IVORY if j < 4 else TEAL)


func _belfry() -> void:
	var sandstone := Color("c58a62")
	for side: int in [-1, 1]:
		_tower(
			Vector3(side * 5, 0, 0),
			[
				[0, 2.5, sandstone],
				[3, 1.9, IVORY],
				[3.3, 2.2, sandstone],
				[8, 1.34, sandstone],
				[8.6, 1.5, GOLD],
				[9, 1.25, sandstone]
			],
			8
		)
	_arc(Vector3.UP * 8.8, 5, 2.4, sandstone, PI)
	_arc(Vector3(0, 8.8, 1.3), 5, .24, GOLD, PI)
	_tower(
		Vector3.ZERO,
		[
			[3.8, 0, WOOD],
			[3.8, 3, WOOD],
			[4.25, 3.15, GOLD],
			[4.8, 2.45, GOLD],
			[6, 1.95, TEAL],
			[8.5, 1.7, TEAL],
			[9.5, 1, GOLD],
			[9.6, .38, GOLD],
			[13, .38, WOOD]
		]
	)
	_orb(Vector3.UP * 3.5, .72, GOLD)


func _lighthouse() -> void:
	_tower(
		Vector3.ZERO,
		[
			[0, 3.7, WOOD],
			[1, 3.5, IVORY],
			[5, 3.15, IVORY],
			[5.1, 3.15, TEAL],
			[8, 2.9, TEAL],
			[8.1, 2.9, IVORY],
			[13, 2.5, IVORY],
			[13.1, 2.5, TEAL],
			[16, 2.3, TEAL],
			[16.2, 3, WOOD],
			[17, 3, WOOD],
			[17, 2, GOLD],
			[20, 2, IVORY],
			[20, 2.8, TEAL],
			[23, 0, TEAL]
		]
	)
	for i in 8:
		var p := Vector3.RIGHT.rotated(Vector3.UP, i * PI / 4) * 2
		BiomeSky.beam(_st, p + Vector3.UP * 17, p + Vector3.UP * 20, .26, WOOD)
	_orb(Vector3.UP * 23, .52, GOLD)


func _tree() -> void:
	_tower(Vector3.ZERO, [[0, 4, WOOD], [2, 2.3, WOOD], [8, 1.65, WOOD], [15, .3, WOOD]], 10)
	for i in 9:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var p := Vector3.UP * (9 + i * .88) + d * (5.5 - i * .44)
		BiomeSky.beam(_st, Vector3.UP * (4 + i * .8), p, 1.15, WOOD)
		_orb(p, 3.6, LEAF.lerp(Color("add862"), i * .09))
		BiomeSky.beam(_st, d * 2 + Vector3.UP * 2, d * 6, .86, WOOD)
		var cap := d * 2.15 + Vector3.UP * (2 + i * .59)
		_tower(cap, [[0, 1.3, IVORY], [.24, 1.35, Color("d29a65")], [.81, 0, GOLD]], 10)


func _garden(glass: bool) -> void:
	var frame := IVORY if glass else Color("784578")
	for z: float in [-2.0, 2.0]:
		_arc(Vector3(0, 5, z), 5, .55, frame, PI)
		for side: float in [-5.0, 5.0]:
			BiomeSky.beam(_st, Vector3(side, 0, z), Vector3(side, 5, z), .61, frame)
	for i in 9:
		var a := PI * i / 8.0
		var p := Vector3(cos(a) * 5, 5 + sin(a) * 5, 0)
		BiomeSky.beam(_st, p + Vector3.FORWARD * 2, p + Vector3.BACK * 2, .26, frame)
		if i % 2 == 0:
			_bloom(p + Vector3.BACK * 2, 1.5, IVORY if glass else PINK)
	for side: float in [-1.0, 1.0]:
		for j in 4:
			var p := Vector3(side * (4 + j * .64), 1 + j, 3)
			_orb(p, 1.23, LEAF)
			_bloom(p + Vector3.BACK, .88, Color("ffdf94") if glass else Color("ba8ada"))
	if glass:
		_tower(
			Vector3.ZERO,
			[[0, 1.6, IVORY], [1, 1.1, GOLD], [2, 3, IVORY], [2.6, 3, TEAL], [2.6, 0, TEAL]]
		)
		_bloom(Vector3.UP * 4.3, 1.85, PINK)


func _bloom(p: Vector3, r: float, c: Color) -> void:
	for k in 5:
		_orb(p + Vector3.UP.rotated(Vector3.BACK, TAU * k / 5) * r * .66, r * .52, c)
	_orb(p + Vector3.BACK * r * .45, r * .44, GOLD)


func _glacier() -> void:
	for i in 7:
		var h := 15.0 - absf(i - 3) * 2.6 + 2.1 * sin(i * 4.1)
		var p := Vector3((i - 3) * 1.9, 0, cos(i * 3.0) * 2.3)
		_tower(
			p,
			[
				[0, 2.6, Color("507393")],
				[h * .62, 1.5, ICE],
				[h * .78, 1.6, Color.WHITE],
				[h, 0, Color.WHITE]
			],
			6
		)
		var q := Vector3((i - 3) * 1.7, 0, 4.3)
		_tower(
			q,
			[[0, 1.5, TEAL], [2, 1, Color.WHITE], [2.1, 1.22, TEAL], [4 + i % 3, 0, Color.WHITE]],
			8
		)


## 空の頂のステージの奥に浮かぶ、白い石と金の丸屋根の宮殿。
func _palace() -> void:
	var stone := Color("fdf3e4")
	var lapis := Color("4a63c9")
	_tower(
		Vector3.ZERO, [[0, 7.4, stone], [0.9, 7.2, stone], [1.0, 6.4, GOLD], [1.2, 6.3, stone]], 24
	)
	var halls := [[Vector3.ZERO, 2.7, 9.0], [Vector3(0, 0, -3.4), 2.0, 12.5]]
	for side: float in [-1.0, 1.0]:
		halls.append([Vector3(side * 4.6, 0, 1.6), 1.25, 6.0])
		halls.append([Vector3(side * 3.6, 0, -2.6), 1.4, 8.4])
	for hall: Array in halls:
		var at := (hall[0] as Vector3) + Vector3.UP
		var r := float(hall[1])
		var h := float(hall[2])
		var walls := [
			[0, r, stone],
			[h * 0.56, r * 0.94, stone],
			[h * 0.57, r * 1.12, GOLD],
			[h * 0.62, r * 1.12, GOLD],
			[h * 0.63, r * 0.8, stone],
			[h * 0.74, r * 0.8, stone],
			[h * 0.75, r * 0.98, GOLD],
			[h * 0.78, r * 1.02, lapis],
			[h * 0.86, r * 0.9, lapis],
			[h * 0.94, r * 0.5, lapis],
			[h, r * 0.1, GOLD],
			[h + 1.3, 0, GOLD]
		]
		_tower(at, walls, 16)
		for k in 7:
			var dir := Vector3.BACK.rotated(Vector3.UP, (k - 3) * 0.42)
			var foot := at + dir * r * 1.02
			BiomeSky.beam(_st, foot, foot + Vector3.UP * h * 0.55, 0.16 * r, IVORY)
	_arc(Vector3(0, 1.1, 4.6), 2.2, 0.36, GOLD, PI)


func _harp() -> void:
	for i in 9:
		_orb(Vector3(i * 1.45 - 6, 1 + sin(i * 1.7), 0), 2.65, IVORY)
	for side: float in [-1.0, 1.0]:
		BiomeSky.beam(_st, Vector3(0, 2, 0), Vector3(side * 6, 14, 0), .85, GOLD)
		_orb(Vector3(side * 6, 14, 0), .88, IVORY)
	BiomeSky.beam(_st, Vector3(-5, 12, 0), Vector3(5, 12, 0), .62, GOLD)
	for i in 7:
		BiomeSky.beam(
			_st,
			Vector3(i - 3, 2 + absf(i - 3) * 2, 0),
			Vector3(i - 3, 12, 0),
			.25,
			BiomeScenery.RAINBOW[i % BiomeScenery.RAINBOW.size()]
		)


func _clock() -> void:
	_tower(
		Vector3.ZERO,
		[
			[0, 4, WOOD],
			[2, 4, GOLD],
			[2, 3.5, WOOD],
			[12, 3.5, WOOD],
			[12, 4, GOLD],
			[13, 4, TEAL],
			[17, 0, TEAL]
		],
		8
	)
	var p := Vector3(0, 8, 3.9)
	_arc(p, 4, .66, GOLD)
	for i in 12:
		var d := Vector3.UP.rotated(Vector3.BACK, i * PI / 6)
		BiomeSky.beam(_st, p + d * 3, p + d * 3.7, .31, IVORY)
	BiomeSky.beam(_st, p, p + Vector3(-1.6, 1.1, 0), .45, GOLD)
	BiomeSky.beam(_st, p, p + Vector3(2.1, 1.8, 0), .32, IVORY)
	_orb(p, .52, GOLD)


func _orrery() -> void:
	_tower(
		Vector3.ZERO,
		[
			[0, 5, NIGHT],
			[1, 5, GOLD],
			[1.2, 4, NIGHT],
			[4, 2, TEAL],
			[4.6, 2.3, GOLD],
			[5, 0, NIGHT]
		]
	)
	var p := Vector3.UP * 10
	_arc(p, 5.6, .27, GOLD)
	_arc(p, 6.4, .18, ICE, TAU, 1.16)
	_orb(p, 2.15, IVORY)
	for i in 5:
		_orb(p + Vector3.UP.rotated(Vector3.BACK, TAU * i / 5) * 5.6, .58, ICE if i % 2 else GOLD)


## 毒の沼の、うろのある枯れた大木。
func _dead_tree() -> void:
	var bark := Color("4f4238")
	var moss := Color("75844c")
	_tower(Vector3.ZERO, [[0, 4.4, moss], [1.6, 2.7, bark], [8, 1.9, bark], [13, 1.0, bark]], 9)
	for i in 8:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var from := Vector3.UP * (5.5 + i)
		var elbow := from + d * (3.6 - i * 0.15) + Vector3.UP * 0.8
		BiomeSky.beam(_st, from, elbow, 0.85 - i * 0.05, bark)
		var tip := elbow + d.rotated(Vector3.UP, 0.7) * 2.2 + Vector3.UP * 2.0
		BiomeSky.beam(_st, elbow, tip, 0.4, bark)
		BiomeSky.beam(_st, elbow, elbow + Vector3.DOWN * (1.6 + i % 3), 0.22, moss)
		BiomeSky.beam(_st, Vector3.UP * 1.6 + d * 1.8, d * 6.4, 0.9, bark)


## 火の山: 火口から煙の上がる山と、斜面の溶岩の筋。
func _crater() -> void:
	var ash := Color("4b4550")
	var dark := Color("37313b")
	var glow := Color("ffc861")
	_tower(
		Vector3.ZERO,
		[
			[0, 8, dark],
			[4, 5.9, ash],
			[9, 3.6, dark],
			[12.5, 2.4, ash],
			[11.8, 1.8, glow],
			[11.6, 0, glow]
		],
		14
	)
	for i in 4:
		var d := Vector3.BACK.rotated(Vector3.UP, (i - 1.5) * 0.75)
		var prev := Vector3.UP * 12.4 + d * 2.45
		for ring: Array in [[9.0, 3.75], [4.0, 6.05], [0.3, 7.9 + i % 2]]:
			var at := Vector3.UP * float(ring[0]) + d * float(ring[1])
			BiomeSky.beam(_st, prev, at, 0.42, glow)
			prev = at
	for i in 6:
		_orb(Vector3(i * 1.3, 14.5 + i * 2.4, i * -0.5), 1.5 + i * 0.42, Color("8b808a"))


## 札の城の本丸: 主塔と四つの角塔、胸壁、藍の屋根と金の旗。
func _castle() -> void:
	var stone := Color("b9bbc8")
	var dark := Color("8c8ea2")
	var roof := Color("35508f")
	for x: float in [-5.4, 5.4]:
		for z: float in [-3.4, 3.4]:
			var at := Vector3(x, 0, z)
			_tower(
				at,
				[
					[0, 1.7, dark],
					[7.6, 1.45, stone],
					[7.9, 1.9, stone],
					[8.8, 1.9, stone],
					[8.8, 2.1, roof],
					[13, 0, roof]
				],
				12
			)
			_orb(at + Vector3.UP * 13, 0.3, GOLD)
	_tower(
		Vector3.ZERO,
		[
			[0, 3.1, dark],
			[12, 2.6, stone],
			[12.4, 3.2, stone],
			[13.6, 3.2, stone],
			[13.6, 3.4, roof],
			[20, 0, roof]
		],
		14
	)
	BiomeSky.beam(_st, Vector3.UP * 19.5, Vector3.UP * 23, 0.2, WOOD)
	BiomeSky.beam(_st, Vector3(0.1, 22.3, 0), Vector3(2.6, 22.0, 0), 1.0, GOLD)
	for z: float in [-3.4, 3.4]:
		BiomeSky.beam(_st, Vector3(-5.4, 2.6, z), Vector3(5.4, 2.6, z), 2.4, stone)
		BiomeSky.beam(_st, Vector3(-5.4, 4.6, z), Vector3(5.4, 4.6, z), 1.6, stone)
		for i in 7:
			BiomeSky.box(_st, Vector3(-3.9 + i * 1.3, 5.8, z), Vector3(0.7, 0.8, 0.8), stone)
	for x: float in [-1.4, 1.4]:
		BiomeSky.box(_st, Vector3(x * 2.4, 4.1, 4.3), Vector3(1.1, 2.4, 0.12), roof)
	_arc(Vector3(0, 2.0, 4.4), 1.3, 0.5, dark, PI)
	BiomeSky.box(_st, Vector3(0, 1.3, 4.25), Vector3(2.1, 2.6, 0.2), WOOD)
