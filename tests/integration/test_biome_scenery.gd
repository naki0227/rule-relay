extends TestCase
## ワールドごとのまわりの景色・空気・水（BiomeScenery・WorldLook・WaterVisual。docs/adr/0026）。
## 景色は見た目だけ: 当たり判定を 1 つも持たず、遊び場から離れていて、遊び場の中の小物は縁のセルの上だけ。
## 広場は人のいる地方の空・霧・光へ移る。

## 各ワールドから 1 つ（W6・O3 は水のあるステージ）と、大きいステージ
const STAGES: Array[String] = [
	"w1_push_path",
	"w2_echo_bells",
	"w3_dash_beach",
	"w4_nut_toss",
	"w5_first_signs",
	"w6_river_run",
	"w7_summit_6",
	"o1_1",
	"o2_1",
	"o3_2",
	"long_expedition",
]

var _nodes: Array[Node] = []


func after_each() -> void:
	for node in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes.clear()
	await tree.process_frame


func _world(def: StageDef) -> StageWorld:
	var world := StageWorld.new()
	world.setup(def)
	_nodes.append(world)
	tree.root.add_child(world)
	return world


static func _scenery(world: Node) -> BiomeScenery:
	return world.get_node_or_null(BiomeScenery.NODE_NAME) as BiomeScenery


func test_stage_scenery_is_visual_only_and_far_from_the_play_area() -> void:
	for stage_id in STAGES:
		var world := _world(StageCatalog.by_id(stage_id))
		await tree.process_frame
		var scenery := _scenery(world)
		assert_true(scenery != null, "%s has scenery" % stage_id)
		if scenery == null:
			continue
		assert_eq(
			scenery.find_children("*", "CollisionObject3D", true, false).size(),
			0,
			"%s: no bodies" % stage_id
		)
		assert_eq(
			scenery.find_children("*", "CollisionShape3D", true, false).size(),
			0,
			"%s: no shapes" % stage_id
		)
		var bounds := BiomeScenery.play_bounds(world.def)
		assert_gt(scenery.footprints.size(), 8, "%s: a ring of scenery" % stage_id)
		for entry: Array in scenery.footprints:
			var radius := float(entry[1])
			if radius <= 0.0:
				continue  # 空の飾り（虹）
			var gap := BiomeScenery.rect_distance(bounds, entry[0] as Vector3) - radius
			assert_gt(
				gap, BiomeScenery.CLEAR - 0.01, "%s: scenery at %s is far" % [stage_id, entry[0]]
			)
		var decor := scenery.get_node(BiomePlayDecor.NODE_NAME) as BiomePlayDecor
		assert_lt(decor.play_count, BiomePlayDecor.MAX + 1, "%s: light decor" % stage_id)
		world.free()
		_nodes.clear()


func test_play_decor_sits_on_free_edge_cells_and_hides_when_the_cell_is_lent() -> void:
	var world := _world(StageCatalog.by_id("w4_nut_toss"))
	await tree.process_frame
	var scenery := _scenery(world).get_node_or_null(BiomePlayDecor.NODE_NAME) as BiomePlayDecor
	assert_true(scenery != null and scenery.play_count > 0, "light decor on the play area")
	if scenery == null or scenery.play_count == 0:
		return
	assert_eq(scenery.shown_cells.size(), scenery.play_count, "every decor is on a cell")
	var cell: Vector3i = scenery.shown_cells.keys()[0]
	assert_true(scenery.shown_cells[cell], "shown at first")
	assert_true(world.terrain.has_cell(cell), "on a terrain cell %s" % cell)
	assert_false(world.terrain.has_cell(cell + Vector3i.UP), "nothing on top")
	for spawn in world.def.spawn_points:
		var top := Vector3(cell) + Vector3(0.5, 1.0, 0.5)
		assert_gt(spawn.distance_to(top), BiomePlayDecor.CLEAR - 0.8, "away from spawn")
	world.terrain.sandbox = true  # 旧地形の取り外し時の物理・表示の回帰試験
	TerrainPromotion.promote(world, cell)
	await tree.process_frame
	await tree.process_frame
	assert_false(scenery.shown_cells[cell], "hidden once the cell is lent and moves")


