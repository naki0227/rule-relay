class_name MapIsland
extends Diorama
## ワールドの地図（WorldMap）の中の 3D の箱庭。そのワールドの地形・飾りの上に、ステージの台と願いを持つ動物が並び、
## 選んだ台まで旅人が歩く。見た目だけで、選ぶ・入る・開き方は WorldMap と CampaignPlan が決める。
## 画面の点（WorldMap.node_center）の真下の地面に台を置く（マウスの当たりは画面の丸のまま変えない）。

## 1 m が画面の何ピクセルか（札の中の座標）と、カメラが見下ろす角度
const PIXELS_PER_METER := 58.0
const PITCH := deg_to_rad(36.0)
const PAD_RADIUS := 0.6
## 旅人が台から台へ移る時間（秒。遠くても待たせない）
const WALK_TIME := 0.32
const LOCKED := Color("#b9b2a8")

## 台の上面の中心（ステージの順）
var pads: Array[Vector3] = []

var _size: Vector2
var _camera: Camera3D
var _traveler: Node3D
var _walk: RigAnimator
var _ring: MeshInstance3D
var _route: Array[Vector3] = []
var _step: float = 0.0
var _selected: int = -1
var _rng := RandomNumberGenerator.new()


## centers: 箱庭の絵の中での丸の中心（ピクセル）、size: 絵の大きさ。
func setup(
	entries: Array[WorldMap.Entry], centers: PackedVector2Array, size: Vector2, style: BiomeStyle
) -> void:
	_size = size
	_rng.seed = 20261222 + style.id
	_add_camera(style)
	for c in centers:
		pads.append(ground_at(c))
	var cells := _land()
	add_terrain(cells, style)
	_add_path(entries, style)
	for i in entries.size():
		_add_pad(i, entries[i], style)
	_add_decor(cells, style)
	_add_traveler()


## 絵の中の点の真下の地面（y = 0）の場所。
func ground_at(point: Vector2) -> Vector3:
	var off := (point - _size * 0.5) / PIXELS_PER_METER
	return Vector3(off.x, 0.0, off.y / sin(PITCH))


## 選んだ台へ旅人を歩かせる。instant なら（地図を開いたとき）すぐそこに立たせる。
func select(index: int, instant: bool = false) -> void:
	if index < 0 or index >= pads.size() or index == _selected:
		return
	var from := _selected
	_selected = index
	_ring.position = pads[index] + Vector3.UP * 0.16
	_route.clear()
	_step = 0.0
	if instant or from < 0:
		_traveler.position = stand(index)
		return
	_route.append(_traveler.position)
	var direction := signi(index - from)
	for i in range(from + direction, index + direction, direction):
		_route.append(stand(i))


## 旅人が立つ場所（台の上）。
func stand(index: int) -> Vector3:
	return pads[index] + Vector3.UP * 0.14


func _process(delta: float) -> void:
	if _traveler == null:
		return
	_ring.scale = Vector3.ONE * (1.0 + 0.03 * sin(Time.get_ticks_msec() * 0.005))
	if _route.size() < 2:
		_walk.play(RigAnimator.IDLE)
		_traveler.rotation.y = lerp_angle(_traveler.rotation.y, PI, minf(1.0, delta * 9.0))
		return
	_step += delta / WALK_TIME * (_route.size() - 1)
	var leg := mini(int(_step), _route.size() - 2)
	var from := _route[leg]
	var to := _route[leg + 1]
	_traveler.position = from.lerp(to, clampf(_step - leg, 0.0, 1.0))
	_traveler.rotation.y = lerp_angle(
		_traveler.rotation.y, atan2(from.x - to.x, from.z - to.z), minf(1.0, delta * 20.0)
	)
	_walk.play(RigAnimator.WALK, 1.6)
	if _step >= _route.size() - 1:
		_traveler.position = to
		_route.clear()


# --- 組み立て --------------------------------------------------------------------


func _add_camera(style: BiomeStyle) -> void:
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = _size.y / PIXELS_PER_METER
	_camera.position = Vector3(0.0, sin(PITCH), cos(PITCH)) * 30.0
	_camera.rotation.x = -PITCH
	_camera.far = 80.0
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = style.ambient
	env.ambient_light_energy = 0.62
	_camera.environment = env
	add_child(_camera)
	add_sun(style.sun_color, 1.1, Vector3(-50.0, -34.0, 0.0))


## 道が全部のる細長い浮き島。後ろに 1〜2 段の丘を足し、縁は入り組ませる。
func _land() -> Dictionary:
	var half := int(_size.x * 0.5 / PIXELS_PER_METER) - 1
	var cells := {}
	for x in range(-half, half + 1):
		var wave := sin(x * 0.7 + 0.6) * 0.8 + sin(x * 1.9) * 0.5
		var taper := 1 if absi(x) >= half else 0
		for z in range(-4 + roundi(wave * 0.5) + taper, 4 + roundi(wave * 0.6) - taper * 2):
			cells[Vector3i(x, -1, z)] = "grass"
		var hill := sin(x * 0.55 + 1.2) + 0.4 * sin(x * 1.3)
		if hill > 0.1 and taper == 0:
			for z in range(-4 + roundi(wave * 0.5), -2):
				if _is_free(Vector3(x + 0.5, 0.0, z + 0.5), 1.7):
					cells[Vector3i(x, 0, z)] = "grass"
	return cells


static func _height(model: String) -> float:
	var top := 0.0
	for part: Array in ModelLibrary.parts(model):
		top = maxf(top, ((part[1] as Transform3D) * (part[0] as Mesh).get_aabb()).end.y)
	return top


