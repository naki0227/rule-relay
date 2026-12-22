extends TestCase
## 3D モデル（art/scripts/build_cast.py・build_markers.py・build_hub_props.py）が読み込めて、
## ゲームが探す名前のノードを持ち、使う場所に差し込まれていること。

const MODELS: Array[String] = [
	"traveler",
	"creature_wish",
	"creature_kit",
	"creature_chick",
	"creature_sprout",
	"creature_mole",
	"goal_flag",
	"goal_corner",
	"checkpoint_pad",
	"entrance_gate",
	"vessel_medal",
	"ban_medal",
	"jump_boots",
	"climbing_gloves",
	"dash_feather",
	"creature_nest",
	"hub_lamp",
	"hub_fence",
	"hub_planter",
	"hub_bench",
	"critter_bunny",
	"critter_lamb",
	"ow_house",
	"ow_windmill",
	"ow_fountain",
	"ow_garden",
	"ow_lookout",
	"ow_stall",
]
## 骨格付きのモデル（art/scripts/rig.py）と、ゲームが再生するアニメーション（2026-11-21 本人の指示）。
const RIGGED: Dictionary[String, Array] = {
	"traveler":
	[
		&"idle",
		&"walk",
		&"run",
		&"jump",
		&"fall",
		&"land",
		&"dash",
		&"climb",
		&"swim",
		&"throw",
		&"happy",
	],
	"creature_wish": [&"idle", &"walk", &"happy", &"look", &"hop"],
	"creature_kit": [&"idle", &"walk", &"happy", &"look", &"hop"],
	"creature_chick": [&"idle", &"walk", &"jump", &"happy", &"look", &"hop"],
	"creature_mole": [&"idle", &"walk", &"jump", &"happy", &"look", &"hop"],
	"creature_sprout": [&"idle", &"walk", &"jump", &"happy", &"look", &"hop"],
	"critter_bunny": [&"idle", &"walk", &"happy", &"look", &"hop"],
	"critter_lamb": [&"idle", &"walk", &"happy", &"look", &"hop"],
}
## Tripo 版は Body 内の頂点に骨の重みを付け、ほかは部品ごとに動かす。
const PARTS: Dictionary[String, Array] = {
	"traveler": ["Body"],  # Tripo の 1 つのメッシュを、重みで骨に結ぶ（art/scripts/build_traveler_tripo.py）
	"creature_wish": ["Body", "WingL", "WingR", "FootL", "FootR", "Sprout"],
	"critter_bunny": ["Body"],
	"creature_chick": ["Body"],
	"creature_mole": ["Body"],
	"creature_sprout": ["Body"],
	"critter_lamb": ["Body"],
}

var _nodes: Array[Node] = []


func after_each() -> void:
	for node in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes.clear()
	await tree.process_frame


func _keep(node: Node) -> Node:
	_nodes.append(node)
	return node


func _token(action: RuleAction.Kind, prohibition: bool) -> RuleToken:
	var t := RuleToken.new()
	t.action = action
	t.is_prohibition = prohibition
	return t


func test_every_model_loads_with_a_mesh() -> void:
	for model_name in MODELS:
		var model := ModelLibrary.instantiate(model_name)
		assert_ne(model, null, "%s loads" % model_name)
		if model == null:
			continue
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		assert_false(meshes.is_empty(), "%s has a mesh" % model_name)
		model.free()


## ワールドごとの飾り（art/scripts/build_biome_decor.py。docs/adr/0026）も読み込めて、MultiMesh で並べられる。
func test_every_biome_decor_model_loads_and_can_be_batched() -> void:
	for model_name in BiomeDecor.all_models():
		var model := ModelLibrary.instantiate(model_name)
		assert_ne(model, null, "%s loads" % model_name)
		if model == null:
			continue
		model.free()
		assert_false(ModelLibrary.parts(model_name).is_empty(), "%s can be batched" % model_name)
		var surfaces := 0
		for part: Array in ModelLibrary.parts(model_name):
			surfaces += (part[0] as Mesh).get_surface_count()
		assert_lt(surfaces, 4, "%s: at most 3 materials (draw calls per batch)" % model_name)


