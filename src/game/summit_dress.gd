class_name SummitDress
extends RefCounted
## W6 の氷の山と W8 の雲の宮殿の、ステージの中の飾り（見た目だけ。当たり判定なし）。BiomeScenery が呼ぶ。
## 氷の山: 歩いて上がれない岩の頭に針葉樹、張り出しの下に光るつらら、空にオーロラ。
## 雲の宮殿: 岩の頭に金の飾り柱、足もとをうめる雲、星と虹。最後の祭り（festival）では提灯の綱と紙吹雪も。

const PINE_DARK := Color("#12323a")
const PINE_LIGHT := Color("#2b6a62")
const SNOW := Color("#f2f9ff")
const BARK := Color("#46342f")
const IVORY := Color("#fff6e6")
const GILT := Color("#e3bd62")
const LAPIS := Color("#4a63c9")
const LANTERNS: Array[Color] = [
	Color("#ffd9a0"), Color("#ffb9cf"), Color("#c9b8ff"), Color("#a9dcff"), Color("#fff2c4")
]
const MOST_TREES := 30
const MOST_ICICLES := 170
const MOST_PUFFS := 110
## 人や仕掛けから離す距離（m）


static func build(sc: BiomeScenery, world: GameWorld, def: StageDef, style: BiomeStyle) -> void:
	if world.terrain == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("dress/" + def.stage_id)
	match style.decor_set:
		SummitStyles.PEAK:
			_pines(sc, _crags(world.terrain, def, rng, 60), rng)
			_icicles(sc, world.terrain, rng)
		SummitStyles.PALACE:
			_finials(sc, _crags(world.terrain, def, rng, 9))
			_cloud_skirt(sc, world.terrain, def, rng)
			if def.festival:
				_festival(sc, world.terrain, def)


## 空の飾り（BiomeScenery._build_sky_features から）。
static func sky(
	sc: BiomeScenery, style: BiomeStyle, bounds: AABB, festival: bool, rng: RandomNumberGenerator
) -> void:
	var center := bounds.get_center()
	center.y = bounds.position.y
	BiomeSky.add_stars(
		sc, center, 300.0, 420 if style.decor_set == SummitStyles.PALACE else 160, rng
	)
	if style.decor_set == SummitStyles.PEAK:
		_aurora(sc, center)
		return
	var far := BiomeScenery._far_point(bounds, 100.0) + Vector3(0.0, -34.0, 0.0)
	BiomeSky.add_rainbow(sc, far, 74.0, 0.0)
	if festival:
		BiomeSky.add_rainbow(sc, far + Vector3(0.0, 0.0, -6.0), 98.0, 0.0)


# --- 置き場所 ----------------------------------------------------------------


## 歩いて上がれない岩の頭（まわりと 2 以上ちがう、widest マスまでの上面）の、飾りを立てる点。
static func _crags(
	grid: TerrainGrid, def: StageDef, rng: RandomNumberGenerator, widest: int
) -> Array[Vector3]:
	var tops: Dictionary[Vector2i, int] = {}
	for cell: Vector3i in grid.cells:
		var at := Vector2i(cell.x, cell.z)
		tops[at] = maxi(tops.get(at, -999), cell.y)
	for at: Vector2i in tops.keys():
		if grid.cells[Vector3i(at.x, tops[at], at.y)] in ["wood", "leaf"]:
			tops.erase(at)  # 巨木の上には立てない
	var busy := BiomePlayDecor._busy_points(def)
	busy.append(def.clear_condition.goal_area().get_center())
	var seen: Dictionary[Vector2i, bool] = {}
	var result: Array[Vector3] = []
	var order: Array = tops.keys()
	order.sort()
	for from: Vector2i in order:
		if seen.has(from):
			continue
		var region: Array[Vector2i] = [from]
		seen[from] = true
		var alone := true
		var i := 0
		while i < region.size():
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next := region[i] + side
				if not tops.has(next):
					continue
				if tops[next] == tops[from]:
					if not seen.has(next):
						seen[next] = true
						region.append(next)
				elif absi(tops[next] - tops[from]) < 2:
					alone = false
			i += 1
		if not alone or region.size() > widest or region.size() < 3:
			continue
		if _in_use(region, tops[from] + 1.0, busy):
			continue
		_pick_spots(result, region, tops[from] + 1.0, busy, rng)
	return result


