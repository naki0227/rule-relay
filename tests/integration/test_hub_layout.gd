extends TestCase
## 広場の置き場所と当たり判定と文字（docs/adr/0025。2026-12-02 本人「こういうのじゃま。無駄に当たり判定もないし
## ちゃんとした置き場ないのにやめてほしい」）。
## - 置物・建物は門・門の前・戻る場所・道・ほかの置物と重ならない（HubClearance と別の、ゆるめの数で測る）
## - 足もとの小物以外の置物は、形に合った当たり判定を持つ
## - どの進み具合でも、開いている地方のポータルと秘密の入口へ歩いて行ける（0.5 m の格子で道を探す）
## - 門の上の文字は重ならず、全部の文字が出るのは 1 つの門だけ
## 歩いて行けることの物理での確かめは test_hub_walks.gd。

## 測るときのすき間（置くときの HubClearance より少しゆるい）
const PORTAL_CLEAR := 1.3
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


func test_props_and_buildings_keep_clear_of_portals_spots_paths_and_each_other() -> void:
	var paths := HubPlan.paths()
	for state in _states():
		var def := Overworld.build(state)
		var layout := def.overworld
		assert_eq(layout.rejected, PackedStringArray(), "every fixed prop found its place")
		var solids: Array = []  # [中心, 半径, 名前]
		for p in layout.props:
			if HubProps.is_solid(p.model):
				solids.append([_flat(p.position), HubProps.footprint(p.model, p.scale), p.model])
		for s in layout.signs:
			solids.append([_flat(s.position), HubProps.footprint("hub_lamp"), "sign"])
		for solid: Array in solids:
			var at := solid[0] as Vector2
			var r := float(solid[1])
			var what := "%s at %s" % [solid[2], at]
			for portal in layout.portals:
				var gate := _flat(portal.position)
				assert_gt(
					at.distance_to(gate), r + PORTAL_CLEAR, "%s vs %s" % [what, portal.stage_id]
				)
				var ahead := Basis(Vector3.UP, portal.facing) * Vector3.FORWARD
				var front := gate + Vector2(ahead.x, ahead.z) * 3.5
				var near := Geometry2D.get_closest_point_to_segment(at, gate, front)
				assert_gt(at.distance_to(near), r + 1.0, "%s blocks the approach" % what)
				for spot in portal.returns:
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


## 建物は地方の建物の区画にだけ建ち、ポータルのすき間には建たない。住む生き物は区画の前の庭で暮らす。
func test_buildings_stand_only_on_their_plots() -> void:
	var def := Overworld.build(OverworldState.everything(true))
	var plots: Array[Vector2] = []
	for r in HubPlan.regions():
		for plot: Array in HubPlan.plots(r.id):
			plots.append(_flat(plot[0] as Vector3))
	var buildings := def.overworld.buildings()
	assert_gt(buildings.size(), 10, "a developed hub has buildings")
	assert_lt(buildings.size(), CampaignPlan.slots().size() / 2, "but not one per stage")
	for b in buildings:
		assert_true(plots.has(_flat(b.position)), "%s at %s is on a plot" % [b.model, b.position])
	for resident in def.overworld.residents:
		var home := _flat(resident.home)
		for b in buildings:
			var room := HubProps.footprint(b.model) + OverworldResident.WANDER_RADIUS
			assert_gt(home.distance_to(_flat(b.position)), room, "%s home" % resident.stage_id)
		for p in def.overworld.portals:
			var room := PORTAL_CLEAR + OverworldResident.WANDER_RADIUS
			assert_gt(
				home.distance_to(_flat(p.position)), room, "%s by a portal" % resident.stage_id
			)