func test_stage_air_and_water_follow_the_world() -> void:
	var night := _world(StageCatalog.by_id("o2_1"))
	await tree.process_frame
	var look := WorldLook.of(night)
	assert_eq(look.sky_material.sky_top_color, Biome.style(Biome.Id.NIGHT).sky_top)
	assert_eq(look.target_style.id, Biome.Id.NIGHT)
	var garden := _world(StageCatalog.by_id("o3_2"))
	await tree.process_frame
	var water := garden.find_child("Water", false, false) as WaterVisual
	assert_true(water != null)
	assert_eq(water.water_color, Biome.style(Biome.Id.GREENHOUSE).water)
	var sea := _world(StageCatalog.by_id("w4_nut_toss"))
	await tree.process_frame
	assert_true(_scenery(sea).get_node_or_null("Sea") != null, "the sea islands sit in water")


func test_hub_scenery_keeps_clear_of_every_walkable_cell() -> void:
	var world := _world(Overworld.build(OverworldState.everything(true)))
	await tree.process_frame
	var scenery := _scenery(world)
	assert_true(scenery != null)
	assert_eq(scenery.find_children("*", "CollisionObject3D", true, false).size(), 0, "no bodies")
	var rects := BiomeScenery._terrain_rects(world.def)
	var checked := 0
	for entry: Array in scenery.footprints:
		var radius := float(entry[1])
		if radius <= 0.0:
			continue  # 島の下の海・空の虹
		var at := entry[0] as Vector3
		assert_true(
			BiomeScenery._clear_of(
				rects, Vector2(at.x, at.z), radius + BiomeScenery.HUB_CLEAR - 1.0
			),
			"hub scenery at %s keeps away from the ground" % at
		)
		checked += 1
	assert_gt(checked, 12, "every region gets scenery")


func test_hub_sky_moves_to_the_region_you_stand_in() -> void:
	var world := _world(Overworld.build(OverworldState.everything(true)))
	await tree.process_frame
	var look := WorldLook.of(world)
	assert_eq(look.target_style.id, Biome.Id.MEADOW, "the spawn is in the meadow")
	for region: String in ["w2", "o2", "w7", "w8"]:
		var r := HubPlan.region(region)
		world.player.global_position = Vector3(r.plaza.x, float(r.height) + 0.2, r.plaza.y)
		for i in 40:
			look._blend(0.25)
		var style := Biome.style_for_hub_world(region)
		assert_eq(look.target_style, style, "%s takes over" % region)
		var sky := look.sky_material.sky_top_color
		assert_lt(
			(
				Vector3(sky.r - style.sky_top.r, sky.g - style.sky_top.g, sky.b - style.sky_top.b)
				. length()
			),
			0.02,
			"%s sky" % region
		)
		assert_almost(
			look.environment.fog_density,
			style.fog_density * OverworldDressing.HUB_FOG_SCALE,
			0.0002,
			"%s keeps the hub's light fog" % region
		)


## 札の城の石積み・雪山の氷（HubLook.paint）は、セルの種類だけを変える: 同じ場所に同じ数のセル。
## 滑る氷を立てる面に出さず、火の山・雪山・空の頂の地形だけがステージと同じ岩の材質になる。
func test_hub_regions_wear_their_stage_look_without_moving_a_cell() -> void:
	var boxes := [
		[Vector3i(-60, -1, -53), Vector3i(20, 2, -53), "rock"],
		[Vector3i(-60, 3, -38), Vector3i(20, 3, -38), "grass"],
	]
	var before := {}
	var after := {}
	for pair: Array in [[boxes, before], [HubLook.paint(boxes), after]]:
		var seen: Dictionary = pair[1]
		for box: Array in pair[0]:
			for x in range(box[0].x, box[1].x + 1):
				for y in range(box[0].y, box[1].y + 1):
					var cell := Vector3i(x, y, box[0].z)
					assert_false(seen.has(cell), "no cell twice: %s" % cell)
					seen[cell] = box[2]
	assert_eq(after.size(), before.size(), "the same cells")
	var world := _world(Overworld.build(OverworldState.everything(true)))
	await tree.process_frame
	var kinds := {}
	for cell in world.terrain.cells:
		var kind := world.terrain.cells[cell]
		kinds[kind] = true
		if kind == "ice":
			assert_true(world.terrain.has_cell(cell + Vector3i.UP), "no ice to slip on: %s" % cell)
	for kind: String in ["brick", "slate", "ice"]:
		assert_true(kinds.has(kind), "%s is used" % kind)
	for r in HubPlan.regions():
		var at := Vector3i(floori(r.plaza.x), r.height - 1, floori(r.plaza.y))
		assert_eq(world.terrain.skin_lookup.call(at) != null, r.id in ["w6", "w7", "w8"], r.id)
	for landmark: String in ["HubCastle", "HubCrater", "HubSkyHarp"]:
		assert_true(_scenery(world).has_node(landmark), landmark)