## 人が来る所（チェックポイント・鐘・石・仕掛けのある上面）か。当たり判定の無い木を、通り道に立てない。
static func _in_use(region: Array[Vector2i], y: float, busy: Array) -> bool:
	return region.any(
		func(cell: Vector2i) -> bool:
			var at := Vector3(cell.x + 0.5, y, cell.y + 0.5)
			return busy.any(
				func(p: Variant) -> bool:
					if p is AABB:
						return (p as AABB).has_point(at + Vector3.UP * 0.2)
					var spot := p as Vector3
					return (
						absf(spot.y - y) < 2.5 and Vector2i(floori(spot.x), floori(spot.z)) == cell
					)
			)
	)


static func _pick_spots(
	result: Array[Vector3],
	region: Array[Vector2i],
	y: float,
	busy: Array,
	rng: RandomNumberGenerator
) -> void:
	var picked: Array[Vector3] = []
	for k in region.size() * 2:
		if picked.size() >= 1 + region.size() / 7 or result.size() >= MOST_TREES:
			return
		var cell := region[rng.randi() % region.size()]
		var at := Vector3(cell.x + 0.5, y, cell.y + 0.5)
		if picked.any(func(p: Vector3) -> bool: return p.distance_to(at) < 1.9):
			continue
		if BiomePlayDecor._near_busy(at, busy):
			continue
		picked.append(at)
		result.append(at)


# --- 氷の山 ------------------------------------------------------------------


## 雪をかぶった針葉樹。
static func _pines(sc: BiomeScenery, spots: Array[Vector3], rng: RandomNumberGenerator) -> void:
	if spots.is_empty():
		return
	var st := BiomeSky.surface()
	for at in spots:
		var high := rng.randf_range(2.6, 4.6)
		var wide := high * 0.27
		BiomeScenery._lathe(st, at, 0.16, [[0.8, high * 0.3, BARK], [1.0, -0.1, BARK]], rng, 6)
		for k in 4:
			var low := high * (0.16 + 0.2 * k)
			var r := wide * (1.0 - 0.21 * k)
			var tip := low + high * (0.34 if k < 3 else 0.26)
			var green := PINE_DARK.lerp(PINE_LIGHT, 0.25 * k)
			BiomeScenery._lathe(
				st,
				at,
				r,
				[
					[0.0, tip, SNOW],
					[0.46, lerpf(tip, low, 0.5), SNOW],
					[0.6, lerpf(tip, low, 0.62), green],
					[1.0, low, green],
					[0.2, low + 0.1, PINE_DARK]
				],
				rng,
				9
			)
	sc._commit(st, "SnowPines", BiomeSky.land_material())


## 張り出しの下のつらら。中から青く光る。
static func _icicles(sc: BiomeScenery, grid: TerrainGrid, rng: RandomNumberGenerator) -> void:
	var spots: Array[Vector3i] = []
	for cell: Vector3i in grid.cells:
		if grid.has_cell(cell + Vector3i.DOWN) or grid.cells[cell] in ["wood", "leaf"]:
			continue
		var hollow := true
		for k in range(2, 5):
			hollow = hollow and not grid.has_cell(cell + Vector3i.DOWN * k)
		var open := false
		for axis in TerrainMesher.SIDES:
			open = open or not grid.has_cell(cell + axis)
		if hollow and open:
			spots.append(cell)
	if spots.is_empty():
		return
	spots.sort()
	var st := BiomeSky.surface()
	var share := minf(1.0, float(MOST_ICICLES) / (spots.size() * 2.0))
	for cell in spots:
		for k in 2:
			if rng.randf() > share:
				continue
			var at := (
				Vector3(cell)
				+ Vector3(rng.randf_range(0.15, 0.85), 0.1, rng.randf_range(0.15, 0.85))
			)
			var long := rng.randf_range(0.5, 1.7)
			BiomeScenery._lathe(
				st,
				at,
				0.09 + long * 0.07,
				[
					[1.0, 0.0, Color("#e9fbff")],
					[0.55, -long * 0.45, Color("#8fdcff")],
					[0.0, -long, Color("#3fa9f0")]
				],
				rng,
				5
			)
	var mat := BiomeSky.land_material()
	mat.roughness = 0.15
	mat.emission_enabled = true
	mat.emission = Color("#2f8fe0")
	mat.emission_energy_multiplier = 0.35
	sc._commit(st, "Icicles", mat)


