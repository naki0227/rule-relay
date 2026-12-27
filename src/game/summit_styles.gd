class_name SummitStyles
extends RefCounted
## W6「霧の峰」と W8「空の頂」のステージの中だけの見た目の値（広場の地方とほかの世界は Biome の値のまま）。
## W6 = 日暮れの氷の山（暗い岩・濃い青の氷・雪のかさ・深い谷）、W8 = 夜明けの雲の上の宮殿（白い石と金・瑠璃）。
## 岩の質感は SummitRock、木・つらら・オーロラ・柱・虹などの飾りは SummitDress。

const PEAK := &"ice_peak"
const PALACE := &"sky_palace"

static var _made: Dictionary[int, BiomeStyle] = {}


## ステージ用の値。このバイオームに専用の値が無ければ null。
static func of(id: int) -> BiomeStyle:
	if not id in [Biome.Id.SNOW, Biome.Id.CLOUD_RAINBOW]:
		return null
	if not _made.has(id):
		var style := Biome.style(id).duplicate() as BiomeStyle
		if id == Biome.Id.SNOW:
			_ice_peak(style)
		else:
			_sky_palace(style)
		_made[id] = style
	return _made[id]


static func _ice_peak(s: BiomeStyle) -> void:
	s.decor_set = PEAK
	s.top_dark = Color("#b4cdea")
	s.top_light = Color("#f6fbff")
	s.cap_overhang = 0.14
	s.cap_lip = 0.4
	s.soil = Color("#39455f")
	s.strata = [Color("#465069"), Color("#39425a"), Color("#545e78")]
	s.strata_height = 0.8
	s.rock = Color("#4d5770")
	s.fixed_rock = Color("#1d2230")
	s.ice = Color("#2c86d8")
	s.sand = Color("#6b7a94")  # 洞くつの床は、霜の降りた石
	s.underside = Color("#252c3e")
	s.root_color = Color("#a8e4ff")
	s.pebble = Color("#8391ab")
	s.sky_top = Color("#17306b")
	s.sky_horizon = Color("#a3c4ec")
	s.sky_below = Color("#33528a")
	s.fog_color = Color("#5f86bd")
	s.fog_density = 0.003
	s.sun_color = Color(1.0, 0.9, 0.82)
	s.sun_elevation = 27.0
	s.sun_yaw = -48.0
	s.sun_energy = 1.45
	s.ambient = Color("#b4ccf6")
	s.ambient_energy = 1.1
	s.cloud = Color("#7f9ccf")
	s.water = Color("#3f8fd0")
	s.water_deep = Color("#173f7c")
	s.below_color = Color("#33528a")


static func _sky_palace(s: BiomeStyle) -> void:
	s.decor_set = PALACE
	s.top_dark = Color("#d3cdf0")
	s.top_light = Color("#fffaff")
	s.cap_overhang = 0.18
	s.cap_lip = 0.34
	s.soil = Color("#e9dfcd")
	s.strata = [Color("#f4ebdb"), Color("#ede2cf"), Color("#f8f1e4")]
	s.strata_height = 2.0
	s.rock = Color("#f3eadb")
	s.fixed_rock = Color("#7f7894")
	s.ice = Color("#5a74d8")  # 瑠璃の壁
	s.sand = Color("#f2e6d0")  # 大理石の床
	s.underside = Color("#d9cfe6")
	s.edge_detail = 0.0
	s.sky_top = Color("#29357f")
	s.sky_horizon = Color("#f9c9cf")
	s.sky_below = Color("#d8b3dc")
	s.fog_color = Color("#c3b6ea")
	s.fog_density = 0.0012
	s.sun_color = Color(1.0, 0.92, 0.82)
	s.sun_elevation = 38.0
	s.sun_yaw = 28.0
	s.sun_energy = 1.3
	s.ambient = Color("#efe6ff")
	s.ambient_energy = 0.85
	s.cloud = Color("#ffe3ea")
	s.water = Color("#7fb8f0")
	s.water_deep = Color("#4a63c8")
	s.below_color = Color("#9c9fe4")
