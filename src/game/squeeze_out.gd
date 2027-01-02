class_name SqueezeOut
extends RefCounted
## 動く石に壁へ押しつけられ、体の芯が石や地形へ入ってしまった人を、近くの空いた所へ出す。
## 石は人と当たらずに動く（乗っている人を運ぶため）ので、狭い通路では体が地形へ押しこまれて動けなくなる。
## 出す先の順: 押した石の上 → 石の来た側・横 → 真上。体がすっぽり入る所だけ。

## 芯の太さと高さ（m）。ふつうに歩く・壁に触れる・石に乗るときは、芯まで物が入ることは無い。
const CORE_RADIUS := 0.2
const CORE_HEIGHT := 0.7
const MASK := Tuning.LAYER_TERRAIN | Tuning.LAYER_BLOCKS


## 挟まっていたら出して true。
static func check(p: PlayerAvatar) -> bool:
	var core := _hits(p, p.global_position + Vector3.UP * 0.15, CORE_RADIUS, CORE_HEIGHT)
	if core.is_empty():
		return false
	var at := p.global_position
	var spots: Array[Vector3] = []
	for hit in _hits(p, at, PlayerAvatar.RADIUS + 0.05, PlayerAvatar.HEIGHT):
		var block := hit["collider"] as RuleBlock
		if block == null:
			continue
		var middle := block.global_position
		spots.append(middle + Vector3.UP * (RuleBlock.SIZE * 0.5 + 0.02))
		var away := Vector3(middle.x - at.x, 0.0, middle.z - at.z)
		var back := Vector3(signf(away.x), 0, 0)
		if absf(away.z) > absf(away.x):
			back = Vector3(0, 0, signf(away.z))
		for dir: Vector3 in [back, back.cross(Vector3.UP), Vector3.UP.cross(back)]:
			spots.append(middle + dir + Vector3.DOWN * (RuleBlock.SIZE * 0.5 - 0.02))
	for rise: float in [1.0, 2.0]:
		spots.append(at + Vector3.UP * rise)
	for spot in spots:
		if _hits(p, spot, PlayerAvatar.RADIUS - 0.02, PlayerAvatar.HEIGHT - 0.04).is_empty():
			p.global_position = spot
			p.velocity = Vector3.ZERO
			return true
	return false


static func _hits(
	p: PlayerAvatar, feet: Vector3, radius: float, height: float
) -> Array[Dictionary]:
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = height
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (height * 0.5 + 0.02))
	query.collision_mask = MASK
	query.exclude = [p.get_rid()]
	return p.get_world_3d().direct_space_state.intersect_shape(query, 8)
