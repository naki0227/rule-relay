extends SceneTree
## Godot --headless --path . --script res://tools/check_spatial_expansion.gd
## Pure definitions; does not instantiate a stage, avatar or physics frame.

var _failures := PackedStringArray()


func _initialize() -> void:
	var count := 0
	var arrivals := 0
	_check(StageCatalog.layouts.size() == 57, "57 live layout identities")
	for stage_id: String in StageCatalog.layouts:
		var classic := StageCatalog.by_id(stage_id)
		_check(classic.spatial_landmarks.is_empty(), stage_id + ": archive untouched")
		for n: int in [1, 2, 3, 4]:
			var ids := PackedInt32Array([1, 2, 3, 4]).slice(0, n)
			var layout := StageCatalog.layout_for(stage_id, ids)
			var stage := StageCatalog.by_id(stage_id, layout)
			var label := "%s (%d seats)" % [stage_id, n]
			var reference := StageCatalog._base(stage_id)
			reference.variant = layout
			StageCatalog.layouts[stage_id].call(reference)
			_check(stage.problems().is_empty(), label + ": " + ", ".join(stage.problems()))
			_check(stage.variant.identity(stage_id) == layout.identity(stage_id), label + " ID")
			_check(
				stage.clear_condition.goal_area() == reference.clear_condition.goal_area(),
				label + " goal"
			)
			_check(stage.checkpoints == reference.checkpoints, label + " checkpoints")
			_check(stage.loadouts == reference.loadouts, label + " abilities")
			_check(
				stage.mechanisms.keys() == reference.mechanisms.keys(), label + " mechanism keys"
			)
			if n > 1:
				_check(stage.spawn_points == reference.spawn_points, label + " co-op roles")
				_check(stage.spatial_arrival_route.is_empty(), label + " no moved co-op approach")
			elif stage.spawn_point(0) != reference.spawn_point(0):
				arrivals += 1
			for p: Vector3 in stage.spawn_points + stage.checkpoints:
				var cell := Vector3i(p.floor())
				_check(
					_solid(stage, cell + Vector3i.DOWN),
					label + " arrival/recovery floor " + str(cell)
				)
				_check(not _solid(stage, cell), label + " arrival/recovery clearance " + str(cell))
			for ramp in stage.spatial_ramps:
				_check_ramp(stage, ramp, label)
			if not stage.spatial_arrival_route.is_empty():
				_check_approach(stage, label)
			count += 1
	for message in _failures:
		push_error(message)
	print(
		(
			"SPATIAL: %d definitions, %d non-meadow arrivals, %d issues"
			% [count, arrivals, _failures.size()]
		)
	)
	quit(0 if _failures.is_empty() and count == 228 else 1)


func _check_approach(stage: StageDef, label: String) -> void:
	var from := stage.spawn_point(0)
	for waypoint in stage.spatial_arrival_route:
		_check(is_equal_approx(waypoint.y, from.y), label + " flat arrival corridor")
		var steps := maxi(1, ceili(from.distance_to(waypoint) * 8.0))
		for i in range(steps + 1):
			var at := from.lerp(waypoint, float(i) / steps)
			for side: Vector3 in [
				Vector3.ZERO, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK
			]:
				var cell := Vector3i((at + side * PlayerAvatar.RADIUS).floor())
				if (
					not _solid(stage, cell + Vector3i.DOWN)
					or _solid(stage, cell)
					or _solid(stage, cell + Vector3i.UP)
				):
					_check(false, label + " obstructed arrival corridor " + str(cell))
					break
		from = waypoint


func _check_ramp(stage: StageDef, ramp: Array, label: String) -> void:
	var cell: Vector3i = ramp[0]
	var axis: Vector2i = ramp[1]
	var step := Vector3i(axis.x, 0, axis.y)
	var end := cell + step * 2
	_check(_solid(stage, cell + Vector3i.DOWN), label + " ramp start")
	_check(_solid(stage, cell + step + Vector3i.DOWN), label + " ramp support")
	_check(_solid(stage, end), label + " ramp landing")
	_check(not _solid(stage, end + Vector3i.UP), label + " ramp clearance")


func _solid(stage: StageDef, at: Vector3i) -> bool:
	for box: Array in stage.terrain_boxes:
		if at.clamp(box[0], box[1]) == at:
			return true
	return false


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures.append(label)