func test_moving_models_have_a_skeleton_and_their_animations() -> void:
	for model_name: String in RIGGED:
		var model := ModelLibrary.instantiate(model_name)
		_keep(model)
		var skeletons := model.find_children("*", "Skeleton3D", true, false)
		assert_eq(skeletons.size(), 1, "%s has a skeleton" % model_name)
		var players := model.find_children("*", "AnimationPlayer", true, false)
		assert_eq(players.size(), 1, "%s has an animation player" % model_name)
		if players.is_empty():
			continue
		var player := players[0] as AnimationPlayer
		for clip: StringName in RIGGED[model_name]:
			assert_true(player.has_animation(clip), "%s has %s" % [model_name, clip])
		for part: String in PARTS.get(model_name, []):
			var mesh := model.find_child(part, true, false) as MeshInstance3D
			assert_ne(mesh, null, "%s part %s" % [model_name, part])
			if mesh != null:
				assert_ne(
					mesh.skin, null, "%s part %s is skinned to the skeleton" % [model_name, part]
				)


func test_windmill_moves_by_animation() -> void:
	for pair: Array in [["ow_windmill", &"spin"]]:
		var model := ModelLibrary.instantiate(String(pair[0]))
		_keep(model)
		var players := model.find_children("*", "AnimationPlayer", true, false)
		assert_false(players.is_empty(), "%s has an animation" % pair[0])
		if not players.is_empty():
			assert_true((players[0] as AnimationPlayer).has_animation(pair[1] as StringName))


func test_player_model_has_joints_and_takes_each_players_color() -> void:
	var model := ModelLibrary.instantiate("traveler")
	_keep(model)
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for bone: String in ["b_root", "b_torso", "b_head", "b_arm_l", "b_arm_r", "b_leg_l", "b_leg_r"]:
		assert_ne(skeleton.find_bone(bone), -1, "bone %s" % bone)
	for player_id in range(1, 5):
		ArtPalette.tint_player(model, player_id)
		var color := _override_color(model, ArtPalette.ACCENT)
		assert_eq(color, ArtPalette.PLAYER_COLORS[player_id - 1], "player %d color" % player_id)
	assert_eq(ArtPalette.player_index(5), 0, "fifth player reuses the first color")


## art/README.md の約束: 足もとが原点・背丈は前の traveler と同じ（1.76 m）。
func test_player_model_stands_on_the_origin_with_the_agreed_height() -> void:
	var model := ModelLibrary.instantiate("traveler")
	_keep(model)
	var body := model.find_child("Body", true, false) as MeshInstance3D
	var box := body.mesh.get_aabb()
	assert_almost(box.position.y, 0.0, 0.02, "feet at the origin")
	assert_almost(box.size.y, 1.76, 0.03, "same height as the earlier traveler")


## 投げる手の位置（throw の 7 フレーム目に測った値）: 右手側・体の前・体の向きに合わせて回る。
func test_throwing_hand_is_on_the_right_in_front_and_follows_the_facing() -> void:
	var avatar := PlayerAvatar.new()
	_keep(avatar)
	tree.root.add_child(avatar)
	var hand := avatar.hand_position() - avatar.global_position
	assert_gt(hand.x, 0.3, "right hand")
	assert_lt(hand.z, 0.0, "in front (-Z)")
	assert_gt(hand.y, 0.6, "at arm height")
	assert_lt(hand.y, 1.6, "at arm height")
	avatar.face(-PI * 0.5)  # 東向き
	var east := avatar.hand_position() - avatar.global_position
	assert_almost(east.x, -hand.z, 0.001, "turns with the body")
	assert_almost(east.z, hand.x, 0.001, "turns with the body")


func test_avatar_color_follows_player_id() -> void:
	var avatar := PlayerAvatar.new()
	_keep(avatar)
	tree.root.add_child(avatar)
	avatar.player_id = 3
	assert_eq(_override_color(avatar, ArtPalette.ACCENT), ArtPalette.PLAYER_COLORS[2])


