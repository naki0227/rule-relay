class_name BiomeScenery
extends Node3D
## ワールドごとのまわりの景色と空の飾り（docs/adr/0026-biome-themes.md）。見た目だけで、当たり判定を
## 1 つも持たない（体も形も作らない）。どの画面も同じ定義・同じ固定のシードから同じ物を作るので、通信では送らない。
##
## ステージ（build_stage）:
## - まわりの輪: 遠い島・山・メサ・崖の柱・雲の島（BiomeStyle.scenery）と、その上の飾り（BiomeDecor の far）・滝。
##   遊び場（地形の箱の外接する長方形）から CLEAR 以上離す（縁から縁まで）。当たり判定が無いので立てず、
##   カメラ（人から 5.5 m）より遠いので、遊び場の中のカメラの前をふさがない
## - 島の下: 霧だけ・浅い青緑の海・雲の海（BiomeStyle.below）
## - 空の飾り: 虹（雲と虹）・星と月（夜）・遠くで回る歯車と湯気（からくり）・ガラスの枠（温室）・光の筋（森）・
##   カモメ（海）
## - 遊び場の中: 縁のセルの上に足もとの小物だけ（BiomeDecor の clutter。高さ 0.35 m まで、当たり判定なし、影なし）。
##   人・ブロック・生き物・鐘・仕掛け・ゴール・チェックポイントのまわりは空ける。セルに能力を渡して地形から
##   抜けたら、その上の小物は隠す
## 広場（build_hub）: 地方の外の遠い所に、その地方の景色（メサ・海とカモメ・大きな木の島・花の丘・雪の山・
## 雲の海と虹・歯車・星と月・ガラスの枠）。地形のどのマスからも HUB_CLEAR 以上離す。
## 動く物（カモメ・歯車の回転・湯気・光の筋）は画質の ambient_fx で入り切りする（低では止める・隠す）。

const NODE_NAME := "BiomeScenery"
## ステージ: 遊び場の長方形から景色までの最小のすき間（m。縁から縁）。カメラの距離 5.5 m の 2 倍より広い
const CLEAR := 12.0
## 広場: 地形のどのマスの列からも離す距離（m）
const HUB_CLEAR := 7.0
## 地方の奥に遠景（WorldLandmark）を立てるワールドと、その大きさ。
## W6 は四方をほかの地方に囲まれ、空きが火の山の隣しか無いので立てない（火の山の画面に氷が並ぶ）
const HUB_LANDMARKS := {"w5": 0.95, "w7": 1.0, "w8": 0.9}
## 島の下の水面・雲の海の高さ（遊び場の一番下からの深さ）。落ちて戻される高さ（Tuning.FALL_LIMIT_Y）より上
const BELOW_DEPTH := 8.0
const SEED := 20261202
## まわりの地形の形の混ぜ方（BiomeStyle.scenery → [[形, ここまでの割合], ...]。残りは島）
const SHAPE_MIX := {
	&"mesas": [[&"mesa", 0.55], [&"spire", 0.85]],
	&"atolls": [[&"atoll", 0.6]],
	&"peaks": [[&"peak", 0.65]],
	&"tall_hills": [[&"tall", 0.7]],
	&"cloud_isles": [[&"cloud", 1.1]],
	&"volcanoes": [[&"volcano", 0.45], [&"spire", 0.8]],
	&"machine_isles": [[&"island", 0.7], [&"spire", 1.1]],
}
## 雲と虹の虹の帯（外から内へ。さんご色の淡い桃から。強い赤は使わない）
const RAINBOW: Array[Color] = [
	Color("#f9c6d2"),
	Color("#fbdcbc"),
	Color("#fbf1bd"),
	Color("#cdf0d4"),
	Color("#c6e2f8"),
	Color("#ddcff6"),
]

## 置いた景色の足もと: [中心（Vector3）, 半径（m）]（テストがすき間を確かめる）
var footprints: Array = []

var _world: GameWorld
var _style: BiomeStyle
## 回す物: [ノード, 速さ（ラジアン/秒）, 軸]
var _spinners: Array = []
var _orbit: Node3D
var _orbit_speed: float = 0.0
## 画質の ambient_fx で隠す物（カモメ・湯気・光の筋）
var _fx: Array[Node3D] = []
var _stars_material: StandardMaterial3D
var _moon_material: StandardMaterial3D

