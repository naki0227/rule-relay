class_name HubProps
extends RefCounted
## 広場の置物の当たり判定の形と、足もとの大きさ（純粋なデータ。docs/adr/0025）。
##
## - 草花・草・小石（足もとの小物）は当たり判定なし（歩くと踏み越える）
## - それ以外（木・建物・ベンチ・立て札の柱）は、形に合った箱か円柱の当たり判定を持つ（OverworldDressing が
##   1 つの StaticBody3D に形を足す）。大きさはモデルの大きさ（art/scripts/build_overworld.py）に合わせた
## - footprint は置き場所を決めるときの足もとの半径（HubClearance）

## 足もとの小物（当たり判定なし）
const CLUTTER: PackedStringArray = ["flower", "grass_tuft", "pebbles"]

## モデル → [形（"box" / "cylinder"）, 大きさ（箱は幅・高さ・奥行き、円柱は半径・高さ・0）, 中心のずれ, 足もとの半径]。
## 大きさとずれはモデルの向き・大きさ（scale）をかける前の値。
const SHAPES: Dictionary[String, Array] = {
	"tree_round": ["cylinder", Vector3(0.45, 2.2, 0.0), Vector3(0.0, 1.1, 0.0), 0.7],
	"tree_tall": ["cylinder", Vector3(0.45, 2.8, 0.0), Vector3(0.0, 1.4, 0.0), 0.7],
	"hub_bench": ["box", Vector3(1.5, 0.88, 0.46), Vector3(0.0, 0.44, 0.02), 0.8],
	"hub_lamp": ["cylinder", Vector3(0.18, 2.3, 0.0), Vector3(0.0, 1.15, 0.0), 0.25],
	"ow_house": ["box", Vector3(2.5, 2.55, 2.07), Vector3(0.0, 1.27, -0.02), 1.65],
	"ow_windmill": ["box", Vector3(2.0, 3.8, 2.05), Vector3(0.0, 1.9, -0.03), 1.5],
	"ow_fountain": ["cylinder", Vector3(1.43, 1.6, 0.0), Vector3(0.0, 0.8, 0.0), 1.5],
	"ow_garden": ["box", Vector3(2.6, 0.72, 1.7), Vector3(0.0, 0.36, -0.05), 1.55],
	"ow_lookout": ["box", Vector3(2.4, 4.0, 2.08), Vector3(0.0, 2.0, 0.0), 1.6],
	"ow_stall": ["box", Vector3(1.95, 2.15, 1.31), Vector3(0.0, 1.08, -0.19), 1.2],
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
