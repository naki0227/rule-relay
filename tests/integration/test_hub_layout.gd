extends TestCase
## 広場の置き場所と当たり判定と文字（docs/adr/0025・0027。2026-12-02 本人「こういうのじゃま。無駄に当たり判定も
## ないしちゃんとした置き場ないのにやめてほしい」「町みたいにしてくれたらいいのに」）。
## - 置物・建物は洞くつの口とその前・戻る場所・道・ほかの置物と重ならない（HubClearance と別の、ゆるめの数で測る）
## - 足もとの小物以外の置物は、形に合った当たり判定を持つ
## - どの進み具合でも、開いている地方の洞くつ（口の奥の地図が開く箱）と秘密の入口へ歩いて行け、閉じた本編の地方の
##   洞くつへは行けない（0.5 m の格子で道を探す）
## - 洞くつの立て札・道の立て札の文字は重ならない
## 歩いて行けることの物理での確かめは test_hub_walks.gd、洞くつの形は test_hub_caves.gd。

## 測るときのすき間（置くときの HubClearance より少しゆるい）
const MOUTH_CLEAR := 1.5
const SPOT_CLEAR := 0.5
const PATH_CLEAR := 1.3
const PROP_GAP := 0.8
## 道を探す格子の幅と、人の体の半径
const STEP := 0.5
const BODY := 0.3

var _nodes: Array[Node] = []


func after_each() -> void:
	for node in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes.clear()
	await tree.process_frame


## 製品版の初め・途中（W1 と W2 の半分）・全部クリア（試遊の版）・全部クリアして秘密の入口も全部見つけた（製品版）。
func _states() -> Array[OverworldState]:
	var mid := PackedStringArray()
	for s in CampaignPlan.built_slots(CampaignPlan.world("w1")):
		mid.append(s.stage_id)
	for s: CampaignPlan.Slot in CampaignPlan.built_slots(CampaignPlan.world("w2")).slice(0, 3):
		mid.append(s.stage_id)
	var everything := OverworldState.everything(true)
	var found := OverworldState.of(
		everything.cleared, false, false, false, PackedStringArray(OptionalWorldPlan.IDS)
	)
	return [
		OverworldState.first_visit(), OverworldState.of(mid, false, false, false), everything, found
	]


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


# --- 置き場所 ---------------------------------------------------------------------


func test_props_and_buildings_keep_clear_of_caves_spots_paths_and_each_other() -> void:
	var paths := HubPlan.paths()
	for state in _states():
		var def := Overworld.build(state)
		var layout := def.overworld
		assert_eq(layout.rejected, PackedStringArray(), "every fixed prop found its place")
		var solids: Array = []  # [中心, 半径, 名前, 高さ]
		for p in layout.props:
			if HubProps.is_solid(p.model):
				solids.append(
					[_flat(p.position), HubProps.footprint(p.model, p.scale), p.model, p.position.y]
				)
		for s in layout.signs:
			solids.append([_flat(s.position), HubProps.footprint("hub_lamp"), "sign", s.position.y])
		for solid: Array in solids:
			var at := solid[0] as Vector2
			var r := float(solid[1])
			var what := "%s at %s" % [solid[2], at]
			for cave in layout.caves:
				if float(solid[3]) >= cave.position.y + HubPlan.MOUTH_HEIGHT:
					continue  # 山の上（口の天井より上）の飾り
				var face := _flat(cave.position)
				var ahead := Basis(Vector3.UP, cave.facing) * Vector3.FORWARD
				var flat := Vector2(ahead.x, ahead.z)
				var back := face - flat * float(HubPlan.MOUTH_DEPTH)
				var front := face + flat * 3.5
				var near := Geometry2D.get_closest_point_to_segment(at, back, front)
				assert_gt(
					at.distance_to(near),
					r + MOUTH_CLEAR,
					"%s blocks the %s cave" % [what, cave.world_id]
				)
				for spot in cave.returns:
					assert_gt(
						at.distance_to(_flat(spot)), r + SPOT_CLEAR, "%s on a return spot" % what
					)
			for spawn in def.spawn_points:
				assert_gt(at.distance_to(_flat(spawn)), r + SPOT_CLEAR, "%s on the spawn" % what)
			for path in paths:
				for i in range(1, path.size()):
					var near := Geometry2D.get_closest_point_to_segment(at, path[i - 1], path[i])
					assert_gt(at.distance_to(near), r + PATH_CLEAR, "%s on a path" % what)
			for other: Array in solids:
				if other != solid:
					var gap := at.distance_to(other[0] as Vector2) - r - float(other[1])
					assert_gt(gap, PROP_GAP, "%s overlaps %s" % [what, other[2]])


