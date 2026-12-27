class_name Biome
extends RefCounted
## ワールドの見た目の種類（バイオーム）と、その値（BiomeStyle）の窓口
## （docs/adr/0024-natural-terrain-and-biomes.md の「バイオームの使い方」、docs/adr/0026-biome-themes.md）。
## 2026-12-02 本人「一目で違うワールドだなって分かるように。砂漠とか海とか雲とか虹とか」。
## 見た目だけで、ルール・当たり判定・通信には何も効かない（どの画面も同じ表から同じ色を作る）。
##
## 14 のバイオームの地形・空・霧・日の光・水・まわりの景色の値を作り込んだ（2026-12-02 第 2 段階）。
## 飾りの組は BiomeDecor、まわりの景色と空の飾りは BiomeScenery、空気（舞う粒）は WorldLook。

enum Id {
	MEADOW,
	DESERT,
	SEA,
	FOREST,
	FLOWER,
	SNOW,
	CLOUD_RAINBOW,
	CLOCKWORK,
	NIGHT,
	GREENHOUSE,
	WATER_CLOUD,
	SWAMP,
	VOLCANO,
	CASTLE
}

## ワールドの id → バイオーム（CampaignPlan のワールド）。
const WORLDS := {
	"w1": Id.MEADOW,  # はじまりの草原
	"w2": Id.DESERT,  # 鐘の谷（砂岩の谷）
	"w3": Id.SEA,  # ふわふわ浮島（南の島・浜・浅い水）
	"w4": Id.FOREST,  # けものの森
	"w5": Id.CASTLE,  # 札の城（前半は城の外の花の庭 = STAGES）
	"w6": Id.SNOW,  # 霧の峰（雪と霧の山）
	"w7": Id.VOLCANO,  # 火の山（ふもとの川だけは水の雲 = STAGES）
	"w8": Id.CLOUD_RAINBOW,  # 空の頂（雲海の上に続く峰）
	"o1": Id.CLOCKWORK,  # からくり工房
	"o2": Id.NIGHT,  # さかさ雲（星の夜の雲）
	"o3": Id.GREENHOUSE,  # ひみつの温室
}

## ワールドの中で、そのステージだけ見た目を変える所（2026-12-26 本人「もっと環境変えて欲しい。火山とか毒の沼とか」
## 「城とかも」）。書いていないステージはワールドの見た目。
const STAGES := {
	"w4_herd_path": Id.SWAMP,
	"w4_deep_forest": Id.SWAMP,
	"w5_first_signs": Id.FLOWER,
	"w5_range_signs": Id.FLOWER,
	"ban_garden": Id.FLOWER,
	"o3_4": Id.NIGHT,  # 夜の温室（光る植物）
}

static var _styles: Dictionary[int, BiomeStyle] = {}
static var _hub_styles: Dictionary[int, BiomeStyle] = {}
## 広場の地方の引き方: 場所（Vector3）→ ワールドの id（"w1" など。空なら草原）。広場を組み立てるときに
## Overworld.build が HubLook.world_at を入れる（docs/adr/0025）。空のままなら広場は全部草原。
static var hub_region_lookup: Callable = Callable()


static func for_world(world_id: String) -> Id:
	return WORLDS.get(world_id, Id.MEADOW) as Id


## ステージの id のバイオーム（CampaignPlan の枠のワールド。計画に無いステージ・広場は草原）。
static func for_stage(stage_id: String) -> Id:
	if STAGES.has(stage_id):
		return STAGES[stage_id] as Id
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


## ステージの中の見た目。W6・W8（SummitStyles）と O1（ClockworkStyles。面ごと）は、ステージの中だけの値を使う。
static func style_for_stage(stage_id: String) -> BiomeStyle:
	var workshop := ClockworkStyles.of(stage_id)
	if workshop != null:
		return workshop
	var id := for_stage(stage_id)
	var dressed := SummitStyles.of(id)
	return dressed if dressed != null else style(id)


