class_name MeadowHills
extends RefCounted
## 草原の島を囲む重なった尾根と、滝のある丘。全景を地形・水・樹種ごとにまとめる。
## 手前の島と離して、飛び移れそうな高さに小さな足場を作らない。

const COUNT := 11
const GRASS := Color("69a745")
const PINE := Color("275950")


static func build(sc: BiomeScenery, bounds: AABB, rng: RandomNumberGenerator) -> void:
	var center := bounds.get_center()
	var floor_y := bounds.position.y
	var reach := Vector2(bounds.size.x, bounds.size.z).length() * 0.5 + BiomeScenery.CLEAR
	var hills := BiomeSky.surface()
	var falls := BiomeSky.surface()
	var woods: Dictionary = {}
	# 青く霞む奥の稜線。手前の丘の間にも地平線を残す。
	for i in 22:
		var a := TAU * i / 22.0
		var r := rng.randf_range(12.0, 19.0)
		var at := center + Vector3(cos(a), 0, sin(a)) * (reach + 41.0)
		at.y = floor_y + rng.randf_range(-3.0, 2.0)
		var h := rng.randf_range(3.0, 12.0)
		var haze := Color("488791").lerp(Color("78b9bb"), rng.randf())
		var profile := [
			[0, h, haze.lightened(0.16)],
			[0.24, h * 0.9, haze],
			[0.63, h * 0.44, haze.darkened(0.13)],
			[1, -7, haze],
			[1, -26, haze]
		]
		BiomeScenery._lathe(hills, at, r, profile, rng, 18)
		sc.footprints.append([at, r * 1.2])
	for i in COUNT:
		var angle := TAU * i / COUNT - 2.49
		var dir := Vector3(cos(angle), 0, sin(angle))
		var cascade := i == 0 or i == 2
		var r := 7.8 if cascade else rng.randf_range(6.0, 10.5)
		# 滝の下端まで含めて、遊び場から CLEAR 以上離す。
		var extent := r * 1.1 + 5.0 if cascade else r * 1.24
		var at := center + dir * (reach + extent + rng.randf_range(0, 4))
		at.y = floor_y + ((6.6 if i == 0 else 8.4) if cascade else rng.randf_range(-3.0, 1.0))
		var rise := r * rng.randf_range(0.24, 0.48)
		var profile := [
			[0, rise, GRASS],
			[0.31, rise * 0.93, Color("8cbb50")],
			[0.67, rise * 0.54, GRASS],
			[0.91, 0.2, Color("59913f")],
			[1, 0, GRASS],
			[1.01, -0.48, PINE],
			[0.96, -0.72, Color("55484a")],
			[0.94, -2.6, Color("956b54")],
			[0.83, -3.4, Color("67504d")],
			[0.86, -4.7, Color("846d60")],
			[0.63, -8.1, Color("465566")],
			[0.41, -10.0, Color("526678")],
			[0, -15, Color("446071")]
		]
		BiomeScenery._lathe(hills, at, r, profile, rng, 28)
		sc.footprints.append([at, extent])
		_grove(woods, at, r, rise, rng)
		if cascade:
			_cascade(falls, at, -dir, r, floor_y - BiomeScenery.BELOW_DEPTH)
	sc._commit(hills, "Landforms", BiomeSky.land_material())
	sc._commit(falls, "Waterfalls", BiomeScenery._waterfall_material())
	for model: String in woods:
		sc._add_batch(model, woods[model], "Far_" + model)


static func _grove(
	woods: Dictionary, at: Vector3, radius: float, rise: float, rng: RandomNumberGenerator
) -> void:
	for i in 10:
		var angle := TAU * i / 10 + rng.randf_range(-0.15, 0.15)
		var d := rng.randf_range(0.14, 0.65)
		var p := at + Vector3(cos(angle), 0, sin(angle)) * radius * d
		p.y += rise * (0.92 - d * d * 1.15) - 0.42
		var size := rng.randf_range(0.69, 1.7)
		var model := "tree_tall" if i % 4 == 0 else "tree_round"
		if not woods.has(model):
			woods[model] = []
		(woods[model] as Array).append(
			Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * size), p)
		)


