class_name DeepForest
extends RefCounted
## 子の木の実か発射台で遠くの鐘を鳴らし、橋の入口を開く。
## 橋は台に登った動物か、板に寄せた石で支える。

const ID := "w4_deep_forest"
const DAIS := Vector2i(5, 1)
const CAGE_BELL := Vector3(-5.5, 2.0, -14.5)


static func build() -> StageDef:
	var def := CampaignKit.base(ID, "森の奥", 15)
	var m := IslandMap.blank(Vector2i(-10, -18), 37, 30)
	m.fill(-8, 0, 8, 10, 1)
	# 南岸の目印になる西の岩。
	m.fill(-8, 0, -5, 3, 5)
	m.fill(DAIS.x, DAIS.y, DAIS.x + 1, DAIS.y + 1, 2)
	# 北の島（幅 9）: 子どもの岩と鐘の柱。発射台の棚は東に 1 マス離れた小島（ブロックの上も「立てる高さ」
	# なので、つながっていると子どもが発射台の上へ上がってしまう）
	m.fill(-8, -16, -5, -10, 1)
	m.fill(-6, -12, -6, -12, 2)
	m.fill(-6, -15, -6, -15, 2)
	m.fill(-3, -16, -2, -15, 2)
	# 東のゴールの島（幅 10）
	m.fill(19, 1, 25, 10, 1)
	m.fill(21, 3, 21, 8, 3)
	var goal := OpenIslands.goal_hollow(m, 23, 4, 24, 7)
	def.terrain_boxes = m.boxes()
	var launcher := StageDef.BlockSpec.new("launcher", Vector3i(-3, 2, -16))
	launcher.launcher_direction = Vector3i(-1, 0, 0)
	def.blocks.append(launcher)
	CampaignKit.stone(def, "weight_stone", Vector3i(1, 1, 6))
	_add_mechanisms(def.mechanisms)
	CampaignKit.bridge(
		def,
		"forest_bridge",
		Vector2i(9, 5),
		Vector2i(10, 2),
		1,
		PackedStringArray(["dais_plate", "stone_plate", "far_plate"])
	)
	CampaignKit.wish_creature(
		def, "kit", Vector3(-7.5, 1.0, -11.5), Creature.MODEL_KIT, [RuleAction.Kind.JUMP], "木の実"
	)
	CampaignKit.wish_creature(def, "forest_wish", Vector3(4.5, 1.0, 1.5))
	def.spawn_points = CampaignKit.spawns(Vector3(0.0, 1.0, 8.5))
	def.checkpoints = [Vector3(-1.5, 1.0, 5.5), Vector3(20.5, 1.0, 2.5)]
	def.clear_condition = CampaignKit.clear_with(
		goal, {"forest_wish": CampaignKit.perch_box(DAIS, 2, Vector2i(2, 2))}
	)
	return def


static func _add_mechanisms(mech: MechanismSpecs) -> void:
	mech.timed_bells = [MechanismSpecs.TimedBellSpec.new("cage_bell", CAGE_BELL, 8.0)]
	var cage := MechanismSpecs.DoorSpec.new(
		"cage_door", Vector3i(9, 1, 5), PackedStringArray(["cage_bell"])
	)
	cage.size = Vector3i(1, 4, 2)
	cage.mode = MechanismSpecs.DoorMode.LATCH
	mech.doors = [cage]
	var dais := MechanismSpecs.PlateSpec.new("dais_plate", Vector3i(DAIS.x, 2, DAIS.y))
	dais.size = Vector2i(2, 2)
	dais.required_weight = 1
	var stone := MechanismSpecs.PlateSpec.new("stone_plate", Vector3i(2, 1, 6))
	stone.required_weight = 1
	mech.plates = [dais, stone, MechanismSpecs.PlateSpec.new("far_plate", Vector3i(20, 1, 9))]
