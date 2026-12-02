class_name OverworldDressing
extends RefCounted
## 広場（オーバーワールド）の見た目を StageWorld に置く: ポータル・寄り道の門・住む生き物・建物・置物・
## 立て札。データは OverworldLayout（Overworld が OverworldState から作る）。
## 足もとの小物以外の置物・立て札の柱・ポータルの柱は、形に合った箱・円柱の当たり判定を持つ（HubProps。地形と
## 同じ層なので、人・ブロック・カメラのばねが当たる）。どれも 1 つの StaticBody3D（PropCollision）に、ノードを
## 作らずに形を足す（shape owner。置物は 100 を超えるので、ノードの予算を使わない）。どの形が何かは
## メタデータ shape_labels（形の持ち主の id → "Prop_<番号>" など）に残す（テスト用）。
## 門の上の文字は PortalLabels が、近い門・狙った門だけ全部出し、ほかは番号だけにする（docs/adr/0025）。

const SIGN_HEIGHT: float = 1.6
## 置物をまとめて描く区画の大きさ（マス）。同じモデルの置物は、この区画ごとに 1 つの MultiMesh にする
## （広場の置物は約 330 個・約 1200 の面で、1 つずつのノードだと描画の呼び出しが面の数だけ要った。
## 区画に分けるのは、カメラ・影の範囲の外の区画を描かないため。2026-11-24 の性能の測定）。
const PROP_BATCH: float = 32.0
## 広場の霧の薄さ（島の霧の濃さに掛ける。前の固定の 0.0016 と同じ。_soften_fog）
const HUB_FOG_SCALE := 0.0016 / 0.0045


static func build(world: Node3D, layout: OverworldLayout) -> void:
	_soften_fog(world)
	var stage := world as StageWorld
	if stage != null and stage.def != null and world is GameWorld:
		# 地方の外の遠い景色（見た目だけ。当たり判定なし。docs/adr/0026）
		BiomeScenery.build_hub(world as GameWorld, stage.def)
	var root := Node3D.new()
	root.name = "OverworldDressing"
	world.add_child(root)
	var solid := StaticBody3D.new()
	solid.name = "PropCollision"
	solid.collision_layer = Tuning.LAYER_TERRAIN
	solid.collision_mask = 0
	root.add_child(solid)
	var labels := PortalLabels.new()
	labels.name = "PortalLabels"
	root.add_child(labels)
	for p in layout.portals:
		var portal := OverworldPortal.new()
		portal.setup_portal(p)
		root.add_child(portal)
		labels.portals.append(portal)
		_add_pillars(solid, p)
	for t in layout.teasers:
		var teaser := OverworldPortal.new()
		teaser.setup_teaser(t)
		root.add_child(teaser)
	for r in layout.residents:
		var resident := OverworldResident.new()
		resident.setup(r)
		root.add_child(resident)
	var props := Node3D.new()
	props.name = "Props"
	root.add_child(props)
	# 動く部分（風車の羽根など）のあるモデルはノードのまま、ほかは MultiMesh にまとめる
	var batches: Dictionary = {}
	for i in layout.props.size():
		var spec := layout.props[i]
		_add_collision(solid, "Prop_%d" % i, spec)
		var size := spec.size if spec.size != Vector3.ZERO else Vector3.ONE * spec.scale
		# Node3D の rotation と scale と同じ順（向きを変えてから、モデルの軸ごとに伸ばす）
		var place := Transform3D(
			Basis(Vector3.UP, spec.yaw) * Basis.from_scale(size), spec.position
		)
		if spec.building and not ModelLibrary.parts(spec.model).is_empty():
			# 動く部分の無い建物もまとめて描き、どこに建ったかは空の目印のノードで残す
			var marker := Node3D.new()
			marker.name = "Building_%s" % spec.model
			marker.transform = place
			props.add_child(marker)
		if not ModelLibrary.parts(spec.model).is_empty():
			var key := (
				"%s_%d_%d"
				% [
					spec.model,
					floori(spec.position.x / PROP_BATCH),
					floori(spec.position.z / PROP_BATCH)
				]
			)
			if not batches.has(key):
				batches[key] = [spec.model, []]
			(batches[key][1] as Array).append(place)
			continue
		var model := ModelLibrary.instantiate(spec.model)
		model.transform = place
		if spec.building:
			model.name = "Building_%s" % spec.model
			_play_loops(model)
		props.add_child(model)
	for key: String in batches:
		var batch := batches[key] as Array
		_add_batch(props, String(batch[0]), key, batch[1] as Array)
	var posts: Array = []
	for i in layout.signs.size():
		var sign := layout.signs[i]
		var post := OverworldLayout.PropSpec.new("hub_lamp", sign.position, 0.0)
		posts.append(Transform3D(Basis.IDENTITY, sign.position))
		_add_collision(solid, "Sign_%d" % i, post)
		var text := PrototypeIsland.add_label(
			root, sign.position + Vector3(0.0, SIGN_HEIGHT + 1.0, 0.0), sign.text
		)
		labels.signs.append(text)
	if not posts.is_empty():
		_add_batch(props, "hub_lamp", "signs", posts, false)  # 立て札の柱は置物に数えない