func test_inventory_preview_fits_the_traveler_and_matches_player_three() -> void:
	var panel := InventoryPanel.new()
	panel.player_id = 3
	panel.ledger = RuleLedger.new()
	panel.theme = UiTheme.get_theme()
	_keep(panel)
	tree.root.add_child(panel)
	panel.open()
	await tree.process_frame
	var preview := panel.find_children("*", "CharacterPreview", true, false)[0] as CharacterPreview
	assert_eq(_override_color(preview._model, ArtPalette.ACCENT), ArtPalette.PLAYER_COLORS[2])
	var camera := preview.find_children("*", "Camera3D", true, false)[0] as Camera3D
	var body := preview._model.find_child("Body", true, false) as MeshInstance3D
	var bounds := body.mesh.get_aabb()
	for angle: float in [-0.6, 0.0, 0.6]:
		preview._model.rotation.y = PI + angle
		for i in 8:
			var corner := body.to_global(bounds.get_endpoint(i))
			var local := camera.to_local(corner)
			assert_lt(absf(local.y), camera.size * 0.5, "full height including the tuft")
			assert_lt(absf(local.x), camera.size * 0.5, "arms and luggage")


func test_goal_marker_has_flag_corners_and_floor() -> void:
	var marker := GoalMarker.new()
	_keep(marker)
	marker.setup(AABB(Vector3(-1.0, -0.1, -1.0), Vector3(3.0, 2.0, 2.0)))
	tree.root.add_child(marker)
	assert_ne(marker.find_child("Flag", true, false), null, "flag cloth to sway")
	var corners := marker.find_children("Corner*", "", false, false)
	assert_eq(corners.size(), 4, "a light on each corner")
	assert_ne(marker.get_node_or_null("Floor"), null)
	assert_almost(marker.position.y, 0.0, 0.001, "stands on the floor of the area")


func test_world_items_pick_a_model_by_token() -> void:
	assert_eq(WorldItem.model_for(_token(RuleAction.Kind.JUMP, false)), "vessel_medal")
	assert_eq(WorldItem.model_for(_token(RuleAction.Kind.JUMP, true)), "ban_medal")
	assert_eq(WorldItem.model_for(_token(RuleAction.Kind.HIGH_JUMP, false)), "jump_boots")
	assert_eq(WorldItem.model_for(_token(RuleAction.Kind.CLIMB, false)), "climbing_gloves")
	assert_eq(WorldItem.model_for(_token(RuleAction.Kind.DASH, false)), "dash_feather")
	assert_eq(WorldItem.model_for(_token(RuleAction.Kind.DASH, true)), "ban_medal")


func test_medal_shows_the_action_glyph_on_both_faces() -> void:
	var item := WorldItem.new()
	_keep(item)
	var vessel := RuleVessel.new()
	vessel.id = 7
	item.setup(vessel, _token(RuleAction.Kind.DASH, true))
	var glyphs := item.find_children("Glyph*", "Sprite3D", true, false)
	assert_eq(glyphs.size(), 2)
	assert_eq((glyphs[0] as Sprite3D).texture.resource_path, "res://assets/icons/glyph_dash.png")


func test_kit_uses_its_own_model() -> void:
	var world := GameWorld.new()
	_keep(world)
	tree.root.add_child(world)
	var kit := world.add_creature(Vector3.ZERO, Creature.MODEL_KIT)
	var model := kit.find_child("Model", true, false)
	assert_ne(model, null)
	assert_ne(model.find_child("Kit", true, false), null, "child creature mesh")


## 広場（オーバーワールド）は飾り付けられ、ワールドごとに洞くつの口が 1 つ（ポータルの門は無い）。開いている
## 洞くつは奥が光り、閉じている洞くつ（寄り道は入口を見つけるまで）は暗い。次に遊ぶ洞くつには光の柱。
func test_overworld_is_dressed_and_each_world_has_a_cave_mouth() -> void:
	var world := StageWorld.new()
	_keep(world)
	world.setup(Overworld.build(OverworldState.first_visit()))
	tree.root.add_child(world)
	var dressing := world.get_node_or_null("OverworldDressing")
	assert_ne(dressing, null)
	assert_gt(OverworldDressing.prop_count(dressing), 40, "trees, flowers, the town")
	assert_eq(dressing.find_children("Portal_*", "", true, false).size(), 0, "no portal arches")
	var mouths := dressing.find_children("Cave_*", "CaveMouth", false, false)
	assert_eq(mouths.size(), CampaignPlan.worlds().size(), "one cave per world")
	var w1 := dressing.get_node("Cave_w1") as CaveMouth
	var w2 := dressing.get_node("Cave_w2") as CaveMouth
	assert_true(w1.has_glow(), "the open W1 cave glows")
	assert_true(w1.has_next_beam(), "and has the orange beam")
	assert_false(w2.has_glow(), "a closed cave is dark")
	assert_false(w2.has_next_beam())
	for w in CampaignPlan.worlds():
		if w.optional:
			var mouth := dressing.get_node("Cave_%s" % w.id) as CaveMouth
			assert_false(mouth.has_glow(), "%s is dark until its secret entrance is found" % w.id)


