class_name HubProps
extends RefCounted
## 広場の置物の当たり判定の形と、足もとの大きさ（純粋なデータ。docs/adr/0025）。
##
## - 草花・草・小石（足もとの小物）は当たり判定なし（歩くと踏み越える）
## - それ以外（木・建物・ベンチ・立て札の柱）は、形に合った箱か円柱の当たり判定を持つ（OverworldDressing が
##   1 つの StaticBody3D に形を足す）。大きさはモデルの大きさ（art/scripts/build_overworld.py）に合わせた
## - footprint は置き場所を決めるときの足もとの半径（HubClearance）

## 足もとの小物（当たり判定なし）
## （ワールドの飾りの小物は art/scripts/build_biome_decor.py。docs/adr/0026）
const CLUTTER: PackedStringArray = [
	"flower",
	"grass_tuft",
	"pebbles",
	"decor_dry_shrub",
	"decor_shell",
	"decor_fern",
	"decor_bloom",
	"decor_cloud_tuft",
	"decor_cog",
	"decor_glow_bud",
]

## モデル → [形（"box" / "cylinder"）, 大きさ（箱は幅・高さ・奥行き、円柱は半径・高さ・0）, 中心のずれ, 足もとの半径]。
## 大きさとずれはモデルの向き・大きさ（scale）をかける前の値。
const SHAPES: Dictionary[String, Array] = {
	"tree_round": ["cylinder", Vector3(0.45, 2.2, 0.0), Vector3(0.0, 1.1, 0.0), 0.7],
	"tree_tall": ["cylinder", Vector3(0.45, 2.8, 0.0), Vector3(0.0, 1.4, 0.0), 0.7],
	"hub_bench": ["box", Vector3(1.5, 0.88, 0.46), Vector3(0.0, 0.44, 0.02), 0.8],
	"hub_lamp": ["cylinder", Vector3(0.18, 2.3, 0.0), Vector3(0.0, 1.15, 0.0), 0.25],
	"ow_house": ["box", Vector3(2.5, 2.55, 2.07), Vector3(0.0, 1.27, -0.02), 1.65],
	"ow_house_moss": ["box", Vector3(2.5, 2.55, 2.07), Vector3(0.0, 1.27, -0.02), 1.65],
	"ow_house_slate": ["box", Vector3(2.5, 2.55, 2.07), Vector3(0.0, 1.27, -0.02), 1.65],
	# 塔だけの箱（前は回る羽根の面まで）。羽根の幅まで広げると、何も無い所に見えない壁ができる
	"ow_windmill": ["box", Vector3(2.26, 3.8, 2.36), Vector3(0.03, 1.9, -0.07), 1.6],
	"ow_fountain": ["cylinder", Vector3(1.43, 1.6, 0.0), Vector3(0.0, 0.8, 0.0), 1.5],
	"ow_garden": ["box", Vector3(2.38, 0.72, 1.67), Vector3(0.0, 0.36, -0.05), 1.45],
	"ow_lookout": ["box", Vector3(2.0, 4.0, 2.01), Vector3(0.0, 2.0, 0.0), 1.42],
	"ow_stall": ["box", Vector3(1.95, 2.15, 1.31), Vector3(0.0, 1.08, -0.19), 1.2],
	# ワールドの飾り（BiomeDecor の solid。大きさは art/scripts/build_biome_decor.py が書き出す大きさ）
	"decor_cactus": ["cylinder", Vector3(0.26, 2.0, 0.0), Vector3(0.0, 1.0, 0.0), 0.55],
	"decor_sand_pillar": ["cylinder", Vector3(0.46, 2.3, 0.0), Vector3(0.0, 1.15, 0.0), 0.6],
	"decor_sand_arch": ["box", Vector3(2.4, 2.5, 0.85), Vector3(0.0, 1.25, 0.0), 1.3],
	"decor_palm": ["cylinder", Vector3(0.2, 2.6, 0.0), Vector3(0.0, 1.3, 0.0), 0.8],
	"decor_boat": ["box", Vector3(2.0, 0.6, 0.9), Vector3(0.0, 0.3, 0.0), 1.1],
	"decor_big_tree": ["cylinder", Vector3(0.42, 2.8, 0.0), Vector3(0.0, 1.4, 0.0), 1.0],
	"decor_mushroom": ["cylinder", Vector3(0.5, 1.25, 0.0), Vector3(0.0, 0.62, 0.0), 0.75],
	"decor_flower_bush": ["cylinder", Vector3(0.55, 0.95, 0.0), Vector3(0.0, 0.47, 0.0), 0.7],
	"decor_trellis": ["box", Vector3(1.8, 2.2, 0.4), Vector3(0.0, 1.1, 0.0), 1.0],
	"decor_snow_pine": ["cylinder", Vector3(0.45, 3.0, 0.0), Vector3(0.0, 1.5, 0.0), 0.95],
	"decor_ice_crystal": ["cylinder", Vector3(0.4, 1.35, 0.0), Vector3(0.0, 0.67, 0.0), 0.55],
	"decor_cloud_puff": ["cylinder", Vector3(0.6, 1.2, 0.0), Vector3(0.0, 0.6, 0.0), 0.9],
	"decor_rainbow_crystal": ["cylinder", Vector3(0.38, 1.45, 0.0), Vector3(0.0, 0.72, 0.0), 0.55],
	"decor_gear": ["box", Vector3(2.1, 2.1, 0.5), Vector3(0.0, 1.05, 0.0), 1.15],
	"decor_pipe": ["box", Vector3(1.15, 1.9, 0.45), Vector3(0.0, 0.95, 0.0), 0.7],
	"decor_crescent_lamp": ["cylinder", Vector3(0.18, 2.3, 0.0), Vector3(0.0, 1.15, 0.0), 0.4],
	"decor_star_crystal": ["cylinder", Vector3(0.42, 1.2, 0.0), Vector3(0.0, 0.6, 0.0), 0.55],
	"decor_potted_plant": ["cylinder", Vector3(0.42, 1.25, 0.0), Vector3(0.0, 0.62, 0.0), 0.6],
	"decor_dead_tree": ["cylinder", Vector3(0.3, 2.8, 0.0), Vector3(0.0, 1.4, 0.0), 0.95],
	"decor_basalt": ["cylinder", Vector3(0.62, 1.7, 0.0), Vector3(0.0, 0.85, 0.0), 0.75],
	"decor_banner": ["cylinder", Vector3(0.3, 2.9, 0.0), Vector3(0.0, 1.45, 0.0), 0.5],
	"decor_topiary": ["cylinder", Vector3(0.45, 2.2, 0.0), Vector3(0.0, 1.1, 0.0), 0.6],
	"decor_glass_frame": ["box", Vector3(2.05, 2.4, 0.4), Vector3(0.0, 1.2, 0.0), 1.1],
}