# --- 組み立て --------------------------------------------------------------------------


## ステージのまわりの景色を置く（StageWorld が広場以外で呼ぶ）。
static func build_stage(world: GameWorld, def: StageDef, style: BiomeStyle) -> BiomeScenery:
	var scenery := BiomeScenery.new()
	scenery.name = NODE_NAME
	scenery._world = world
	scenery._style = style
	world.add_child(scenery)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + hash(def.stage_id)
	var bounds := play_bounds(def)
	scenery._build_ring(bounds, rng)
	WorldLandmark.build(scenery, bounds, def)
	scenery._build_below(bounds, rng)
	if style.decor_set in [SummitStyles.PEAK, SummitStyles.PALACE]:
		SummitDress.sky(scenery, style, bounds, def.festival, rng)
	else:
		scenery._build_sky_features(bounds, rng)
	BiomePlayDecor.build(scenery, world, def, style, rng)
	MeadowHills.banks(scenery, def, world.terrain)
	SummitDress.build(scenery, world, def, style)
	ForgeGlow.build(scenery, world.terrain)
	scenery.apply_quality()
	return scenery


## 遊び場の外接する箱（地形の箱すべて）。
static func play_bounds(def: StageDef) -> AABB:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for box: Array in def.terrain_boxes:
		lo = lo.min(Vector3(box[0] as Vector3i))
		hi = hi.max(Vector3(box[1] as Vector3i) + Vector3.ONE)
	if lo.x == INF:
		return AABB(Vector3(-8.0, -1.0, -8.0), Vector3(16.0, 2.0, 16.0))
	return AABB(lo, hi - lo)


## 長方形（x, z）から点までの水平の距離（中なら 0）。
static func rect_distance(bounds: AABB, p: Vector3) -> float:
	var dx := maxf(maxf(bounds.position.x - p.x, p.x - bounds.end.x), 0.0)
	var dz := maxf(maxf(bounds.position.z - p.z, p.z - bounds.end.z), 0.0)
	return Vector2(dx, dz).length()


func _ready() -> void:
	add_to_group(VisualQuality.GROUP)


func apply_quality() -> void:
	var on := bool(VisualQuality.flag("ambient_fx"))
	for node in _fx:
		if not is_instance_valid(node):
			continue
		node.visible = on
		var particles := node as GPUParticles3D
		if particles != null:
			particles.emitting = on


func _process(delta: float) -> void:
	var moving := bool(VisualQuality.flag("ambient_fx"))
	if moving:
		for entry: Array in _spinners:
			var node := entry[0] as Node3D
			node.rotate_object_local(entry[2] as Vector3, float(entry[1]) * delta)
		if _orbit != null:
			_orbit.rotate_y(_orbit_speed * delta)
	_fade_night_sky()


## 星と月は空が暗いときだけ見せる（夜のステージ・広場で夜の地方にいるとき）。
func _fade_night_sky() -> void:
	if _stars_material == null:
		return
	var look := WorldLook.of(_world)
	if look == null or look.sky_material == null:
		return
	var sky := look.sky_material.sky_top_color
	var dark := clampf(1.0 - sky.get_luminance() * 3.2, 0.0, 1.0)
	_stars_material.albedo_color.a = dark
	if _moon_material != null:
		_moon_material.albedo_color.a = dark


# --- まわりの輪（ステージ） ----------------------------------------------------------