func _override_color(root: Node, material_name: String) -> Color:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		for i in mesh_instance.mesh.get_surface_count():
			var base := mesh_instance.mesh.surface_get_material(i) as StandardMaterial3D
			if base != null and base.resource_name == material_name:
				var tinted := mesh_instance.get_surface_override_material(i) as StandardMaterial3D
				return tinted.albedo_color if tinted != null else Color.BLACK
	return Color.BLACK


func test_studio_animals_keep_moving_limbs_and_tintable_fur() -> void:
	for kind: String in ["critter_bunny", "critter_lamb"]:
		var animal := ModelLibrary.instantiate(kind)
		_keep(animal)
		tree.root.add_child(animal)
		var skeleton := animal.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var body := animal.find_child("Body", true, false) as MeshInstance3D
		var bones := {}
		for i in body.mesh.get_surface_count():
			var arrays := body.mesh.surface_get_arrays(i)
			var indices := arrays[Mesh.ARRAY_BONES] as PackedInt32Array
			var weights := arrays[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array
			for k in indices.size():
				if weights[k] > 0.15:
					bones[body.skin.get_bind_name(indices[k])] = true
		for suffix: String in ["head", "ear_l", "ear_r", "foot_l", "foot_r", "arm_l", "arm_r"]:
			assert_true(bones.has(StringName("b_" + suffix)), kind + " " + suffix)
		var material := "Fur" if kind == "critter_bunny" else "Wool"
		ModelLibrary.tint_material(animal, material, Color.SKY_BLUE)
		assert_eq(_override_color(animal, material), Color.SKY_BLUE)
		assert_almost(body.mesh.get_aabb().position.y, 0.0, 0.02)
		var animator := RigAnimator.new(animal)
		animator.play(RigAnimator.WALK)
		animator.player.advance(0.19)
		# 支えている間は足の裏が地面に平らに着くので、1 周を通して「平らな時」と「つま先が動く時」を見る
		var foot := skeleton.find_bone("b_foot_l")
		var flattest := INF
		var steepest := 0.0
		for i in 16:
			animator.player.seek(animator.player.current_animation_length * i / 16.0, true)
			skeleton.force_update_all_bone_transforms()
			var pitch := absf(skeleton.get_bone_pose_rotation(foot).get_angle())
			flattest = minf(flattest, pitch)
			steepest = maxf(steepest, pitch)
		assert_lt(flattest, 0.02, kind + " plants the foot flat")
		assert_gt(steepest, 0.15, kind + " pushes off and lands with the toes")


func test_meadow_chick_flaps_both_wings_without_moving_the_jump_origin() -> void:
	var chick := ModelLibrary.instantiate(Creature.MODEL_CHICK)
	_keep(chick)
	tree.root.add_child(chick)
	var body := chick.find_child("Body", true, false) as MeshInstance3D
	assert_almost(body.mesh.get_aabb().position.y, 0.0, 0.015, "feet on the ground")
	assert_almost(body.mesh.get_aabb().size.y, 0.665, 0.01, "fits the capsule")
	var skeleton := chick.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var animator := RigAnimator.new(chick)
	animator.play(RigAnimator.JUMP)
	animator.player.advance(0.2)
	for name: String in ["b_wing_l", "b_wing_r"]:
		var wing := skeleton.find_bone(name)
		assert_ne(wing, -1, name)
		animator.player.seek(0.125, true)
		var raised := skeleton.get_bone_pose_rotation(wing)
		animator.player.seek(0.25, true)
		assert_gt(raised.angle_to(skeleton.get_bone_pose_rotation(wing)), 0.65, name)
		var root := skeleton.find_bone("b_root")
		assert_lt(skeleton.get_bone_pose_position(root).length(), 0.001, "physics moves the root")
