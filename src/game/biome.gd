class_name Biome
extends RefCounted
## ワールドの見た目の種類（バイオーム）と、その値（BiomeStyle）の窓口
## （docs/adr/0024-natural-terrain-and-biomes.md の「バイオームの使い方」）。
## 2026-12-02 本人「一目で違うワールドだなって分かるように。砂漠とか海とか雲とか虹とか」。
## 見た目だけで、ルール・当たり判定・通信には何も効かない（どの画面も同じ表から同じ色を作る）。
##
## いまの状態: 地形の色と形の値は MEADOW・DESERT・SNOW を作り込んだ。ほかは色だけ仮（provisional = true）。
## TODO（次の段階）: SEA・FOREST・FLOWER・CLOUD_RAINBOW・CLOCKWORK・NIGHT・GREENHOUSE の値の作り込み、
## 広場の地方ごとの区分け（for_hub_position）、空・飾り（decor_set）・水の色を使う側。

enum Id { MEADOW, DESERT, SEA, FOREST, FLOWER, SNOW, CLOUD_RAINBOW, CLOCKWORK, NIGHT, GREENHOUSE }

## ワールドの id → バイオーム（CampaignPlan のワールド）。
const WORLDS := {
	"w1": Id.MEADOW,  # はじまりの草原
	"w2": Id.DESERT,  # 鐘の谷（砂岩の谷）
	"w3": Id.SEA,  # ふわふわ浮島（南の島・浜・浅い水）
	"w4": Id.FOREST,  # けものの森
	"w5": Id.FLOWER,  # 札の庭（桃色と薄紫の花畑。赤と橙は禁止と選択の色なので使わない）
	"w6": Id.SNOW,  # 霧の峰（雪と霧の山）
	"w7": Id.CLOUD_RAINBOW,  # 空の頂（雲の上と虹）
	"o1": Id.CLOCKWORK,  # からくり工房
	"o2": Id.NIGHT,  # さかさ雲（星の夜の雲）
	"o3": Id.GREENHOUSE,  # ひみつの温室
}

static var _styles: Dictionary[int, BiomeStyle] = {}
## 広場の地方の引き方: 場所（Vector3）→ ワールドの id（"w1" など。空なら草原）。広場の配置の作業が
## OverworldLayout.region_of を用意したら、広場を組み立てるときにそれを入れる（このファイルも overworld 側も
## 書きかえずにつなげるため、関数を受け取る形にしている）。空のままなら広場は全部草原。
static var hub_region_lookup: Callable = Callable()


static func for_world(world_id: String) -> Id:
	return WORLDS.get(world_id, Id.MEADOW) as Id


## ステージの id のバイオーム（CampaignPlan の枠のワールド。計画に無いステージ・広場は草原）。
static func for_stage(stage_id: String) -> Id:
	var slot := CampaignPlan.slot(stage_id)
	return for_world(slot.world_id) if slot != null else Id.MEADOW


## 広場の場所のバイオーム。region_lookup を渡せばそれを、無ければ hub_region_lookup を使う。
static func for_hub_position(position: Vector3, region_lookup: Callable = Callable()) -> Id:
	var lookup := region_lookup if region_lookup.is_valid() else hub_region_lookup
	if not lookup.is_valid():
		return Id.MEADOW
	var world_id: Variant = lookup.call(position)
	return (
		for_world(String(world_id)) if world_id is String or world_id is StringName else Id.MEADOW
	)


static func style(id: Id) -> BiomeStyle:
	if not _styles.has(id):
		_styles[id] = _make(id)
	return _styles[id]


static func style_for_stage(stage_id: String) -> BiomeStyle:
	return style(for_stage(stage_id))


static func _make(id: Id) -> BiomeStyle:
	var s := BiomeStyle.new()  # 既定値が MEADOW
	match id:
		Id.DESERT:
			s.top_dark = Color("#e2b878")
			s.top_light = Color("#f0d29c")
			s.top_variation = 0.6
			s.cap_overhang = 0.03
			s.cap_lip = 0.12
			s.soil = Color("#d69a5e")
			s.strata = [Color("#d98f55"), Color("#e8b27a"), Color("#c97a48"), Color("#efc490")]
			s.strata_height = 0.42
			s.rock = Color("#d4a06c")
			s.fixed_rock = Color("#8f7a6c")
			s.underside = Color("#a8683f")
			s.edge_detail = 0.25
			s.root_color = Color("#9a7a52")
			s.pebble = Color("#e3c79d")
			s.sky_top = Color("#5d9fdc")
			s.sky_horizon = Color("#f3e2c4")
			s.fog_color = Color("#f2e0c2")
			s.fog_density = 0.004
			s.sun_color = Color(1.0, 0.88, 0.7)
			s.sun_elevation = 55.0
			s.water = Color("#6fc6c9")
			s.decor_set = &"desert"
		Id.SNOW:
			s.top_dark = Color("#e4edf5")
			s.top_light = Color("#fbfdff")
			s.top_variation = 0.5
			s.cap_overhang = 0.09
			s.cap_lip = 0.26
			s.soil = Color("#8f8c93")
			s.strata = [Color("#a7a8b0"), Color("#93959f"), Color("#b6b8bf")]
			s.strata_height = 0.6
			s.rock = Color("#a9abb3")
			s.fixed_rock = Color("#6f6f78")
			s.ice = Color("#c8e6f6")
			s.sand = Color("#d8d6d4")  # 雪の峰の砂は灰色の砂利
			s.underside = Color("#7b7c86")
			s.edge_detail = 0.4
			s.root_color = Color("#dff1fb")  # つらら
			s.pebble = Color("#c3c6cf")
			s.sky_top = Color("#7fa6cf")
			s.sky_horizon = Color("#e6eef5")
			s.fog_color = Color("#e3ebf2")
			s.fog_density = 0.0075
			s.sun_color = Color(0.97, 0.97, 1.0)
			s.sun_elevation = 36.0
			s.water = Color("#9fd3ea")
			s.decor_set = &"snow"
		Id.SEA:
			s.provisional = true
			s.top_dark = Color("#ead39f")
			s.top_light = Color("#f6e6bf")
			s.soil = Color("#cfae7a")
			s.water = Color("#4fc3d9")
			s.decor_set = &"sea"
		Id.FOREST:
			s.provisional = true
			s.top_dark = Color("#5f9a48")
			s.top_light = Color("#7fb35c")
			s.decor_set = &"forest"
		Id.FLOWER:
			s.provisional = true
			s.top_dark = Color("#8cc070")
			s.top_light = Color("#b2d790")
			s.decor_set = &"flower"
		Id.CLOUD_RAINBOW:
			s.provisional = true
			s.top_dark = Color("#eef3fb")
			s.top_light = Color("#ffffff")
			s.soil = Color("#d9e2f0")
			s.strata = [Color("#e6ecf6"), Color("#d6deec")]
			s.decor_set = &"cloud_rainbow"
		Id.CLOCKWORK:
			s.provisional = true
			s.decor_set = &"clockwork"
		Id.NIGHT:
			s.provisional = true
			s.decor_set = &"night"
		Id.GREENHOUSE:
			s.provisional = true
			s.decor_set = &"greenhouse"
	return s