## 建物は区画にだけ建つ（本編のワールドの区画は町、寄り道の 2 つは庭）。町には最初から噴水・家・店先がある。
## 住む生き物は区画の前の庭で暮らし（本編のワールドの生き物は町へ越してくる）、建物と洞くつの口から離れている。
func test_the_town_grows_on_its_plots() -> void:
	var first := Overworld.build(OverworldState.first_visit())
	assert_eq(first.overworld.buildings().size(), 0, "no plot is built on the first visit")
	var town := first.overworld.props.filter(
		func(p: OverworldLayout.PropSpec) -> bool: return p.model.begins_with("ow_")
	)
	assert_eq(town.size(), HubPlan.TOWN.size(), "the town stands from the start")
	for p: OverworldLayout.PropSpec in town:
		assert_eq(OverworldLayout.region_of(p.position), "w1", "%s is in the town" % p.model)
	assert_eq(OverworldLayout.region_of(Overworld.SPAWN_CENTER), "w1", "spawn in the town")
	var fountain := _flat(HubPlan.town()[0][1] as Vector3)
	assert_lt(_flat(Overworld.SPAWN_CENTER).distance_to(fountain), 8.0, "spawn on the plaza")
	var def := Overworld.build(OverworldState.everything(true))
	var plots: Array[Vector2] = []
	for entry: Array in HubPlan.all_plots():
		plots.append(_flat((entry[2] as Array)[0] as Vector3))
	var buildings := def.overworld.buildings()
	assert_eq(buildings.size(), plots.size(), "every plot is built when everything is cleared")
	var in_town := 0
	for b in buildings:
		assert_true(plots.has(_flat(b.position)), "%s at %s is on a plot" % [b.model, b.position])
		in_town += 1 if OverworldLayout.region_of(b.position) == "w1" else 0
	assert_eq(in_town, CampaignPlan.main_worlds().size(), "one building per main world in the town")
	var in_town_residents := 0
	for resident in def.overworld.residents:
		var home := _flat(resident.home)
		in_town_residents += 1 if OverworldLayout.region_of(resident.home) == "w1" else 0
		for b in def.overworld.props:
			if HubProps.is_solid(b.model) and b.model.begins_with("ow_"):
				var room := HubProps.footprint(b.model) + OverworldResident.WANDER_RADIUS * 0.5
				assert_gt(home.distance_to(_flat(b.position)), room, "%s home" % resident.stage_id)
		for c in def.overworld.caves:
			var room := MOUTH_CLEAR + OverworldResident.WANDER_RADIUS
			assert_gt(home.distance_to(_flat(c.position)), room, "%s by a cave" % resident.stage_id)
	assert_gt(in_town_residents, 40, "the rescued animals of the main worlds move into the town")


## 洞くつはワールドごとに 1 つ、その地方の地面に口を開ける（region_of）。ポータルの門は無い。
func test_one_cave_per_world_inside_its_region() -> void:
	var def := Overworld.build(OverworldState.everything(true))
	assert_eq(def.overworld.caves.size(), CampaignPlan.worlds().size(), "one cave per world")
	for c in def.overworld.caves:
		assert_eq(OverworldLayout.region_of(c.position), c.world_id, c.world_id)
	var dressing := _hub(OverworldState.everything(true))
	await tree.process_frame
	assert_eq(dressing.find_children("Portal_*", "", true, false).size(), 0, "no portal arches")
	assert_eq(
		dressing.find_children("Cave_*", "CaveMouth", true, false).size(),
		CampaignPlan.worlds().size(),
		"a cave mouth per world"
	)