func _build_ring(bounds: AABB, rng: RandomNumberGenerator) -> void:
	if _style.id == Biome.Id.MEADOW:
		MeadowHills.build(self, bounds, rng)
		return
	var center := bounds.get_center()
	var floor_y := bounds.position.y
	var half := Vector2(bounds.size.x, bounds.size.z) * 0.5
	var inner := half.length()
	var count := clampi(int(inner * 0.45) + 8, 10, 18)
	var st := BiomeSky.surface()
	var props: Dictionary = {}  # モデル → [Transform3D]
	var falls := BiomeSky.surface()
	var fall_count := 0
	for i in count:
		var near := i % 2 == 0
		var angle := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / count
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		var shape := _pick_shape(rng)
		var radius := rng.randf_range(3.0, 6.0) if near else rng.randf_range(6.0, 12.0)
		if shape == &"spire":
			radius = rng.randf_range(1.6, 2.8)
		var out := rng.randf_range(1.0, 8.0) if near else rng.randf_range(12.0, 30.0)
		var at := Vector3(center.x, 0.0, center.z) + dir * (inner + CLEAR + radius + out)
		# 長方形の角の向きでは遠くなりすぎ、辺の向きでは近い。縁からのすき間が CLEAR 以上になるまで外へ
		while rect_distance(bounds, at) - radius * 1.2 < CLEAR:
			at += dir * 1.0
		var top := (
			floor_y + rng.randf_range(0.0, 6.0) + (0.0 if near else rng.randf_range(3.0, 9.0))
		)
		if shape == &"atoll":
			top = floor_y - BELOW_DEPTH + 0.45
		at.y = top
		var height := rng.randf_range(4.0, 9.0) if near else rng.randf_range(7.0, 16.0)
		var depth := rng.randf_range(6.0, 10.0) + radius * 0.8
		_add_landform(st, shape, at, radius, height, depth, rng)
		footprints.append([at, radius * 1.2])
		_add_far_props(props, shape, at, radius, height, rng)
		if fall_count < _style.waterfalls and shape == &"island" and top > floor_y - 1.0:
			var toward := (Vector3(center.x, top, center.z) - at).normalized()
			toward.y = 0.0
			toward = toward.normalized()
			_add_waterfall(falls, at + toward * radius * 1.05, toward, top, floor_y - BELOW_DEPTH)
			fall_count += 1
	_commit(st, "Landforms", BiomeSky.land_material())
	if fall_count > 0:
		_commit(falls, "Waterfalls", _waterfall_material())
	for model: String in props:
		_add_batch(model, props[model] as Array, "Far_%s" % model)


func _pick_shape(rng: RandomNumberGenerator) -> StringName:
	var roll := rng.randf()
	var mix: Array = SHAPE_MIX.get(_style.scenery, [])
	for entry: Array in mix:
		if roll < float(entry[1]):
			return entry[0] as StringName
	return &"island"


## 遠い島の上の飾り（当たり判定なし。遠くでも読めるよう大きめ）。
func _add_far_props(
	props: Dictionary,
	shape: StringName,
	at: Vector3,
	radius: float,
	height: float,
	rng: RandomNumberGenerator
) -> void:
	if shape in [&"spire", &"peak", &"volcano"]:
		return
	var models := BiomeDecor.far_models(_style.id)
	if _style.decor_set == SummitStyles.PALACE:
		models = ["decor_cloud_puff"]
	var count := 1 + int(radius / 2.5)
	var lift := _top_lift(shape, height)
	for k in count:
		var a := rng.randf() * TAU
		var d := radius * sqrt(rng.randf()) * 0.5
		var model := String(models[rng.randi() % models.size()])
		var size := rng.randf_range(1.6, 2.6)
		var p := at + Vector3(cos(a) * d, lift * (1.0 - (d / radius) * (d / radius)), sin(a) * d)
		if not props.has(model):
			props[model] = []
		(props[model] as Array).append(
			Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), p)
		)


## 上面の真ん中の高さ（形ごとの盛り上がり）。
static func _top_lift(shape: StringName, height: float) -> float:
	match shape:
		&"mesa":
			return 0.05
		&"atoll":
			return 0.5
		&"tall":
			return height * 0.32
		&"cloud":
			return height * 0.22
	return height * 0.12


# --- 地形の形（頂点の色の 1 つのメッシュにまとめる） --------------------------------


## 形 1 つ（at は上面の縁の高さ。上へ盛り上がり、下へすぼまる）。
func _add_landform(
	st: SurfaceTool,
	shape: StringName,
	at: Vector3,
	radius: float,
	height: float,
	depth: float,
	rng: RandomNumberGenerator
) -> void:
	_lathe(st, at, radius, _profile(shape, at.y, height, depth), rng)