## 空の奥にゆれるオーロラの幕。
static func _aurora(sc: BiomeScenery, center: Vector3) -> void:
	var st := BiomeSky.surface()
	for band in 3:
		var radius := 150.0 + band * 22.0
		var base := 34.0 + band * 15.0
		var from := -PI * (0.92 - 0.1 * band)
		for i in 40:
			var u0 := float(i) / 40.0
			var u1 := float(i + 1) / 40.0
			var corners: Array[Vector3] = []
			for u: float in [u0, u1]:
				var a := from + u * PI * 0.86
				var r := radius + 13.0 * sin(u * 17.0 + band * 2.0)
				corners.append(Vector3(cos(a) * r, base + 6.0 * sin(u * 9.0 + band), sin(a) * r))
			var up := Vector3.UP * (30.0 + 8.0 * sin(u0 * 12.0))
			for v: Array in [
				[corners[0], u0, 0.0],
				[corners[1], u1, 0.0],
				[corners[1] + up, u1, 1.0],
				[corners[0], u0, 0.0],
				[corners[1] + up, u1, 1.0],
				[corners[0] + up, u0, 1.0]
			]:
				st.set_uv(Vector2(float(v[1]) + band * 3.0, v[2]))
				st.add_vertex(v[0] as Vector3)
	var view := MeshInstance3D.new()
	view.name = "Aurora"
	view.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/aurora.gdshader")
	view.material_override = mat
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.position = center
	sc.add_child(view)


# --- 雲の宮殿 ----------------------------------------------------------------


## 金の玉をのせた白い飾り柱。
static func _finials(sc: BiomeScenery, spots: Array[Vector3]) -> void:
	if spots.is_empty():
		return
	var art := WorldLandmark.new()
	for i in spots.size():
		var high := 1.7 + 0.5 * (i % 3)
		art._tower(
			spots[i],
			[
				[-0.1, 0.46, IVORY],
				[0.18, 0.46, IVORY],
				[0.2, 0.32, LAPIS],
				[0.33, 0.32, LAPIS],
				[0.34, 0.26, IVORY],
				[high - 0.2, 0.22, IVORY],
				[high - 0.05, 0.42, GILT],
				[high + 0.08, 0.42, GILT],
				[high + 0.16, 0.16, GILT],
				[high + 0.4, 0.3, GILT],
				[high + 0.62, 0.26, GILT],
				[high + 0.85, 0.07, GILT],
				[high + 1.25, 0.0, GILT]
			],
			12
		)
	sc._commit(art._st, "Finials", BiomeSky.land_material())


## 地形の根もとを雲でうめて、宮殿が雲から生えているように見せる。
static func _cloud_skirt(
	sc: BiomeScenery, grid: TerrainGrid, def: StageDef, rng: RandomNumberGenerator
) -> void:
	# いちばん低い通り道。雲はその 1 m 下までで、歩く所の横へは盛り上げない
	var lowest := INF
	for p: Vector3 in def.spawn_points + def.checkpoints:
		lowest = minf(lowest, p.y)
	var bottoms: Dictionary[Vector2i, int] = {}
	for cell: Vector3i in grid.cells:
		var at := Vector2i(cell.x, cell.z)
		bottoms[at] = mini(bottoms.get(at, 999), cell.y)
	var rim: Array[Vector3] = []
	var thick: Array[int] = []
	for at: Vector2i in bottoms:
		var out := Vector3.ZERO
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not bottoms.has(at + side) and bottoms[at] < lowest:
				out += Vector3(side.x, 0.0, side.y)
		if out != Vector3.ZERO:
			rim.append(Vector3(at.x + 0.5, bottoms[at], at.y + 0.5) + out * 0.9)
			var high := 1
			while high < 6 and grid.has_cell(Vector3i(at.x, bottoms[at] + high, at.y)):
				high += 1
			thick.append(high)
	if rim.is_empty():
		return
	var sphere := SphereMesh.new()
	sphere.radial_segments = 14
	sphere.rings = 7
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#fdeaf3")
	mat.roughness = 1.0
	mat.emission_enabled = true
	mat.emission = Color("#c9a9d8")
	mat.emission_energy_multiplier = 0.28
	sphere.material = mat
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = sphere
	multimesh.instance_count = mini(MOST_PUFFS, rim.size())
	for i in multimesh.instance_count:
		var pick := i * rim.size() / multimesh.instance_count
		var at := rim[pick]
		var wide := rng.randf_range(3.0, 5.4)
		at += Vector3(
			rng.randf_range(-0.6, 0.6), rng.randf_range(-0.7, 0.5), rng.randf_range(-0.6, 0.6)
		)
		# 薄い足場では下げて、歩く面より 1 m は低くする
		at.y += minf(0.0, thick[pick] - wide * 0.31 - 1.5)
		at.y = minf(at.y, lowest - wide * 0.31 - 1.0)
		multimesh.set_instance_transform(
			i, Transform3D(Basis.from_scale(Vector3(wide, wide * 0.62, wide)), at)
		)
	var view := MultiMeshInstance3D.new()
	view.name = "CloudSkirt"
	view.multimesh = multimesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sc.add_child(view)