## 水面を丘の内側から縁まで伸ばし、落下時間に比例して進む放物線に沿って帯を張る。
static func _cascade(
	st: SurfaceTool, at: Vector3, out: Vector3, radius: float, bottom: float
) -> void:
	var across := out.cross(Vector3.UP)
	var prev_l: Vector3
	var prev_r: Vector3
	for i in range(-5, 15):
		var t := float(i) / 14.0
		var line := at + out * (radius * 1.1 + t * 4.7)
		line.y += 0.34 - (at.y - bottom) * maxf(0.0, t) ** 2
		var span := across * (1.95 - 0.46 * t + 0.16 * sin(t * 8))
		var left := line - span
		var right := line + span
		if i > -5:
			var v := float(i + 5) / 19.0
			var last := v - 1.0 / 19.0
			for item: Array in [
				[prev_l, 0, last],
				[prev_r, 1, last],
				[right, 1, v],
				[prev_l, 0, last],
				[right, 1, v],
				[left, 0, v]
			]:
				st.set_uv(Vector2(item[1], item[2]))
				st.add_vertex(item[0])
		prev_l = left
		prev_r = right


## 岩壁の足もとを苔と草花でつなぐ。操作する台と出現地点は空ける。
static func banks(sc: BiomeScenery, def: StageDef, grid: TerrainGrid) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(def.stage_id) + 409
	var busy := BiomePlayDecor._busy_points(def)
	var st := BiomeSky.surface()
	var patches := 0
	var cells := grid.cells.keys()
	cells.sort()
	for cell: Vector3i in cells:
		if grid.cells[cell] == "ice" or grid.has_cell(cell + Vector3i.UP) or grid.inlays.has(cell):
			continue
		var at := Vector3(cell) + Vector3(0.5, 1, 0.5)
		var wall := Vector3.ZERO
		var rim := Vector3.ZERO
		for axis in TerrainMesher.SIDES:
			if grid.has_cell(cell + axis + Vector3i.UP):
				wall += Vector3(axis)
			elif not grid.has_cell(cell + axis):
				rim += Vector3(axis)
		if wall.is_zero_approx() and rim.is_zero_approx() and rng.randf() > 0.13:
			continue
		if BiomePlayDecor._near_busy(at, busy):
			continue
		if sc._style.id != Biome.Id.MEADOW:
			# 草むらや鉱石を等間隔に並べず、まとまりと切れ目をつくる。
			var density := 0.48 + 0.28 * sin(at.x * .86 + sin(at.z * .72) * 2.8)
			if rng.randf() > density:
				continue
			at += Vector3(rng.randf_range(-.13, .13), 0, rng.randf_range(-.13, .13))
			if not wall.is_zero_approx():
				at += wall.normalized() * 0.29
			elif not rim.is_zero_approx():
				at += rim.normalized() * 0.21
			_regional_patch(st, at, sc._style, rng)
		else:
			_meadow_patch(st, at, wall, rim, rng)
		patches += 1
		if patches == 125:
			break
	if patches > 0:
		var mat := BiomeSky.land_material()
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		sc._commit(st, "Wildflowers" if sc._style.id == Biome.Id.MEADOW else "GroundCover", mat)


static func _meadow_patch(
	st: SurfaceTool, at: Vector3, wall: Vector3, rim: Vector3, rng: RandomNumberGenerator
) -> void:
	if not wall.is_zero_approx():
		at += wall.normalized() * 0.47
		_outcrop(st, at, wall.normalized(), rng)
		at -= wall.normalized() * 0.24
	elif not rim.is_zero_approx():
		at += rim.normalized() * 0.22
	_patch(st, at, rng)


static func _outcrop(
	st: SurfaceTool, at: Vector3, wall: Vector3, rng: RandomNumberGenerator
) -> void:
	var across := wall.cross(Vector3.UP)
	for i in 3:
		var h := rng.randf_range(0.15, 0.48)
		var p := at + across * (i - 1) * 0.29 + wall * 0.11
		var moss := GRASS.lerp(PINE, rng.randf())
		var profile := [
			[0, h, moss],
			[0.66, h * 0.83, moss],
			[1, h * 0.4, Color("776154")],
			[1.15, -0.09, Color("42353a")]
		]
		BiomeScenery._lathe(st, p, 0.19 + 0.24 * h, profile, rng, 7)