## 断面: [[半径の割合, 高さのずれ, 色], ...]（上から下）。
func _profile(shape: StringName, top_y: float, height: float, depth: float) -> Array:
	var s := _style
	var p: Array = []
	match shape:
		&"peak":
			var snow := Color("#f7fbff")
			p = [
				[0.0, height, snow],
				[0.22, height * 0.74, snow],
				[0.42, height * 0.5, snow.lerp(s.rock, 0.35)],
				[0.66, height * 0.24, s.rock],
				[0.88, height * 0.06, s.strata_color(top_y)],
				[1.0, 0.0, s.soil],
			]
		&"volcano":
			var ember := Color("#ffc861")
			p = [
				[0.0, height * 0.86, ember],
				[0.16, height * 0.88, ember],
				[0.24, height, s.rock],
				[0.5, height * 0.52, s.strata_color(0.0)],
				[0.85, height * 0.1, s.rock],
				[1.0, 0.0, s.soil],
			]
		&"mesa", &"spire":
			p = [[0.0, 0.05, s.top_color(0.7)], [0.95, 0.0, s.top_color(0.4)], [1.0, -0.3, s.soil]]
			var steps := 7
			for k in range(1, steps + 1):
				var t := float(k) / steps
				var y := -depth * 0.8 * t
				var rf := 1.0 + 0.05 * sin(float(k) * 1.9)
				if t > 0.75:
					rf *= lerpf(1.0, 0.45, (t - 0.75) / 0.25)
				p.append([rf, y, s.strata_color(top_y + y)])
			p.append([0.12, -depth, s.underside])
			return p
		&"atoll":
			var shallow := s.water.lightened(0.35)
			return [
				[0.0, 0.5, s.top_color(0.9)],
				[0.75, 0.38, s.top_color(0.5)],
				[1.0, 0.05, s.top_color(0.1)],
				[1.25, -0.25, shallow],
				[1.9, -0.4, shallow.lerp(s.below_color, 0.6)],
				[2.1, -0.45, s.below_color],
			]
		&"cloud":
			p = [
				[0.0, height * 0.22, Color.WHITE],
				[0.5, height * 0.18, Color.WHITE],
				[0.85, height * 0.06, s.top_dark],
				[1.05, -0.4, s.top_dark],
			]
		_:
			var lift := _top_lift(shape, height)
			p = [
				[0.0, lift, s.top_color(0.85)],
				[0.55, lift * 0.75, s.top_color(0.5)],
				[0.9, 0.0, s.top_color(0.15)],
				[1.0, -0.35, s.soil],
			]
	for k in range(1, 5):
		var t := float(k) / 5.0
		var y := -depth * t
		p.append(
			[lerpf(0.97, 0.22, t * t), y, s.strata_color(top_y + y).lerp(s.underside, t * 0.5)]
		)
	p.append([0.0, -depth, s.underside])
	return p


## 断面を Y 軸のまわりに回した形（縁は少し揺らす）。面は外向き（Godot は時計回りが表）。
static func _lathe(
	st: SurfaceTool,
	at: Vector3,
	radius: float,
	profile: Array,
	rng: RandomNumberGenerator,
	segments: int = 14
) -> void:
	var wobble := PackedFloat32Array()
	for i in segments:
		wobble.append(rng.randf_range(0.86, 1.14))
	var rings: Array[PackedVector3Array] = []
	for entry: Array in profile:
		var ring := PackedVector3Array()
		for i in segments:
			var a := TAU * i / segments
			var r := radius * float(entry[0]) * wobble[i]
			ring.append(at + Vector3(cos(a) * r, float(entry[1]), sin(a) * r))
		rings.append(ring)
	for k in rings.size() - 1:
		var ca := profile[k][2] as Color
		var cb := profile[k + 1][2] as Color
		var dr := float(profile[k + 1][0]) - float(profile[k][0])
		var dy := float(profile[k + 1][1]) - float(profile[k][1])
		for i in segments:
			var j := (i + 1) % segments
			var a := rings[k][i]
			var b := rings[k][j]
			var c := rings[k + 1][j]
			var d := rings[k + 1][i]
			var mid := (a + b + c + d) * 0.25
			var radial := Vector3(mid.x - at.x, 0.0, mid.z - at.z).normalized()
			var outward := radial * (-dy * radius) + Vector3.UP * (dr * radius)
			BiomeSky.tri(st, a, b, c, ca, ca, cb, outward)
			BiomeSky.tri(st, a, c, d, ca, cb, cb, outward)