func test_meadow_cascades_are_curved_and_vegetation_is_batched() -> void:
	var world := _world(StageCatalog.by_id("w1_push_path"))
	var sc := _scenery(world)
	var falls := sc.get_node("Waterfalls") as MeshInstance3D
	var banks := sc.get_node("Wildflowers") as MeshInstance3D
	assert_eq(banks.mesh.get_surface_count(), 1)
	var rows := {}
	var bounds := BiomeScenery.play_bounds(world.def)
	var arrays := falls.mesh.surface_get_arrays(0)
	var points := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var uv := arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array
	for i in points.size():
		rows[uv[i].y] = true
		assert_gt(BiomeScenery.rect_distance(bounds, points[i]), BiomeScenery.CLEAR)
	assert_gt(rows.size(), 10, "a curved sheet from the crest into the mist")
	var repeated := _world(StageCatalog.by_id("w1_push_path"))
	var other := _scenery(repeated).get_node("Wildflowers") as MeshInstance3D
	assert_eq(banks.mesh.get_aabb(), other.mesh.get_aabb(), "same banks for both clients")


## 抜いたブロックの跡。区画をまたいでも、上面3枚と側面2枚の入り隅は同じ頂点になる。
func test_inner_cliff_rim_meets_after_removing_a_cell() -> void:
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			var ctx := TerrainMesher.Context.new()
			var dx := Vector3i(x, 0, 0)
			var dz := Vector3i(0, 0, z)
			for cell: Vector3i in [Vector3i.ZERO, dx, dz, dx + dz]:
				ctx.cells[cell] = "grass"
			ctx.cells.erase(dx + dz)
			var top := TerrainMesher.Sink.new()
			TerrainMesher._add_face(ctx, ctx.cells, Vector3i.ZERO, Vector3i.UP, top)
			var corner := top.verts[0]
			var target := Vector3(1 if x > 0 else 0, 1, 1 if z > 0 else 0)
			for vertex in top.verts:
				if vertex.distance_to(target) < corner.distance_to(target):
					corner = vertex
			for edge: Vector3i in [dx, dz]:
				for normal: Vector3i in [Vector3i.UP, dx + dz - edge]:
					var face := TerrainMesher.Sink.new()
					TerrainMesher._add_face(ctx, ctx.cells, edge, normal, face)
					var nearest := INF
					for vertex in face.verts:
						nearest = minf(nearest, vertex.distance_to(corner))
					assert_lt(nearest, 0.00001, "shared rim at %s on %s" % [corner, normal])


## 全ステージの実際の初期配置を組み立てる。演出は遊び場の外、動物の役は各島の定義に従う。
func test_campaign_landmarks_and_companions() -> void:
	var seen := {}
	for region in CampaignPlan.worlds():
		var usual := WorldLandmark.NAMES[Biome.for_world(region.id)] as String
		assert_false(seen.has(usual), "distinct landmark for " + region.id)
		seen[usual] = true
		for slot in CampaignPlan.built_slots(region):
			var id := Biome.for_stage(slot.stage_id)
			var landmark := WorldLandmark.NAMES[id] as String
			var def := StageCatalog.by_id(slot.stage_id)
			var world := _world(def)
			var view := _scenery(world).get_node(landmark) as MeshInstance3D
			assert_ne(view, null, slot.stage_id)
			if view != null:
				var box := view.transform * view.get_aabb()
				var gap := BiomeScenery.play_bounds(def).position.z - box.end.z
				assert_gt(gap, BiomeScenery.CLEAR - 0.01, slot.stage_id)
			for role in def.creatures:
				var creature := world.creatures[world.entity_ids[role.key]] as Creature
				var model := creature.look
				assert_true(WorldCast.LABELS.has(model), slot.stage_id + " " + role.key)
				for species: String in ["bunny", "lamb", "mole"]:
					if role.key.split("_").has(species):
						assert_eq(model, WorldCast.MODELS[species], slot.stage_id)
				assert_eq(creature.display_name(), WorldCast.label(model, id))
				assert_true(creature._rig.has(RigAnimator.LOOK))
				assert_true(creature._rig.has(RigAnimator.HOP))
			world.free()
			_nodes.clear()
			await tree.process_frame
	assert_eq(seen.size(), Biome.WORLDS.size())