func test_region_of_names_the_world_under_a_position() -> void:
	assert_eq(OverworldLayout.region_of(Overworld.SPAWN_CENTER), "w1")
	assert_eq(OverworldLayout.region_of(Overworld.BELL_AT), "w1")
	assert_eq(OverworldLayout.region_of(Vector3(25.5, 0.0, 5.5)), "", "the bridge to W2")
	assert_eq(OverworldLayout.region_of(Vector3(25.5, 0.0, -18.5)), "o1", "the bell yard")
	assert_eq(OverworldLayout.region_of(Vector3(-24.5, 0.0, 24.5)), "o3", "the ban yard")
	assert_eq(OverworldLayout.region_of(Vector3(72.5, 0.0, -38.5)), "w3", "the launch beach")
	assert_eq(OverworldLayout.region_of(Vector3(77.5, 0.0, -38.5)), "", "the sky gap")
	assert_eq(OverworldLayout.region_of(Vector3(85.5, 0.0, -37.5)), "o2")
	assert_eq(OverworldLayout.region_of(Vector3(2.5, 4.0, -40.5)), "w6")


# --- 当たり判定 -------------------------------------------------------------------


func _hub(state: OverworldState) -> StageWorld:
	var world := StageWorld.new()
	world.setup(Overworld.build(state))
	_nodes.append(world)
	tree.root.add_child(world)
	return world


## その点にある置物の当たり判定の名前（無ければ ""）。
static func _shape_at(world: StageWorld, point: Vector3) -> String:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = point
	query.collision_mask = Tuning.LAYER_TERRAIN
	for hit: Dictionary in world.get_world_3d().direct_space_state.intersect_point(query, 8):
		var body := hit["collider"] as StaticBody3D
		if body != null and body.name == "PropCollision":
			return OverworldDressing.shape_label(body, int(hit["shape"]))
	return ""


func test_every_visible_prop_but_ground_clutter_has_collision_that_matches_it() -> void:
	var world := _hub(OverworldState.everything(true))
	await tree.physics_frame
	await tree.physics_frame
	var props := world.def.overworld.props
	var solid := 0
	for i in props.size():
		var p := props[i]
		var label := _shape_at(world, p.position + Vector3(0.0, 0.3, 0.0))
		if HubProps.is_clutter(p.model):
			assert_eq(label, "", "%s has no collision" % p.model)
			continue
		assert_true(HubProps.is_solid(p.model), "%s is either clutter or solid" % p.model)
		assert_eq(label, "Prop_%d" % i, "%s at %s has collision" % [p.model, p.position])
		var reach := HubProps.footprint(p.model, p.scale) + 0.35
		for side: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
			var outside := p.position + side * reach + Vector3(0.0, 0.3, 0.0)
			assert_ne(
				_shape_at(world, outside), "Prop_%d" % i, "%s: no bigger than it is" % p.model
			)
		solid += 1
	assert_gt(solid, 30, "trees and buildings")
	for i in world.def.overworld.signs.size():
		var post := world.def.overworld.signs[i].position + Vector3(0.0, 0.5, 0.0)
		assert_eq(_shape_at(world, post), "Sign_%d" % i, "sign post %d" % i)


## 箱の当たり判定は、モデルの大きさ（横と奥行き）とほぼ同じ。
func test_collision_boxes_match_the_models() -> void:
	for model: String in HubProps.SHAPES:
		var entry := HubProps.SHAPES[model]
		var root := ModelLibrary.instantiate(model)
		var box := AABB()
		var first := true
		for node in root.find_children("*", "MeshInstance3D", true, false):
			if node.name == "Sails":
				continue  # 頭より上へ張り出して回る羽根。箱に入れると見えない壁になる
			var b := _local_aabb(root, node as MeshInstance3D)
			box = b if first else box.merge(b)
			first = false
		root.free()
		var size := entry[1] as Vector3
		if String(entry[0]) == "box":
			assert_almost(size.x, box.size.x, 0.2, "%s width" % model)
			assert_almost(size.z, box.size.z, 0.25, "%s depth" % model)
		else:
			assert_lt(size.x, maxf(box.size.x, box.size.z) * 0.5 + 0.05, "%s radius" % model)
		assert_lt(size.y, box.size.y + 0.05, "%s height" % model)