## 祭り: まんなかの金の柱から、まわりの柱へ提灯の綱をわたし、紙吹雪を降らせる。
static func _festival(sc: BiomeScenery, grid: TerrainGrid, def: StageDef) -> void:
	var tops: Dictionary[Vector2i, int] = {}
	for cell: Vector3i in grid.cells:
		var at := Vector2i(cell.x, cell.z)
		tops[at] = maxi(tops.get(at, -999), cell.y)
	var hub := def.clear_condition.goal_area().get_center()
	hub = Vector3(0.5, hub.y + 13.0, 0.5)
	var poles := WorldLandmark.new()
	var lights := WorldLandmark.new()
	for k in 12:
		var dir := Vector2.from_angle(TAU * (k + 0.5) / 12.0)
		var foot := Vector2i.ZERO
		for r in range(10, 36):
			var cell := Vector2i((dir * r).floor())
			if tops.has(cell):
				foot = cell
		var base := Vector3(foot.x + 0.5, tops[foot] + 1.0, foot.y + 0.5)
		var peak := base + Vector3.UP * 6.0
		BiomeSky.beam(poles._st, base, peak, 0.2, IVORY)
		poles._orb(peak, 0.42, GILT)
		var flat := Vector2(peak.x - hub.x, peak.z - hub.z).length()
		var count := int(flat / 1.7)
		var last := hub
		for i in range(1, count + 1):
			var t := float(i) / count
			var p := hub.lerp(peak, t) + Vector3.DOWN * (3.4 * sin(t * PI))
			BiomeSky.beam(poles._st, last, p, 0.04, GILT)
			last = p
			if i < count:
				var tint := LANTERNS[(i + k) % LANTERNS.size()]
				var shape := [
					[-0.36, 0.0, GILT],
					[-0.24, 0.24, tint],
					[0.0, 0.32, tint],
					[0.18, 0.26, tint],
					[0.34, 0.08, GILT]
				]
				lights._tower(p + Vector3.DOWN * 0.42, shape, 8)
	lights._tower(
		hub,
		[[-1.8, 0, IVORY], [-0.4, 0.7, GILT], [0, 1.4, GILT], [0.4, 0.7, GILT], [1.8, 0, IVORY]],
		5
	)
	sc._commit(poles._st, "FestivalLines", BiomeSky.land_material())
	var glow := BiomeSky.land_material()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sc._commit(lights._st, "FestivalLights", glow)
	_confetti(sc, hub)


static func _confetti(sc: BiomeScenery, hub: Vector3) -> void:
	var paper := GPUParticles3D.new()
	paper.name = "Confetti"
	paper.amount = 220
	paper.lifetime = 14.0
	paper.preprocess = 14.0
	paper.position = hub + Vector3.UP * 4.0
	paper.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 60, 80))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(32, 2, 32)
	process.direction = Vector3(0.3, -1, 0.1)
	process.initial_velocity_min = 0.8
	process.initial_velocity_max = 1.6
	process.gravity = Vector3(0.05, -0.12, 0.0)
	process.angle_max = 360.0
	process.angular_velocity_max = 90.0
	var tints := Gradient.new()
	tints.set_color(0, LANTERNS[1])
	tints.set_color(1, LANTERNS[3])
	tints.add_point(0.35, LANTERNS[4])
	tints.add_point(0.7, LANTERNS[2])
	var ramp := GradientTexture1D.new()
	ramp.gradient = tints
	process.color_initial_ramp = ramp
	paper.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.1)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = mat
	paper.draw_pass_1 = quad
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sc.add_child(paper)
	sc._fx.append(paper)
