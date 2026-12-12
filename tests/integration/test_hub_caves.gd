extends TestCase
## 広場の洞くつの形（docs/adr/0027。2026-12-02 本人「山とかに穴が開いててそこ入るだけ」）。
## - ワールドごとに洞くつが 1 つ。山は地形のセル（当たり判定あり）で、口は奥行き 3 m・高さ 3 m のくぼみ。くぼみの
##   上は岩の天井、両わきと奥は岩の壁。口の前は地方の高さの地面のまま（山すそは口の前に出ない）
## - 口のまわりはそのワールドらしい飾り（当たり判定のある置物と、くぼみに張る見た目だけの内張り・縁石）
## - 地図が開く箱は、くぼみの奥（口の面から 1 m より奥）
## 歩いて行けるかは test_hub_layout.gd、入ると地図が開くのは test_cave_entry.gd。

var _nodes: Array[Node] = []


func after_each() -> void:
	for node in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes.clear()
	await tree.process_frame


func _hub(state: OverworldState) -> StageWorld:
	var world := StageWorld.new()
	world.setup(Overworld.build(state))
	_nodes.append(world)
	tree.root.add_child(world)
	return world


## 地形の当たり判定だけを見る光線（置物・人は見ない）。当たった点の y（無ければ NAN）。
static func _ray(world: StageWorld, from: Vector3, to: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(from, to, Tuning.LAYER_TERRAIN)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or not world.terrain.is_terrain_body(hit["collider"]):
		return Vector3(NAN, NAN, NAN)
	return hit["position"] as Vector3


func test_every_cave_is_a_recessed_mouth_in_a_solid_hill() -> void:
	var world := _hub(OverworldState.everything(true))
	await tree.physics_frame
	await tree.physics_frame
	for c in world.def.overworld.caves:
		var h := c.position.y
		var inward := Basis(Vector3.UP, c.facing) * Vector3.BACK
		var side := Basis(Vector3.UP, c.facing) * Vector3.RIGHT
		var inside := c.position + inward * 1.5
		# 床は地方の高さ、上は口の高さの岩の天井
		var floor_hit := _ray(world, inside + Vector3(0, 2.0, 0), inside + Vector3(0, -2.0, 0))
		assert_almost(floor_hit.y, h, 0.05, "%s: a floor at the region height" % c.world_id)
		var roof := _ray(world, inside + Vector3(0, 0.5, 0), inside + Vector3(0, 8.0, 0))
		assert_almost(roof.y, h + HubPlan.MOUTH_HEIGHT, 0.05, "%s: a rock ceiling" % c.world_id)
		# 両わきと奥は岩の壁（口の幅の半分 1.5 m のすぐ外）
		for sign: float in [-1.0, 1.0]:
			var wall := _ray(
				world, inside + Vector3(0, 1.0, 0), inside + side * sign * 3.0 + Vector3(0, 1.0, 0)
			)
			assert_false(is_nan(wall.x), "%s: a side wall" % c.world_id)
			assert_lt(
				wall.distance_to(inside + Vector3(0, 1.0, 0)), 1.7, "%s: 3 m wide" % c.world_id
			)
		var back := _ray(
			world, inside + Vector3(0, 1.0, 0), inside + inward * 5.0 + Vector3(0, 1.0, 0)
		)
		assert_almost(
			back.distance_to(c.position + Vector3(0, 1.0, 0)),
			float(HubPlan.MOUTH_DEPTH),
			0.15,
			"%s: 3 m deep" % c.world_id
		)
		# 山は口より高い（山の上は口の天井より上）
		var above := c.position + inward * 1.5 + Vector3(0, 20.0, 0)
		var top := _ray(world, above, above + Vector3(0, -30.0, 0))
		assert_gt(top.y, h + HubPlan.MOUTH_HEIGHT + 0.5, "%s: a hill over the mouth" % c.world_id)
		# 口の前（3 m）は地方の高さの平らな地面
		for d: float in [0.5, 1.5, 2.5]:
			var front := c.position - inward * d
			var ground := _ray(world, front + Vector3(0, 6.0, 0), front + Vector3(0, -2.0, 0))
			assert_almost(ground.y, h, 0.05, "%s: flat ground %.1f m out" % [c.world_id, d])
		# 地図が開く箱は、くぼみの中の奥
		assert_true(
			c.alcove.encloses(c.trigger), "%s: the trigger is inside the mouth" % c.world_id
		)
		assert_eq(
			world.def.overworld.cave_at(c.position - inward * 0.3), "", "not at the very edge"
		)
		assert_eq(world.def.overworld.cave_at(inside + inward * 0.5), c.world_id, "deep inside")


## 洞くつはワールドのテーマ（バイオーム）で見た目が違う: 口の内張りと縁石と明かりの色、口のまわりの飾り。
func test_each_cave_is_themed_by_its_biome() -> void:
	var world := _hub(OverworldState.everything(true))
	await tree.process_frame
	var dressing := world.get_node("OverworldDressing")
	var glows: Array[Color] = []
	for c in world.def.overworld.caves:
		var mouth := dressing.get_node("Cave_%s" % c.world_id) as CaveMouth
		assert_ne(mouth.get_node_or_null(^"Lining"), null, "%s: a dark lining" % c.world_id)
		assert_ne(mouth.get_node_or_null(^"Trim"), null, "%s: rim stones and trim" % c.world_id)
		assert_true(mouth.has_glow(), "%s: open caves glow" % c.world_id)
		var glow := CaveMouth.GLOW[c.world_id] as Color
		assert_false(glows.has(glow), "%s: its own glow colour" % c.world_id)
		glows.append(glow)
		# そのワールドの飾りが口のまわりに 1 つ以上（CaveDecor。置けたものだけ）
		var near := 0
		var models := (CaveDecor.SETS[c.world_id] as Array).map(
			func(e: Array) -> String: return e[0]
		)
		for p in world.def.overworld.props:
			if (
				models.has(p.model)
				and Vector2(p.position.x - c.position.x, p.position.z - c.position.z).length() < 7.0
			):
				near += 1
		assert_gt(float(near), 0.5, "%s: themed props by the mouth" % c.world_id)


## 閉じた洞くつは暗く、次に遊ぶ洞くつだけに光の柱（前の「つぎはここ」の門の柱と同じ色）。
func test_closed_caves_are_dark_and_the_next_cave_has_the_beam() -> void:
	var world := _hub(OverworldState.first_visit())
	await tree.process_frame
	var dressing := world.get_node("OverworldDressing")
	var beams := 0
	for c in world.def.overworld.caves:
		var mouth := dressing.get_node("Cave_%s" % c.world_id) as CaveMouth
		assert_eq(mouth.has_glow(), c.open, "%s glows only when open" % c.world_id)
		beams += 1 if mouth.has_next_beam() else 0
	assert_eq(beams, 1, "one beam")
	assert_true((dressing.get_node("Cave_w1") as CaveMouth).has_next_beam(), "on the W1 cave")