static func _local_aabb(root: Node3D, mesh: MeshInstance3D) -> AABB:
	var t := Transform3D.IDENTITY
	var walk: Node = mesh
	while walk != root and walk is Node3D:
		t = (walk as Node3D).transform * t
		walk = walk.get_parent()
	return t * mesh.mesh.get_aabb()


# --- 歩いて行けるか（格子で道を探す） ------------------------------------------------


## 地形の列の上面（地図の箱から。壁・岩は高い上面になる。門・扉の上のまぐさのように、地面から離れて浮いた箱は
## 通り抜けられるので数えない）。
static func _tops(def: StageDef) -> Dictionary:
	var stacks := {}
	for box: Array in def.terrain_boxes:
		var lo := box[0] as Vector3i
		var hi := box[1] as Vector3i
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var key := Vector2i(x, z)
				if not stacks.has(key):
					stacks[key] = []
				(stacks[key] as Array).append(Vector2i(lo.y, hi.y))
	var tops := {}
	for key: Vector2i in stacks:
		var spans := stacks[key] as Array
		spans.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)
		var top := -100
		for span: Vector2i in spans:
			if top == -100 or span.x <= top:
				top = maxi(top, span.y + 1)
		tops[key] = top
	return tops


## 当たり判定のある形（置物・立て札の柱）を、人の体の半径だけ広げて、平らな形にする。
static func _obstacles(def: StageDef) -> Array:
	var result: Array = []  # [逆変換, 半分の大きさ（x, z）か半径（円柱は y = -1）]
	var specs: Array = def.overworld.props.duplicate()
	for s in def.overworld.signs:
		specs.append(OverworldLayout.PropSpec.new("hub_lamp", s.position, 0.0))
	for spec: OverworldLayout.PropSpec in specs:
		var found := HubProps.collision(spec)
		if found.is_empty():
			continue
		var shape := found[0] as Shape3D
		var place := found[1] as Transform3D
		if shape is BoxShape3D:
			var size := (shape as BoxShape3D).size
			result.append([place.affine_inverse(), Vector2(size.x, size.z) * 0.5])
		else:
			result.append(
				[place.affine_inverse(), Vector2((shape as CylinderShape3D).radius, -1.0)]
			)
	return result


static func _blocked(obstacles: Array, at: Vector3) -> bool:
	for o: Array in obstacles:
		var local := (o[0] as Transform3D) * at
		var size := o[1] as Vector2
		if absf(local.y) > 3.0:
			continue  # 高さの違う置物（洞くつの山の上の飾り）
		if size.y < 0.0:
			if Vector2(local.x, local.z).length() < size.x + BODY:
				return true
		elif absf(local.x) < size.x + BODY and absf(local.z) < size.y + BODY:
			return true
	return false