## 絵の上の端より上に出るか。
func _above_picture(at: Vector3) -> bool:
	var up := at.y * cos(PITCH) - at.z * sin(PITCH)
	return up * PIXELS_PER_METER > _size.y * 0.5 - 4.0


func _is_free(at: Vector3, gap: float) -> bool:
	for i in pads.size():
		if pads[i].distance_to(at) < gap:
			return false
		if i > 0:
			var near := Geometry3D.get_closest_point_to_segment(at, pads[i - 1], pads[i])
			if near.distance_to(at) < gap * 0.6:
				return false
	return true


## 台と台をつなぐ飛び石（とじている先は灰色）。
func _add_path(entries: Array[WorldMap.Entry], style: BiomeStyle) -> void:
	# 雪・雲・砂浜の白い地面では、生成りの石が見えないので深緑にする
	var bright := style.top_light.get_luminance() > 0.8
	var stone_color := UiTheme.PINE_LIGHT if bright else UiTheme.CREAM
	var stone := CylinderMesh.new()
	stone.top_radius = 0.13
	stone.bottom_radius = 0.17
	stone.height = 0.1
	stone.radial_segments = 14
	for open: bool in [true, false]:
		var places: Array[Transform3D] = []
		for i in range(1, pads.size()):
			if entries[i].open != open:
				continue
			var gap := pads[i].distance_to(pads[i - 1]) - PAD_RADIUS * 2.0
			var count := maxi(1, int(gap / 0.42))
			var along := (pads[i] - pads[i - 1]).normalized()
			for k in count:
				var at := pads[i - 1] + along * (PAD_RADIUS + gap * (k + 0.5) / count)
				places.append(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.04))
		if places.is_empty():
			continue
		var view := MultiMeshInstance3D.new()
		view.multimesh = MultiMesh.new()
		view.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		view.multimesh.mesh = stone
		view.multimesh.instance_count = places.size()
		for k in places.size():
			view.multimesh.set_instance_transform(k, places[k])
		view.material_override = _paint(stone_color if open else LOCKED)
		add_child(view)


func _add_pad(i: int, e: WorldMap.Entry, style: BiomeStyle) -> void:
	var top := UiTheme.CREAM
	if e.cleared:
		top = Color("#8cc071")
	elif not e.open:
		top = LOCKED
	_disc(pads[i] + Vector3.UP * 0.04, PAD_RADIUS + 0.09, 0.1, top.darkened(0.32))
	_disc(pads[i] + Vector3.UP * 0.09, PAD_RADIUS, 0.12, top)
	if not e.open:
		return
	# 願いを持つ動物。台のななめ後ろで待ち、クリアしたあとは喜んでいる
	var kind := String(WorldCast.MODELS.get(e.species, "critter_bunny"))
	var animal := place(kind, pads[i] + Vector3(0.98, 0.0, -0.5), 1.3, PI - 0.35)
	WorldCast.dress(animal, kind, style.id)
	animal.set_meta(&"rig", RigAnimator.new(animal))
	(animal.get_meta(&"rig") as RigAnimator).play(
		RigAnimator.HAPPY if e.cleared else RigAnimator.IDLE
	)


## 台と道をよけて、そのワールドの木や岩を奥に、草花を手前に置く。
func _add_decor(cells: Dictionary, style: BiomeStyle) -> void:
	var placed: Array[Vector3] = []
	var boats := 0
	for cell: Vector3i in cells:
		if cells.has(cell + Vector3i.UP):
			continue
		var at := Vector3(cell) + Vector3(0.5, 1.0, 0.5)
		var edge := not cells.has(cell + Vector3i.BACK) or not cells.has(cell + Vector3i.FORWARD)
		var back := cell.z <= -2
		var gap := 1.9 if back else 1.0
		if not _is_free(Vector3(at.x, 0.0, at.z), 1.55 if back else 1.0):
			continue
		if placed.any(func(p: Vector3) -> bool: return p.distance_to(at) < gap):
			continue
		if _rng.randf() > (0.75 if back else 0.4) or (edge and not back and _rng.randf() < 0.5):
			continue
		var models := (
			BiomeDecor.solid_models(style.id) if back else BiomeDecor.clutter_models(style.id)
		)
		var model := String(models[_rng.randi() % models.size()])
		if model == "decor_boat":
			model = String(models[0]) if boats > 0 else model  # 大きな舟は 1 そうまで
			boats += 1
		var factor := _rng.randf_range(0.62, 0.8) if back else _rng.randf_range(0.9, 1.25)
		var height := _height(model) * factor
		if back and _above_picture(at + Vector3.UP * height):
			continue  # 絵の上で切れる
		place(model, at, factor, _rng.randf() * TAU if not back else _rng.randf_range(-0.4, 0.4))
		placed.append(at)


func _add_traveler() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = PAD_RADIUS + 0.02
	torus.outer_radius = PAD_RADIUS + 0.14
	torus.rings = 40
	torus.ring_segments = 10
	_ring = MeshInstance3D.new()
	_ring.name = "Ring"
	_ring.mesh = torus
	_ring.material_override = _paint(UiTheme.SUN, true)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_traveler = place("traveler", Vector3.ZERO, 1.05, PI)
	_traveler.name = "Traveler"
	ArtPalette.tint_player(_traveler, RuleLedger.PLAYER_ID)
	_walk = RigAnimator.new(_traveler)


func _disc(at: Vector3, radius: float, height: float, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius + 0.03
	mesh.height = height
	mesh.radial_segments = 40
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = _paint(color)
	view.position = at
	add_child(view)


static func _paint(color: Color, bright: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	if bright:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