## ポータルは地方ごとに弧に並び、となりと 6 m 以上あく。どの門もその地方の地面に立つ（region_of）。
func test_portals_stand_in_spaced_arcs_inside_their_regions() -> void:
	var def := Overworld.build(OverworldState.everything(true))
	for p in def.overworld.portals:
		var slot := CampaignPlan.slot(p.stage_id)
		assert_eq(OverworldLayout.region_of(p.position), slot.world_id, "%s region" % p.stage_id)
		for q in def.overworld.portals:
			if q != p:
				assert_gt(
					p.position.distance_to(q.position), 6.0, "%s vs %s" % [p.stage_id, q.stage_id]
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
	for p in world.def.overworld.portals:
		var turn := Basis(Vector3.UP, p.facing - PI)
		var pillar := (
			p.position + turn * Vector3(OverworldPortal.PILLAR_X, 1.0, OverworldPortal.PILLAR_Z)
		)
		assert_eq(_shape_at(world, pillar), "Pillar_%s" % p.stage_id, "%s pillar" % p.stage_id)
		assert_eq(_shape_at(world, p.position + Vector3(0.0, 1.0, 0.0)), "", "walk into the arch")


## 箱の当たり判定は、モデルの大きさ（横と奥行き）とほぼ同じ。
func test_collision_boxes_match_the_models() -> void:
	for model: String in HubProps.SHAPES:
		var entry := HubProps.SHAPES[model]
		var root := ModelLibrary.instantiate(model)
		var box := AABB()
		var first := true
		for node in root.find_children("*", "MeshInstance3D", true, false):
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


## 当たり判定のある形（置物・立て札・ポータルの柱）を、人の体の半径だけ広げて、平らな形にする。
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
	for p in def.overworld.portals:
		var turn := Basis(Vector3.UP, p.facing - PI)
		for side: float in [-1.0, 1.0]:
			var local := Vector3(side * OverworldPortal.PILLAR_X, 0.0, OverworldPortal.PILLAR_Z)
			var place := Transform3D(turn, p.position + turn * local)
			var half := Vector2(OverworldPortal.PILLAR_SIZE.x, OverworldPortal.PILLAR_SIZE.z) * 0.5
			result.append([place.affine_inverse(), half])
	return result


static func _blocked(obstacles: Array, at: Vector3) -> bool:
	for o: Array in obstacles:
		var local := (o[0] as Transform3D) * at
		var size := o[1] as Vector2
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


func test_every_portal_and_secret_is_reachable_in_every_campaign_state() -> void:
	for state in _states():
		var def := Overworld.build(state)
		var seen := _reachable(def, _sky_jumps() if state.is_region_open("w3") else {})
		for p in def.overworld.portals:
			var slot := CampaignPlan.slot(p.stage_id)
			var w := CampaignPlan.world(slot.world_id)
			var reachable_region := (
				state.is_region_open(w.id) or (w.optional and _yard_open(state, w))
			)
			if not reachable_region:
				continue
			assert_true(seen.has(_cell(p.position)), "%s is reachable" % p.stage_id)
			var ahead := Basis(Vector3.UP, p.facing) * Vector3.FORWARD
			assert_true(seen.has(_cell(p.position + ahead * 2.0)), "%s front" % p.stage_id)
			for spot in p.returns:
				assert_true(seen.has(_cell(spot)), "%s return spot %s" % [p.stage_id, spot])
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


# --- 門の上の文字 -------------------------------------------------------------------


func test_portal_labels_never_pile_up() -> void:
	var world := _hub(OverworldState.everything(true))
	var labels := world.get_node("OverworldDressing/PortalLabels") as PortalLabels
	var cam := Camera3D.new()
	cam.fov = 70.0
	world.add_child(cam)
	cam.current = true
	await tree.process_frame
	var views: Array = []  # [目, 見る先, 自分の位置]
	for p in world.def.overworld.portals:
		var spot := p.returns[0]
		var eye := PortalSpots.camera_point(spot, p.return_view_yaw)
		var look := Basis(Vector3.UP, p.return_view_yaw) * Vector3.FORWARD
		views.append([eye, spot + look * 6.0 + Vector3(0.0, 1.0, 0.0), spot])
	for r in HubPlan.regions():
		var center := Vector3(r.plaza.x, r.height + 1.7, r.plaza.y)
		for s in CampaignPlan.world(r.id).slots:
			views.append([center, s.portal + Vector3(0.0, 2.0, 0.0), center])
	var spawn := world.def.spawn_point(0)
	views.append([spawn + Vector3(0.0, 2.5, 5.2), spawn + Vector3(0.0, 1.5, -6.0), spawn])
	var checked := 0
	for view: Array in views:
		cam.look_at_from_position(view[0] as Vector3, view[1] as Vector3)
		labels.update(cam, view[2] as Vector3)
		await tree.process_frame  # 文字を変えた看板の大きさを測り直す
		labels.update(cam, view[2] as Vector3)
		var rects: Array[Rect2] = []
		var full := 0
		for portal in labels.portals:
			if not portal.label.visible:
				continue
			if portal.label_mode == OverworldPortal.LabelMode.FULL:
				full += 1
			var rect := PortalLabels.screen_rect(cam, portal.label)
			if rect.size != Vector2.ZERO:
				rects.append(rect)
		for sign in labels.signs:
			if sign.visible:
				var rect := PortalLabels.screen_rect(cam, sign)
				if rect.size != Vector2.ZERO:
					rects.append(rect)
		assert_lt(full, 2, "at most one full label from %s" % view[0])
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				assert_false(rects[i].intersects(rects[j]), "labels overlap from %s" % view[0])
		checked += rects.size()
	assert_gt(checked, 50, "labels were on screen to check")


## 近い門・狙った門が全部の文字、ほかは番号だけ。
func test_the_near_or_aimed_portal_gets_the_full_label() -> void:
	var positions := PackedVector3Array([Vector3(0, 0, 0), Vector3(8, 0, 0), Vector3(16, 0, 0)])
	var eye := Vector3(8.0, 1.7, 10.0)
	assert_eq(PortalLabels.choose_focus(positions, Vector3(7.0, 0, 3.0), eye, Vector3.FORWARD), 1)
	var aim := (positions[2] + Vector3(0.0, 1.5, 0.0) - eye).normalized()
	assert_eq(PortalLabels.choose_focus(positions, Vector3(8.0, 0, 10.0), eye, aim), 2, "aimed")
	assert_eq(
		PortalLabels.choose_focus(positions, Vector3(8.0, 0, 10.0), eye, Vector3.BACK), -1, "none"
	)
	var portal := OverworldPortal.new()
	portal.spec = OverworldLayout.PortalSpec.new()
	portal.spec.label = "1-3"
	portal.spec.title = "持ち上げ台の段々"
	portal.spec.open = true
	assert_eq(portal.short_caption(), "1-3")
	assert_true(portal.caption().contains("持ち上げ台の段々"))
	portal.free()
