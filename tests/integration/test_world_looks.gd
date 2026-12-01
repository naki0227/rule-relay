extends "res://tests/integration/island_playthrough.gd"
## ステージに入ると、そのワールドの見た目（空・地面の色）で組み立てられる（docs/world-variety-plan.md の 3）。


func test_a_valley_stage_uses_the_evening_sky_and_the_valley_ground() -> void:
	await _enter(StageCatalog.BELL_ID)
	var valley := WorldThemes.for_world("w2")
	assert_eq(w.theme.id, "w2")
	var look := WorldLook.of(w)
	assert_eq(look.sky_material.sky_top_color, valley.sky_top, "evening sky")
	assert_eq(look.sun.light_color, valley.sun_color, "evening sun")
	assert_eq(
		w.terrain.palette.colors, valley.terrain.colors, "the terrain reads the valley palette"
	)
	assert_true(_ground_uses(valley.terrain), "the ground mesh is painted from the valley palette")


func test_a_meadow_stage_uses_the_morning_sky() -> void:
	await _enter(StageCatalog.HILL_ID)
	assert_eq(w.theme.id, "w1")
	assert_eq(WorldLook.of(w).sky_material.sky_top_color, WorldThemes.for_world("w1").sky_top)


## 地形のメッシュの頂点の色に、表の色（陰で暗くなる前の色）に近いものがあるか。
func _ground_uses(palette: TerrainPalette) -> bool:
	var wanted: Array[Color] = []
	for kind: String in ["grass", "rock", "sand", "dirt"]:
		wanted.append(palette.pick(kind, false))
		wanted.append(palette.pick(kind, true))
	for chunk in w.terrain.find_children("Chunk_*", "MeshInstance3D", true, false):
		var mesh := (chunk as MeshInstance3D).mesh as ArrayMesh
		if mesh == null:
			continue
		var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		for c in colors:
			for want in wanted:
				if absf(c.r - want.r) + absf(c.g - want.g) + absf(c.b - want.b) < 0.08:
					return true
	return false