func _commit(st: SurfaceTool, node_name: String, material: Material) -> MeshInstance3D:
	st.index()
	st.generate_normals()
	var mesh := st.commit()
	if mesh.get_surface_count() == 0:
		return null
	var view := MeshInstance3D.new()
	view.name = node_name
	view.mesh = mesh
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	return view


static func _waterfall_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/waterfall.gdshader")
	return m


## 滝の帯（上の縁から下の水面・雲まで。UV の v は上 0 → 下 1）。
static func _add_waterfall(
	st: SurfaceTool, at: Vector3, toward: Vector3, top: float, bottom: float
) -> void:
	var side := toward.cross(Vector3.UP).normalized()
	if side == Vector3.ZERO:
		side = Vector3.RIGHT
	var w := 0.9
	var a := Vector3(at.x, top + 0.1, at.z) - side * w
	var b := Vector3(at.x, top + 0.1, at.z) + side * w
	var c := Vector3(at.x, bottom, at.z) + side * w * 1.4
	var d := Vector3(at.x, bottom, at.z) - side * w * 1.4
	for tri: Array in [
		[a, b, c, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)],
		[a, c, d, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
	]:
		for k in 3:
			st.set_uv(tri[k + 3] as Vector2)
			st.add_vertex(tri[k] as Vector3)


# --- 飾りをまとめて描く ----------------------------------------------------------------


## 同じモデルを MultiMesh で並べる（モデルの部品ごとに 1 つ。影なし）。部品の MultiMesh を返す。
func _add_batch(model: String, places: Array, label: String) -> Array[MultiMesh]:
	var result: Array[MultiMesh] = []
	var index := 0
	for part: Array in ModelLibrary.parts(model):
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = part[0] as Mesh
		multimesh.instance_count = places.size()
		for i in places.size():
			multimesh.set_instance_transform(
				i, (places[i] as Transform3D) * (part[1] as Transform3D)
			)
		var view := MultiMeshInstance3D.new()
		view.name = "%s_%d" % [label, index]
		view.multimesh = multimesh
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(view)
		result.append(multimesh)
		index += 1
	return result


# --- 島の下 ----------------------------------------------------------------------------


func _build_below(bounds: AABB, rng: RandomNumberGenerator) -> void:
	var y := bounds.position.y - BELOW_DEPTH
	var center := Vector3(bounds.get_center().x, y, bounds.get_center().z)
	match _style.below:
		&"water":
			_add_sea(center, 340.0, maxf(bounds.size.x, bounds.size.z) * 0.62)
		&"lava", &"poison":
			_add_deadly_sea(center, _style.below)
		&"clouds":
			_add_cloud_sea(center, 340.0, 150.0, 70, rng)


## 海: 大きな水面と、島のまわりの明るい浅瀬（中心から外へ水の色へ）。
func _add_sea(center: Vector3, size: float, shallows: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(size * 2.0, size * 2.0)
	var water := MeshInstance3D.new()
	water.name = "Sea"
	water.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = _style.below_color
	m.roughness = 0.12
	m.metallic_specular = 0.9
	m.rim_enabled = true
	m.rim = 0.3
	water.material_override = m
	water.position = center
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	if shallows > 0.0:
		var st := BiomeSky.surface()
		var light := _style.water.lightened(0.45)
		var segments := 28
		for i in segments:
			var a0 := TAU * i / segments
			var a1 := TAU * (i + 1) / segments
			var p0 := center + Vector3(cos(a0), 0.0, sin(a0)) * (shallows + 7.0)
			var p1 := center + Vector3(cos(a1), 0.0, sin(a1)) * (shallows + 7.0)
			var mid := center + Vector3(0.0, 0.03, 0.0)
			p0.y += 0.03
			p1.y += 0.03
			BiomeSky.tri(st, mid, p0, p1, light, _style.below_color, _style.below_color, Vector3.UP)
		_commit(st, "Shallows", BiomeSky.land_material())


## 溶岩の海（火の山の下）・毒の沼（沼の下）。遠くまで広がるので、割れ目の目は大きくする。
func _add_deadly_sea(center: Vector3, liquid: StringName) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(340.0, 340.0)
	var view := MeshInstance3D.new()
	view.name = "DeadlySea"
	view.mesh = plane
	var mat := WaterVisual.deadly_material(liquid)
	mat.set_shader_parameter("density", 0.16 if liquid == &"lava" else 0.3)
	view.material_override = mat
	view.position = center
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)