## 広場の地方の見た目。W6・W8 はステージの中と同じ値（SummitStyles）で、日の向きだけ変える。
static func style_for_hub_world(world_id: String) -> BiomeStyle:
	var id := for_world(world_id)
	if SummitStyles.of(id) == null:
		return style(id)
	if not _hub_styles.has(id):
		_hub_styles[id] = SummitStyles.of(id).duplicate() as BiomeStyle
		# 洞くつの口（W6 は東、W8 は西を向く）に日が当たる向き
		_hub_styles[id].sun_yaw = 58.0 if id == Id.SNOW else -62.0
	return _hub_styles[id]


static func style_for_hub(position: Vector3) -> BiomeStyle:
	var lookup := hub_region_lookup
	return style_for_hub_world(String(lookup.call(position)) if lookup.is_valid() else "")


## 値の決め方（docs/adr/0026）: 1 枚の画面でワールドが分かるように、上面の色・崖の層・空の色・霧・日の光の色と
## 高さ・島の下（霧・水・雲の海）・まわりの地形の形を、ワールドごとにはっきり変える。大きな面に鮮やかな赤・
## だいだいは使わない（禁止と選択の色。花と虹も桃色・薄紫・淡い色から）。メダル（はちみつ）・禁止（柔らかい赤）・
## 巣の光の柱（夕日）・鐘の光の柱（青緑）が、どの地面・空の上でも見分けられること（test_biome_styles）。
static func _make(id: Id) -> BiomeStyle:
	if id == Id.WATER_CLOUD:
		var water_cloud := _make(Id.CLOUD_RAINBOW)
		water_cloud.id = id
		water_cloud.top_dark = Color("#a9c9cf")
		water_cloud.top_light = Color("#ebf4f2")
		water_cloud.soil = Color("#8eacb7")
		water_cloud.sky_top = Color("#447ebc")
		water_cloud.sky_horizon = Color("#deeef0")
		water_cloud.fog_color = Color("#d6e9eb")
		water_cloud.water = Color("#56b9c2")
		water_cloud.water_deep = Color("#366a8a")
		water_cloud.waterfalls = 3
		water_cloud.decor_set = &"water_cloud"
		return water_cloud
	var s := BiomeStyle.new()  # 既定値が MEADOW
	s.id = id
	match id:
		Id.MEADOW:
			s.top_dark = Color("#387d54")
			s.top_light = Color("#91c455")
			s.soil = Color("#935e40")
			s.root_color = Color("#427537")
			s.top_variation = 0.92
			s.scenery = &"hills"
			s.waterfalls = 2
		Id.DESERT:
			# 砂岩の谷: 砂の上面、黄土と淡いばら色の層の崖、深い青空と白っぽい杏色の地平線、高く強い日。
			# 層は第 1 段階より彩度を下げた（選択の夕日色と混ざらないように）
			s.top_dark = Color("#d4aa76")
			s.top_light = Color("#f2dcae")
			s.top_variation = 0.6
			s.cap_overhang = 0.03
			s.cap_lip = 0.12
			s.soil = Color("#d4ab7e")
			s.strata = [Color("#d6a77c"), Color("#e7c79d"), Color("#c99a80"), Color("#eed6ae")]
			s.strata_height = 0.42
			s.rock = Color("#d8b48c")
			s.fixed_rock = Color("#8f7f72")
			s.underside = Color("#ae8467")
			s.edge_detail = 0.25
			s.root_color = Color("#9a7f5c")
			s.pebble = Color("#e3c9a1")
			s.sky_top = Color("#3f86d4")
			s.sky_horizon = Color("#f5e6cc")
			s.sky_below = Color("#ead8bb")
			s.fog_color = Color("#f1e2c8")
			s.fog_density = 0.004
			s.sun_color = Color(1.0, 0.9, 0.74)
			s.sun_elevation = 62.0
			s.sun_energy = 1.0
			s.ambient = Color("#fff0dc")
			s.cloud = Color("#fff8ec")
			s.water = Color("#74cbc6")
			s.water_deep = Color("#3f9a9a")
			s.below_color = Color("#ead8bb")
			s.scenery = &"mesas"
			s.waterfalls = 0
			s.decor_set = &"desert"
		Id.SEA:
			# 南の島: 白い砂の上面、白い石灰岩の崖、島のまわりの浅い青緑の海、澄んだ青空
			s.top_dark = Color("#e0ca9c")
			s.top_light = Color("#fbf3dc")
			s.top_variation = 0.55
			s.cap_overhang = 0.04
			s.cap_lip = 0.16
			s.soil = Color("#e9dab8")
			s.strata = [Color("#ece6d6"), Color("#d9d5c6"), Color("#e6e1cf")]
			s.strata_height = 0.55
			s.rock = Color("#e2dccb")
			s.fixed_rock = Color("#8d8f8c")
			s.underside = Color("#b8b5a6")
			s.edge_detail = 0.3
			s.root_color = Color("#7aa568")  # 浜の草のつる
			s.pebble = Color("#f4ece0")
			s.sky_top = Color("#2f8ee6")
			s.sky_horizon = Color("#c8eef4")
			s.sky_below = Color("#5fd0d6")
			s.fog_color = Color("#c9eef3")
			s.fog_density = 0.0032
			s.sun_color = Color(1.0, 0.97, 0.88)
			s.sun_elevation = 58.0
			s.sun_energy = 1.0
			s.ambient = Color("#f2fbff")
			s.water = Color("#45d3cf")
			s.water_deep = Color("#1f8fb3")
			s.below = &"water"
			s.below_color = Color("#3ccdd0")
			s.scenery = &"atolls"
			s.waterfalls = 0
			s.decor_set = &"sea"
		Id.FOREST:
			# 深い森: 苔の深い緑、暗い土と苔むした岩、緑がかったもや、低めの日
			s.top_dark = Color("#4c8a3f")
			s.top_light = Color("#6fa64e")
			s.top_variation = 0.6
			s.cap_overhang = 0.1
			s.cap_lip = 0.24
			s.soil = Color("#6e4f37")
			s.strata = [Color("#727c63"), Color("#636e57"), Color("#808a6f")]
			s.strata_height = 0.5
			s.rock = Color("#8a8f78")
			s.fixed_rock = Color("#5b5d55")
			s.underside = Color("#55503f")
			s.edge_detail = 0.6
			s.root_color = Color("#5a4029")
			s.pebble = Color("#a4a78f")
			s.sky_top = Color("#78acde")
			s.sky_horizon = Color("#d4e8cc")
			s.sky_below = Color("#b9d4b4")
			s.fog_color = Color("#cde2c4")
			s.fog_density = 0.0072
			s.sun_color = Color(1.0, 0.94, 0.78)
			s.sun_elevation = 40.0
			s.ambient = Color("#eaf3dc")
			s.cloud = Color("#f4f8ef")
			s.water = Color("#5fb0a6")
			s.water_deep = Color("#2f7b70")
			s.below_color = Color("#b9d4b4")
			s.scenery = &"tall_hills"
			s.waterfalls = 2
			s.decor_set = &"forest"
		Id.FLOWER:
			# 花畑: 桃色と薄紫の上面（淡い色。禁止の赤と混ざらない）、薄紫の石、桃色の地平線
			s.top_dark = Color("#bca8df")
			s.top_light = Color("#efc9e2")
			s.top_variation = 0.85
			s.cap_overhang = 0.08
			s.cap_lip = 0.2
			s.soil = Color("#9e8597")
			s.strata = [Color("#cfc2d9"), Color("#bfb1cc"), Color("#ddd2e4")]
			s.strata_height = 0.5
			s.rock = Color("#cbbdd5")
			s.fixed_rock = Color("#7e7487")
			s.underside = Color("#8f8099")
			s.edge_detail = 0.35
			s.root_color = Color("#6f9a5a")  # 垂れたつる
			s.pebble = Color("#e2d8e8")
			s.sky_top = Color("#8a98e2")
			s.sky_horizon = Color("#f8dcea")
			s.sky_below = Color("#ecd2e6")
			s.fog_color = Color("#f4dbe9")
			s.fog_density = 0.005
			s.sun_color = Color(1.0, 0.92, 0.94)
			s.sun_elevation = 44.0
			s.ambient = Color("#fdeef6")
			s.cloud = Color("#fff4fa")
			s.water = Color("#94cbe8")
			s.water_deep = Color("#6a93c9")
			s.below_color = Color("#ecd2e6")
			s.scenery = &"hills"
			s.waterfalls = 1
			s.decor_set = &"flower"
		Id.SNOW:
			s.sun_energy = 0.92
			s.top_dark = Color("#c4d8ed")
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
			s.sky_below = Color("#dfe7ef")
			s.fog_color = Color("#e3ebf2")
			s.fog_density = 0.0075
			s.sun_color = Color(0.97, 0.97, 1.0)
			s.sun_elevation = 36.0
			s.ambient = Color("#eef4fb")
			s.water = Color("#9fd3ea")
			s.water_deep = Color("#5f9cc4")
			s.below_color = Color("#dfe7ef")
			s.scenery = &"peaks"
			s.waterfalls = 0
			s.decor_set = &"snow"
		Id.CLOUD_RAINBOW:
			# 雲の上と虹: 白い雲の上面、淡い虹の色の層の崖（さんご色の淡い桃から。強い赤は使わない）、下は雲の海
			s.sun_energy = 0.88
			s.top_dark = Color("#d6def7")
			s.top_light = Color("#ffffff")
			s.top_variation = 0.4
			s.cap_overhang = 0.1
			s.cap_lip = 0.28
			s.soil = Color("#e6e9f5")
			s.strata = [
				Color("#f6d3dc"),
				Color("#fae4c6"),
				Color("#d6eed2"),
				Color("#cfe4f6"),
				Color("#e0d4f5")
			]
			s.strata_height = 0.45
			s.rock = Color("#e4e3f2")
			s.fixed_rock = Color("#8b8ca6")
			s.underside = Color("#c9cde6")
			s.edge_detail = 0.3
			s.root_color = Color("#ffffff")  # 垂れた雲のわた
			s.pebble = Color("#f2f0fb")
			s.sky_top = Color("#62aef2")
			s.sky_horizon = Color("#fdf1f6")
			s.sky_below = Color("#f4f6fd")
			s.fog_color = Color("#f2f2fb")
			s.fog_density = 0.003
			s.sun_color = Color(1.0, 0.97, 0.95)
			s.sun_elevation = 52.0
			s.ambient = Color("#f6f4ff")
			s.water = Color("#a6d8f5")
			s.water_deep = Color("#7aa9e0")
			s.below = &"clouds"
			s.below_color = Color("#ffffff")
			s.scenery = &"cloud_isles"
			s.waterfalls = 1
			s.decor_set = &"cloud_rainbow"
		Id.CLOCKWORK:
			# からくり工房: 真ちゅう色の石の上面、鉄と青銅の層、鋼の青空に真ちゅうのかすみ、低い金色の日
			s.top_dark = Color("#b8a581")
			s.top_light = Color("#d0be95")
			s.top_variation = 0.45
			s.cap_overhang = 0.0
			s.cap_lip = 0.1
			s.soil = Color("#7c6d5c")
			s.strata = [Color("#6f6b68"), Color("#8d7c62"), Color("#5f5c5a"), Color("#a08b62")]
			s.strata_height = 0.35
			s.rock = Color("#8e877b")
			s.fixed_rock = Color("#4e4b4a")
			s.underside = Color("#4f4b48")
			s.edge_detail = 0.2
			s.root_color = Color("#6d6a68")  # 垂れた鎖
			s.pebble = Color("#b9a77f")
			s.sky_top = Color("#56778f")
			s.sky_horizon = Color("#e8d8b8")
			s.sky_below = Color("#bfae92")
			s.fog_color = Color("#dccbaa")
			s.fog_density = 0.0068
			s.sun_color = Color(1.0, 0.9, 0.72)
			s.sun_elevation = 30.0
			s.sun_yaw = -60.0
			s.ambient = Color("#f3e6cc")
			s.cloud = Color("#efe4d2")
			s.water = Color("#76a7a8")
			s.water_deep = Color("#4a7476")
			s.below_color = Color("#bfae92")
			s.scenery = &"machine_isles"
			s.waterfalls = 0
			s.decor_set = &"clockwork"
		Id.NIGHT:
			# 星の夜の雲: 月明かりの青紫の上面、紺の空と星と月。暗くしすぎない（環境光を上げて、ルールの色を
			# 読める明るさを残す）
			s.top_dark = Color("#7a82b2")
			s.top_light = Color("#a6acd4")
			s.top_variation = 0.5
			s.cap_overhang = 0.08
			s.cap_lip = 0.22
			s.soil = Color("#5a5f86")
			s.strata = [Color("#555b85"), Color("#656b95"), Color("#4a5078")]
			s.strata_height = 0.5
			s.rock = Color("#737aa4")
			s.fixed_rock = Color("#2f3249")
			s.underside = Color("#3a3f66")
			s.edge_detail = 0.3
			s.root_color = Color("#9fe8dc")  # 淡く光るつる（見た目だけ）
			s.pebble = Color("#8d95c4")
			s.sky_top = Color("#141c44")
			s.sky_horizon = Color("#4c5788")
			s.sky_below = Color("#262e5c")
			s.fog_color = Color("#3c4674")
			s.fog_density = 0.0055
			s.sun_color = Color(0.86, 0.87, 1.0)  # 月の光
			s.sun_elevation = 50.0
			s.sun_energy = 0.95
			s.ambient = Color("#d8d6f2")
			s.ambient_energy = 0.9
			s.cloud = Color("#5d6aa3")
			s.water = Color("#6c86d0")
			s.water_deep = Color("#2f3f86")
			s.below = &"clouds"
			s.below_color = Color("#3f4566")
			s.scenery = &"star_isles"
			s.waterfalls = 0
			s.decor_set = &"night"
		Id.GREENHOUSE:
			# ひみつの温室: 苔むした生成りの敷石の上面（緑と生成りのまだら）、生成りの石の層、ガラス越しの淡いミント色の空、暖かい光
			s.top_dark = Color("#74b66a")
			s.top_light = Color("#ece4c9")
			s.top_variation = 0.95
			s.cap_overhang = 0.07
			s.cap_lip = 0.2
			s.soil = Color("#7a5f4a")
			s.strata = [Color("#e6dccb"), Color("#d4c8b4"), Color("#ece4d6")]
			s.strata_height = 0.4
			s.rock = Color("#d2c6af")
			s.fixed_rock = Color("#7f7a70")
			s.underside = Color("#988a76")
			s.edge_detail = 0.45
			s.root_color = Color("#4f9a68")
			s.pebble = Color("#e9e1d2")
			s.sky_top = Color("#93cfc4")
			s.sky_horizon = Color("#f8f2dc")
			s.sky_below = Color("#e4eedb")
			s.fog_color = Color("#eaf1dc")
			s.fog_density = 0.006
			s.sun_color = Color(1.0, 0.93, 0.78)
			s.sun_elevation = 60.0
			s.ambient = Color("#fff4dc")
			s.ambient_energy = 0.49
			s.cloud = Color("#f6fbf4")
			s.water = Color("#7fcdbb")
			s.water_deep = Color("#3f9a88")
			s.below_color = Color("#e4eedb")
			s.scenery = &"glass_isles"
			s.waterfalls = 1
			s.decor_set = &"greenhouse"
		Id.SWAMP:
			# 毒の沼: 濁った苔色、暗い土、黄緑のもや。下は紫の沼
			s.top_dark = Color("#4a5a3c")
			s.top_light = Color("#7c8a50")
			s.top_variation = 0.9
			s.cap_overhang = 0.09
			s.cap_lip = 0.26
			s.soil = Color("#4b4037")
			s.strata_height = 0.5
			s.rock = Color("#75796a")
			s.fixed_rock = Color("#43453d")
			s.underside = Color("#3a352e")
			s.edge_detail = 0.7
			s.root_color = Color("#57483a")
			s.pebble = Color("#8d9078")
			s.sky_top = Color("#5b7480")
			s.sky_horizon = Color("#c2cda2")
			s.sky_below = Color("#8d9a78")
			s.fog_color = Color("#a9b78e")
			s.fog_density = 0.0105
			s.sun_elevation = 34.0
			s.sun_energy = 0.95
			s.ambient = Color("#e2e8c8")
			s.cloud = Color("#c9d0b4")
			s.water = Color("#7fa58a")
			s.water_deep = Color("#4a6a58")
			s.below = &"poison"
			s.below_color = Color("#5a4775")
			s.scenery = &"tall_hills"
			s.waterfalls = 0
			s.decor_set = &"swamp"
			s.strata = [Color("#5e5d4c"), Color("#4c4b41"), Color("#6c6954")]
		Id.VOLCANO:
			# 火の山: 黒い灰と溶岩の皮、すすけた紫の空。溶岩は下の海と池だけ
			s.top_dark = Color("#746c72")
			s.top_light = Color("#aaa0a2")
			s.top_variation = 0.7
			s.cap_overhang = 0.0
			s.cap_lip = 0.1
			s.soil = Color("#38303a")
			s.strata_height = 0.6
			s.rock = Color("#625c67")
			s.fixed_rock = Color("#2b282f")
			s.underside = Color("#2a262d")
			s.edge_detail = 0.35
			s.root_color = Color("#5a5058")
			s.sand = Color("#8a7f86")
			s.pebble = Color("#7d7580")
			s.sky_top = Color("#54465f")
			s.sky_horizon = Color("#d8a999")
			s.sky_below = Color("#6d5257")
			s.fog_color = Color("#b2948f")
			s.fog_density = 0.006
			s.sun_elevation = 32.0
			s.sun_energy = 1.1
			s.ambient = Color("#f3dcd4")
			s.ambient_energy = 0.7
			s.cloud = Color("#8d7f88")
			s.water = Color("#6fb7bd")
			s.water_deep = Color("#3c7684")
			s.below = &"lava"
			s.below_color = Color("#4a3038")
			s.scenery = &"volcanoes"
			s.waterfalls = 0
			s.decor_set = &"volcano"
			s.strata = [Color("#38343d"), Color("#4a454f"), Color("#2e2b33")]
		Id.CASTLE:
			# 札の城: 青みの石積み、藍の屋根、午後の青空
			s.top_dark = Color("#a3937c")
			s.top_light = Color("#cdbfa4")
			s.top_variation = 0.45
			s.cap_overhang = 0.05
			s.cap_lip = 0.16
			s.soil = Color("#8c8d9c")
			s.strata_height = 0.5
			s.rock = Color("#b3b4c0")
			s.fixed_rock = Color("#5f6070")
			s.underside = Color("#70717f")
			s.edge_detail = 0.15
			s.root_color = Color("#5f8a5a")
			s.sand = Color("#c9c4ba")
			s.pebble = Color("#d5d5da")
			s.sky_top = Color("#3f67b4")
			s.sky_horizon = Color("#f2e2c4")
			s.sky_below = Color("#c9cde0")
			s.fog_color = Color("#dfdde2")
			s.fog_density = 0.0038
			s.sun_elevation = 42.0
			s.ambient = Color("#f6f0ec")
			s.water = Color("#6fb0dc")
			s.water_deep = Color("#3f6fae")
			s.below_color = Color("#c9cde0")
			s.scenery = &"castle_hills"
			s.waterfalls = 1
			s.decor_set = &"castle"
			s.strata = [Color("#9a9bab"), Color("#b9bac5"), Color("#a6a7b5"), Color("#c3c3cc")]
	return s
