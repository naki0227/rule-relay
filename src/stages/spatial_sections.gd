class_name SpatialSections
extends RefCounted
## World-authored extensions attach to existing level banks, never to a dynamic bridge.
## Apply after the solo/co-op builder. Classic, hub and save/reward records are untouched.

const WORLDS := [
	preload("res://src/stages/spatial_w2.gd").SECTIONS,
	preload("res://src/stages/spatial_w3.gd").SECTIONS,
	preload("res://src/stages/spatial_w4.gd").SECTIONS,
	preload("res://src/stages/spatial_w5.gd").SECTIONS,
	preload("res://src/stages/spatial_w6.gd").SECTIONS,
	preload("res://src/stages/spatial_w7.gd").SECTIONS,
	preload("res://src/stages/spatial_w8.gd").SECTIONS,
	preload("res://src/stages/spatial_o1.gd").SECTIONS,
	preload("res://src/stages/spatial_o2.gd").SECTIONS,
	preload("res://src/stages/spatial_o3.gd").SECTIONS,
]


static func apply(stage: StageDef) -> void:
	for world: Dictionary in WORLDS:
		if not world.has(stage.stage_id):
			continue
		for sector: Array in world[stage.stage_id]:
			stage.annex(sector[0])
			stage.terrain_boxes.append_array(sector[0])
			for mark: Array in sector[1]:
				SpatialLandmarks.model(stage, mark[0], mark[1], Vector3.ONE * float(mark[2]))
			for ramp: Array in sector[3]:
				stage.spatial_ramps.append(ramp)
			if sector[2] is Vector3 and stage.variant.mode() == StageVariant.Mode.SOLO:
				stage.spawn_points[0] = sector[2]
		return