## 出現地点から歩いて行ける格子の点（キー: 格子の番号 → 上面の高さ）。段は 1 まで上がれて、下りはいくらでも。
## 仕掛けのブロック（扉・門・窪みの台）は解いたものとして通れる。extra は谷を跳ぶ特別なつながり
## （[から, へ] の格子の番号）。
static func _reachable(def: StageDef, extra: Dictionary = {}) -> Dictionary:
	var tops := _tops(def)
	var obstacles := _obstacles(def)
	var spawn := def.spawn_point(0)
	var start := _cell(spawn)
	var seen := {start: int(tops.get(Vector2i(floori(spawn.x), floori(spawn.z)), 0))}
	var queue: Array[Vector2i] = [start]
	var free_cache := {}
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		var h := int(seen[c])
		var nexts: Array = [
			c + Vector2i(1, 0), c + Vector2i(-1, 0), c + Vector2i(0, 1), c + Vector2i(0, -1)
		]
		if extra.has(c):
			nexts.append(extra[c])
		for n: Vector2i in nexts:
			if seen.has(n):
				continue
			var point := _point(n)
			var column := Vector2i(floori(point.x), floori(point.z))
			if not tops.has(column):
				continue
			var nh := int(tops[column])
			if nh - h > 1:
				continue
			if not free_cache.has(n):
				free_cache[n] = not _blocked(obstacles, Vector3(point.x, float(nh), point.z))
			if not bool(free_cache[n]):
				continue
			seen[n] = nh
			queue.append(n)
	return seen


static func _cell(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / STEP), floori(at.z / STEP))


static func _point(cell: Vector2i) -> Vector3:
	return Vector3((cell.x + 0.5) * STEP, 0.0, (cell.y + 0.5) * STEP)


## O2 の小島へ跳ぶ浜の東の端から、幅 5 の空の向こうの小島の西の端へのつながり（跳んでから空中ダッシュ・ブーツ）。
static func _sky_jumps() -> Dictionary:
	var islet := HubPlan.region("o2").rect
	var beach := HubPlan.EXTRA_GROUND[1][1] as Rect2i
	var jumps := {}
	for z in range(beach.position.y, beach.end.y):
		for k in 2:
			var from := _cell(Vector3(beach.end.x - 0.25, 0.0, z + 0.25 + k * STEP))
			jumps[from] = _cell(Vector3(islet.position.x + 0.25, 0.0, z + 0.25 + k * STEP))
	return jumps


## 開いている地方の洞くつは、口の前・口の奥（地図が開く箱）・戻る場所まで歩いて行ける。閉じている本編の地方の
## 洞くつへは行けない（寄り道の庭・小島は、秘密の入口を見つける前でも仕掛けを解けば入れる）。
func test_every_open_cave_and_secret_is_reachable_and_closed_caves_are_not() -> void:
	for state in _states():
		var def := Overworld.build(state)
		var seen := _reachable(def, _sky_jumps() if state.is_region_open("w3") else {})
		for c in def.overworld.caves:
			var w := CampaignPlan.world(c.world_id)
			var reachable_region := (
				state.is_region_open(w.id) or (w.optional and _yard_open(state, w))
			)
			var inside := c.trigger.get_center()
			if not reachable_region:
				assert_false(seen.has(_cell(inside)), "%s is closed off" % c.world_id)
				continue
			assert_true(seen.has(_cell(inside)), "%s: walk into the cave" % c.world_id)
			var ahead := Basis(Vector3.UP, c.facing) * Vector3.FORWARD
			assert_true(seen.has(_cell(c.position + ahead * 2.0)), "%s front" % c.world_id)
			for spot in c.returns:
				assert_true(seen.has(_cell(spot)), "%s return spot %s" % [c.world_id, spot])
		for id in OptionalWorldPlan.IDS:
			if id == "o2" and not state.is_region_open("w3"):
				continue
			var area := HubPlan.secret_area(id)
			var inside := false
			for cell: Vector2i in seen:
				var point := _point(cell)
				point.y = area.position.y + 0.5
				if area.has_point(point):
					inside = true
					break
			assert_true(inside, "the %s secret entrance is reachable" % id)


static func _yard_open(state: OverworldState, w: CampaignPlan.World) -> bool:
	return w.id != "o2" or state.is_region_open("w3")


## O2 の小島は、浮島の浜から幅 5 の空の先（跳んで空中ダッシュ・ブーツで渡る難しさのまま）。ほかの所はもっと遠い。
func test_the_sky_islet_stays_across_a_five_wide_gap() -> void:
	var def := Overworld.build(OverworldState.everything(true))
	var tops := _tops(def)
	var islet := HubPlan.region("o2").rect
	var narrowest := 99
	for z in range(islet.position.y, islet.end.y):
		var gap := 0
		var x := islet.position.x - 1
		while x > islet.position.x - 30 and not tops.has(Vector2i(x, z)):
			gap += 1
			x -= 1
		narrowest = mini(narrowest, gap)
	assert_eq(narrowest, 5, "the narrowest sky gap to the islet")