## 雲の海: 平らな面と、その上に浮かぶ平たい雲のかたまり（1 つの MultiMesh）。
func _add_cloud_sea(
	center: Vector3, size: float, spread: float, puffs: int, rng: RandomNumberGenerator
) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(size * 2.0, size * 2.0)
	var sea := MeshInstance3D.new()
	sea.name = "CloudSea"
	sea.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = _style.below_color
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = _style.below_color
	m.emission_energy_multiplier = 0.25
	sea.material_override = m
	sea.position = center
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	var sphere := SphereMesh.new()
	sphere.radial_segments = 12
	sphere.rings = 6
	var pm := StandardMaterial3D.new()
	pm.albedo_color = _style.below_color.lightened(0.08)
	pm.roughness = 1.0
	pm.emission_enabled = true
	pm.emission = _style.below_color
	pm.emission_energy_multiplier = 0.3
	sphere.material = pm
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = sphere
	multimesh.instance_count = puffs
	for i in puffs:
		var a := rng.randf() * TAU
		var d := spread * sqrt(rng.randf())
		var s := rng.randf_range(3.0, 8.0)
		multimesh.set_instance_transform(
			i,
			Transform3D(
				Basis.from_scale(Vector3(s * 1.6, s * 0.45, s * 1.2)),
				center + Vector3(cos(a) * d, rng.randf_range(-0.5, 1.2), sin(a) * d)
			)
		)
	var view := MultiMeshInstance3D.new()
	view.name = "CloudPuffs"
	view.multimesh = multimesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)


# --- 空の飾り ----------------------------------------------------------------------------


func _build_sky_features(bounds: AABB, rng: RandomNumberGenerator) -> void:
	var center := bounds.get_center()
	center.y = bounds.position.y
	var reach := Vector2(bounds.size.x, bounds.size.z).length() * 0.5 + CLEAR
	match _style.id:
		Biome.Id.CLOUD_RAINBOW:
			BiomeSky.add_rainbow(
				self, _far_point(bounds, 100.0) + Vector3(0.0, -42.0, 0.0), 62.0, 0.0
			)
		Biome.Id.NIGHT:
			BiomeSky.add_stars(self, center, 300.0, 420, rng)
			var moon := _far_point(bounds, 220.0)
			BiomeSky.add_moon(self, moon + Vector3(-70.0, 55.0, 0.0), 10.0)
		Biome.Id.CLOCKWORK:
			for k in 3:
				var a := -PI * 0.5 + (float(k) - 1.0) * 0.7
				var at := center + Vector3(cos(a), 0.0, sin(a)) * (reach + 30.0 + k * 12.0)
				at.y += rng.randf_range(4.0, 14.0)
				BiomeSky.add_gear(
					self, at, rng.randf_range(5.0, 9.0), a, 0.12 * (1.0 if k % 2 == 0 else -1.0)
				)
				BiomeSky.add_steam(self, at + Vector3(0.0, -3.0, 0.0))
		Biome.Id.GREENHOUSE:
			BiomeSky.add_glass_house(self, center, reach + 14.0, bounds.position.y)
		Biome.Id.FOREST:
			BiomeSky.add_light_shafts(self, center, reach + 2.0, bounds.position.y, rng)
		Biome.Id.SEA:
			BiomeSky.add_gulls(self, center + Vector3(0.0, 13.0, 0.0), reach + 6.0, 7, rng)


## 遊び場の向こう（出現地点から見て奥）の遠い点。虹と月を、撮ったときもふつうに遊ぶときも正面の奥に置く。
static func _far_point(bounds: AABB, distance: float) -> Vector3:
	var center := bounds.get_center()
	center.y = bounds.position.y
	return center + Vector3(0.0, 0.0, -(bounds.size.z * 0.5 + distance))


# --- 広場 ------------------------------------------------------------------------------