static func _patch(
	st: SurfaceTool, at: Vector3, rng: RandomNumberGenerator, id: int = Biome.Id.MEADOW
) -> void:
	var colors := [Color("fff8df"), Color("ffd041"), Color("ff8e97"), Color("b4a6ff")]
	if id == Biome.Id.FLOWER:
		colors = [Color("f680b6"), Color("a067ce"), Color("faf0fd")]
	elif id == Biome.Id.FOREST:
		colors = [Color("f1c583"), Color("ddf29d")]
	elif id == Biome.Id.GREENHOUSE:
		colors = [Color("fdf0c1"), Color("fa9e9b")]
	var petal := colors[rng.randi() % colors.size()] as Color
	var flowering := rng.randf() > (0.05 if id == Biome.Id.FLOWER else 0.38)
	for i in 8:
		var p := at + Vector3(rng.randf_range(-0.31, 0.31), -0.048, rng.randf_range(-0.31, 0.31))
		var length := rng.randf_range(0.12, 0.28)
		for j in 5:
			var a := j * TAU / 5 + i
			var side := Vector3(cos(a), 0, sin(a))
			var width := (
				side.cross(Vector3.UP)
				* (0.053 if id in [Biome.Id.FOREST, Biome.Id.GREENHOUSE] else 0.029)
			)
			var tip := p + (side * rng.randf_range(0.3, 0.9) + Vector3.UP) * length
			BiomeSky.tri(st, p - width, p + width, tip, PINE, PINE, Color("a9d94b"), Vector3.UP)
		if flowering and i % 2 == 0:
			var center := p + Vector3.UP * (length + 0.03)
			BiomeSky.tri(
				st,
				p - Vector3.RIGHT * 0.014,
				p + Vector3.RIGHT * 0.014,
				center,
				PINE,
				PINE,
				GRASS,
				Vector3.BACK
			)
			for j in 5:
				var dir := Vector3(cos(j * TAU / 5), 0, sin(j * TAU / 5))
				var end := center + dir * 0.068 + Vector3.UP * 0.027
				var width := dir.cross(Vector3.UP) * 0.035
				BiomeSky.tri(
					st, center, end - width, end + width, Color("f79426"), petal, petal, Vector3.UP
				)


## 触れる物と混ざらないよう、草丈以下の小さな群落を一面にまとめる。
static func _regional_patch(
	st: SurfaceTool, at: Vector3, style: BiomeStyle, rng: RandomNumberGenerator
) -> void:
	var id := style.id
	if id in [Biome.Id.FLOWER, Biome.Id.FOREST, Biome.Id.GREENHOUSE]:
		_patch(st, at, rng, id)
		return
	var foot := style.rock.darkened(.23)
	var tip := style.pebble
	var count := rng.randi_range(2, 6)
	match id:
		Biome.Id.DESERT:
			tip = Color("d8b25d")
			foot = Color("926345")
		Biome.Id.SEA:
			tip = Color("77bf97")
			foot = Color("417871")
		Biome.Id.SNOW:
			tip = Color("dbffff")
			foot = Color("5499c2")
		Biome.Id.CLOCKWORK:
			count = 3
			foot = Color("5c4852")
			tip = Color("dfbf75")
		Biome.Id.NIGHT:
			tip = Color("ffeaba")
			foot = Color("9168ac")
		Biome.Id.CLOUD_RAINBOW:
			tip = Color.WHITE
			foot = BiomeScenery.RAINBOW[rng.randi() % BiomeScenery.RAINBOW.size()]
			if style.decor_set == SummitStyles.PALACE:
				foot = Color("e6c87c")
	for i in count:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var p := at + d * rng.randf_range(.04, .28)
		var h := rng.randf_range(.11, .29)
		if id in [Biome.Id.SEA, Biome.Id.DESERT]:
			for j in 8:
				var leaf := d.rotated(Vector3.UP, TAU * j / 8)
				var w := leaf.cross(Vector3.UP) * .044
				var end := (
					p + leaf * (.09 + .037 * (j % 3)) + Vector3.UP * h * (1.0 - .24 * (j % 3))
				)
				BiomeSky.tri(
					st,
					p - w - Vector3.UP * .04,
					p + w - Vector3.UP * .04,
					end,
					foot,
					foot,
					tip,
					Vector3.UP
				)
		elif id == Biome.Id.CLOCKWORK:
			var r := .065 + i * .026
			BiomeScenery._lathe(
				st,
				p,
				r,
				[
					[0, .066, tip],
					[.42, .066, tip],
					[.5, .07, foot],
					[1, .05, foot],
					[1, -.06, foot]
				],
				rng,
				6
			)
		elif id == Biome.Id.CLOUD_RAINBOW:
			BiomeScenery._lathe(
				st,
				p,
				h * .74,
				[[0, h * .6, tip], [.8, h * .35, tip], [1, 0, foot], [.6, -.08, foot]],
				rng,
				8
			)
		else:
			BiomeScenery._lathe(
				st, p, .065, [[0, h, tip], [.9, h * .63, tip], [1, -.06, foot]], rng, 5
			)