# --- 立て札の文字 -------------------------------------------------------------------


## 洞くつの立て札は 1 つずつ（ワールドの名前と進み具合）。
func test_each_cave_has_one_sign_with_its_progress() -> void:
	var state := OverworldState.of(PackedStringArray([StageCatalog.INTRO_ID]), false, false, false)
	var def := Overworld.build(state)
	for c in def.overworld.caves:
		var signs := def.overworld.signs.filter(
			func(s: OverworldLayout.SignSpec) -> bool: return s.world_id == c.world_id
		)
		assert_eq(signs.size(), 1, "%s has one sign" % c.world_id)
		var sign := signs[0] as OverworldLayout.SignSpec
		assert_true(sign.text.begins_with("%s %d/%d" % [c.title, c.cleared, c.total]), sign.text)
		assert_lt(_flat(sign.position).distance_to(_flat(c.position)), 6.0, "beside the mouth")
	assert_eq(def.overworld.cave("w1").caption(), "はじまりの草原 1/6")
	assert_true(def.overworld.cave("w2").caption().contains("まだ開いていない"), "closed")


func test_hub_labels_never_pile_up() -> void:
	var world := _hub(OverworldState.everything(true))
	var labels := world.get_node("OverworldDressing/HubLabels") as HubLabels
	var cam := Camera3D.new()
	cam.fov = 70.0
	world.add_child(cam)
	cam.current = true
	await tree.process_frame
	var views: Array = []  # [目, 見る先]
	for c in world.def.overworld.caves:
		var spot := c.returns[0]
		var eye := CaveSpots.camera_point(spot, c.return_view_yaw)
		var look := Basis(Vector3.UP, c.return_view_yaw) * Vector3.FORWARD
		views.append([eye, spot + look * 6.0 + Vector3(0.0, 1.0, 0.0)])
		var r := HubPlan.region(c.world_id)
		var center := Vector3(r.plaza.x, r.height + 1.7, r.plaza.y)
		views.append([center, c.position + Vector3(0.0, 2.0, 0.0)])
	var spawn := world.def.spawn_point(0)
	views.append([spawn + Vector3(0.0, 2.5, 5.2), spawn + Vector3(0.0, 1.5, -6.0)])
	views.append([Vector3(14.0, 40.0, 50.0), Vector3(14.0, 0.0, -10.0)])
	var checked := 0
	for view: Array in views:
		cam.look_at_from_position(view[0] as Vector3, view[1] as Vector3)
		labels.update(cam)
		await tree.process_frame  # 文字を変えた看板の大きさを測り直す
		labels.update(cam)
		var rects: Array[Rect2] = []
		var all_labels: Array = labels.caves.values()
		all_labels.append_array(labels.signs)
		for label: KeyLabel3D in all_labels:
			if label.visible:
				var rect := HubLabels.screen_rect(cam, label)
				if rect.size != Vector2.ZERO:
					rects.append(rect)
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				assert_false(rects[i].intersects(rects[j]), "labels overlap from %s" % view[0])
		checked += rects.size()
	assert_gt(checked, 15, "labels were on screen to check")


## 町の石畳（TownPaving）は町の地面の上だけに敷き、飛び石どうしを重ねない（見た目だけで当たり判定は無い）。
func test_town_paving_stays_on_the_town_ground() -> void:
	var places := TownPaving.path_places()
	assert_gt(places.size(), 20, "the roads out of the plaza are paved")
	for i in places.size():
		var at := places[i].origin
		assert_eq(HubPlan.region_of(at), "w1", "paving on the town ground at %s" % at)
		for k in range(i + 1, places.size()):
			assert_gt(at.distance_to(places[k].origin), 1.2, "stones do not pile up at %s" % at)