## 置物の当たり判定（足もとの小物には無い）。
static func _add_collision(
	body: StaticBody3D, label: String, spec: OverworldLayout.PropSpec
) -> void:
	var found := HubProps.collision(spec)
	if not found.is_empty():
		_add_shape(body, label, found[0] as Shape3D, found[1] as Transform3D)


## ポータルの 2 本の柱（OverworldPortal の節と同じ向き）。
static func _add_pillars(body: StaticBody3D, p: OverworldLayout.PortalSpec) -> void:
	var turn := Basis(Vector3.UP, p.facing - PI)
	for side: float in [-1.0, 1.0]:
		var box := BoxShape3D.new()
		box.size = OverworldPortal.PILLAR_SIZE
		var local := Vector3(
			side * OverworldPortal.PILLAR_X,
			OverworldPortal.PILLAR_SIZE.y * 0.5,
			OverworldPortal.PILLAR_Z
		)
		_add_shape(
			body, "Pillar_%s" % p.stage_id, box, Transform3D(turn, p.position + turn * local)
		)


static func _add_shape(
	body: StaticBody3D, label: String, shape: Shape3D, place: Transform3D
) -> void:
	var owner := body.create_shape_owner(body)
	body.shape_owner_add_shape(owner, shape)
	body.shape_owner_set_transform(owner, place)
	var labels: Dictionary = body.get_meta(&"shape_labels", {})
	labels[owner] = label
	body.set_meta(&"shape_labels", labels)


## 当たり判定の形の名前（intersect の結果の shape の番号から。テスト用）。
static func shape_label(body: StaticBody3D, shape_index: int) -> String:
	var labels: Dictionary = body.get_meta(&"shape_labels", {})
	return String(labels.get(body.shape_find_owner(shape_index), ""))


## 同じモデルの置物をまとめて 1 つの MultiMesh で描く（モデルの部品ごとに 1 つ）。
static func _add_batch(
	props: Node3D, model_name: String, label: String, places: Array, counted: bool = true
) -> void:
	var index := 0
	for part: Array in ModelLibrary.parts(model_name):
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = part[0] as Mesh
		multimesh.instance_count = places.size()
		for i in places.size():
			multimesh.set_instance_transform(
				i, (places[i] as Transform3D) * (part[1] as Transform3D)
			)
		var view := MultiMeshInstance3D.new()
		view.name = "Batch_%s_%d" % [label, index]
		view.multimesh = multimesh
		view.set_meta(&"prop_instances", places.size() if index == 0 and counted else 0)
		if not bool(part[2]):
			view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		props.add_child(view)
		index += 1


## 置いた置物の数（ノードの置物と、MultiMesh で並べた置物。テスト用）。
static func prop_count(dressing: Node) -> int:
	var count := 0
	for child in dressing.get_node("Props").get_children():
		var batch := child as MultiMeshInstance3D
		if batch == null:
			count += 1 if child.get_child_count() > 0 else 0  # 建物の目印（空のノード）は数えない
		else:
			count += int(batch.get_meta(&"prop_instances", 0))
	return count


## 進行が変わった（寄り道のワールドの入口を見つけた）ときに、ポータルの開き方を作り直す。
static func refresh_portals(world: Node3D, state: OverworldState) -> void:
	var root := world.get_node_or_null("OverworldDressing")
	if root == null:
		return
	for portal: OverworldPortal in root.find_children("Portal_*", "OverworldPortal", false, false):
		var open := state.is_stage_open(portal.spec.stage_id)
		if portal.spec.open != open:
			portal.spec.open = open
			portal.refresh()


## 広場は広いので、霧を薄くして遠くの地方まで見えるようにする（島の霧の濃さの HUB_FOG_SCALE 倍。前の
## 0.0016 と同じ薄さ）。空・霧・日の光の色は、人のいる地方のバイオームへなめらかに移す（WorldLook.blend_lookup。
## docs/adr/0026。前は草原に固定していた）。色だけ少し鮮やかにする（環境は広場の島ごとに作り直すので、ほかの島には
## 影響しない）。


static func _soften_fog(world: Node) -> void:
	for node in world.find_children("*", "WorldEnvironment", false, false):
		var env := (node as WorldEnvironment).environment
		env.adjustment_saturation = 1.12
	var look := WorldLook.of(world)
	if look == null:
		return
	look.fog_scale = HUB_FOG_SCALE
	var lookup := func(at: Vector3) -> BiomeStyle: return Biome.style(Biome.for_hub_position(at))
	var game := world as GameWorld
	var start := (
		game.player.global_position
		if game != null and game.player != null and game.player.is_inside_tree()
		else Overworld.SPAWN_CENTER
	)
	look.apply_style(lookup.call(start) as BiomeStyle)
	look.blend_lookup = lookup


## 建物に動く部分（風車の羽根など）のアニメーションがあれば、繰り返し再生する。
static func _play_loops(model: Node) -> void:
	var found := model.find_children("*", "AnimationPlayer", true, false)
	if found.is_empty():
		return
	var player := found[0] as AnimationPlayer
	for clip: StringName in player.get_animation_list():
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		player.play(clip)
		return