## 広場の地方の外に、その地方の景色を置く（Overworld の地形を組み立てたあと）。
static func build_hub(world: GameWorld, def: StageDef) -> BiomeScenery:
	var scenery := BiomeScenery.new()
	scenery.name = NODE_NAME
	scenery._world = world
	scenery._style = Biome.style(Biome.Id.MEADOW)
	world.add_child(scenery)
	var rects := _terrain_rects(def)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var land := BiomeSky.surface()
	var props: Dictionary = {}
	var hub_center := Vector2(20.0, -25.0)
	for r in HubPlan.regions():
		var style := Biome.style_for_hub_world(r.id)
		scenery._style = style
		var c := r.center if not r.is_rect() else Vector2(r.rect.get_center())
		var reach := (
			maxf(r.radius.x, r.radius.y) if not r.is_rect() else Vector2(r.rect.size).length() * 0.5
		)
		var out := (c - hub_center).normalized()
		if r.id == "w1":
			continue
		var tries := 0
		var placed := 0
		while placed < 3 and tries < 18:
			var turn := deg_to_rad(float(tries % 7 - 3) * 22.0)
			var dir := out.rotated(turn)
			var radius := rng.randf_range(3.5, 6.5)
			var p := c + dir * (reach + HUB_CLEAR + radius + 3.0 + float(tries / 7) * 6.0)
			tries += 1
			if not _clear_of(rects, p, radius * 1.2 + HUB_CLEAR):
				continue
			var shape := scenery._pick_shape(rng)
			if shape == &"atoll":
				shape = &"island"
			var top := float(r.height) + rng.randf_range(-4.0, 3.0)
			var at := Vector3(p.x, top, p.y)
			var height := rng.randf_range(5.0, 10.0)
			scenery._add_landform(land, shape, at, radius, height, rng.randf_range(9.0, 14.0), rng)
			scenery._add_far_props(props, shape, at, radius, height, rng)
			scenery.footprints.append([at, radius * 1.2])
			placed += 1
		scenery._hub_feature(r, rects, rng)
		if r.id in HUB_LANDMARKS:
			scenery._hub_landmark(r, rects)
	scenery._style = Biome.style(Biome.Id.MEADOW)
	scenery._commit(land, "Landforms", BiomeSky.land_material())
	for model: String in props:
		scenery._add_batch(model, props[model] as Array, "Far_%s" % model)
	scenery.apply_quality()
	return scenery


## 洞くつの山の奥に、ステージと同じ遠景（城・火口・宮殿）を浮かべる。山の真後ろから、空いている所を探す。
func _hub_landmark(r: HubPlan.Region, rects: Array) -> void:
	var c := HubPlan.cave(r.id)
	var back := -Vector2(c.out)
	var size := float(HUB_LANDMARKS[r.id])
	var radius := 10.5 * size
	for i in 60:
		var turn := deg_to_rad(18.0 * float((i % 6 + 1) / 2) * (1.0 if i % 2 == 0 else -1.0))
		var gap := HUB_CLEAR + radius + 1.0 + 3.0 * float(i / 6)
		var p := r.center + back.rotated(turn) * (r.radius.length() * 0.75 + gap)
		if not _clear_of(rects, p, radius + HUB_CLEAR) or _crowded(p, radius):
			continue
		var at := Vector3(p.x, float(r.height) - 1.0, p.y)
		WorldLandmark.stand(self, at, size, Vector3(r.center.x, 0.0, r.center.y))
		return


## もう置いた景色と重なるか。
func _crowded(p: Vector2, radius: float) -> bool:
	return footprints.any(
		func(entry: Array) -> bool:
			var at := entry[0] as Vector3
			return (
				float(entry[1]) > 0.0
				and Vector2(at.x, at.z).distance_to(p) < float(entry[1]) + radius
			)
	)


