class_name BiomeDecor
extends RefCounted
## ワールド（バイオーム）ごとの飾りの組（BiomeStyle.decor_set。docs/adr/0026）。モデルは
## art/scripts/build_biome_decor.py（草原は build_assets.py の木・草花）。見た目だけの表で、ルールには効かない。
##
## - solid: 当たり判定のある飾り（HubProps.SHAPES に形がある）。広場では地方の縁に、HubClearance を通して置く
## - clutter: 足もとの小物（当たり判定なし。高さ 0.35 m まで）。広場の地面と、ステージの遊び場の縁のセルに置く。
##   ステージでは見た目だけで、照準・当たり判定・解き方を変えない
## - far: ステージのまわりの遠い島（BiomeScenery）に並べる物。当たり判定は付けない（届かない所にだけ置く）
## 同じ名前を何度も並べると、そのぶん選ばれやすい（広場の木の割合を前と同じにするため）。

const SETS := {
	Biome.Id.MEADOW:
	{
		"solid": ["tree_tall", "tree_round", "tree_round"],
		"clutter": ["flower", "flower", "grass_tuft", "pebbles"],
		"far": ["tree_round", "tree_tall"],
	},
	Biome.Id.DESERT:
	{
		"solid": ["decor_cactus", "decor_sand_pillar", "decor_cactus", "decor_sand_arch"],
		"clutter": ["decor_dry_shrub", "decor_dry_shrub", "pebbles"],
		"far": ["decor_cactus", "decor_sand_pillar"],
	},
	Biome.Id.SEA:
	{
		"solid": ["decor_palm", "decor_palm", "decor_boat", "decor_palm"],
		"clutter": ["decor_shell", "decor_shell", "grass_tuft"],
		"far": ["decor_palm"],
	},
	Biome.Id.FOREST:
	{
		"solid": ["decor_big_tree", "decor_mushroom", "decor_big_tree"],
		"clutter": ["decor_fern", "decor_fern", "grass_tuft"],
		"far": ["decor_big_tree"],
	},
	Biome.Id.FLOWER:
	{
		"solid": ["decor_flower_bush", "decor_trellis", "decor_flower_bush"],
		"clutter": ["decor_bloom", "decor_bloom", "grass_tuft"],
		"far": ["decor_flower_bush"],
	},
	Biome.Id.SNOW:
	{
		"solid": ["decor_snow_pine", "decor_ice_crystal", "decor_snow_pine"],
		"clutter": ["pebbles"],
		"far": ["decor_snow_pine"],
	},
	Biome.Id.CLOUD_RAINBOW:
	{
		"solid": ["decor_cloud_puff", "decor_rainbow_crystal"],
		"clutter": ["decor_cloud_tuft"],
		"far": ["decor_rainbow_crystal", "decor_cloud_puff"],
	},
	Biome.Id.WATER_CLOUD:
	{
		"solid": ["decor_cloud_puff", "decor_ice_crystal"],
		"clutter": ["decor_cloud_tuft", "decor_shell"],
		"far": ["decor_cloud_puff", "decor_ice_crystal"],
	},
	Biome.Id.CLOCKWORK:
	{
		"solid": ["decor_gear", "decor_pipe"],
		"clutter": ["decor_cog"],
		"far": ["decor_gear", "decor_pipe"],
	},
	Biome.Id.NIGHT:
	{
		"solid": ["decor_crescent_lamp", "decor_star_crystal"],
		"clutter": ["decor_glow_bud"],
		"far": ["decor_star_crystal"],
	},
	Biome.Id.GREENHOUSE:
	{
		"solid": ["decor_potted_plant", "decor_glass_frame"],
		"clutter": ["decor_fern", "decor_bloom"],
		"far": ["decor_potted_plant", "decor_glass_frame"],
	},
	Biome.Id.SWAMP:
	{
		"solid": ["decor_dead_tree", "decor_mushroom", "decor_dead_tree"],
		"clutter": ["decor_fern", "decor_dry_shrub"],
		"far": ["decor_dead_tree"],
	},
	Biome.Id.VOLCANO:
	{
		"solid": ["decor_basalt"],
		"clutter": ["pebbles"],
		"far": ["decor_basalt"],
	},
	Biome.Id.CASTLE:
	{
		"solid": ["decor_banner", "decor_topiary"],
		"clutter": ["grass_tuft", "pebbles"],
		"far": ["decor_topiary"],
	},
}


static func _list(id: int, key: String) -> Array:
	var entry: Dictionary = SETS.get(id, SETS[Biome.Id.MEADOW])
	return entry[key] as Array


static func solid_models(id: int) -> Array:
	return _list(id, "solid")


static func clutter_models(id: int) -> Array:
	return _list(id, "clutter")


static func far_models(id: int) -> Array:
	return _list(id, "far")


## 表に出てくる全部のモデルの名前（重複なし。テスト・見比べの画面用）。
static func all_models() -> PackedStringArray:
	var result := PackedStringArray()
	for id: int in SETS:
		for key: String in ["solid", "clutter", "far"]:
			for model: String in _list(id, key):
				if not result.has(model):
					result.append(model)
	return result