static func is_clutter(model: String) -> bool:
	return CLUTTER.has(model)


## 当たり判定を持つ置物か（足もとの小物以外で、形が決まっているもの）。
static func is_solid(model: String) -> bool:
	return SHAPES.has(model)


## 足もとの半径（大きさをかけた後）。
static func footprint(model: String, scale: float = 1.0) -> float:
	return float(SHAPES[model][3]) * scale if SHAPES.has(model) else 0.0


## 当たり判定の形（置物の位置・向き・大きさに置いたもの）: [Shape3D, 広場の中での変換]。形が無ければ空。
static func collision(spec: OverworldLayout.PropSpec) -> Array:
	if not SHAPES.has(spec.model):
		return []
	var entry := SHAPES[spec.model]
	var s := spec.scale
	var size := entry[1] as Vector3
	var shape: Shape3D
	if String(entry[0]) == "box":
		var box := BoxShape3D.new()
		box.size = size * s
		shape = box
	else:
		var cylinder := CylinderShape3D.new()
		cylinder.radius = size.x * s
		cylinder.height = size.y * s
		shape = cylinder
	var offset := (entry[2] as Vector3) * s
	var place := Transform3D(
		Basis(Vector3.UP, spec.yaw), spec.position + (Basis(Vector3.UP, spec.yaw) * offset)
	)
	return [shape, place]
