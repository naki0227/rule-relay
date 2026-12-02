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
	var sea := _world(StageCatalog.by_id("w3_dash_beach"))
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
	for region: String in ["w2", "o2", "w7"]:
		var r := HubPlan.region(region)
		world.player.global_position = Vector3(r.plaza.x, float(r.height) + 0.2, r.plaza.y)
		for i in 40:
			look._blend(0.25)
		var style := Biome.style(Biome.for_world(region))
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