## 地方ごとの目印（海とカモメ・雲の海と虹・歯車と湯気・星と月・ガラスの枠）。
func _hub_feature(r: HubPlan.Region, rects: Array, rng: RandomNumberGenerator) -> void:
	var c := r.center if not r.is_rect() else Vector2(r.rect.get_center())
	match _style.id:
		Biome.Id.SEA:
			var at := Vector3(c.x, float(r.height) - 7.0, c.y)
			_add_sea_disc(at, maxf(r.radius.x, r.radius.y) + 6.0)
			BiomeSky.add_gulls(
				self,
				Vector3(c.x, float(r.height) + 12.0, c.y),
				maxf(r.radius.x, r.radius.y),
				6,
				rng
			)
		Biome.Id.CLOUD_RAINBOW:
			BiomeSky.add_rainbow(
				self, Vector3(c.x, float(r.height) - 14.0, c.y - r.radius.y - 70.0), 64.0, 0.0
			)
		Biome.Id.CLOCKWORK:
			# 庭の北の壁の外（鐘の谷・浮島・峰から離れた空の上）。下から立ち上がる大きな歯車
			for k in 2:
				var p := Vector2(
					r.rect.position.x + 7.0 + k * 11.0, r.rect.position.y - 9.5 - k * 2.0
				)
				var radius := 4.2 - k * 0.8
				if _clear_of(rects, p, radius * 1.12 + HUB_CLEAR - 1.0):
					var at := Vector3(p.x, -1.5 + k * 1.0, p.y)
					BiomeSky.add_gear(self, at, radius, PI * 0.5, 0.18 * (1.0 if k == 0 else -1.4))
					BiomeSky.add_steam(self, at + Vector3(2.0, -1.0, 1.0))
		Biome.Id.NIGHT:
			BiomeSky.add_stars(self, Vector3(c.x, 0.0, c.y), 320.0, 380, rng)
			BiomeSky.add_moon(self, Vector3(c.x + 170.0, 70.0, c.y - 30.0), 12.0)
		Biome.Id.GREENHOUSE:
			var frames := BiomeSky.surface()
			var white := Color("#f7f4ec")
			var y0 := -6.0
			var y1 := 9.0
			var south := float(r.rect.end.y) + HUB_CLEAR + 1.5
			var x0 := float(r.rect.position.x) - 2.0
			var x1 := float(r.rect.end.x) + 2.0
			var x := x0
			while x <= x1 + 0.01:
				var p := Vector2(x, south)
				if _clear_of(rects, p, HUB_CLEAR):
					BiomeSky.box(
						frames,
						Vector3(x, (y0 + y1) * 0.5, south),
						Vector3(0.4, y1 - y0, 0.4),
						white
					)
					footprints.append([Vector3(x, y0, south), 0.4])
				x += 4.0
			for y: float in [y1, y1 - 5.0]:
				BiomeSky.beam(frames, Vector3(x0, y, south), Vector3(x1, y, south), 0.3, white)
			_commit(frames, "GlassFrames", BiomeSky.land_material())


## 地方の下の浅い海（円）。中が明るい青緑、外へ水の色。
func _add_sea_disc(at: Vector3, radius: float) -> void:
	var st := BiomeSky.surface()
	var light := _style.water.lightened(0.4)
	var segments := 32
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var p0 := at + Vector3(cos(a0), 0.0, sin(a0)) * radius
		var p1 := at + Vector3(cos(a1), 0.0, sin(a1)) * radius
		var q0 := at + Vector3(cos(a0), 0.0, sin(a0)) * radius * 0.55
		var q1 := at + Vector3(cos(a1), 0.0, sin(a1)) * radius * 0.55
		BiomeSky.tri(st, at, q0, q1, light, light, light, Vector3.UP)
		BiomeSky.tri(st, q0, p0, p1, light, _style.below_color, _style.below_color, Vector3.UP)
		BiomeSky.tri(st, q0, p1, q1, light, _style.below_color, light, Vector3.UP)
	var view := _commit(st, "HubSea", BiomeSky.land_material())
	if view != null:
		var m := view.material_override as StandardMaterial3D
		m.roughness = 0.12
		m.metallic_specular = 0.9
	footprints.append([at, 0.0])


## 地形の箱の水平の長方形（広場の景色のすき間を測る）。
static func _terrain_rects(def: StageDef) -> Array:
	var result: Array = []
	for box: Array in def.terrain_boxes:
		var lo := box[0] as Vector3i
		var hi := box[1] as Vector3i
		result.append(Rect2(Vector2(lo.x, lo.z), Vector2(hi.x - lo.x + 1, hi.z - lo.z + 1)))
	return result


## p から gap より近い地形の列が無いか。
static func _clear_of(rects: Array, p: Vector2, gap: float) -> bool:
	for rect: Rect2 in rects:
		var dx := maxf(maxf(rect.position.x - p.x, p.x - rect.end.x), 0.0)
		var dz := maxf(maxf(rect.position.y - p.y, p.y - rect.end.y), 0.0)
		if Vector2(dx, dz).length() < gap:
			return false
	return true
